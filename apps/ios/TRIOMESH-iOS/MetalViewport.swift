import MetalKit
import SwiftUI
import simd

enum ViewportPalette {
    static let floor = SIMD4<Float>(62.0 / 255.0, 64.0 / 255.0, 68.0 / 255.0, 1)
    static let selection = SIMD4<Float>(231.0 / 255.0, 57.0 / 255.0, 94.0 / 255.0, 1)
    static let axisX = SIMD4<Float>(206.0 / 255.0, 116.0 / 255.0, 116.0 / 255.0, 1)
    static let axisY = SIMD4<Float>(116.0 / 255.0, 188.0 / 255.0, 102.0 / 255.0, 1)
    static let axisZ = SIMD4<Float>(70.0 / 255.0, 120.0 / 255.0, 183.0 / 255.0, 1)
    static let activeTransform = SIMD4<Float>(223.0 / 255.0, 192.0 / 255.0, 101.0 / 255.0, 1)
    static let measurement = SIMD4<Float>(67.0 / 255.0, 130.0 / 255.0, 235.0 / 255.0, 1)
}

/// Render-side description of one scene object.
/// `mesh` holds engine-generated geometry copied out of a validated C ABI snapshot.
struct RenderObjectState: Identifiable {
    let id: UUID
    var modelMatrix: simd_float4x4
    var kind: PrimitiveKind
    var color: SIMD4<Float>
    var mesh: EngineMeshData
}

/// Layout mirror of `ViewportUniforms` in Shaders.metal.
struct ViewportUniforms {
    var modelMatrix: simd_float4x4
    var viewProjectionMatrix: simd_float4x4
    var cameraPosition: SIMD4<Float>
    var baseColor: SIMD4<Float>
    var selection: SIMD4<Float>
}

/// Immutable GPU mesh built from engine snapshot data. Shared between objects
/// of the same primitive kind.
final class RenderMesh {
    let vertexBuffer: MTLBuffer
    let indexBuffer: MTLBuffer
    let indexCount: Int
    let edgeIndexBuffer: MTLBuffer?
    let edgeIndexCount: Int

    init?(device: MTLDevice, mesh: EngineMeshData, buildEdges: Bool = false) {
        let vertexByteCount = mesh.vertices.count * MemoryLayout<triomesh_vertex>.stride
        let indexByteCount = mesh.indices.count * MemoryLayout<UInt32>.stride
        guard vertexByteCount > 0,
              indexByteCount > 0,
              let vertexBuffer = device.makeBuffer(bytes: mesh.vertices, length: vertexByteCount),
              let indexBuffer = device.makeBuffer(bytes: mesh.indices, length: indexByteCount) else {
            return nil
        }

        self.vertexBuffer = vertexBuffer
        self.indexBuffer = indexBuffer
        self.indexCount = mesh.indices.count

        if buildEdges, mesh.indices.count >= 3 {
            var uniqueEdges = Set<UInt64>()
            var edgeIndices: [UInt32] = []
            edgeIndices.reserveCapacity(mesh.indices.count * 2)

            func appendEdge(_ first: UInt32, _ second: UInt32) {
                guard first < UInt32(mesh.vertices.count),
                      second < UInt32(mesh.vertices.count),
                      first != second else { return }
                let low = min(first, second)
                let high = max(first, second)
                let key = (UInt64(low) << 32) | UInt64(high)
                if uniqueEdges.insert(key).inserted {
                    edgeIndices.append(low)
                    edgeIndices.append(high)
                }
            }

            for triangle in stride(from: 0, to: mesh.indices.count - 2, by: 3) {
                let a = mesh.indices[triangle]
                let b = mesh.indices[triangle + 1]
                let c = mesh.indices[triangle + 2]
                appendEdge(a, b)
                appendEdge(b, c)
                appendEdge(c, a)
            }

            if !edgeIndices.isEmpty {
                let edgeByteCount = edgeIndices.count * MemoryLayout<UInt32>.stride
                let edgeBuffer = device.makeBuffer(bytes: edgeIndices, length: edgeByteCount)
                self.edgeIndexBuffer = edgeBuffer
                self.edgeIndexCount = edgeBuffer == nil ? 0 : edgeIndices.count
            } else {
                self.edgeIndexBuffer = nil
                self.edgeIndexCount = 0
            }
        } else {
            self.edgeIndexBuffer = nil
            self.edgeIndexCount = 0
        }
    }
}

private struct DrawItem {
    var modelMatrix: simd_float4x4
    var baseColor: SIMD4<Float>
    var isSelected: Bool
    var mesh: RenderMesh
}

/// MetalKit renderer. Owns the GPU pipeline; consumes engine-generated mesh
/// snapshots. Draw work runs on the MTKView render callback; scene updates are
/// swapped in atomically under a lock.
final class ViewportRenderer: NSObject, MTKViewDelegate {
    let camera: StudioCamera
    private let device: MTLDevice
    private let commandQueue: MTLCommandQueue
    private let pipelineState: MTLRenderPipelineState
    private let depthState: MTLDepthStencilState
    private let outlineDepthState: MTLDepthStencilState
    private let lock = NSLock()
    private var drawItems: [DrawItem] = []
    private var meshCache: [PrimitiveKind: RenderMesh] = [:]
    private var gridMesh: RenderMesh?

    private let fieldOfViewRadians = Float(42.0 * Double.pi / 180.0)
    private let nearZ: Float = 0.05
    private let farZ: Float = 500

    init?(device: MTLDevice, colorPixelFormat: MTLPixelFormat, camera: StudioCamera) {
        guard let commandQueue = device.makeCommandQueue(),
              let library = device.makeDefaultLibrary(),
              let vertexFunction = library.makeFunction(name: "triomesh_vertex_main"),
              let fragmentFunction = library.makeFunction(name: "triomesh_fragment_main") else {
            return nil
        }
        self.device = device
        self.commandQueue = commandQueue
        self.camera = camera

        let pipelineDescriptor = MTLRenderPipelineDescriptor()
        pipelineDescriptor.vertexFunction = vertexFunction
        pipelineDescriptor.fragmentFunction = fragmentFunction
        pipelineDescriptor.colorAttachments[0]?.pixelFormat = colorPixelFormat
        pipelineDescriptor.colorAttachments[0]?.isBlendingEnabled = false
        pipelineDescriptor.depthAttachmentPixelFormat = .depth32Float
        guard let pipelineState = try? device.makeRenderPipelineState(descriptor: pipelineDescriptor) else {
            return nil
        }
        self.pipelineState = pipelineState

        let depthDescriptor = MTLDepthStencilDescriptor()
        depthDescriptor.depthCompareFunction = .less
        depthDescriptor.isDepthWriteEnabled = true
        guard let depthState = device.makeDepthStencilState(descriptor: depthDescriptor) else {
            return nil
        }
        self.depthState = depthState

        let outlineDepthDescriptor = MTLDepthStencilDescriptor()
        outlineDepthDescriptor.depthCompareFunction = .lessEqual
        outlineDepthDescriptor.isDepthWriteEnabled = false
        guard let outlineDepthState = device.makeDepthStencilState(descriptor: outlineDepthDescriptor) else {
            return nil
        }
        self.outlineDepthState = outlineDepthState

        super.init()
        gridMesh = Self.makeGridMesh(device: device)
    }

    private static func makeGridMesh(device: MTLDevice) -> RenderMesh? {
        var vertices: [triomesh_vertex] = []
        var indices: [UInt32] = []
        let extent: Float = 10
        let step: Float = 1

        func appendLine(_ start: SIMD3<Float>, _ end: SIMD3<Float>) {
            let base = UInt32(vertices.count)
            vertices.append(contentsOf: [
                triomesh_vertex(x: start.x, y: start.y, z: start.z, nx: 0, ny: 1, nz: 0),
                triomesh_vertex(x: end.x, y: end.y, z: end.z, nx: 0, ny: 1, nz: 0)
            ])
            indices.append(contentsOf: [base, base + 1])
        }

        var value: Float = -extent
        while value <= extent {
            appendLine(SIMD3(value, 0, -extent), SIMD3(value, 0, extent))
            appendLine(SIMD3(-extent, 0, value), SIMD3(extent, 0, value))
            value += step
        }
        return RenderMesh(device: device, mesh: EngineMeshData(vertices: vertices, indices: indices))
    }

    /// Replaces the drawable scene. Called from the main thread; buffers already
    /// built for a primitive kind are reused.
    func updateScene(_ objects: [RenderObjectState], selectedID: UUID?) {
        var items: [DrawItem] = []
        items.reserveCapacity(objects.count)

        lock.lock()
        for object in objects {
            let mesh: RenderMesh
            if let cached = meshCache[object.kind] {
                mesh = cached
            } else if let built = RenderMesh(device: device, mesh: object.mesh, buildEdges: true) {
                meshCache[object.kind] = built
                mesh = built
            } else {
                continue
            }
            items.append(DrawItem(
                modelMatrix: object.modelMatrix,
                baseColor: object.color,
                isSelected: object.id == selectedID,
                mesh: mesh
            ))
        }
        drawItems = items
        lock.unlock()
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    func draw(in view: MTKView) {
        guard let drawable = view.currentDrawable,
              let renderPassDescriptor = view.currentRenderPassDescriptor,
              let commandBuffer = commandQueue.makeCommandBuffer(),
              let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: renderPassDescriptor) else {
            return
        }
        defer {
            encoder.endEncoding()
            commandBuffer.present(drawable)
            commandBuffer.commit()
        }

        lock.lock()
        let items = drawItems
        let grid = gridMesh
        lock.unlock()

        let drawableSize = view.drawableSize
        let aspect = drawableSize.height > 0 ? Float(drawableSize.width / drawableSize.height) : 1
        let cameraState = camera.state()
        let projection = StudioMath.perspectiveProjection(
            fovYRadians: fieldOfViewRadians,
            aspect: aspect,
            nearZ: nearZ,
            farZ: farZ
        )
        let viewProjection = projection * cameraState.viewMatrix
        let cameraPosition = SIMD4<Float>(cameraState.eye.x, cameraState.eye.y, cameraState.eye.z, 1)

        encoder.setRenderPipelineState(pipelineState)
        encoder.setDepthStencilState(depthState)

        if let grid {
            var uniforms = ViewportUniforms(
                modelMatrix: matrix_identity_float4x4,
                viewProjectionMatrix: viewProjection,
                cameraPosition: cameraPosition,
                baseColor: ViewportPalette.floor,
                selection: SIMD4<Float>(repeating: 0)
            )
            encoder.setVertexBuffer(grid.vertexBuffer, offset: 0, index: 0)
            encoder.setVertexBytes(&uniforms, length: MemoryLayout<ViewportUniforms>.stride, index: 2)
            encoder.setFragmentBytes(&uniforms, length: MemoryLayout<ViewportUniforms>.stride, index: 2)
            encoder.drawIndexedPrimitives(
                type: .line,
                indexCount: grid.indexCount,
                indexType: .uint32,
                indexBuffer: grid.indexBuffer,
                indexBufferOffset: 0
            )
        }

        for item in items {
            var uniforms = ViewportUniforms(
                modelMatrix: item.modelMatrix,
                viewProjectionMatrix: viewProjection,
                cameraPosition: cameraPosition,
                baseColor: item.baseColor,
                selection: SIMD4<Float>(item.isSelected ? 1 : 0, 0, 0, 0)
            )
            encoder.setVertexBuffer(item.mesh.vertexBuffer, offset: 0, index: 0)
            encoder.setVertexBytes(&uniforms, length: MemoryLayout<ViewportUniforms>.stride, index: 2)
            encoder.setFragmentBytes(&uniforms, length: MemoryLayout<ViewportUniforms>.stride, index: 2)
            encoder.drawIndexedPrimitives(
                type: .triangle,
                indexCount: item.mesh.indexCount,
                indexType: .uint32,
                indexBuffer: item.mesh.indexBuffer,
                indexBufferOffset: 0
            )

            if item.isSelected,
               let edgeIndexBuffer = item.mesh.edgeIndexBuffer,
               item.mesh.edgeIndexCount > 0 {
                var outlineUniforms = ViewportUniforms(
                    modelMatrix: item.modelMatrix,
                    viewProjectionMatrix: viewProjection,
                    cameraPosition: cameraPosition,
                    baseColor: ViewportPalette.selection,
                    selection: SIMD4<Float>(0, 0, 0, 1)
                )
                encoder.setDepthStencilState(outlineDepthState)
                encoder.setVertexBuffer(item.mesh.vertexBuffer, offset: 0, index: 0)
                encoder.setVertexBytes(&outlineUniforms, length: MemoryLayout<ViewportUniforms>.stride, index: 2)
                encoder.setFragmentBytes(&outlineUniforms, length: MemoryLayout<ViewportUniforms>.stride, index: 2)
                encoder.drawIndexedPrimitives(
                    type: .line,
                    indexCount: item.mesh.edgeIndexCount,
                    indexType: .uint32,
                    indexBuffer: edgeIndexBuffer,
                    indexBufferOffset: 0
                )
                encoder.setDepthStencilState(depthState)
            }
        }
    }
}

final class ViewportCoordinator: NSObject {
    var renderer: ViewportRenderer?

    @objc func handlePan(_ gesture: UIPanGestureRecognizer) {
        guard let renderer, let view = gesture.view else { return }
        let translation = gesture.translation(in: view)
        renderer.camera.orbit(dxPixels: Float(translation.x), dyPixels: Float(translation.y))
        gesture.setTranslation(.zero, in: view)
        view.setNeedsDisplay()
    }

    @objc func handlePinch(_ gesture: UIPinchGestureRecognizer) {
        guard let renderer, let view = gesture.view else { return }
        renderer.camera.zoom(byScale: Float(gesture.scale))
        gesture.scale = 1
        view.setNeedsDisplay()
    }

    @objc func handleDoubleTap(_ gesture: UITapGestureRecognizer) {
        guard let renderer, let view = gesture.view else { return }
        renderer.camera.reset()
        view.setNeedsDisplay()
    }
}

/// SwiftUI bridge hosting the MetalKit viewport.
struct MetalViewportView: UIViewRepresentable {
    @ObservedObject var workspace: WorkspaceScene

    func makeCoordinator() -> ViewportCoordinator {
        ViewportCoordinator()
    }

    func makeUIView(context: Context) -> MTKView {
        let view = MTKView(frame: .zero, device: MTLCreateSystemDefaultDevice())
        view.backgroundColor = .black
        view.clearColor = MTLClearColorMake(0, 0, 0, 1)
        view.depthStencilPixelFormat = .depth32Float
        view.clearDepth = 1.0
        view.isPaused = true
        view.enableSetNeedsDisplay = true
        view.autoResizeDrawable = true

        guard let device = view.device,
              let renderer = ViewportRenderer(
                  device: device,
                  colorPixelFormat: view.colorPixelFormat,
                  camera: workspace.camera
              ) else {
            return view
        }
        context.coordinator.renderer = renderer
        view.delegate = renderer

        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(ViewportCoordinator.handlePan(_:)))
        view.addGestureRecognizer(pan)
        let pinch = UIPinchGestureRecognizer(target: context.coordinator, action: #selector(ViewportCoordinator.handlePinch(_:)))
        view.addGestureRecognizer(pinch)
        let doubleTap = UITapGestureRecognizer(target: context.coordinator, action: #selector(ViewportCoordinator.handleDoubleTap(_:)))
        doubleTap.numberOfTapsRequired = 2
        view.addGestureRecognizer(doubleTap)

        renderer.updateScene(workspace.renderObjects, selectedID: workspace.selectedID)
        view.setNeedsDisplay()
        return view
    }

    func updateUIView(_ view: MTKView, context: Context) {
        guard let renderer = context.coordinator.renderer else { return }
        renderer.updateScene(workspace.renderObjects, selectedID: workspace.selectedID)
        view.setNeedsDisplay()
    }
}

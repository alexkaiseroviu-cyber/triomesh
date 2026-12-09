import SwiftUI
import SceneKit

private enum StudioPalette {
    static let background = Color(red: 8.0 / 255.0, green: 9.0 / 255.0, blue: 11.0 / 255.0)
    static let panel = Color(red: 23.0 / 255.0, green: 25.0 / 255.0, blue: 29.0 / 255.0)
    static let accent = Color(red: 139.0 / 255.0, green: 92.0 / 255.0, blue: 246.0 / 255.0)
    static let secondary = Color(red: 161.0 / 255.0, green: 161.0 / 255.0, blue: 169.0 / 255.0)
}

@MainActor
final class WorkspaceScene: ObservableObject {
    let scene = SCNScene()
    let cameraNode = SCNNode()
    @Published private(set) var objectCount = 0
    private var nextObjectID = 1

    init() {
        scene.background.contents = UIColor(red: 0.035, green: 0.04, blue: 0.05, alpha: 1)
        let camera = SCNCamera()
        camera.fieldOfView = 45
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(0, 2.2, 8)
        cameraNode.look(at: SCNVector3(0, 0, 0))
        scene.rootNode.addChildNode(cameraNode)

        let ambient = SCNNode()
        let ambientLight = SCNLight()
        ambientLight.type = .ambient
        ambientLight.intensity = 450
        ambient.light = ambientLight
        scene.rootNode.addChildNode(ambient)

        let key = SCNNode()
        let keyLight = SCNLight()
        keyLight.type = .omni
        keyLight.intensity = 900
        keyLight.color = UIColor.white
        key.position = SCNVector3(4, 7, 6)
        key.light = keyLight
        scene.rootNode.addChildNode(key)

        addPrimitive(.box)
    }

    func addPrimitive(_ kind: PrimitiveKind) {
        let geometry: SCNGeometry
        switch kind {
        case .box:
            geometry = SCNBox(width: 1.6, height: 1.6, length: 1.6, chamferRadius: 0.035)
        case .sphere:
            geometry = SCNSphere(radius: 0.9)
        case .cone:
            geometry = SCNCone(topRadius: 0, bottomRadius: 0.9, height: 1.8)
        }
        let material = SCNMaterial()
        material.diffuse.contents = UIColor(red: 0.55, green: 0.36, blue: 0.95, alpha: 1)
        material.metalness.contents = 0.18
        material.roughness.contents = 0.32
        geometry.materials = [material]

        let node = SCNNode(geometry: geometry)
        node.name = "\(kind.title) \(nextObjectID)"
        let column = Float((objectCount % 3) - 1)
        let row = Float(objectCount / 3)
        node.position = SCNVector3(column * 2.0, row * 2.0, 0)
        node.castsShadow = true
        scene.rootNode.addChildNode(node)
        nextObjectID += 1
        objectCount += 1
    }

    func resetCamera() {
        cameraNode.position = SCNVector3(0, 2.2, 8)
        cameraNode.look(at: SCNVector3(0, 0, 0))
    }
}

private enum PrimitiveKind {
    case box, sphere, cone
    var title: String {
        switch self {
        case .box: return "Cube"
        case .sphere: return "Sphere"
        case .cone: return "Cone"
        }
    }
}

struct ContentView: View {
    @StateObject private var workspace = WorkspaceScene()

    var body: some View {
        VStack(spacing: 14) {
            header
            SceneView(
                scene: workspace.scene,
                pointOfView: workspace.cameraNode,
                options: [.allowsCameraControl, .autoenablesDefaultLighting]
            )
            .background(StudioPalette.panel)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(alignment: .bottom) {
                Text("DRAG TO ORBIT  ·  PINCH TO ZOOM")
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .tracking(1)
                    .foregroundStyle(StudioPalette.secondary)
                    .padding(.bottom, 12)
                    .allowsHitTesting(false)
            }
            toolbar
            HStack {
                Text("NATIVE SCENEKIT")
                Spacer()
                Text("\(workspace.objectCount) OBJECT(S)")
            }
            .font(.system(size: 9, weight: .medium, design: .monospaced))
            .tracking(0.8)
            .foregroundStyle(StudioPalette.secondary)
        }
        .padding(16)
        .background(StudioPalette.background.ignoresSafeArea())
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text("TRIOMESH")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .tracking(0.5)
                    .foregroundStyle(.white)
                Text("iOS · MODELING")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .tracking(1.5)
                    .foregroundStyle(StudioPalette.accent)
            }
            Spacer()
            Text("OBJECT MODE")
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundStyle(StudioPalette.secondary)
        }
    }

    private var toolbar: some View {
        HStack(spacing: 8) {
            primitiveButton(.box)
            primitiveButton(.sphere)
            primitiveButton(.cone)
            Button(action: workspace.resetCamera) {
                Image(systemName: "viewfinder")
                    .font(.system(size: 15, weight: .semibold))
                    .frame(width: 48, height: 44)
                    .foregroundStyle(.white)
                    .background(StudioPalette.panel, in: RoundedRectangle(cornerRadius: 10))
            }
            .accessibilityLabel("Reset camera")
        }
    }

    private func primitiveButton(_ kind: PrimitiveKind) -> some View {
        Button { workspace.addPrimitive(kind) } label: {
            Text("+ " + kind.title)
                .font(.system(size: 12, weight: .semibold))
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .foregroundStyle(.white)
                .background(StudioPalette.accent, in: RoundedRectangle(cornerRadius: 10))
        }
        .accessibilityLabel("Add " + kind.title)
    }
}

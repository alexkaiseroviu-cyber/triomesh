import SwiftUI
import SceneKit
import UIKit

private enum StudioPalette {
    static let background = Color(red: 8.0 / 255.0, green: 9.0 / 255.0, blue: 11.0 / 255.0)
    static let panel = Color(red: 23.0 / 255.0, green: 25.0 / 255.0, blue: 29.0 / 255.0)
    static let raised = Color(red: 32.0 / 255.0, green: 35.0 / 255.0, blue: 40.0 / 255.0)
    static let accent = Color(red: 139.0 / 255.0, green: 92.0 / 255.0, blue: 246.0 / 255.0)
    static let secondary = Color(red: 161.0 / 255.0, green: 161.0 / 255.0, blue: 169.0 / 255.0)
}

struct SceneObject: Identifiable, Equatable {
    let id: UUID
    var name: String
    var kind: PrimitiveKind
}

enum PrimitiveKind: String, CaseIterable {
    case box, sphere, cone

    var title: String {
        switch self {
        case .box: return "Cube"
        case .sphere: return "Sphere"
        case .cone: return "Cone"
        }
    }

    var symbol: String {
        switch self {
        case .box: return "cube"
        case .sphere: return "sphere"
        case .cone: return "cone"
        }
    }
}

@MainActor
final class WorkspaceScene: ObservableObject {
    let scene = SCNScene()
    let cameraNode = SCNNode()
    @Published private(set) var objects: [SceneObject] = []
    @Published private(set) var selectedID: UUID?
    private var nodes: [UUID: SCNNode] = [:]
    private var nextObjectID = 1

    var selectedObject: SceneObject? {
        objects.first { $0.id == selectedID }
    }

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

    fileprivate func addPrimitive(_ kind: PrimitiveKind) {
        let id = UUID()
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
        let name = "\(kind.title) \(nextObjectID)"
        node.name = id.uuidString
        let column = Float((objects.count % 3) - 1)
        let row = Float(objects.count / 3)
        node.position = SCNVector3(column * 2.0, row * 2.0, 0)
        node.castsShadow = true
        scene.rootNode.addChildNode(node)

        nodes[id] = node
        objects.append(SceneObject(id: id, name: name, kind: kind))
        selectedID = id
        nextObjectID += 1
    }

    func select(_ id: UUID) {
        guard nodes[id] != nil else { return }
        selectedID = id
    }

    func renameSelected(_ name: String) {
        guard let id = selectedID,
              let index = objects.firstIndex(where: { $0.id == id }) else { return }
        objects[index].name = name
    }

    func duplicateSelected() {
        guard let id = selectedID,
              let source = nodes[id],
              let item = objects.first(where: { $0.id == id }) else { return }
        let newID = UUID()
        let copy = source.clone()
        copy.name = newID.uuidString
        copy.position.x += 1.0
        scene.rootNode.addChildNode(copy)
        nodes[newID] = copy
        objects.append(SceneObject(id: newID, name: item.name + " Copy", kind: item.kind))
        selectedID = newID
    }

    func deleteSelected() {
        guard let id = selectedID, let node = nodes.removeValue(forKey: id) else { return }
        node.removeFromParentNode()
        objects.removeAll { $0.id == id }
        selectedID = objects.last?.id
    }

    func resetCamera() {
        cameraNode.position = SCNVector3(0, 2.2, 8)
        cameraNode.look(at: SCNVector3(0, 0, 0))
    }
}

struct ContentView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @StateObject private var workspace = WorkspaceScene()
    @State private var inspectorPresented = false

    var body: some View {
        VStack(spacing: 12) {
            header
            if horizontalSizeClass == .regular {
                HStack(spacing: 12) {
                    hierarchy
                        .frame(width: 190)
                    viewportColumn
                    inspector
                        .frame(width: 220)
                }
            } else {
                viewportColumn
                compactObjectStrip
            }
            footer
        }
        .padding(14)
        .background(StudioPalette.background.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .sheet(isPresented: $inspectorPresented) {
            inspector
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text("TRIOMESH")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .tracking(0.5)
                    .foregroundStyle(.white)
                Text("iOS · MODELING WORKSPACE")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .tracking(1.2)
                    .foregroundStyle(StudioPalette.accent)
            }
            Spacer()
            if horizontalSizeClass != .regular {
                Button {
                    inspectorPresented = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(width: 42, height: 42)
                        .background(StudioPalette.panel, in: RoundedRectangle(cornerRadius: 10))
                }
                .accessibilityLabel("Open object inspector")
            } else {
                Text("OBJECT MODE")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(StudioPalette.secondary)
            }
        }
    }

    private var viewportColumn: some View {
        VStack(spacing: 10) {
            SceneView(
                scene: workspace.scene,
                pointOfView: workspace.cameraNode,
                options: [.allowsCameraControl, .autoenablesDefaultLighting]
            )
            .background(StudioPalette.panel)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(alignment: .bottom) {
                Text("DRAG TO ORBIT  ·  PINCH TO ZOOM")
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .tracking(1)
                    .foregroundStyle(StudioPalette.secondary)
                    .padding(.bottom, 12)
                    .allowsHitTesting(false)
            }
            .frame(minHeight: 240)
            toolbar
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var toolbar: some View {
        HStack(spacing: 7) {
            ForEach(PrimitiveKind.allCases, id: \.self) { kind in
                Button {
                    workspace.addPrimitive(kind)
                } label: {
                    Label(kind.title, systemImage: kind.symbol)
                        .font(.system(size: 11, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .frame(height: 42)
                        .foregroundStyle(.white)
                        .background(StudioPalette.accent, in: RoundedRectangle(cornerRadius: 9))
                }
                .accessibilityLabel("Add " + kind.title)
            }
            Button(action: workspace.resetCamera) {
                Image(systemName: "viewfinder")
                    .font(.system(size: 15, weight: .semibold))
                    .frame(width: 42, height: 42)
                    .foregroundStyle(.white)
                    .background(StudioPalette.panel, in: RoundedRectangle(cornerRadius: 9))
            }
            .accessibilityLabel("Reset camera")
        }
    }

    private var hierarchy: some View {
        VStack(alignment: .leading, spacing: 10) {
            panelHeading("SCENE", detail: "\(workspace.objects.count) ITEMS")
            ScrollView {
                VStack(spacing: 4) {
                    ForEach(workspace.objects) { item in
                        Button {
                            workspace.select(item.id)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: item.kind.symbol)
                                    .frame(width: 18)
                                Text(item.name)
                                    .lineLimit(1)
                                Spacer(minLength: 0)
                            }
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(workspace.selectedID == item.id ? .white : StudioPalette.secondary)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 10)
                            .background(
                                workspace.selectedID == item.id ? StudioPalette.accent.opacity(0.28) : Color.clear,
                                in: RoundedRectangle(cornerRadius: 7)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .background(StudioPalette.panel, in: RoundedRectangle(cornerRadius: 12))
    }

    private var inspector: some View {
        VStack(alignment: .leading, spacing: 12) {
            panelHeading("INSPECTOR", detail: "OBJECT")
            if let item = workspace.selectedObject {
                Text("NAME")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(StudioPalette.secondary)
                TextField("Object name", text: Binding(
                    get: { workspace.selectedObject?.name ?? item.name },
                    set: { workspace.renameSelected($0) }
                ))
                .font(.system(size: 12))
                .textFieldStyle(.roundedBorder)

                Text("TYPE")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(StudioPalette.secondary)
                Text(item.kind.title.uppercased())
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.white)

                Divider().overlay(StudioPalette.secondary.opacity(0.25))
                Button(action: workspace.duplicateSelected) {
                    Label("Duplicate", systemImage: "plus.square.on.square")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                Button(role: .destructive, action: workspace.deleteSelected) {
                    Label("Delete object", systemImage: "trash")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                Spacer(minLength: 0)
            } else {
                Text("Select an object in the scene hierarchy.")
                    .font(.system(size: 12))
                    .foregroundStyle(StudioPalette.secondary)
                Spacer()
            }
        }
        .font(.system(size: 12))
        .buttonStyle(.plain)
        .padding(12)
        .background(StudioPalette.panel, in: RoundedRectangle(cornerRadius: 12))
    }

    private var compactObjectStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 7) {
                ForEach(workspace.objects) { item in
                    Button {
                        workspace.select(item.id)
                    } label: {
                        Text(item.name)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(workspace.selectedID == item.id ? .white : StudioPalette.secondary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(
                                workspace.selectedID == item.id ? StudioPalette.accent.opacity(0.3) : StudioPalette.panel,
                                in: Capsule()
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var footer: some View {
        HStack {
            Text("SCENEKIT VIEWPORT")
            Spacer()
            Text("\(workspace.objects.count) OBJECT(S)")
        }
        .font(.system(size: 9, weight: .medium, design: .monospaced))
        .tracking(0.8)
        .foregroundStyle(StudioPalette.secondary)
    }

    private func panelHeading(_ title: String, detail: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .tracking(0.8)
            Spacer(minLength: 4)
            Text(detail)
                .font(.system(size: 8, weight: .medium, design: .monospaced))
                .foregroundStyle(StudioPalette.secondary)
        }
        .foregroundStyle(.white)
    }
}

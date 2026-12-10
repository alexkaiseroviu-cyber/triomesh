import SwiftUI
import SceneKit
import UIKit
import UniformTypeIdentifiers

private enum StudioPalette {
    static let background = Color(red: 8.0 / 255.0, green: 9.0 / 255.0, blue: 11.0 / 255.0)
    static let panel = Color(red: 23.0 / 255.0, green: 25.0 / 255.0, blue: 29.0 / 255.0)
    static let raised = Color(red: 32.0 / 255.0, green: 35.0 / 255.0, blue: 40.0 / 255.0)
    static let accent = Color(red: 214.0 / 255.0, green: 189.0 / 255.0, blue: 138.0 / 255.0)
    static let active = Color(red: 197.0 / 255.0, green: 164.0 / 255.0, blue: 109.0 / 255.0)
    static let secondary = Color(red: 174.0 / 255.0, green: 180.0 / 255.0, blue: 188.0 / 255.0)
}

private extension UTType {
    static let triomeshProject = UTType(exportedAs: "com.triomesh.project", conformingTo: .json)
}

struct Vector3Value: Codable, Equatable {
    var x: Float
    var y: Float
    var z: Float

    static let zero = Vector3Value(x: 0, y: 0, z: 0)
    static let one = Vector3Value(x: 1, y: 1, z: 1)

    func value(at axis: Int) -> Float {
        switch axis {
        case 0: x
        case 1: y
        default: z
        }
    }

    mutating func set(_ value: Float, at axis: Int) {
        switch axis {
        case 0: x = value
        case 1: y = value
        default: z = value
        }
    }

    var isFinite: Bool {
        x.isFinite && y.isFinite && z.isFinite
    }
}

enum PrimitiveKind: String, CaseIterable, Codable, Identifiable {
    case box
    case sphere
    case cone

    var id: String { rawValue }

    var title: String {
        switch self {
        case .box: "Cube"
        case .sphere: "Sphere"
        case .cone: "Cone"
        }
    }

    var symbol: String {
        switch self {
        case .box: "cube"
        case .sphere: "sphere"
        case .cone: "cone"
        }
    }
}

struct SceneObject: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    var kind: PrimitiveKind
    var position: Vector3Value
    var rotation: Vector3Value
    var scale: Vector3Value

    init(
        id: UUID = UUID(),
        name: String,
        kind: PrimitiveKind,
        position: Vector3Value = .zero,
        rotation: Vector3Value = .zero,
        scale: Vector3Value = .one
    ) {
        self.id = id
        self.name = name
        self.kind = kind
        self.position = position
        self.rotation = rotation
        self.scale = scale
    }
}

struct ProjectMetadata: Codable {
    var selectedObjectID: UUID?
}

struct ProjectScene: Codable {
    var objects: [SceneObject]
}

struct TriomeshProject: Codable {
    static let currentVersion = 1

    var format: String
    var version: Int
    var metadata: ProjectMetadata
    var scene: ProjectScene

    var objects: [SceneObject] {
        get { scene.objects }
        set { scene.objects = newValue }
    }

    var selectedObjectID: UUID? {
        get { metadata.selectedObjectID }
        set { metadata.selectedObjectID = newValue }
    }

    init(format: String, version: Int, objects: [SceneObject], selectedObjectID: UUID?) {
        self.format = format
        self.version = version
        self.metadata = ProjectMetadata(selectedObjectID: selectedObjectID)
        self.scene = ProjectScene(objects: objects)
    }

    static var empty: TriomeshProject {
        TriomeshProject(
            format: "triomesh-project",
            version: currentVersion,
            objects: [],
            selectedObjectID: nil
        )
    }

    func validated() throws -> TriomeshProject {
        guard format == "triomesh-project", version == Self.currentVersion else {
            throw ProjectError.unsupportedVersion
        }
        guard objects.count <= 10_000 else {
            throw ProjectError.tooManyObjects
        }

        var seen = Set<UUID>()
        for object in objects {
            guard seen.insert(object.id).inserted,
                  !object.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  object.name.count <= 128,
                  object.position.isFinite,
                  object.rotation.isFinite,
                  object.scale.isFinite,
                  object.scale.x > 0, object.scale.y > 0, object.scale.z > 0,
                  object.scale.x <= 100, object.scale.y <= 100, object.scale.z <= 100 else {
                throw ProjectError.invalidScene
            }
        }
        return self
    }
}

enum ProjectError: LocalizedError {
    case unsupportedVersion
    case tooManyObjects
    case invalidScene
    case unreadableFile

    var errorDescription: String? {
        switch self {
        case .unsupportedVersion:
            "This project uses an unsupported TRIOMESH file version."
        case .tooManyObjects:
            "This project exceeds the supported object limit."
        case .invalidScene:
            "The project contains invalid object data."
        case .unreadableFile:
            "The selected file could not be read."
        }
    }
}

struct TriomeshProjectDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.triomeshProject, .json] }
    static var writableContentTypes: [UTType] { [.triomeshProject] }

    var project: TriomeshProject

    init(project: TriomeshProject) {
        self.project = project
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw ProjectError.unreadableFile
        }
        project = try JSONDecoder().decode(TriomeshProject.self, from: data).validated()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(project.validated())
        return FileWrapper(regularFileWithContents: data)
    }
}

enum TransformChannel: String, CaseIterable, Identifiable {
    case position = "POSITION"
    case rotation = "ROTATION"
    case scale = "SCALE"

    var id: String { rawValue }

    var range: ClosedRange<Double> {
        switch self {
        case .position: -10...10
        case .rotation: -180...180
        case .scale: 0.1...5
        }
    }

    var suffix: String {
        switch self {
        case .position: "m"
        case .rotation: "°"
        case .scale: "×"
        }
    }
}

@MainActor
final class WorkspaceScene: ObservableObject {
    let scene = SCNScene()
    let cameraNode = SCNNode()

    @Published private(set) var objects: [SceneObject] = []
    @Published private(set) var selectedID: UUID?
    @Published private(set) var canUndo = false
    @Published private(set) var canRedo = false
    @Published private(set) var lastSavedAt: Date?
    @Published private(set) var autosaveError: String?

    private var nodes: [UUID: SCNNode] = [:]
    private var nextObjectID = 1
    private var undoStack: [WorkspaceSnapshot] = []
    private var redoStack: [WorkspaceSnapshot] = []
    private var isContinuousEdit = false
    private var autosaveTask: Task<Void, Never>?

    private struct WorkspaceSnapshot {
        let objects: [SceneObject]
        let selectedID: UUID?
    }

    private var autosaveURL: URL {
        let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("TRIOMESH", isDirectory: true)
        return directory.appendingPathComponent("Autosave.triomesh")
    }

    var selectedObject: SceneObject? {
        objects.first { $0.id == selectedID }
    }

    init() {
        configureScene()
        if let project = loadAutosave() {
            apply(project, registerUndo: false)
        } else {
            addPrimitive(.box, registerUndo: false)
        }
    }

    private func configureScene() {
        scene.background.contents = UIColor(red: 0.035, green: 0.04, blue: 0.05, alpha: 1)

        let camera = SCNCamera()
        camera.fieldOfView = 42
        camera.zNear = 0.01
        camera.zFar = 10_000
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(0, 2.4, 8.5)
        cameraNode.look(at: SCNVector3(0, 0, 0))
        scene.rootNode.addChildNode(cameraNode)

        let ambient = SCNNode()
        let ambientLight = SCNLight()
        ambientLight.type = .ambient
        ambientLight.intensity = 520
        ambient.light = ambientLight
        scene.rootNode.addChildNode(ambient)

        let key = SCNNode()
        let keyLight = SCNLight()
        keyLight.type = .omni
        keyLight.intensity = 1_000
        keyLight.color = UIColor.white
        key.position = SCNVector3(4, 7, 6)
        key.light = keyLight
        scene.rootNode.addChildNode(key)

        let fill = SCNNode()
        let fillLight = SCNLight()
        fillLight.type = .directional
        fillLight.intensity = 260
        fillLight.color = UIColor(red: 0.72, green: 0.78, blue: 0.88, alpha: 1)
        fill.position = SCNVector3(-5, 3, -4)
        fill.light = fillLight
        scene.rootNode.addChildNode(fill)
    }

    private func geometry(for kind: PrimitiveKind) -> SCNGeometry {
        switch kind {
        case .box:
            SCNBox(width: 1.6, height: 1.6, length: 1.6, chamferRadius: 0.025)
        case .sphere:
            SCNSphere(radius: 0.9)
        case .cone:
            SCNCone(topRadius: 0, bottomRadius: 0.9, height: 1.8)
        }
    }

    private func makeNode(for object: SceneObject) -> SCNNode {
        let geometry = geometry(for: object.kind)
        let material = SCNMaterial()
        material.diffuse.contents = UIColor(red: 0.84, green: 0.74, blue: 0.54, alpha: 1)
        material.metalness.contents = 0.22
        material.roughness.contents = 0.3
        material.lightingModel = .physicallyBased
        geometry.materials = [material]

        let node = SCNNode(geometry: geometry)
        node.name = object.id.uuidString
        node.position = SCNVector3(object.position.x, object.position.y, object.position.z)
        node.eulerAngles = SCNVector3(
            object.rotation.x * .pi / 180,
            object.rotation.y * .pi / 180,
            object.rotation.z * .pi / 180
        )
        node.scale = SCNVector3(object.scale.x, object.scale.y, object.scale.z)
        node.castsShadow = true
        return node
    }

    private func registerUndoSnapshot() {
        guard !isContinuousEdit else { return }
        undoStack.append(WorkspaceSnapshot(objects: objects, selectedID: selectedID))
        if undoStack.count > 100 {
            undoStack.removeFirst(undoStack.count - 100)
        }
        redoStack.removeAll(keepingCapacity: true)
        updateHistoryAvailability()
    }

    private func updateHistoryAvailability() {
        canUndo = !undoStack.isEmpty
        canRedo = !redoStack.isEmpty
    }

    private func rebuildScene() {
        for node in nodes.values {
            node.removeFromParentNode()
        }
        nodes.removeAll(keepingCapacity: true)

        for object in objects {
            let node = makeNode(for: object)
            scene.rootNode.addChildNode(node)
            nodes[object.id] = node
        }
    }

    private func apply(_ project: TriomeshProject, registerUndo: Bool) {
        if registerUndo {
            registerUndoSnapshot()
        }
        objects = project.objects
        selectedID = project.selectedObjectID.flatMap { id in
            objects.contains(where: { $0.id == id }) ? id : nil
        } ?? objects.last?.id
        nextObjectID = objects.count + 1
        rebuildScene()
        updateHistoryAvailability()
        scheduleAutosave()
    }

    func currentProject() -> TriomeshProject {
        TriomeshProject(
            format: "triomesh-project",
            version: TriomeshProject.currentVersion,
            objects: objects,
            selectedObjectID: selectedID
        )
    }

    func importProject(from data: Data) throws {
        let project = try JSONDecoder().decode(TriomeshProject.self, from: data).validated()
        apply(project, registerUndo: true)
    }

    func addPrimitive(_ kind: PrimitiveKind) {
        addPrimitive(kind, registerUndo: true)
    }

    private func addPrimitive(_ kind: PrimitiveKind, registerUndo: Bool) {
        if registerUndo {
            registerUndoSnapshot()
        }

        let id = UUID()
        let column = Float((objects.count % 3) - 1)
        let row = Float(objects.count / 3)
        let object = SceneObject(
            id: id,
            name: "\(kind.title) \(nextObjectID)",
            kind: kind,
            position: Vector3Value(x: column * 2, y: row * 2, z: 0)
        )
        let node = makeNode(for: object)
        scene.rootNode.addChildNode(node)
        nodes[id] = node
        objects.append(object)
        selectedID = id
        nextObjectID += 1
        updateHistoryAvailability()
        scheduleAutosave()
    }

    func select(_ id: UUID) {
        guard nodes[id] != nil, selectedID != id else { return }
        selectedID = id
        scheduleAutosave()
    }

    func renameSelected(_ name: String) {
        guard let id = selectedID,
              let index = objects.firstIndex(where: { $0.id == id }) else { return }
        let cleaned = String(name.prefix(128))
        guard !cleaned.isEmpty, objects[index].name != cleaned else { return }

        registerUndoSnapshot()
        objects[index].name = cleaned
        scheduleAutosave()
    }

    func duplicateSelected() {
        guard let id = selectedID,
              let source = objects.first(where: { $0.id == id }) else { return }
        registerUndoSnapshot()

        var copy = source
        copy.id = UUID()
        copy.name = String((source.name + " Copy").prefix(128))
        copy.position.x += 1
        let node = makeNode(for: copy)
        scene.rootNode.addChildNode(node)
        nodes[copy.id] = node
        objects.append(copy)
        selectedID = copy.id
        nextObjectID += 1
        updateHistoryAvailability()
        scheduleAutosave()
    }

    func deleteSelected() {
        guard let id = selectedID, let node = nodes[id] else { return }
        registerUndoSnapshot()
        nodes.removeValue(forKey: id)
        node.removeFromParentNode()
        objects.removeAll { $0.id == id }
        selectedID = objects.last?.id
        updateHistoryAvailability()
        scheduleAutosave()
    }

    func transformValue(id: UUID, channel: TransformChannel, axis: Int) -> Float {
        guard let object = objects.first(where: { $0.id == id }) else { return 0 }
        switch channel {
        case .position: return object.position.value(at: axis)
        case .rotation: return object.rotation.value(at: axis)
        case .scale: return object.scale.value(at: axis)
        }
    }

    func beginContinuousEdit() {
        guard !isContinuousEdit else { return }
        registerUndoSnapshot()
        isContinuousEdit = true
    }

    func endContinuousEdit() {
        isContinuousEdit = false
        scheduleAutosave()
    }

    func setTransform(id: UUID, channel: TransformChannel, axis: Int, value: Float) {
        guard value.isFinite,
              let index = objects.firstIndex(where: { $0.id == id }),
              let node = nodes[id] else { return }

        switch channel {
        case .position:
            objects[index].position.set(value, at: axis)
            node.position = SCNVector3(
                objects[index].position.x,
                objects[index].position.y,
                objects[index].position.z
            )
        case .rotation:
            objects[index].rotation.set(value, at: axis)
            node.eulerAngles = SCNVector3(
                objects[index].rotation.x * .pi / 180,
                objects[index].rotation.y * .pi / 180,
                objects[index].rotation.z * .pi / 180
            )
        case .scale:
            objects[index].scale.set(max(0.1, min(value, 5)), at: axis)
            node.scale = SCNVector3(
                objects[index].scale.x,
                objects[index].scale.y,
                objects[index].scale.z
            )
        }
    }

    func undo() {
        guard let snapshot = undoStack.popLast() else { return }
        redoStack.append(WorkspaceSnapshot(objects: objects, selectedID: selectedID))
        restore(snapshot)
    }

    func redo() {
        guard let snapshot = redoStack.popLast() else { return }
        undoStack.append(WorkspaceSnapshot(objects: objects, selectedID: selectedID))
        restore(snapshot)
    }

    private func restore(_ snapshot: WorkspaceSnapshot) {
        objects = snapshot.objects
        selectedID = snapshot.selectedID
        nextObjectID = objects.count + 1
        rebuildScene()
        updateHistoryAvailability()
        scheduleAutosave()
    }

    func resetCamera() {
        cameraNode.position = SCNVector3(0, 2.4, 8.5)
        cameraNode.look(at: SCNVector3(0, 0, 0))
    }

    private func loadAutosave() -> TriomeshProject? {
        guard let data = try? Data(contentsOf: autosaveURL),
              let project = try? JSONDecoder().decode(TriomeshProject.self, from: data),
              let validated = try? project.validated() else {
            return nil
        }
        return validated
    }

    private func scheduleAutosave() {
        autosaveTask?.cancel()
        autosaveTask = Task { [weak self] in
            do {
                try await Task.sleep(for: .milliseconds(350))
            } catch {
                return
            }
            self?.persistAutosave()
        }
    }

    func flushAutosave() {
        autosaveTask?.cancel()
        autosaveTask = nil
        persistAutosave()
    }

    private func persistAutosave() {
        do {
            let directory = autosaveURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(
                at: directory,
                withIntermediateDirectories: true
            )
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys]
            let data = try encoder.encode(currentProject().validated())
            try data.write(to: autosaveURL, options: .atomic)
            lastSavedAt = Date()
            autosaveError = nil
        } catch {
            autosaveError = error.localizedDescription
        }
    }
}

struct ContentView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var workspace = WorkspaceScene()
    @State private var inspectorPresented = false
    @State private var isImporting = false
    @State private var isExporting = false
    @State private var exportDocument = TriomeshProjectDocument(project: .empty)
    @State private var showingAlert = false
    @State private var alertTitle = "TRIOMESH"
    @State private var alertMessage = ""

    var body: some View {
        VStack(spacing: 12) {
            header
            if horizontalSizeClass == .regular {
                HStack(spacing: 12) {
                    hierarchy.frame(width: 205)
                    viewportColumn
                    inspector.frame(width: 260)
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
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                workspace.flushAutosave()
            }
        }
        .onDisappear {
            workspace.flushAutosave()
        }
        .sheet(isPresented: $inspectorPresented) {
            inspector
                .padding(14)
                .background(StudioPalette.background.ignoresSafeArea())
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .fileImporter(
            isPresented: $isImporting,
            allowedContentTypes: [.triomeshProject, .json],
            allowsMultipleSelection: false
        ) { result in
            importResult(result)
        }
        .fileExporter(
            isPresented: $isExporting,
            document: exportDocument,
            contentType: .triomeshProject,
            defaultFilename: "TRIOMESH-Project"
        ) { result in
            switch result {
            case .success:
                presentAlert("Project exported", "The TRIOMESH project was saved successfully.")
            case .failure(let error):
                presentAlert("Export failed", error.localizedDescription)
            }
        }
        .alert(alertTitle, isPresented: $showingAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(alertMessage)
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("TRIOMESH")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .tracking(0.7)
                    .foregroundStyle(.white)
                Text("IOS · 3D MODELING STUDIO")
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .tracking(1.15)
                    .foregroundStyle(StudioPalette.accent)
            }

            Spacer(minLength: 4)

            Button {
                workspace.undo()
            } label: {
                Image(systemName: "arrow.uturn.backward")
                    .frame(width: 38, height: 38)
                    .background(StudioPalette.panel, in: RoundedRectangle(cornerRadius: 10))
            }
            .disabled(!workspace.canUndo)
            .accessibilityLabel("Undo")

            Button {
                workspace.redo()
            } label: {
                Image(systemName: "arrow.uturn.forward")
                    .frame(width: 38, height: 38)
                    .background(StudioPalette.panel, in: RoundedRectangle(cornerRadius: 10))
            }
            .disabled(!workspace.canRedo)
            .accessibilityLabel("Redo")

            Menu {
                Button {
                    isImporting = true
                } label: {
                    Label("Open Project…", systemImage: "folder")
                }
                Button {
                    exportDocument = TriomeshProjectDocument(project: workspace.currentProject())
                    isExporting = true
                } label: {
                    Label("Save Project As…", systemImage: "square.and.arrow.down")
                }
                Divider()
                Button {
                    workspace.resetCamera()
                } label: {
                    Label("Reset View", systemImage: "viewfinder")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 16, weight: .semibold))
                    .frame(width: 38, height: 38)
                    .background(StudioPalette.panel, in: RoundedRectangle(cornerRadius: 10))
            }
            .accessibilityLabel("Project actions")

            if horizontalSizeClass != .regular {
                Button {
                    inspectorPresented = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(width: 38, height: 38)
                        .background(StudioPalette.panel, in: RoundedRectangle(cornerRadius: 10))
                }
                .accessibilityLabel("Open object inspector")
            }
        }
        .foregroundStyle(.white)
    }

    private var viewportColumn: some View {
        VStack(spacing: 10) {
            SceneView(
                scene: workspace.scene,
                pointOfView: workspace.cameraNode,
                options: [.allowsCameraControl]
            )
            .background(StudioPalette.panel)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(alignment: .topLeading) {
                Text("PERSPECTIVE")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .tracking(1)
                    .foregroundStyle(StudioPalette.secondary)
                    .padding(12)
                    .allowsHitTesting(false)
            }
            .overlay(alignment: .bottom) {
                Text("DRAG TO ORBIT  ·  PINCH TO ZOOM")
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .tracking(0.8)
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
            ForEach(PrimitiveKind.allCases) { kind in
                Button {
                    workspace.addPrimitive(kind)
                } label: {
                    Label(kind.title, systemImage: kind.symbol)
                        .font(.system(size: 11, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .frame(height: 42)
                        .foregroundStyle(StudioPalette.background)
                        .background(StudioPalette.accent, in: RoundedRectangle(cornerRadius: 9))
                }
                .accessibilityLabel("Add \(kind.title)")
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
                LazyVStack(spacing: 4) {
                    ForEach(workspace.objects) { item in
                        Button {
                            workspace.select(item.id)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: item.kind.symbol)
                                    .frame(width: 18)
                                Text(item.name).lineLimit(1)
                                Spacer(minLength: 0)
                            }
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(workspace.selectedID == item.id ? .white : StudioPalette.secondary)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 10)
                            .background(
                                workspace.selectedID == item.id ? StudioPalette.active.opacity(0.28) : Color.clear,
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

                TextField(
                    "Object name",
                    text: Binding(
                        get: { workspace.selectedObject?.name ?? item.name },
                        set: { workspace.renameSelected($0) }
                    ),
                    onEditingChanged: { editing in
                        if editing {
                            workspace.beginContinuousEdit()
                        } else {
                            workspace.endContinuousEdit()
                        }
                    }
                )
                .font(.system(size: 12))
                .textFieldStyle(.roundedBorder)

                HStack {
                    Text("TYPE")
                    Spacer()
                    Text(item.kind.title.uppercased())
                        .foregroundStyle(StudioPalette.accent)
                }
                .font(.system(size: 10, weight: .semibold, design: .monospaced))

                Divider().overlay(StudioPalette.secondary.opacity(0.25))

                ForEach(TransformChannel.allCases) { channel in
                    transformControls(for: item, channel: channel)
                }

                Divider().overlay(StudioPalette.secondary.opacity(0.25))

                HStack(spacing: 8) {
                    Button(action: workspace.duplicateSelected) {
                        Label("Duplicate", systemImage: "plus.square.on.square")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(StudioPalette.accent)

                    Button(role: .destructive, action: workspace.deleteSelected) {
                        Image(systemName: "trash")
                            .frame(width: 38, height: 32)
                    }
                    .buttonStyle(.bordered)
                    .accessibilityLabel("Delete object")
                }
                Spacer(minLength: 0)
            } else {
                ContentUnavailableView(
                    "No Selection",
                    systemImage: "cube.transparent",
                    description: Text("Select an object in the scene hierarchy.")
                )
                Spacer()
            }
        }
        .font(.system(size: 12))
        .buttonStyle(.plain)
        .padding(12)
        .background(StudioPalette.panel, in: RoundedRectangle(cornerRadius: 12))
    }

    private func transformControls(for item: SceneObject, channel: TransformChannel) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(channel.rawValue)
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .tracking(0.8)
                .foregroundStyle(StudioPalette.secondary)

            ForEach(0..<3, id: \.self) { axis in
                HStack(spacing: 8) {
                    Text(["X", "Y", "Z"][axis])
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(StudioPalette.secondary)
                        .frame(width: 12)

                    Slider(
                        value: Binding(
                            get: {
                                Double(workspace.transformValue(id: item.id, channel: channel, axis: axis))
                            },
                            set: {
                                workspace.setTransform(id: item.id, channel: channel, axis: axis, value: Float($0))
                            }
                        ),
                        in: channel.range,
                        onEditingChanged: { editing in
                            if editing {
                                workspace.beginContinuousEdit()
                            } else {
                                workspace.endContinuousEdit()
                            }
                        }
                    )
                    .tint(StudioPalette.active)

                    let value = Double(workspace.transformValue(id: item.id, channel: channel, axis: axis))
                    Text((channel == .rotation ? String(format: "%.0f", value) : String(format: "%.2f", value)) + channel.suffix)
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white)
                    .frame(width: 48, alignment: .trailing)
                    .monospacedDigit()
                }
            }
        }
    }

    private var compactObjectStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 7) {
                ForEach(workspace.objects) { item in
                    Button {
                        workspace.select(item.id)
                    } label: {
                        Label(item.name, systemImage: item.kind.symbol)
                            .font(.system(size: 10, weight: .semibold))
                            .lineLimit(1)
                            .foregroundStyle(workspace.selectedID == item.id ? .white : StudioPalette.secondary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(
                                workspace.selectedID == item.id ? StudioPalette.active.opacity(0.3) : StudioPalette.panel,
                                in: Capsule()
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(workspace.autosaveError == nil ? StudioPalette.active : .red)
                .frame(width: 6, height: 6)
            Text(workspace.autosaveError == nil
                 ? (workspace.lastSavedAt == nil ? "LOCAL AUTOSAVE READY" : "SAVED LOCALLY")
                 : "AUTOSAVE ERROR")
            Spacer()
            Text("\(workspace.objects.count) OBJECT\(workspace.objects.count == 1 ? "" : "S")")
        }
        .font(.system(size: 9, weight: .medium, design: .monospaced))
        .tracking(0.7)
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

    private func importResult(_ result: Result<[URL], Error>) {
        do {
            let urls = try result.get()
            guard let url = urls.first else { return }
            let hasAccess = url.startAccessingSecurityScopedResource()
            defer {
                if hasAccess {
                    url.stopAccessingSecurityScopedResource()
                }
            }
            let data = try Data(contentsOf: url)
            try workspace.importProject(from: data)
            presentAlert("Project opened", "The TRIOMESH project was loaded successfully.")
        } catch {
            presentAlert("Import failed", error.localizedDescription)
        }
    }

    private func presentAlert(_ title: String, _ message: String) {
        alertTitle = title
        alertMessage = message
        showingAlert = true
    }
}

import XCTest
@testable import TRIOMESH

@MainActor
final class WorkspaceSceneTests: XCTestCase {
    private func makeEmptyProjectData() throws -> Data {
        try JSONEncoder().encode(TriomeshProject.empty)
    }

    private func makeWorkspace() throws -> WorkspaceScene {
        let workspace = WorkspaceScene()
        try workspace.importProject(from: try makeEmptyProjectData())
        return workspace
    }

    func testProjectValidationRejectsUnsupportedVersions() {
        var project = TriomeshProject.empty
        project.version = 99
        XCTAssertThrowsError(try project.validated())
    }

    func testProjectValidationRejectsInvalidObjects() {
        var project = TriomeshProject.empty
        var object = SceneObject(name: "Cube", kind: .box)
        object.scale = Vector3Value(x: 0, y: 1, z: 1)
        project.objects = [object]
        XCTAssertThrowsError(try project.validated())

        project = TriomeshProject.empty
        var rotated = SceneObject(name: "Cube", kind: .box)
        rotated.rotation = Vector3Value(x: .nan, y: 0, z: 0)
        project.objects = [rotated]
        XCTAssertThrowsError(try project.validated())
    }

    func testAddSelectDeleteAndUndoRedoRoundTrip() throws {
        let workspace = try makeWorkspace()
        try XCTSkipUnless(workspace.isEngineReady, "Native engine unavailable in this environment.")

        workspace.addPrimitive(.box)
        workspace.addPrimitive(.sphere)
        XCTAssertEqual(workspace.objects.count, 2)
        XCTAssertEqual(workspace.selectedID, workspace.objects.last?.id)
        XCTAssertEqual(workspace.renderObjects.count, 2)

        let firstID = try XCTUnwrap(workspace.objects.first?.id)
        workspace.select(firstID)
        XCTAssertEqual(workspace.selectedID, firstID)

        workspace.deleteSelected()
        XCTAssertEqual(workspace.objects.count, 1)
        XCTAssertEqual(workspace.renderObjects.count, 1)

        workspace.undo()
        XCTAssertEqual(workspace.objects.count, 2)
        XCTAssertEqual(workspace.selectedID, firstID)

        workspace.redo()
        XCTAssertEqual(workspace.objects.count, 1)
        XCTAssertEqual(workspace.selectedID, workspace.objects.first?.id)
    }

    func testFirstPrimitiveAddedToEmptyWorkspaceStartsAtWorldOrigin() throws {
        let workspace = try makeWorkspace()
        try XCTSkipUnless(workspace.isEngineReady, "Native engine unavailable in this environment.")

        workspace.addPrimitive(.box)

        let first = try XCTUnwrap(workspace.objects.first)
        XCTAssertEqual(first.position.x, 0, accuracy: 0.0001)
        XCTAssertEqual(first.position.y, 0, accuracy: 0.0001)
        XCTAssertEqual(first.position.z, 0, accuracy: 0.0001)
        XCTAssertEqual(workspace.renderObjects.first?.modelMatrix.columns.3.x ?? .nan, 0, accuracy: 0.0001)
        XCTAssertEqual(workspace.renderObjects.first?.modelMatrix.columns.3.y ?? .nan, 0, accuracy: 0.0001)
        XCTAssertEqual(workspace.renderObjects.first?.modelMatrix.columns.3.z ?? .nan, 0, accuracy: 0.0001)
    }

    func testViewportPaletteMatchesApprovedViewportRoles() {
        XCTAssertEqual(ViewportPalette.floor.x, 62.0 / 255.0, accuracy: 0.0001)
        XCTAssertEqual(ViewportPalette.floor.y, 64.0 / 255.0, accuracy: 0.0001)
        XCTAssertEqual(ViewportPalette.floor.z, 68.0 / 255.0, accuracy: 0.0001)
        XCTAssertEqual(ViewportPalette.selection.x, 231.0 / 255.0, accuracy: 0.0001)
        XCTAssertEqual(ViewportPalette.selection.y, 57.0 / 255.0, accuracy: 0.0001)
        XCTAssertEqual(ViewportPalette.selection.z, 94.0 / 255.0, accuracy: 0.0001)
        XCTAssertEqual(ViewportPalette.axisX.x, 206.0 / 255.0, accuracy: 0.0001)
        XCTAssertEqual(ViewportPalette.axisY.y, 188.0 / 255.0, accuracy: 0.0001)
        XCTAssertEqual(ViewportPalette.axisZ.z, 183.0 / 255.0, accuracy: 0.0001)
        XCTAssertEqual(ViewportPalette.activeTransform.x, 223.0 / 255.0, accuracy: 0.0001)
        XCTAssertEqual(ViewportPalette.measurement.z, 235.0 / 255.0, accuracy: 0.0001)
    }

    func testTransformsUpdateRenderState() throws {
        let workspace = try makeWorkspace()
        try XCTSkipUnless(workspace.isEngineReady, "Native engine unavailable in this environment.")

        workspace.addPrimitive(.box)
        let id = try XCTUnwrap(workspace.objects.first?.id)
        XCTAssertEqual(workspace.renderObjects.first?.modelMatrix.columns.3.x ?? 0, 0, accuracy: 0.0001)

        workspace.beginContinuousEdit()
        workspace.setTransform(id: id, channel: .position, axis: 0, value: 3.5)
        XCTAssertEqual(workspace.renderObjects.first?.modelMatrix.columns.3.x ?? 0, 3.5, accuracy: 0.0001)
        XCTAssertEqual(workspace.transformValue(id: id, channel: .position, axis: 0), 3.5, accuracy: 0.0001)

        workspace.setTransform(id: id, channel: .scale, axis: 1, value: 2)
        XCTAssertEqual(workspace.transformValue(id: id, channel: .scale, axis: 1), 2, accuracy: 0.0001)
        workspace.endContinuousEdit()

        workspace.undo()
        XCTAssertEqual(workspace.transformValue(id: id, channel: .scale, axis: 1), 1, accuracy: 0.0001)
        XCTAssertEqual(workspace.transformValue(id: id, channel: .position, axis: 0), 0, accuracy: 0.0001)
    }

    func testImportReplacesSceneAndEngineMirror() throws {
        let workspace = try makeWorkspace()
        try XCTSkipUnless(workspace.isEngineReady, "Native engine unavailable in this environment.")

        workspace.addPrimitive(.box)
        workspace.addPrimitive(.cone)

        var project = TriomeshProject.empty
        project.objects = [SceneObject(name: "Imported", kind: .sphere)]
        project.metadata.selectedObjectID = project.objects.first?.id
        let data = try JSONEncoder().encode(project)

        try workspace.importProject(from: data)
        XCTAssertEqual(workspace.objects.count, 1)
        XCTAssertEqual(workspace.objects.first?.name, "Imported")
        XCTAssertEqual(workspace.renderObjects.count, 1)
        XCTAssertEqual(workspace.renderObjects.first?.kind, .sphere)

        workspace.undo()
        XCTAssertEqual(workspace.objects.count, 2)
    }

    func testEngineMirrorTracksSceneObjects() throws {
        let workspace = try makeWorkspace()
        try XCTSkipUnless(workspace.isEngineReady, "Native engine unavailable in this environment.")

        workspace.addPrimitive(.box)
        workspace.addPrimitive(.cone)
        workspace.deleteSelected()
        XCTAssertEqual(workspace.objects.count, 1)
        XCTAssertEqual(workspace.renderObjects.count, 1)

        workspace.resetCamera()
        XCTAssertEqual(workspace.cameraRevision, 1)
    }
}

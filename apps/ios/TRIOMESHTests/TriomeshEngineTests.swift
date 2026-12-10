import XCTest
@testable import TRIOMESH

final class TriomeshEngineTests: XCTestCase {
    private func makeEngine() throws -> TriomeshEngine {
        try XCTUnwrap(TriomeshEngine(), "The native engine must initialize in the test host.")
    }

    func testEngineReportsCurrentABIVersion() throws {
        let engine = try makeEngine()
        XCTAssertEqual(engine.abiVersion, 2)
        XCTAssertTrue(engine.isAvailable)
    }

    func testAddAndRemoveMirroredObjects() throws {
        let engine = try makeEngine()
        XCTAssertEqual(engine.objectCount(), 0)

        let cubeID = try XCTUnwrap(engine.addPrimitive(.cube, name: "Cube"))
        let sphereID = try XCTUnwrap(engine.addPrimitive(.sphere, name: "Sphere"))
        let coneID = try XCTUnwrap(engine.addPrimitive(.cone, name: "Cone"))
        XCTAssertEqual([cubeID, sphereID, coneID].count, Set([cubeID, sphereID, coneID]).count)
        XCTAssertEqual(engine.objectCount(), 3)

        engine.removeObject(sphereID)
        XCTAssertEqual(engine.objectCount(), 2)
        XCTAssertNil(engine.meshBuffers(objectID: sphereID))
    }

    func testMeshSnapshotsAreValidated() throws {
        let engine = try makeEngine()
        let expected: [EnginePrimitive: (vertices: Int, indices: Int)] = [
            .cube: (24, 36),
            .sphere: (2 + 15 * 24, 720 * 3),
            .cone: (2 + 2 * 32, 2 * 32 * 3)
        ]

        for (primitive, counts) in expected {
            let objectID = try XCTUnwrap(engine.addPrimitive(primitive, name: "Validate"))
            let mesh = try XCTUnwrap(engine.meshBuffers(objectID: objectID))
            XCTAssertEqual(mesh.vertices.count, counts.vertices, "\(primitive)")
            XCTAssertEqual(mesh.indices.count, counts.indices, "\(primitive)")

            for vertex in mesh.vertices {
                XCTAssertTrue(vertex.x.isFinite && vertex.y.isFinite && vertex.z.isFinite)
                XCTAssertTrue(vertex.nx.isFinite && vertex.ny.isFinite && vertex.nz.isFinite)
                let length = sqrt(vertex.nx * vertex.nx + vertex.ny * vertex.ny + vertex.nz * vertex.nz)
                XCTAssertGreaterThan(length, 0.9)
                XCTAssertLessThan(length, 1.1)
            }
            for index in mesh.indices {
                XCTAssertLessThan(Int(index), mesh.vertices.count)
            }
        }
    }

    func testStaticPrimitiveBuffersMatchObjectSnapshots() throws {
        let engine = try makeEngine()
        let objectID = try XCTUnwrap(engine.addPrimitive(.cube, name: "Cube"))
        let objectMesh = try XCTUnwrap(engine.meshBuffers(objectID: objectID))
        let primitiveMesh = try XCTUnwrap(engine.primitiveBuffers(.cube))
        XCTAssertEqual(objectMesh.vertices.count, primitiveMesh.vertices.count)
        XCTAssertEqual(objectMesh.indices, primitiveMesh.indices)
    }

    func testSnapshotVertexDataMatchesEngineCube() throws {
        let engine = try makeEngine()
        let objectID = try XCTUnwrap(engine.addPrimitive(.cube, name: "Cube"))
        let mesh = try XCTUnwrap(engine.meshBuffers(objectID: objectID))
        XCTAssertEqual(mesh.vertices.count, 24)
        XCTAssertEqual(mesh.vertices[0].x, -0.8, accuracy: 0.0001)
        XCTAssertEqual(mesh.vertices[0].nz, 1.0, accuracy: 0.0001)
    }

    func testInvalidRequestsReturnNil() throws {
        let engine = try makeEngine()
        XCTAssertNil(engine.meshBuffers(objectID: 0))
        XCTAssertNil(engine.meshBuffers(objectID: 999))
        XCTAssertNil(engine.addPrimitive(.cube, name: ""))
        XCTAssertNil(engine.addPrimitive(.cube, name: String(repeating: "x", count: 256)))
        engine.removeObject(0)
        XCTAssertEqual(engine.objectCount(), 0)
    }

    func testResetDropsAllMirroredObjects() throws {
        let engine = try makeEngine()
        _ = engine.addPrimitive(.cube, name: "Cube")
        _ = engine.addPrimitive(.sphere, name: "Sphere")
        XCTAssertEqual(engine.objectCount(), 2)

        engine.reset()
        XCTAssertEqual(engine.objectCount(), 0)
        XCTAssertNil(engine.meshBuffers(objectID: 1))
    }
}

import Foundation

/// Mirrors `triomesh_primitive_type` from the C ABI.
enum EnginePrimitive: UInt32 {
    case cube = 1
    case sphere = 2
    case cone = 3

    init(_ kind: PrimitiveKind) {
        switch kind {
        case .box: self = .cube
        case .sphere: self = .sphere
        case .cone: self = .cone
        }
    }
}

/// Swift-owned copy of a validated engine mesh snapshot.
/// The C buffers are copied out and released immediately; this value owns its own memory.
struct EngineMeshData {
    var vertices: [triomesh_vertex]
    var indices: [UInt32]

    var indexCount: Int { indices.count }
}

/// Swift wrapper around the native C engine handle.
/// Owns the handle for its lifetime; all engine memory leaving this class is copied.
final class TriomeshEngine {
    private var handle: OpaquePointer?

    init?() {
        var created: OpaquePointer?
        guard triomesh_engine_create(&created) == TRIOMESH_STATUS_OK, let created else {
            return nil
        }
        handle = created
    }

    deinit {
        if let handle {
            triomesh_engine_destroy(handle)
        }
        handle = nil
    }

    var isAvailable: Bool { handle != nil }

    var abiVersion: UInt32 {
        var info = triomesh_engine_info()
        guard triomesh_engine_get_info(&info) == TRIOMESH_STATUS_OK else { return 0 }
        return info.abi_version
    }

    /// Destroys and recreates the underlying engine, dropping every mirrored object.
    func reset() {
        if let handle {
            triomesh_engine_destroy(handle)
        }
        handle = nil
        var created: OpaquePointer?
        if triomesh_engine_create(&created) == TRIOMESH_STATUS_OK {
            handle = created
        }
    }

    /// Adds a primitive object to the engine scene and returns its stable engine ID.
    func addPrimitive(_ primitive: EnginePrimitive, name: String) -> UInt64? {
        guard let handle else { return nil }
        var objectID: UInt64 = 0
        let status = triomesh_engine_add_primitive(
            handle,
            triomesh_primitive_type(rawValue: primitive.rawValue) ?? TRIOMESH_PRIMITIVE_CUBE,
            name,
            &objectID
        )
        guard status == TRIOMESH_STATUS_OK, objectID != 0 else { return nil }
        return objectID
    }

    func removeObject(_ objectID: UInt64) {
        guard let handle, objectID != 0 else { return }
        _ = triomesh_engine_remove_object(handle, objectID)
    }

    func objectCount() -> UInt64? {
        guard let handle else { return nil }
        var count: UInt64 = 0
        guard triomesh_engine_get_object_count(handle, &count) == TRIOMESH_STATUS_OK else { return nil }
        return count
    }

    /// Copies a validated mesh snapshot for a scene object out of the engine.
    func meshBuffers(objectID: UInt64) -> EngineMeshData? {
        guard let handle, objectID != 0 else { return nil }
        var buffers = triomesh_mesh_buffers()
        guard triomesh_engine_get_mesh_buffers(handle, objectID, &buffers) == TRIOMESH_STATUS_OK else {
            return nil
        }
        return copyBuffers(buffers)
    }

    /// Copies a validated static primitive mesh snapshot out of the engine.
    func primitiveBuffers(_ primitive: EnginePrimitive) -> EngineMeshData? {
        guard let handle else { return nil }
        var buffers = triomesh_mesh_buffers()
        guard triomesh_engine_get_primitive_buffers(
            handle,
            triomesh_primitive_type(rawValue: primitive.rawValue) ?? TRIOMESH_PRIMITIVE_CUBE,
            &buffers
        ) == TRIOMESH_STATUS_OK else {
            return nil
        }
        return copyBuffers(buffers)
    }

    private func copyBuffers(_ buffers: triomesh_mesh_buffers) -> EngineMeshData? {
        var copied = buffers
        defer { triomesh_engine_release_mesh_buffers(&copied) }
        guard let vertexPointer = copied.vertices,
              let indexPointer = copied.indices,
              copied.vertex_count > 0,
              copied.index_count > 0,
              copied.index_count % 3 == 0 else {
            return nil
        }
        let vertices = Array(UnsafeBufferPointer(start: vertexPointer, count: Int(copied.vertex_count)))
        let indices = Array(UnsafeBufferPointer(start: indexPointer, count: Int(copied.index_count)))
        return EngineMeshData(vertices: vertices, indices: indices)
    }
}

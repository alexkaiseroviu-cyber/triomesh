#include "triomesh/engine.h"

#include <algorithm>
#include <cstddef>
#include <limits>
#include <mutex>
#include <string>
#include <vector>

struct triomesh_engine_handle {
    struct Object {
        uint64_t id;
        triomesh_primitive_type primitive;
        std::string name;
        uint32_t vertex_count;
        uint32_t face_count;
    };

    std::mutex mutex;
    std::vector<Object> objects;
    uint64_t next_object_id = 1;
};

namespace {
constexpr uint32_t kCubeVertexCount = 8;
constexpr uint32_t kCubeFaceCount = 6;
constexpr size_t kMaximumNameLength = 255;

triomesh_engine_handle::Object *find_object(
    triomesh_engine_handle *engine,
    uint64_t object_id) noexcept {
    const auto it = std::find_if(
        engine->objects.begin(),
        engine->objects.end(),
        [object_id](const triomesh_engine_handle::Object &object) {
            return object.id == object_id;
        });
    return it == engine->objects.end() ? nullptr : &*it;
}
} // namespace

extern "C" {

triomesh_status triomesh_engine_get_info(triomesh_engine_info *out_info) {
    if (out_info == nullptr) {
        return TRIOMESH_STATUS_INVALID_ARGUMENT;
    }
    out_info->abi_version = TRIOMESH_ENGINE_ABI_VERSION;
    out_info->project_format_version = TRIOMESH_PROJECT_FORMAT_VERSION;
    return TRIOMESH_STATUS_OK;
}

triomesh_status triomesh_engine_create(triomesh_engine_handle **out_engine) {
    if (out_engine == nullptr) {
        return TRIOMESH_STATUS_INVALID_ARGUMENT;
    }
    *out_engine = nullptr;
    try {
        *out_engine = new triomesh_engine_handle();
        return TRIOMESH_STATUS_OK;
    } catch (...) {
        return TRIOMESH_STATUS_INTERNAL_ERROR;
    }
}

void triomesh_engine_destroy(triomesh_engine_handle *engine) {
    delete engine;
}

triomesh_status triomesh_engine_add_primitive(
    triomesh_engine_handle *engine,
    triomesh_primitive_type primitive,
    const char *name,
    uint64_t *out_object_id) {
    if (engine == nullptr || name == nullptr || out_object_id == nullptr) {
        return TRIOMESH_STATUS_INVALID_ARGUMENT;
    }
    *out_object_id = 0;

    uint32_t vertex_count = 0;
    uint32_t face_count = 0;
    switch (primitive) {
        case TRIOMESH_PRIMITIVE_CUBE:
            vertex_count = kCubeVertexCount;
            face_count = kCubeFaceCount;
            break;
        default:
            return TRIOMESH_STATUS_INVALID_ARGUMENT;
    }

    try {
        const std::string object_name(name);
        if (object_name.empty() || object_name.size() > kMaximumNameLength) {
            return TRIOMESH_STATUS_INVALID_ARGUMENT;
        }
        std::lock_guard<std::mutex> lock(engine->mutex);
        if (engine->next_object_id == std::numeric_limits<uint64_t>::max()) {
            return TRIOMESH_STATUS_INTERNAL_ERROR;
        }
        const uint64_t id = engine->next_object_id;
        engine->objects.push_back({id, primitive, object_name, vertex_count, face_count});
        ++engine->next_object_id;
        *out_object_id = id;
        return TRIOMESH_STATUS_OK;
    } catch (...) {
        return TRIOMESH_STATUS_INTERNAL_ERROR;
    }
}

triomesh_status triomesh_engine_remove_object(
    triomesh_engine_handle *engine,
    uint64_t object_id) {
    if (engine == nullptr || object_id == 0) {
        return TRIOMESH_STATUS_INVALID_ARGUMENT;
    }
    try {
        std::lock_guard<std::mutex> lock(engine->mutex);
        const auto it = std::find_if(
            engine->objects.begin(),
            engine->objects.end(),
            [object_id](const triomesh_engine_handle::Object &object) {
                return object.id == object_id;
            });
        if (it == engine->objects.end()) {
            return TRIOMESH_STATUS_NOT_FOUND;
        }
        engine->objects.erase(it);
        return TRIOMESH_STATUS_OK;
    } catch (...) {
        return TRIOMESH_STATUS_INTERNAL_ERROR;
    }
}

triomesh_status triomesh_engine_get_mesh_info(
    triomesh_engine_handle *engine,
    uint64_t object_id,
    triomesh_mesh_info *out_info) {
    if (engine == nullptr || object_id == 0 || out_info == nullptr) {
        return TRIOMESH_STATUS_INVALID_ARGUMENT;
    }
    try {
        std::lock_guard<std::mutex> lock(engine->mutex);
        const auto *object = find_object(engine, object_id);
        if (object == nullptr) {
            return TRIOMESH_STATUS_NOT_FOUND;
        }
        out_info->object_id = object->id;
        out_info->primitive_type = static_cast<uint32_t>(object->primitive);
        out_info->vertex_count = object->vertex_count;
        out_info->face_count = object->face_count;
        return TRIOMESH_STATUS_OK;
    } catch (...) {
        return TRIOMESH_STATUS_INTERNAL_ERROR;
    }
}

triomesh_status triomesh_engine_get_object_count(
    triomesh_engine_handle *engine,
    uint64_t *out_count) {
    if (engine == nullptr || out_count == nullptr) {
        return TRIOMESH_STATUS_INVALID_ARGUMENT;
    }
    try {
        std::lock_guard<std::mutex> lock(engine->mutex);
        *out_count = static_cast<uint64_t>(engine->objects.size());
        return TRIOMESH_STATUS_OK;
    } catch (...) {
        return TRIOMESH_STATUS_INTERNAL_ERROR;
    }
}

} // extern "C"

#ifndef TRIOMESH_ENGINE_H
#define TRIOMESH_ENGINE_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#define TRIOMESH_ENGINE_ABI_VERSION 1u
#define TRIOMESH_PROJECT_FORMAT_VERSION 1u

typedef struct triomesh_engine_handle triomesh_engine_handle;

typedef enum triomesh_status {
    TRIOMESH_STATUS_OK = 0,
    TRIOMESH_STATUS_INVALID_ARGUMENT = 1,
    TRIOMESH_STATUS_UNSUPPORTED_VERSION = 2,
    TRIOMESH_STATUS_INTERNAL_ERROR = 3
} triomesh_status;

typedef struct triomesh_engine_info {
    uint32_t abi_version;
    uint32_t project_format_version;
} triomesh_engine_info;

/* Stable C ABI boundary. Implementations are supplied by the native engine target. */
triomesh_status triomesh_engine_get_info(triomesh_engine_info *out_info);
triomesh_status triomesh_engine_create(triomesh_engine_handle **out_engine);
void triomesh_engine_destroy(triomesh_engine_handle *engine);

#ifdef __cplusplus
}
#endif

#endif

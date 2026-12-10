#include "triomesh/engine.h"
#include <algorithm>
#include <limits>
#include <mutex>
#include <string>
#include <vector>
struct triomesh_engine_handle {
 struct Object { uint64_t id; triomesh_primitive_type primitive; std::string name; uint32_t vertex_count; uint32_t face_count; };
 std::mutex mutex; std::vector<Object> objects; uint64_t next_object_id=1;
};
namespace {
constexpr uint32_t kCubeVertexCount=8, kCubeFaceCount=6;
constexpr size_t kMaximumNameLength=255;
triomesh_engine_handle::Object *find_object(triomesh_engine_handle *engine,uint64_t id) noexcept {
 const auto it=std::find_if(engine->objects.begin(),engine->objects.end(),[id](const auto &o){return o.id==id;});
 return it==engine->objects.end()?nullptr:&*it;
}
}
extern "C" {
triomesh_status triomesh_engine_get_info(triomesh_engine_info *out) {
 if(!out)return TRIOMESH_STATUS_INVALID_ARGUMENT;
 out->abi_version=TRIOMESH_ENGINE_ABI_VERSION; out->project_format_version=TRIOMESH_PROJECT_FORMAT_VERSION;
 return TRIOMESH_STATUS_OK;
}
triomesh_status triomesh_engine_create(triomesh_engine_handle **out) {
 if(!out) {
  return TRIOMESH_STATUS_INVALID_ARGUMENT;
 }
 *out=nullptr;
 try {*out=new triomesh_engine_handle(); return TRIOMESH_STATUS_OK;} catch(...) {return TRIOMESH_STATUS_INTERNAL_ERROR;}
}
void triomesh_engine_destroy(triomesh_engine_handle *engine) { delete engine; }
triomesh_status triomesh_engine_add_primitive(triomesh_engine_handle *engine,triomesh_primitive_type primitive,const char *name,uint64_t *out_id) {
 if(!engine||!name||!out_id)return TRIOMESH_STATUS_INVALID_ARGUMENT;
 *out_id=0; uint32_t vertices=0,faces=0;
 switch(primitive){case TRIOMESH_PRIMITIVE_CUBE:vertices=kCubeVertexCount;faces=kCubeFaceCount;break;default:return TRIOMESH_STATUS_INVALID_ARGUMENT;}
 try {
  const std::string object_name(name);
  if(object_name.empty()||object_name.size()>kMaximumNameLength)return TRIOMESH_STATUS_INVALID_ARGUMENT;
  std::lock_guard<std::mutex> lock(engine->mutex);
  if(engine->next_object_id==std::numeric_limits<uint64_t>::max())return TRIOMESH_STATUS_INTERNAL_ERROR;
  const uint64_t id=engine->next_object_id;
  engine->objects.push_back({id,primitive,object_name,vertices,faces});
  ++engine->next_object_id; *out_id=id; return TRIOMESH_STATUS_OK;
 } catch(...) {return TRIOMESH_STATUS_INTERNAL_ERROR;}
}
triomesh_status triomesh_engine_remove_object(triomesh_engine_handle *engine,uint64_t id) {
 if(!engine||id==0)return TRIOMESH_STATUS_INVALID_ARGUMENT;
 try {
  std::lock_guard<std::mutex> lock(engine->mutex);
  const auto it=std::find_if(engine->objects.begin(),engine->objects.end(),[id](const auto &o){return o.id==id;});
  if(it==engine->objects.end())return TRIOMESH_STATUS_NOT_FOUND;
  engine->objects.erase(it); return TRIOMESH_STATUS_OK;
 } catch(...) {return TRIOMESH_STATUS_INTERNAL_ERROR;}
}
triomesh_status triomesh_engine_get_mesh_info(triomesh_engine_handle *engine,uint64_t id,triomesh_mesh_info *out) {
 if(!engine||id==0||!out)return TRIOMESH_STATUS_INVALID_ARGUMENT;
 try {
  std::lock_guard<std::mutex> lock(engine->mutex); const auto *o=find_object(engine,id);
  if(!o)return TRIOMESH_STATUS_NOT_FOUND;
  out->object_id=o->id; out->primitive_type=static_cast<uint32_t>(o->primitive); out->vertex_count=o->vertex_count; out->face_count=o->face_count;
  return TRIOMESH_STATUS_OK;
 } catch(...) {return TRIOMESH_STATUS_INTERNAL_ERROR;}
}
triomesh_status triomesh_engine_get_object_count(triomesh_engine_handle *engine,uint64_t *out) {
 if(!engine||!out)return TRIOMESH_STATUS_INVALID_ARGUMENT;
 try {std::lock_guard<std::mutex> lock(engine->mutex);*out=static_cast<uint64_t>(engine->objects.size());return TRIOMESH_STATUS_OK;}
 catch(...) {return TRIOMESH_STATUS_INTERNAL_ERROR;}
}
}

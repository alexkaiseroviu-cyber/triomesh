# TRIOMESH Engine Contract

This package is the first executable native boundary shared by the independent iOS, Android, and desktop applications.

## Current scope

- Stable C ABI and project-format version constants.
- Opaque engine handles with deterministic destruction.
- Thread-safe scene object creation, removal, and read-only mesh topology summaries.
- A native C++17 static library with no third-party runtime dependencies.
- C and C++ conformance tests.
- Draft project-format v1 JSON Schema for scene identity, transforms, mesh topology, and extensible resources.

The initial primitive set intentionally contains only a cube. This proves the ABI, ownership, ID, error, and synchronization contract; it is not a production geometry toolkit and does not claim modeling parity with the TypeScript reference engine.

## Build and test

    cmake -S packages/engine-contract -B build/engine-contract -DTRIOMESH_BUILD_TESTS=ON
    cmake --build build/engine-contract --config Release
    ctest --test-dir build/engine-contract --output-on-failure

The public header is include/triomesh/engine.h. It is C-compatible and can be consumed by Swift through a Clang module map or bridging header, by Android through JNI/NDK, and by desktop-native bindings.

## Contract rules

- Never expose C++ standard-library types across the ABI.
- Never allow a C++ exception to cross the C boundary.
- Initialize output parameters before returning errors where practical.
- IDs are unique and monotonic within one engine instance; they are not persistent project IDs.
- Engine handles synchronize their own operations. Callers must not destroy a handle while another thread is using it.
- Scene mutation and queries return explicit status values.
- Project-format changes require a version increment and migration/conformance fixtures before release.

## Deliberate limitations

Serialization, project loading/saving, persistent UUIDs, complete mesh topology storage, undo transactions, materials, texture payloads, animation evaluation, and platform bindings remain future work. Do not mark Phase B or the authoritative engine migration complete based on this foundation alone.

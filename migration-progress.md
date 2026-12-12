# TRIOMESH Platform Separation and Migration

## Architecture decision

TRIOMESH is three independent applications with separate platform UI, lifecycle, OS integrations, builds, tests, signing, packaging, and release schedules.

- Android: `apps/android` — native Kotlin + Jetpack Compose + OpenGL ES viewport.
- iOS/iPadOS: `apps/ios` — native SwiftUI application with a MetalKit viewport and Files-based project workflow.
- Desktop: `apps/desktop` — independent Electron application shell with the existing Vite/React/Three.js studio.
- Legacy Expo bridge: `apps/mobile` — migration/development only; excluded from native platform CI and not a production app target.

Only stable contracts and domain logic are shared. The target is an authoritative native geometry engine with a C ABI and dedicated Android/JNI, iOS/Swift, and desktop bindings. The existing TypeScript engine remains the behavior reference until parity is verified.

See [docs/PLATFORM_ARCHITECTURE.md](docs/PLATFORM_ARCHITECTURE.md).

## Phase A — Separate application targets

- [x] Establish dedicated Android application target (Gradle, Kotlin, Compose).
- [x] Establish dedicated iOS application target (Xcode project, shared scheme, SwiftUI).
- [x] Establish independent desktop shell (Electron main process and isolated preload).
- [x] Add a platform-neutral C ABI draft and project-format v1 schema.
- [x] Keep Expo isolated as legacy migration bridge, not a production platform target.
- [x] Implement initial Android OpenGL ES viewport with orbit, pinch zoom, cube creation, and camera reset.
- [x] Implement adaptive iOS scene hierarchy, object selection, rename, duplicate, delete, and compact inspector.
- [x] Implement iOS transform controls, grouped undo/redo, local autosave, and versioned project file open/export.
- [x] Replace the transitional SceneKit viewport with the MetalKit renderer backed by native engine mesh buffers.
- [ ] Add native project browser and complete asset management.

## Phase B — Shared contracts and project format

- [x] Define project format v1 envelope and add schema contract checks.
- [ ] Specify complete scene, mesh, material, texture, animation, and asset serialization.
- [ ] Specify stable engine commands/queries, identity rules, undo transactions, and error handling.
- [ ] Add cross-platform conformance fixtures and migration/backward-compatibility policy.

## Phase C — Authoritative native engine

- [x] Add initial C-compatible engine lifecycle and primitive registry contract.
- [x] Add C++17 static library foundation and basic C ABI tests.
- [x] Implement real vertex/index topology and validated mesh snapshots.
- [ ] Implement deterministic modeling operations and transactional undo.
- [ ] Implement Android/JNI, iOS/Swift, and desktop bindings.
- [ ] Run identical conformance fixtures against every binding.

## Phase D — Independent Android studio

- [x] Initial native OpenGL ES viewport and touch orbit/zoom prototype.
- [ ] Production renderer, scene graph, object selection, transforms, and geometry-engine binding.
- [ ] Scene, project browser, modeling toolbars, inspector, and touch-first controls.
- [ ] Touch/stylus workflows, gestures, haptics, accessibility, and lifecycle recovery.
- [ ] Android file access, import/export, autosave, and crash recovery.
- [ ] Unit, instrumentation, performance, and physical-device tests.

## Phase E — Independent iOS studio

- [x] Native SwiftUI application and SceneKit viewport.
- [x] Adaptive iPhone/iPad workspace, hierarchy, selection, rename, duplicate, and delete.
- [x] Position, rotation, and scale editing.
- [x] Grouped transform undo/redo and object-operation undo/redo.
- [x] Local autosave with atomic file writes.
- [x] Open/export versioned `.triomesh` documents through Files.
- [x] MetalKit renderer and native engine mesh-buffer binding.
- [ ] Editable vertex/edge/face topology and production modeling operations.
- [ ] Model I/O import/export and USD/USDZ round-trip tests.
- [ ] Apple Pencil sculpting/input, haptics, accessibility, and lifecycle recovery.
- [ ] XCTest/UI automation, Instruments profiling, and physical-device testing.
- [ ] Signing, privacy, and App Store release readiness.

## Phase F — Independent desktop product

- [x] Independent Electron shell with isolated renderer security boundary.
- [x] Existing Three.js studio loads as the desktop renderer.
- [ ] Desktop-first workspace, window lifecycle, menus, and workspace management.
- [ ] Keyboard shortcuts, mouse/tablet input, docking, panels, and multi-window workflows.
- [ ] Native filesystem, drag-and-drop, and GPU selection.
- [ ] Packaged installers, update strategy, signing/notarization as applicable.

## Phase G — Cross-platform verification and release

- [ ] Project-format compatibility and round-trip tests across all three apps.
- [ ] Shared engine geometry/modeling conformance tests.
- [ ] Platform-specific accessibility, privacy, security, and performance audits.
- [ ] Independent release builds, signing, and distribution readiness for Android, iOS, and desktop.
- [ ] Verify supported physical devices/hardware; do not infer device readiness from CI exports.

## Current status

The iOS application renders engine-generated geometry with a custom MetalKit renderer. The C++ engine produces validated cube/sphere/cone vertex/index snapshots exposed through the C ABI, and the iOS app binds to it with explicit handle and snapshot ownership. Transform editing, undo/redo, local autosave, and versioned project documents are unchanged. Deterministic modeling operations, editable topology, Android/desktop engine bindings, and conformance fixtures remain open. None of the three applications is production-release ready.

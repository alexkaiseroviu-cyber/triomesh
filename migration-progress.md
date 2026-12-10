# TRIOMESH Platform Separation and Migration

## Architecture decision

TRIOMESH is three independent applications with separate platform UI, lifecycle, OS integrations, builds, tests, signing, packaging, and release schedules.

- Android: apps/android — native Kotlin + Jetpack Compose + OpenGL ES viewport.
- iOS/iPadOS: apps/ios — native SwiftUI + SceneKit viewport.
- Desktop: apps/desktop — independent Electron application shell with the existing Vite/React/Three.js studio as its current renderer.
- Legacy Expo bridge: apps/mobile — migration/development only; excluded from native platform CI and not a production app target.

Only stable platform-neutral contracts and domain logic are shared. The existing TypeScript engine remains the behavior reference until parity is verified. See docs/PLATFORM_ARCHITECTURE.md.

## Phase A — Separate application targets

- [x] Establish dedicated Android application target (Gradle, Kotlin, Compose).
- [x] Establish dedicated iOS application target (Xcode project, shared scheme, SwiftUI).
- [x] Establish independent desktop shell (Electron main process and isolated preload).
- [x] Add a platform-neutral C ABI draft and project-format v1 schema draft.
- [x] Replace Expo mobile CI with separate Android, iOS, desktop/web, and engine-contract jobs.
- [x] Keep Expo isolated as legacy migration bridge, not a production platform target.
- [x] Implement initial Android OpenGL ES viewport with orbit, pinch zoom, cube creation, and camera reset.
- [x] Implement initial iOS SceneKit viewport with camera gestures and Cube/Sphere/Cone creation.
- [x] Implement adaptive iOS scene hierarchy, object selection, rename, duplicate, delete, and compact inspector sheet.
- [ ] Verify adaptive iOS workspace changes in CI and fix any failures.
- [ ] Add native project browser, persistence, import/export, undo/redo, and editable modeling operations.
- [ ] Add desktop installers, updates, signing/notarization, and release workflow.

## Phase B — Shared contracts and project format

- [x] Establish versioned C ABI and project-format version constants.
- [x] Implement native C++17 engine lifecycle and thread-safe object registration/removal.
- [x] Add deterministic engine-local object IDs and cube topology summary queries.
- [x] Add C ABI and C++ contract regression tests.
- [x] Define initial project envelope, scene object identity, transform, and mesh schema.
- [ ] Specify complete scene, mesh, material, texture, animation, and asset serialization.
- [ ] Specify stable persistent identity, engine commands/queries, undo transactions, and error handling.
- [ ] Add cross-platform conformance fixtures before moving implementation.
- [ ] Define migrations, asset references, recovery, and backward-compatibility policy.

## Phase C — Authoritative native engine

- [x] Establish C++17 library and C ABI foundation.
- [ ] Implement authoritative mesh topology storage and validation.
- [ ] Port mesh topology and validation with parity against the TypeScript reference.
- [ ] Port deterministic modeling operations and transactional undo.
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

- [x] Initial native SceneKit viewport, camera gestures, and primitive creation.
- [x] Adaptive hierarchy/inspector workspace with selection, rename, duplicate, and delete.
- [ ] Production renderer strategy and native geometry-engine binding.
- [ ] Project browser, project persistence, import/export, and recovery.
- [ ] Editable topology, transforms, modeling operations, and transactional undo/redo.
- [ ] Touch/Apple Pencil workflows, haptics, accessibility, and lifecycle recovery.
- [ ] XCTest, UI, performance, and physical-device tests.

## Phase F — Independent desktop product

- [x] Independent Electron shell with isolated renderer security boundary.
- [x] Existing Three.js studio loads as the desktop renderer.
- [ ] Desktop-first workspace, window lifecycle, menus, and workspace management.
- [ ] Keyboard shortcuts, mouse/tablet input, docking, panels, and multi-window workflows.
- [ ] Native filesystem, drag-and-drop, and GPU selection.
- [ ] Packaged installers, update strategy, signing/notarization as applicable.
- [ ] Desktop UI, performance, large-scene, and recovery tests.

## Phase G — Cross-platform verification and release

- [ ] Project-format compatibility and round-trip tests across all three apps.
- [ ] Shared engine geometry/modeling conformance tests.
- [ ] Platform-specific accessibility, privacy, security, and performance audits.
- [ ] Independent release builds, signing, and distribution readiness for Android, iOS, and desktop.
- [ ] Verify supported physical devices/hardware; do not infer device readiness from CI exports.

## Current status

The platform split is established. Android has an initial native OpenGL ES viewport. iOS/iPadOS has an adaptive SwiftUI workspace around a SceneKit viewport, with basic scene hierarchy and object-management actions. Desktop remains an Electron shell around the existing Three.js studio.

The shared engine now has an executable C ABI/C++17 foundation with thread-safe object lifecycle and a tested cube topology summary. It is not yet an authoritative production geometry engine: topology storage, serialization, undo, modeling operations, platform bindings, and cross-platform parity remain outstanding. None of the three applications is production-release ready.

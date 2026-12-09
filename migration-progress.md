# TRIOMESH Platform Separation and Migration

## Architecture decision

TRIOMESH is three independent applications: Android, iOS/iPadOS, and desktop. They have separate application code, UI, navigation, platform APIs, lifecycle handling, build/test pipelines, signing, packaging, and release schedules.

- Android ownership: `apps/android` — Kotlin + Jetpack Compose.
- iOS ownership: `apps/ios` — Swift + SwiftUI.
- Desktop ownership: `apps/desktop` — desktop-first shell and workspace; current root Vite/React/Three.js studio is the UI foundation during migration.
- Legacy bridge: `apps/mobile` — Expo iOS/Android shell hosting the web UI through Expo DOM. Migration-only; not a production platform target.

Only stable platform-neutral contracts and domain logic are shared. The target is a versioned project format and authoritative native geometry/modeling core, with separate Android/JNI, iOS/Swift, and desktop bindings. The existing TypeScript engine is the current reference implementation until native parity is verified.

See [docs/PLATFORM_ARCHITECTURE.md](docs/PLATFORM_ARCHITECTURE.md) for the full architecture decision and non-negotiable boundaries.

## Migration phases

### Phase A — Separate platform ownership (architecture boundary established)
- [x] Create dedicated Android ownership directory and implementation specification.
- [x] Create dedicated iOS ownership directory and implementation specification.
- [x] Create dedicated desktop ownership directory and implementation specification.
- [x] Document shared-engine boundary and separate platform responsibilities.
- [ ] Create independent native Android Gradle application and build pipeline.
- [ ] Create independent native iOS Xcode application and build pipeline.
- [ ] Create packaged desktop shell and independent build pipeline.
- [ ] Remove Expo DOM bridge from production release paths after native replacements are verified.

### Phase B — Shared contracts and project format
- [ ] Specify versioned scene, mesh, material, animation, and project serialization contracts.
- [ ] Specify stable engine command/query API, identity rules, undo transactions, and error handling.
- [ ] Add shared cross-platform conformance fixtures before porting behavior.
- [ ] Define asset references, migrations, recovery, and backward-compatibility policy.

### Phase C — Authoritative native engine
- [ ] Establish native core and stable C ABI.
- [ ] Port mesh topology and validation with reference parity.
- [ ] Port deterministic modeling operations and transactional undo.
- [ ] Add Android/JNI, iOS/Swift, and desktop bindings.
- [ ] Run identical conformance fixtures against all bindings.

### Phase D — Independent Android application
- [ ] Native project browser, workspace navigation, scene hierarchy, inspector, and toolbars.
- [ ] Android renderer and GPU capability handling.
- [ ] Touch/stylus workflows, gestures, haptics, accessibility, and lifecycle recovery.
- [ ] Android file access, import/export, autosave, and crash recovery.
- [ ] Unit, instrumentation, performance, and physical-device tests.

### Phase E — Independent iOS application
- [ ] Native SwiftUI project browser, workspace navigation, scene hierarchy, inspector, and toolbars.
- [ ] Metal rendering integration and GPU capability handling.
- [ ] Touch/Apple Pencil workflows, gestures, haptics, accessibility, and lifecycle recovery.
- [ ] Files integration, import/export, autosave, and crash recovery.
- [ ] XCTest, UI, performance, and physical-device tests.

### Phase F — Independent desktop application
- [ ] Desktop shell, window lifecycle, menus, and workspace management.
- [ ] Keyboard shortcuts, mouse/tablet input, docking, panels, and multi-window workflows.
- [ ] Native filesystem, drag-and-drop, and GPU selection.
- [ ] Packaged installers, update strategy, signing/notarization as applicable.
- [ ] Desktop UI, performance, large-scene, and recovery tests.

### Phase G — Cross-platform verification and release
- [ ] Project-format compatibility and round-trip tests across all three applications.
- [ ] Shared engine geometry and modeling conformance tests.
- [ ] Platform-specific accessibility, privacy, security, and performance audits.
- [ ] Independent release builds, signing, and distribution readiness for Android, iOS, and desktop.
- [ ] Verify each product on real supported devices/hardware; do not infer device readiness from CI exports.

## Current verified status

The repository now has distinct documented ownership boundaries for Android, iOS, and desktop. This is an architecture/documentation milestone only. It does **not** mean the native Android/iOS apps, native engine, or packaged desktop application have been implemented.

The root Vite/React/Three.js app remains the working desktop/web foundation. The Expo app remains a temporary shared mobile bridge until independently implemented native applications replace it.

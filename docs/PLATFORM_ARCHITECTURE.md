# TRIOMESH Platform Architecture

## Decision

TRIOMESH is three independent applications:
- **Android:** native Kotlin + Jetpack Compose application in apps/android.
- **iOS/iPadOS:** native Swift + SwiftUI application in apps/ios.
- **Desktop:** independent Electron desktop shell and desktop-first workspace in apps/desktop, using the root Vite/React/Three.js studio during migration.

These applications have independent UI, navigation, platform lifecycle, OS integrations, build/test pipelines, packaging, signing, and release schedules. No app imports another platform's UI or runtime.

## Shared foundation

Only stable, platform-neutral contracts and domain assets may be shared: versioned project format, geometry/modeling contract, interchange specifications, and platform-neutral algorithms.

The executable C ABI and C++17 static-library foundation live in packages/engine-contract. The current implementation supports engine lifecycle, thread-safe object registration/removal, stable engine-local IDs, and cube topology summaries. The v1 JSON Schema defines the project envelope and initial scene/entity structure.

## Platform responsibilities

### Android
- Kotlin + Jetpack Compose navigation, project browser, hierarchy, inspector, toolbars, dialogs, and accessibility.
- Android lifecycle, storage access framework, document picker, touch/stylus input, haptics, and permissions.
- Android renderer/backend and GPU capability handling.
- Independent Gradle build, unit/instrumentation tests, signing, and Play release.

### iOS
- Swift + SwiftUI navigation, project browser, hierarchy, inspector, toolbars, dialogs, and accessibility.
- iOS/iPadOS lifecycle, Files integration, document picker, touch/Apple Pencil input, haptics, and permissions.
- Metal-first renderer/backend and Apple GPU capability handling.
- Independent Xcode project, XCTest/UI tests, signing, and App Store release.

### Desktop
- Desktop-first workspace, windowing, keyboard shortcuts, mouse/tablet input, docking/panels, menus, and multi-window behavior.
- Native filesystem access, drag-and-drop, window lifecycle, GPU selection, and packaging.
- Independent desktop build, UI tests, installers, signing/notarization where applicable, and release.

## Engine and rendering boundary

The shared engine owns scene data, mesh topology, modeling operations, undo transactions, project serialization, and deterministic validation. It must not own UI widgets, platform navigation, OS dialogs, or a platform graphics context. Each app owns renderer integration and input translation.

## Migration sequence and status

1. **Separate application targets — scaffolded.** Android Gradle/Compose, iOS Xcode/SwiftUI, Electron desktop shell, and independent CI jobs exist.
2. **Define shared contracts — foundation implemented, specification incomplete.** Version constants, C-compatible header, C++17 library, object lifecycle/topology queries, native tests, and draft project-format schema exist. Full serialization, persistent IDs, undo transactions, asset references, and compatibility migrations remain outstanding.
3. **Extract authoritative engine — foundation only.** The C ABI is executable, but TypeScript remains the behavior reference. Production mesh topology, deterministic modeling operations, serialization, and parity fixtures are not yet implemented.
4. **Build native Android studio — shell/prototype.**
5. **Build native iOS studio — shell/prototype.**
6. **Harden desktop — shell.**
7. **Release independently — not started.**

## Non-negotiable rules

- Never merge Android and iOS into one app target.
- Never treat Expo Go or Expo DOM as the final native product.
- Never use a mobile UI embedded in a desktop wrapper as the desktop experience.
- Never duplicate authoritative geometry data per platform.
- Never claim native implementation, device verification, or release readiness based only on typechecks or bundle exports.
- Every platform must be independently buildable and testable.
- Shared engine changes must pass cross-platform conformance tests.
- Preserve the approved TRIOMESH visual identity while adapting interaction patterns to each platform.

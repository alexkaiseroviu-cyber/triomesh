# TRIOMESH Platform Architecture

## Decision

TRIOMESH is three independent applications:

- **Android:** native Kotlin + Jetpack Compose application in `apps/android`.
- **iOS/iPadOS:** native Swift + SwiftUI application in `apps/ios`.
- **Desktop:** independent Electron desktop shell and desktop-first workspace in `apps/desktop`, using the root Vite/React/Three.js studio during migration.

These applications have independent UI, navigation, platform lifecycle, OS integrations, build/test pipelines, packaging, signing, and release schedules. No app imports another platform's UI or runtime.

## Current repository boundaries

```text
apps/
  android/       # Native Kotlin / Compose / Gradle app
  ios/           # Native SwiftUI / Xcode app + Swift package
  desktop/       # Electron desktop shell and preload boundary
  mobile/        # Legacy Expo bridge; migration-only, not a product target
packages/
  engine-contract/
    include/triomesh/engine.h
    project-format.schema.json
src/             # Current desktop studio and TypeScript engine reference
tests/           # Current TypeScript engine regression tests
docs/            # Architecture and migration documentation
```

## Shared foundation (not shared applications)

Only stable, platform-neutral contracts and domain assets may be shared:

1. Versioned TRIOMESH project format.
2. Geometry/modeling engine contract and deterministic behavior.
3. Interchange specifications and conformance fixtures.
4. Platform-neutral algorithms that do not depend on UI, lifecycle, filesystem, or rendering APIs.

The stable C ABI draft is `packages/engine-contract/include/triomesh/engine.h`. The project format v1 schema draft is `packages/engine-contract/project-format.schema.json`. These are contracts only; a production native engine and serializer are not yet implemented.

The existing TypeScript mesh engine is the current reference implementation. The target is an authoritative native geometry core with separate bindings: JNI/NDK for Android, Swift/C interoperability for iOS, and a desktop-native binding.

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

The shared engine owns scene data, mesh topology, modeling operations, undo transactions, project serialization, and deterministic validation. It must not own UI widgets, platform navigation, OS dialogs, or a platform graphics context.

Each application owns renderer integration and input translation. Renderers consume engine scene snapshots/commands; they do not fork geometry truth. Renderer implementations may differ where platform APIs require it but must satisfy shared visual and interaction conformance tests.

## Migration sequence and status

1. **Separate application targets — scaffolded.** Android Gradle/Compose target, iOS Xcode/SwiftUI target, Electron desktop shell, and independent CI jobs have been added. The Expo project remains isolated as a legacy bridge and is no longer the Android/iOS CI target.
2. **Define shared contracts — initial draft.** C ABI header and project-format v1 schema exist; contracts require design review and executable compatibility fixtures.
3. **Extract authoritative engine — not started.** Port tested TypeScript behavior into the native core incrementally; run the same conformance fixtures against every binding.
4. **Build native Android studio — shell only.** Replace the starter Compose screen with the native viewport, tools, scene and project workflows.
5. **Build native iOS studio — shell only.** Replace the starter SwiftUI screen with the native viewport, tools, scene and project workflows.
6. **Harden desktop — shell only.** Add packaging, filesystem integration, multi-window behavior, and platform-specific workflows.
7. **Release independently — not started.** Verify each platform's builds, tests, performance, accessibility, security, file compatibility, signing, and distribution requirements separately.

## Non-negotiable rules

- Never merge Android and iOS into one app target.
- Never treat Expo Go or Expo DOM as the final native product.
- Never use a mobile UI embedded in a desktop wrapper as the desktop experience.
- Never duplicate authoritative geometry data per platform.
- Never claim native implementation, device verification, or release readiness based only on typechecks or bundle exports.
- Every platform must be independently buildable and testable.
- Shared engine changes must pass cross-platform conformance tests.
- Preserve the approved TRIOMESH visual identity while adapting interaction patterns to each platform.

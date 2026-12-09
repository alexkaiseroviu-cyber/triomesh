# TRIOMESH Platform Architecture

## Decision

TRIOMESH ships as three independently developed and released applications:

- **Android** — native Kotlin application using Jetpack Compose and Android platform APIs.
- **iOS** — native Swift application using SwiftUI and Apple platform APIs.
- **Desktop** — standalone desktop application with its own desktop shell, windowing, input, filesystem, and GPU integration. The current Vite studio is the desktop UI foundation; it is not the Android or iOS application.

These are separate products at the application layer. They do not share navigation, screen layouts, platform lifecycle code, packaging, signing, release schedules, or platform-specific UI components.

## Shared foundation (not shared applications)

The applications may share only stable, platform-neutral contracts and domain assets:

1. A versioned TRIOMESH project format and file compatibility specification.
2. A common geometry/modeling core with a stable API and deterministic behavior.
3. Interchange/import-export specifications and shared test fixtures.
4. Platform-neutral algorithms that do not depend on UI, lifecycle, filesystem, or rendering APIs.

The existing TypeScript mesh engine is the current prototype/reference implementation. It is not yet a production shared native engine. The migration must preserve its tested behavior while moving the authoritative core behind a stable native boundary (C++ core with a small C ABI is the target). Native bindings are separate: JNI/NDK for Android, Swift/C interoperability for iOS, and a desktop-native binding for desktop.

No application may import another application's UI or runtime. No platform may depend on Expo DOM, a WebView, or a browser-hosted UI as its production studio.

## Repository boundaries

```text
apps/
  android/       # Android-only application (Kotlin, Compose, Gradle)
  ios/           # iOS-only application (Swift, SwiftUI, Xcode)
  desktop/       # Desktop-only application and shell
  mobile/        # Legacy Expo bridge; migration-only, not a product target
packages/
  engine-contract/ # Platform-neutral engine and project-format contracts
  engine-native/   # Shared native geometry core and C ABI (migration target)
src/             # Existing web/desktop UI and TypeScript reference engine
tests/           # Existing reference-engine regression tests
docs/            # Architecture, compatibility, build, and release specifications
```

Directories are introduced as ownership boundaries. A README or scaffold does not mean a platform application is implemented or release-ready.

## Platform responsibilities

### Android
- Kotlin + Jetpack Compose navigation, project browser, inspector, toolbars, dialogs, and accessibility.
- Android lifecycle, storage/document picker, permissions, stylus/touch input, haptics, and system integration.
- Android-specific renderer/backend and GPU/device capability handling.
- Independent Gradle build, instrumentation tests, signing, and Play release configuration.

### iOS
- Swift + SwiftUI navigation, project browser, inspector, toolbars, dialogs, and accessibility.
- iOS/iPadOS lifecycle, Files integration, document picker, touch/Apple Pencil input, haptics, and system integration.
- Metal-first rendering/backend and Apple GPU capability handling.
- Independent Xcode project, XCTest/UI tests, signing, and App Store release configuration.

### Desktop
- Desktop-first workspace, multi-window behavior, keyboard shortcuts, mouse/tablet input, docking/panels, menus, and high-density workflows.
- Native filesystem access, drag-and-drop, window lifecycle, GPU selection, and platform packaging.
- Independent desktop build, automated UI tests, installers, signing/notarization where applicable, and release configuration.

## Engine and rendering boundary

The shared engine owns scene data, mesh topology, modeling operations, undo transactions, project serialization, and deterministic validation. It must not own UI widgets, platform navigation, OS dialogs, or a platform graphics context.

Each application owns its renderer integration and input translation. Renderers consume engine scene snapshots/commands; they do not fork geometry truth. Renderer-specific implementations may differ where platform APIs require it, but must satisfy shared visual and interaction conformance tests.

## Migration sequence

1. **Separate application targets:** establish independent Android, iOS, and desktop ownership, identifiers, build/test pipelines, and release configuration. Keep the Expo app isolated as a temporary migration bridge only.
2. **Define shared contracts:** document scene, mesh, command, undo, and versioned project-format contracts. Add compatibility fixtures before moving implementation.
3. **Extract the authoritative engine:** port/reference the tested TypeScript behavior into the native core incrementally; run the same conformance fixtures against every binding.
4. **Build native Android and iOS studios:** replace the Expo DOM screen with native platform interfaces and renderer integration.
5. **Harden desktop as its own product:** retain desktop workflows and add the independent desktop shell, packaging, and platform-specific capabilities.
6. **Release independently:** verify each platform's builds, tests, performance, accessibility, security, file compatibility, signing, and store/distribution requirements separately.

## Non-negotiable rules

- Never merge Android and iOS into one shared app target.
- Never treat Expo Go or the Expo DOM bridge as the final native product.
- Never use the desktop UI as a mobile UI embedded in a wrapper.
- Never duplicate or independently mutate authoritative geometry data per platform.
- Never claim native implementation, device verification, or release readiness based only on typechecks or bundle exports.
- Every platform must be independently buildable and testable; shared engine changes must pass cross-platform conformance tests.
- Preserve the approved TRIOMESH visual identity while adapting interaction patterns to each platform.

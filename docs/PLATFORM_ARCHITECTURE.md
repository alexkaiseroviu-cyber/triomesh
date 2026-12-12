# TRIOMESH Platform Architecture

## Decision

TRIOMESH is three independent applications:

- **Android:** native Kotlin + Jetpack Compose application in `apps/android`.
- **iOS/iPadOS:** native Swift + SwiftUI application in `apps/ios`.
- **Desktop:** independent Electron desktop shell and desktop-first workspace in `apps/desktop`, using the root Vite/React/Three.js studio during migration.

Each app owns its UI, navigation, platform lifecycle, OS integrations, renderer integration, storage, build/test pipelines, signing, packaging, and release schedule. No app imports another platform's UI or runtime.

## Shared foundation

Only stable, platform-neutral contracts and domain assets may be shared:

1. Versioned TRIOMESH project format.
2. Geometry/modeling engine contract and deterministic behavior.
3. Interchange specifications and conformance fixtures.
4. Platform-neutral algorithms that do not depend on UI, lifecycle, filesystem, or rendering APIs.

The C ABI at `packages/engine-contract/include/triomesh/engine.h` and project schema at `packages/engine-contract/project-format.schema.json` are initial contracts, not a production engine or complete serializer.

The existing TypeScript mesh engine remains the behavior reference until native parity is proven. The target is an authoritative native geometry core with separate bindings: JNI/NDK for Android, Swift/C interoperability for iOS, and a desktop-native binding.

## iOS Apple framework strategy

- **Metal/MetalKit:** production viewport, command scheduling, render passes, GPU buffers, custom shaders, picking, and compute operations. The iOS app now renders through a custom MetalKit renderer that consumes engine-generated mesh snapshots.
- **Model I/O:** import/export and conversion of mesh buffers, normals, tangents, materials, and supported asset formats.
- **USD/USDZ:** project interchange and Apple ecosystem delivery. Keep the TRIOMESH project format authoritative; USD is an interchange representation, not a replacement for edit history or native modeling semantics.
- **PencilKit/UIKit input:** use PencilKit where a 2D canvas or stroke capture is appropriate; use UIKit Pencil interaction APIs for pressure/tilt and low-latency sculpt tools rather than forcing a 2D canvas abstraction onto the 3D viewport.
- **ARKit/RealityKit:** optional scanning, real-world placement, physics previews, and AR presentation after core modeling and asset interchange are reliable.
- **Core Haptics:** optional tactile feedback for snapping, selection, and sculpt brush interactions, gated by device support and user settings.

## Engine and rendering boundary

The shared engine owns scene data, mesh topology, modeling operations, undo transactions, project serialization, and deterministic validation. It must not own UI widgets, platform navigation, OS dialogs, or a platform graphics context.

Each application owns renderer integration and input translation. Renderers consume engine scene snapshots/commands; they do not fork geometry truth. Rendering implementations may differ where platform APIs require it but must satisfy shared visual and interaction conformance tests.

## Non-negotiable rules

- Never merge Android and iOS into one app target.
- Never treat Expo Go or Expo DOM as the final native product.
- Never use a mobile UI embedded in a desktop wrapper as the desktop experience.
- Never duplicate authoritative geometry data per platform.
- Never claim native implementation, device verification, or release readiness based only on typechecks or simulator builds.
- Every platform must be independently buildable and testable.
- Shared engine changes must pass cross-platform conformance tests.
- Preserve the approved TRIOMESH visual identity while adapting interaction patterns to each platform.

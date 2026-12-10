# TRIOMESH for iOS and iPadOS

**Independent native Apple application.** This is a standalone Xcode application project, not an Expo wrapper.

- Language/UI: Swift + SwiftUI.
- Current native viewport: SceneKit hosted in SwiftUI. It is an initial interactive viewport while the Metal renderer is developed; it is not the final renderer.
- Xcode project: `TRIOMESH.xcodeproj`.
- Scheme: `TRIOMESH`.
- Bundle identifier: `com.triomesh.ios`.
- Minimum iOS deployment target: 17.0.

Build the unsigned simulator application on macOS with Xcode:

```bash
xcodebuild -project apps/ios/TRIOMESH.xcodeproj -scheme TRIOMESH -sdk iphonesimulator -configuration Debug CODE_SIGNING_ALLOWED=NO build
```

A successful simulator build is not physical-device verification or App Store release certification.

## Implemented native workspace

- Adaptive SwiftUI workspace for compact iPhone and regular-width iPad layouts.
- SceneKit viewport with orbit and zoom camera controls.
- Native Cube, Sphere, and Cone creation.
- Scene hierarchy, selection, rename, duplicate, and delete.
- Per-object position, rotation, and scale controls.
- Undo and redo for object operations and grouped transform gestures.
- Debounced local autosave to the app's Application Support directory.
- Open and export versioned `.triomesh` project files through the iOS document picker and Files integration.
- Project validation for format version, object count, stable IDs, finite transforms, and scale bounds.
- App registration for the `com.triomesh.project` document type.
- TRIOMESH dark neutral interface with the approved champagne/titanium identity accents.

The project document follows the repository's v1 envelope: `format`, `version`, `metadata`, and `scene.objects`. Geometry is still represented by primitive type plus transforms. This is not yet editable mesh topology or a production modeling engine.

## Apple platform strategy

1. **Metal / MetalKit:** production viewport, render graph, GPU buffers, custom shading, picking, and compute-based geometry operations.
2. **Model I/O:** asset import/export, mesh buffer conversion, normals/tangents, and interoperability.
3. **USD / USDZ:** durable scene interchange and Apple ecosystem export.
4. **PencilKit and UIKit input:** Apple Pencil pressure/tilt and precision interaction where appropriate for sculpting and annotation.
5. **ARKit / RealityKit:** optional real-world placement, scanning, and presentation after core modeling is stable.

SceneKit remains a transitional renderer. The native geometry engine owns topology and modeling truth; Apple rendering frameworks must consume engine-owned mesh snapshots rather than become competing geometry stores.

## Remaining iOS work

- Replace the transitional SceneKit viewport with a MetalKit renderer backed by native engine mesh buffers.
- Expand the C ABI to expose validated mesh snapshots and deterministic modeling operations, then add Swift/C bindings.
- Implement vertex/edge/face selection, transforms, extrusion, inset, bevel, subdivision, and transactional undo/redo.
- Add Model I/O import/export and USD/USDZ round-trip fixtures.
- Add project browser, recovery, asset management, and robust background/foreground lifecycle handling.
- Add XCTest and UI automation, performance profiling, accessibility audit, and physical-device testing.
- Complete signing, privacy manifests, App Store metadata/assets, and independent App Store release verification.

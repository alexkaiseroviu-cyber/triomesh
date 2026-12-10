# TRIOMESH for iOS and iPadOS

**Independent native Apple application.** This is a standalone Xcode application project, not an Expo wrapper.

- Language/UI: Swift + SwiftUI.
- Initial native viewport: SceneKit (`SceneView`); Metal renderer integration remains a future engine milestone.
- Xcode project: `TRIOMESH.xcodeproj`.
- Scheme: `TRIOMESH`.
- Bundle identifier: `com.triomesh.ios`.
- Minimum iOS deployment target: 17.0.

Build the unsigned simulator application on macOS with Xcode:

```bash
xcodebuild -project apps/ios/TRIOMESH.xcodeproj -scheme TRIOMESH -sdk iphonesimulator -configuration Debug CODE_SIGNING_ALLOWED=NO build
```

The iOS CI job builds this target independently. A successful simulator build is not physical-device verification or App Store release certification.

## Implemented native workspace

- SceneKit 3D viewport hosted in SwiftUI, with orbit and zoom camera controls.
- Native Cube, Sphere, and Cone creation.
- Adaptive workspace: persistent scene hierarchy and inspector columns in regular-width layouts; compact object strip and inspector sheet in compact layouts.
- Scene hierarchy selection, object renaming, duplication, and deletion.
- Camera reset and native scene lighting/material setup.

These are workspace-level scene operations. They do not yet constitute editable mesh topology or a production modeling engine.

## Platform ownership

iOS/iPadOS owns SwiftUI navigation, project browser, scene hierarchy, inspector, toolbars, dialogs, lifecycle, Files integration, touch/Apple Pencil input, haptics, accessibility, renderer integration, Xcode build, tests, signing, and App Store release.

## Engine integration and remaining work

The iOS application is not yet bound to the authoritative native geometry engine through Swift/C interoperability. The stable C ABI draft is in `packages/engine-contract/include/triomesh/engine.h`. The Swift package under `Sources/TriomeshCore` contains platform identity only; it is not the geometry engine.

Editable topology, transforms, mesh operations, project persistence/import/export, undo/redo, XCTest/UI tests, physical-device testing, signing, and App Store release pipeline remain outstanding. SceneKit is the initial native viewport, not the completed production renderer/engine.

# TRIOMESH for iOS and iPadOS

**Independent native Apple application.** This is a standalone Xcode application project, not an Expo wrapper.

- Language/UI: Swift + SwiftUI.
- Initial native viewport: SceneKit (`SceneView`); Metal renderer integration remains a future optimization/engine milestone.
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

- Native SceneKit 3D viewport hosted in SwiftUI.
- Camera orbit and zoom gestures through SceneKit camera controls.
- Native Cube, Sphere, and Cone creation.
- Camera reset and native scene lighting/material setup.

## Platform ownership

iOS/iPadOS owns SwiftUI navigation, project browser, scene hierarchy, inspector, toolbars, dialogs, lifecycle, Files integration, touch/Apple Pencil input, haptics, accessibility, renderer integration, Xcode build, tests, signing, and App Store release.

## Engine integration and remaining work

The iOS application is not yet bound to the authoritative native geometry engine through Swift/C interoperability. The stable C ABI draft is in `packages/engine-contract/include/triomesh/engine.h`. The Swift package under `Sources/TriomeshCore` contains platform identity only; it is not the geometry engine.

Object selection/transforms, editable topology, mesh operations, project persistence/import/export, scene hierarchy, inspector, XCTest/UI tests, physical-device testing, signing, and App Store release pipeline remain outstanding. SceneKit is the initial native viewport, not the completed production renderer/engine.

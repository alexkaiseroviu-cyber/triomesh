# TRIOMESH for iOS and iPadOS

**Independent native Apple application target established.** This is a standalone Xcode application project, not an Expo wrapper.

- Language: Swift.
- UI: SwiftUI.
- Rendering target: Metal integration (not yet implemented).
- Xcode project: `TRIOMESH.xcodeproj`.
- Scheme: `TRIOMESH`.
- Bundle identifier: `com.triomesh.ios`.
- Minimum iOS deployment target: 17.0.

Build the unsigned simulator application on macOS with Xcode:

```bash
xcodebuild -project apps/ios/TRIOMESH.xcodeproj -scheme TRIOMESH -sdk iphonesimulator -configuration Debug CODE_SIGNING_ALLOWED=NO build
```

The iOS CI job builds this target independently. A successful simulator build is not physical-device verification or App Store release certification.

## Platform ownership

iOS/iPadOS owns its SwiftUI navigation, project browser, scene hierarchy, inspector, toolbars, dialogs, lifecycle, Files integration, touch/Apple Pencil input, haptics, accessibility, Metal renderer integration, Xcode build, tests, signing, and App Store release.

## Engine integration

The iOS application will bind to the platform-neutral TRIOMESH engine through Swift/C interoperability. The stable C ABI contract is in `packages/engine-contract/include/triomesh/engine.h`. The Swift package under `Sources/TriomeshCore` contains platform identity only; it is not the geometry engine.

## Current implementation status

The Xcode application target, SwiftUI shell, and platform-neutral Swift package exist. The production 3D viewport, Metal renderer, geometry-engine binding, project management, editing tools, device testing, signing, and App Store release pipeline remain unimplemented.

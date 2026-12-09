# TRIOMESH for iOS and iPadOS

This directory is the ownership boundary for the independent Apple mobile application.

## Target implementation

- Swift application.
- SwiftUI for Apple-native navigation, project browser, scene hierarchy, inspector, tool settings, dialogs, and accessibility.
- iOS/iPadOS lifecycle, Files/document picker integration, touch and Apple Pencil input, haptics, and platform permissions.
- Metal-first rendering integration.
- Independent Xcode project, XCTest/UI tests, signing, and App Store release pipeline.

## Engine integration

The iOS app must consume the platform-neutral TRIOMESH engine contract through a dedicated Swift/C interoperability layer. It must not import Android or desktop UI code and must not host the production studio through Expo DOM or a WebView.

The current TypeScript mesh engine remains a behavior reference until native-core parity is demonstrated with shared conformance fixtures.

## Status

**Architecture boundary established; iOS application implementation not yet started.**

No Xcode project, native renderer, device-tested studio, or App Store-ready package is claimed by this scaffold.

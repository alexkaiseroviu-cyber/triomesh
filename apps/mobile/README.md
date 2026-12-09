# TRIOMESH Legacy Expo Bridge

This folder is retained only as a temporary migration/development bridge. It is **not** the Android application, the iOS application, or a production release target.

The production platform boundaries are separate:

- Android native app: `../android` (Kotlin + Jetpack Compose).
- iOS/iPadOS native app: `../ios` (SwiftUI + Xcode).
- Desktop: `../desktop` (Electron shell).

This Expo app hosts the existing studio through an Expo DOM component. It may be used for temporary experimentation while native screens are developed, but neither native application may depend on this app's UI or runtime.

The legacy Expo project is intentionally excluded from the platform CI workflow. It must not be used as evidence that Android or iOS native applications compile, work, or are release-ready.

When all required native workflows have been implemented and verified independently, this legacy bridge can be retired in a separate cleanup change.

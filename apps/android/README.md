# TRIOMESH for Android

This directory is the ownership boundary for the independent Android application.

## Target implementation

- Kotlin application.
- Jetpack Compose for Android-native navigation, project browser, scene hierarchy, inspector, tool settings, dialogs, and accessibility.
- Android lifecycle, storage access framework, document picker, touch/stylus input, haptics, and platform permissions.
- Android-specific GPU/rendering integration.
- Gradle build, unit tests, instrumentation tests, signing, and Google Play release pipeline.

## Engine integration

The Android app must consume the platform-neutral TRIOMESH engine contract through a dedicated Android/JNI binding. It must not import iOS or desktop UI code and must not host the production studio through Expo DOM or a WebView.

The current TypeScript mesh engine remains a behavior reference until native-core parity is demonstrated with shared conformance fixtures.

## Status

**Architecture boundary established; Android application implementation not yet started.**

No Gradle project, native renderer, device-tested studio, or Play-ready package is claimed by this scaffold.

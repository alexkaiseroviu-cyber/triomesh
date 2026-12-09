# TRIOMESH for Android

**Independent native application target established.** This project is not an Expo wrapper.

- Language: Kotlin.
- UI: Jetpack Compose / Material 3.
- Build: standalone Gradle application in this directory.
- Application ID: `com.triomesh.android`.
- Minimum Android API: 26; compile/target API: 36.
- Native entry point: `app/src/main/java/com/triomesh/android/MainActivity.kt`.

Build locally with JDK 17 and Gradle 8.13 or compatible:

```bash
gradle -p apps/android assembleDebug
```

The Android CI job builds this target independently. A successful APK build is not physical-device verification or a release-ready certification.

## Platform ownership

Android owns its navigation, project browser, scene hierarchy, inspector, toolbars, dialogs, lifecycle, storage/document picker, touch/stylus input, haptics, accessibility, renderer integration, Gradle build, tests, signing, and Play release.

## Engine integration

The Android application will bind to the platform-neutral TRIOMESH engine through JNI/NDK. The stable C ABI contract is in `packages/engine-contract/include/triomesh/engine.h`. The current TypeScript engine remains the behavior reference until native implementation and parity tests exist.

## Current implementation status

The native application target and initial Compose shell exist. The production 3D viewport, native renderer, geometry-engine binding, project management, editing tools, device testing, and Play release pipeline remain unimplemented.

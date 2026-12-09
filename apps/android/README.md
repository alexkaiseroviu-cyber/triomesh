# TRIOMESH for Android

**Independent native application.** This project is not an Expo wrapper.

- Language/UI: Kotlin + Jetpack Compose / Material 3.
- Renderer: native OpenGL ES 2.0 through `GLSurfaceView`.
- Build: standalone Gradle application in this directory.
- Application ID: `com.triomesh.android`.
- Minimum Android API: 26; compile/target API: 36.
- Native entry point: `app/src/main/java/com/triomesh/android/MainActivity.kt`.

Build locally with JDK 17 and Gradle 8.13 or compatible:

```bash
gradle -p apps/android assembleDebug
```

The Android CI job builds this target independently. A successful APK build is not physical-device verification or release certification.

## Implemented native workspace

- OpenGL ES 2.0 3D viewport and perspective camera.
- One-finger orbit and two-finger pinch zoom.
- Cube creation control and camera reset.
- Native Compose application chrome and platform-specific layout.

## Platform ownership

Android owns navigation, project browser, scene hierarchy, inspector, toolbars, dialogs, lifecycle, storage/document picker, touch/stylus input, haptics, accessibility, renderer integration, Gradle build, tests, signing, and Play release.

## Engine integration and remaining work

The Android application is not yet bound to the authoritative native geometry engine through JNI/NDK. The stable C ABI draft is in `packages/engine-contract/include/triomesh/engine.h`. The current TypeScript engine remains the behavior reference until native implementation and parity tests exist.

Object selection/transforms, editable topology, mesh operations, project persistence/import/export, scene hierarchy, inspector, instrumentation tests, physical-device testing, and Play release pipeline remain outstanding. The current OpenGL viewport is a rendering/input prototype, not the production modeling engine.

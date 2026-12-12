# TRIOMESH

Professional 3D modeling, sculpting, animation, simulation, and rendering software.

## Three independent applications

- **Android:** native Kotlin + Jetpack Compose application in `apps/android`.
- **iOS / iPadOS:** native Swift + SwiftUI application in `apps/ios` with a MetalKit viewport backed by the native engine.
- **Desktop:** independent Electron desktop shell in `apps/desktop`, hosting the root Vite/React/Three.js studio during migration.

Android and iOS are separate native app targets. They do not share an Expo app, UI, navigation, or platform lifecycle. Desktop has a separate shell and desktop-specific workflows. The old Expo project remains isolated under `apps/mobile` as an optional migration/development bridge only; it is not used by platform CI and is not a release target.

## Shared technology boundary

Only platform-neutral contracts and domain logic are shared. Each app owns its interface, input, rendering integration, storage integration, platform APIs, build, tests, signing, packaging, and release pipeline.

- C ABI draft: `packages/engine-contract/include/triomesh/engine.h`.
- Project format v1 schema draft: `packages/engine-contract/project-format.schema.json`.
- Full architecture and migration gates: [docs/PLATFORM_ARCHITECTURE.md](docs/PLATFORM_ARCHITECTURE.md).

The C++17 native engine now generates validated mesh vertex/index buffers exposed through the C ABI, and the iOS app renders those engine-generated buffers with a custom MetalKit renderer. The TypeScript mesh engine remains the desktop/web reference implementation; deterministic native modeling operations and Android/desktop bindings are still future work.

## Platform build entry points

### Android

Requires JDK 17, Android SDK API 36, and Gradle 8.13:

```bash
gradle -p apps/android assembleDebug
```

### iOS / iPadOS

Requires macOS and Xcode:

```bash
xcodebuild -project apps/ios/TRIOMESH.xcodeproj -scheme TRIOMESH -sdk iphonesimulator -configuration Debug CODE_SIGNING_ALLOWED=NO build
```

### Desktop

Requires Node.js 22:

```bash
npm install
npm run build
npm --prefix apps/desktop install
npm run desktop:dev
```

For desktop development with a live Vite server, start `npm run dev` and set `TRIOMESH_DEV_SERVER=http://localhost:5173` when launching Electron.

## Existing desktop/web engineering foundation

- Three.js perspective viewport with orbit, pan, and zoom.
- Scene hierarchy, object selection, and visibility controls.
- Cube, sphere, and cone creation.
- Indexed polygon mesh representation with stable vertex, edge, and face IDs.
- Adjacency, connected components, boundary/non-manifold diagnostics, and topology validation.
- Initial mesh mutations and face operations with automated regression tests.
- TRIOMESH Neutral / Violet Studio visual system.

The current modeling engine is an early foundation, not a production-complete 3D suite. Advanced modeling, sculpting, UV, materials, rigging, animation, simulation, rendering, compositing, interchange, and full project management remain under development.

## Desktop/web development checks

```bash
npm install
npm test
npm run typecheck
npm run build
npm run desktop:validate
```

GitHub Actions validates the desktop/web foundation, native Android build, native iOS simulator build, and shared engine contracts in separate jobs. CI success does not replace physical-device testing, release signing, or store/distribution audits.

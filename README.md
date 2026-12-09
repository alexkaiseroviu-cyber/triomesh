# TRIOMESH

Professional 3D modeling, sculpting, animation, simulation, and rendering software.

## Independent platform applications

TRIOMESH is developed and released as three separate applications:

- **Android:** native Kotlin / Jetpack Compose application in `apps/android`.
- **iOS and iPadOS:** native Swift / SwiftUI application in `apps/ios`.
- **Desktop:** independent desktop application in `apps/desktop`; the current root Vite/React/Three.js studio is its active UI foundation during migration.

Android and iOS are not one shared Expo product. Their application code, navigation, controls, lifecycle, platform integrations, builds, tests, signing, and releases are independent. Desktop has its own workspace and desktop-specific workflows.

## Shared technology

Only platform-neutral components are shared: the versioned project format, engine contracts, deterministic geometry/modeling core, interchange specifications, and conformance test fixtures. Each platform owns its native UI, input, rendering integration, storage integration, packaging, and release pipeline.

The existing TypeScript mesh engine is the current reference implementation. The target architecture is a shared native geometry core with a stable C ABI and dedicated Android, iOS, and desktop bindings. Native-core parity is not yet complete.

See [Platform Architecture](docs/PLATFORM_ARCHITECTURE.md) for boundaries, responsibilities, and migration gates.

## Current engineering foundation

- Three.js perspective viewport with orbit, pan, and zoom.
- Scene hierarchy, object selection, and visibility controls.
- Cube, sphere, and cone creation.
- Indexed polygon mesh representation with stable vertex, edge, and face IDs.
- Adjacency, connected components, boundary/non-manifold diagnostics, and topology validation.
- Initial mesh mutations and face operations with automated regression tests.
- TRIOMESH Neutral / Violet Studio visual system.

The current modeling engine is an early foundation, not a production-complete 3D suite. Advanced modeling, sculpting, UV, materials, rigging, animation, simulation, rendering, compositing, interchange, and full project management remain under development.

## Legacy Expo bridge

`apps/mobile` is retained temporarily as a migration-only Expo bridge. It currently hosts the web studio through an Expo DOM component. It is not the final Android or iOS application architecture and must not be used as the production target for either platform. The native Android and iOS applications are separate targets under `apps/android` and `apps/ios`.

## Desktop/web development

From the repository root:

```bash
npm install
npm run dev
npm test
npm run typecheck
npm run build
```

These commands validate the current root web/desktop foundation only. They do not build or certify the independent native Android, iOS, or packaged desktop applications.

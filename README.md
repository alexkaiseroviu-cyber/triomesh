# TRIOMESH

Professional cross-platform 3D modeling, sculpting, animation and rendering application.

## Current foundation

The repository currently contains the first interactive studio shell:

- Adaptive workstation layout for desktop and compact mobile screens
- Three.js perspective viewport with orbit, pan and zoom controls
- Scene hierarchy with object selection and visibility toggles
- Primitive creation (cube, sphere and cone)
- Polygon mesh topology core with validated face normals, triangulation, face extrusion and face inset operations
- Built-in Node test suite for mesh topology and modeling operation invariants
- Inspector foundation with display and mesh metadata
- TRIOMESH Neutral / Violet Studio visual system

## Expo mobile application

An Expo iOS/Android app is being developed in `apps/mobile`. The current milestone mounts the existing Three.js studio through an Expo DOM component as an incremental bridge. It is configured for Expo Go; launch the tunnel-backed server with `npm run expo:go` from the repository root, then scan its QR code in Expo Go. Native project browsing, native inspector controls, and a native GPU viewport remain planned and must be validated on devices. See [`apps/mobile/README.md`](apps/mobile/README.md) and [`migration-progress.md`](migration-progress.md).

## Development

Requirements: Node.js 20+

```bash
npm install
npm run dev
```

Production verification:

```bash
npm test
npm run typecheck
npm run build
```

## Architecture direction

The UI is a starting shell, not a completed 3D engine. Interactive vertex/edge/face selection, bevel, loop cuts, sculpting, UV tools, materials, rigging, animation and rendering remain future milestones. The polygon mesh core is implemented as a separate, testable system; it is not yet wired into the viewport editing UI. The viewport environment and selection colors will remain independent of the application chrome theme.

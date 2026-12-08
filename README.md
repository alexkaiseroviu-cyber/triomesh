# TRIOMESH

Professional cross-platform 3D modeling, sculpting, animation and rendering application.

## Current foundation

- Adaptive workstation layout for desktop and compact mobile screens.
- Three.js perspective viewport with orbit, pan and zoom controls.
- Scene hierarchy with object selection and visibility toggles.
- Primitive creation (cube, sphere and cone).
- Indexed polygon mesh representation with stable vertex, edge, and face IDs, rebuilt adjacency, connected components, boundary/non-manifold diagnostics, and topology validation.
- Copy-on-write vertex/edge/face mutation, deletion, orphan cleanup, vertex merge, polygon subdivision, face extrusion, inset, and first-pass face bevel operations.
- Automated Node tests for cube/plane topology, disconnected components, adjacency, mutation safety, manifold diagnostics, and modeling operations.
- TRIOMESH Neutral / Violet Studio visual system.

The mesh geometry remains compatible with the existing Three.js viewport and face modeling flow. Vertex/edge picking, edge bevel, production loop cuts, Catmull–Clark subdivision, and a complete element-mode UI are not yet implemented; the current subdivision is linear polygon-to-quad refinement, not a smooth subdivision surface.

## Expo mobile application

The Expo iOS/Android app is developed in `apps/mobile`. It currently hosts the existing Three.js studio through an Expo DOM component.

## Development

```bash
npm install
npm run dev
npm test
npm run typecheck
npm run build
```

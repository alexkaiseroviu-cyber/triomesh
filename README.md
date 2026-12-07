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
- TRIOMESH Graphite Studio visual system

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

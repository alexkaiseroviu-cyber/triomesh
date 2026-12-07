# TRIOMESH

Professional cross-platform 3D modeling, sculpting, animation and rendering application.

## Current foundation

The repository currently contains the first interactive studio shell:

- Adaptive workstation layout for desktop and compact mobile screens
- Three.js perspective viewport with orbit, pan and zoom controls
- Scene hierarchy with object selection and visibility toggles
- Primitive creation (cube, sphere and cone)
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
npm run typecheck
npm run build
```

## Architecture direction

The UI is a starting shell, not a completed 3D engine. Modeling operations, transform gizmos, undo/redo history, persistence, asset import/export, sculpting, UV tools, materials, rigging, animation and rendering will be implemented as separate, testable systems. The viewport environment and selection colors will remain independent of the application chrome theme.

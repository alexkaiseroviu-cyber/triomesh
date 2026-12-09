# TRIOMESH Desktop

**Independent desktop application shell.** Desktop has its own Electron main process, isolated preload, window lifecycle, and desktop release path. Its current renderer is the root Vite/React/Three.js studio.

- Shell: Electron with context isolation, sandboxing, and Node integration disabled in the renderer.
- Renderer: root Vite production build at `dist/index.html`.
- Desktop main process: `main.cjs`.
- Preload bridge: `preload.cjs`.

From the repository root, build the studio and launch the shell:

```bash
npm install
npm run build
npm --prefix apps/desktop install
npm run desktop:dev
```

For a live Vite server, set `TRIOMESH_DEV_SERVER=http://localhost:5173` and launch the desktop app after starting `npm run dev`.

## Current desktop capabilities

The existing Three.js studio supplies the desktop 3D viewport, object hierarchy, inspector, transform controls, primitive creation, initial mesh editing operations, local autosave, JSON import/export, and undo/redo. The Electron shell provides a distinct desktop window and security boundary.

## Platform ownership

Desktop owns its desktop-first workspace, windows, menus, keyboard shortcuts, mouse/tablet input, docking/panels, native filesystem integration, drag-and-drop, GPU selection, packaging, updates, signing/notarization where applicable, and release lifecycle.

## Engine integration and remaining work

Desktop is not yet bound to the authoritative native geometry engine through a desktop binding. The TypeScript engine remains the current implementation until native-core parity is demonstrated with shared conformance fixtures.

Installer generation, native desktop filesystem APIs, advanced multi-window workflows, packaging/update strategy, signing/notarization, and a desktop release workflow remain unimplemented. The desktop shell is not yet a signed, packaged release.

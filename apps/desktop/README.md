# TRIOMESH Desktop

**Independent desktop shell established.** The existing root Vite/React/Three.js application remains the desktop studio UI foundation during migration.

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

## Platform ownership

Desktop owns its desktop-first workspace, windows, menus, keyboard shortcuts, mouse/tablet input, docking/panels, native filesystem integration, drag-and-drop, GPU selection, packaging, updates, signing/notarization where applicable, and release lifecycle.

## Engine integration

Desktop will bind to the platform-neutral TRIOMESH engine through its own desktop binding. The current TypeScript engine remains the behavior reference until native-core parity is demonstrated with shared conformance fixtures.

## Current implementation status

The Electron desktop shell is established and loads the root production web build. Installer generation, native desktop filesystem APIs, advanced multi-window workflows, and a native engine binding remain unimplemented. The desktop shell is not yet a signed, packaged release.

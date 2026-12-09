# TRIOMESH Desktop

This directory is the ownership boundary for the independent desktop application.

## Target implementation

- Desktop-first application and shell, with independent packaging and release lifecycle.
- Retain the existing Vite/React/Three.js studio as the desktop UI foundation during migration.
- Add native desktop integration for windowing, menus, filesystem, drag-and-drop, keyboard shortcuts, mouse/tablet input, GPU selection, and multi-window workflows.
- Keep desktop layouts and high-density modeling workflows independent of mobile navigation.
- Independent desktop builds, UI tests, installers, signing/notarization where applicable, and release pipeline.

## Engine integration

Desktop consumes the platform-neutral TRIOMESH engine contract through its own binding. It must not depend on Android or iOS application code.

The current TypeScript mesh engine remains a behavior reference until native-core parity is demonstrated with shared conformance fixtures.

## Status

**Desktop ownership boundary established; existing root Vite application remains the active desktop/web studio.**

A standalone packaged desktop binary and native desktop shell are not yet claimed by this scaffold.

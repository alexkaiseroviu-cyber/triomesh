# TRIOMESH Mobile (Expo)

This is the Expo iOS/Android application shell for TRIOMESH.

## Migration approach

The existing Three.js studio is hosted in an Expo DOM component for the first mobile milestone. This preserves the current modeling workspace while providing a native Expo application entry point. It is an incremental bridge, not the final native implementation.

Native migration order:
1. Native application shell and safe-area ownership.
2. Native project browser and recent-project workflow.
3. Native scene/outliner and inspector controls.
4. Native viewport gesture layer and platform input.
5. Evaluate native GPU rendering / WebGPU and move viewport rendering out of the DOM bridge when the target-device matrix is validated.

The DOM bridge is intentionally isolated to `components/studio-dom.tsx`. Native navigation and future native screens live under `app/`.

## Run in Expo Go

The project is configured to target Expo Go explicitly and use a tunnel, so the phone does not need to be on the same local network as the development host.

From the repository root:

```sh
npm install
npm run expo:go
```

Or from this directory:

```sh
npm install
npm run start:go
```

Open the generated QR code with the Expo Go app. The development server must remain running while the app is in use. Expo Go compatibility is supported by the SDK 56+ DOM component runtime used here; a successful CI export alone is not a live device launch test. Custom development builds are deferred unless a required native capability is unavailable in Expo Go.

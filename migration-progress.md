# TRIOMESH Web-to-Expo Migration Worklist

## Architecture decision

Keep the existing Vite/React/Three.js desktop and web application intact. Add a separate Expo application at `apps/mobile` for iOS and Android. Use an Expo DOM component as the initial compatibility bridge for the existing Three.js studio; migrate high-value mobile workflows to native React Native / `@expo/ui` screens incrementally. Do not rewrite or duplicate the geometry engine.

## Screen classification

| Area | Initial landing | Migration priority |
|---|---|---|
| 3D modeling studio | Expo DOM bridge | High; viewport and interaction need native performance evaluation |
| Project browser | Native screen (planned) | High |
| Scene/outliner | Existing DOM initially | High |
| Inspector / tool settings | Existing DOM initially | High |
| Sculpt, UV, materials, animation, rendering | Existing web workspaces / planned | Later, after engine capabilities mature |

## Platform requirements

- iOS and Android supported from the same Expo app.
- Phone layout is viewport-first; tablet can expose more persistent panels.
- Keep TRIOMESH Graphite Studio tokens: #090A0C, #111317, #191D22, #232830, #303640; text #F4F5F6 / #B8C0CA; champagne #D6BD8A reserved for brand and focus.
- Native screens must follow iOS and Android platform conventions rather than simply shrinking desktop UI.
- No external service is required at runtime for core modeling.

## Current status

- [x] Existing web studio assessed.
- [x] Expo app shell and router entry added.
- [x] Existing studio mounted through isolated Expo DOM component.
- [ ] Expo dependency installation and SDK compatibility verification.
- [ ] Expo export / typecheck in CI.
- [ ] Run on iOS and Android devices/simulators.
- [ ] Replace project browser and scene controls with native screens.
- [ ] Validate Three.js WebGL context and touch/orbit gestures on both platforms.

## Known limitation

The first Expo milestone reuses the existing web UI inside a DOM component. It does not yet provide a fully native viewport, native editing controls, or verified mobile GPU performance. Those are subsequent migration milestones.

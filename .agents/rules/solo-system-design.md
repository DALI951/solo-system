# Solo System — Monarch HUD Design Bible

Apply these design rules to all UI work in `solo_system`:

## Aesthetic Identity: Monarch Tactical System HUD
- **Tone**: High-precision Solo Leveling *System* holographic interface backed strictly by real-world athletic telemetry (never fake numbers or gimmicky bloat).
- **Signature Elements**:
  1. Full-bleed 3D sculpted 20-muscle anatomical figure with holographic callouts.
  2. Chamfered `SystemWindowCard` panels with precision corner reticles and top specular edge.
  3. Live-switchable **4 Sovereign HUD Themes** (`System Cyan`, `Shadow Monarch Violet`, `Red Gate Crimson`, `National Gold`) driven by `SoloThemeController`.
  4. Real-data 5-Axis Hunter Status Radar (`STR / AGI / VIT / END / FOC`) and Interactive Calisthenics Skill Trees.

## Typography Stack (Bundled SIL OFL Offline Fonts)
- **Display / Tactical Headers**: `Rajdhani` (Bold / SemiBold, uppercase labels with `1.2–2.0` tracking).
- **UI Body & Descriptions**: `Space Grotesk` (Regular / Medium / Bold).
- **Numbers, Timers, Codes, XP**: `JetBrains Mono` with `FontFeature.tabularFigures()`.

## Motion, Haptics & Accessibility
- Spring-press scale (`0.97`) on primary tactile controls (`TactileSystemButton`).
- Respect `profile.reducedMotion` (Stable HUD mode) across all decorative scanlines, ambient pulses, and celebration transitions.
- Respect `profile.hapticsEnabled` on every haptic trigger.
- Never block the user with unskippable animations; all celebration overlays dismiss cleanly on tap.

## Reliability & Data Preservation
- Always migrate saved local/cloud state forward cleanly (preserve all v1.x profiles, PRs, streaks, quests, and challenges when hydrating v4 schema).
- Enforce busy locks on long-running/async actions; allow cancelling active timers, dungeon raids, and background APK downloads cleanly.

# Solo System

AI-assisted bodyweight & calisthenics progression app for Android, featuring a Solo Leveling **System** aesthetic backed strictly by real-world athletic stats (sets, reps, daily volume, recovery %, and personal records).

## Features (v1.0.0)
- **Flagship Layout 02 — Floating Callout Radar**: Full-bleed continuous sculpted 3D anatomical figure with real-time 3D-tracked Front & Back muscle callouts, `Targets` / `Recovery` toggle, and tap-to-inspect Muscle Drawer.
- **Smart Full Intake & Awakening Max Test**: Tailors starting working sets from height, weight (BMI load), age, schedule, available gear, sensitive joint/injury flags, and 1-set maxes (with automatic beginner regressions at `0` reps and advanced progressions at `30+` reps).
- **4-Side Clothed-Photo Body Scan**: Guided Front/Left/Back/Right camera capture (fitted athletic wear supported, no shirtless scan required) with live parametric 3D silhouette proportion tuning and 100% on-device photo privacy.
- **Active Workout 3D/2D Demos & Adaptive PR Trials**: GPU-skinned Push-Ups, Squats, Pull-Ups, and Plank animations with `0.5×` slow-motion, `2D` schematic fallback, guided rep stepper, rest timer countdown, and Monthly + 3× Easy-Streak AI Breakthrough PR Trials.
- **Monthly & Yearly Friend Challenges + Minimal PR Alerts**: Compete fairly across Total Volume, Peak Single-Set PR, or Most Improved (%) without noisy social-feed clutter.
- **Background-Safe In-App Auto-Updater**: Checks GitHub Releases (`DALI951/solo-system`), downloads APKs inside an Android Foreground Service that survives app switching, shows live progress & completion/failure OS notifications, enforces concurrency locks, and supports Stop/Cancel with safe partial-file cleanup.
- **Update-Safe Metadata Preservation**: Atomic local persistence + mirrored backup + manual JSON Export/Restore.

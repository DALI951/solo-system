/**
 * Solo Leveling Fitness — Interactive 10-Layout UI Gallery & Sub-Screen Prototype
 * UI-Only Prototype (Mock Data, Real Interactive 3D WebGL Anatomy & State)
 */

(function () {
  'use strict';

  const { engine, render2DSchematic } = window.SoloAnatomy;

  // ================= REALISTIC ATHLETIC MOCK DATA (NO RPG XP/RANKS) =================
  const TODAY_QUEST = {
    title: 'UPPER PUSH & CORE',
    dayLabel: 'DAY 24 • WEEK 4',
    goalTag: 'Build Muscle • Chest Focus',
    primary: ['chest', 'front_delts', 'triceps', 'abs'],
    secondary: ['obliques', 'forearms'],
    completedLayout9: ['chest'], // for Layout 09 mid-session visual
    streakDays: 14,
    targetSets: 14,
    completedSets: 7,
    targetReps: 168,
    estMinutes: 32,
    prTrialStatus: {
      daysUntilMonthly: 5,
      easyStreak: 2, // 3 unlocks AI Breakthrough early!
      unlocked: false
    },
    exercises: [
      { id: 'pushup', name: 'Standard Push-Ups', muscle: 'chest', sets: 4, targetReps: 16, unit: 'reps', pr: 42, restSec: 75, done: true },
      { id: 'pike', name: 'Pike Push-Ups', muscle: 'front_delts', sets: 3, targetReps: 12, unit: 'reps', pr: 19, restSec: 75, done: false },
      { id: 'dips', name: 'Bench / Chair Dips', muscle: 'triceps', sets: 4, targetReps: 14, unit: 'reps', pr: 28, restSec: 60, done: false },
      { id: 'plank', name: 'Hollow Forearm Plank', muscle: 'abs', sets: 3, targetReps: 60, unit: 'sec', pr: 115, restSec: 45, done: false }
    ]
  };

  const RECOVERY_MAP = {
    chest: 98, front_delts: 94, triceps: 96, biceps: 92, forearms: 90,
    abs: 95, obliques: 93, traps: 76, lats: 71, lower_back: 82,
    glutes: 44, quads: 38, hamstrings: 42, calves: 62
  };

  const MUSCLE_INFO = {
    chest: { name: 'Pectoralis Major (Chest)', role: 'Primary Target', weeklySets: '12 / 14 sets', pr: '42 Push-Ups (+4)', lastTrained: '72h ago', ex: ['Standard Push-Ups • 4×16', 'Diamond Finisher • 2×10'] },
    front_delts: { name: 'Anterior & Lateral Delts', role: 'Primary Target', weeklySets: '9 / 12 sets', pr: '19 Pike Push-Ups', lastTrained: '68h ago', ex: ['Pike Push-Ups • 3×12', 'Push-Up Stabilizer'] },
    triceps: { name: 'Triceps Brachii', role: 'Primary Target', weeklySets: '10 / 12 sets', pr: '28 Bench Dips', lastTrained: '72h ago', ex: ['Bench Dips • 4×14', 'Push-Up Lockout'] },
    abs: { name: 'Rectus Abdominis (Core)', role: 'Primary Target', weeklySets: '9 / 12 sets', pr: '115s Forearm Plank', lastTrained: '48h ago', ex: ['Forearm Plank • 3×60s', 'Hollow Body Hold • 2×35s'] },
    obliques: { name: 'External Obliques', role: 'Secondary Stabilizer', weeklySets: '6 / 8 sets', pr: '65s Side Plank', lastTrained: '48h ago', ex: ['Plank Anti-Rotation'] },
    forearms: { name: 'Forearms & Grip', role: 'Secondary Stabilizer', weeklySets: '6 / 8 sets', pr: '75s Dead Hang', lastTrained: '48h ago', ex: ['Grip & Wrist Support'] },
    biceps: { name: 'Biceps Brachii', role: 'Rested (Pull Day)', weeklySets: '8 / 10 sets', pr: '14 Chin-Ups', lastTrained: '44h ago', ex: ['Scheduled Tomorrow (Pull)'] },
    traps: { name: 'Trapezius', role: 'Recovering (Pull Day)', weeklySets: '8 / 10 sets', pr: '12 Pull-Ups', lastTrained: '40h ago', ex: ['Scheduled Tomorrow (Pull)'] },
    lats: { name: 'Latissimus Dorsi (Lats)', role: 'Recovering (Pull Day)', weeklySets: '10 / 12 sets', pr: '12 Pull-Ups (+2)', lastTrained: '40h ago', ex: ['Scheduled Tomorrow (Pull)'] },
    lower_back: { name: 'Erector Spinae', role: 'Recovering', weeklySets: '6 / 8 sets', pr: '45s Arch Hold', lastTrained: '40h ago', ex: ['Active Recovery Ready'] },
    glutes: { name: 'Gluteus Maximus', role: 'Fatigued (Leg Day)', weeklySets: '12 / 12 sets', pr: '78 Bodyweight Squats', lastTrained: '18h ago', ex: ['Resting — 30h until ready'] },
    quads: { name: 'Quadriceps', role: 'Fatigued (Leg Day)', weeklySets: '14 / 14 sets', pr: '78 Bodyweight Squats', lastTrained: '18h ago', ex: ['Resting — 32h until ready'] },
    hamstrings: { name: 'Hamstrings', role: 'Fatigued (Leg Day)', weeklySets: '10 / 10 sets', pr: '22 Single-Leg Bridges', lastTrained: '18h ago', ex: ['Resting — 28h until ready'] },
    calves: { name: 'Gastrocnemius (Calves)', role: 'Recovering', weeklySets: '8 / 10 sets', pr: '52 Calf Raises', lastTrained: '18h ago', ex: ['Light Recovery Ready'] }
  };

  // ================= 10 DISTINCT SPATIAL LAYOUT DEFINITIONS =================
  const LAYOUTS = [
    {
      id: 1, code: '01', name: 'System Holo-HUD', tag: 'CLASSIC FRAMED',
      short: 'Luminous corner-bracket System frame, flanking micro-metrics, bold bottom Start CTA.',
      strengths: 'Unmistakably Solo Leveling while keeping stats crisp and centered. Great visual balance for first-time users.',
      ergonomics: 'Balanced center stage; thumb-zone Start button + clean 4-tab nav.'
    },
    {
      id: 2, code: '02', name: 'Floating Callout Radar', tag: 'ANATOMY LINES',
      short: 'Full-bleed 3D body with sharp SVG leader-lines pointing right to each target muscle & rep count.',
      strengths: 'Instant visual connection between every highlighted muscle and the exact exercise/sets you are doing today.',
      ergonomics: 'Tap any floating callout tag or muscle directly to inspect or jump into its 3D demo.'
    },
    {
      id: 3, code: '03', name: 'Orbital Telemetry Ring', tag: 'RADIAL HUD',
      short: 'Concentric holographic scanner arcs encircling the body + horizontal exercise card carousel.',
      strengths: 'Turns daily volume and weekly adherence into an iconic circular scanner ring around your physique.',
      ergonomics: 'Swipeable exercise cards right above the thumb-zone Start orb.'
    },
    {
      id: 4, code: '04', name: 'Asymmetric Thumb Rail', tag: 'ONE-HANDED PRO',
      short: '3D body offset left with a dedicated right-hand vertical quick-action rail for effortless thumb reach.',
      strengths: 'Best one-handed phone ergonomics—flip 360°, toggle Recovery, trigger AI Swap, or open PR Trial with your thumb.',
      ergonomics: 'Engineered specifically for large 6.5"+ smartphones held in one hand.'
    },
    {
      id: 5, code: '05', name: 'Frosted Glass Sheet', tag: 'SLEEK MODERN',
      short: 'Ultra-clean floating 3D figure above a modern frosted glass bottom sheet with challenge & recovery pills.',
      strengths: 'Blends flagship iOS/Material polish with subtle Solo Leveling neon restraint—zero harsh HUD clutter.',
      ergonomics: 'Familiar swipe-up sheet pattern keeps today\'s quest, recovery, and active challenge one glance away.'
    },
    {
      id: 6, code: '06', name: 'Dual-View Blueprint', tag: 'FRONT + BACK',
      short: 'Synchronized Front & Back 3D meshes side-by-side so anterior targets & posterior fatigue show at once.',
      strengths: 'Zero rotation required to inspect full-body muscle status—immediately see Chest targets AND Leg/Lat fatigue.',
      ergonomics: 'Both 3D viewports stay interactive; tap any muscle on either side.'
    },
    {
      id: 7, code: '07', name: 'Command Bento Grid', tag: 'MODULAR DATA',
      short: 'Tight modular bento tiles flanking a central 3D hero viewport for high-density data lovers.',
      strengths: 'Surfaces Volume, PR Trial countdown, Yearly Challenge gap, and AI Quick Swap simultaneously without scrolling.',
      ergonomics: 'Every bento tile is a large, clear tap target.'
    },
    {
      id: 8, code: '08', name: 'Minimalist Noir Hero', tag: 'ZERO CLUTTER',
      short: 'Pitch-black void with the towering glowing 3D body owning 75% of the screen and a single sharp CTA.',
      strengths: 'Maximum dramatic impact—your glowing anatomical build IS the entire home screen.',
      ergonomics: 'Calm, distraction-free entry into training; tap muscles or Start when ready.'
    },
    {
      id: 9, code: '09', name: 'Live Quest Energy Fill', tag: 'MID-DAY PROGRESS',
      short: 'Top segmented quest bar + completed muscles shifting to Sovereign Violet while remaining targets pulse cyan.',
      strengths: 'Satisfying visual reward as muscles physically "clear" from cyan to violet throughout your workout day.',
      ergonomics: 'Shows exact per-muscle completion badges right below the pedestal.'
    },
    {
      id: 10, code: '10', name: 'Rival Pulse & Dual Deck', tag: 'COMPETITIVE',
      short: 'Top live Challenge ticker + left readiness bar + dual thumb CTAs for Daily Quest & PR Trial.',
      strengths: 'Ideal for friends running Monthly/Yearly challenges—keeps your rival gap & PR Trial status always alive.',
      ergonomics: 'Split bottom deck gives instant 1-tap access to both today\'s workout and your Monthly/AI PR Trial.'
    }
  ];

  // ================= GLOBAL PROTOTYPE STATE =================
  const state = {
    section: 'layouts',        // layouts | workout | challenges | onboarding
    viewMode: 'focus',         // focus (Flagship Layout 02 default!) | grid
    activeLayoutId: 2,         // Layout 02 — Floating Callout Radar selected!
    layerMode: 'targets',      // targets | recovery
    autoSpin: false,           // Static clean hero pose by default so user controls 360° orbit!
    yaw: 0.18,                 // Subtle heroic 3/4 front angle
    pitch: 0.05,
    hoveredMuscle: null,
    selectedMuscle: null,
    aiSwapped: null,
    morph: { shoulderScale: 1.02, waistScale: 0.98, limbThickness: 1.02, heightScale: 1.0 },
    clothCheck: 'fitted',      // fitted | baggy (clothed-photo handling demo!)

    // Workout state
    woExercise: 'pushup',
    woSlowMo: false,
    wo2DMode: false,
    woSetNum: 2,
    woReps: 16,
    woEffort: 'solid',
    woEasyCount: 0,
    woPrUnlocked: false,
    woRestSec: 0,
    woRestTimer: null,
    woYaw: 0.68,
    woPitch: 0.16,

    // Challenges state
    challenges: [
      {
        id: 'c1', title: '2026–2027 Push-Up War', duration: 'YEARLY • 298d left',
        mode: 'Total Cumulative Volume', exercise: 'Push-Ups', accent: 'cyan',
        rows: [
          { name: 'Karim', val: 2982, pct: 100, me: false, delta: '+84 today' },
          { name: 'You', val: 2840, pct: 95, me: true, delta: '+64 today' },
          { name: 'Youssef', val: 2510, pct: 84, me: false, delta: '+48 today' }
        ]
      },
      {
        id: 'c2', title: 'December Squat Surge', duration: 'MONTHLY • 6d left',
        mode: 'Most Improved (% Growth)', exercise: 'Bodyweight Squats', accent: 'violet',
        rows: [
          { name: 'You', val: '+38%', pct: 100, me: true, delta: '56 → 78 max' },
          { name: 'Sara', val: '+34%', pct: 89, me: false, delta: '35 → 47 max' },
          { name: 'Karim', val: '+21%', pct: 55, me: false, delta: '70 → 85 max' }
        ]
      },
      {
        id: 'c3', title: 'Pull-Up Peak Duel (1v1)', duration: 'MONTHLY • 14d left',
        mode: 'Peak Single-Set PR', exercise: 'Pull-Ups', accent: 'cyan',
        rows: [
          { name: 'You', val: '12 reps', pct: 100, me: true, delta: 'New PR 3d ago' },
          { name: 'Omar', val: '11 reps', pct: 91, me: false, delta: '1 rep behind' }
        ]
      }
    ],
    prAlerts: [
      { who: 'Karim', text: 'Broke his Push-Up PR: 46 reps (+5)', time: '14m ago', kind: 'pr' },
      { who: 'Sara', text: 'Broke her Plank PR: 2m 05s (+20s)', time: '3h ago', kind: 'pr' },
      { who: 'Karim', text: 'Overtook #1 in 2026–2027 Push-Up War (+142)', time: 'Yesterday', kind: 'overtake' }
    ],

    // Onboarding state
    obStep: 1, // 1=Intake, 2=Awakening Max Test, 3=4-Side Body Scan
    obData: {
      height: 178, weight: 76, age: 25, sex: 'Male', days: 4, minutes: 35,
      goal: 'Build Muscle', focus: 'Chest & Push-Ups',
      gear: ['Bodyweight', 'Pull-Up Bar'],
      injuries: ['Left Wrist'],
      pushupMax: 22, pullupMax: 7, squatMax: 45, plankSec: 75,
      testMode: 'quick', // quick | live
      scansDone: { front: true, left: true, back: false, right: false }
    },
    obYaw: 0.25
  };

  // ================= HELPER SVG ICONS =================
  const ICONS = {
    home: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor"><path d="M12 3l8 6v11a1 1 0 0 1-1 1h-5v-6h-4v6H5a1 1 0 0 1-1-1V9l8-6z"/></svg>`,
    workout: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor"><path d="M6.5 6.5v11M17.5 6.5v11M3 9.5v5M21 9.5v5M6.5 12h11"/></svg>`,
    trophy: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor"><path d="M8 21h8M12 17v4M6 4h12v5a6 6 0 0 1-12 0V4zM6 6H3v2a3 3 0 0 0 3 3M18 6h3v2a3 3 0 0 1-3 3"/></svg>`,
    scan: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor"><path d="M4 8V5a1 1 0 0 1 1-1h3M16 4h3a1 1 0 0 1 1 1v3M20 16v3a1 1 0 0 1-1 1h-3M8 20H5a1 1 0 0 1-1-1v-3M12 8a2.5 2.5 0 1 0 0 5 2.5 2.5 0 0 0 0-5zM8 17c1-2 7-2 8 0"/></svg>`
  };

  function phoneBottomNavHTML(activeTab) {
    return `
      <div class="phone-bottom-nav">
        <button class="pnav-btn ${activeTab === 'layouts' ? 'active' : ''}" data-pnav="layouts">${ICONS.home}<span>System</span></button>
        <button class="pnav-btn ${activeTab === 'workout' ? 'active' : ''}" data-pnav="workout">${ICONS.workout}<span>Train</span></button>
        <button class="pnav-btn ${activeTab === 'challenges' ? 'active' : ''}" data-pnav="challenges">${ICONS.trophy}<span>Rivals</span></button>
        <button class="pnav-btn ${activeTab === 'onboarding' ? 'active' : ''}" data-pnav="onboarding">${ICONS.scan}<span>Body Scan</span></button>
      </div>
    `;
  }

  function phoneChromeWrap(innerHtml, activeTab, options = {}) {
    const recBg = state.layerMode === 'recovery' && activeTab === 'layouts' ? 'rec-bg' : '';
    const extraId = options.shellId ? `id="${options.shellId}"` : '';
    return `
      <div class="phone-shell" ${extraId}>
        <div class="phone-screen">
          <div class="body-glow-bg ${recBg}"></div>
          <div class="phone-statusbar">
            <span>9:41</span>
            <div class="phone-island"></div>
            <span style="display:flex;gap:5px;align-items:center;font-size:10px;">5G <span>▮▮▮</span></span>
          </div>
          <div class="phone-toast" data-role="phone-toast">
            <div class="toast-icon">⚡</div>
            <div class="toast-body">
              <div class="toast-kicker" data-role="toast-kicker">RIVAL PR BREAKTHROUGH</div>
              <div class="toast-msg" data-role="toast-msg">Karim broke his Push-Up PR: 46 reps (+5)!</div>
            </div>
          </div>
          ${innerHtml}
          ${options.hideNav ? '' : phoneBottomNavHTML(activeTab)}
          ${options.includeOverlays ? `
            <div class="drawer-scrim" data-role="drawer-scrim"></div>
            <div class="muscle-drawer" data-role="muscle-drawer"></div>
            <div class="ai-modal" data-role="ai-modal">
              <div class="ai-modal-sheet">
                <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:8px;">
                  <div>
                    <div class="sys-kicker">AI SYSTEM COACH</div>
                    <div class="sys-title" style="font-size:16px;">Live Session Adaptation</div>
                  </div>
                  <button class="wo-mini-btn" data-action="close-ai">✕</button>
                </div>
                <p style="font-size:11px;color:var(--text-muted);margin-bottom:10px;">
                  Need to adjust today's Upper Push quest without breaking your weekly progression? Pick a constraint:
                </p>
                <div style="display:flex;flex-direction:column;gap:7px;">
                  <button class="ctrl-btn" style="text-align:left;padding:9px 11px;" data-ai-swap="wrist">
                    <strong style="display:block;color:#fff;">Left Wrist Feels Tight</strong>
                    <span style="font-size:10px;color:var(--text-muted);">Swaps Standard Push-Ups → Knuckle / Dumbbell Neutral Push-Ups (zero wrist extension)</span>
                  </button>
                  <button class="ctrl-btn" style="text-align:left;padding:9px 11px;" data-ai-swap="time">
                    <strong style="display:block;color:#fff;">Only Have 15 Minutes Today</strong>
                    <span style="font-size:10px;color:var(--text-muted);">Compresses into 2 high-density supersets keeping 85% chest &amp; core stimulus</span>
                  </button>
                  <button class="ctrl-btn" style="text-align:left;padding:9px 11px;" data-ai-swap="energy">
                    <strong style="display:block;color:#fff;">Low Sleep / Feeling Drained</strong>
                    <span style="font-size:10px;color:var(--text-muted);">Reduces volume by 25% &amp; extends rest +20s to protect streak without overtraining</span>
                  </button>
                </div>
              </div>
            </div>
          ` : ''}
        </div>
      </div>
    `;
  }

  function layerToggleHTML() {
    const isRec = state.layerMode === 'recovery';
    return `
      <div class="sys-pill-toggle">
        <button class="${!isRec ? 'active' : ''}" data-set-layer="targets">TARGETS</button>
        <button class="${isRec ? 'active rec-active' : ''}" data-set-layer="recovery">RECOVERY</button>
      </div>
    `;
  }

  // ================= RENDER EACH OF THE 10 DISTINCT HOME LAYOUTS =================
  function renderHomeLayoutInner(layoutId, canvasIdPrefix) {
    const isRec = state.layerMode === 'recovery';
    const swapBanner = state.aiSwapped
      ? `<div style="font-size:9.5px;color:#a7f3d0;background:rgba(16,185,129,0.16);border:1px solid rgba(16,185,129,0.4);padding:4px 8px;border-radius:7px;margin-top:4px;">✦ AI Adapted: ${state.aiSwapped}</div>`
      : '';
    const prBadgeText = state.woPrUnlocked
      ? 'BREAKTHROUGH READY'
      : `PR TRIAL IN ${TODAY_QUEST.prTrialStatus.daysUntilMonthly}D`;

    const canvasSlot = (extraId = 'main', extraStyle = '') => `
      <div class="anatomy-canvas-wrap" data-anatomy-host="${canvasIdPrefix}-${extraId}" style="${extraStyle}">
        <canvas width="420" height="600" data-anatomy-canvas="${canvasIdPrefix}-${extraId}"></canvas>
        <div class="hover-muscle-badge" data-role="hover-badge"></div>
      </div>
    `;

    switch (layoutId) {
      // 01 — SYSTEM HOLO-HUD (Classic Framed Centerpiece)
      case 1:
        return `
          <div class="l01-wrap">
            <div class="l01-top">
              <div style="min-width:0;">
                <div class="sys-kicker">${TODAY_QUEST.dayLabel}</div>
                <div class="sys-title" style="font-size:14.5px;white-space:nowrap;">${TODAY_QUEST.title}</div>
              </div>
              ${layerToggleHTML()}
            </div>
            ${swapBanner}
            <div class="l01-stage hud-brackets">
              <div class="l01-wing-l">
                <div class="micro-stat"><div class="ms-lbl">Volume</div><div class="ms-val">168 <span>reps</span></div></div>
                <div class="micro-stat"><div class="ms-lbl">Sets</div><div class="ms-val">14 <span>total</span></div></div>
                <div class="micro-stat"><div class="ms-lbl">Streak</div><div class="ms-val">14 <span>days</span></div></div>
              </div>
              <div class="l01-wing-r">
                <div class="micro-stat"><div class="ms-lbl">Chest Rec</div><div class="ms-val" style="color:var(--emerald);">98%</div></div>
                <div class="micro-stat"><div class="ms-lbl">Legs Rec</div><div class="ms-val" style="color:var(--crimson);">38%</div></div>
                <div class="micro-stat" style="border-color:rgba(168,85,247,0.45);"><div class="ms-lbl" style="color:#d8b4fe;">Next PR</div><div class="ms-val" style="font-size:11px;color:#e9d5ff;">${state.woPrUnlocked ? 'READY' : '5 DAYS'}</div></div>
              </div>
              ${canvasSlot('main')}
            </div>
            <div style="display:flex;gap:7px;align-items:center;">
              <button class="sys-cta" data-action="go-workout" style="flex:1;">INITIATE DAILY QUEST</button>
              <button class="wo-mini-btn" data-action="open-ai" style="padding:11px 10px;border-radius:12px;">AI SWAP</button>
            </div>
          </div>
        `;

      // 02 — FLAGSHIP FLOATING CALLOUT RADAR (Dynamic 3D-Tracked Front & Back Leader-Lines!)
      case 2:
        return `
          <div class="l02-wrap">
            <div class="l02-header">
              <div style="min-width:0;">
                <div class="sys-kicker" style="color:var(--text-muted);letter-spacing:0.11em;white-space:nowrap;">DAY 24 • ${TODAY_QUEST.streakDays}D STREAK</div>
                <div class="sys-title" style="font-size:16.5px;letter-spacing:0.05em;white-space:nowrap;">${TODAY_QUEST.title}</div>
              </div>
              ${layerToggleHTML()}
            </div>
            ${swapBanner ? `<div style="padding:0 16px;">${swapBanner}</div>` : ''}
            <div class="l02-stage" data-role="callout-stage">
              ${canvasSlot('main')}
              <svg class="callout-svg" data-role="dynamic-callout-svg" viewBox="0 0 352 460" preserveAspectRatio="none"></svg>
              <div data-role="dynamic-callout-tags" style="position:absolute;inset:0;pointer-events:none;z-index:16;"></div>
              <div class="l02-stage-tools">
                <button class="l02-tool-pill" data-snap-angle="front">FRONT</button>
                <button class="l02-tool-pill" data-snap-angle="back">BACK 180°</button>
                <button class="l02-tool-pill" data-action="go-challenges" style="color:#d8b4fe;">WAR #2</button>
              </div>
            </div>
            <div class="l02-dock">
              <div class="l02-meta-row">
                <div>
                  <div style="font-size:11px;font-weight:600;color:#fff;">4 Exercises <span style="color:var(--text-muted);font-weight:500;">• 32 min • 168 reps</span></div>
                  <div style="font-family:var(--font-mono);font-size:9px;color:${state.woPrUnlocked ? '#d8b4fe' : 'var(--text-muted)'};margin-top:2px;">
                    ${state.woPrUnlocked ? '⚡ AI PR TRIAL UNLOCKED' : `NEXT PR TRIAL: ${TODAY_QUEST.prTrialStatus.daysUntilMonthly} DAYS`}
                  </div>
                </div>
                <div class="l02-dot-strip" title="Today's muscle readiness">
                  <i class="done"></i><i class="done"></i><i></i><i></i>
                </div>
              </div>
              <div class="l02-cta-row">
                <button class="sys-cta" data-action="go-workout" style="flex:1;padding:10.5px 12px;font-size:13px;">START DAILY QUEST</button>
                <button class="l02-ai-btn" data-action="open-ai" title="Live AI Workout Adaptation">✦ AI</button>
              </div>
            </div>
          </div>
        `;

      // 03 — ORBITAL TELEMETRY RING
      case 3:
        return `
          <div class="l03-wrap">
            <div style="display:flex;justify-content:space-between;align-items:center;gap:8px;">
              <div>
                <div class="sys-kicker" style="white-space:nowrap;">WEEKLY • 3/4 DAYS</div>
                <div class="sys-title" style="font-size:15px;white-space:nowrap;">${TODAY_QUEST.title}</div>
              </div>
              ${layerToggleHTML()}
            </div>
            <div class="l03-stage">
              <svg class="orbital-svg" viewBox="0 0 300 300">
                <circle cx="150" cy="150" r="134" fill="none" stroke="rgba(0,229,255,0.12)" stroke-width="2" stroke-dasharray="4 6"/>
                <circle cx="150" cy="150" r="122" fill="none" stroke="rgba(0,229,255,0.12)" stroke-width="5"/>
                <circle cx="150" cy="150" r="122" fill="none" stroke="${isRec ? '#f43f5e' : '#00e5ff'}" stroke-width="5"
                        stroke-linecap="round" stroke-dasharray="560 766" transform="rotate(-90 150 150)"/>
                <circle cx="150" cy="150" r="106" fill="none" stroke="rgba(168,85,247,0.35)" stroke-width="1.5" stroke-dasharray="18 10"/>
              </svg>
              ${canvasSlot('main')}
              <div style="position:absolute;bottom:6px;left:50%;transform:translateX(-50%);font-family:var(--font-mono);font-size:9px;color:var(--cyan);background:rgba(4,9,20,0.85);padding:3px 10px;border-radius:99px;border:1px solid rgba(0,229,255,0.28);z-index:12;white-space:nowrap;">
                TAP ANY MUSCLE • DRAG 360°
              </div>
            </div>
            <div class="l03-deck">
              <div class="l03-cards">
                ${TODAY_QUEST.exercises.map((ex) => `
                  <div class="l03-ex-chip" data-inspect-muscle="${ex.muscle}" style="cursor:pointer;">
                    <div style="font-family:var(--font-mono);font-size:8.5px;color:var(--cyan);">${ex.sets}×${ex.targetReps} ${ex.unit}</div>
                    <div style="font-size:11px;font-weight:700;color:#fff;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${ex.name}</div>
                    <div style="font-size:9px;color:var(--text-muted);">PR: ${ex.pr}</div>
                  </div>
                `).join('')}
              </div>
              <div style="display:flex;align-items:center;gap:8px;">
                <button class="sys-cta" data-action="go-workout" style="flex:1;padding:10px;">▶ BEGIN SESSION</button>
                <button class="wo-mini-btn" data-action="open-ai" style="padding:10px;">AI</button>
              </div>
            </div>
          </div>
        `;

      // 04 — ASYMMETRIC THUMB RAIL (One-Handed Pro)
      case 4:
        return `
          <div class="l04-wrap">
            <div style="display:flex;justify-content:space-between;align-items:flex-end;padding:0 4px;">
              <div>
                <div class="sys-kicker">${TODAY_QUEST.goalTag}</div>
                <div class="sys-title" style="font-size:18px;">${TODAY_QUEST.title}</div>
              </div>
              <span style="font-family:var(--font-mono);font-size:10px;color:var(--emerald);">● 98% READY</span>
            </div>
            <div class="l04-body-row">
              <div class="l04-stage">
                ${canvasSlot('main')}
              </div>
              <div class="l04-rail">
                <button class="rail-btn ${!isRec ? 'active' : ''}" data-set-layer="targets"><strong>TGT</strong>Targets</button>
                <button class="rail-btn ${isRec ? 'active' : ''}" data-set-layer="recovery"><strong>REC</strong>Fatigue</button>
                <button class="rail-btn" data-action="flip-back"><strong>180°</strong>Flip</button>
                <button class="rail-btn" data-action="open-ai"><strong>AI</strong>Swap</button>
                <button class="rail-btn violet" data-action="go-challenges"><strong>#2</strong>War</button>
                <button class="rail-btn violet" data-action="go-workout"><strong>PR</strong>${state.woPrUnlocked ? 'NOW' : '5d'}</button>
              </div>
            </div>
            <div style="background:rgba(7,15,32,0.88);border:1px solid rgba(0,229,255,0.24);border-radius:15px;padding:10px 12px;display:flex;align-items:center;justify-content:space-between;gap:10px;">
              <div>
                <div style="font-size:9.5px;color:var(--cyan);font-family:var(--font-mono);">UP NEXT • SET 1 OF 14</div>
                <div style="font-size:13px;font-weight:700;color:#fff;">Standard Push-Ups • 4×16</div>
              </div>
              <button class="sys-cta" data-action="go-workout" style="width:auto;padding:9px 16px;font-size:12px;">START</button>
            </div>
          </div>
        `;

      // 05 — FROSTED GLASS SHEET (Apple-Clean Meets Solo Leveling)
      case 5:
        return `
          <div class="l05-wrap">
            <div class="l05-stage">
              <div style="position:absolute;top:40px;left:16px;right:16px;display:flex;justify-content:space-between;align-items:center;z-index:14;">
                <span style="font-family:var(--font-display);font-weight:700;font-size:15px;letter-spacing:0.06em;">SOLO SYSTEM</span>
                ${layerToggleHTML()}
              </div>
              ${canvasSlot('main')}
            </div>
            <div class="l05-sheet">
              <div>
                <div class="sheet-handle"></div>
                <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:8px;">
                  <div>
                    <div class="sys-title" style="font-size:17px;">${TODAY_QUEST.title}</div>
                    <div style="font-size:11px;color:var(--text-muted);">4 exercises • 32 min • Push-Up PR: 42</div>
                  </div>
                  <button class="wo-mini-btn" data-action="open-ai">AI Adapt</button>
                </div>
                <div style="display:flex;gap:5px;flex-wrap:wrap;margin-bottom:9px;">
                  <span class="m-prog-pill" data-inspect-muscle="chest" style="cursor:pointer;">Chest • 98%</span>
                  <span class="m-prog-pill" data-inspect-muscle="front_delts" style="cursor:pointer;">Delts • 94%</span>
                  <span class="m-prog-pill" data-inspect-muscle="triceps" style="cursor:pointer;">Triceps • 96%</span>
                  <span class="m-prog-pill" data-inspect-muscle="quads" style="cursor:pointer;border-color:rgba(244,63,94,0.45);color:#fecdd3;">Quads • 38%</span>
                </div>
                <div style="background:rgba(4,10,22,0.75);border:1px solid rgba(168,85,247,0.3);border-radius:11px;padding:8px 10px;margin-bottom:10px;cursor:pointer;" data-action="go-challenges">
                  <div style="display:flex;justify-content:space-between;font-size:10px;margin-bottom:4px;">
                    <span style="color:#e9d5ff;font-weight:600;">Push-Up Year War</span>
                    <span style="font-family:var(--font-mono);color:var(--cyan);">#2 • 142 behind Karim</span>
                  </div>
                  <div class="lb-bar"><i style="width:94%;"></i></div>
                </div>
              </div>
              <button class="sys-cta" data-action="go-workout">START TODAY'S WORKOUT</button>
            </div>
          </div>
        `;

      // 06 — DUAL-VIEW BLUEPRINT (Front + Back Simultaneous!)
      case 6:
        return `
          <div class="l06-wrap">
            <div style="display:flex;justify-content:space-between;align-items:center;">
              <div>
                <div class="sys-kicker">FULL-BODY DUAL SCAN</div>
                <div class="sys-title" style="font-size:16px;">${TODAY_QUEST.title}</div>
              </div>
              ${layerToggleHTML()}
            </div>
            <div class="l06-split">
              <div class="l06-pane">
                <div class="l06-pane-lbl">ANTERIOR</div>
                ${canvasSlot('front')}
              </div>
              <div class="l06-pane">
                <div class="l06-pane-lbl">POSTERIOR</div>
                ${canvasSlot('back')}
              </div>
            </div>
            <div style="background:rgba(7,15,32,0.88);border:1px solid rgba(0,229,255,0.22);border-radius:14px;padding:10px 11px;">
              <div style="display:flex;justify-content:space-between;font-size:10.5px;margin-bottom:7px;color:var(--text-muted);">
                <span><strong style="color:var(--cyan);">Front:</strong> Chest, Delts, Abs</span>
                <span><strong style="color:var(--crimson);">Back:</strong> Glutes/Hams Resting</span>
              </div>
              <button class="sys-cta" data-action="go-workout" style="padding:10px;">LAUNCH WORKOUT • 14 SETS</button>
            </div>
          </div>
        `;

      // 07 — COMMAND BENTO GRID
      case 7:
        return `
          <div class="l07-wrap">
            <div class="l07-top-bento">
              <div class="bento-tile">
                <div class="sys-kicker" style="font-size:8.5px;">TODAY'S VOLUME</div>
                <div class="sys-title" style="font-size:19px;">168 <span style="font-size:11px;color:var(--cyan);">REPS</span></div>
                <div style="font-size:9.5px;color:var(--text-muted);">14 sets • ~32 min</div>
              </div>
              <div class="bento-tile violet" data-action="go-workout" style="cursor:pointer;">
                <div class="sys-kicker" style="font-size:8.5px;color:#d8b4fe;">PR EVALUATION</div>
                <div class="sys-title" style="font-size:15px;color:#f3e8ff;margin-top:2px;">${prBadgeText}</div>
                <div style="font-size:9.5px;color:#c4b5fd;">Monthly or 3× Easy</div>
              </div>
            </div>
            <div class="l07-hero">
              <div style="position:absolute;top:8px;left:10px;right:10px;display:flex;justify-content:space-between;align-items:center;z-index:12;">
                <span class="sys-kicker">${TODAY_QUEST.title}</span>
                ${layerToggleHTML()}
              </div>
              ${canvasSlot('main')}
            </div>
            <div class="l07-bot-bento">
              <div class="bento-tile" data-action="go-challenges" style="cursor:pointer;">
                <div class="sys-kicker" style="font-size:8.5px;">2027 PUSH-UP WAR</div>
                <div style="font-size:12px;font-weight:700;color:#fff;margin-top:2px;">2,840 <span style="font-size:10px;color:var(--cyan);">#2</span></div>
                <div style="font-size:9px;color:var(--text-muted);">142 behind Karim</div>
              </div>
              <div class="bento-tile" data-action="open-ai" style="cursor:pointer;border-color:rgba(0,229,255,0.38);">
                <div class="sys-kicker" style="font-size:8.5px;">AI COACH</div>
                <div style="font-size:11px;font-weight:700;color:#fff;margin-top:2px;">Sore joint?</div>
                <div style="font-size:9px;color:var(--cyan);">Tap to adapt →</div>
              </div>
            </div>
            <button class="sys-cta" data-action="go-workout" style="padding:10px;">START DAILY QUEST</button>
          </div>
        `;

      // 08 — MINIMALIST NOIR HERO (Zero Clutter Editorial)
      case 8:
        return `
          <div class="l08-wrap">
            <div style="display:flex;justify-content:space-between;align-items:center;z-index:12;">
              <div>
                <div style="font-family:var(--font-mono);font-size:9px;letter-spacing:0.18em;color:var(--text-muted);">DAY 24 • 14D STREAK</div>
                <div style="font-family:var(--font-display);font-size:21px;font-weight:700;letter-spacing:0.1em;">UPPER PUSH</div>
              </div>
              ${layerToggleHTML()}
            </div>
            <div class="l08-stage">
              ${canvasSlot('main')}
            </div>
            <div style="display:flex;flex-direction:column;gap:8px;z-index:12;">
              <div style="display:flex;justify-content:space-between;font-family:var(--font-mono);font-size:9.5px;color:var(--text-muted);padding:0 6px;">
                <span>CHEST • DELTS • TRICEPS • ABS</span>
                <span style="color:var(--cyan);">32 MIN</span>
              </div>
              <button class="l08-cta" data-action="go-workout">BEGIN QUEST</button>
            </div>
          </div>
        `;

      // 09 — LIVE QUEST ENERGY FILL (Mid-Day Completion Pedestal)
      case 9:
        return `
          <div class="l09-wrap">
            <div>
              <div style="display:flex;justify-content:space-between;align-items:center;gap:8px;margin-bottom:6px;">
                <div>
                  <div class="sys-kicker" style="white-space:nowrap;">QUEST PROGRESS • 50%</div>
                  <div class="sys-title" style="font-size:15px;white-space:nowrap;">${TODAY_QUEST.title}</div>
                </div>
                ${layerToggleHTML()}
              </div>
              <div class="seg-bar">
                <span class="done"></span><span class="now"></span><span></span><span></span>
              </div>
            </div>
            <div style="flex:1;position:relative;min-height:0;">
              ${canvasSlot('main')}
              <div style="position:absolute;top:6px;right:4px;z-index:12;background:rgba(124,58,237,0.22);border:1px solid rgba(168,85,247,0.55);border-radius:9px;padding:4px 8px;font-size:9px;color:#f3e8ff;">
                <strong style="color:#d8b4fe;">VIOLET</strong> = CLEARED
              </div>
            </div>
            <div class="l09-pills">
              <span class="m-prog-pill cleared" data-inspect-muscle="chest" style="cursor:pointer;">✓ Chest 100%</span>
              <span class="m-prog-pill" data-inspect-muscle="front_delts" style="cursor:pointer;">Delts 33%</span>
              <span class="m-prog-pill" data-inspect-muscle="triceps" style="cursor:pointer;">Triceps 0%</span>
              <span class="m-prog-pill" data-inspect-muscle="abs" style="cursor:pointer;">Core 0%</span>
            </div>
            <button class="sys-cta" data-action="go-workout" style="padding:10px;">RESUME QUEST (SET 8 / 14)</button>
          </div>
        `;

      // 10 — RIVAL PULSE & DUAL-ACTION DECK
      case 10:
      default:
        return `
          <div class="l10-wrap">
            <div class="rival-ticker" data-action="go-challenges">
              <span>⚡ <strong style="color:#fff;">Karim</strong> hit 46 Push-Ups PR</span>
              <span style="font-family:var(--font-mono);font-size:9.5px;color:var(--cyan);">WAR #2 →</span>
            </div>
            <div style="display:flex;justify-content:space-between;align-items:center;">
              <div>
                <div class="sys-kicker">${TODAY_QUEST.dayLabel}</div>
                <div class="sys-title" style="font-size:17px;">${TODAY_QUEST.title}</div>
              </div>
              ${layerToggleHTML()}
            </div>
            <div class="l10-mid">
              <div class="readiness-meter">
                <span style="font-family:var(--font-mono);font-size:8px;color:var(--cyan);">96%</span>
                <div class="rm-track"><div class="rm-fill"></div></div>
                <span style="font-family:var(--font-mono);font-size:7.5px;color:var(--text-muted);writing-mode:vertical-rl;transform:rotate(180deg);">READINESS</span>
              </div>
              <div style="flex:1;position:relative;">
                ${canvasSlot('main')}
              </div>
            </div>
            <div class="dual-cta-row">
              <button class="sys-cta" data-action="go-workout" style="font-size:12px;padding:11px 8px;">START QUEST</button>
              <button class="sys-cta violet" data-action="trigger-pr-trial" style="font-size:11.5px;padding:11px 8px;">${state.woPrUnlocked ? '⚡ PR TRIAL' : 'PR IN 5D'}</button>
            </div>
          </div>
        `;
    }
  }

  // ================= BUILD GALLERY GRID (ALL 10) =================
  const registeredCanvases = new Map(); // key => { canvas, layoutId, role, yawOffset }

  function renderGalleryGrid() {
    const grid = document.getElementById('galleryGrid');
    registeredCanvases.clear();
    grid.innerHTML = LAYOUTS.map((L) => `
      <article class="gallery-card">
        <div class="gallery-card-head">
          <div>
            <div class="gallery-card-num">CONCEPT ${L.code} • ${L.tag}</div>
            <div class="gallery-card-title">${L.name}</div>
          </div>
          <button class="gallery-open-btn" data-open-focus="${L.id}">Inspect →</button>
        </div>
        <div class="gallery-card-desc">${L.short}</div>
        <div class="mini-phone-stage" data-open-focus="${L.id}">
          ${phoneChromeWrap(renderHomeLayoutInner(L.id, `grid-${L.id}`), 'layouts', { includeOverlays: false })}
        </div>
      </article>
    `).join('');

    // Register every 3D canvas inside the 10 grid cards
    grid.querySelectorAll('canvas[data-anatomy-canvas]').forEach((canvas) => {
      const key = canvas.getAttribute('data-anatomy-canvas');
      const parts = key.split('-');
      const layoutId = parseInt(parts[1], 10);
      const role = parts[2] || 'main';
      registeredCanvases.set(key, {
        canvas,
        kind: 'home',
        layoutId,
        role,
        yawOffset: role === 'back' ? Math.PI : 0
      });
    });

    grid.querySelectorAll('[data-open-focus]').forEach((el) => {
      el.addEventListener('click', () => {
        const id = parseInt(el.getAttribute('data-open-focus'), 10);
        state.activeLayoutId = id;
        setViewMode('focus');
      });
    });
  }

  // ================= BUILD FOCUS MODE (1 INTERACTIVE PHONE) =================
  function renderFocusMode() {
    const listEl = document.getElementById('focusLayoutList');
    const mountEl = document.getElementById('focusPhoneMount');
    const inspEl = document.getElementById('focusInspector');
    registeredCanvases.clear();

    listEl.innerHTML = LAYOUTS.map((L) => `
      <button class="layout-list-item ${L.id === state.activeLayoutId ? 'active' : ''}" data-select-layout="${L.id}">
        <div class="lli-top"><span>${L.code}. ${L.name}</span><span class="lli-tag">${L.tag}</span></div>
        <div class="lli-sub">${L.short}</div>
      </button>
    `).join('');

    listEl.querySelectorAll('[data-select-layout]').forEach((btn) => {
      btn.addEventListener('click', () => {
        state.activeLayoutId = parseInt(btn.getAttribute('data-select-layout'), 10);
        state.selectedMuscle = null;
        renderFocusMode();
      });
    });

    const active = LAYOUTS.find((l) => l.id === state.activeLayoutId) || LAYOUTS[0];
    mountEl.innerHTML = phoneChromeWrap(
      renderHomeLayoutInner(active.id, `focus-${active.id}`),
      'layouts',
      { includeOverlays: true, shellId: 'focusPhoneShell' }
    );

    // Register canvases & bind real interactive 3D orbit + pixel-accurate muscle click!
    mountEl.querySelectorAll('canvas[data-anatomy-canvas]').forEach((canvas) => {
      const key = canvas.getAttribute('data-anatomy-canvas');
      const role = key.endsWith('-back') ? 'back' : (key.endsWith('-front') ? 'front' : 'main');
      const rec = {
        canvas,
        kind: 'home',
        layoutId: active.id,
        role,
        yawOffset: role === 'back' ? Math.PI : 0
      };
      registeredCanvases.set(key, rec);
      attach3DInteraction(canvas, rec, mountEl);
    });

    bindPhoneActions(mountEl);

    // Build right-side design critique & quick test controls
    inspEl.innerHTML = `
      <div class="panel-eyebrow">Concept ${active.code} Breakdown</div>
      <h3 style="font-family:var(--font-display);font-size:22px;letter-spacing:0.04em;">${active.name}</h3>
      <div class="inspector-card">
        <h4>Why This Layout Works</h4>
        <p>${active.strengths}</p>
      </div>
      <div class="inspector-card">
        <h4>Mobile Ergonomics</h4>
        <p>${active.ergonomics}</p>
      </div>
      <div class="inspector-card">
        <h4>Interactive 3D Body Controls</h4>
        <p>Drag directly on the 3D hologram inside the phone to rotate 360°, or click any muscle (Chest, Delts, Abs, Quads, Lats, etc.) to open its Muscle Inspector drawer.</p>
        <div class="control-row">
          <button class="ctrl-btn ${state.layerMode === 'targets' ? 'active' : ''}" id="inspTargets">Today's Targets</button>
          <button class="ctrl-btn ${state.layerMode === 'recovery' ? 'active' : ''}" id="inspRecovery">Recovery Heatmap</button>
          <button class="ctrl-btn" id="inspFront">Snap Front</button>
          <button class="ctrl-btn" id="inspBack">Snap Back</button>
          <button class="ctrl-btn violet" id="inspOpenAI">Test AI Swap</button>
        </div>
      </div>
      <div class="inspector-card">
        <h4>Quick-Inspect Any Muscle</h4>
        <div class="control-row">
          ${['chest', 'front_delts', 'triceps', 'abs', 'lats', 'quads', 'glutes'].map((m) => `
            <button class="ctrl-btn" data-quick-muscle="${m}">${m.replace('_', ' ')}</button>
          `).join('')}
        </div>
      </div>
    `;

    inspEl.querySelector('#inspTargets').onclick = () => setGlobalLayer('targets');
    inspEl.querySelector('#inspRecovery').onclick = () => setGlobalLayer('recovery');
    inspEl.querySelector('#inspFront').onclick = () => { state.autoSpin = false; state.yaw = 0.0; updateSpinBtn(); };
    inspEl.querySelector('#inspBack').onclick = () => { state.autoSpin = false; state.yaw = Math.PI; updateSpinBtn(); };
    inspEl.querySelector('#inspOpenAI').onclick = () => openAIModal(mountEl);
    inspEl.querySelectorAll('[data-quick-muscle]').forEach((b) => {
      b.onclick = () => openMuscleDrawer(mountEl, b.getAttribute('data-quick-muscle'));
    });

    if (state.selectedMuscle) {
      openMuscleDrawer(mountEl, state.selectedMuscle);
    }
  }

  function attach3DInteraction(canvas, rec, container) {
    let dragging = false;
    let moved = 0;
    let lastX = 0, lastY = 0;
    const host = canvas.parentElement;
    const hoverBadge = host.querySelector('[data-role="hover-badge"]');

    function getPickOpts() {
      return {
        yaw: (rec.kind === 'workout' ? state.woYaw : (rec.kind === 'onboarding' ? state.obYaw : state.yaw)) + (rec.yawOffset || 0),
        pitch: rec.kind === 'workout' ? state.woPitch : state.pitch,
        distance: rec.role === 'front' || rec.role === 'back' ? 3.25 : 2.95,
        morph: state.morph,
        exercise: rec.kind === 'workout' ? state.woExercise : 'idle',
        phase: globalPhase
      };
    }

    canvas.addEventListener('pointerdown', (e) => {
      dragging = true;
      moved = 0;
      lastX = e.clientX;
      lastY = e.clientY;
      canvas.setPointerCapture(e.pointerId);
    });

    canvas.addEventListener('pointermove', (e) => {
      if (dragging) {
        const dx = e.clientX - lastX;
        const dy = e.clientY - lastY;
        moved += Math.abs(dx) + Math.abs(dy);
        lastX = e.clientX;
        lastY = e.clientY;
        if (rec.kind === 'workout') {
          state.woYaw += dx * 0.012;
          state.woPitch = Math.max(-0.4, Math.min(0.65, state.woPitch + dy * 0.008));
        } else if (rec.kind === 'onboarding') {
          state.obYaw += dx * 0.012;
        } else {
          state.autoSpin = false;
          updateSpinBtn();
          state.yaw += dx * 0.012;
          state.pitch = Math.max(-0.35, Math.min(0.45, state.pitch + dy * 0.007));
        }
      } else if (rec.kind === 'home' && hoverBadge) {
        const m = engine.pickMuscle(canvas, e.clientX, e.clientY, getPickOpts());
        state.hoveredMuscle = m;
        if (m && MUSCLE_INFO[m]) {
          hoverBadge.textContent = `${MUSCLE_INFO[m].name.split('(')[0].trim()} • ${RECOVERY_MAP[m]}% REC`;
          hoverBadge.classList.add('show');
          canvas.style.cursor = 'pointer';
        } else {
          hoverBadge.classList.remove('show');
          canvas.style.cursor = 'grab';
        }
      }
    });

    canvas.addEventListener('pointerup', (e) => {
      if (!dragging) return;
      dragging = false;
      if (moved < 6 && rec.kind === 'home') {
        const m = engine.pickMuscle(canvas, e.clientX, e.clientY, getPickOpts());
        if (m) openMuscleDrawer(container, m);
      }
    });

    canvas.addEventListener('pointerleave', () => {
      state.hoveredMuscle = null;
      if (hoverBadge) hoverBadge.classList.remove('show');
    });
  }

  function closeMuscleDrawer(container) {
    container.querySelector('[data-role="muscle-drawer"]')?.classList.remove('open');
    container.querySelector('[data-role="drawer-scrim"]')?.classList.remove('open');
    state.selectedMuscle = null;
  }

  function openMuscleDrawer(container, muscleKey) {
    const info = MUSCLE_INFO[muscleKey];
    const drawer = container.querySelector('[data-role="muscle-drawer"]');
    const scrim = container.querySelector('[data-role="drawer-scrim"]');
    if (!info || !drawer) return;
    state.selectedMuscle = muscleKey;
    const rec = RECOVERY_MAP[muscleKey] || 95;
    const recColor = rec < 55 ? 'var(--crimson)' : (rec < 85 ? 'var(--amber)' : 'var(--emerald)');
    drawer.innerHTML = `
      <div style="display:flex;justify-content:space-between;align-items:flex-start;margin-bottom:8px;">
        <div>
          <div class="sys-kicker" style="color:${recColor};">${info.role} • ${rec}% RECOVERED</div>
          <div class="sys-title" style="font-size:16px;">${info.name}</div>
        </div>
        <button class="wo-mini-btn" data-close-drawer>✕</button>
      </div>
      <div style="display:grid;grid-template-columns:1fr 1fr;gap:7px;margin-bottom:9px;">
        <div style="background:#040914;border:1px solid rgba(0,229,255,0.22);border-radius:9px;padding:7px;">
          <div style="font-size:8.5px;font-family:var(--font-mono);color:var(--text-muted);">CURRENT PR</div>
          <div style="font-size:12px;font-weight:700;color:#fff;">${info.pr}</div>
        </div>
        <div style="background:#040914;border:1px solid rgba(0,229,255,0.22);border-radius:9px;padding:7px;">
          <div style="font-size:8.5px;font-family:var(--font-mono);color:var(--text-muted);">WEEKLY VOLUME</div>
          <div style="font-size:12px;font-weight:700;color:var(--cyan);">${info.weeklySets}</div>
        </div>
      </div>
      <div style="font-size:10.5px;color:var(--text-muted);margin-bottom:10px;">
        <strong style="color:#fff;">Today's Plan:</strong> ${info.ex.join('  •  ')}
      </div>
      <div style="display:flex;gap:7px;">
        <button class="sys-cta" style="font-size:11.5px;padding:9px;" data-drawer-demo="${muscleKey}">3D EXERCISE DEMO</button>
        <button class="wo-mini-btn" style="padding:9px 11px;" data-drawer-swap>AI SWAP</button>
      </div>
    `;
    if (scrim) {
      scrim.classList.add('open');
      scrim.onclick = () => closeMuscleDrawer(container);
    }
    drawer.classList.add('open');

    drawer.querySelector('[data-close-drawer]').onclick = () => closeMuscleDrawer(container);
    drawer.querySelector('[data-drawer-swap]').onclick = () => {
      closeMuscleDrawer(container);
      openAIModal(container);
    };
    drawer.querySelector('[data-drawer-demo]').onclick = () => {
      const map = { chest: 'pushup', front_delts: 'pushup', triceps: 'pushup', quads: 'squat', glutes: 'squat', hamstrings: 'squat', lats: 'pullup', biceps: 'pullup', traps: 'pullup', abs: 'plank', obliques: 'plank' };
      state.woExercise = map[muscleKey] || 'pushup';
      switchSection('workout');
    };
  }

  function openAIModal(container) {
    const modal = container.querySelector('[data-role="ai-modal"]');
    if (!modal) return;
    modal.classList.add('open');
  }

  function bindPhoneActions(container) {
    container.querySelectorAll('[data-pnav]').forEach((b) => {
      b.onclick = () => switchSection(b.getAttribute('data-pnav'));
    });
    container.querySelectorAll('[data-set-layer]').forEach((b) => {
      b.onclick = () => setGlobalLayer(b.getAttribute('data-set-layer'));
    });
    container.querySelectorAll('[data-inspect-muscle]').forEach((el) => {
      el.onclick = () => openMuscleDrawer(container, el.getAttribute('data-inspect-muscle'));
    });
    container.querySelectorAll('[data-action="go-workout"]').forEach((b) => {
      b.onclick = () => switchSection('workout');
    });
    container.querySelectorAll('[data-action="go-challenges"]').forEach((b) => {
      b.onclick = () => switchSection('challenges');
    });
    container.querySelectorAll('[data-action="flip-back"]').forEach((b) => {
      b.onclick = () => { state.autoSpin = false; state.yaw += Math.PI; updateSpinBtn(); };
    });
    container.querySelectorAll('[data-snap-angle]').forEach((b) => {
      b.onclick = () => {
        state.autoSpin = false;
        state.yaw = b.getAttribute('data-snap-angle') === 'back' ? Math.PI - 0.16 : 0.16;
        updateSpinBtn();
      };
    });
    container.querySelectorAll('[data-action="open-ai"]').forEach((b) => {
      b.onclick = () => openAIModal(container);
    });
    container.querySelectorAll('[data-action="close-ai"]').forEach((b) => {
      b.onclick = () => container.querySelector('[data-role="ai-modal"]')?.classList.remove('open');
    });
    container.querySelectorAll('[data-ai-swap]').forEach((b) => {
      b.onclick = () => {
        const key = b.getAttribute('data-ai-swap');
        const labels = {
          wrist: 'Knuckle Push-Ups swapped in (Wrist-Safe)',
          time: '15-Min Superset Mode active',
          energy: 'Recovery Volume (-25% sets, +20s rest)'
        };
        state.aiSwapped = labels[key];
        container.querySelector('[data-role="ai-modal"]')?.classList.remove('open');
        renderFocusMode();
        fireToast('AI SYSTEM ADAPTED', labels[key], 'cyan');
      };
    });
    container.querySelectorAll('[data-action="trigger-pr-trial"]').forEach((b) => {
      b.onclick = () => {
        state.woPrUnlocked = true;
        switchSection('workout');
        fireToast('PR TRIAL ACTIVE', 'Push for a clean single-set max to update your plan & notify friends!', 'violet');
      };
    });
  }

  // ================= SECTION 2: ACTIVE WORKOUT (3D / 2D DEMO) =================
  const WO_META = {
    pushup: { name: 'Standard Push-Ups', target: 16, unit: 'reps', pr: 42, muscles: 'Chest • Triceps • Front Delts', cues: ['Elbows ~45°', 'Full chest depth', 'Rigid core line'] },
    squat: { name: 'Bodyweight Squats', target: 24, unit: 'reps', pr: 78, muscles: 'Quads • Glutes • Hamstrings', cues: ['Knees track toes', 'Hips below parallel', 'Drive through mid-foot'] },
    pullup: { name: 'Strict Pull-Ups', target: 8, unit: 'reps', pr: 12, muscles: 'Lats • Biceps • Traps', cues: ['Full dead hang', 'Chest toward bar', 'Controlled 2s lower'] },
    plank: { name: 'Forearm Plank Hold', target: 60, unit: 'sec', pr: 115, muscles: 'Abs • Obliques • Glutes', cues: ['Squeeze glutes', 'Ribs tucked down', 'Neutral neck'] }
  };

  function renderWorkoutScreen() {
    const mount = document.getElementById('workoutPhoneMount');
    registeredCanvases.clear();
    const meta = WO_META[state.woExercise];
    const easyPct = Math.min(3, state.woEasyCount);

    const html = `
      <div class="wo-screen">
        <div style="display:flex;justify-content:space-between;align-items:center;">
          <div>
            <div class="sys-kicker">${state.woPrUnlocked ? '⚡ BREAKTHROUGH PR TRIAL' : 'ACTIVE QUEST • EXERCISE 1 / 4'}</div>
            <div class="sys-title" style="font-size:17px;">${meta.name}</div>
          </div>
          <span style="font-family:var(--font-mono);font-size:10px;color:${state.woPrUnlocked ? '#d8b4fe' : 'var(--cyan)'};">PR: ${meta.pr}</span>
        </div>

        <div class="wo-demo-stage">
          <div class="wo-demo-controls">
            <button class="wo-mini-btn ${state.woSlowMo ? 'active' : ''}" id="woBtnSlow">0.5× SLOW</button>
            <button class="wo-mini-btn ${state.wo2DMode ? 'active' : ''}" id="woBtn2D">${state.wo2DMode ? '2D ON' : '3D / 2D'}</button>
          </div>
          <div style="position:absolute;top:8px;left:9px;z-index:15;font-family:var(--font-mono);font-size:9px;color:var(--cyan);background:rgba(4,9,20,0.82);padding:3px 7px;border-radius:6px;">
            ${meta.muscles}
          </div>
          <div class="anatomy-canvas-wrap" style="height:100%;">
            <canvas width="460" height="360" id="woDemoCanvas"></canvas>
          </div>
          <div class="wo-cues">
            ${meta.cues.map((c) => `<span class="wo-cue">✓ ${c}</span>`).join('')}
          </div>
        </div>

        <div class="set-tracker-card">
          <div style="display:flex;justify-content:space-between;align-items:center;">
            <span style="font-family:var(--font-display);font-weight:700;font-size:15px;">SET ${state.woSetNum} OF 4</span>
            <span style="font-family:var(--font-mono);font-size:10px;color:${state.woRestSec > 0 ? 'var(--amber)' : 'var(--text-muted)'};" id="woRestLabel">
              ${state.woRestSec > 0 ? `REST TIMER: 0:${String(state.woRestSec).padStart(2, '0')}` : 'TARGET: ' + meta.target + ' ' + meta.unit}
            </span>
          </div>

          <div class="rep-stepper">
            <button class="step-btn" id="woDec">−</button>
            <div style="text-align:center;">
              <div style="font-family:var(--font-display);font-weight:700;font-size:28px;line-height:1;color:#fff;">${state.woReps}</div>
              <div style="font-family:var(--font-mono);font-size:9px;color:var(--cyan);text-transform:uppercase;">${meta.unit} completed</div>
            </div>
            <button class="step-btn" id="woInc">+</button>
          </div>

          <div>
            <div style="display:flex;justify-content:space-between;font-size:9.5px;color:var(--text-muted);margin-bottom:5px;">
              <span>HOW DID THIS SET FEEL?</span>
              <span style="font-family:var(--font-mono);color:${easyPct >= 3 ? '#d8b4fe' : 'var(--emerald)'};">Easy Streak: ${easyPct}/3</span>
            </div>
            <div class="effort-row">
              <button class="effort-btn easy ${state.woEffort === 'easy' ? 'active' : ''}" data-eff="easy">Too Easy</button>
              <button class="effort-btn solid ${state.woEffort === 'solid' ? 'active' : ''}" data-eff="solid">Solid</button>
              <button class="effort-btn maxed ${state.woEffort === 'maxed' ? 'active' : ''}" data-eff="maxed">Maxed Out</button>
            </div>
          </div>

          <button class="sys-cta ${state.woPrUnlocked ? 'violet' : ''}" id="woLogSet">
            ${state.woPrUnlocked ? '⚡ LOG NEW PR & NOTIFY FRIENDS' : 'COMPLETE SET & START REST'}
          </button>
        </div>
      </div>
    `;

    mount.innerHTML = phoneChromeWrap(html, 'workout', { includeOverlays: false });
    bindPhoneActions(mount);

    const canvas = mount.querySelector('#woDemoCanvas');
    const rec = { canvas, kind: 'workout', role: 'demo', yawOffset: 0 };
    registeredCanvases.set('workout-demo', rec);
    attach3DInteraction(canvas, rec, mount);

    mount.querySelector('#woBtnSlow').onclick = () => { state.woSlowMo = !state.woSlowMo; renderWorkoutScreen(); };
    mount.querySelector('#woBtn2D').onclick = () => { state.wo2DMode = !state.wo2DMode; renderWorkoutScreen(); };
    mount.querySelector('#woDec').onclick = () => { state.woReps = Math.max(1, state.woReps - 1); renderWorkoutScreen(); };
    mount.querySelector('#woInc').onclick = () => { state.woReps += 1; renderWorkoutScreen(); };
    mount.querySelectorAll('[data-eff]').forEach((b) => {
      b.onclick = () => { state.woEffort = b.getAttribute('data-eff'); renderWorkoutScreen(); };
    });

    mount.querySelector('#woLogSet').onclick = () => {
      if (state.woPrUnlocked) {
        const newPR = Math.max(meta.pr + 3, state.woReps);
        meta.pr = newPR;
        state.woPrUnlocked = false;
        state.woEasyCount = 0;
        state.prAlerts.unshift({ who: 'You', text: `New ${meta.name} PR: ${newPR} ${meta.unit}! Friends notified.`, time: 'Just now', kind: 'pr' });
        fireToast('NEW PERSONAL RECORD!', `${meta.name}: ${newPR} ${meta.unit} — Plan upgraded & rivals notified!`, 'violet');
        renderWorkoutScreen();
        return;
      }
      if (state.woEffort === 'easy') {
        state.woEasyCount += 1;
        if (state.woEasyCount >= 3) {
          state.woPrUnlocked = true;
          state.woReps = meta.pr + 2;
          fireToast('AI BREAKTHROUGH DETECTED', '3 consecutive "Too Easy" sets! Early PR Trial unlocked.', 'violet');
          renderWorkoutScreen();
          return;
        }
      } else {
        state.woEasyCount = 0;
      }
      state.woSetNum = state.woSetNum >= 4 ? 1 : state.woSetNum + 1;
      startRestTimer(60);
      renderWorkoutScreen();
    };

    // Sync side exercise buttons
    document.querySelectorAll('[data-wo-ex]').forEach((b) => {
      b.classList.toggle('active', b.getAttribute('data-wo-ex') === state.woExercise);
    });
  }

  function startRestTimer(seconds) {
    if (state.woRestTimer) clearInterval(state.woRestTimer);
    state.woRestSec = seconds;
    state.woRestTimer = setInterval(() => {
      state.woRestSec -= 1;
      const lbl = document.getElementById('woRestLabel');
      if (lbl && state.woRestSec > 0) {
        lbl.textContent = `REST TIMER: 0:${String(state.woRestSec).padStart(2, '0')}`;
      }
      if (state.woRestSec <= 0) {
        clearInterval(state.woRestTimer);
        state.woRestTimer = null;
        if (lbl) lbl.textContent = 'REST COMPLETE — NEXT SET';
      }
    }, 1000);
  }

  // ================= SECTION 3: CHALLENGES & PR ALERTS =================
  function renderChallengesScreen() {
    const mount = document.getElementById('challengesPhoneMount');
    registeredCanvases.clear();

    const html = `
      <div class="ch-screen">
        <div style="display:flex;justify-content:space-between;align-items:center;">
          <div>
            <div class="sys-kicker">RIVALS &amp; CHALLENGES</div>
            <div class="sys-title" style="font-size:18px;">Active Wars (3)</div>
          </div>
          <button class="wo-mini-btn" id="btnNewChallenge" style="border-color:var(--cyan);color:var(--cyan);">+ NEW</button>
        </div>

        ${state.challenges.map((c) => `
          <div class="ch-card ${c.accent === 'violet' ? 'violet' : ''}">
            <div style="display:flex;justify-content:space-between;align-items:flex-start;gap:6px;">
              <div>
                <div style="font-family:var(--font-mono);font-size:8.5px;color:${c.accent === 'violet' ? '#d8b4fe' : 'var(--cyan)'};">${c.duration} • ${c.mode.toUpperCase()}</div>
                <div style="font-family:var(--font-display);font-weight:700;font-size:15px;color:#fff;">${c.title}</div>
              </div>
              <span style="font-size:9px;background:rgba(255,255,255,0.06);padding:3px 7px;border-radius:6px;color:var(--text-muted);">${c.exercise}</span>
            </div>
            <div style="display:flex;flex-direction:column;gap:5px;">
              ${c.rows.map((r, i) => `
                <div class="lb-row ${r.me ? 'me' : ''}">
                  <span class="lb-rank">#${i + 1}</span>
                  <div class="lb-bar-wrap">
                    <div style="display:flex;justify-content:space-between;">
                      <strong style="color:${r.me ? '#fff' : '#cbd5e1'};">${r.name}</strong>
                      <span style="font-family:var(--font-mono);font-size:10px;color:${r.me ? 'var(--cyan)' : '#e2e8f0'};">${r.val} <span style="color:var(--text-dim);font-size:9px;">(${r.delta})</span></span>
                    </div>
                    <div class="lb-bar"><i style="width:${r.pct}%;"></i></div>
                  </div>
                </div>
              `).join('')}
            </div>
          </div>
        `).join('')}

        <div style="margin-top:4px;">
          <div class="sys-kicker" style="color:#d8b4fe;margin-bottom:6px;">RECENT PR &amp; OVERTAKE ALERTS (NO FEED BLOAT)</div>
          <div style="display:flex;flex-direction:column;gap:6px;">
            ${state.prAlerts.slice(0, 4).map((a) => `
              <div class="alert-item">
                <span style="font-size:14px;">${a.kind === 'pr' ? '⚡' : '🔥'}</span>
                <div style="flex:1;">
                  <div><strong style="color:#fff;">${a.who}</strong> <span style="color:#d8e6f8;">${a.text}</span></div>
                  <div style="font-size:9px;color:var(--text-dim);font-family:var(--font-mono);">${a.time}</div>
                </div>
              </div>
            `).join('')}
          </div>
        </div>

        <div class="ai-modal" id="newChallengeModal">
          <div class="ai-modal-sheet">
            <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:10px;">
              <div>
                <div class="sys-kicker">CREATE CHALLENGE</div>
                <div class="sys-title" style="font-size:16px;">Invite Friends (1v1 or Squad)</div>
              </div>
              <button class="wo-mini-btn" id="closeChModal">✕</button>
            </div>
            <div class="ob-grid-2" style="margin-bottom:8px;">
              <div class="ob-field"><label>Exercise</label><select id="chEx"><option>Push-Ups</option><option>Pull-Ups</option><option>Squats</option><option>Running (km)</option></select></div>
              <div class="ob-field"><label>Duration</label><select id="chDur"><option>1 Month</option><option>1 Year</option><option>1 Week</option></select></div>
            </div>
            <div class="ob-field" style="margin-bottom:10px;">
              <label>Scoring Rule (Fair Across Skill Levels)</label>
              <select id="chMode">
                <option>Total Cumulative Volume</option>
                <option>Peak Single-Set PR</option>
                <option>Most Improved (% Growth)</option>
              </select>
            </div>
            <button class="sys-cta" id="confirmNewCh">LAUNCH CHALLENGE</button>
          </div>
        </div>
      </div>
    `;

    mount.innerHTML = phoneChromeWrap(html, 'challenges', { includeOverlays: false });
    bindPhoneActions(mount);

    const modal = mount.querySelector('#newChallengeModal');
    mount.querySelector('#btnNewChallenge').onclick = () => modal.classList.add('open');
    mount.querySelector('#closeChModal').onclick = () => modal.classList.remove('open');
    mount.querySelector('#confirmNewCh').onclick = () => {
      const ex = mount.querySelector('#chEx').value;
      const dur = mount.querySelector('#chDur').value;
      const mode = mount.querySelector('#chMode').value;
      state.challenges.unshift({
        id: 'c' + Date.now(),
        title: `${dur} ${ex} Challenge`,
        duration: `${dur.toUpperCase()} • JUST STARTED`,
        mode,
        exercise: ex,
        accent: 'violet',
        rows: [
          { name: 'You', val: '0', pct: 20, me: true, delta: 'Ready' },
          { name: 'Karim', val: 'Invited', pct: 10, me: false, delta: 'Pending' }
        ]
      });
      modal.classList.remove('open');
      renderChallengesScreen();
      fireToast('CHALLENGE CREATED', `${dur} ${ex} (${mode}) invite sent to squad!`, 'cyan');
    };
  }

  // ================= SECTION 4: SMART INTAKE + AWAKENING MAX + 4-SIDE SCAN =================
  function computeProgression(exercise, maxVal) {
    if (exercise === 'pushup') {
      if (maxVal <= 0) return { tier: 'Incline Push-Ups (Regression)', work: '3 × 8–10 reps', note: '0 standard push-ups detected → safe incline ramp' };
      if (maxVal < 10) return { tier: 'Knee / Standard Blend', work: `4 × ${Math.max(4, Math.round(maxVal * 0.65))} reps`, note: 'Building strict full-ROM base strength' };
      if (maxVal <= 30) return { tier: 'Standard Push-Ups', work: `4 × ${Math.round(maxVal * 0.72)} reps`, note: 'Optimal 72% hypertrophy working sets' };
      return { tier: 'Diamond / Archer Push-Ups (Scaled Up)', work: `4 × ${Math.min(18, Math.round(maxVal * 0.42))} reps`, note: '30+ max detected → higher leverage for muscle growth' };
    }
    if (exercise === 'pullup') {
      if (maxVal <= 0) return { tier: 'Australian Rows + Negatives', work: '4 × 6 slow eccentrics', note: '0 pull-ups detected → builds first strict pull-up' };
      if (maxVal <= 15) return { tier: 'Strict Pull-Ups', work: `4 × ${Math.max(3, Math.round(maxVal * 0.7))} reps`, note: 'Clean progressive overload volume' };
      return { tier: 'Chest-to-Bar / Weighted Pull-Ups', work: '4 × 10 explosive reps', note: 'High-strength progression unlocked' };
    }
    return { tier: 'Bodyweight Squats', work: `4 × ${Math.max(10, Math.round(maxVal * 0.65))} reps`, note: 'Scaled to BMI & knee safety profile' };
  }

  function renderOnboardingScreen() {
    const mount = document.getElementById('onboardingPhoneMount');
    registeredCanvases.clear();
    const d = state.obData;
    const bmi = (d.weight / Math.pow(d.height / 100, 2)).toFixed(1);

    let stepBody = '';
    if (state.obStep === 1) {
      stepBody = `
        <div class="ob-grid-2">
          <div class="ob-field"><label>Height (cm)</label><input type="number" id="obH" value="${d.height}"/></div>
          <div class="ob-field"><label>Weight (kg)</label><input type="number" id="obW" value="${d.weight}"/></div>
          <div class="ob-field"><label>Age</label><input type="number" id="obAge" value="${d.age}"/></div>
          <div class="ob-field"><label>Days / Week</label><select id="obDays">${[3, 4, 5, 6].map((n) => `<option ${d.days === n ? 'selected' : ''}>${n} days</option>`).join('')}</select></div>
        </div>
        <div style="font-size:10px;color:var(--cyan);font-family:var(--font-mono);background:rgba(0,229,255,0.08);border:1px solid rgba(0,229,255,0.22);border-radius:9px;padding:6px 9px;">
          BMI ${bmi} • Relative bodyweight load factored into joint impact &amp; volume
        </div>
        <div>
          <div class="sys-kicker" style="margin-bottom:5px;">PRIMARY GOAL ARCHETYPE</div>
          <div class="chip-grid">
            ${['Build Muscle', 'Max Strength', 'High-Rep Endurance', 'Fat Loss', 'Balanced'].map((g) => `
              <button class="sel-chip ${d.goal === g ? 'active' : ''}" data-ob-goal="${g}">${g}</button>
            `).join('')}
          </div>
        </div>
        <div>
          <div class="sys-kicker" style="margin-bottom:5px;">AVAILABLE GEAR (+ BODYWEIGHT)</div>
          <div class="chip-grid">
            ${['Bodyweight', 'Pull-Up Bar', 'Dumbbells', 'Bands', 'Running'].map((g) => `
              <button class="sel-chip ${d.gear.includes(g) ? 'active' : ''}" data-ob-gear="${g}">${g}</button>
            `).join('')}
          </div>
        </div>
        <div>
          <div class="sys-kicker" style="color:#fda4af;margin-bottom:5px;">INJURY / SENSITIVE JOINTS (AI AUTO-SWAPS)</div>
          <div class="chip-grid">
            ${['Left Wrist', 'Shoulders', 'Lower Back', 'Knees', 'Ankles'].map((j) => `
              <button class="sel-chip warn ${d.injuries.includes(j) ? 'active' : ''}" data-ob-inj="${j}">${j}</button>
            `).join('')}
          </div>
        </div>
        <button class="sys-cta" id="obNext1" style="margin-top:auto;">NEXT: AWAKENING MAX TEST →</button>
      `;
    } else if (state.obStep === 2) {
      const pushPlan = computeProgression('pushup', d.pushupMax);
      const pullPlan = computeProgression('pullup', d.pullupMax);
      const legPlan = computeProgression('squat', d.squatMax);
      stepBody = `
        <div style="display:flex;justify-content:space-between;align-items:center;">
          <span style="font-size:11px;color:var(--text-muted);">Type your 1-set max (try <strong style="color:#fff;">0</strong> or <strong style="color:#fff;">35</strong>!)</span>
          <div class="sys-pill-toggle">
            <button class="${d.testMode === 'quick' ? 'active' : ''}" data-tmode="quick">QUICK</button>
            <button class="${d.testMode === 'live' ? 'active' : ''}" data-tmode="live">LIVE TIMER</button>
          </div>
        </div>

        <div class="ch-card" style="gap:6px;">
          <div style="display:flex;justify-content:space-between;align-items:center;">
            <strong style="font-size:12px;">Push-Ups Max (1 Set)</strong>
            <input type="number" min="0" max="150" id="maxPush" value="${d.pushupMax}" style="width:64px;text-align:center;background:#040914;border:1px solid var(--cyan);border-radius:7px;color:#fff;font-family:var(--font-display);font-weight:700;font-size:16px;padding:2px;"/>
          </div>
          <div style="font-size:10.5px;color:var(--cyan);font-weight:600;">→ ${pushPlan.tier} • ${pushPlan.work}</div>
          <div style="font-size:9.5px;color:var(--text-muted);">${pushPlan.note}</div>
        </div>

        <div class="ch-card" style="gap:6px;">
          <div style="display:flex;justify-content:space-between;align-items:center;">
            <strong style="font-size:12px;">Pull-Ups Max (1 Set)</strong>
            <input type="number" min="0" max="60" id="maxPull" value="${d.pullupMax}" style="width:64px;text-align:center;background:#040914;border:1px solid var(--cyan);border-radius:7px;color:#fff;font-family:var(--font-display);font-weight:700;font-size:16px;padding:2px;"/>
          </div>
          <div style="font-size:10.5px;color:var(--cyan);font-weight:600;">→ ${pullPlan.tier} • ${pullPlan.work}</div>
          <div style="font-size:9.5px;color:var(--text-muted);">${pullPlan.note}</div>
        </div>

        <div class="ch-card" style="gap:6px;">
          <div style="display:flex;justify-content:space-between;align-items:center;">
            <strong style="font-size:12px;">Bodyweight Squats Max</strong>
            <input type="number" min="0" max="200" id="maxSquat" value="${d.squatMax}" style="width:64px;text-align:center;background:#040914;border:1px solid var(--cyan);border-radius:7px;color:#fff;font-family:var(--font-display);font-weight:700;font-size:16px;padding:2px;"/>
          </div>
          <div style="font-size:10.5px;color:var(--cyan);font-weight:600;">→ ${legPlan.tier} • ${legPlan.work}</div>
          <div style="font-size:9.5px;color:var(--text-muted);">${legPlan.note}</div>
        </div>

        <button class="sys-cta" id="obNext2" style="margin-top:auto;">NEXT: 4-SIDE 3D BODY SCAN →</button>
      `;
    } else {
      const doneCount = Object.values(d.scansDone).filter(Boolean).length;
      const isBaggy = state.clothCheck === 'baggy';
      stepBody = `
        <div class="scan-4-grid">
          ${['front', 'left', 'back', 'right'].map((side) => `
            <div class="scan-slot ${d.scansDone[side] ? 'done' : ''}" data-scan-side="${side}">
              <strong>${side.toUpperCase()}</strong>
              <span>${d.scansDone[side] ? '✓ Captured' : 'Tap Scan'}</span>
            </div>
          `).join('')}
        </div>

        <div style="background:${isBaggy ? 'rgba(245,158,11,0.14)' : 'rgba(16,185,129,0.12)'};border:1px solid ${isBaggy ? 'rgba(245,158,11,0.48)' : 'rgba(16,185,129,0.38)'};border-radius:11px;padding:7px 9px;font-size:9.5px;">
          <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:4px;">
            <strong style="color:${isBaggy ? '#fde68a' : '#a7f3d0'};">${isBaggy ? '⚠ Loose Hoodie Detected' : '✓ Fitted Tee & Shorts OK'}</strong>
            <div class="sys-pill-toggle">
              <button class="${!isBaggy ? 'active' : ''}" data-cloth-sim="fitted" style="padding:2px 7px;font-size:8.5px;">FITTED</button>
              <button class="${isBaggy ? 'active rec-active' : ''}" data-cloth-sim="baggy" style="padding:2px 7px;font-size:8.5px;">BAGGY</button>
            </div>
          </div>
          <div style="color:var(--text-muted);line-height:1.35;">
            ${isBaggy
              ? 'Bulky fabric hides waist/shoulder contour. Switch to a fitted tee for best scan, or keep height/weight prior estimate.'
              : 'No shirtless photo needed — SMPL-X uses your height (178cm), weight (76kg) & 3D joint keypoints through fitted wear.'}
          </div>
        </div>

        <div style="height:224px;position:relative;border-radius:16px;border:1px solid rgba(0,229,255,0.28);background:rgba(4,9,20,0.72);overflow:hidden;">
          <div style="position:absolute;top:7px;left:9px;z-index:12;font-family:var(--font-mono);font-size:8.5px;color:var(--cyan);">
            SCULPTED MESH • ${doneCount}/4 ANGLES
          </div>
          <div style="position:absolute;top:7px;right:9px;z-index:12;font-family:var(--font-mono);font-size:8.5px;color:var(--emerald);">
            🔒 PHOTOS PRIVATE
          </div>
          <div class="anatomy-canvas-wrap">
            <canvas width="420" height="360" id="obScanCanvas"></canvas>
          </div>
        </div>

        <div class="ch-card" style="gap:5px;padding:8px 10px;">
          <div class="sys-kicker" style="font-size:8.5px;">LIVE PROPORTION MORPH (FROM 4-SIDE SILHOUETTE)</div>
          <div class="slider-row"><span style="width:66px;">Shoulders</span><input type="range" id="slSh" min="0.86" max="1.22" step="0.02" value="${state.morph.shoulderScale}"/></div>
          <div class="slider-row"><span style="width:66px;">Waist</span><input type="range" id="slWa" min="0.84" max="1.20" step="0.02" value="${state.morph.waistScale}"/></div>
          <div class="slider-row"><span style="width:66px;">Limb Mass</span><input type="range" id="slLi" min="0.84" max="1.22" step="0.02" value="${state.morph.limbThickness}"/></div>
        </div>

        <button class="sys-cta" id="obFinish">COMPLETE SETUP &amp; OPEN HOME</button>
      `;
    }

    const html = `
      <div class="ob-screen">
        <div>
          <div class="sys-kicker">SYSTEM INITIALIZATION</div>
          <div class="sys-title" style="font-size:17px;">Build Your Plan &amp; 3D Mesh</div>
        </div>
        <div class="ob-steps-bar">
          <button class="ob-step-tab ${state.obStep === 1 ? 'active' : ''}" data-ob-step="1">1. Intake</button>
          <button class="ob-step-tab ${state.obStep === 2 ? 'active' : ''}" data-ob-step="2">2. Max Test</button>
          <button class="ob-step-tab ${state.obStep === 3 ? 'active' : ''}" data-ob-step="3">3. 4-Side 3D</button>
        </div>
        ${stepBody}
      </div>
    `;

    mount.innerHTML = phoneChromeWrap(html, 'onboarding', { includeOverlays: false });
    bindPhoneActions(mount);

    mount.querySelectorAll('[data-ob-step]').forEach((b) => {
      b.onclick = () => { state.obStep = parseInt(b.getAttribute('data-ob-step'), 10); renderOnboardingScreen(); };
    });

    if (state.obStep === 1) {
      mount.querySelector('#obH').onchange = (e) => { d.height = +e.target.value || 175; renderOnboardingScreen(); };
      mount.querySelector('#obW').onchange = (e) => { d.weight = +e.target.value || 75; renderOnboardingScreen(); };
      mount.querySelectorAll('[data-ob-goal]').forEach((b) => { b.onclick = () => { d.goal = b.getAttribute('data-ob-goal'); renderOnboardingScreen(); }; });
      mount.querySelectorAll('[data-ob-gear]').forEach((b) => {
        b.onclick = () => {
          const g = b.getAttribute('data-ob-gear');
          d.gear = d.gear.includes(g) ? d.gear.filter((x) => x !== g) : [...d.gear, g];
          renderOnboardingScreen();
        };
      });
      mount.querySelectorAll('[data-ob-inj]').forEach((b) => {
        b.onclick = () => {
          const j = b.getAttribute('data-ob-inj');
          d.injuries = d.injuries.includes(j) ? d.injuries.filter((x) => x !== j) : [...d.injuries, j];
          renderOnboardingScreen();
        };
      });
      mount.querySelector('#obNext1').onclick = () => { state.obStep = 2; renderOnboardingScreen(); };
    } else if (state.obStep === 2) {
      mount.querySelectorAll('[data-tmode]').forEach((b) => { b.onclick = () => { d.testMode = b.getAttribute('data-tmode'); renderOnboardingScreen(); }; });
      mount.querySelector('#maxPush').oninput = (e) => { d.pushupMax = Math.max(0, parseInt(e.target.value, 10) || 0); renderOnboardingScreen(); };
      mount.querySelector('#maxPull').oninput = (e) => { d.pullupMax = Math.max(0, parseInt(e.target.value, 10) || 0); renderOnboardingScreen(); };
      mount.querySelector('#maxSquat').oninput = (e) => { d.squatMax = Math.max(0, parseInt(e.target.value, 10) || 0); renderOnboardingScreen(); };
      mount.querySelector('#obNext2').onclick = () => { state.obStep = 3; renderOnboardingScreen(); };
    } else {
      const scanCanvas = mount.querySelector('#obScanCanvas');
      const rec = { canvas: scanCanvas, kind: 'onboarding', role: 'scan', yawOffset: 0 };
      registeredCanvases.set('ob-scan', rec);
      attach3DInteraction(scanCanvas, rec, mount);

      mount.querySelectorAll('[data-cloth-sim]').forEach((b) => {
        b.onclick = () => { state.clothCheck = b.getAttribute('data-cloth-sim'); renderOnboardingScreen(); };
      });
      mount.querySelectorAll('[data-scan-side]').forEach((s) => {
        s.onclick = () => {
          const side = s.getAttribute('data-scan-side');
          d.scansDone[side] = !d.scansDone[side];
          const angles = { front: 0, left: Math.PI / 2, back: Math.PI, right: -Math.PI / 2 };
          state.obYaw = angles[side];
          renderOnboardingScreen();
        };
      });
      mount.querySelector('#slSh').oninput = (e) => { state.morph.shoulderScale = parseFloat(e.target.value); };
      mount.querySelector('#slWa').oninput = (e) => { state.morph.waistScale = parseFloat(e.target.value); };
      mount.querySelector('#slLi').oninput = (e) => { state.morph.limbThickness = parseFloat(e.target.value); };
      mount.querySelector('#obFinish').onclick = () => {
        switchSection('layouts');
        setViewMode('focus');
        fireToast('3D MESH & PLAN CALIBRATED', 'Your fitted parametric mesh is live on the Home Screen!', 'cyan');
      };
    }
  }

  // ================= NAVIGATION & GLOBAL CONTROLS =================
  function switchSection(sec) {
    state.section = sec;
    document.querySelectorAll('#topNav .nav-pill').forEach((b) => {
      b.classList.toggle('active', b.getAttribute('data-section') === sec);
    });
    ['layouts', 'workout', 'challenges', 'onboarding'].forEach((s) => {
      document.getElementById(`sec-${s}`).style.display = s === sec ? '' : 'none';
    });
    if (sec === 'layouts') {
      if (state.viewMode === 'grid') renderGalleryGrid();
      else renderFocusMode();
    } else if (sec === 'workout') {
      renderWorkoutScreen();
    } else if (sec === 'challenges') {
      renderChallengesScreen();
    } else if (sec === 'onboarding') {
      renderOnboardingScreen();
    }
  }

  function setViewMode(mode) {
    state.viewMode = mode;
    document.querySelectorAll('#viewModeSwitch .view-mode-btn').forEach((b) => {
      b.classList.toggle('active', b.getAttribute('data-mode') === mode);
    });
    document.getElementById('galleryGrid').style.display = mode === 'grid' ? 'grid' : 'none';
    document.getElementById('focusWorkspace').style.display = mode === 'focus' ? 'grid' : 'none';
    document.getElementById('modeHint').textContent = mode === 'grid'
      ? 'Click any layout card to open full interactive 3D orbit, muscle tap-inspector & AI Swap.'
      : 'Drag the 3D hologram to orbit 360° • Tap any glowing muscle to inspect stats, PRs & exercises.';
    if (mode === 'grid') renderGalleryGrid();
    else renderFocusMode();
  }

  function setGlobalLayer(layer) {
    state.layerMode = layer;
    document.querySelectorAll('[data-global-layer]').forEach((b) => {
      b.classList.toggle('active', b.getAttribute('data-global-layer') === layer);
    });
    if (state.section === 'layouts') {
      if (state.viewMode === 'grid') renderGalleryGrid();
      else renderFocusMode();
    }
  }

  function updateSpinBtn() {
    const btn = document.getElementById('btnGlobalAutoSpin');
    if (btn) btn.textContent = `Auto-Spin: ${state.autoSpin ? 'ON' : 'OFF'}`;
  }

  let toastTimeout = null;
  function fireToast(kicker, msg, theme = 'violet') {
    document.querySelectorAll('[data-role="phone-toast"]').forEach((t) => {
      t.classList.toggle('cyan', theme === 'cyan');
      t.querySelector('[data-role="toast-kicker"]').textContent = kicker;
      t.querySelector('[data-role="toast-msg"]').textContent = msg;
      t.classList.add('show');
    });
    if (toastTimeout) clearTimeout(toastTimeout);
    toastTimeout = setTimeout(() => {
      document.querySelectorAll('[data-role="phone-toast"]').forEach((t) => t.classList.remove('show'));
    }, 4200);
  }

  // ================= MAIN 60FPS SHARED 3D ANIMATION LOOP =================
  let lastTs = 0;
  let globalPhase = 0;
  let frameCount = 0;

  function tick(ts) {
    const dt = Math.min(0.05, (ts - lastTs) / 1000 || 0.016);
    lastTs = ts;
    frameCount++;

    const speed = (state.section === 'workout' && state.woSlowMo) ? 0.45 : 1.0;
    globalPhase += dt * speed;

    if (state.section === 'layouts' && state.autoSpin) {
      state.yaw += dt * 0.42;
    }

    // Render active registered canvases via our single shared WebGL engine!
    for (const [, rec] of registeredCanvases) {
      if (!rec.canvas.isConnected) continue;

      if (rec.kind === 'workout') {
        if (state.wo2DMode) {
          render2DSchematic(rec.canvas, state.woExercise, globalPhase);
        } else {
          engine.renderToCanvas(rec.canvas, {
            yaw: state.woYaw,
            pitch: state.woPitch,
            distance: state.woExercise === 'pullup' ? 3.25 : 2.95,
            targetY: state.woExercise === 'pushup' || state.woExercise === 'plank' ? -0.25 : (state.woExercise === 'pullup' ? 0.35 : -0.02),
            mode: 'targets',
            exercise: state.woExercise,
            prMode: state.woPrUnlocked,
            morph: state.morph,
            time: ts * 0.001,
            phase: globalPhase
          });
        }
      } else if (rec.kind === 'onboarding') {
        engine.renderToCanvas(rec.canvas, {
          yaw: state.obYaw + Math.sin(ts * 0.0008) * 0.14,
          pitch: 0.06,
          distance: 2.9,
          mode: 'targets',
          primaryMuscles: TODAY_QUEST.primary,
          secondaryMuscles: TODAY_QUEST.secondary,
          morph: state.morph,
          time: ts * 0.001,
          phase: globalPhase
        });
      } else {
        // Home Screen (Grid or Focus)
        // In Grid mode, stagger updates lightly across frames to stay buttery smooth across all 10 cards!
        if (state.viewMode === 'grid' && frameCount > 3 && (frameCount + rec.layoutId) % 2 !== 0) {
          continue;
        }
        const isDual = rec.role === 'front' || rec.role === 'back';
        let yaw;
        if (isDual) {
          yaw = rec.role === 'back' ? Math.PI + Math.sin(ts * 0.0009) * 0.10 : Math.sin(ts * 0.0009) * 0.10;
        } else {
          yaw = state.yaw + (state.viewMode === 'grid' ? (rec.layoutId - 1) * 0.12 : 0);
        }

        const renderOpts = {
          yaw,
          pitch: state.pitch,
          distance: isDual ? 3.15 : 2.82,
          mode: state.layerMode,
          primaryMuscles: TODAY_QUEST.primary,
          secondaryMuscles: TODAY_QUEST.secondary,
          completedMuscles: rec.layoutId === 9 ? TODAY_QUEST.completedLayout9 : [],
          recoveryMap: RECOVERY_MAP,
          selectedMuscle: state.selectedMuscle,
          hoveredMuscle: state.hoveredMuscle,
          prMode: state.woPrUnlocked && rec.layoutId === 10,
          morph: state.morph,
          time: ts * 0.001,
          phase: globalPhase
        };

        engine.renderToCanvas(rec.canvas, renderOpts);

        // Layout 02 — Real-Time 3D-Projected Floating Callout Leader Lines!
        if (rec.layoutId === 2) {
          updateDynamicCallouts(rec.canvas, renderOpts);
        }
      }
    }

    requestAnimationFrame(tick);
  }

  // Real-time 3D-to-2D projected callout pin updater for Layout 02 (supports BOTH Front & Back!)
  const CALLOUT_DEFS = {
    targets: {
      front: [
        { key: 'chest',       lbl: 'CHEST',   sub: '4×16 Push-Ups',  color: '#00e5ff', side: 'left',  yPct: 0.23 },
        { key: 'front_delts', lbl: 'DELTS',   sub: '3×12 Pike',      color: '#00e5ff', side: 'right', yPct: 0.18 },
        { key: 'triceps',     lbl: 'TRICEPS', sub: '4×14 Dips',      color: '#38bdf8', side: 'right', yPct: 0.37 },
        { key: 'abs',         lbl: 'CORE',    sub: '3×60s Plank',    color: '#00e5ff', side: 'left',  yPct: 0.45 }
      ],
      back: [
        { key: 'traps',      lbl: 'TRAPS',      sub: 'Pull Day • 76%', color: '#94a3b8', side: 'right', yPct: 0.20 },
        { key: 'lats',       lbl: 'LATS',       sub: 'Tomorrow • 71%', color: '#f59e0b', side: 'left',  yPct: 0.34 },
        { key: 'glutes',     lbl: 'GLUTES',     sub: 'Resting • 44%',  color: '#f43f5e', side: 'right', yPct: 0.50 },
        { key: 'hamstrings', lbl: 'HAMSTRINGS', sub: 'Resting • 42%',  color: '#f43f5e', side: 'left',  yPct: 0.66 }
      ]
    },
    recovery: {
      front: [
        { key: 'chest',       lbl: 'READY',    sub: 'Chest • 98%',   color: '#10b981', side: 'left',  yPct: 0.24 },
        { key: 'front_delts', lbl: 'READY',    sub: 'Delts • 94%',   color: '#10b981', side: 'right', yPct: 0.19 },
        { key: 'quads',       lbl: 'FATIGUED', sub: 'Quads • 38%',   color: '#f43f5e', side: 'left',  yPct: 0.65 }
      ],
      back: [
        { key: 'lats',       lbl: 'RECOVERING', sub: 'Lats • 71%',     color: '#f59e0b', side: 'left',  yPct: 0.33 },
        { key: 'glutes',     lbl: 'FATIGUED',   sub: 'Glutes • 44%',   color: '#f43f5e', side: 'right', yPct: 0.50 },
        { key: 'hamstrings', lbl: 'FATIGUED',   sub: 'Hams • 42%',     color: '#f43f5e', side: 'left',  yPct: 0.66 }
      ]
    }
  };

  function updateDynamicCallouts(canvas, opts) {
    const stage = canvas.closest('[data-role="callout-stage"]');
    if (!stage) return;
    const svg = stage.querySelector('[data-role="dynamic-callout-svg"]');
    const tagsEl = stage.querySelector('[data-role="dynamic-callout-tags"]');
    if (!svg || !tagsEl) return;

    const W = stage.clientWidth || 352;
    const H = stage.clientHeight || 460;
    svg.setAttribute('viewBox', `0 0 ${W} ${H}`);

    const isBack = Math.cos(opts.yaw) < 0;
    const modeSet = CALLOUT_DEFS[opts.mode === 'recovery' ? 'recovery' : 'targets'];
    const items = isBack ? modeSet.back : modeSet.front;

    // Highlight active FRONT / BACK snap pill
    stage.querySelectorAll('[data-snap-angle]').forEach((b) => {
      const wantBack = b.getAttribute('data-snap-angle') === 'back';
      b.classList.toggle('active', wantBack === isBack);
    });

    const aspect = canvas.width / canvas.height;
    const proj = engine.projectAnchors(aspect, opts, items.map((i) => i.key));

    let svgPaths = '';
    const tagSig = `${opts.mode}-${isBack ? 'b' : 'f'}`;
    if (tagsEl.dataset.sig !== tagSig) {
      tagsEl.dataset.sig = tagSig;
      tagsEl.innerHTML = items.map((it) => `
        <div class="callout-tag ${it.side === 'right' ? 'right-side' : ''}" data-callout-key="${it.key}"
             style="top:${Math.round(it.yPct * 100)}%;${it.side === 'left' ? 'left:9px;' : 'right:9px;'}${it.side === 'left' ? `border-left-color:${it.color};` : `border-right-color:${it.color};`}pointer-events:auto;">
          <div class="ct-m" style="color:${it.color};">${it.lbl}</div>
          <div class="ct-s">${it.sub}</div>
        </div>
      `).join('');
      const phoneContainer = stage.closest('#focusPhoneMount');
      if (phoneContainer) {
        tagsEl.querySelectorAll('[data-callout-key]').forEach((el) => {
          el.onclick = () => openMuscleDrawer(phoneContainer, el.getAttribute('data-callout-key'));
        });
      }
    }

    for (const it of items) {
      const p = proj[it.key];
      const tag = tagsEl.querySelector(`[data-callout-key="${it.key}"]`);
      if (!p || !tag) continue;
      // Smooth visibility when facing camera
      const vis = Math.max(0, Math.min(1, (p.facing - 0.05) / 0.35));
      tag.style.opacity = String(0.25 + vis * 0.75);

      const ax = p.sx * W;
      const ay = p.sy * H;
      // Dynamically lock tag side to actual projected screen side so lines NEVER cross in an X!
      const dynSide = p.sx < 0.5 ? 'left' : 'right';
      tag.classList.toggle('right-side', dynSide === 'right');
      tag.style.left = dynSide === 'left' ? '9px' : '';
      tag.style.right = dynSide === 'right' ? '9px' : '';
      tag.style.borderLeftColor = dynSide === 'left' ? it.color : 'rgba(0, 229, 255, 0.32)';
      tag.style.borderRightColor = dynSide === 'right' ? it.color : 'rgba(0, 229, 255, 0.32)';

      const tagY = it.yPct * H + 17;
      const edgeX = dynSide === 'left' ? 98 : (W - 98);
      const kneeX = dynSide === 'left' ? Math.min(ax - 12, edgeX + 18) : Math.max(ax + 12, edgeX - 18);

      svgPaths += `
        <g opacity="${(0.25 + vis * 0.75).toFixed(2)}">
          <polyline points="${ax.toFixed(1)},${ay.toFixed(1)} ${kneeX.toFixed(1)},${tagY.toFixed(1)} ${edgeX.toFixed(1)},${tagY.toFixed(1)}"
                    fill="none" stroke="${it.color}" stroke-width="1.15" stroke-opacity="0.72"/>
          <circle cx="${ax.toFixed(1)}" cy="${ay.toFixed(1)}" r="5.5" fill="none" stroke="${it.color}" stroke-opacity="0.38" stroke-width="1"/>
          <circle cx="${ax.toFixed(1)}" cy="${ay.toFixed(1)}" r="2.6" fill="${it.color}"/>
        </g>
      `;
    }
    svg.innerHTML = svgPaths;
  }

  // ================= BOOTSTRAP =================
  function init() {
    document.querySelectorAll('#topNav .nav-pill').forEach((b) => {
      b.onclick = () => switchSection(b.getAttribute('data-section'));
    });
    document.querySelectorAll('#viewModeSwitch .view-mode-btn').forEach((b) => {
      b.onclick = () => setViewMode(b.getAttribute('data-mode'));
    });
    document.querySelectorAll('[data-global-layer]').forEach((b) => {
      b.onclick = () => setGlobalLayer(b.getAttribute('data-global-layer'));
    });
    document.getElementById('btnGlobalAutoSpin').onclick = () => {
      state.autoSpin = !state.autoSpin;
      updateSpinBtn();
    };
    document.querySelectorAll('[data-wo-ex]').forEach((b) => {
      b.onclick = () => {
        state.woExercise = b.getAttribute('data-wo-ex');
        state.woReps = WO_META[state.woExercise].target;
        renderWorkoutScreen();
      };
    });
    document.getElementById('btnSimFriendPR').onclick = () => {
      if (state.section === 'layouts' && state.viewMode === 'grid') {
        setViewMode('focus');
      }
      fireToast('RIVAL PR BREAKTHROUGH', 'Karim just smashed his Push-Up PR: 46 reps (+5)!', 'violet');
    };
    document.getElementById('btnSimBreakthrough').onclick = () => {
      state.woPrUnlocked = true;
      state.woEasyCount = 3;
      if (state.section === 'layouts' && state.viewMode === 'grid') {
        setViewMode('focus');
      } else if (state.section === 'layouts') {
        renderFocusMode();
      } else if (state.section === 'workout') {
        renderWorkoutScreen();
      }
      fireToast('AI BREAKTHROUGH UNLOCKED', '3 consecutive "Too Easy" sessions — Early PR Trial ready!', 'violet');
    };

    updateSpinBtn();
    setViewMode('focus');
    requestAnimationFrame(tick);
  }

  init();
})();

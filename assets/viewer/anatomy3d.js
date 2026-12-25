/**
 * Solo System — Cinema-Grade 20-Muscle Holographic 3D Anatomy & 18-Movement Biomechanical Engine
 *
 * Features:
 *  - 20 distinct sculpted anatomical muscle groups with biological multi-layered fiber striations,
 *    subsurface biometric glow, upward mana energy scanwaves, and floating Solo Leveling particles.
 *  - 2 Clean Cinema Appearance Modes (ZERO photo capture needed):
 *      0 ('suit' — DEFAULT): Sleek dark carbon-weave Solo System athletic compression suit + shorts
 *        with luminous holographic X-Ray muscle fibers shining crisply right through the suit!
 *      1 ('anatomy'): Full rim-lit obsidian bronze/graphite hyper-sculpted anatomy statue + training shorts.
 *  - 13-bone GPU Linear Blend Skinning rig + 18 biomechanically accurate full-body exercise animations
 *    with procedural holographic gym props (overhead bar, low row bar, plyo bench, floor scanner)
 *    AND matching per-exercise 2D biomechanical schematics!
 */

(function (global) {
  'use strict';

  const MUSCLE_LIST = [
    'upper_chest', 'chest', 'front_delts', 'side_delts', 'rear_delts',
    'biceps', 'triceps', 'forearms', 'upper_abs', 'lower_abs',
    'obliques', 'serratus', 'traps', 'mid_back', 'lats',
    'lower_back', 'glutes', 'quads', 'hamstrings', 'calves'
  ];

  const BONE_NAMES = [
    'pelvis', 'torso', 'head',
    'lShoulder', 'lElbow', 'rShoulder', 'rElbow',
    'lHip', 'lKnee', 'lAnkle', 'rHip', 'rKnee', 'rAnkle'
  ];

  const MUSCLE_ANCHORS = {
    upper_chest: { pos: [-0.075,  0.488,  0.095], norm: [-0.15, 0.2,  0.96] },
    chest:       { pos: [-0.092,  0.422,  0.116], norm: [-0.20, 0.0,  0.97] },
    front_delts: { pos: [ 0.205,  0.476,  0.044], norm: [ 0.65, 0.1,  0.75] },
    side_delts:  { pos: [ 0.244,  0.468, -0.008], norm: [ 0.98, 0.1,  0.08] },
    rear_delts:  { pos: [ 0.215,  0.472, -0.055], norm: [ 0.65, 0.1, -0.75] },
    biceps:      { pos: [ 0.256,  0.335,  0.032], norm: [ 0.72, 0.0,  0.69] },
    triceps:     { pos: [ 0.264,  0.342, -0.042], norm: [ 0.75, 0.0, -0.66] },
    forearms:    { pos: [-0.296,  0.138,  0.020], norm: [-0.90, 0.0,  0.42] },
    upper_abs:   { pos: [-0.034,  0.272,  0.108], norm: [-0.12, 0.0,  0.99] },
    lower_abs:   { pos: [ 0.030,  0.145,  0.104], norm: [ 0.12, 0.0,  0.99] },
    obliques:    { pos: [ 0.128,  0.185,  0.052], norm: [ 0.85, 0.0,  0.52] },
    serratus:    { pos: [-0.132,  0.322,  0.068], norm: [-0.78, 0.0,  0.62] },
    traps:       { pos: [-0.072,  0.525, -0.086], norm: [-0.25, 0.2, -0.94] },
    mid_back:    { pos: [ 0.074,  0.405, -0.108], norm: [ 0.22, 0.0, -0.97] },
    lats:        { pos: [ 0.155,  0.335, -0.088], norm: [ 0.58, 0.0, -0.81] },
    lower_back:  { pos: [-0.045,  0.165, -0.098], norm: [-0.18, 0.0, -0.98] },
    glutes:      { pos: [-0.082, -0.028, -0.132], norm: [-0.24, 0.0, -0.97] },
    quads:       { pos: [-0.114, -0.235,  0.094], norm: [-0.22, 0.0,  0.97] },
    hamstrings:  { pos: [ 0.106, -0.255, -0.088], norm: [ 0.20, 0.0, -0.98] },
    calves:      { pos: [-0.112, -0.582, -0.070], norm: [-0.20, 0.0, -0.98] },
  };

  // Ideal coaching camera presets per exercise so EVERY movement is framed clearly!
  const EXERCISE_CAMERA = {
    idle:            { yaw: 0.16,  pitch: 0.05, dist: 2.74, targetY:  0.00 },
    pushup:          { yaw: 0.92,  pitch: 0.20, dist: 2.75, targetY: -0.34 },
    incline_pushup:  { yaw: 0.96,  pitch: 0.18, dist: 2.85, targetY: -0.22 },
    diamond_pushup:  { yaw: 0.68,  pitch: 0.26, dist: 2.70, targetY: -0.34 },
    pike_pushup:     { yaw: 1.02,  pitch: 0.16, dist: 2.85, targetY: -0.26 },
    bench_dips:      { yaw: 0.95,  pitch: 0.18, dist: 2.85, targetY: -0.22 },
    pullup:          { yaw: 0.36,  pitch: 0.06, dist: 3.18, targetY:  0.34 },
    chinup:          { yaw: 0.32,  pitch: 0.06, dist: 3.18, targetY:  0.34 },
    inverted_row:    { yaw: 1.08,  pitch: 0.18, dist: 2.95, targetY: -0.30 },
    bicep_curl:      { yaw: 0.48,  pitch: 0.06, dist: 2.55, targetY:  0.14 },
    lateral_raise:   { yaw: 0.24,  pitch: 0.06, dist: 2.75, targetY:  0.14 },
    superman:        { yaw: 1.05,  pitch: 0.22, dist: 2.80, targetY: -0.52 },
    squat:           { yaw: 0.72,  pitch: 0.10, dist: 2.80, targetY: -0.10 },
    bulgarian_squat: { yaw: 0.98,  pitch: 0.12, dist: 2.90, targetY: -0.16 },
    lunge:           { yaw: 0.96,  pitch: 0.10, dist: 2.95, targetY: -0.14 },
    glute_bridge:    { yaw: 1.08,  pitch: 0.20, dist: 2.85, targetY: -0.48 },
    calf_raise:      { yaw: 2.48,  pitch: 0.06, dist: 3.15, targetY:  0.04 },
    plank:           { yaw: 1.02,  pitch: 0.18, dist: 2.75, targetY: -0.40 },
    side_plank:      { yaw: 0.38,  pitch: 0.16, dist: 2.78, targetY: -0.38 },
    leg_raise:       { yaw: 1.08,  pitch: 0.18, dist: 2.88, targetY: -0.42 },
    burpee:          { yaw: 0.85,  pitch: 0.14, dist: 3.05, targetY: -0.12 },
  };

  function mat4Create() {
    const m = new Float32Array(16);
    m[0] = m[5] = m[10] = m[15] = 1;
    return m;
  }

  function mat4Multiply(out, a, b) {
    const a00 = a[0], a01 = a[1], a02 = a[2], a03 = a[3],
          a10 = a[4], a11 = a[5], a12 = a[6], a13 = a[7],
          a20 = a[8], a21 = a[9], a22 = a[10], a23 = a[11],
          a30 = a[12], a31 = a[13], a32 = a[14], a33 = a[15];
    for (let c = 0; c < 4; c++) {
      const b0 = b[c * 4], b1 = b[c * 4 + 1], b2 = b[c * 4 + 2], b3 = b[c * 4 + 3];
      out[c * 4]     = b0 * a00 + b1 * a10 + b2 * a20 + b3 * a30;
      out[c * 4 + 1] = b0 * a01 + b1 * a11 + b2 * a21 + b3 * a31;
      out[c * 4 + 2] = b0 * a02 + b1 * a12 + b2 * a22 + b3 * a32;
      out[c * 4 + 3] = b0 * a03 + b1 * a13 + b2 * a23 + b3 * a33;
    }
    return out;
  }

  function mat4FromTRS(tx, ty, tz, rx, ry, rz) {
    const cx = Math.cos(rx), sxr = Math.sin(rx);
    const cy = Math.cos(ry), syr = Math.sin(ry);
    const cz = Math.cos(rz), szr = Math.sin(rz);
    const m = new Float32Array(16);
    m[0] = cy * cz + syr * sxr * szr;
    m[1] = cx * szr;
    m[2] = -syr * cz + cy * sxr * szr;
    m[3] = 0;
    m[4] = -cy * szr + syr * sxr * cz;
    m[5] = cx * cz;
    m[6] = syr * szr + cy * sxr * cz;
    m[7] = 0;
    m[8] = syr * cx;
    m[9] = -sxr;
    m[10] = cy * cx;
    m[11] = 0;
    m[12] = tx; m[13] = ty; m[14] = tz; m[15] = 1;
    return m;
  }

  function mat4Perspective(fovy, aspect, near, far) {
    const f = 1.0 / Math.tan(fovy / 2);
    const nf = 1 / (near - far);
    const m = new Float32Array(16);
    m[0] = f / aspect; m[5] = f; m[10] = (far + near) * nf; m[11] = -1; m[14] = (2 * far * near) * nf;
    return m;
  }

  function mat4LookAt(eye, target, up) {
    let zx = eye[0] - target[0], zy = eye[1] - target[1], zz = eye[2] - target[2];
    let len = Math.hypot(zx, zy, zz) || 1;
    zx /= len; zy /= len; zz /= len;
    let xx = up[1] * zz - up[2] * zy, xy = up[2] * zx - up[0] * zz, xz = up[0] * zy - up[1] * zx;
    len = Math.hypot(xx, xy, xz) || 1;
    xx /= len; xy /= len; xz /= len;
    const yx = zy * xz - zz * xy, yy = zz * xx - zx * xz, yz = zx * xy - zy * xx;
    const m = new Float32Array(16);
    m[0] = xx; m[1] = yx; m[2] = zx; m[3] = 0;
    m[4] = xy; m[5] = yy; m[6] = zy; m[7] = 0;
    m[8] = xz; m[9] = yz; m[10] = zz; m[11] = 0;
    m[12] = -(xx * eye[0] + xy * eye[1] + xz * eye[2]);
    m[13] = -(yx * eye[0] + yy * eye[1] + yz * eye[2]);
    m[14] = -(zx * eye[0] + zy * eye[1] + zz * eye[2]);
    m[15] = 1;
    return m;
  }

  function decodeB64Bytes(b64) {
    const bin = atob(b64);
    const out = new Uint8Array(bin.length);
    for (let i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
    return out;
  }

  // ---- Procedural Holographic Props (Scanner Ring, Overhead Bar, Low Row Bar, Plyo Bench, Mana Particles) ----
  function buildFloorRing() {
    const pos = [], idx = [];
    const segs = 72;
    const bands = [[0.46, 0.478], [0.62, 0.634], [0.26, 0.270], [0.76, 0.768]];
    let vOff = 0;
    for (const [rIn, rOut] of bands) {
      for (let i = 0; i <= segs; i++) {
        const a = (i / segs) * Math.PI * 2;
        pos.push(Math.cos(a) * rIn, 0, Math.sin(a) * rIn);
        pos.push(Math.cos(a) * rOut, 0, Math.sin(a) * rOut);
      }
      for (let i = 0; i < segs; i++) {
        const a = vOff + i * 2;
        idx.push(a, a + 1, a + 2, a + 1, a + 3, a + 2);
      }
      vOff += (segs + 1) * 2;
    }
    return { positions: new Float32Array(pos), indices: new Uint16Array(idx) };
  }

  function buildBar(yc, zc, halfW, rad) {
    const pos = [], idx = [];
    const segs = 12;
    for (let i = 0; i <= segs; i++) {
      const a = (i / segs) * Math.PI * 2;
      pos.push(-halfW, yc + Math.cos(a) * rad, zc + Math.sin(a) * rad);
      pos.push( halfW, yc + Math.cos(a) * rad, zc + Math.sin(a) * rad);
    }
    for (let i = 0; i < segs; i++) {
      const a = i * 2;
      idx.push(a, a + 1, a + 2, a + 1, a + 3, a + 2);
    }
    return { positions: new Float32Array(pos), indices: new Uint16Array(idx) };
  }

  function buildBox(cx, cy, cz, wx, hy, dz) {
    const x0 = cx - wx * 0.5, x1 = cx + wx * 0.5;
    const y0 = cy - hy * 0.5, y1 = cy + hy * 0.5;
    const z0 = cz - dz * 0.5, z1 = cz + dz * 0.5;
    const pos = new Float32Array([
      x0,y0,z1, x1,y0,z1, x1,y1,z1, x0,y1,z1, // front
      x1,y0,z0, x0,y0,z0, x0,y1,z0, x1,y1,z0, // back
      x0,y1,z1, x1,y1,z1, x1,y1,z0, x0,y1,z0, // top
      x0,y0,z0, x1,y0,z0, x1,y0,z1, x0,y0,z1, // bottom
      x1,y0,z1, x1,y0,z0, x1,y1,z0, x1,y1,z1, // right
      x0,y0,z0, x0,y0,z1, x0,y1,z1, x0,y1,z0, // left
    ]);
    const idx = new Uint16Array([
       0, 1, 2,  0, 2, 3,
       4, 5, 6,  4, 6, 7,
       8, 9,10,  8,10,11,
      12,13,14, 12,14,15,
      16,17,18, 16,18,19,
      20,21,22, 20,22,23,
    ]);
    return { positions: pos, indices: idx };
  }

  function buildManaParticles() {
    const count = 48;
    const seed = new Float32Array(count * 4);
    for (let i = 0; i < count; i++) {
      const a = (i * 2.39996) % (Math.PI * 2);
      const r = 0.28 + ((i * 37) % 100) / 100 * 0.42;
      const yOff = ((i * 53) % 100) / 100;
      const spd = 0.14 + ((i * 19) % 100) / 100 * 0.20;
      seed[i * 4]     = Math.cos(a) * r;
      seed[i * 4 + 1] = yOff;
      seed[i * 4 + 2] = Math.sin(a) * r;
      seed[i * 4 + 3] = spd;
    }
    return { data: seed, count };
  }

  // ---- 18 BIOMECHANICALLY ACCURATE FULL-BODY EXERCISE KINEMATICS ----
  function computeSkinMatrices(bindJoints, exercise, phase) {
    const rot = {};
    BONE_NAMES.forEach((b) => { rot[b] = [0, 0, 0]; });
    let rootT = [0, 0, 0];
    let rootR = [0, 0, 0];
    let activeGlowBoost = {};
    let propSpec = null; // { type: 'bar'|'low_bar'|'bench', model }
    let floorY = -0.90;

    const k = 0.5 - 0.5 * Math.cos(phase * 2.15);

    if (exercise === 'idle') {
      const breath = Math.sin(phase * 1.65) * 0.012;
      rot.torso = [-0.015 + breath * 0.5, 0, 0];
      rot.head = [0, Math.sin(phase * 0.55) * 0.045, 0];
      rot.lShoulder = [0, 0, breath * 0.8];
      rot.rShoulder = [0, 0, -breath * 0.8];

    } else if (exercise === 'pushup') {
      // Standard / Tempo / Knuckle Push-Ups — clean straight plank pressing on floor
      floorY = -0.62;
      rootT = [0, -0.32 - k * 0.21, -0.05];
      rootR = [1.46 + k * 0.12, 0, 0];
      rot.head = [-0.42, 0, 0];
      rot.lShoulder = [-1.42 + k * 0.68, 0,  0.06 + k * 0.54];
      rot.rShoulder = [-1.42 + k * 0.68, 0, -(0.06 + k * 0.54)];
      rot.lElbow = [-0.10 - k * 1.48, 0, -k * 0.28];
      rot.rElbow = [-0.10 - k * 1.48, 0,  k * 0.28];
      rot.lAnkle = [-0.85, 0, 0];
      rot.rAnkle = [-0.85, 0, 0];
      activeGlowBoost = {
        chest: 0.60 + k * 0.95, upper_chest: 0.42 + k * 0.65,
        triceps: 0.48 + k * 0.88, front_delts: 0.45 + k * 0.70,
        serratus: 0.35 + k * 0.50, upper_abs: 0.32 + k * 0.30, lower_abs: 0.25 + k * 0.25,
      };

    } else if (exercise === 'incline_pushup') {
      // Incline Push-Ups — hands elevated on glowing plyo bench (~35° torso inclination!)
      floorY = -0.78;
      rootT = [0, -0.18 - k * 0.18, -0.12 + k * 0.08];
      rootR = [1.02 + k * 0.14, 0, 0];
      rot.head = [-0.28, 0, 0];
      rot.lShoulder = [-1.05 + k * 0.62, 0,  0.08 + k * 0.48];
      rot.rShoulder = [-1.05 + k * 0.62, 0, -(0.08 + k * 0.48)];
      rot.lElbow = [-0.08 - k * 1.38, 0, -k * 0.22];
      rot.rElbow = [-0.08 - k * 1.38, 0,  k * 0.22];
      rot.lAnkle = [-0.55, 0, 0];
      rot.rAnkle = [-0.55, 0, 0];
      propSpec = { type: 'bench', tx: 0, ty: -0.58, tz: 0.52 };
      activeGlowBoost = {
        chest: 0.58 + k * 0.90, front_delts: 0.42 + k * 0.65,
        triceps: 0.44 + k * 0.80, serratus: 0.32 + k * 0.42, upper_abs: 0.28 + k * 0.25,
      };

    } else if (exercise === 'diamond_pushup') {
      // Diamond / Close-Grip Push-Ups — hands tucked close under sternum, elbows tight to ribs!
      floorY = -0.62;
      rootT = [0, -0.32 - k * 0.20, -0.05];
      rootR = [1.46 + k * 0.11, 0, 0];
      rot.head = [-0.42, 0, 0];
      rot.lShoulder = [-1.45 + k * 0.74, 0, -0.22 + k * 0.24];
      rot.rShoulder = [-1.45 + k * 0.74, 0,  0.22 - k * 0.24];
      rot.lElbow = [-0.14 - k * 1.56, 0, -0.18];
      rot.rElbow = [-0.14 - k * 1.56, 0,  0.18];
      rot.lAnkle = [-0.85, 0, 0];
      rot.rAnkle = [-0.85, 0, 0];
      activeGlowBoost = {
        triceps: 0.68 + k * 0.98, chest: 0.56 + k * 0.90,
        upper_chest: 0.48 + k * 0.75, front_delts: 0.46 + k * 0.68, serratus: 0.36 + k * 0.45,
      };

    } else if (exercise === 'pike_pushup') {
      // Pike Push-Ups — distinct inverted V-pike! Hips high, head dipping forward between hands!
      floorY = -0.78;
      rootT = [0, -0.02 - k * 0.08, -0.04 + k * 0.08];
      rootR = [2.22 + k * 0.18, 0, 0]; // steeply pitched torso downward
      rot.head = [-0.30, 0, 0];
      // Legs form clean inverted V back to floor!
      rot.lHip = [-1.62 - k * 0.16, 0,  0.04];
      rot.rHip = [-1.62 - k * 0.16, 0, -0.04];
      rot.lKnee = [0.10, 0, 0];
      rot.rKnee = [0.10, 0, 0];
      rot.lAnkle = [-0.35, 0, 0];
      rot.rAnkle = [-0.35, 0, 0];
      // Arms overhead pressing vertically toward floor
      rot.lShoulder = [-2.52 + k * 0.85, 0,  0.14 + k * 0.52];
      rot.rShoulder = [-2.52 + k * 0.85, 0, -(0.14 + k * 0.52)];
      rot.lElbow = [-0.14 - k * 1.55, 0, -k * 0.25];
      rot.rElbow = [-0.14 - k * 1.55, 0,  k * 0.25];
      activeGlowBoost = {
        front_delts: 0.70 + k * 0.98, side_delts: 0.58 + k * 0.88,
        upper_chest: 0.50 + k * 0.78, triceps: 0.52 + k * 0.85,
        traps: 0.42 + k * 0.65, serratus: 0.35 + k * 0.45,
      };

    } else if (exercise === 'bench_dips') {
      // Bench / Tricep Dips — hands gripping bench BEHIND hips, legs forward, vertical dip!
      floorY = -0.82;
      rootT = [0, -0.14 - k * 0.24, 0.12];
      rootR = [0.10 + k * 0.08, 0, 0];
      rot.head = [0.06, 0, 0];
      rot.lHip = [-1.22 - k * 0.24, 0,  0.03];
      rot.rHip = [-1.22 - k * 0.24, 0, -0.03];
      rot.lKnee = [0.58 + k * 0.22, 0, 0];
      rot.rKnee = [0.58 + k * 0.22, 0, 0];
      rot.lShoulder = [0.46 + k * 0.68, 0,  0.08];
      rot.rShoulder = [0.46 + k * 0.68, 0, -0.08];
      rot.lElbow = [-0.16 - k * 1.36, 0, 0];
      rot.rElbow = [-0.16 - k * 1.36, 0, 0];
      propSpec = { type: 'bench', tx: 0, ty: -0.60, tz: -0.34 };
      activeGlowBoost = {
        triceps: 0.72 + k * 0.98, front_delts: 0.48 + k * 0.72,
        chest: 0.40 + k * 0.62, upper_chest: 0.30 + k * 0.45,
      };

    } else if (exercise === 'pullup') {
      // Wide-Grip Pull-Ups — overhead bar, wide elbows driving down to ribs!
      floorY = -0.96;
      rootT = [0, -0.10 + k * 0.42, 0.02];
      rot.torso = [-0.06 - k * 0.12, 0, 0];
      rot.head = [-0.14 + k * 0.10, 0, 0];
      rot.lShoulder = [-2.94 + k * 1.88, 0,  0.10 + k * 0.84];
      rot.rShoulder = [-2.94 + k * 1.88, 0, -(0.10 + k * 0.84)];
      rot.lElbow = [-0.10 - k * 1.90, 0, -k * 0.38];
      rot.rElbow = [-0.10 - k * 1.90, 0,  k * 0.38];
      rot.lHip = [-0.10 - k * 0.10, 0, 0];
      rot.rHip = [-0.10 - k * 0.10, 0, 0];
      rot.lKnee = [0.32 + k * 0.24, 0, 0];
      rot.rKnee = [0.32 + k * 0.24, 0, 0];
      propSpec = { type: 'bar' };
      activeGlowBoost = {
        lats: 0.66 + k * 0.98, mid_back: 0.56 + k * 0.88,
        traps: 0.48 + k * 0.76, rear_delts: 0.46 + k * 0.74,
        biceps: 0.50 + k * 0.82, forearms: 0.44 + k * 0.62,
      };

    } else if (exercise === 'chinup') {
      // Supinated Chin-Ups — narrower grip, elbows driving straight forward-down for peak biceps!
      floorY = -0.96;
      rootT = [0, -0.10 + k * 0.42, 0.02];
      rot.torso = [-0.04 - k * 0.08, 0, 0];
      rot.head = [-0.10 + k * 0.08, 0, 0];
      rot.lShoulder = [-2.96 + k * 2.15, 0,  0.02 + k * 0.22];
      rot.rShoulder = [-2.96 + k * 2.15, 0, -(0.02 + k * 0.22)];
      rot.lElbow = [-0.14 - k * 2.02, 0, -k * 0.10];
      rot.rElbow = [-0.14 - k * 2.02, 0,  k * 0.10];
      rot.lHip = [-0.16 - k * 0.12, 0, 0];
      rot.rHip = [-0.16 - k * 0.12, 0, 0];
      rot.lKnee = [0.28 + k * 0.22, 0, 0];
      rot.rKnee = [0.28 + k * 0.22, 0, 0];
      propSpec = { type: 'bar' };
      activeGlowBoost = {
        biceps: 0.72 + k * 0.98, forearms: 0.55 + k * 0.80,
        lats: 0.58 + k * 0.88, mid_back: 0.45 + k * 0.68, upper_abs: 0.32 + k * 0.38,
      };

    } else if (exercise === 'inverted_row') {
      // Inverted / Australian Rows — hanging SUPINE underneath low bar, pulling chest UP to bar!
      floorY = -0.78;
      rootT = [0, -0.44 + k * 0.25, 0.04 + k * 0.08];
      rootR = [-1.08 + k * 0.14, 0, 0]; // supine angled under bar (face UP!)
      rot.head = [0.22, 0, 0];
      rot.lShoulder = [-1.42 + k * 1.15, 0,  0.14 + k * 0.36];
      rot.rShoulder = [-1.42 + k * 1.15, 0, -(0.14 + k * 0.36)];
      rot.lElbow = [-0.10 - k * 1.52, 0, -k * 0.16];
      rot.rElbow = [-0.10 - k * 1.52, 0,  k * 0.16];
      rot.lAnkle = [-0.30, 0, 0];
      rot.rAnkle = [-0.30, 0, 0];
      propSpec = { type: 'low_bar' };
      activeGlowBoost = {
        mid_back: 0.68 + k * 0.98, lats: 0.60 + k * 0.92,
        rear_delts: 0.56 + k * 0.88, traps: 0.50 + k * 0.78,
        biceps: 0.46 + k * 0.72, forearms: 0.42 + k * 0.58,
      };

    } else if (exercise === 'bicep_curl') {
      // Strict Standing Bicep Curls — elbows pinned tightly at ribs, pure forearm flexion!
      floorY = -0.90;
      const kc = Math.pow(k, 0.85);
      rot.torso = [-0.03 + kc * 0.03, 0, 0];
      rot.lShoulder = [-0.08 - kc * 0.08, 0,  0.04];
      rot.rShoulder = [-0.08 - kc * 0.08, 0, -0.04];
      rot.lElbow = [-0.14 - kc * 2.15, 0, 0];
      rot.rElbow = [-0.14 - kc * 2.15, 0, 0];
      activeGlowBoost = {
        biceps: 0.72 + kc * 0.98, forearms: 0.52 + kc * 0.78, front_delts: 0.22 + kc * 0.22,
      };

    } else if (exercise === 'lateral_raise') {
      // Standing Lateral Raises — arms sweeping cleanly out sideways to 90° T-pose!
      floorY = -0.90;
      const kl = Math.pow(k, 0.82);
      rot.torso = [0.05, 0, 0];
      rot.lShoulder = [-0.08, 0,  0.10 + kl * 1.38];
      rot.rShoulder = [-0.08, 0, -(0.10 + kl * 1.38)];
      rot.lElbow = [-0.22, 0, 0];
      rot.rElbow = [-0.22, 0, 0];
      activeGlowBoost = {
        side_delts: 0.72 + kl * 0.98, traps: 0.48 + kl * 0.72,
        front_delts: 0.38 + kl * 0.52, rear_delts: 0.35 + kl * 0.48,
      };

    } else if (exercise === 'superman') {
      // Superman Back Extensions — prone face-down on floor, arching chest/arms & legs UP!
      floorY = -0.78;
      const ks = Math.pow(k, 0.80);
      rootT = [0, -0.66, 0];
      rootR = [1.56, 0, 0]; // flat prone on floor
      rot.torso = [-ks * 0.42, 0, 0];
      rot.head = [-0.22 - ks * 0.28, 0, 0];
      rot.lShoulder = [-2.88 - ks * 0.14, 0,  0.14];
      rot.rShoulder = [-2.88 - ks * 0.14, 0, -0.14];
      rot.lElbow = [-0.12, 0, 0];
      rot.rElbow = [-0.12, 0, 0];
      rot.lHip = [0.04 + ks * 0.38, 0,  0.04];
      rot.rHip = [0.04 + ks * 0.38, 0, -0.04];
      rot.lKnee = [0.06, 0, 0];
      rot.rKnee = [0.06, 0, 0];
      activeGlowBoost = {
        lower_back: 0.72 + ks * 0.98, glutes: 0.62 + ks * 0.92,
        mid_back: 0.50 + ks * 0.78, rear_delts: 0.46 + ks * 0.72, hamstrings: 0.42 + ks * 0.65,
      };

    } else if (exercise === 'squat') {
      // Bodyweight / Box Squats — deep below-parallel hip hinge & knee track!
      floorY = -0.90;
      const ks = Math.pow(0.5 - 0.5 * Math.cos(phase * 1.9), 0.74);
      rootT = [0, -ks * 0.45, -ks * 0.14];
      rot.torso = [ks * 0.44, 0, 0];
      rot.head = [-ks * 0.28, 0, 0];
      rot.lHip = [-ks * 1.66, 0,  0.05 + ks * 0.16];
      rot.rHip = [-ks * 1.66, 0, -(0.05 + ks * 0.16)];
      rot.lKnee = [ks * 1.88, 0, -ks * 0.08];
      rot.rKnee = [ks * 1.88, 0,  ks * 0.08];
      rot.lAnkle = [-ks * 0.28, 0, 0];
      rot.rAnkle = [-ks * 0.28, 0, 0];
      rot.lShoulder = [-ks * 1.42, 0, -0.10];
      rot.rShoulder = [-ks * 1.42, 0,  0.10];
      activeGlowBoost = {
        quads: 0.62 + ks * 0.98, glutes: 0.56 + ks * 0.92,
        hamstrings: 0.40 + ks * 0.62, calves: 0.30 + ks * 0.42,
        lower_back: 0.30 + ks * 0.36, upper_abs: 0.26 + ks * 0.28,
      };

    } else if (exercise === 'bulgarian_squat') {
      // Bulgarian Split Squats — rear foot elevated on holographic bench, deep single-leg drop!
      floorY = -0.90;
      const kb = Math.pow(k, 0.80);
      rootT = [0, -0.06 - kb * 0.36, 0.04];
      rot.torso = [0.10 + kb * 0.18, 0, 0];
      rot.head = [-0.08 - kb * 0.12, 0, 0];
      // Front leg (left): steps forward and drops to 90°
      rot.lHip = [-0.34 - kb * 1.24, 0, 0.04];
      rot.lKnee = [0.24 + kb * 1.38, 0, 0];
      rot.lAnkle = [-0.10 - kb * 0.18, 0, 0];
      // Rear leg (right): back onto elevated bench!
      rot.rHip = [0.44 + kb * 0.18, 0, -0.04];
      rot.rKnee = [0.58 + kb * 0.78, 0, 0];
      rot.rAnkle = [0.55, 0, 0];
      // Counterbalance arms on hips/forward
      rot.lShoulder = [-0.32 - kb * 0.55, 0,  0.14];
      rot.rShoulder = [-0.32 - kb * 0.55, 0, -0.14];
      rot.lElbow = [-0.75, 0, 0];
      rot.rElbow = [-0.75, 0, 0];
      propSpec = { type: 'bench', tx: -0.12, ty: -0.68, tz: -0.52 };
      activeGlowBoost = {
        quads: 0.68 + kb * 0.98, glutes: 0.64 + kb * 0.95,
        hamstrings: 0.46 + kb * 0.72, calves: 0.36 + kb * 0.52, obliques: 0.32 + kb * 0.38,
      };

    } else if (exercise === 'lunge') {
      // Alternating Forward Lunges — clean alternating Left & Right 90°/90° split strides!
      floorY = -0.90;
      const s = Math.sin(phase * 1.45);
      const kl = Math.max(0, s);   // left leg forward
      const kr = Math.max(0, -s);  // right leg forward
      const depth = Math.max(kl, kr);
      rootT = [0, -depth * 0.34, 0];
      rot.torso = [depth * 0.12, 0, 0];
      rot.lHip = [-kl * 1.35 + kr * 0.42, 0, 0.03];
      rot.lKnee = [kl * 1.42 + kr * 1.38, 0, 0];
      rot.rHip = [-kr * 1.35 + kl * 0.42, 0, -0.03];
      rot.rKnee = [kr * 1.42 + kl * 1.38, 0, 0];
      rot.lShoulder = [-kr * 0.55 + kl * 0.25, 0,  0.10];
      rot.rShoulder = [-kl * 0.55 + kr * 0.25, 0, -0.10];
      rot.lElbow = [-0.65, 0, 0];
      rot.rElbow = [-0.65, 0, 0];
      activeGlowBoost = {
        quads: 0.64 + depth * 0.96, glutes: 0.60 + depth * 0.92,
        hamstrings: 0.44 + depth * 0.68, calves: 0.38 + depth * 0.55,
      };

    } else if (exercise === 'glute_bridge') {
      // Glute Bridges — lying SUPINE flat on back, knees bent, driving pelvis UP into full extension!
      floorY = -0.78;
      const kg = Math.pow(k, 0.78);
      rootT = [0, -0.66 + kg * 0.24, -0.04];
      rootR = [-1.54 + kg * 0.36, 0, 0]; // shoulders anchored, pelvis lifts upward!
      rot.head = [0.22 - kg * 0.16, 0, 0];
      rot.lHip = [-1.22 + kg * 0.88, 0,  0.04];
      rot.rHip = [-1.22 + kg * 0.88, 0, -0.04];
      rot.lKnee = [2.18 - kg * 0.54, 0, 0];
      rot.rKnee = [2.18 - kg * 0.54, 0, 0];
      rot.lAnkle = [0.55, 0, 0];
      rot.rAnkle = [0.55, 0, 0];
      rot.lShoulder = [0.06, 0,  0.16];
      rot.rShoulder = [0.06, 0, -0.16];
      activeGlowBoost = {
        glutes: 0.74 + kg * 0.98, hamstrings: 0.62 + kg * 0.90,
        lower_back: 0.48 + kg * 0.72, lower_abs: 0.35 + kg * 0.42,
      };

    } else if (exercise === 'calf_raise') {
      // Standing Calf Raises — smooth controlled plantar flexion rising high onto tiptoes!
      floorY = -0.90;
      const kc = Math.pow(0.5 - 0.5 * Math.cos(phase * 2.4), 0.72);
      rootT = [0, kc * 0.115, 0];
      rot.lAnkle = [kc * 0.62, 0, 0];
      rot.rAnkle = [kc * 0.62, 0, 0];
      rot.lShoulder = [0, 0,  0.08 + kc * 0.06];
      rot.rShoulder = [0, 0, -(0.08 + kc * 0.06)];
      activeGlowBoost = {
        calves: 0.72 + kc * 0.98, hamstrings: 0.20 + kc * 0.22,
      };

    } else if (exercise === 'plank') {
      // Hollow Forearm Plank — prone isometric hold on elbows & forearms!
      floorY = -0.62;
      const pulse = 0.5 + 0.5 * Math.sin(phase * 2.6);
      rootT = [0, -0.36 + pulse * 0.012, -0.05];
      rootR = [1.50, 0, 0];
      rot.head = [-0.28, 0, 0];
      rot.lShoulder = [-1.46, 0, -0.08];
      rot.rShoulder = [-1.46, 0,  0.08];
      rot.lElbow = [-1.52, 0, 0];
      rot.rElbow = [-1.52, 0, 0];
      rot.lAnkle = [-0.85, 0, 0];
      rot.rAnkle = [-0.85, 0, 0];
      activeGlowBoost = {
        upper_abs: 0.85 + pulse * 0.55, lower_abs: 0.82 + pulse * 0.52,
        obliques: 0.70 + pulse * 0.45, serratus: 0.58 + pulse * 0.38,
        front_delts: 0.44 + pulse * 0.28, lower_back: 0.46 + pulse * 0.28, glutes: 0.44 + pulse * 0.26,
      };

    } else if (exercise === 'side_plank') {
      // Side Plank — rotated 90° onto left forearm (+X faces down!) & stacked feet, right arm (-X) skyward!
      floorY = -0.72;
      const pulse = 0.5 + 0.5 * Math.sin(phase * 2.4);
      rootT = [0, -0.36 + pulse * 0.024, 0];
      rootR = [0, 0, -1.26]; // +X (left side) faces DOWN toward floor, -X (right side) faces UP!
      rot.head = [0, 0, 0.16];
      rot.lShoulder = [0, 0,  1.42]; // bottom supporting arm straight down to floor under shoulder
      rot.lElbow    = [-1.46, 0, 0]; // forearm braced cleanly forward on mat
      rot.rShoulder = [0, 0, -1.56]; // top arm extended straight skyward!
      rot.rElbow    = [-0.08, 0, 0];
      activeGlowBoost = {
        obliques: 0.86 + pulse * 0.55, serratus: 0.68 + pulse * 0.45,
        side_delts: 0.60 + pulse * 0.40, lower_abs: 0.56 + pulse * 0.35,
        glutes: 0.48 + pulse * 0.30, lower_back: 0.44 + pulse * 0.28,
      };

    } else if (exercise === 'leg_raise') {
      // Lying Leg Raises — flat supine on back, lifting straight legs up to 90° vertical!
      floorY = -0.78;
      const klr = Math.pow(k, 0.82);
      rootT = [0, -0.68, 0];
      rootR = [-1.56, 0, 0]; // flat supine on floor
      rot.head = [0.24, 0, 0];
      rot.lHip = [-0.14 - klr * 1.42, 0,  0.02];
      rot.rHip = [-0.14 - klr * 1.42, 0, -0.02];
      rot.lKnee = [0.08, 0, 0];
      rot.rKnee = [0.08, 0, 0];
      rot.lShoulder = [0.06, 0,  0.16];
      rot.rShoulder = [0.06, 0, -0.16];
      activeGlowBoost = {
        lower_abs: 0.78 + klr * 0.98, upper_abs: 0.60 + klr * 0.82,
        obliques: 0.48 + klr * 0.64, quads: 0.38 + klr * 0.52,
      };

    } else if (exercise === 'burpee') {
      // Authentic 4-phase Burpee cycle: Squat -> Plank/Push-up -> Squat -> Explosive Jump!
      floorY = -0.90;
      const cyc = ((phase * 0.32) % 1 + 1) % 1;
      let jumpGlow = 0, pushGlow = 0;
      if (cyc < 0.25) {
        // Stand -> Deep Squat hands down
        const t = cyc / 0.25;
        rootT = [0, -t * 0.46, -t * 0.12];
        rot.torso = [t * 0.75, 0, 0];
        rot.lHip = [-t * 1.75, 0, 0.08]; rot.rHip = [-t * 1.75, 0, -0.08];
        rot.lKnee = [t * 1.95, 0, 0]; rot.rKnee = [t * 1.95, 0, 0];
        rot.lShoulder = [-t * 1.2, 0, 0.1]; rot.rShoulder = [-t * 1.2, 0, -0.1];
      } else if (cyc < 0.62) {
        // Kick back into horizontal plank + quick chest dip!
        const t = (cyc - 0.25) / 0.37;
        const dip = Math.sin(t * Math.PI);
        pushGlow = dip;
        rootT = [0, -0.58 - dip * 0.14, -0.04];
        rootR = [1.48 + dip * 0.10, 0, 0];
        rot.head = [-0.38, 0, 0];
        rot.lShoulder = [-1.42 + dip * 0.62, 0,  0.08 + dip * 0.48];
        rot.rShoulder = [-1.42 + dip * 0.62, 0, -(0.08 + dip * 0.48)];
        rot.lElbow = [-0.12 - dip * 1.38, 0, 0]; rot.rElbow = [-0.12 - dip * 1.38, 0, 0];
      } else if (cyc < 0.80) {
        // Snap feet back into deep squat
        const t = 1 - (cyc - 0.62) / 0.18;
        rootT = [0, -t * 0.44, -t * 0.10];
        rot.torso = [t * 0.55, 0, 0];
        rot.lHip = [-t * 1.55, 0, 0.06]; rot.rHip = [-t * 1.55, 0, -0.06];
        rot.lKnee = [t * 1.75, 0, 0]; rot.rKnee = [t * 1.75, 0, 0];
        rot.lShoulder = [-t * 1.1, 0, 0.1]; rot.rShoulder = [-t * 1.1, 0, -0.1];
      } else {
        // Explosive vertical jump with arms overhead!
        const t = (cyc - 0.80) / 0.20;
        const j = Math.sin(t * Math.PI);
        jumpGlow = j;
        rootT = [0, j * 0.30, 0];
        rot.lShoulder = [-j * 2.85, 0,  j * 0.16];
        rot.rShoulder = [-j * 2.85, 0, -j * 0.16];
        rot.lAnkle = [j * 0.45, 0, 0]; rot.rAnkle = [j * 0.45, 0, 0];
      }
      activeGlowBoost = {
        quads: 0.52 + jumpGlow * 0.90, glutes: 0.48 + jumpGlow * 0.85, calves: 0.45 + jumpGlow * 0.90,
        chest: 0.45 + pushGlow * 0.90, triceps: 0.42 + pushGlow * 0.80, front_delts: 0.48 + Math.max(jumpGlow, pushGlow) * 0.70,
        upper_abs: 0.45 + 0.30,
      };
    }

    const parentOf = {
      pelvis: null, torso: 'pelvis', head: 'torso',
      lShoulder: 'torso', lElbow: 'lShoulder',
      rShoulder: 'torso', rElbow: 'rShoulder',
      lHip: 'pelvis', lKnee: 'lHip', lAnkle: 'lKnee',
      rHip: 'pelvis', rKnee: 'rHip', rAnkle: 'rKnee',
    };

    const pose = {};
    const rootM = mat4FromTRS(rootT[0], rootT[1], rootT[2], rootR[0], rootR[1], rootR[2]);

    for (const name of BONE_NAMES) {
      const pName = parentOf[name];
      const bj = bindJoints[name];
      const r = rot[name];
      if (!pName) {
        pose[name] = mat4Multiply(mat4Create(), rootM, mat4FromTRS(bj[0], bj[1], bj[2], r[0], r[1], r[2]));
      } else {
        const pbj = bindJoints[pName];
        pose[name] = mat4Multiply(mat4Create(), pose[pName], mat4FromTRS(bj[0] - pbj[0], bj[1] - pbj[1], bj[2] - pbj[2], r[0], r[1], r[2]));
      }
    }

    const skinFlat = new Float32Array(13 * 16);
    for (let i = 0; i < BONE_NAMES.length; i++) {
      const name = BONE_NAMES[i];
      const bj = bindJoints[name];
      const sm = mat4Multiply(mat4Create(), pose[name], mat4FromTRS(-bj[0], -bj[1], -bj[2], 0, 0, 0));
      skinFlat.set(sm, i * 16);
    }

    return { skinFlat, activeGlowBoost, propSpec, floorY };
  }

  // ---- CINEMA SOLO LEVELING HOLOGRAPHIC SHADERS (20 Muscles + 13 Bones + Biometric Fiber Glow!) ----
  const VS_SCULPT = `
    attribute vec3 aPos;
    attribute vec3 aNorm;
    attribute vec4 aMuscle;
    attribute vec4 aSkin;

    uniform mat4 uViewProj;
    uniform mat4 uBones[13];
    uniform vec4 uMorph;

    varying vec3 vWorldPos;
    varying vec3 vBindPos;
    varying vec3 vNormal;
    varying float vMuscleId;
    varying float vMuscleMask;
    varying float vFiber;

    mat4 getBone(int idx) {
      if (idx == 0)  return uBones[0];
      if (idx == 1)  return uBones[1];
      if (idx == 2)  return uBones[2];
      if (idx == 3)  return uBones[3];
      if (idx == 4)  return uBones[4];
      if (idx == 5)  return uBones[5];
      if (idx == 6)  return uBones[6];
      if (idx == 7)  return uBones[7];
      if (idx == 8)  return uBones[8];
      if (idx == 9)  return uBones[9];
      if (idx == 10) return uBones[10];
      if (idx == 11) return uBones[11];
      return uBones[12];
    }

    void main() {
      vec3 p = aPos;
      float headMask = 1.0 - smoothstep(0.55, 0.65, p.y);
      float upperBand = smoothstep(0.22, 0.52, p.y) * headMask;
      float waistBand = exp(-pow((p.y - 0.14) / 0.16, 2.0));
      float limbBand = clamp(smoothstep(0.19, 0.28, abs(p.x)) + smoothstep(-0.04, -0.20, p.y), 0.0, 1.0);

      float xScale = 1.0
        + (uMorph.x - 1.0) * upperBand
        + (uMorph.y - 1.0) * waistBand * (1.0 - smoothstep(0.18, 0.24, abs(p.x)))
        + (uMorph.z - 1.0) * limbBand * 0.42;
      float zScale = 1.0
        + (uMorph.x - 1.0) * upperBand * 0.55
        + (uMorph.y - 1.0) * waistBand * 0.85
        + (uMorph.z - 1.0) * limbBand * 0.55;

      p.x *= xScale;
      p.z *= zScale;
      p.y *= uMorph.w;

      int b0 = int(aSkin.x + 0.5);
      int b1 = int(aSkin.y + 0.5);
      float w0 = aSkin.z;
      float w1 = 1.0 - w0;

      mat4 m0 = getBone(b0);
      mat4 m1 = getBone(b1);

      vec4 wp = (m0 * vec4(p, 1.0)) * w0 + (m1 * vec4(p, 1.0)) * w1;
      vec3 wn = (mat3(m0) * aNorm) * w0 + (mat3(m1) * aNorm) * w1;

      vWorldPos = wp.xyz;
      vBindPos = aPos;
      vNormal = normalize(wn);
      vMuscleId = aMuscle.x;
      vMuscleMask = aMuscle.y;
      vFiber = aMuscle.z * 6.2831853;
      gl_Position = uViewProj * wp;
    }
  `;

  const FS_SCULPT = `
    precision mediump float;
    varying vec3 vWorldPos;
    varying vec3 vBindPos;
    varying vec3 vNormal;
    varying float vMuscleId;
    varying float vMuscleMask;
    varying float vFiber;

    uniform vec3 uCamPos;
    uniform float uTime;
    uniform float uHoveredId;
    uniform float uSelectedId;
    uniform vec3 uRimTint;
    // Packed vec4[21]: .rgb = color, .a = glow intensity (0..1)
    uniform vec4 uMuscleState[21];
    // 0 = Suit + Holographic X-Ray (Default), 1 = Full Sculpted Cinema Anatomy Statue
    uniform float uClothMode;

    vec4 getMState(int id) {
      if (id == 1)  return uMuscleState[1];
      if (id == 2)  return uMuscleState[2];
      if (id == 3)  return uMuscleState[3];
      if (id == 4)  return uMuscleState[4];
      if (id == 5)  return uMuscleState[5];
      if (id == 6)  return uMuscleState[6];
      if (id == 7)  return uMuscleState[7];
      if (id == 8)  return uMuscleState[8];
      if (id == 9)  return uMuscleState[9];
      if (id == 10) return uMuscleState[10];
      if (id == 11) return uMuscleState[11];
      if (id == 12) return uMuscleState[12];
      if (id == 13) return uMuscleState[13];
      if (id == 14) return uMuscleState[14];
      if (id == 15) return uMuscleState[15];
      if (id == 16) return uMuscleState[16];
      if (id == 17) return uMuscleState[17];
      if (id == 18) return uMuscleState[18];
      if (id == 19) return uMuscleState[19];
      if (id == 20) return uMuscleState[20];
      return uMuscleState[0];
    }

    void main() {
      vec3 N = normalize(vNormal);
      vec3 V = normalize(uCamPos - vWorldPos);

      // Cinematic 3-point dramatic Solo Leveling rim-studio lighting!
      vec3 Lkey  = normalize(vec3( 1.25,  1.85,  1.65));
      vec3 Lfill = normalize(vec3(-1.55,  0.45,  0.75));
      vec3 Lrim  = normalize(vec3(-0.35,  1.10, -1.95));

      float key  = max(dot(N, Lkey), 0.0);
      float fill = max(dot(N, Lfill), 0.0);
      float rimL = max(dot(N, Lrim), 0.0);
      vec3 Hkey = normalize(Lkey + V);
      float spec = pow(max(dot(N, Hkey), 0.0), 42.0);
      float fresnel = pow(1.0 - max(dot(N, V), 0.0), 2.35);

      float bpX = abs(vBindPos.x);
      float bpY = vBindPos.y;
      float bpZ = vBindPos.z;

      // Tactical compression suit & athletic shorts masks
      float collarLine = 0.562 - (bpZ > 0.0 ? 0.048 * exp(-pow(bpX / 0.075, 2.0)) : 0.012);
      float inTorsoTee = step(0.052, bpY) * step(bpY, collarLine) * step(bpX, 0.240);
      float inSleeve   = step(0.322, bpY) * step(bpY, 0.548) * step(0.18, bpX) * step(bpX, 0.31);
      float isShirt    = clamp(inTorsoTee + inSleeve, 0.0, 1.0);
      float collarEdge = exp(-pow((bpY - collarLine) / 0.007, 2.0)) * step(bpX, 0.13);
      float hemEdge    = exp(-pow((bpY - 0.055) / 0.006, 2.0)) * step(bpX, 0.18);
      float sleeveEdge = exp(-pow((bpY - 0.325) / 0.006, 2.0)) * step(0.19, bpX);
      float raglanLine = exp(-pow((bpX - (0.088 + (0.56 - bpY) * 0.62)) / 0.0045, 2.0))
                       * smoothstep(0.36, 0.44, bpY) * smoothstep(0.58, 0.52, bpY);
      float shirtSeam  = clamp(collarEdge + hemEdge + sleeveEdge + raglanLine * 0.65, 0.0, 1.0);

      float isShorts  = step(-0.238, bpY) * step(bpY, 0.054) * step(bpX, 0.22);
      float shortsHem = exp(-pow((bpY + 0.235) / 0.006, 2.0)) * step(bpX, 0.21);
      float waistBand = exp(-pow((bpY - 0.048) / 0.011, 2.0)) * step(bpX, 0.18);

      float weave = 0.93 + 0.07 * sin(bpX * 280.0) * sin(bpY * 280.0);

      // Rich sculpted obsidian-graphite anatomy material (NOT flat grey!)
      vec3 statueBase = vec3(0.105, 0.145, 0.225);
      vec3 shirtBase  = vec3(0.042, 0.066, 0.116) * weave;
      vec3 shortsBase = vec3(0.032, 0.050, 0.090) * weave;

      vec3 surfCol = statueBase;
      if (isShorts > 0.5) surfCol = shortsBase;
      if (uClothMode < 0.5 && isShirt > 0.5) surfCol = shirtBase;

      // Subtle visible fiber relief even on INACTIVE muscles in Anatomy mode so every single muscle pops like a sculpture!
      int mid = int(vMuscleId + 0.5);
      vec4 ms = getMState(mid);
      vec3 mCol = ms.rgb;
      float glow = ms.a;

      // Multi-layered biological muscle-fiber striations (coarse fascicles + crisp fine myofibril veins!)
      float coarseFibers = 0.5 + 0.5 * sin(vFiber * 6.0);
      float fineFibers   = 0.5 + 0.5 * sin(vFiber * 17.5 + bpY * 14.0);
      float fiberSculpt  = 0.68 + 0.22 * coarseFibers + 0.14 * fineFibers;

      // Subtle anatomical relief darkening on inactive tendon grooves
      float activeMask = smoothstep(0.14, 0.72, vMuscleMask);
      float inactiveSheen = (mid > 0) ? (0.86 + 0.18 * coarseFibers * activeMask) : 1.0;

      float lighting = 0.28 + 0.92 * key + 0.30 * fill + 0.36 * rimL;
      vec3 baseLit = surfCol * lighting * inactiveSheen
                   + vec3(0.18, 0.34, 0.55) * spec * (isShirt > 0.5 && uClothMode < 0.5 ? 0.22 : 0.62);

      // Sleek Solo Leveling suit cyan accents
      if (uClothMode < 0.5) {
        baseLit += vec3(0.0, 0.82, 1.0) * shirtSeam * 0.34;
      }
      baseLit += vec3(0.0, 0.72, 0.96) * (shortsHem * 0.24 + waistBand * 0.28);

      // Biometric ascending Solo Leveling energy scanwave + pulsating muscle power!
      float scanWave = smoothstep(0.92, 1.0, sin(vWorldPos.y * 5.2 - uTime * 2.4));
      float energyFlow = 0.5 + 0.5 * sin(vWorldPos.y * 16.0 - uTime * 4.2 + vFiber * 2.0);
      vec3 holoRim = uRimTint * (fresnel * 0.65 + scanWave * 0.10);

      // Hot luminous core along raised fiber crests on targeted/active muscles!
      float pulse = glow > 0.65 ? (0.88 + 0.16 * sin(uTime * 3.4 - vWorldPos.y * 5.5)) : 1.0;
      vec3 hotCore = mix(mCol, vec3(0.84, 0.99, 1.0), smoothstep(0.55, 0.98, fineFibers * glow) * 0.48);

      vec3 muscleCinema = hotCore * (0.34 + 0.88 * key + 0.28 * fill + 0.34 * rimL) * fiberSculpt * pulse
                        + mCol * fresnel * 0.72 * glow
                        + mCol * energyFlow * 0.24 * glow * activeMask
                        + vec3(0.80, 0.98, 1.0) * spec * 0.52 * glow;

      // In Suit X-Ray mode, active muscles blaze cleanly through the tactical suit; in Anatomy mode, 100% sculptural glory!
      float suitMod = (uClothMode < 0.5 && (isShirt > 0.5 || isShorts > 0.5)) ? 0.82 : 0.96;
      vec3 col = mix(baseLit, muscleCinema, clamp(activeMask * glow * suitMod, 0.0, 0.95)) + holoRim;

      // Razor-thin glowing holographic contour outlining every targeted muscle belly!
      float borderEdge = smoothstep(0.12, 0.24, vMuscleMask) * (1.0 - smoothstep(0.30, 0.52, vMuscleMask));
      col += mCol * borderEdge * glow * 0.42;

      // Selection / Tap focus surge
      bool isFocus = (uHoveredId > 0.5 && abs(vMuscleId - uHoveredId) < 0.4) ||
                     (uSelectedId > 0.5 && abs(vMuscleId - uSelectedId) < 0.4);
      if (isFocus && activeMask > 0.18) {
        col += vec3(0.55, 0.96, 1.0) * (0.30 + fresnel * 0.62) * activeMask;
      }

      // Filmic soft highlight rolloff so neon cyan/violet never clips flat!
      col = col / (1.0 + 0.22 * max(col.r, max(col.g, col.b)));
      gl_FragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
    }
  `;

  const FS_PICK = `
    precision mediump float;
    varying float vMuscleId;
    varying float vMuscleMask;
    void main() {
      float id = vMuscleMask > 0.20 ? vMuscleId : 0.0;
      gl_FragColor = vec4(id / 255.0, 0.0, 0.0, 1.0);
    }
  `;

  const VS_PROP = `
    attribute vec3 aPos;
    uniform mat4 uModel;
    uniform mat4 uViewProj;
    varying vec3 vWp;
    void main() {
      vec4 wp = uModel * vec4(aPos, 1.0);
      vWp = wp.xyz;
      gl_Position = uViewProj * wp;
    }
  `;

  const FS_RING = `
    precision mediump float;
    varying vec3 vWp;
    uniform vec3 uColor;
    uniform float uTime;
    void main() {
      float ang = atan(vWp.z, vWp.x);
      float dash = smoothstep(-0.18, 0.35, sin(ang * 18.0 + uTime * 1.1));
      gl_FragColor = vec4(uColor * (0.42 + 0.68 * dash), 0.58);
    }
  `;

  // Floating Solo Leveling Mana Embers Shader!
  const VS_MANA = `
    attribute vec4 aSeed;
    uniform mat4 uViewProj;
    uniform float uTime;
    varying float vAlpha;
    void main() {
      float y = fract(aSeed.y + uTime * aSeed.w) * 1.95 - 0.92;
      float swirl = uTime * 0.45 + aSeed.y * 6.28;
      vec3 p = vec3(
        aSeed.x * cos(swirl * 0.25) - aSeed.z * sin(swirl * 0.25),
        y,
        aSeed.x * sin(swirl * 0.25) + aSeed.z * cos(swirl * 0.25)
      );
      vAlpha = smoothstep(-0.92, -0.55, y) * smoothstep(1.03, 0.55, y);
      gl_Position = uViewProj * vec4(p, 1.0);
      gl_PointSize = 4.2 + 2.5 * sin(uTime * 2.5 + aSeed.y * 12.0);
    }
  `;
  const FS_MANA = `
    precision mediump float;
    uniform vec3 uColor;
    varying float vAlpha;
    void main() {
      float d = length(gl_PointCoord - vec2(0.5));
      float glow = smoothstep(0.5, 0.05, d);
      gl_FragColor = vec4(uColor * 1.3, glow * vAlpha * 0.55);
    }
  `;

  class SharedAnatomyEngine {
    constructor() {
      this.canvas = document.createElement('canvas');
      this.canvas.width = 560;
      this.canvas.height = 820;
      const gl = this.canvas.getContext('webgl', {
        alpha: true, antialias: true, preserveDrawingBuffer: true, premultipliedAlpha: false
      });
      this.gl = gl;
      this.supported = !!gl && !!global.SOLO_SCULPTED_HUMAN;
      if (!this.supported) return;

      this.meshData = global.SOLO_SCULPTED_HUMAN;
      this.progSculpt = this._createProgram(VS_SCULPT, FS_SCULPT);
      this.progPick   = this._createProgram(VS_SCULPT, FS_PICK);
      this.progProp   = this._createProgram(VS_PROP, FS_RING);
      this.progMana   = this._createProgram(VS_MANA, FS_MANA);

      this._uploadSculptedHuman();
      this.ringGpu   = this._uploadProp(buildFloorRing());
      this.barGpu    = this._uploadProp(buildBar(1.14, 0.02, 0.64, 0.021));
      this.lowBarGpu = this._uploadProp(buildBar(0.32, -0.22, 0.62, 0.020));
      this.benchGpu  = this._uploadProp(buildBox(0, 0, 0, 0.68, 0.36, 0.38));

      const mana = buildManaParticles();
      this.manaCount = mana.count;
      this.manaVbo = gl.createBuffer();
      gl.bindBuffer(gl.ARRAY_BUFFER, this.manaVbo);
      gl.bufferData(gl.ARRAY_BUFFER, mana.data, gl.STATIC_DRAW);
    }

    _compile(type, src) {
      const gl = this.gl;
      const sh = gl.createShader(type);
      gl.shaderSource(sh, src);
      gl.compileShader(sh);
      if (!gl.getShaderParameter(sh, gl.COMPILE_STATUS)) {
        console.error('WebGL Shader error:', gl.getShaderInfoLog(sh));
      }
      return sh;
    }

    _createProgram(vsSrc, fsSrc) {
      const gl = this.gl;
      const prog = gl.createProgram();
      gl.attachShader(prog, this._compile(gl.VERTEX_SHADER, vsSrc));
      gl.attachShader(prog, this._compile(gl.FRAGMENT_SHADER, fsSrc));
      gl.linkProgram(prog);
      return {
        prog,
        aPos: gl.getAttribLocation(prog, 'aPos'),
        aNorm: gl.getAttribLocation(prog, 'aNorm'),
        aMuscle: gl.getAttribLocation(prog, 'aMuscle'),
        aSkin: gl.getAttribLocation(prog, 'aSkin'),
        aSeed: gl.getAttribLocation(prog, 'aSeed'),
        uViewProj: gl.getUniformLocation(prog, 'uViewProj'),
        uModel: gl.getUniformLocation(prog, 'uModel'),
        uBones: gl.getUniformLocation(prog, 'uBones[0]'),
        uMorph: gl.getUniformLocation(prog, 'uMorph'),
        uCamPos: gl.getUniformLocation(prog, 'uCamPos'),
        uTime: gl.getUniformLocation(prog, 'uTime'),
        uHoveredId: gl.getUniformLocation(prog, 'uHoveredId'),
        uSelectedId: gl.getUniformLocation(prog, 'uSelectedId'),
        uRimTint: gl.getUniformLocation(prog, 'uRimTint'),
        uMuscleState: gl.getUniformLocation(prog, 'uMuscleState[0]'),
        uClothMode: gl.getUniformLocation(prog, 'uClothMode'),
        uColor: gl.getUniformLocation(prog, 'uColor'),
      };
    }

    _uploadSculptedHuman() {
      const gl = this.gl;
      const md = this.meshData;

      const posRaw = new Int16Array(decodeB64Bytes(md.posB64).buffer);
      const posF32 = new Float32Array(posRaw.length);
      for (let i = 0; i < posRaw.length; i++) posF32[i] = posRaw[i] / md.posScale;

      const normRaw = new Int8Array(decodeB64Bytes(md.normB64).buffer);
      const normF32 = new Float32Array(normRaw.length);
      for (let i = 0; i < normRaw.length; i++) normF32[i] = normRaw[i] / 127.0;

      const musRaw = decodeB64Bytes(md.muscleB64);
      const musF32 = new Float32Array(musRaw.length);
      for (let i = 0; i < musRaw.length; i += 4) {
        musF32[i] = musRaw[i];
        musF32[i + 1] = musRaw[i + 1] / 255.0;
        musF32[i + 2] = musRaw[i + 2] / 255.0;
        musF32[i + 3] = 1.0;
      }

      const skRaw = decodeB64Bytes(md.skinB64);
      const skF32 = new Float32Array(skRaw.length);
      for (let i = 0; i < skRaw.length; i += 4) {
        skF32[i] = skRaw[i];
        skF32[i + 1] = skRaw[i + 1];
        skF32[i + 2] = skRaw[i + 2] / 255.0;
        skF32[i + 3] = 0.0;
      }

      const idxU16 = new Uint16Array(decodeB64Bytes(md.idxB64).buffer);
      const mkVbo = (arr) => {
        const b = gl.createBuffer();
        gl.bindBuffer(gl.ARRAY_BUFFER, b);
        gl.bufferData(gl.ARRAY_BUFFER, arr, gl.STATIC_DRAW);
        return b;
      };
      const ibo = gl.createBuffer();
      gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, ibo);
      gl.bufferData(gl.ELEMENT_ARRAY_BUFFER, idxU16, gl.STATIC_DRAW);

      this.humanGpu = {
        vboPos: mkVbo(posF32), vboNorm: mkVbo(normF32),
        vboMuscle: mkVbo(musF32), vboSkin: mkVbo(skF32),
        ibo, count: idxU16.length,
      };
    }

    _uploadProp(prop) {
      const gl = this.gl;
      const vbo = gl.createBuffer();
      gl.bindBuffer(gl.ARRAY_BUFFER, vbo);
      gl.bufferData(gl.ARRAY_BUFFER, prop.positions, gl.STATIC_DRAW);
      const ibo = gl.createBuffer();
      gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, ibo);
      gl.bufferData(gl.ELEMENT_ARRAY_BUFFER, prop.indices, gl.STATIC_DRAW);
      return { vbo, ibo, count: prop.indices.length };
    }

    _getCamera(aspect, opts) {
      const yaw = opts.yaw || 0;
      const pitch = opts.pitch != null ? opts.pitch : 0.05;
      const dist = opts.distance || 2.76;
      const targetY = opts.targetY != null ? opts.targetY : 0.0;
      const camX = Math.sin(yaw) * Math.cos(pitch) * dist;
      const camY = targetY + Math.sin(pitch) * dist;
      const camZ = Math.cos(yaw) * Math.cos(pitch) * dist;
      const view = mat4LookAt([camX, camY, camZ], [0, targetY, 0], [0, 1, 0]);
      const proj = mat4Perspective(38 * Math.PI / 180, aspect, 0.1, 20.0);
      return { camPos: [camX, camY, camZ], viewProj: mat4Multiply(mat4Create(), proj, view) };
    }

    _buildMuscleUniforms(opts, activeBoost) {
      const state = new Float32Array(21 * 4);
      const mode = opts.mode || 'targets';
      const primary = opts.primaryMuscles || ['chest', 'upper_chest', 'front_delts', 'triceps', 'upper_abs'];
      const secondary = opts.secondaryMuscles || ['side_delts', 'serratus', 'obliques', 'lower_abs'];
      const completed = opts.completedMuscles || [];

      for (let i = 0; i < MUSCLE_LIST.length; i++) {
        const m = MUSCLE_LIST[i];
        const id = i + 1;
        let col = [0.09, 0.16, 0.28];
        let g = 0.0;

        if (opts.exercise && opts.exercise !== 'idle') {
          const b = activeBoost[m] || 0;
          if (b > 0.05) {
            col = opts.prMode ? [0.72, 0.34, 1.0] : (b > 0.62 ? [0.0, 0.92, 1.0] : [0.22, 0.56, 1.0]);
            g = Math.min(1.0, 0.32 + b * 0.68);
          }
        } else if (mode === 'recovery') {
          const rec = (opts.recoveryMap && opts.recoveryMap[m] != null) ? opts.recoveryMap[m] : 95;
          if (rec < 55)      { col = [0.98, 0.20, 0.36]; g = 0.94; }
          else if (rec < 85) { col = [0.98, 0.64, 0.08]; g = 0.72; }
          else               { col = [0.06, 0.84, 0.62]; g = 0.42; }
        } else {
          if (completed.includes(m))      { col = [0.68, 0.34, 1.0]; g = 0.95; }
          else if (primary.includes(m))   { col = [0.0, 0.90, 1.0];  g = 0.96; }
          else if (secondary.includes(m)) { col = [0.24, 0.52, 1.0]; g = 0.54; }
        }

        state[id * 4]     = col[0];
        state[id * 4 + 1] = col[1];
        state[id * 4 + 2] = col[2];
        state[id * 4 + 3] = g;
      }
      return state;
    }

    _bindSculptAttribs(progObj) {
      const gl = this.gl;
      const g = this.humanGpu;
      gl.bindBuffer(gl.ARRAY_BUFFER, g.vboPos);
      gl.enableVertexAttribArray(progObj.aPos);
      gl.vertexAttribPointer(progObj.aPos, 3, gl.FLOAT, false, 0, 0);

      if (progObj.aNorm >= 0) {
        gl.bindBuffer(gl.ARRAY_BUFFER, g.vboNorm);
        gl.enableVertexAttribArray(progObj.aNorm);
        gl.vertexAttribPointer(progObj.aNorm, 3, gl.FLOAT, false, 0, 0);
      }
      if (progObj.aMuscle >= 0) {
        gl.bindBuffer(gl.ARRAY_BUFFER, g.vboMuscle);
        gl.enableVertexAttribArray(progObj.aMuscle);
        gl.vertexAttribPointer(progObj.aMuscle, 4, gl.FLOAT, false, 0, 0);
      }
      if (progObj.aSkin >= 0) {
        gl.bindBuffer(gl.ARRAY_BUFFER, g.vboSkin);
        gl.enableVertexAttribArray(progObj.aSkin);
        gl.vertexAttribPointer(progObj.aSkin, 4, gl.FLOAT, false, 0, 0);
      }
      gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, g.ibo);
    }

    _drawProp(propGpu, viewProj, modelMat, color, time) {
      const gl = this.gl;
      gl.useProgram(this.progProp.prog);
      gl.uniformMatrix4fv(this.progProp.uViewProj, false, viewProj);
      gl.uniformMatrix4fv(this.progProp.uModel, false, modelMat);
      gl.uniform3fv(this.progProp.uColor, color);
      gl.uniform1f(this.progProp.uTime, time);
      gl.bindBuffer(gl.ARRAY_BUFFER, propGpu.vbo);
      gl.enableVertexAttribArray(this.progProp.aPos);
      gl.vertexAttribPointer(this.progProp.aPos, 3, gl.FLOAT, false, 0, 0);
      gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, propGpu.ibo);
      gl.drawElements(gl.TRIANGLES, propGpu.count, gl.UNSIGNED_SHORT, 0);
    }

    renderToCanvas(targetCanvas, opts) {
      if (!this.supported || !targetCanvas) return;
      const gl = this.gl;
      const w = Math.max(120, Math.min(720, targetCanvas.width));
      const h = Math.max(160, Math.min(1080, targetCanvas.height));
      if (this.canvas.width !== w || this.canvas.height !== h) {
        this.canvas.width = w; this.canvas.height = h;
      }

      const morph = opts.morph || { shoulderScale: 1.0, waistScale: 1.0, limbThickness: 1.0, heightScale: 1.0 };
      const exercise = opts.exercise || 'idle';
      const time = opts.time || 0;
      const phase = opts.phase != null ? opts.phase : time;
      const { skinFlat, activeGlowBoost, propSpec, floorY } = computeSkinMatrices(this.meshData.bindJoints, exercise, phase);
      const { camPos, viewProj } = this._getCamera(w / h, opts);
      const muscleState = this._buildMuscleUniforms(opts, activeGlowBoost);
      const accentColor = opts.prMode ? [0.72, 0.36, 1.0] : (opts.mode === 'recovery' ? [0.96, 0.40, 0.28] : [0.0, 0.88, 1.0]);

      gl.viewport(0, 0, w, h);
      gl.clearColor(0, 0, 0, 0);
      gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);
      gl.enable(gl.DEPTH_TEST);
      gl.enable(gl.BLEND);
      gl.blendFunc(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA);

      // 1. Floor Scanner Ring
      if (opts.showRing !== false) {
        const ry = exercise === 'idle' ? -0.90 * (morph.heightScale || 1.0) : floorY;
        this._drawProp(this.ringGpu, viewProj, mat4FromTRS(0, ry, 0, 0, 0, 0), accentColor, time);
      }

      // 2. Exercise Holographic Props (Overhead Bar, Low Row Bar, or Plyo Bench!)
      if (propSpec) {
        if (propSpec.type === 'bar') {
          this._drawProp(this.barGpu, viewProj, mat4Create(), [0.0, 0.92, 1.0], time);
        } else if (propSpec.type === 'low_bar') {
          this._drawProp(this.lowBarGpu, viewProj, mat4Create(), [0.0, 0.92, 1.0], time);
        } else if (propSpec.type === 'bench') {
          this._drawProp(this.benchGpu, viewProj, mat4FromTRS(propSpec.tx, propSpec.ty, propSpec.tz, 0, 0, 0), [0.08, 0.72, 0.95], time);
        }
      }

      // 3. Sculpted 20-Muscle Cinema Human Body
      const p = this.progSculpt;
      gl.useProgram(p.prog);
      gl.uniformMatrix4fv(p.uViewProj, false, viewProj);
      gl.uniformMatrix4fv(p.uBones, false, skinFlat);
      gl.uniform4f(p.uMorph, morph.shoulderScale || 1.0, morph.waistScale || 1.0, morph.limbThickness || 1.0, morph.heightScale || 1.0);
      gl.uniform3fv(p.uCamPos, camPos);
      gl.uniform1f(p.uTime, time);
      gl.uniform1f(p.uHoveredId, opts.hoveredMuscle ? (MUSCLE_LIST.indexOf(opts.hoveredMuscle) + 1) : 0);
      gl.uniform1f(p.uSelectedId, opts.selectedMuscle ? (MUSCLE_LIST.indexOf(opts.selectedMuscle) + 1) : 0);
      gl.uniform3fv(p.uRimTint, accentColor);
      gl.uniform4fv(p.uMuscleState, muscleState);
      const cm = (opts.clothMode === 'anatomy' || opts.clothMode === 'shirtless') ? 1.0 : 0.0;
      gl.uniform1f(p.uClothMode, cm);

      this._bindSculptAttribs(p);
      gl.drawElements(gl.TRIANGLES, this.humanGpu.count, gl.UNSIGNED_SHORT, 0);

      // 4. Floating Solo Leveling Mana Particles (subtle cinema depth!)
      gl.depthMask(false);
      gl.blendFunc(gl.SRC_ALPHA, gl.ONE);
      gl.useProgram(this.progMana.prog);
      gl.uniformMatrix4fv(this.progMana.uViewProj, false, viewProj);
      gl.uniform1f(this.progMana.uTime, time);
      gl.uniform3fv(this.progMana.uColor, accentColor);
      gl.bindBuffer(gl.ARRAY_BUFFER, this.manaVbo);
      gl.enableVertexAttribArray(this.progMana.aSeed);
      gl.vertexAttribPointer(this.progMana.aSeed, 4, gl.FLOAT, false, 0, 0);
      gl.drawArrays(gl.POINTS, 0, this.manaCount);
      gl.depthMask(true);
      gl.blendFunc(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA);

      const ctx = targetCanvas.getContext('2d');
      ctx.clearRect(0, 0, targetCanvas.width, targetCanvas.height);
      ctx.drawImage(this.canvas, 0, 0, targetCanvas.width, targetCanvas.height);
    }

    pickMuscle(targetCanvas, clientX, clientY, opts) {
      if (!this.supported || !targetCanvas) return null;
      const rect = targetCanvas.getBoundingClientRect();
      const nx = (clientX - rect.left) / rect.width;
      const ny = (clientY - rect.top) / rect.height;
      if (nx < 0 || nx > 1 || ny < 0 || ny > 1) return null;

      const gl = this.gl;
      const w = 160, h = Math.round(160 * (targetCanvas.height / targetCanvas.width));
      if (this.canvas.width !== w || this.canvas.height !== h) {
        this.canvas.width = w; this.canvas.height = h;
      }

      const morph = opts.morph || { shoulderScale: 1.0, waistScale: 1.0, limbThickness: 1.0, heightScale: 1.0 };
      const { skinFlat } = computeSkinMatrices(this.meshData.bindJoints, opts.exercise || 'idle', opts.phase || 0);
      const { viewProj } = this._getCamera(w / h, opts);

      gl.viewport(0, 0, w, h);
      gl.disable(gl.BLEND);
      gl.enable(gl.DEPTH_TEST);
      gl.clearColor(0, 0, 0, 1);
      gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);

      const p = this.progPick;
      gl.useProgram(p.prog);
      gl.uniformMatrix4fv(p.uViewProj, false, viewProj);
      gl.uniformMatrix4fv(p.uBones, false, skinFlat);
      gl.uniform4f(p.uMorph, morph.shoulderScale || 1.0, morph.waistScale || 1.0, morph.limbThickness || 1.0, morph.heightScale || 1.0);

      this._bindSculptAttribs(p);
      gl.drawElements(gl.TRIANGLES, this.humanGpu.count, gl.UNSIGNED_SHORT, 0);

      const px = Math.min(w - 1, Math.max(0, Math.floor(nx * w)));
      const py = Math.min(h - 1, Math.max(0, Math.floor((1 - ny) * h)));
      const pixel = new Uint8Array(4);
      gl.readPixels(px, py, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, pixel);
      const id = pixel[0];
      return id >= 1 && id <= MUSCLE_LIST.length ? MUSCLE_LIST[id - 1] : null;
    }

    projectAnchors(aspect, opts, keys) {
      const { camPos, viewProj } = this._getCamera(aspect, opts);
      const morph = opts.morph || { shoulderScale: 1.0, waistScale: 1.0, limbThickness: 1.0, heightScale: 1.0 };
      const out = {};
      for (const key of keys) {
        const a = MUSCLE_ANCHORS[key];
        if (!a) continue;
        const px = a.pos[0] * (a.pos[1] > 0.25 ? (morph.shoulderScale || 1.0) : (morph.waistScale || 1.0));
        const py = a.pos[1] * (morph.heightScale || 1.0);
        const pz = a.pos[2];

        const cx = viewProj[0] * px + viewProj[4] * py + viewProj[8] * pz + viewProj[12];
        const cy = viewProj[1] * px + viewProj[5] * py + viewProj[9] * pz + viewProj[13];
        const cw = viewProj[3] * px + viewProj[7] * py + viewProj[11] * pz + viewProj[15];
        const sx = (cx / cw) * 0.5 + 0.5;
        const sy = 0.5 - (cy / cw) * 0.5;

        const vx = camPos[0] - px, vy = camPos[1] - py, vz = camPos[2] - pz;
        const vLen = Math.hypot(vx, vy, vz) || 1;
        const facing = (a.norm[0] * vx + a.norm[1] * vy + a.norm[2] * vz) / vLen;

        out[key] = { sx, sy, facing };
      }
      return out;
    }
  }

  // ---- MATCHING 2D BIOMECHANICAL SCHEMATICS FOR EVERY SINGLE EXERCISE ----
  function render2DSchematic(canvas, exercise, phase) {
    const ctx = canvas.getContext('2d');
    const w = canvas.width, h = canvas.height;
    ctx.clearRect(0, 0, w, h);

    ctx.strokeStyle = 'rgba(0, 229, 255, 0.06)';
    ctx.lineWidth = 1;
    for (let x = 0; x < w; x += 28) { ctx.beginPath(); ctx.moveTo(x, 0); ctx.lineTo(x, h); ctx.stroke(); }
    for (let y = 0; y < h; y += 28) { ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(w, y); ctx.stroke(); }

    const cx = w * 0.5, floorY = h * 0.78;
    const k = 0.5 - 0.5 * Math.cos(phase * 2.15);
    ctx.strokeStyle = 'rgba(0, 229, 255, 0.35)';
    ctx.lineWidth = 2;
    ctx.beginPath(); ctx.moveTo(w * 0.12, floorY); ctx.lineTo(w * 0.88, floorY); ctx.stroke();

    function seg(p1, p2, active, width) {
      ctx.save(); ctx.lineCap = 'round';
      if (active) { ctx.shadowColor = '#00E5FF'; ctx.shadowBlur = 16; ctx.strokeStyle = '#00E5FF'; }
      else { ctx.strokeStyle = 'rgba(148, 195, 235, 0.52)'; }
      ctx.lineWidth = width || 9;
      ctx.beginPath(); ctx.moveTo(p1[0], p1[1]); ctx.lineTo(p2[0], p2[1]); ctx.stroke();
      ctx.restore();
    }
    function jt(p, active) {
      ctx.save(); ctx.fillStyle = active ? '#7CF7FF' : '#0B162B'; ctx.strokeStyle = '#00E5FF'; ctx.lineWidth = 2;
      ctx.beginPath(); ctx.arc(p[0], p[1], active ? 5.5 : 4.2, 0, Math.PI * 2); ctx.fill(); ctx.stroke(); ctx.restore();
    }
    function headCirc(p, r = 15) {
      ctx.strokeStyle = '#00E5FF'; ctx.lineWidth = 2.5; ctx.fillStyle = 'rgba(0,229,255,0.12)';
      ctx.beginPath(); ctx.arc(p[0], p[1], r, 0, Math.PI * 2); ctx.fill(); ctx.stroke();
    }
    function drawBench(x, y, bw, bh) {
      ctx.fillStyle = 'rgba(0, 229, 255, 0.12)'; ctx.strokeStyle = '#00E5FF'; ctx.lineWidth = 2;
      ctx.fillRect(x, y, bw, bh); ctx.strokeRect(x, y, bw, bh);
    }

    let label = exercise.replace(/_/g, ' ').toUpperCase();
    if (exercise === 'pushup' || exercise === 'diamond_pushup') {
      const drop = k * 54;
      const foot = [cx - 115, floorY - 4], hip = [cx - 18, floorY - 62 + drop * 0.65], sh = [cx + 76, floorY - 94 + drop], hd = [cx + 112, floorY - 102 + drop], hand = [cx + (exercise === 'diamond_pushup' ? 68 : 82), floorY - 4], el = [cx + 56 - k * 14, floorY - 48 + drop * 0.55];
      seg(foot, hip, false, 10); seg(hip, sh, true, 14); seg(sh, el, true, 10); seg(el, hand, true, 8); headCirc(hd);
      [foot, hip, sh, el, hand].forEach((p, i) => jt(p, i >= 2));
    } else if (exercise === 'incline_pushup') {
      drawBench(cx + 52, floorY - 62, 68, 62);
      const drop = k * 42;
      const foot = [cx - 110, floorY - 4], hip = [cx - 24, floorY - 78 + drop * 0.6], sh = [cx + 58, floorY - 142 + drop], hd = [cx + 88, floorY - 160 + drop], hand = [cx + 72, floorY - 62], el = [cx + 46 - k * 12, floorY - 102 + drop * 0.6];
      seg(foot, hip, false, 10); seg(hip, sh, true, 14); seg(sh, el, true, 10); seg(el, hand, true, 8); headCirc(hd);
      [foot, hip, sh, el, hand].forEach((p, i) => jt(p, i >= 2));
    } else if (exercise === 'pike_pushup') {
      const drop = k * 44;
      const foot = [cx - 102, floorY - 4], hip = [cx - 26, floorY - 160 + drop * 0.3], sh = [cx + 44 + k * 10, floorY - 82 + drop], hd = [cx + 70 + k * 12, floorY - 56 + drop], hand = [cx + 46, floorY - 4], el = [cx + 22 - k * 12, floorY - 44 + drop * 0.45];
      seg(foot, hip, false, 10); seg(hip, sh, true, 14); seg(sh, el, true, 10); seg(el, hand, true, 8); headCirc(hd);
      [foot, hip, sh, el, hand].forEach((p, i) => jt(p, i >= 2));
    } else if (exercise === 'bench_dips') {
      drawBench(cx - 116, floorY - 72, 66, 72);
      const drop = k * 48;
      const foot = [cx + 106, floorY - 4], knee = [cx + 44, floorY - 44 + drop * 0.3], hip = [cx - 16, floorY - 58 + drop], sh = [cx - 26, floorY - 134 + drop], hd = [cx - 24, floorY - 164 + drop], hand = [cx - 52, floorY - 72], el = [cx - 64 - k * 14, floorY - 104 + drop * 0.5];
      seg(foot, knee, false, 9); seg(knee, hip, false, 11); seg(hip, sh, false, 13); seg(sh, el, true, 10); seg(el, hand, true, 8); headCirc(hd);
      [sh, el, hand].forEach((p) => jt(p, true));
    } else if (exercise === 'pullup' || exercise === 'chinup') {
      const barY = h * 0.20;
      ctx.strokeStyle = '#00E5FF'; ctx.lineWidth = 4;
      ctx.beginPath(); ctx.moveTo(cx - 90, barY); ctx.lineTo(cx + 90, barY); ctx.stroke();
      const rise = k * 78, shY = barY + 112 - rise, grip = exercise === 'chinup' ? 28 : 54;
      const lH = [cx - grip, barY], rH = [cx + grip, barY], lS = [cx - 32, shY], rS = [cx + 32, shY];
      const lE = [cx - grip - k * (exercise === 'chinup' ? 8 : 24), (barY + shY) * 0.5 + k * 20];
      const rE = [cx + grip + k * (exercise === 'chinup' ? 8 : 24), (barY + shY) * 0.5 + k * 20];
      const hip = [cx, shY + 86], fL = [cx - 14, shY + 170], fR = [cx + 14, shY + 170];
      seg(lH, lE, true, 8); seg(lE, lS, true, 10); seg(rH, rE, true, 8); seg(rE, rS, true, 10);
      seg(lS, rS, true, 12); seg([cx, shY], hip, true, 16); seg(hip, fL, false, 9); seg(hip, fR, false, 9);
      headCirc([cx, shY - 26]);
      [lH, rH, lE, rE, lS, rS].forEach((p) => jt(p, true));
    } else if (exercise === 'inverted_row') {
      const barY = floorY - 122;
      ctx.strokeStyle = '#00E5FF'; ctx.lineWidth = 4;
      ctx.beginPath(); ctx.moveTo(cx - 60, barY); ctx.lineTo(cx + 60, barY); ctx.stroke();
      const pull = k * 54;
      const foot = [cx + 112, floorY - 4], hip = [cx + 22, floorY - 46 - pull * 0.65], sh = [cx - 56, floorY - 72 - pull], hd = [cx - 90, floorY - 82 - pull], hand = [cx - 42, barY], el = [cx - 68, barY + 42 - pull * 0.4];
      seg(foot, hip, false, 10); seg(hip, sh, true, 14); seg(sh, el, true, 10); seg(el, hand, true, 8); headCirc(hd);
      [sh, el, hand].forEach((p) => jt(p, true));
    } else if (exercise === 'bicep_curl' || exercise === 'lateral_raise') {
      const foot = [cx, floorY - 4], hip = [cx, floorY - 110], sh = [cx, floorY - 208], hd = [cx, floorY - 240];
      seg(foot, hip, false, 11); seg(hip, sh, false, 14); headCirc(hd);
      if (exercise === 'bicep_curl') {
        const el = [cx + 8, floorY - 142], hand = [cx + 8 + Math.sin(k * 2.1) * 48, floorY - 142 + Math.cos(k * 2.1) * 52];
        seg(sh, el, true, 10); seg(el, hand, true, 9); jt(sh, false); jt(el, true); jt(hand, true);
      } else {
        const ang = 0.15 + k * 1.38;
        const lH = [cx - Math.sin(ang) * 90, floorY - 208 + Math.cos(ang) * 90];
        const rH = [cx + Math.sin(ang) * 90, floorY - 208 + Math.cos(ang) * 90];
        seg(sh, lH, true, 9); seg(sh, rH, true, 9); jt(sh, true); jt(lH, true); jt(rH, true);
      }
    } else if (exercise === 'glute_bridge') {
      const lift = k * 58;
      const hd = [cx - 108, floorY - 18], sh = [cx - 72, floorY - 12], hip = [cx + 6, floorY - 14 - lift], kn = [cx + 66, floorY - 76 - lift * 0.2], foot = [cx + 92, floorY - 4];
      seg(sh, hip, true, 14); seg(hip, kn, true, 12); seg(kn, foot, false, 10); headCirc(hd, 14);
      [sh, hip, kn, foot].forEach((p, i) => jt(p, i === 1 || i === 2));
    } else if (exercise === 'superman') {
      const arch = k * 42;
      const hand = [cx + 115, floorY - 14 - arch * 1.15], sh = [cx + 52, floorY - 12 - arch * 0.7], hip = [cx - 12, floorY - 10], foot = [cx - 112, floorY - 10 - arch];
      seg(foot, hip, true, 11); seg(hip, sh, true, 14); seg(sh, hand, true, 8); headCirc([cx + 76, floorY - 26 - arch * 0.9], 14);
      [foot, hip, sh, hand].forEach((p) => jt(p, true));
    } else if (exercise === 'leg_raise') {
      const ang = 0.14 + k * 1.40;
      const hd = [cx - 105, floorY - 18], sh = [cx - 70, floorY - 12], hip = [cx + 8, floorY - 12];
      const foot = [hip[0] + Math.cos(ang) * 112, hip[1] - Math.sin(ang) * 112];
      seg(sh, hip, true, 14); seg(hip, foot, true, 11); headCirc(hd, 14);
      [sh, hip, foot].forEach((p, i) => jt(p, i >= 1));
    } else if (exercise === 'calf_raise') {
      const lift = k * 28;
      const toe = [cx + 18, floorY - 4], heel = [cx - 14, floorY - 4 - lift], kn = [cx, floorY - 82 - lift], hip = [cx, floorY - 160 - lift], sh = [cx, floorY - 240 - lift];
      seg(toe, heel, true, 9); seg(heel, kn, true, 11); seg(kn, hip, false, 12); seg(hip, sh, false, 14); headCirc([cx, floorY - 270 - lift]);
      [toe, heel, kn].forEach((p) => jt(p, true));
    } else if (exercise === 'squat' || exercise === 'bulgarian_squat' || exercise === 'lunge') {
      if (exercise === 'bulgarian_squat') drawBench(cx - 128, floorY - 56, 56, 56);
      const drop = k * 66;
      const foot = [cx + 22, floorY - 4], kn = [cx + 38 + k * 22, floorY - 78 + k * 8], hip = [cx - 14 - k * 34, floorY - 148 + drop], sh = [cx - 6 - k * 14, floorY - 234 + drop], hd = [cx - 2 - k * 10, floorY - 264 + drop];
      if (exercise !== 'squat') {
        const backKn = [cx - 56, floorY - 78 + drop * 0.9], backFt = [cx - 106, exercise === 'bulgarian_squat' ? floorY - 56 : floorY - 4];
        seg(hip, backKn, false, 11); seg(backKn, backFt, false, 9);
      }
      seg(foot, kn, true, 10); seg(kn, hip, true, 14); seg(hip, sh, true, 14); headCirc(hd);
      [foot, kn, hip, sh].forEach((p, i) => jt(p, i <= 2));
    } else if (exercise === 'side_plank') {
      const foot = [cx - 108, floorY - 6], hip = [cx - 6, floorY - 64], sh = [cx + 76, floorY - 96], el = [cx + 76, floorY - 6], topH = [cx + 76, floorY - 178];
      seg(foot, hip, true, 11); seg(hip, sh, true, 15); seg(sh, el, true, 9); seg(sh, topH, false, 8); headCirc([cx + 108, floorY - 108], 14);
      [foot, hip, sh, el].forEach((p) => jt(p, true));
    } else {
      // Forearm Plank & Burpee fallback
      const foot = [cx - 118, floorY - 4], hip = [cx - 12, floorY - 46], sh = [cx + 76, floorY - 56], el = [cx + 74, floorY - 6], hand = [cx + 114, floorY - 6];
      seg(foot, hip, true, 10); seg(hip, sh, true, 14); seg(sh, el, true, 9); seg(el, hand, false, 8); headCirc([cx + 112, floorY - 60]);
      [foot, hip, sh, el].forEach((p) => jt(p, true));
    }

    ctx.fillStyle = 'rgba(0, 229, 255, 0.92)'; ctx.font = '700 12px "Segoe UI", sans-serif'; ctx.textAlign = 'center';
    ctx.fillText(`2D BIOMECHANICS  •  ${label}`, cx, h * 0.91);
  }

  global.SoloAnatomy = {
    engine: new SharedAnatomyEngine(),
    render2DSchematic,
    MUSCLE_LIST,
    EXERCISE_CAMERA,
  };
})(window);

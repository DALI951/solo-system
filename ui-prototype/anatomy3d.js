/**
 * Solo Leveling Fitness — High-Resolution Sculpted 3D Anatomy, Athletic Clothing & Multi-View Photo Projection Engine
 *
 * Appearance Modes (`clothMode`):
 *  - 0 ('clothed' — DEFAULT): Sleek dark carbon-weave tactical compression shirt & athletic training shorts,
 *    with luminous Solo Leveling holographic cyan muscle-fibers projecting cleanly through the shirt.
 *  - 1 ('shirtless'): Shirtless athletic torso + dark training shorts (optional user toggle!).
 *  - 2 ('photo'): Real multi-view UV texture projection from the user's captured Front & Back 4-side photos
 *    (showing their actual face, hair, skin & shirt/clothes on the 3D body!) with subtle cyan target overlay!
 */

(function (global) {
  'use strict';

  const MUSCLE_LIST = [
    'chest', 'front_delts', 'biceps', 'triceps', 'forearms',
    'abs', 'obliques', 'traps', 'lats', 'lower_back',
    'glutes', 'quads', 'hamstrings', 'calves'
  ];

  const BONE_NAMES = [
    'pelvis', 'torso', 'head',
    'lShoulder', 'lElbow', 'rShoulder', 'rElbow',
    'lHip', 'lKnee', 'rHip', 'rKnee'
  ];

  const MUSCLE_ANCHORS = {
    chest:       { pos: [-0.092,  0.425,  0.114], norm: [-0.20, 0.0,  0.97] },
    front_delts: { pos: [ 0.214,  0.478,  0.028], norm: [ 0.72, 0.1,  0.68] },
    triceps:     { pos: [ 0.266,  0.345,  0.004], norm: [ 0.96, 0.0,  0.26] },
    abs:         { pos: [-0.034,  0.228,  0.106], norm: [-0.15, 0.0,  0.98] },
    quads:       { pos: [-0.114, -0.235,  0.092], norm: [-0.22, 0.0,  0.97] },
    traps:       { pos: [-0.072,  0.495, -0.106], norm: [-0.25, 0.1, -0.96] },
    lats:        { pos: [ 0.148,  0.355, -0.092], norm: [ 0.55, 0.0, -0.83] },
    glutes:      { pos: [-0.082, -0.032, -0.130], norm: [-0.25, 0.0, -0.96] },
    hamstrings:  { pos: [ 0.106, -0.255, -0.086], norm: [ 0.20, 0.0, -0.98] },
    calves:      { pos: [-0.112, -0.585, -0.068], norm: [-0.20, 0.0, -0.98] }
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
    m[0] = f / aspect;
    m[5] = f;
    m[10] = (far + near) * nf;
    m[11] = -1;
    m[14] = (2 * far * near) * nf;
    return m;
  }

  function mat4LookAt(eye, target, up) {
    let zx = eye[0] - target[0], zy = eye[1] - target[1], zz = eye[2] - target[2];
    let len = Math.hypot(zx, zy, zz) || 1;
    zx /= len; zy /= len; zz /= len;
    let xx = up[1] * zz - up[2] * zy;
    let xy = up[2] * zx - up[0] * zz;
    let xz = up[0] * zy - up[1] * zx;
    len = Math.hypot(xx, xy, xz) || 1;
    xx /= len; xy /= len; xz /= len;
    const yx = zy * xz - zz * xy;
    const yy = zz * xx - zx * xz;
    const yz = zx * xy - zy * xx;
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

  function buildFloorRing() {
    const pos = [], idx = [];
    const segs = 64;
    const bands = [[0.44, 0.456], [0.58, 0.592], [0.24, 0.250]];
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

  function buildPullupBar() {
    const pos = [], idx = [];
    const segs = 12, rad = 0.020, x0 = -0.62, x1 = 0.62, yc = 1.24, zc = 0.02;
    for (let i = 0; i <= segs; i++) {
      const a = (i / segs) * Math.PI * 2;
      pos.push(x0, yc + Math.cos(a) * rad, zc + Math.sin(a) * rad);
      pos.push(x1, yc + Math.cos(a) * rad, zc + Math.sin(a) * rad);
    }
    for (let i = 0; i < segs; i++) {
      const a = i * 2;
      idx.push(a, a + 1, a + 2, a + 1, a + 3, a + 2);
    }
    return { positions: new Float32Array(pos), indices: new Uint16Array(idx) };
  }

  function computeSkinMatrices(bindJoints, exercise, phase) {
    const rot = {};
    BONE_NAMES.forEach((b) => { rot[b] = [0, 0, 0]; });
    let rootT = [0, 0, 0];
    let rootR = [0, 0, 0];
    let activeGlowBoost = {};

    if (exercise === 'idle') {
      const breath = Math.sin(phase * 1.7) * 0.012;
      rot.torso = [-0.015 + breath * 0.5, 0, 0];
      rot.head = [0, Math.sin(phase * 0.6) * 0.05, 0];
      rot.lShoulder = [0, 0, breath * 0.8];
      rot.rShoulder = [0, 0, -breath * 0.8];
    } else if (exercise === 'pushup') {
      const k = 0.5 - 0.5 * Math.cos(phase * 2.3);
      rootT = [0, -0.28 - k * 0.22, -0.05];
      rootR = [1.48 + k * 0.11, 0, 0];
      rot.head = [-0.42, 0, 0];
      rot.lShoulder = [-1.42 + k * 0.68, 0, 0.05 + k * 0.58];
      rot.rShoulder = [-1.42 + k * 0.68, 0, -(0.05 + k * 0.58)];
      rot.lElbow = [-0.10 - k * 1.48, 0, -k * 0.30];
      rot.rElbow = [-0.10 - k * 1.48, 0, k * 0.30];
      activeGlowBoost = {
        chest: 0.55 + k * 0.95,
        triceps: 0.45 + k * 0.88,
        front_delts: 0.42 + k * 0.68,
        abs: 0.35 + k * 0.35
      };
    } else if (exercise === 'squat') {
      const raw = 0.5 - 0.5 * Math.cos(phase * 1.9);
      const k = Math.pow(raw, 0.72);
      rootT = [0, -k * 0.45, -k * 0.15];
      rot.torso = [k * 0.46, 0, 0];
      rot.head = [-k * 0.28, 0, 0];
      rot.lHip = [-k * 1.66, 0, 0.05 + k * 0.16];
      rot.rHip = [-k * 1.66, 0, -(0.05 + k * 0.16)];
      rot.lKnee = [k * 1.88, 0, -k * 0.08];
      rot.rKnee = [k * 1.88, 0, k * 0.08];
      rot.lShoulder = [-k * 1.45, 0, -0.10];
      rot.rShoulder = [-k * 1.45, 0, 0.10];
      activeGlowBoost = {
        quads: 0.55 + k * 0.95,
        glutes: 0.50 + k * 0.90,
        hamstrings: 0.35 + k * 0.55,
        abs: 0.28 + k * 0.32,
        calves: 0.22 + k * 0.28
      };
    } else if (exercise === 'pullup') {
      const k = 0.5 - 0.5 * Math.cos(phase * 1.9);
      rootT = [0, -0.10 + k * 0.42, 0.02];
      rot.torso = [-0.06 - k * 0.10, 0, 0];
      rot.head = [-0.14 + k * 0.10, 0, 0];
      rot.lShoulder = [-2.96 + k * 1.92, 0, 0.05 + k * 0.82];
      rot.rShoulder = [-2.96 + k * 1.92, 0, -(0.05 + k * 0.82)];
      rot.lElbow = [-0.10 - k * 1.92, 0, -k * 0.38];
      rot.rElbow = [-0.10 - k * 1.92, 0, k * 0.38];
      rot.lHip = [-0.10 - k * 0.10, 0, 0];
      rot.rHip = [-0.10 - k * 0.10, 0, 0];
      rot.lKnee = [0.28 + k * 0.26, 0, 0];
      rot.rKnee = [0.28 + k * 0.26, 0, 0];
      activeGlowBoost = {
        lats: 0.55 + k * 0.95,
        biceps: 0.50 + k * 0.85,
        traps: 0.40 + k * 0.72,
        forearms: 0.38 + k * 0.55,
        abs: 0.28 + k * 0.30
      };
    } else if (exercise === 'plank') {
      const pulse = 0.5 + 0.5 * Math.sin(phase * 2.8);
      rootT = [0, -0.34 + pulse * 0.01, -0.05];
      rootR = [1.50, 0, 0];
      rot.head = [-0.28, 0, 0];
      rot.lShoulder = [-1.46, 0, -0.08];
      rot.rShoulder = [-1.46, 0, 0.08];
      rot.lElbow = [-1.52, 0, 0];
      rot.rElbow = [-1.52, 0, 0];
      activeGlowBoost = {
        abs: 0.85 + pulse * 0.55,
        obliques: 0.65 + pulse * 0.45,
        front_delts: 0.42 + pulse * 0.28,
        glutes: 0.45 + pulse * 0.25,
        lower_back: 0.38 + pulse * 0.22
      };
    }

    const parentOf = {
      pelvis: null, torso: 'pelvis', head: 'torso',
      lShoulder: 'torso', lElbow: 'lShoulder',
      rShoulder: 'torso', rElbow: 'rShoulder',
      lHip: 'pelvis', lKnee: 'lHip',
      rHip: 'pelvis', rKnee: 'rHip'
    };

    const pose = {};
    const rootM = mat4FromTRS(rootT[0], rootT[1], rootT[2], rootR[0], rootR[1], rootR[2]);

    for (const name of BONE_NAMES) {
      const pName = parentOf[name];
      const bj = bindJoints[name];
      const r = rot[name];
      if (!pName) {
        const local = mat4FromTRS(bj[0], bj[1], bj[2], r[0], r[1], r[2]);
        pose[name] = mat4Multiply(mat4Create(), rootM, local);
      } else {
        const pbj = bindJoints[pName];
        const local = mat4FromTRS(bj[0] - pbj[0], bj[1] - pbj[1], bj[2] - pbj[2], r[0], r[1], r[2]);
        pose[name] = mat4Multiply(mat4Create(), pose[pName], local);
      }
    }

    const skinFlat = new Float32Array(11 * 16);
    for (let i = 0; i < BONE_NAMES.length; i++) {
      const name = BONE_NAMES[i];
      const bj = bindJoints[name];
      const invBind = mat4FromTRS(-bj[0], -bj[1], -bj[2], 0, 0, 0);
      const sm = mat4Multiply(mat4Create(), pose[name], invBind);
      skinFlat.set(sm, i * 16);
    }

    return { skinFlat, activeGlowBoost };
  }

  // ---- WebGL Shaders (Athletic Compression Shirt + Shorts + Real User Photo UV Projection + Holographic Muscle Glow) ----
  const VS_SCULPT = `
    attribute vec3 aPos;
    attribute vec3 aNorm;
    attribute vec4 aMuscle;
    attribute vec4 aSkin;

    uniform mat4 uViewProj;
    uniform mat4 uBones[11];
    uniform vec4 uMorph;

    varying vec3 vWorldPos;
    varying vec3 vBindPos;
    varying vec3 vBindNorm;
    varying vec3 vNormal;
    varying float vMuscleId;
    varying float vMuscleMask;
    varying float vFiber;

    mat4 getBone(int idx) {
      if (idx == 0) return uBones[0];
      if (idx == 1) return uBones[1];
      if (idx == 2) return uBones[2];
      if (idx == 3) return uBones[3];
      if (idx == 4) return uBones[4];
      if (idx == 5) return uBones[5];
      if (idx == 6) return uBones[6];
      if (idx == 7) return uBones[7];
      if (idx == 8) return uBones[8];
      if (idx == 9) return uBones[9];
      return uBones[10];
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
      vBindNorm = normalize(aNorm);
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
    varying vec3 vBindNorm;
    varying vec3 vNormal;
    varying float vMuscleId;
    varying float vMuscleMask;
    varying float vFiber;

    uniform vec3 uCamPos;
    uniform float uTime;
    uniform float uHoveredId;
    uniform float uSelectedId;
    uniform vec3 uRimTint;
    uniform vec3 uMuscleColors[15];
    uniform float uMuscleGlow[15];
    // 0 = clothed (athletic compression shirt + shorts), 1 = shirtless (shorts only), 2 = user photo texture projection
    uniform float uClothMode;
    uniform float uHasFrontTex;
    uniform float uHasBackTex;
    uniform sampler2D uFrontTex;
    uniform sampler2D uBackTex;

    vec3 getMColor(int id) {
      if (id == 1) return uMuscleColors[1];
      if (id == 2) return uMuscleColors[2];
      if (id == 3) return uMuscleColors[3];
      if (id == 4) return uMuscleColors[4];
      if (id == 5) return uMuscleColors[5];
      if (id == 6) return uMuscleColors[6];
      if (id == 7) return uMuscleColors[7];
      if (id == 8) return uMuscleColors[8];
      if (id == 9) return uMuscleColors[9];
      if (id == 10) return uMuscleColors[10];
      if (id == 11) return uMuscleColors[11];
      if (id == 12) return uMuscleColors[12];
      if (id == 13) return uMuscleColors[13];
      if (id == 14) return uMuscleColors[14];
      return uMuscleColors[0];
    }

    float getMGlow(int id) {
      if (id == 1) return uMuscleGlow[1];
      if (id == 2) return uMuscleGlow[2];
      if (id == 3) return uMuscleGlow[3];
      if (id == 4) return uMuscleGlow[4];
      if (id == 5) return uMuscleGlow[5];
      if (id == 6) return uMuscleGlow[6];
      if (id == 7) return uMuscleGlow[7];
      if (id == 8) return uMuscleGlow[8];
      if (id == 9) return uMuscleGlow[9];
      if (id == 10) return uMuscleGlow[10];
      if (id == 11) return uMuscleGlow[11];
      if (id == 12) return uMuscleGlow[12];
      if (id == 13) return uMuscleGlow[13];
      if (id == 14) return uMuscleGlow[14];
      return 0.0;
    }

    void main() {
      vec3 N = normalize(vNormal);
      vec3 V = normalize(uCamPos - vWorldPos);

      vec3 Lkey  = normalize(vec3( 1.2,  1.9,  1.8));
      vec3 Lfill = normalize(vec3(-1.4,  0.4,  0.8));
      vec3 Lback = normalize(vec3(-0.3,  1.2, -1.8));

      float key  = max(dot(N, Lkey), 0.0);
      float fill = max(dot(N, Lfill), 0.0);
      float back = max(dot(N, Lback), 0.0);
      vec3 H = normalize(Lkey + V);
      float spec = pow(max(dot(N, H), 0.0), 32.0);
      float fresnel = pow(1.0 - max(dot(N, V), 0.0), 2.5);

      // Anatomical garment zone masks (in bind space so clothing moves seamlessly with joints!)
      float bpX = abs(vBindPos.x);
      float bpY = vBindPos.y;
      float bpZ = vBindPos.z;

      // Athletic crew-neck compression shirt: torso + upper shoulders + short sleeves to mid-bicep
      float collarLine = 0.562 - (bpZ > 0.0 ? 0.048 * exp(-pow(bpX / 0.075, 2.0)) : 0.012);
      float inTorsoTee = step(0.055, bpY) * step(bpY, collarLine) * step(bpX, 0.235);
      float inSleeve = step(0.325, bpY) * step(bpY, 0.545) * step(0.18, bpX) * step(bpX, 0.30);
      float isShirt = clamp(inTorsoTee + inSleeve, 0.0, 1.0);

      // Subtle athletic seam piping along shirt hem, sleeve cuffs & collar
      float collarEdge = exp(-pow((bpY - collarLine) / 0.008, 2.0)) * step(bpX, 0.13);
      float hemEdge = exp(-pow((bpY - 0.058) / 0.007, 2.0)) * step(bpX, 0.18);
      float sleeveEdge = exp(-pow((bpY - 0.328) / 0.007, 2.0)) * step(0.19, bpX);
      float shirtSeam = clamp(collarEdge + hemEdge + sleeveEdge, 0.0, 1.0);

      // Athletic training shorts: waist down to mid-thigh (ALWAYS clothed below waist!)
      float isShorts = step(-0.235, bpY) * step(bpY, 0.056) * step(bpX, 0.22);
      float shortsHem = exp(-pow((bpY + 0.232) / 0.007, 2.0)) * step(bpX, 0.21);
      float waistBand = exp(-pow((bpY - 0.048) / 0.012, 2.0)) * step(bpX, 0.18);

      // Micro-fabric compression weave pattern
      float weave = 0.94 + 0.06 * sin(bpX * 260.0) * sin(bpY * 260.0);

      // Base surface albedo
      vec3 skinBase = vec3(0.095, 0.135, 0.205);
      vec3 shirtBase = vec3(0.045, 0.070, 0.120) * weave;
      vec3 shortsBase = vec3(0.036, 0.056, 0.098) * weave;

      vec3 surfaceCol = skinBase;
      if (isShorts > 0.5) {
        surfaceCol = shortsBase;
      }
      if (uClothMode < 0.5 && isShirt > 0.5) {
        surfaceCol = shirtBase;
      }

      // Compute lit base surface
      float lighting = 0.36 + 0.85 * key + 0.28 * fill + 0.26 * back;
      vec3 baseLit = surfaceCol * lighting + vec3(0.14, 0.24, 0.38) * spec * (isShirt > 0.5 && uClothMode < 0.5 ? 0.22 : 0.48);

      // Subtle tactical Solo Leveling cyan seam trims on compression shirt & shorts
      if (uClothMode < 0.5) {
        baseLit += vec3(0.0, 0.72, 0.95) * shirtSeam * 0.28;
      }
      baseLit += vec3(0.0, 0.65, 0.90) * (shortsHem * 0.22 + waistBand * 0.26);

      // Mode 2: REAL USER PHOTO PROJECTION (Projects captured Front & Back photos onto the 3D body!)
      if (uClothMode > 1.5 && (uHasFrontTex > 0.5 || uHasBackTex > 0.5)) {
        // Orthographic body-space UV mapping centered on human proportions (-0.36..+0.36, -0.90..+0.90)
        vec2 uvF = vec2(0.5 + vBindPos.x / 0.74, 0.5 - vBindPos.y / 1.82);
        vec2 uvB = vec2(0.5 - vBindPos.x / 0.74, 0.5 - vBindPos.y / 1.82);
        uvF = clamp(uvF, 0.02, 0.98);
        uvB = clamp(uvB, 0.02, 0.98);

        vec3 frontSample = uHasFrontTex > 0.5 ? texture2D(uFrontTex, uvF).rgb : baseLit;
        vec3 backSample  = uHasBackTex > 0.5 ? texture2D(uBackTex, uvB).rgb : frontSample;
        float frontWeight = smoothstep(-0.22, 0.22, vBindNorm.z);
        vec3 photoRgb = mix(backSample, frontSample, frontWeight);
        // Relight subtly with 3D shading so the photo wraps organically around the sculpted 3D volume
        baseLit = photoRgb * (0.68 + 0.44 * key + 0.16 * fill);
      }

      // Holographic rim & target muscle illumination
      float scanWave = smoothstep(0.95, 1.0, sin(vWorldPos.y * 4.2 - uTime * 1.9));
      vec3 holoRim = uRimTint * (fresnel * 0.52 + scanWave * 0.07);

      int mid = int(vMuscleId + 0.5);
      float glow = getMGlow(mid);
      vec3 mCol = getMColor(mid);

      float fibers = 0.80 + 0.20 * sin(vFiber * 7.5);
      float activeMask = smoothstep(0.20, 0.74, vMuscleMask);
      float pulse = glow > 0.75 ? (0.90 + 0.12 * sin(uTime * 3.2 - vWorldPos.y * 6.0)) : 1.0;

      // In Clothed or Photo mode, muscle highlights project as crisp translucent holographic X-ray fibers OVER clothing!
      float blendFactor = (uClothMode > 1.5) ? 0.58 : ((uClothMode < 0.5 && isShirt > 0.5) ? 0.74 : 0.88);
      vec3 muscleShaded = mCol * (0.26 + 0.82 * key + 0.24 * fill + 0.22 * back) * fibers * pulse
                        + mCol * fresnel * 0.52 * glow
                        + vec3(0.72, 0.95, 1.0) * spec * 0.34 * glow;

      vec3 col = mix(baseLit, muscleShaded, clamp(activeMask * glow * blendFactor, 0.0, 0.90)) + holoRim;

      // Crisp thin holographic contour edge around targeted muscles
      float borderGlow = smoothstep(0.16, 0.28, vMuscleMask) * (1.0 - smoothstep(0.34, 0.55, vMuscleMask));
      col += mCol * borderGlow * glow * 0.26;

      bool isFocus = (uHoveredId > 0.5 && abs(vMuscleId - uHoveredId) < 0.4) ||
                     (uSelectedId > 0.5 && abs(vMuscleId - uSelectedId) < 0.4);
      if (isFocus && activeMask > 0.2) {
        col += vec3(0.45, 0.92, 1.0) * (0.24 + fresnel * 0.50) * activeMask;
      }

      gl_FragColor = vec4(col, 1.0);
    }
  `;

  const FS_PICK = `
    precision mediump float;
    varying float vMuscleId;
    varying float vMuscleMask;
    void main() {
      float id = vMuscleMask > 0.25 ? vMuscleId : 0.0;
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
      float dash = smoothstep(-0.15, 0.30, sin(ang * 16.0 + uTime * 0.9));
      gl_FragColor = vec4(uColor * (0.35 + 0.65 * dash), 0.50);
    }
  `;

  class SharedAnatomyEngine {
    constructor() {
      this.canvas = document.createElement('canvas');
      this.canvas.width = 560;
      this.canvas.height = 820;
      const gl = this.canvas.getContext('webgl', {
        alpha: true,
        antialias: true,
        preserveDrawingBuffer: true,
        premultipliedAlpha: false
      });
      this.gl = gl;
      this.supported = !!gl && !!global.SOLO_SCULPTED_HUMAN;
      if (!this.supported) return;

      this.meshData = global.SOLO_SCULPTED_HUMAN;
      this.progSculpt = this._createProgram(VS_SCULPT, FS_SCULPT);
      this.progPick = this._createProgram(VS_SCULPT, FS_PICK);
      this.progProp = this._createProgram(VS_PROP, FS_RING);

      this._uploadSculptedHuman();
      this.ringGpu = this._uploadProp(buildFloorRing());
      this.barGpu = this._uploadProp(buildPullupBar());

      // Placeholder 1x1 dark textures for Front & Back photo UV slots
      this.frontTex = this._makeEmptyTex();
      this.backTex = this._makeEmptyTex();
      this.hasFrontTex = false;
      this.hasBackTex = false;
      this._loadedFrontUrl = '';
      this._loadedBackUrl = '';
    }

    _makeEmptyTex() {
      const gl = this.gl;
      const t = gl.createTexture();
      gl.bindTexture(gl.TEXTURE_2D, t);
      gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, 1, 1, 0, gl.RGBA, gl.UNSIGNED_BYTE, new Uint8Array([16, 26, 44, 255]));
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
      return t;
    }

    /**
     * Loads real Front / Back user photos into WebGL textures AND runs real pixel
     * silhouette analysis to estimate shoulder/waist proportions!
     */
    setPhotoTexture(side, dataUrl, onAnalyzed) {
      if (!this.supported || !dataUrl) return;
      if (side === 'front' && dataUrl === this._loadedFrontUrl) return;
      if (side === 'back' && dataUrl === this._loadedBackUrl) return;

      const img = new Image();
      img.onload = () => {
        // Draw into a clean power-of-two 512x512 canvas centered on detected person silhouette
        const off = document.createElement('canvas');
        off.width = 512;
        off.height = 512;
        const ctx = off.getContext('2d');
        ctx.fillStyle = '#0a1220';
        ctx.fillRect(0, 0, 512, 512);

        // Aspect-fit person photo cleanly vertically
        const scale = Math.min(512 / img.width, 512 / img.height);
        const dw = img.width * scale;
        const dh = img.height * scale;
        ctx.drawImage(img, (512 - dw) * 0.5, (512 - dh) * 0.5, dw, dh);

        // Upload to GPU texture
        const gl = this.gl;
        const targetTex = side === 'back' ? this.backTex : this.frontTex;
        gl.bindTexture(gl.TEXTURE_2D, targetTex);
        gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, off);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);

        if (side === 'back') {
          this.hasBackTex = true;
          this._loadedBackUrl = dataUrl;
        } else {
          this.hasFrontTex = true;
          this._loadedFrontUrl = dataUrl;
          // Real silhouette width extraction (compares foreground vs corner background color)
          if (onAnalyzed) {
            const est = this._extractProportionsFromCanvas(ctx, 512, 512);
            onAnalyzed(est);
          }
        }
      };
      img.src = dataUrl;
    }

    _extractProportionsFromCanvas(ctx, w, h) {
      try {
        const data = ctx.getImageData(0, 0, w, h).data;
        // Sample background color from top corners
        const px = (x, y) => {
          const i = (y * w + x) * 4;
          return [data[i], data[i + 1], data[i + 2]];
        };
        const bgL = px(12, 12), bgR = px(w - 13, 12);
        const bg = [(bgL[0] + bgR[0]) * 0.5, (bgL[1] + bgR[1]) * 0.5, (bgL[2] + bgR[2]) * 0.5];

        function rowWidthRatio(yFrac) {
          const y = Math.floor(h * yFrac);
          let left = w, right = 0;
          for (let x = 20; x < w - 20; x += 2) {
            const c = px(x, y);
            const diff = Math.abs(c[0] - bg[0]) + Math.abs(c[1] - bg[1]) + Math.abs(c[2] - bg[2]);
            if (diff > 52) {
              if (x < left) left = x;
              if (x > right) right = x;
            }
          }
          return right > left ? (right - left) / w : 0.35;
        }

        const shW = rowWidthRatio(0.26);
        const waistW = rowWidthRatio(0.45);
        const ratio = waistW > 0.05 ? shW / waistW : 1.25;
        // Convert measured silhouette ratio into safe realistic anatomical morph targets
        const shoulderScale = Math.max(0.90, Math.min(1.18, 0.88 + shW * 0.45));
        const waistScale = Math.max(0.86, Math.min(1.18, 1.15 - (ratio - 1.0) * 0.32));
        return { shoulderScale, waistScale };
      } catch (_) {
        return { shoulderScale: 1.02, waistScale: 0.98 };
      }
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
        uViewProj: gl.getUniformLocation(prog, 'uViewProj'),
        uModel: gl.getUniformLocation(prog, 'uModel'),
        uBones: gl.getUniformLocation(prog, 'uBones[0]'),
        uMorph: gl.getUniformLocation(prog, 'uMorph'),
        uCamPos: gl.getUniformLocation(prog, 'uCamPos'),
        uTime: gl.getUniformLocation(prog, 'uTime'),
        uHoveredId: gl.getUniformLocation(prog, 'uHoveredId'),
        uSelectedId: gl.getUniformLocation(prog, 'uSelectedId'),
        uRimTint: gl.getUniformLocation(prog, 'uRimTint'),
        uMuscleColors: gl.getUniformLocation(prog, 'uMuscleColors[0]'),
        uMuscleGlow: gl.getUniformLocation(prog, 'uMuscleGlow[0]'),
        uClothMode: gl.getUniformLocation(prog, 'uClothMode'),
        uHasFrontTex: gl.getUniformLocation(prog, 'uHasFrontTex'),
        uHasBackTex: gl.getUniformLocation(prog, 'uHasBackTex'),
        uFrontTex: gl.getUniformLocation(prog, 'uFrontTex'),
        uBackTex: gl.getUniformLocation(prog, 'uBackTex'),
        uColor: gl.getUniformLocation(prog, 'uColor')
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
        vboPos: mkVbo(posF32),
        vboNorm: mkVbo(normF32),
        vboMuscle: mkVbo(musF32),
        vboSkin: mkVbo(skF32),
        ibo,
        count: idxU16.length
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
      const pitch = opts.pitch != null ? opts.pitch : 0.06;
      const dist = opts.distance || 2.85;
      const targetY = opts.targetY != null ? opts.targetY : 0.02;
      const camX = Math.sin(yaw) * Math.cos(pitch) * dist;
      const camY = targetY + Math.sin(pitch) * dist;
      const camZ = Math.cos(yaw) * Math.cos(pitch) * dist;
      const view = mat4LookAt([camX, camY, camZ], [0, targetY, 0], [0, 1, 0]);
      const proj = mat4Perspective(38 * Math.PI / 180, aspect, 0.1, 20.0);
      const viewProj = mat4Multiply(mat4Create(), proj, view);
      return { camPos: [camX, camY, camZ], viewProj };
    }

    _buildMuscleUniforms(opts, activeBoost) {
      const colors = new Float32Array(15 * 3);
      const glows = new Float32Array(15);
      const mode = opts.mode || 'targets';
      const primary = opts.primaryMuscles || ['chest', 'front_delts', 'triceps', 'abs'];
      const secondary = opts.secondaryMuscles || ['obliques', 'forearms'];
      const completed = opts.completedMuscles || [];

      for (let i = 0; i < MUSCLE_LIST.length; i++) {
        const m = MUSCLE_LIST[i];
        const id = i + 1;
        let col = [0.08, 0.14, 0.24];
        let g = 0.0;

        if (opts.exercise && opts.exercise !== 'idle') {
          const b = activeBoost[m] || 0;
          if (b > 0.05) {
            col = opts.prMode ? [0.68, 0.34, 1.0] : [0.0, 0.86, 1.0];
            g = Math.min(1.0, 0.35 + b * 0.65);
          }
        } else if (mode === 'recovery') {
          const rec = (opts.recoveryMap && opts.recoveryMap[m] != null) ? opts.recoveryMap[m] : 95;
          if (rec < 55) { col = [0.98, 0.22, 0.38]; g = 0.90; }
          else if (rec < 85) { col = [0.98, 0.64, 0.10]; g = 0.62; }
          else { col = [0.06, 0.78, 0.60]; g = 0.36; }
        } else {
          if (completed.includes(m)) { col = [0.66, 0.34, 1.0]; g = 0.92; }
          else if (primary.includes(m)) { col = [0.0, 0.88, 1.0]; g = 0.92; }
          else if (secondary.includes(m)) { col = [0.20, 0.50, 1.0]; g = 0.48; }
        }

        colors[id * 3] = col[0];
        colors[id * 3 + 1] = col[1];
        colors[id * 3 + 2] = col[2];
        glows[id] = g;
      }
      return { colors, glows };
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

    renderToCanvas(targetCanvas, opts) {
      if (!this.supported || !targetCanvas) return;
      const gl = this.gl;
      const w = Math.max(120, Math.min(720, targetCanvas.width));
      const h = Math.max(160, Math.min(1080, targetCanvas.height));
      if (this.canvas.width !== w || this.canvas.height !== h) {
        this.canvas.width = w;
        this.canvas.height = h;
      }

      const morph = opts.morph || { shoulderScale: 1.0, waistScale: 1.0, limbThickness: 1.0, heightScale: 1.0 };
      const exercise = opts.exercise || 'idle';
      const time = opts.time || 0;
      const phase = opts.phase != null ? opts.phase : time;
      const { skinFlat, activeGlowBoost } = computeSkinMatrices(this.meshData.bindJoints, exercise, phase);
      const { camPos, viewProj } = this._getCamera(w / h, opts);
      const { colors, glows } = this._buildMuscleUniforms(opts, activeGlowBoost);

      gl.viewport(0, 0, w, h);
      gl.clearColor(0, 0, 0, 0);
      gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);
      gl.enable(gl.DEPTH_TEST);
      gl.enable(gl.BLEND);
      gl.blendFunc(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA);

      if (opts.showRing !== false) {
        const ringY = (exercise === 'pushup' || exercise === 'plank') ? -0.58 : -0.90 * (morph.heightScale || 1.0);
        gl.useProgram(this.progProp.prog);
        gl.uniformMatrix4fv(this.progProp.uViewProj, false, viewProj);
        gl.uniformMatrix4fv(this.progProp.uModel, false, mat4FromTRS(0, ringY, 0, 0, 0, 0));
        gl.uniform3fv(this.progProp.uColor, opts.mode === 'recovery' ? [0.95, 0.42, 0.30] : [0.0, 0.85, 1.0]);
        gl.uniform1f(this.progProp.uTime, time);
        gl.bindBuffer(gl.ARRAY_BUFFER, this.ringGpu.vbo);
        gl.enableVertexAttribArray(this.progProp.aPos);
        gl.vertexAttribPointer(this.progProp.aPos, 3, gl.FLOAT, false, 0, 0);
        gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, this.ringGpu.ibo);
        gl.drawElements(gl.TRIANGLES, this.ringGpu.count, gl.UNSIGNED_SHORT, 0);
      }

      if (exercise === 'pullup') {
        gl.useProgram(this.progProp.prog);
        gl.uniformMatrix4fv(this.progProp.uViewProj, false, viewProj);
        gl.uniformMatrix4fv(this.progProp.uModel, false, mat4Create());
        gl.uniform3fv(this.progProp.uColor, [0.0, 0.90, 1.0]);
        gl.uniform1f(this.progProp.uTime, time);
        gl.bindBuffer(gl.ARRAY_BUFFER, this.barGpu.vbo);
        gl.enableVertexAttribArray(this.progProp.aPos);
        gl.vertexAttribPointer(this.progProp.aPos, 3, gl.FLOAT, false, 0, 0);
        gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, this.barGpu.ibo);
        gl.drawElements(gl.TRIANGLES, this.barGpu.count, gl.UNSIGNED_SHORT, 0);
      }

      const p = this.progSculpt;
      gl.useProgram(p.prog);
      gl.uniformMatrix4fv(p.uViewProj, false, viewProj);
      gl.uniformMatrix4fv(p.uBones, false, skinFlat);
      gl.uniform4f(p.uMorph, morph.shoulderScale || 1.0, morph.waistScale || 1.0, morph.limbThickness || 1.0, morph.heightScale || 1.0);
      gl.uniform3fv(p.uCamPos, camPos);
      gl.uniform1f(p.uTime, time);
      gl.uniform1f(p.uHoveredId, opts.hoveredMuscle ? (MUSCLE_LIST.indexOf(opts.hoveredMuscle) + 1) : 0);
      gl.uniform1f(p.uSelectedId, opts.selectedMuscle ? (MUSCLE_LIST.indexOf(opts.selectedMuscle) + 1) : 0);
      gl.uniform3fv(p.uRimTint, opts.prMode ? [0.72, 0.42, 1.0] : (opts.mode === 'recovery' ? [0.45, 0.72, 0.95] : [0.0, 0.86, 1.0]));
      gl.uniform3fv(p.uMuscleColors, colors);
      gl.uniform1fv(p.uMuscleGlow, glows);

      // Cloth Mode: 0 = Clothed Compression Shirt + Shorts (Default), 1 = Shirtless + Shorts, 2 = My Photo Texture 3D
      const cm = opts.clothMode === 'photo' ? 2.0 : (opts.clothMode === 'shirtless' ? 1.0 : 0.0);
      gl.uniform1f(p.uClothMode, cm);
      gl.uniform1f(p.uHasFrontTex, this.hasFrontTex ? 1.0 : 0.0);
      gl.uniform1f(p.uHasBackTex, this.hasBackTex ? 1.0 : 0.0);

      gl.activeTexture(gl.TEXTURE0);
      gl.bindTexture(gl.TEXTURE_2D, this.frontTex);
      gl.uniform1i(p.uFrontTex, 0);

      gl.activeTexture(gl.TEXTURE1);
      gl.bindTexture(gl.TEXTURE_2D, this.backTex);
      gl.uniform1i(p.uBackTex, 1);

      this._bindSculptAttribs(p);
      gl.drawElements(gl.TRIANGLES, this.humanGpu.count, gl.UNSIGNED_SHORT, 0);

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
        this.canvas.width = w;
        this.canvas.height = h;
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

  function render2DSchematic(canvas, exercise, phase) {
    const ctx = canvas.getContext('2d');
    const w = canvas.width, h = canvas.height;
    ctx.clearRect(0, 0, w, h);

    ctx.strokeStyle = 'rgba(0, 229, 255, 0.06)';
    ctx.lineWidth = 1;
    for (let x = 0; x < w; x += 28) { ctx.beginPath(); ctx.moveTo(x, 0); ctx.lineTo(x, h); ctx.stroke(); }
    for (let y = 0; y < h; y += 28) { ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(w, y); ctx.stroke(); }

    const cx = w * 0.5, floorY = h * 0.78;
    const k = 0.5 - 0.5 * Math.cos(phase * 2.2);
    ctx.strokeStyle = 'rgba(0, 229, 255, 0.35)';
    ctx.lineWidth = 2;
    ctx.beginPath(); ctx.moveTo(w * 0.14, floorY); ctx.lineTo(w * 0.86, floorY); ctx.stroke();

    function drawSegment(p1, p2, active, width) {
      ctx.save(); ctx.lineCap = 'round';
      if (active) { ctx.shadowColor = '#00E5FF'; ctx.shadowBlur = 16; ctx.strokeStyle = '#00E5FF'; }
      else { ctx.strokeStyle = 'rgba(148, 195, 235, 0.50)'; }
      ctx.lineWidth = width || 9;
      ctx.beginPath(); ctx.moveTo(p1[0], p1[1]); ctx.lineTo(p2[0], p2[1]); ctx.stroke();
      ctx.restore();
    }
    function drawJoint(p, active) {
      ctx.save(); ctx.fillStyle = active ? '#7CF7FF' : '#0B162B'; ctx.strokeStyle = '#00E5FF'; ctx.lineWidth = 2;
      ctx.beginPath(); ctx.arc(p[0], p[1], active ? 5.5 : 4.2, 0, Math.PI * 2); ctx.fill(); ctx.stroke(); ctx.restore();
    }

    let phaseLabel = k < 0.15 ? 'TOP LOCKOUT' : k > 0.85 ? 'PEAK TENSION' : (Math.sin(phase * 2.2) > 0 ? 'ECCENTRIC' : 'CONCENTRIC');
    if (exercise === 'pushup') {
      const drop = k * 54;
      const foot = [cx - 115, floorY - 4], hip = [cx - 20, floorY - 62 + drop * 0.65], sh = [cx + 76, floorY - 94 + drop], head = [cx + 114, floorY - 102 + drop], hand = [cx + 80, floorY - 4], elbow = [cx + 58 - k * 14, floorY - 48 + drop * 0.55];
      drawSegment(foot, hip, false, 10); drawSegment(hip, sh, true, 14); drawSegment(sh, elbow, true, 10); drawSegment(elbow, hand, true, 8);
      ctx.strokeStyle = '#00E5FF'; ctx.lineWidth = 2.5; ctx.fillStyle = 'rgba(0,229,255,0.12)';
      ctx.beginPath(); ctx.arc(head[0], head[1], 16, 0, Math.PI * 2); ctx.fill(); ctx.stroke();
      [foot, hip, sh, elbow, hand].forEach((p, i) => drawJoint(p, i >= 2));
    } else if (exercise === 'squat') {
      const foot = [cx + 4, floorY - 4], knee = [cx + 22 + k * 28, floorY - 78 + k * 8], hip = [cx - 12 - k * 54, floorY - 148 + k * 66], sh = [cx - 4 - k * 18, floorY - 238 + k * 76], head = [cx + 2 - k * 12, floorY - 266 + k * 76], hand = [cx + 26 + k * 72, floorY - 165 + k * 20];
      drawSegment(foot, knee, true, 10); drawSegment(knee, hip, true, 14); drawSegment(hip, sh, true, 14); drawSegment(sh, hand, false, 8);
      ctx.strokeStyle = '#00E5FF'; ctx.lineWidth = 2.5; ctx.fillStyle = 'rgba(0,229,255,0.12)';
      ctx.beginPath(); ctx.arc(head[0], head[1], 16, 0, Math.PI * 2); ctx.fill(); ctx.stroke();
      [foot, knee, hip, sh, hand].forEach((p, i) => drawJoint(p, i <= 2));
    } else if (exercise === 'pullup') {
      const barY = h * 0.22;
      ctx.strokeStyle = '#00E5FF'; ctx.lineWidth = 4;
      ctx.beginPath(); ctx.moveTo(cx - 88, barY); ctx.lineTo(cx + 88, barY); ctx.stroke();
      const rise = k * 78, shY = barY + 112 - rise;
      const lHand = [cx - 50, barY], rHand = [cx + 50, barY], lSh = [cx - 32, shY], rSh = [cx + 32, shY], lEl = [cx - 46 - k * 24, (barY + shY) * 0.5 + k * 20], rEl = [cx + 46 + k * 24, (barY + shY) * 0.5 + k * 20], hip = [cx, shY + 86], footL = [cx - 14, shY + 172], footR = [cx + 14, shY + 172];
      drawSegment(lHand, lEl, true, 8); drawSegment(lEl, lSh, true, 10); drawSegment(rHand, rEl, true, 8); drawSegment(rEl, rSh, true, 10); drawSegment(lSh, rSh, true, 12); drawSegment([cx, shY], hip, true, 16); drawSegment(hip, footL, false, 9); drawSegment(hip, footR, false, 9);
      ctx.strokeStyle = '#00E5FF'; ctx.lineWidth = 2.5; ctx.fillStyle = 'rgba(0,229,255,0.12)';
      ctx.beginPath(); ctx.arc(cx, shY - 26, 15, 0, Math.PI * 2); ctx.fill(); ctx.stroke();
      [lHand, rHand, lEl, rEl, lSh, rSh].forEach((p) => drawJoint(p, true));
    } else {
      phaseLabel = 'ISOMETRIC CORE LOCK';
      const foot = [cx - 118, floorY - 4], hip = [cx - 12, floorY - 46], sh = [cx + 76, floorY - 56], elbow = [cx + 74, floorY - 6], hand = [cx + 114, floorY - 6], head = [cx + 112, floorY - 60];
      drawSegment(foot, hip, true, 10); drawSegment(hip, sh, true, 14); drawSegment(sh, elbow, true, 9); drawSegment(elbow, hand, false, 8);
      ctx.strokeStyle = '#00E5FF'; ctx.lineWidth = 2.5; ctx.fillStyle = 'rgba(0,229,255,0.12)';
      ctx.beginPath(); ctx.arc(head[0], head[1], 15, 0, Math.PI * 2); ctx.fill(); ctx.stroke();
      [foot, hip, sh, elbow].forEach((p) => drawJoint(p, true));
    }
    ctx.fillStyle = 'rgba(0, 229, 255, 0.9)'; ctx.font = '600 12px "Segoe UI", sans-serif'; ctx.textAlign = 'center';
    ctx.fillText(`2D SCHEMATIC  •  ${phaseLabel}`, cx, h * 0.90);
  }

  global.SoloAnatomy = {
    engine: new SharedAnatomyEngine(),
    render2DSchematic,
    MUSCLE_LIST
  };
})(window);

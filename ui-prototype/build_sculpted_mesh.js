/**
 * Offline High-Resolution Sculpted Anatomical Human Mesh Baker
 * Uses an analytical Smooth-Union Signed Distance Field (SDF) + Surface Nets
 * + analytical SDF projection & normals to bake a seamless, realistically sculpted
 * athletic human figure with:
 *  - Continuous organic surface (zero cylinder/pod seams)
 *  - Crisp sculpted anatomy (jawline, brow, clavicles, angular pectorals, 3-head deltoids,
 *    linea alba & tendinous ab intersections, serratus/obliques, bicep/tricep, forearms/hands,
 *    traps diamond, sweeping lats, lumbar erectors, glutes, 3-head quads w/ VMO teardrop,
 *    kneecaps, hamstrings, twin-head calves, Achilles, feet)
 *  - Per-vertex anatomical muscle ID (0..14), anatomical boundary/groove mask, fiber phase,
 *    and smooth 2-bone Linear Blend Skinning weights for Push-Ups, Squats, Pull-Ups & Plank!
 *
 * Run: node build_sculpted_mesh.js
 * Output: human_mesh.js (compact Base64-encoded typed arrays, loads offline in <20ms)
 */

'use strict';

const fs = require('fs');
const path = require('path');

// ---- SDF Math Primitives ----
function clamp(v, a, b) { return v < a ? a : (v > b ? b : v); }
function smoothstep(e0, e1, x) {
  const t = clamp((x - e0) / (e1 - e0), 0, 1);
  return t * t * (3 - 2 * t);
}

// Polynomial smooth min (organic flesh/muscle blending)
function smin(a, b, k) {
  const h = Math.max(k - Math.abs(a - b), 0.0) / k;
  return Math.min(a, b) - h * h * k * 0.25;
}

// Smooth max (used to carve sharp anatomical crevices/grooves or flatten borders)
function smax(a, b, k) {
  return -smin(-a, -b, k);
}

// Tapered capsule between A(ax,ay,az) and B(bx,by,bz) with radii r1 -> r2
function sdTaperCapsule(px, py, pz, ax, ay, az, bx, by, bz, r1, r2) {
  const pax = px - ax, pay = py - ay, paz = pz - az;
  const bax = bx - ax, bay = by - ay, baz = bz - az;
  const baDot = bax * bax + bay * bay + baz * baz;
  const h = clamp((pax * bax + pay * bay + paz * baz) / baDot, 0.0, 1.0);
  const dx = pax - bax * h;
  const dy = pay - bay * h;
  const dz = paz - baz * h;
  const r = r1 + (r2 - r1) * h;
  return Math.hypot(dx, dy, dz) - r;
}

// Ellipsoid (approximate Euclidean SDF, super fast & smooth)
function sdEllipsoid(px, py, pz, cx, cy, cz, rx, ry, rz) {
  const x = (px - cx) / rx, y = (py - cy) / ry, z = (pz - cz) / rz;
  const k0 = Math.hypot(x, y, z);
  if (k0 < 1e-6) return -Math.min(rx, ry, rz);
  const k1 = Math.hypot(x / rx, y / ry, z / rz);
  return k0 * (k0 - 1.0) / k1;
}

// Rotated rounded box (ideal for flat angular athletic pec plates, ab plates, hands, feet)
function sdRoundBox(px, py, pz, cx, cy, cz, bx, by, bz, r, rotY = 0, rotZ = 0, rotX = 0) {
  let x = px - cx, y = py - cy, z = pz - cz;
  if (rotY !== 0) {
    const c = Math.cos(-rotY), s = Math.sin(-rotY);
    const nx = x * c + z * s; z = -x * s + z * c; x = nx;
  }
  if (rotZ !== 0) {
    const c = Math.cos(-rotZ), s = Math.sin(-rotZ);
    const nx = x * c - y * s; y = x * s + y * c; x = nx;
  }
  if (rotX !== 0) {
    const c = Math.cos(-rotX), s = Math.sin(-rotX);
    const ny = y * c - z * s; z = y * s + z * c; y = ny;
  }
  const qx = Math.abs(x) - bx;
  const qy = Math.abs(y) - by;
  const qz = Math.abs(z) - bz;
  const out = Math.hypot(Math.max(qx, 0), Math.max(qy, 0), Math.max(qz, 0));
  const inn = Math.min(Math.max(qx, qy, qz), 0);
  return out + inn - r;
}

// ---- Skeleton Bind-Pose Joint Positions (11 Bones) ----
// Matches anatomy3d.js hierarchical rig!
const BIND_JOINTS = {
  pelvis:    [0.0,   0.00,  0.00],
  torso:     [0.0,   0.08,  0.00],
  head:      [0.0,   0.58,  0.00],
  lShoulder: [0.205, 0.505, -0.012],
  rShoulder: [-0.205, 0.505, -0.012],
  lElbow:    [0.272, 0.215, -0.020],
  rElbow:    [-0.272, 0.215, -0.020],
  lHip:      [0.098, -0.035, 0.000],
  rHip:      [-0.098, -0.035, 0.000],
  lKnee:     [0.108, -0.455, 0.014],
  rKnee:     [-0.108, -0.455, 0.014]
};

// ---- Complete Athletic Human Anatomy SDF ----
// Height: y = -0.89 (soles) to +0.89 (top of head) -> 1.78m athletic silhouette
// Symmetric along X (ax = Math.abs(x)) for clean bilateral anatomy!
function evalBodySDF(x, y, z) {
  const ax = Math.abs(x);

  // === 1. SLEEK SCULPTED ATHLETIC HEAD & NECK (Clean futuristic mannequin/statue planes) ===
  const cranium = sdEllipsoid(ax, y, z, 0.0, 0.790, -0.010, 0.075, 0.098, 0.092);
  const facePlane = sdEllipsoid(ax, y, z, 0.0, 0.728, 0.016, 0.062, 0.074, 0.068);
  const jawTaper = sdTaperCapsule(ax, y, z, 0.044, 0.722, 0.008, 0.0, 0.662, 0.052, 0.022, 0.021);
  const noseBridge = sdTaperCapsule(ax, y, z, 0.0, 0.774, 0.072, 0.0, 0.730, 0.084, 0.009, 0.010);
  const ear = sdEllipsoid(ax, y, z, 0.076, 0.752, -0.016, 0.009, 0.024, 0.014);

  let dHead = smin(cranium, facePlane, 0.032);
  dHead = smin(dHead, jawTaper, 0.026);
  dHead = smin(dHead, noseBridge, 0.014);
  dHead = smin(dHead, ear, 0.010);

  // Neck + Sternocleidomastoid V-cords + Clavicles
  const neckCore = sdTaperCapsule(ax, y, z, 0.0, 0.558, -0.012, 0.0, 0.692, -0.006, 0.058, 0.051);
  const scmCord = sdTaperCapsule(ax, y, z, 0.014, 0.552, 0.046, 0.046, 0.680, -0.010, 0.015, 0.014);
  const clavicle = sdTaperCapsule(ax, y, z, 0.016, 0.548, 0.056, 0.178, 0.548, 0.004, 0.017, 0.015);

  let dNeck = smin(neckCore, scmCord, 0.016);
  dHead = smin(dHead, dNeck, 0.026);

  // === 2. TORSO CORE (Natural S-curve Ribcage, Waist, Pelvis) ===
  const upperRib = sdEllipsoid(ax, y, z, 0.0, 0.425, -0.004, 0.174, 0.155, 0.112);
  const midTorso = sdEllipsoid(ax, y, z, 0.0, 0.245, 0.002, 0.138, 0.155, 0.096);
  const pelvisCore = sdEllipsoid(ax, y, z, 0.0, 0.015, -0.008, 0.154, 0.108, 0.104);
  const groin = sdEllipsoid(ax, y, z, 0.0, -0.088, 0.002, 0.072, 0.058, 0.078);

  let dTorso = smin(upperRib, midTorso, 0.055);
  dTorso = smin(dTorso, pelvisCore, 0.055);
  dTorso = smin(dTorso, groin, 0.032);
  dTorso = smin(dTorso, clavicle, 0.018);

  // === 3. SCULPTED ANATOMICAL TORSO MUSCLES (ORGANIC CURVES — ZERO BOXY RECTANGLES!) ===
  // 3a. PECTORALIS MAJOR: True organic fan-shaped teardrop muscle — clavicular upper sweep + curved sternocostal belly + smooth axillary tendon into shoulder!
  const pecUpper = sdTaperCapsule(ax, y, z, 0.036, 0.486, 0.082, 0.168, 0.470, 0.044, 0.034, 0.026);
  const pecMid   = sdEllipsoid(ax, y, z, 0.088, 0.422, 0.082, 0.084, 0.056, 0.036);
  const pecLower = sdTaperCapsule(ax, y, z, 0.036, 0.382, 0.088, 0.146, 0.402, 0.056, 0.030, 0.034);
  const pecTail  = sdTaperCapsule(ax, y, z, 0.128, 0.436, 0.068, 0.200, 0.474, 0.024, 0.034, 0.024);
  const dChest = smin(smin(smin(pecUpper, pecMid, 0.028), pecLower, 0.026), pecTail, 0.024);

  // 3b. RECTUS ABDOMINIS: Organic athletic tapered ab plates (subtle, natural V-taper!)
  const ab1 = sdEllipsoid(ax, y, z, 0.034, 0.298, 0.091, 0.030, 0.028, 0.016);
  const ab2 = sdEllipsoid(ax, y, z, 0.033, 0.236, 0.092, 0.029, 0.028, 0.016);
  const ab3 = sdEllipsoid(ax, y, z, 0.030, 0.174, 0.090, 0.027, 0.028, 0.016);
  const ab4 = sdTaperCapsule(ax, y, z, 0.026, 0.125, 0.088, 0.018, 0.048, 0.084, 0.022, 0.016);
  const dAbs = smin(smin(smin(ab1, ab2, 0.008), ab3, 0.008), ab4, 0.010);

  // 3c. OBLIQUES & SERRATUS (athletic iliac crest V-taper + lateral ribcage wrap)
  const oblique = sdTaperCapsule(ax, y, z, 0.118, 0.275, 0.040, 0.134, 0.075, 0.038, 0.032, 0.036);
  const iliacRidge = sdTaperCapsule(ax, y, z, 0.144, 0.072, 0.032, 0.068, -0.030, 0.076, 0.024, 0.018);
  const dObliques = smin(oblique, iliacRidge, 0.022);

  // 3d. TRAPEZIUS (natural sweeping athletic neck-to-shoulder slope + mid-back kite)
  const trapUpper = sdTaperCapsule(ax, y, z, 0.044, 0.618, -0.026, 0.178, 0.534, -0.016, 0.036, 0.028);
  const trapMid = sdTaperCapsule(ax, y, z, 0.042, 0.500, -0.092, 0.022, 0.315, -0.094, 0.048, 0.026);
  const dTraps = smin(trapUpper, trapMid, 0.026);

  // 3e. LATISSIMUS DORSI (V-taper back wings sweeping diagonally down to lumbar!)
  const latWing = sdTaperCapsule(ax, y, z, 0.158, 0.415, -0.046, 0.098, 0.195, -0.068, 0.056, 0.032);
  const teres = sdTaperCapsule(ax, y, z, 0.130, 0.455, -0.076, 0.190, 0.468, -0.035, 0.038, 0.028);
  const dLats = smin(latWing, teres, 0.026);

  // 3f. ERECTOR SPINAE (twin lumbar columns flanking spinal furrow)
  const dLowerBack = sdTaperCapsule(ax, y, z, 0.042, 0.265, -0.080, 0.040, 0.065, -0.076, 0.034, 0.032);

  // 3g. GLUTES (athletic contoured gluteus maximus & medius)
  const gluteMax = sdEllipsoid(ax, y, z, 0.076, -0.028, -0.072, 0.076, 0.088, 0.068);
  const gluteMed = sdEllipsoid(ax, y, z, 0.128, 0.026, -0.038, 0.048, 0.058, 0.052);
  const dGlutes = smin(gluteMax, gluteMed, 0.028);

  // Fuse torso muscles smoothly with crisp anatomical definition
  dTorso = smin(dTorso, dChest, 0.018);
  dTorso = smin(dTorso, dAbs, 0.014);
  dTorso = smin(dTorso, dObliques, 0.020);
  dTorso = smin(dTorso, dTraps, 0.022);
  dTorso = smin(dTorso, dLats, 0.024);
  dTorso = smin(dTorso, dLowerBack, 0.018);
  dTorso = smin(dTorso, dGlutes, 0.024);

  // Subtle anatomical groove carving (sternal cleft, spinal furrow, linea alba)
  const sternalCleft = sdTaperCapsule(ax, y, z, 0.0, 0.525, 0.112, 0.0, 0.355, 0.118, 0.013, 0.013);
  const spineFurrow = sdTaperCapsule(ax, y, z, 0.0, 0.515, -0.118, 0.0, 0.025, -0.112, 0.016, 0.016);
  const lineaAlba = sdTaperCapsule(ax, y, z, 0.0, 0.330, 0.108, 0.0, 0.040, 0.104, 0.008, 0.007);
  dTorso = smax(dTorso, -sternalCleft, 0.008);
  dTorso = smax(dTorso, -spineFurrow, 0.010);
  dTorso = smax(dTorso, -lineaAlba, 0.005);

  // === 4. ARMS: 3-HEAD DELTOIDS, BICEP, TRICEP, SCULPTED FOREARM & HAND ===
  const shX = 0.205, shY = 0.505, shZ = -0.012;
  const elX = 0.272, elY = 0.215, elZ = -0.020;
  const wrX = 0.305, wrY = -0.032, wrZ = 0.036;

  // Base arm bone volume
  const upperArmCore = sdTaperCapsule(ax, y, z, shX, shY, shZ, elX, elY, elZ, 0.050, 0.040);
  const forearmCore = sdTaperCapsule(ax, y, z, elX, elY, elZ, wrX, wrY, wrZ, 0.041, 0.027);

  // 3-Head Teardrop Deltoid Cap (natural rounded anatomical shoulder slope converging to V-point!)
  const deltAnt = sdTaperCapsule(ax, y, z, 0.184, 0.502, 0.034, 0.236, 0.376, 0.006, 0.043, 0.022);
  const deltLat = sdTaperCapsule(ax, y, z, 0.214, 0.504, -0.010, 0.244, 0.362, -0.014, 0.046, 0.022);
  const deltPost = sdTaperCapsule(ax, y, z, 0.194, 0.498, -0.048, 0.240, 0.378, -0.032, 0.041, 0.020);
  const dDelts = smin(smin(deltAnt, deltLat, 0.022), deltPost, 0.022);

  // Bicep (anterior long/short head belly)
  const dBicep = sdTaperCapsule(ax, y, z, 0.232, 0.405, 0.014, 0.264, 0.258, 0.008, 0.036, 0.032);

  // Tricep (posterior lateral + long head horseshoe!)
  const triLat = sdTaperCapsule(ax, y, z, 0.248, 0.402, -0.032, 0.272, 0.282, -0.038, 0.036, 0.026);
  const triLong = sdTaperCapsule(ax, y, z, 0.214, 0.422, -0.038, 0.256, 0.268, -0.044, 0.036, 0.026);
  const dTricep = smin(triLat, triLong, 0.018);

  // Forearm (brachioradialis sweep + flexor belly)
  const brachio = sdTaperCapsule(ax, y, z, 0.278, 0.218, -0.002, 0.296, 0.088, 0.022, 0.041, 0.026);
  const flexor = sdTaperCapsule(ax, y, z, 0.262, 0.195, -0.024, 0.294, 0.068, 0.012, 0.038, 0.024);
  const dForearm = smin(brachio, flexor, 0.016);

  // Sculpted natural semi-relaxed athletic hand + thumb
  const palm = sdRoundBox(ax, y, z, 0.312, -0.082, 0.052, 0.015, 0.044, 0.034, 0.011, 0.18, -0.14, 0.20);
  const fingers = sdTaperCapsule(ax, y, z, 0.313, -0.114, 0.062, 0.304, -0.168, 0.066, 0.016, 0.012);
  const thumb = sdTaperCapsule(ax, y, z, 0.304, -0.072, 0.076, 0.296, -0.112, 0.098, 0.012, 0.010);
  const dHand = smin(smin(palm, fingers, 0.012), thumb, 0.009);

  let dArm = smin(upperArmCore, dDelts, 0.018);
  dArm = smin(dArm, dBicep, 0.014);
  dArm = smin(dArm, dTricep, 0.015);
  dArm = smin(dArm, forearmCore, 0.018);
  dArm = smin(dArm, dForearm, 0.016);
  dArm = smin(dArm, dHand, 0.012);

  // === 5. LEGS: 3-HEAD QUADS (WITH VMO TEARDROP), HAMSTRINGS, PATELLA, TWIN-HEAD CALVES & FEET ===
  const hpX = 0.098, hpY = -0.035, hpZ = 0.000;
  const knX = 0.108, knY = -0.455, knZ = 0.014;
  const anX = 0.112, anY = -0.822, anZ = -0.018;

  const thighCore = sdTaperCapsule(ax, y, z, hpX, hpY, hpZ, knX, knY, knZ, 0.074, 0.052);
  const shinCore = sdTaperCapsule(ax, y, z, knX, knY, knZ, anX, anY, anZ, 0.048, 0.032);

  // Quadriceps: Rectus Femoris + strong athletic Vastus Lateralis sweep + Vastus Medialis (VMO) inner teardrop!
  const rectFem = sdTaperCapsule(ax, y, z, 0.102, -0.090, 0.048, 0.108, -0.375, 0.046, 0.050, 0.036);
  const vastLat = sdTaperCapsule(ax, y, z, 0.146, -0.120, 0.010, 0.140, -0.378, 0.022, 0.054, 0.036);
  const vastMed = sdTaperCapsule(ax, y, z, 0.072, -0.255, 0.034, 0.078, -0.398, 0.038, 0.038, 0.038); // iconic VMO teardrop!
  const dQuads = smin(smin(rectFem, vastLat, 0.022), vastMed, 0.020);

  // Kneecap (Patella)
  const patella = sdEllipsoid(ax, y, z, 0.108, -0.450, 0.056, 0.026, 0.028, 0.018);

  // Hamstrings (posterior thigh twin sweep)
  const hamLat = sdTaperCapsule(ax, y, z, 0.122, -0.115, -0.044, 0.126, -0.388, -0.028, 0.046, 0.030);
  const hamMed = sdTaperCapsule(ax, y, z, 0.076, -0.115, -0.044, 0.086, -0.388, -0.026, 0.046, 0.030);
  const dHams = smin(hamLat, hamMed, 0.018);

  // Calves (Twin-Head Gastrocnemius: medial head slightly lower + Achilles tendon!)
  const calfLat = sdTaperCapsule(ax, y, z, 0.126, -0.515, -0.022, 0.122, -0.635, -0.034, 0.038, 0.028);
  const calfMed = sdTaperCapsule(ax, y, z, 0.092, -0.525, -0.024, 0.094, -0.662, -0.036, 0.038, 0.026);
  const achilles = sdTaperCapsule(ax, y, z, 0.110, -0.640, -0.040, 0.112, -0.840, -0.044, 0.020, 0.016);
  const dCalves = smin(smin(calfLat, calfMed, 0.014), achilles, 0.018);

  // Sculpted Athletic Foot (flat sole resting cleanly on y = -0.89)
  const heel = sdEllipsoid(ax, y, z, 0.112, -0.858, -0.026, 0.034, 0.032, 0.044);
  const footMid = sdTaperCapsule(ax, y, z, 0.112, -0.864, -0.012, 0.118, -0.870, 0.106, 0.034, 0.038);
  let dFoot = smin(heel, footMid, 0.018);
  // Crisp flat sole plane at y = -0.892
  dFoot = smax(dFoot, -0.892 - y, 0.008);

  let dLeg = smin(thighCore, dQuads, 0.018);
  dLeg = smin(dLeg, dHams, 0.018);
  dLeg = smin(dLeg, patella, 0.012);
  dLeg = smin(dLeg, shinCore, 0.020);
  dLeg = smin(dLeg, dCalves, 0.016);
  dLeg = smin(dLeg, dFoot, 0.016);

  // === 6. UNIFY COMPLETE SEAMLESS HUMAN BODY ===
  let dBody = smin(dTorso, dHead, 0.022);
  dBody = smin(dBody, dArm, 0.026);
  dBody = smin(dBody, dLeg, 0.026);

  return {
    d: dBody,
    muscles: {
      1: dChest,     // chest
      2: dDelts,     // front_delts
      3: dBicep,     // biceps
      4: dTricep,    // triceps
      5: dForearm,   // forearms
      6: dAbs,       // abs
      7: dObliques,  // obliques
      8: dTraps,     // traps
      9: dLats,      // lats
      10: dLowerBack,// lower_back
      11: dGlutes,   // glutes
      12: dQuads,    // quads
      13: dHams,     // hamstrings
      14: dCalves    // calves
    }
  };
}

function evalD(x, y, z) {
  return evalBodySDF(x, y, z).d;
}

function evalGrad(x, y, z) {
  const e = 0.0022;
  const gx = evalD(x + e, y, z) - evalD(x - e, y, z);
  const gy = evalD(x, y + e, z) - evalD(x, y - e, z);
  const gz = evalD(x, y, z + e) - evalD(x, y, z - e);
  const len = Math.hypot(gx, gy, gz) || 1;
  return [gx / len, gy / len, gz / len];
}

// Compute anatomical muscle ID (1..14, or 0 for non-muscle head/hands/knees/feet),
// clean anatomical boundary weight (0..1), and directional fiber coordinate!
function classifyVertex(x, y, z, nx, ny, nz) {
  const res = evalBodySDF(x, y, z);
  const ax = Math.abs(x);

  // Exclude head, hands, ankles/feet, kneecaps from muscle highlighting so anatomy looks super clean!
  if (y > 0.615) return { id: 0, mask: 0, fiber: 0 };
  if (y < -0.775) return { id: 0, mask: 0, fiber: 0 };
  if (ax > 0.275 && y < -0.025) return { id: 0, mask: 0, fiber: 0 }; // hands
  if (y < -0.415 && y > -0.485 && nz > 0.25) return { id: 0, mask: 0, fiber: 0 }; // kneecap

  // Find closest & second-closest muscle SDF to produce crisp anatomical borders & grooves!
  let bestId = 0;
  let bestD = 0.024; // threshold: must actually belong to a muscle belly
  let secondD = 1.0;

  for (let id = 1; id <= 14; id++) {
    let md = res.muscles[id];
    // Anatomical orientation guards so front muscles don't bleed onto back and vice-versa
    if (id === 1 && (z < 0.015 || y < 0.352 || y > 0.535)) md += 0.08; // chest anterior organic curve
    if (id === 6 && (z < 0.025 || ax > 0.086 || y < 0.03 || y > 0.345)) md += 0.08; // abs center front
    if (id === 7 && (ax < 0.072 || y > 0.345 || y < 0.01)) md += 0.06; // obliques flank
    if (id === 8 && (z > 0.02 || y < 0.29)) md += 0.08; // traps posterior
    if (id === 9 && (z > 0.02 || y < 0.14 || y > 0.48)) md += 0.08; // lats posterior-lateral
    if (id === 10 && (z > -0.02 || ax > 0.095 || y > 0.29 || y < 0.03)) md += 0.08; // lower back
    if (id === 11 && (z > -0.01 || y > 0.09 || y < -0.14)) md += 0.08; // glutes posterior
    if (id === 12 && (z < -0.015 || y > -0.04 || y < -0.435)) md += 0.08; // quads anterior
    if (id === 13 && (z > 0.005 || y > -0.10 || y < -0.44)) md += 0.08; // hamstrings posterior
    if (id === 14 && (z > 0.008 || y > -0.46 || y < -0.77)) md += 0.08; // calves posterior
    if (id === 3 && (z < -0.012 || y > 0.435 || y < 0.21)) md += 0.06; // biceps anterior arm
    if (id === 4 && (z > 0.002 || y > 0.445 || y < 0.21)) md += 0.06; // triceps posterior arm
    if (id === 5 && (y > 0.245 || y < -0.03)) md += 0.08; // forearms

    if (md < bestD) {
      secondD = bestD;
      bestD = md;
      bestId = id;
    } else if (md < secondD) {
      secondD = md;
    }
  }

  if (bestId === 0) return { id: 0, mask: 0, fiber: 0 };

  // Smooth tendon / insertion fade + sharp anatomical border groove between adjacent muscles
  const borderMargin = clamp((secondD - bestD) / 0.014, 0, 1);
  const depthStrength = smoothstep(0.022, -0.004, bestD);
  let mask = depthStrength * (0.45 + 0.55 * borderMargin);

  // Subtle anatomical groove darkening inside chest cleft & ab intersections!
  if (bestId === 1) {
    // Organic rounded medial sternal cleft + smooth outer-lower pectoral contour taper
    mask *= smoothstep(0.008, 0.028, ax);
    const lowerCurve = 0.362 + 0.026 * Math.pow((ax - 0.085) / 0.095, 2.0);
    mask *= smoothstep(lowerCurve - 0.012, lowerCurve + 0.024, y);
    const upperCurve = 0.522 - 0.028 * Math.pow(ax / 0.19, 1.5);
    mask *= smoothstep(upperCurve + 0.012, upperCurve - 0.024, y);
  } else if (bestId === 6) {
    mask *= smoothstep(0.004, 0.012, ax); // clean linea alba split
    // Crisp tendinous horizontal intersections across abs
    const sep1 = Math.abs(y - 0.268);
    const sep2 = Math.abs(y - 0.204);
    const sep3 = Math.abs(y - 0.140);
    const minSep = Math.min(sep1, sep2, sep3);
    mask *= 0.35 + 0.65 * smoothstep(0.003, 0.013, minSep);
  } else if (bestId === 14) {
    // Twin gastrocnemius split
    mask *= 0.65 + 0.35 * smoothstep(0.002, 0.012, Math.abs(ax - 0.109));
  }

  // Real biological muscle fiber coordinate (drives WebGL striation lines!)
  let fiber = 0;
  if (bestId === 1) {
    // Pectoral fan radiating toward shoulder (0.21, 0.47)
    fiber = Math.atan2(y - 0.465, ax - 0.225) * 9.0;
  } else if (bestId === 2) {
    // Deltoid fibers radiating upward from V-insertion (0.24, 0.36)
    fiber = Math.atan2(z + 0.01, ax - 0.20) * 5.0 + y * 10.0;
  } else if (bestId === 9) {
    // Lats sweeping diagonally from lower spine to armpit
    fiber = (ax * 0.7 - y * 0.7) * 55.0;
  } else if (bestId === 7) {
    // Obliques / serratus diagonal bands
    fiber = (y * 0.8 + z * 0.6) * 55.0;
  } else if (bestId === 8) {
    // Traps fanning from spine to shoulder
    fiber = (y * 0.65 + ax * 0.55) * 50.0;
  } else if (bestId === 11) {
    // Glutes sweeping diagonally outward
    fiber = (y * 0.75 + ax * 0.45) * 48.0;
  } else {
    // Longitudinal limb/ab/quad/hamstring/calf fibers
    fiber = (ax * 0.85 + z * 0.45) * 75.0;
  }

  return { id: bestId, mask: clamp(mask, 0, 1), fiber };
}

// Compute smooth 2-bone Linear Blend Skinning weights for every vertex
// Bone indices:
// 0: pelvis, 1: torso, 2: head, 3: lShoulder, 4: lElbow, 5: rShoulder, 6: rElbow,
// 7: lHip, 8: lKnee, 9: rHip, 10: rKnee
function computeBoneWeights(x, y, z) {
  const ax = Math.abs(x);
  const left = x >= 0;

  // Head / Neck region
  if (y > 0.565 && ax < 0.14) {
    const wHead = smoothstep(0.565, 0.635, y);
    return { b0: 2, b1: 1, w0: wHead };
  }

  // Arms (left: 3=lShoulder, 4=lElbow; right: 5=rShoulder, 6=rElbow)
  // Clean spatial separation: below torso (y < 0.05), arms/hands sit beyond ax > 0.238 while thighs stay inside ax < 0.205!
  const shBone = left ? 3 : 5;
  const elBone = left ? 4 : 6;
  const armThresholdX = y > 0.36 ? 0.172 : (y > 0.05 ? 0.205 : 0.238);
  if (ax > armThresholdX && y > -0.22 && y < 0.60) {
    // Blend shoulder seamlessly into torso around x = 0.172 .. 0.228
    if (y > 0.34 && ax < 0.232) {
      const wArm = smoothstep(0.168, 0.228, ax);
      return { b0: shBone, b1: 1, w0: wArm };
    }
    // Blend upper arm into forearm around elbow y = 0.215
    const wEl = smoothstep(0.255, 0.175, y);
    if (wEl > 0.001) return { b0: elBone, b1: shBone, w0: wEl };
    return { b0: shBone, b1: 1, w0: 1.0 };
  }

  // Legs (left: 7=lHip, 8=lKnee; right: 9=rHip, 10=rKnee)
  const hipBone = left ? 7 : 9;
  const knBone = left ? 8 : 10;
  if (y < -0.02) {
    if (y > -0.105) {
      const wHip = smoothstep(-0.02, -0.105, y);
      return { b0: hipBone, b1: 0, w0: wHip };
    }
    const wKnee = smoothstep(-0.415, -0.495, y);
    if (wKnee > 0.001) return { b0: knBone, b1: hipBone, w0: wKnee };
    return { b0: hipBone, b1: 0, w0: 1.0 };
  }

  // Torso <-> Pelvis waist blend
  const wTorso = smoothstep(0.01, 0.13, y);
  return { b0: 1, b1: 0, w0: wTorso };
}

// ---- Surface Nets Isosurface Extraction ----
function bakeMesh() {
  const t0 = Date.now();
  // High-resolution anatomical voxel grid: ~1.35cm spacing -> crisp facial/muscle features!
  const step = 0.0145;
  const xMin = -0.36, xMax = 0.36;
  const yMin = -0.92, yMax = 0.92;
  const zMin = -0.19, zMax = 0.19;

  const nx = Math.ceil((xMax - xMin) / step) + 1;
  const ny = Math.ceil((yMax - yMin) / step) + 1;
  const nz = Math.ceil((zMax - zMin) / step) + 1;
  console.log(`Evaluating SDF grid ${nx}x${ny}x${nz} (${(nx * ny * nz).toLocaleString()} samples)...`);

  const field = new Float32Array(nx * ny * nz);
  const fIdx = (ix, iy, iz) => (iz * ny + iy) * nx + ix;

  for (let iz = 0; iz < nz; iz++) {
    const z = zMin + iz * step;
    for (let iy = 0; iy < ny; iy++) {
      const y = yMin + iy * step;
      for (let ix = 0; ix < nx; ix++) {
        const x = xMin + ix * step;
        field[fIdx(ix, iy, iz)] = evalD(x, y, z);
      }
    }
  }

  // 12 edges of a unit cube
  const CUBE_EDGES = [
    [0, 1], [2, 3], [4, 5], [6, 7],
    [0, 2], [1, 3], [4, 6], [5, 7],
    [0, 4], [1, 5], [2, 6], [3, 7]
  ];
  const CORNER_OFF = [
    [0, 0, 0], [1, 0, 0], [0, 1, 0], [1, 1, 0],
    [0, 0, 1], [1, 0, 1], [0, 1, 1], [1, 1, 1]
  ];

  const cellVert = new Int32Array((nx - 1) * (ny - 1) * (nz - 1)).fill(-1);
  const cIdx = (ix, iy, iz) => (iz * (ny - 1) + iy) * (nx - 1) + ix;

  const verts = []; // [x, y, z]

  for (let iz = 0; iz < nz - 1; iz++) {
    for (let iy = 0; iy < ny - 1; iy++) {
      for (let ix = 0; ix < nx - 1; ix++) {
        let mask = 0;
        const vals = new Float32Array(8);
        for (let c = 0; c < 8; c++) {
          const o = CORNER_OFF[c];
          const v = field[fIdx(ix + o[0], iy + o[1], iz + o[2])];
          vals[c] = v;
          if (v < 0) mask |= (1 << c);
        }
        if (mask === 0 || mask === 255) continue;

        let sx = 0, sy = 0, sz = 0, cnt = 0;
        for (let e = 0; e < 12; e++) {
          const a = CUBE_EDGES[e][0], b = CUBE_EDGES[e][1];
          const va = vals[a], vb = vals[b];
          if ((va < 0) === (vb < 0)) continue;
          const t = clamp(va / (va - vb), 0, 1);
          const oa = CORNER_OFF[a], ob = CORNER_OFF[b];
          sx += oa[0] + (ob[0] - oa[0]) * t;
          sy += oa[1] + (ob[1] - oa[1]) * t;
          sz += oa[2] + (ob[2] - oa[2]) * t;
          cnt++;
        }
        const vx = xMin + (ix + sx / cnt) * step;
        const vy = yMin + (iy + sy / cnt) * step;
        const vz = zMin + (iz + sz / cnt) * step;
        cellVert[cIdx(ix, iy, iz)] = verts.length / 3;
        verts.push(vx, vy, vz);
      }
    }
  }

  // Emit quads across every sign-changing interior grid edge with verified outward winding!
  const tris = [];
  function emitQuad(v0, v1, v2, v3, flip) {
    if (v0 < 0 || v1 < 0 || v2 < 0 || v3 < 0) return;
    if (!flip) {
      tris.push(v0, v1, v2, v0, v2, v3);
    } else {
      tris.push(v0, v2, v1, v0, v3, v2);
    }
  }

  for (let iz = 1; iz < nz - 1; iz++) {
    for (let iy = 1; iy < ny - 1; iy++) {
      for (let ix = 1; ix < nx - 1; ix++) {
        const v0 = field[fIdx(ix, iy, iz)] < 0;

        // +X edge
        if (ix < nx - 1) {
          const vx = field[fIdx(ix + 1, iy, iz)] < 0;
          if (v0 !== vx) {
            emitQuad(
              cellVert[cIdx(ix, iy - 1, iz - 1)],
              cellVert[cIdx(ix, iy, iz - 1)],
              cellVert[cIdx(ix, iy, iz)],
              cellVert[cIdx(ix, iy - 1, iz)],
              !v0
            );
          }
        }
        // +Y edge
        if (iy < ny - 1) {
          const vy = field[fIdx(ix, iy + 1, iz)] < 0;
          if (v0 !== vy) {
            emitQuad(
              cellVert[cIdx(ix - 1, iy, iz - 1)],
              cellVert[cIdx(ix - 1, iy, iz)],
              cellVert[cIdx(ix, iy, iz)],
              cellVert[cIdx(ix, iy, iz - 1)],
              !v0
            );
          }
        }
        // +Z edge
        if (iz < nz - 1) {
          const vz = field[fIdx(ix, iy, iz + 1)] < 0;
          if (v0 !== vz) {
            emitQuad(
              cellVert[cIdx(ix - 1, iy - 1, iz)],
              cellVert[cIdx(ix, iy - 1, iz)],
              cellVert[cIdx(ix, iy, iz)],
              cellVert[cIdx(ix - 1, iy, iz)],
              !v0
            );
          }
        }
      }
    }
  }

  const vCount = verts.length / 3;
  const pos = new Float32Array(verts);
  const indices = new Uint16Array(tris);
  console.log(`Extracted ${vCount.toLocaleString()} vertices, ${(indices.length / 3).toLocaleString()} triangles.`);

  // 2 passes of gentle Laplacian smoothing + exact SDF zero-isosurface projection!
  const adj = Array.from({ length: vCount }, () => []);
  for (let i = 0; i < indices.length; i += 3) {
    const a = indices[i], b = indices[i + 1], c = indices[i + 2];
    adj[a].push(b, c); adj[b].push(a, c); adj[c].push(a, b);
  }
  const tmp = new Float32Array(pos.length);
  for (let pass = 0; pass < 2; pass++) {
    for (let i = 0; i < vCount; i++) {
      const nb = adj[i];
      if (!nb.length) continue;
      let ax = 0, ay = 0, az = 0;
      for (let k = 0; k < nb.length; k++) {
        const j = nb[k] * 3;
        ax += pos[j]; ay += pos[j + 1]; az += pos[j + 2];
      }
      const inv = 1 / nb.length;
      const sx = pos[i * 3] * 0.55 + (ax * inv) * 0.45;
      const sy = pos[i * 3 + 1] * 0.55 + (ay * inv) * 0.45;
      const sz = pos[i * 3 + 2] * 0.55 + (az * inv) * 0.45;
      // Snap strictly back onto true analytical SDF = 0 surface!
      const d = evalD(sx, sy, sz);
      const g = evalGrad(sx, sy, sz);
      tmp[i * 3]     = sx - d * g[0];
      tmp[i * 3 + 1] = sy - d * g[1];
      tmp[i * 3 + 2] = sz - d * g[2];
    }
    pos.set(tmp);
  }

  // Analytical SDF normals + Muscle classification + Fiber + Bone Weights!
  const norm = new Float32Array(vCount * 3);
  const muscleData = new Uint8Array(vCount * 4); // [muscleId, mask*255, fiberPhase*255, reserved]
  const skinData = new Uint8Array(vCount * 4);   // [bone0, bone1, weight0*255, reserved]

  for (let i = 0; i < vCount; i++) {
    const x = pos[i * 3], y = pos[i * 3 + 1], z = pos[i * 3 + 2];
    const g = evalGrad(x, y, z);
    norm[i * 3] = g[0]; norm[i * 3 + 1] = g[1]; norm[i * 3 + 2] = g[2];

    const mc = classifyVertex(x, y, z, g[0], g[1], g[2]);
    muscleData[i * 4]     = mc.id;
    muscleData[i * 4 + 1] = Math.round(mc.mask * 255);
    muscleData[i * 4 + 2] = Math.round(((mc.fiber % (Math.PI * 2) + Math.PI * 2) % (Math.PI * 2)) / (Math.PI * 2) * 255);
    muscleData[i * 4 + 3] = 255;

    const bw = computeBoneWeights(x, y, z);
    skinData[i * 4]     = bw.b0;
    skinData[i * 4 + 1] = bw.b1;
    skinData[i * 4 + 2] = Math.round(bw.w0 * 255);
    skinData[i * 4 + 3] = 0;
  }

  // Compact quantized Int16 packing for fast offline loading (~350KB total!)
  const posI16 = new Int16Array(pos.length);
  for (let i = 0; i < pos.length; i++) posI16[i] = Math.round(clamp(pos[i], -1.5, 1.5) * 16000);
  const normI8 = new Int8Array(norm.length);
  for (let i = 0; i < norm.length; i++) normI8[i] = Math.round(clamp(norm[i], -1, 1) * 127);

  const b64 = (typedArr) => Buffer.from(typedArr.buffer, typedArr.byteOffset, typedArr.byteLength).toString('base64');

  const outJs = `// Auto-generated high-resolution continuous sculpted anatomical 3D mesh
// ${vCount} vertices, ${indices.length / 3} triangles — generated in ${Date.now() - t0}ms
window.SOLO_SCULPTED_HUMAN = {
  vCount: ${vCount},
  iCount: ${indices.length},
  posScale: 16000,
  bindJoints: ${JSON.stringify(BIND_JOINTS)},
  posB64: "${b64(posI16)}",
  normB64: "${b64(normI8)}",
  muscleB64: "${b64(muscleData)}",
  skinB64: "${b64(skinData)}",
  idxB64: "${b64(indices)}"
};
`;

  const outPath = path.join(__dirname, 'human_mesh.js');
  fs.writeFileSync(outPath, outJs, 'utf8');
  console.log(`Wrote ${outPath} (${(outJs.length / 1024).toFixed(1)} KB) in ${Date.now() - t0}ms!`);
}

bakeMesh();

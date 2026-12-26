import * as THREE from './lib/three.module.min.js';
import { OrbitControls } from './lib/OrbitControls.js';

/**
 * Solo System — Grounded 3D Muscular Anatomy & Exercise Engine
 * Powered by open-source sculpted anatomical rigs & 2-bone IK clips
 * from TalktoFit 3D Exercises (MIT License, assets/viewer/ttf/LICENSE.txt).
 */

const MUSCLE_NAMES = [
  'none',
  'upper_chest', 'chest', 'front_delts', 'side_delts', 'rear_delts',
  'biceps', 'triceps', 'forearms', 'upper_abs', 'lower_abs',
  'obliques', 'serratus', 'traps', 'mid_back', 'lats',
  'lower_back', 'glutes', 'quads', 'hamstrings', 'calves',
];

const ANCHORS_MALE = {
  upper_chest: [0.06, 1.44, 0.13],
  chest:       [0.09, 1.35, 0.14],
  front_delts: [0.19, 1.45, 0.06],
  side_delts:  [0.24, 1.44, -0.02],
  rear_delts:  [0.20, 1.44, -0.10],
  biceps:      [0.26, 1.24, 0.04],
  triceps:     [0.26, 1.25, -0.08],
  forearms:    [0.32, 1.04, 0.02],
  upper_abs:   [0.04, 1.19, 0.12],
  lower_abs:   [0.04, 1.03, 0.11],
  obliques:    [0.14, 1.11, 0.06],
  serratus:    [0.15, 1.25, 0.07],
  traps:       [0.06, 1.52, -0.10],
  mid_back:    [0.07, 1.34, -0.13],
  lats:        [0.16, 1.24, -0.11],
  lower_back:  [0.05, 1.10, -0.12],
  glutes:      [0.10, 0.94, -0.14],
  quads:       [0.11, 0.72, 0.10],
  hamstrings:  [0.11, 0.69, -0.10],
  calves:      [0.10, 0.37, -0.08],
};

const HEX = {
  cyan:    new THREE.Color(0x00e5ff),
  sky:     new THREE.Color(0x38bdf8),
  violet:  new THREE.Color(0xa855f7),
  emerald: new THREE.Color(0x10b981),
  amber:   new THREE.Color(0xf59e0b),
  crimson: new THREE.Color(0xf43f5e),
  good:    new THREE.Color(0x10b981),
  bad:     new THREE.Color(0xff2a44),
  neutral: new THREE.Color(0x8899ae),
};

// ---------------- Binary Asset Reader (TTF1 format, MIT) ----------------
class BinaryAsset {
  constructor(header, bytes, start = 0) {
    this.header = header;
    this.bytes = bytes;
    this.start = start;
  }
  has(key) { return key in this.header.layout; }
  array(key, TypedArr) {
    const span = this.header.layout[key];
    if (!span) throw new Error(`Missing section "${key}"`);
    const [offset, size] = span;
    const from = this.start + offset;
    return new TypedArr(this.bytes, from, size / TypedArr.BYTES_PER_ELEMENT);
  }
  floats(key) { return this.array(key, Float32Array); }
}

function readClip(bytes) {
  const view = new DataView(bytes);
  if (bytes.byteLength < 16 || view.getUint32(0) !== 0x54544631) {
    throw new Error('Invalid TTF1 clip header');
  }
  const start = view.getUint32(4, true);
  const header = JSON.parse(new TextDecoder().decode(new Uint8Array(bytes, 8, start - 8)));
  return new BinaryAsset(header, bytes, start);
}

class AssetLibrary {
  constructor(base) {
    this.base = base;
    this.shared = new Map();
    this.catalogPromise = null;
  }
  async catalog() {
    if (!this.catalogPromise) {
      this.catalogPromise = fetch(`${this.base}/exercises.json`).then((r) => r.json());
    }
    return this.catalogPromise;
  }
  async clip(clipId, sex, signal) {
    const res = await fetch(`${this.base}/clips/${clipId}-${sex}.bin`, { signal });
    if (!res.ok) throw new Error(`${res.status} loading clip ${clipId}-${sex}`);
    return readClip(await res.arrayBuffer());
  }
  rig(name) { return this._pair('rigs', name); }
  equipment(name) { return this._pair('equipment', name); }
  muscleMap(sex) {
    const key = `mmap_${sex}`;
    if (!this.shared.has(key)) {
      const p = fetch(`${this.base}/muscle_map_${sex}.bin`)
        .then((r) => r.arrayBuffer())
        .then((buf) => new Uint8Array(buf));
      this.shared.set(key, p);
    }
    return this.shared.get(key);
  }
  skinUrl(sex) { return `${this.base}/skins/${sex}.jpg`; }
  _pair(folder, name) {
    const path = `${this.base}/${folder}/${name}`;
    if (!this.shared.has(path)) {
      const p = Promise.all([
        fetch(`${path}.json`).then((r) => r.json()),
        fetch(`${path}.bin`).then((r) => r.arrayBuffer()),
      ]).then(([header, bytes]) => new BinaryAsset(header, bytes));
      p.catch(() => this.shared.delete(path));
      this.shared.set(path, p);
    }
    return this.shared.get(path);
  }
}

// ---------------- Dual-Quaternion + LBS Skinning Kernel (MIT) ----------------
const _mat = new THREE.Matrix4();
const _qa = new THREE.Quaternion();
const _qb = new THREE.Quaternion();
const _va = new THREE.Vector3();
const _vb = new THREE.Vector3();
const _scratch12 = new Float64Array(12);

function extractQuat(m, k, out) {
  _mat.set(
    m[k], m[k + 1], m[k + 2], 0,
    m[k + 4], m[k + 5], m[k + 6], 0,
    m[k + 8], m[k + 9], m[k + 10], 0,
    0, 0, 0, 1
  );
  return out.setFromRotationMatrix(_mat).normalize();
}

function applyMat(m, k, p, out) {
  return out.set(
    m[k] * p.x + m[k + 1] * p.y + m[k + 2] * p.z + m[k + 3],
    m[k + 4] * p.x + m[k + 5] * p.y + m[k + 6] * p.z + m[k + 7],
    m[k + 8] * p.x + m[k + 9] * p.y + m[k + 10] * p.z + m[k + 11]
  );
}

function blendJoint(a, i, b, j, t, pivot, out, k) {
  if (t <= 0 || t >= 1) {
    const src = t <= 0 ? a : b;
    const at = t <= 0 ? i : j;
    for (let c = 0; c < 12; c++) out[k + c] = src[at + c];
    return;
  }
  extractQuat(a, i, _qa);
  extractQuat(b, j, _qb);
  applyMat(a, i, pivot, _va);
  applyMat(b, j, pivot, _vb);
  _qa.slerp(_qb, t);
  _va.lerp(_vb, t).sub(_vb.copy(pivot).applyQuaternion(_qa));
  const e = _mat.makeRotationFromQuaternion(_qa).elements;
  for (let r = 0; r < 3; r++) {
    out[k + 4 * r] = e[r];
    out[k + 4 * r + 1] = e[4 + r];
    out[k + 4 * r + 2] = e[8 + r];
    out[k + 4 * r + 3] = _va.getComponent(r);
  }
}

function makeJointDef(name, rigName, hasSpine) {
  const female = rigName.endsWith('-female');
  const open = rigName.includes('-palm-');
  const height = female ? 1.71 : 1.82;
  const s = name.endsWith('L') ? -1 : 1;
  const at = (x, y, z) => new THREE.Vector3(s * x, y, z).multiplyScalar(height);
  const joint = { name, pivot: null, rest: new THREE.Quaternion(), origin: new THREE.Vector3() };
  if (name.startsWith('upper')) joint.pivot = female ? at(0.081, 0.795, -0.039) : at(0.106, 0.782, -0.029);
  if (name.startsWith('fore')) joint.pivot = female ? at(0.132, 0.646, -0.035) : at(0.162, 0.641, -0.032);
  if (name.startsWith('grip')) {
    const along = new THREE.Vector3(s * (open ? 0.38 : female ? 0.43 : 0.35), -1, open ? 0.12 : 0.1).normalize();
    const side = new THREE.Vector3().crossVectors(along, new THREE.Vector3(0, 0, open ? -1 : 1)).normalize();
    joint.rest.setFromRotationMatrix(
      new THREE.Matrix4().makeBasis(side, along, new THREE.Vector3().crossVectors(side, along))
    );
    joint.origin
      .copy(female ? at(0.184, 0.541, 0) : at(0.212, 0.52, -0.004))
      .add(new THREE.Vector3(0, 0.09, open ? 0 : 0.015).applyQuaternion(joint.rest));
    joint.pivot = new THREE.Vector3();
  }
  if (hasSpine && (name === 'spine' || name === 'pelvis')) joint.origin.y = 0.6 * height;
  return joint;
}

class SkinnedClip {
  constructor(clip, rig) {
    this.clip = clip;
    this.rig = rig;
    const h = clip.header;
    const names = rig.header.joints;
    const n = names.length;
    this.joints = names.map((nm) => makeJointDef(nm, h.rig, names.includes('spine')));
    this.propJoints = (h.propJoints || []).map((nm) => {
      const idx = names.indexOf(nm);
      if (idx < 0) throw new Error(`Unknown joint "${nm}"`);
      if (!this.joints[idx].pivot) this.joints[idx].pivot = new THREE.Vector3();
      return idx;
    });
    this.now = new Float64Array(n * 12);
    this.real = new Float64Array(n * 4);
    this.dual = new Float64Array(n * 4);
    this.bar = new THREE.Vector3();

    this.depth = clip.floats('depth');
    this.frames = this.depth.length;
    this.timings = new Map();
    for (const [m, k] of Object.entries(h.timings || {})) this.timings.set(m, clip.floats(k));

    const moving = (h.parts || []).filter((p) => p.length === 4).length;
    this.ends = new Float32Array(moving * 6);
    this.places = new Float32Array((h.rigid || []).length * 7);

    this.paths = new Map();
    for (const [m, k] of Object.entries(h.paths)) {
      const samples = clip.floats(k);
      const keys = samples.length / (12 * n);
      this.paths.set(m, {
        samples,
        keys,
        bar: h.prop && !h.propJoints ? clip.floats(k + 'Bar') : null,
        parts: moving ? clip.floats(k + 'Parts') : null,
        rigid: h.rigid ? clip.floats(k + 'Rigid') : null,
      });
    }
    this.ramps = new Map();
    for (const m of h.offsets || []) {
      const mid = clip.has(m + 'Ramp') ? clip.floats(m + 'Ramp') : new Float32Array();
      const end = clip.floats(m);
      const ramp = new Float32Array(end.length + mid.length + end.length);
      ramp.set(mid, end.length);
      ramp.set(end, end.length + mid.length);
      this.ramps.set(m, ramp);
    }

    this.spans = rig.array('spans', Uint8Array);
    this.bones = rig.array('bones', Uint8Array);
    this.bind = rig.floats('bind');
    this.weld = rig.array('weld', Uint16Array);
    this.points = new Float32Array(this.spans.length * 3);
    this.normals = new Float32Array(this.spans.length * 3);
    this.arm = new Uint8Array(this.spans.length);
    this.rest = new Float32Array(this.spans.length * 3);

    for (let i = 0, c = 0; i < this.spans.length; i++) {
      _va.set(0, 0, 0);
      for (let j = 0; j < this.spans[i]; j++, c++) {
        const joint = this.joints[this.bones[c]];
        const w = this.bind[4 * c + 3];
        _va.add(_vb.fromArray(this.bind, 4 * c).applyQuaternion(joint.rest)).addScaledVector(joint.origin, w);
        if (this.spans[i] > 1 && w > 0 && /^(upper|fore)/.test(joint.name)) this.arm[i] = 1;
      }
      _va.toArray(this.rest, 3 * i);
    }

    const source = rig.array('indices', Uint16Array);
    const faces = clip.array('faces', Uint16Array);
    const used = new Set(faces);
    const order = [];
    for (let f = 0; f < source.length / 3; f++) if (!used.has(f)) order.push(f);
    for (let i = 0; i < faces.length; i++) order.push(faces[i]);
    this.indices = new Uint16Array(source.length);
    for (let i = 0; i < order.length; i++) {
      const f = order[i];
      this.indices[3 * i] = source[3 * f];
      this.indices[3 * i + 1] = source[3 * f + 1];
      this.indices[3 * i + 2] = source[3 * f + 2];
    }
    this.triangles = new Uint16Array(this.indices.length);
    for (let i = 0; i < this.indices.length; i++) this.triangles[i] = this.weld[this.indices[i]];
  }

  get rushes() {
    return this.paths.has('tempo') && !this.timings.has('tempo');
  }

  depthAt(mode, frame, weights) {
    const val = (this.timings.get(mode) || this.depth)[frame];
    const amt = weights[this.clip.header.overheadSwitch || ''] || 0;
    if (amt <= 0 || amt >= 1) return val;
    const t = Math.min(1, Math.min(amt, 1 - amt) / 0.29);
    return val * (1 - t * t * (3 - 2 * t));
  }

  hold(jointIdx, pos, quat) {
    const k = 12 * jointIdx;
    pos.set(this.now[k + 3], this.now[k + 7], this.now[k + 11]);
    extractQuat(this.now, k, quat);
  }

  pose(frame, weights = { good: 1 }) {
    const { joints, now, ends, places } = this;
    const n = joints.length;
    now.fill(0);
    ends.fill(0);
    places.fill(0);
    this.bar.set(0, 0, 0);
    let total = 0;
    for (const [mode, weight] of Object.entries(weights)) {
      if (!(weight > 0)) continue;
      const path = this.paths.get(mode) || this.paths.get('good');
      const x = this.depthAt(mode, frame, weights) * (path.keys - 1);
      const key = Math.min(Math.floor(x), path.keys - 2);
      const t = x - key;
      for (let i = 0; i < n; i++) {
        const a = 12 * (n * key + i);
        const b = a + 12 * n;
        const k = 12 * i;
        const pivot = joints[i].pivot;
        if (pivot && total === 0) {
          blendJoint(path.samples, a, path.samples, b, t, pivot, now, k);
        } else if (pivot) {
          blendJoint(path.samples, a, path.samples, b, t, pivot, _scratch12, 0);
          blendJoint(now, k, _scratch12, 0, weight / (total + weight), pivot, now, k);
        } else {
          for (let c = 0; c < 12; c++) {
            now[k + c] += weight * (path.samples[a + c] + t * (path.samples[b + c] - path.samples[a + c]));
          }
        }
      }
      total += weight;
      if (path.bar) {
        _va.fromArray(path.bar, 3 * key).lerp(_vb.fromArray(path.bar, 3 * key + 3), t);
        this.bar.addScaledVector(_va, weight);
      }
      if (path.parts) {
        const start = ends.length * key;
        for (let c = 0; c < ends.length; c++) {
          const a = path.parts[start + c];
          ends[c] += weight * (a + t * (path.parts[start + ends.length + c] - a));
        }
      }
      if (path.rigid) {
        const start = places.length * key;
        for (let c = 0; c < places.length; c++) {
          const a = path.rigid[start + c];
          places[c] += weight * (a + t * (path.rigid[start + places.length + c] - a));
        }
      }
      const ramp = this.ramps.get(mode);
      if (ramp) {
        const size = 12 * n;
        const progress = weight * (ramp.length / size - 1);
        const step = Math.min(Math.floor(progress), ramp.length / size - 2);
        for (let c = 0; c < size; c++) {
          const a = ramp[step * size + c];
          now[c] += a + (progress - step) * (ramp[(step + 1) * size + c] - a);
        }
      }
    }
    this._bend();
    this._shade();
  }

  _bend() {
    const { joints, now, real, dual, spans, bones, bind, arm, rest, points } = this;
    for (let i = 0; i < joints.length; i++) {
      const k = 12 * i;
      extractQuat(now, k, _qa).multiply(_qb.copy(joints[i].rest).conjugate());
      _va.set(now[k + 3], now[k + 7], now[k + 11]).sub(_vb.copy(joints[i].origin).applyQuaternion(_qa));
      _qa.toArray(real, 4 * i);
      _qb.set(_va.x / 2, _va.y / 2, _va.z / 2, 0).multiply(_qa).toArray(dual, 4 * i);
    }
    for (let i = 0, c = 0; i < spans.length; i++) {
      const end = c + spans[i];
      let x = 0, y = 0, z = 0;
      if (arm[i]) {
        let rx = 0, ry = 0, rz = 0, rw = 0, dx = 0, dy = 0, dz = 0, dw = 0;
        for (; c < end; c++) {
          const b = 4 * bones[c];
          let w = bind[4 * c + 3];
          if (rx * real[b] + ry * real[b + 1] + rz * real[b + 2] + rw * real[b + 3] < 0) w = -w;
          rx += w * real[b]; ry += w * real[b + 1]; rz += w * real[b + 2]; rw += w * real[b + 3];
          dx += w * dual[b]; dy += w * dual[b + 1]; dz += w * dual[b + 2]; dw += w * dual[b + 3];
        }
        const len = Math.hypot(rx, ry, rz, rw) || 1;
        _qa.set(rx / len, ry / len, rz / len, rw / len);
        _va.fromArray(rest, 3 * i).applyQuaternion(_qa);
        _qb.set(dx / len, dy / len, dz / len, dw / len).multiply(_qa.conjugate());
        x = _va.x + 2 * _qb.x;
        y = _va.y + 2 * _qb.y;
        z = _va.z + 2 * _qb.z;
      } else {
        for (; c < end; c++) {
          const k = 12 * bones[c];
          const bx = bind[4 * c], by = bind[4 * c + 1], bz = bind[4 * c + 2], w = bind[4 * c + 3];
          x += now[k] * bx + now[k + 1] * by + now[k + 2] * bz + now[k + 3] * w;
          y += now[k + 4] * bx + now[k + 5] * by + now[k + 6] * bz + now[k + 7] * w;
          z += now[k + 8] * bx + now[k + 9] * by + now[k + 10] * bz + now[k + 11] * w;
        }
      }
      points[3 * i] = x; points[3 * i + 1] = y; points[3 * i + 2] = z;
    }
  }

  _shade() {
    const { points: p, normals: n, triangles } = this;
    n.fill(0);
    for (let i = 0; i < triangles.length; i += 3) {
      const a = 3 * triangles[i], b = 3 * triangles[i + 1], c = 3 * triangles[i + 2];
      const ux = p[b] - p[a], uy = p[b + 1] - p[a + 1], uz = p[b + 2] - p[a + 2];
      const vx = p[c] - p[a], vy = p[c + 1] - p[a + 1], vz = p[c + 2] - p[a + 2];
      const x = uy * vz - uz * vy, y = uz * vx - ux * vz, z = ux * vy - uy * vx;
      n[a] += x; n[a + 1] += y; n[a + 2] += z;
      n[b] += x; n[b + 1] += y; n[b + 2] += z;
      n[c] += x; n[c + 1] += y; n[c + 2] += z;
    }
    for (let i = 0; i < n.length; i += 3) {
      const len = Math.hypot(n[i], n[i + 1], n[i + 2]) || 1;
      n[i] /= len; n[i + 1] /= len; n[i + 2] /= len;
    }
  }
}

// Smooth vertex paint spreading along skin surface (MIT)
function paintClipMuscles(skin, opacity) {
  const { triangles } = skin;
  const count = skin.points.length / 3;
  const weights = new Float32Array(count);
  const share = new Float32Array(count);
  let start = 0;
  skin.clip.header.counts.forEach((size, group) => {
    const t = Math.min(1, Math.max(0, group > 0 ? (opacity[group - 1] ?? 0) : 0));
    for (let i = start; i < start + size; i++) {
      weights[triangles[i]] += t;
      share[triangles[i]]++;
    }
    start += size;
  });
  for (let i = 0; i < count; i++) {
    share[i] = 1 / Math.max(1, share[i]);
    weights[i] *= share[i];
  }
  const next = new Float32Array(count);
  for (let pass = 0; pass < 4; pass++) {
    for (let i = 0; i < triangles.length; i += 3) {
      const sum = (weights[triangles[i]] + weights[triangles[i + 1]] + weights[triangles[i + 2]]) / 3;
      next[triangles[i]] += sum;
      next[triangles[i + 1]] += sum;
      next[triangles[i + 2]] += sum;
    }
    for (let i = 0; i < count; i++) weights[i] = next[i] * share[i];
    next.fill(0);
  }
  return weights;
}

function paintMistakeSpot(skin, region, radius) {
  const { points: p, triangles, clip } = skin;
  const count = p.length / 3;
  const dist = new Float32Array(count).fill(Infinity);
  let frontier = [];
  for (const side of ['L', 'R']) {
    if (clip.has(region + side)) frontier.push(...clip.array(region + side, Uint16Array));
  }
  if (!frontier.length) return null;
  for (const i of frontier) dist[i] = 0;
  const edges = Array.from({ length: count }, () => []);
  for (let i = 0; i < triangles.length; i += 3) {
    const a = triangles[i], b = triangles[i + 1], c = triangles[i + 2];
    edges[a].push(b); edges[b].push(c); edges[c].push(a);
  }
  while (frontier.length) {
    const next = [];
    for (const a of frontier) {
      for (const b of edges[a]) {
        const d = dist[a] + Math.hypot(p[3 * a] - p[3 * b], p[3 * a + 1] - p[3 * b + 1], p[3 * a + 2] - p[3 * b + 2]);
        if (d < radius && d < dist[b]) {
          dist[b] = d;
          next.push(b);
        }
      }
    }
    frontier = next;
  }
  return dist.map((d) => Math.max(0, 1 - d / radius));
}

// ---------------- Standing Rest Pose Geometry Builder ----------------
function buildStandingRest(rig, sex) {
  const female = sex === 'female';
  const names = rig.header.joints;
  const joints = names.map((nm) => makeJointDef(nm, `body-palm-${sex}`, names.includes('spine')));
  const spans = rig.array('spans', Uint8Array);
  const bones = rig.array('bones', Uint8Array);
  const bind = rig.floats('bind');
  const weld = rig.array('weld', Uint16Array);
  const indices = rig.array('indices', Uint16Array);
  const uv = rig.array('uv', Uint16Array);

  const nVerts = spans.length;
  const seamless = new Float32Array(nVerts * 3);
  for (let i = 0, c = 0; i < nVerts; i++) {
    _va.set(0, 0, 0);
    for (let j = 0; j < spans[i]; j++, c++) {
      const joint = joints[bones[c]];
      const w = bind[4 * c + 3];
      _va.add(_vb.fromArray(bind, 4 * c).applyQuaternion(joint.rest)).addScaledVector(joint.origin, w);
    }
    _va.toArray(seamless, 3 * i);
  }

  // Smooth vertex normals on seamless skin
  const normals = new Float32Array(nVerts * 3);
  for (let i = 0; i < indices.length; i += 3) {
    const a = 3 * weld[indices[i]], b = 3 * weld[indices[i + 1]], c = 3 * weld[indices[i + 2]];
    const ux = seamless[b] - seamless[a], uy = seamless[b + 1] - seamless[a + 1], uz = seamless[b + 2] - seamless[a + 2];
    const vx = seamless[c] - seamless[a], vy = seamless[c + 1] - seamless[a + 1], vz = seamless[c + 2] - seamless[a + 2];
    const x = uy * vz - uz * vy, y = uz * vx - ux * vz, z = ux * vy - uy * vx;
    normals[a] += x; normals[a + 1] += y; normals[a + 2] += z;
    normals[b] += x; normals[b + 1] += y; normals[b + 2] += z;
    normals[c] += x; normals[c + 1] += y; normals[c + 2] += z;
  }
  for (let i = 0; i < normals.length; i += 3) {
    const l = Math.hypot(normals[i], normals[i + 1], normals[i + 2]) || 1;
    normals[i] /= l; normals[i + 1] /= l; normals[i + 2] /= l;
  }

  const drawCount = weld.length;
  const posDraw = new Float32Array(drawCount * 3);
  const nrmDraw = new Float32Array(drawCount * 3);
  for (let i = 0; i < drawCount; i++) {
    const s = 3 * weld[i];
    posDraw[3 * i] = seamless[s]; posDraw[3 * i + 1] = seamless[s + 1]; posDraw[3 * i + 2] = seamless[s + 2];
    nrmDraw[3 * i] = normals[s]; nrmDraw[3 * i + 1] = normals[s + 1]; nrmDraw[3 * i + 2] = normals[s + 2];
  }

  const geom = new THREE.BufferGeometry();
  geom.setAttribute('position', new THREE.BufferAttribute(posDraw, 3));
  geom.setAttribute('normal', new THREE.BufferAttribute(nrmDraw, 3));
  geom.setAttribute('uv', new THREE.BufferAttribute(uv, 2, true));
  geom.setAttribute('mColor', new THREE.BufferAttribute(new Float32Array(drawCount * 3), 3));
  geom.setAttribute('mGlow', new THREE.BufferAttribute(new Float32Array(drawCount), 1));
  geom.setIndex(new THREE.BufferAttribute(indices, 1));
  return { geom, weld, seamless, indices, height: female ? 1.71 : 1.82 };
}

// ---------------- Equipment & Ground Stage Helpers ----------------
function buildEquipmentMesh(asset) {
  const geom = new THREE.BufferGeometry();
  geom.setAttribute('position', new THREE.BufferAttribute(asset.floats('positions'), 3));
  geom.setAttribute('normal', new THREE.BufferAttribute(asset.floats('normals'), 3));
  geom.setIndex(new THREE.BufferAttribute(asset.array('indices', Uint16Array), 1));
  let start = 0;
  const mats = asset.header.colors.map((c, i) => {
    geom.addGroup(start, asset.header.counts[i], i);
    start += asset.header.counts[i];
    // Darken bright gym grays slightly so equipment sits naturally in the Solo Leveling obsidian gym
    const col = new THREE.Color(c);
    const hsl = {};
    col.getHSL(hsl);
    if (hsl.s < 0.15 && hsl.l > 0.5) {
      col.setHSL(0.58, 0.22, Math.max(0.20, hsl.l * 0.42));
    } else if (hsl.l > 0.25) {
      col.multiplyScalar(0.68);
    }
    return new THREE.MeshStandardMaterial({
      color: col,
      roughness: hsl.s < 0.15 ? 0.34 : 0.68,
      metalness: hsl.s < 0.15 ? 0.55 : 0.12,
      side: THREE.DoubleSide,
    });
  });
  return new THREE.Mesh(geom, mats);
}

function buildPrimitive([shape, width, depth, color]) {
  const geom = shape === 0
    ? new THREE.CylinderGeometry(0.5, 0.5, 1, 24)
    : shape === 1
      ? new THREE.BoxGeometry()
      : new THREE.SphereGeometry(0.5, 24, 16);
  const col = new THREE.Color(color).multiplyScalar(0.52);
  const mesh = new THREE.Mesh(geom, new THREE.MeshStandardMaterial({ color: col, roughness: 0.48, metalness: 0.35 }));
  mesh.scale.set(width, 1, depth);
  return mesh;
}

const _up = new THREE.Vector3(0, 1, 0);
const _head = new THREE.Vector3();
const _tail = new THREE.Vector3();
function stretchPart(mesh, ends, at) {
  _tail.set(ends[at], ends[at + 1], ends[at + 2]);
  _head.set(ends[at + 3], ends[at + 4], ends[at + 5]);
  const len = _tail.distanceTo(_head);
  mesh.visible = len > 0.0001;
  if (!mesh.visible) return;
  mesh.position.lerpVectors(_tail, _head, 0.5);
  mesh.scale.y = len;
  mesh.quaternion.setFromUnitVectors(_up, _head.sub(_tail).divideScalar(len));
}

function placeRigid(mesh, at, i) {
  mesh.position.set(at[i], at[i + 1], at[i + 2]);
  mesh.quaternion.set(at[i + 3], at[i + 4], at[i + 5], at[i + 6]).normalize();
}

function buildContactShadows(spots) {
  const canvas = document.createElement('canvas');
  canvas.width = canvas.height = 512;
  const ctx = canvas.getContext('2d');
  for (const [x, z, r, op] of spots) {
    const cx = (x + 1.5) * (512 / 3.0);
    const cy = (z + 1.5) * (512 / 3.0);
    const rad = Math.max(12, r * (512 / 3.0));
    const g = ctx.createRadialGradient(cx, cy, 0, cx, cy, rad);
    g.addColorStop(0, `rgba(0, 0, 0, ${Math.min(0.85, op * 1.45)})`);
    g.addColorStop(1, 'rgba(0, 0, 0, 0)');
    ctx.fillStyle = g;
    ctx.fillRect(0, 0, 512, 512);
  }
  const tex = new THREE.CanvasTexture(canvas);
  const mesh = new THREE.Mesh(
    new THREE.PlaneGeometry(3.0, 3.0),
    new THREE.MeshBasicMaterial({ map: tex, transparent: true, depthWrite: false })
  );
  mesh.rotation.x = -Math.PI / 2;
  mesh.position.y = 0.003;
  return mesh;
}

function createGroundedFloor() {
  const group = new THREE.Group();
  // Solid dark reflective obsidian mat floor at y = 0 so hands/feet/benches visibly sit ON the ground
  const floorTexCanvas = document.createElement('canvas');
  floorTexCanvas.width = floorTexCanvas.height = 512;
  const ctx = floorTexCanvas.getContext('2d');
  const bg = ctx.createRadialGradient(256, 256, 12, 256, 256, 256);
  bg.addColorStop(0, 'rgba(14, 29, 52, 0.92)');
  bg.addColorStop(0.55, 'rgba(7, 13, 26, 0.88)');
  bg.addColorStop(1, 'rgba(3, 5, 10, 0.0)');
  ctx.fillStyle = bg;
  ctx.fillRect(0, 0, 512, 512);

  // Subtle holographic perspective grid lines
  ctx.strokeStyle = 'rgba(0, 229, 255, 0.14)';
  ctx.lineWidth = 1.2;
  for (let i = 0; i <= 16; i++) {
    const p = i * 32;
    ctx.beginPath(); ctx.moveTo(p, 0); ctx.lineTo(p, 512); ctx.stroke();
    ctx.beginPath(); ctx.moveTo(0, p); ctx.lineTo(512, p); ctx.stroke();
  }
  // Concentric Solo System scanner rings
  for (const [rad, alpha, w] of [[95, 0.42, 2.2], [155, 0.24, 1.4], [218, 0.14, 1.0]]) {
    ctx.strokeStyle = `rgba(0, 229, 255, ${alpha})`;
    ctx.lineWidth = w;
    ctx.beginPath();
    ctx.arc(256, 256, rad, 0, Math.PI * 2);
    ctx.stroke();
  }

  const map = new THREE.CanvasTexture(floorTexCanvas);
  map.anisotropy = 4;
  const disc = new THREE.Mesh(
    new THREE.PlaneGeometry(4.4, 4.4),
    new THREE.MeshBasicMaterial({ map, transparent: true, depthWrite: false })
  );
  disc.rotation.x = -Math.PI / 2;
  disc.position.y = -0.001;
  group.add(disc);
  return group;
}

// ---------------- Main Solo 3D Viewer Controller ----------------
const canvas = document.getElementById('glCanvas');
const canvas2d = document.getElementById('canvas2d');
const calloutSvg = document.getElementById('calloutSvg');
const calloutLayer = document.getElementById('calloutLayer');
const mistakeDock = document.getElementById('mistakeDock');
const loadingBadge = document.getElementById('loadingBadge');

const lib = new AssetLibrary('./ttf');
const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, alpha: true, powerPreference: 'high-performance' });
renderer.setPixelRatio(Math.min(2, window.devicePixelRatio || 1));
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.18;

const scene = new THREE.Scene();
const camera = new THREE.PerspectiveCamera(28, 1, 0.08, 80);

// Studio 3-point + Solo Leveling cyan rim lighting so EVERY muscle belly & striation pops!
scene.add(new THREE.HemisphereLight(0xdbeafe, 0x1e293b, 1.35));
const keyLight = new THREE.DirectionalLight(0xf8fafc, 2.2);
keyLight.position.set(-2.2, 4.4, 3.6);
scene.add(keyLight);
const fillLight = new THREE.DirectionalLight(0x7dd3fc, 1.15);
fillLight.position.set(2.8, 2.2, 1.8);
scene.add(fillLight);
const rimLight = new THREE.DirectionalLight(0x38bdf8, 1.45);
rimLight.position.set(0.5, 2.6, -3.4);
scene.add(rimLight);
const underRim = new THREE.DirectionalLight(0xa855f7, 0.55);
underRim.position.set(-1.5, 0.4, -2.0);
scene.add(underRim);

const floorGroup = createGroundedFloor();
scene.add(floorGroup);

// Ambient floating cyan mana particles
const particleGeo = new THREE.BufferGeometry();
const pPos = new Float32Array(42 * 3);
for (let i = 0; i < 42; i++) {
  const a = Math.random() * Math.PI * 2;
  const r = 0.55 + Math.random() * 1.1;
  pPos[3 * i] = Math.cos(a) * r;
  pPos[3 * i + 1] = 0.1 + Math.random() * 2.1;
  pPos[3 * i + 2] = Math.sin(a) * r;
}
particleGeo.setAttribute('position', new THREE.BufferAttribute(pPos, 3));
const particles = new THREE.Points(
  particleGeo,
  new THREE.PointsMaterial({ color: 0x00e5ff, size: 0.022, transparent: true, opacity: 0.45, depthWrite: false })
);
scene.add(particles);

const controls = new OrbitControls(camera, canvas);
controls.enablePan = false;
controls.enableDamping = true;
controls.dampingFactor = 0.08;
controls.minPolarAngle = 0.18;
controls.maxPolarAngle = Math.PI / 2 - 0.02; // Keep camera cleanly above the floor!
controls.minDistance = 1.25;
controls.maxDistance = 8.5;

const skinTextures = new Map();
async function getSkinTexture(sex) {
  if (!skinTextures.has(sex)) {
    const p = new THREE.TextureLoader().loadAsync(lib.skinUrl(sex)).then((tex) => {
      tex.colorSpace = THREE.SRGBColorSpace;
      tex.flipY = false;
      tex.anisotropy = 4;
      tex.needsUpdate = true;
      return tex;
    });
    skinTextures.set(sex, p);
  }
  return skinTextures.get(sex);
}

// Custom shader material for Home Standing 20-Muscle Anatomy (preserves crisp anatomical striations!)
function createHomeMuscleMaterial(map, uniforms) {
  const mat = new THREE.MeshStandardMaterial({
    map,
    color: 0xd0dce8,
    roughness: 0.52,
    metalness: 0.08,
    side: THREE.DoubleSide,
  });
  mat.onBeforeCompile = (shader) => {
    shader.uniforms.uXray = uniforms.uXray;
    shader.uniforms.uTime = uniforms.uTime;
    shader.vertexShader = shader.vertexShader
      .replace('#include <common>', '#include <common>\nattribute vec3 mColor;\nattribute float mGlow;\nvarying vec3 vMColor;\nvarying float vMGlow;\nvarying vec3 vWorldPos;')
      .replace('#include <begin_vertex>', '#include <begin_vertex>\nvMColor = mColor;\nvMGlow = mGlow;')
      .replace('#include <worldpos_vertex>', '#include <worldpos_vertex>\nvWorldPos = (modelMatrix * vec4(transformed, 1.0)).xyz;');
    shader.fragmentShader = shader.fragmentShader
      .replace('#include <common>', '#include <common>\nvarying vec3 vMColor;\nvarying float vMGlow;\nvarying vec3 vWorldPos;\nuniform float uXray;\nuniform float uTime;')
      .replace(
        '#include <map_fragment>',
        `#include <map_fragment>
        // Enhance sculpted fiber contrast baked into the anatomy map
        float fiber = clamp((diffuseColor.r - 0.55) * 1.85 + 0.58, 0.16, 1.0);
        vec3 baseBody = mix(vec3(0.40, 0.46, 0.54) * (0.48 + 0.68 * fiber), vec3(0.08, 0.13, 0.21) * (0.45 + 0.72 * fiber), uXray);
        float pulse = 0.88 + 0.12 * sin(uTime * 2.8 - vWorldPos.y * 5.0);
        vec3 activeCol = vMColor * (0.42 + 0.78 * fiber) * pulse;
        float glowAmt = clamp(vMGlow, 0.0, 1.0);
        diffuseColor.rgb = mix(baseBody, activeCol, glowAmt * mix(0.86, 0.94, uXray));`
      )
      .replace(
        '#include <emissivemap_fragment>',
        `#include <emissivemap_fragment>
        float scanWave = smoothstep(0.08, 0.0, abs(fract(uTime * 0.22) * 1.9 - vWorldPos.y));
        totalEmissiveRadiance += vMColor * vMGlow * (0.28 + 0.22 * uXray);
        totalEmissiveRadiance += vec3(0.0, 0.85, 1.0) * scanWave * (0.10 + 0.16 * uXray);`
      );
  };
  return mat;
}

// Custom shader material for Grounded Exercise Clips
function createClipMuscleMaterial(map, paintUniforms) {
  const mat = new THREE.MeshStandardMaterial({
    map,
    color: 0xd0dce8,
    roughness: 0.50,
    metalness: 0.08,
    side: THREE.DoubleSide,
  });
  mat.onBeforeCompile = (shader) => {
    for (const [k, u] of Object.entries(paintUniforms)) shader.uniforms['p_' + k] = u;
    shader.vertexShader = shader.vertexShader
      .replace('#include <common>', '#include <common>\nattribute float paint;\nvarying float vPaint;')
      .replace('#include <begin_vertex>', '#include <begin_vertex>\nvPaint = paint;');
    shader.fragmentShader = shader.fragmentShader
      .replace('#include <common>', '#include <common>\nvarying float vPaint;\nuniform vec3 p_tint;\nuniform float p_most;\nuniform float p_xray;')
      .replace(
        '#include <map_fragment>',
        `#include <map_fragment>
        float fiber = clamp((diffuseColor.r - 0.55) * 1.85 + 0.58, 0.16, 1.0);
        vec3 baseBody = mix(vec3(0.42, 0.48, 0.56) * (0.50 + 0.68 * fiber), vec3(0.09, 0.14, 0.23) * (0.45 + 0.72 * fiber), p_xray);
        float mark = smoothstep(0.0, 1.0, clamp(vPaint, 0.0, 1.0));
        vec3 litMuscle = p_tint * (0.44 + 0.76 * fiber);
        diffuseColor.rgb = mix(baseBody, litMuscle, mark * p_most);`
      )
      .replace(
        '#include <emissivemap_fragment>',
        `#include <emissivemap_fragment>
        float eMark = smoothstep(0.0, 1.0, clamp(vPaint, 0.0, 1.0));
        totalEmissiveRadiance += p_tint * eMark * (0.28 + 0.18 * p_xray);`
      );
  };
  return mat;
}

// ---------------- Viewer State ----------------
let state = {
  mode: 'targets',
  clothMode: 'anatomy', // 'anatomy' | 'suit' (suit = X-Ray dark obsidian stealth mode)
  sex: 'male',
  exercise: 'idle',
  slowMo: false,
  mode2D: false,
  prMode: false,
  showCallouts: true,
  primary: ['chest', 'upper_chest', 'front_delts', 'triceps', 'upper_abs', 'obliques'],
  secondary: ['side_delts', 'serratus', 'lower_abs', 'forearms'],
  completed: [],
  recoveryMap: {},
  calloutsFront: [],
  calloutsBack: [],
};

let activeMode = null; // 'home' | 'clip'
let activeKey = '';
let loadAbort = null;
let rootGroup = null;

// Home state
let homeData = null; // { rest, mesh, muscleMap, uniforms }
const homeUniforms = {
  uXray: { value: 0.0 },
  uTime: { value: 0.0 },
};

// Clip state
let clipData = null; // { skin, body, props, parts, rigid, entry, weights, mistake, wrong, change, clock, running }
const clipPaint = {
  tint: { value: HEX.cyan.clone() },
  most: { value: 0.88 },
  xray: { value: 0.0 },
};

let cameraGoal = null;
let lastTime = 0;

function clearStage() {
  if (!rootGroup) return;
  scene.remove(rootGroup);
  rootGroup.traverse((obj) => {
    if (obj instanceof THREE.Mesh) {
      obj.geometry?.dispose();
      const mats = Array.isArray(obj.material) ? obj.material : [obj.material];
      mats.forEach((m) => m?.dispose());
    }
  });
  rootGroup = null;
  homeData = null;
  clipData = null;
}

function getMuscleColorAndGlow(mName) {
  if (state.mode === 'recovery') {
    const rec = state.recoveryMap?.[mName] ?? 90;
    if (rec < 55) return [HEX.crimson, 0.95];
    if (rec < 80) return [HEX.amber, 0.85];
    return [HEX.emerald, 0.55];
  }
  if ((state.completed || []).includes(mName)) return [HEX.violet, 0.96];
  if ((state.primary || []).includes(mName)) return [state.prMode ? HEX.violet : HEX.cyan, 1.0];
  if ((state.secondary || []).includes(mName)) return [HEX.sky, 0.62];
  return [HEX.neutral, 0.0];
}

function paintHomeMuscles() {
  if (!homeData) return;
  const { rest, muscleMap } = homeData;
  const { geom, weld } = rest;
  const mCol = geom.getAttribute('mColor');
  const mGlow = geom.getAttribute('mGlow');
  const lutCol = MUSCLE_NAMES.map((nm) => getMuscleColorAndGlow(nm));
  for (let i = 0; i < weld.length; i++) {
    const mid = muscleMap[weld[i]] || 0;
    const [col, glow] = lutCol[mid];
    mCol.setXYZ(i, col.r, col.g, col.b);
    mGlow.setX(i, glow);
  }
  mCol.needsUpdate = true;
  mGlow.needsUpdate = true;
  homeUniforms.uXray.value = state.clothMode === 'suit' ? 1.0 : 0.0;
}

async function loadHomeAnatomy(sex) {
  loadAbort?.abort();
  const ctrl = (loadAbort = new AbortController());
  const key = `home_${sex}`;
  if (activeKey === key && homeData) {
    paintHomeMuscles();
    return;
  }
  loadingBadge.style.display = 'block';
  try {
    const [rig, tex, mmap] = await Promise.all([
      lib.rig(`body-palm-${sex}`),
      getSkinTexture(sex),
      lib.muscleMap(sex),
    ]);
    if (ctrl.signal.aborted) return;
    clearStage();
    const rest = buildStandingRest(rig, sex);
    const group = new THREE.Group();
    const mesh = new THREE.Mesh(rest.geom, createHomeMuscleMaterial(tex, homeUniforms));
    mesh.frustumCulled = false;
    group.add(mesh);
    // Grounded foot contact shadows on y = 0
    group.add(buildContactShadows([[-0.11, 0.0, 0.22, 0.68], [0.11, 0.0, 0.22, 0.68]]));
    scene.add(group);
    rootGroup = group;
    homeData = { rest, mesh, muscleMap: mmap };
    activeMode = 'home';
    activeKey = key;
    mistakeDock.style.display = 'none';
    paintHomeMuscles();

    const h = rest.height;
    controls.target.set(0, h * 0.50, 0);
    camera.position.set(0, h * 0.54, 4.15);
    camera.lookAt(controls.target);
    controls.autoRotate = false;
    cameraGoal = null;
    updateCallouts();
  } catch (err) {
    console.error('Home load error:', err);
  } finally {
    loadingBadge.style.display = 'none';
  }
}

function renderMistakeDock(entry) {
  const mistakes = entry?.mistakes || [];
  if (!mistakes.length || activeMode !== 'clip') {
    mistakeDock.style.display = 'none';
    return;
  }
  mistakeDock.style.display = 'flex';
  mistakeDock.innerHTML = '';

  const goodBtn = document.createElement('button');
  goodBtn.className = `m-pill good ${!clipData?.mistake ? 'active' : ''}`;
  goodBtn.textContent = '✓ Correct Form';
  goodBtn.onclick = () => selectMistake(null);
  mistakeDock.appendChild(goodBtn);

  for (const m of mistakes) {
    const btn = document.createElement('button');
    const isSel = clipData?.mistake?.id === m.id;
    btn.className = `m-pill bad ${isSel ? 'active' : ''}`;
    btn.textContent = `✕ ${m.label}`;
    btn.onclick = () => selectMistake(m);
    mistakeDock.appendChild(btn);
  }
}

function selectMistake(mistake) {
  if (!clipData) return;
  clipData.mistake = mistake;
  clipData.wrong = Boolean(mistake);
  const to = mistake ? mistake.id : 'good';
  clipData.change = { from: { ...clipData.weights }, to, time: 0 };
  repaintClip();
  renderMistakeDock(clipData.entry);

  // Smooth camera glide to mistake guide or home framing
  const hdr = clipData.skin.clip.header;
  const framing = mistake && hdr.guides?.[mistake.id] ? hdr.guides[mistake.id] : hdr.camera;
  if (framing) {
    cameraGoal = computeClipView(framing);
  }
}

function repaintClip() {
  if (!clipData) return;
  const { skin, body, entry, mistake, wrong } = clipData;
  const radius = mistake && skin.clip.header.guides?.[mistake.id]?.radius;
  const spot = mistake && radius ? paintMistakeSpot(skin, mistake.region, radius) : null;
  const shares = (entry?.muscles || []).map((m) => m.share ?? 0.8);
  const weights = spot || paintClipMuscles(skin, shares);

  if (spot) {
    clipPaint.tint.value.copy(wrong ? HEX.bad : HEX.good);
    clipPaint.most.value = 0.94;
  } else {
    clipPaint.tint.value.copy(state.prMode ? HEX.violet : HEX.cyan);
    clipPaint.most.value = 0.88;
  }
  clipPaint.xray.value = state.clothMode === 'suit' ? 1.0 : 0.0;

  const paintAttr = body.getAttribute('paint');
  for (let i = 0; i < skin.weld.length; i++) paintAttr.setX(i, weights[skin.weld[i]]);
  paintAttr.needsUpdate = true;
}

function computeClipView(framing) {
  const target = new THREE.Vector3(...framing.center);
  const dir = new THREE.Vector3(...framing.from).normalize();
  // Ensure elevation keeps camera cleanly above the grounded floor
  if (dir.y < 0.16) { dir.y = 0.22; dir.normalize(); }
  const tall = Math.max(framing.height * 1.18, (framing.width * 1.18) / Math.max(0.5, camera.aspect));
  const dist = tall / (2 * Math.tan(THREE.MathUtils.degToRad(camera.fov / 2)));
  return {
    target,
    pos: target.clone().addScaledVector(dir, Math.max(2.0, dist)),
  };
}

function updateClipFrame() {
  if (!clipData) return;
  const { skin, body, props, parts, rigid, weights } = clipData;
  const frameIdx = Math.floor(clipData.clock) % skin.frames;
  skin.pose(frameIdx, weights);

  const posArr = body.getAttribute('position').array;
  const nrmArr = body.getAttribute('normal').array;
  for (let i = 0; i < skin.weld.length; i++) {
    const k = 3 * skin.weld[i];
    posArr[3 * i] = skin.points[k];
    posArr[3 * i + 1] = skin.points[k + 1];
    posArr[3 * i + 2] = skin.points[k + 2];
    nrmArr[3 * i] = skin.normals[k];
    nrmArr[3 * i + 1] = skin.normals[k + 1];
    nrmArr[3 * i + 2] = skin.normals[k + 2];
  }
  body.getAttribute('position').needsUpdate = true;
  body.getAttribute('normal').needsUpdate = true;

  for (const [jointIdx, obj] of props) {
    if (jointIdx === null) obj.position.copy(skin.bar);
    else skin.hold(jointIdx, obj.position, obj.quaternion);
  }
  parts.forEach((p, i) => stretchPart(p, skin.ends, 6 * i));
  rigid.forEach((p, i) => placeRigid(p, skin.places, 7 * i));
}

async function loadExerciseClip(demoKey, sex) {
  loadAbort?.abort();
  const ctrl = (loadAbort = new AbortController());
  const key = `clip_${demoKey}_${sex}`;
  if (activeKey === key && clipData) {
    repaintClip();
    return;
  }
  loadingBadge.style.display = 'block';
  try {
    const cat = await lib.catalog();
    const entry = cat[demoKey] || cat.pushup;
    const clip = await lib.clip(entry.id, sex, ctrl.signal);
    const { rig, prop, stationary, pieces = [], rigid = [] } = clip.header;
    const [bones, moving, fixed, tex, ...machines] = await Promise.all([
      lib.rig(rig),
      prop ? lib.equipment(prop) : null,
      stationary ? lib.equipment(stationary) : null,
      getSkinTexture(sex),
      ...[...pieces.map(([nm]) => nm), ...rigid].map((nm) => lib.equipment(nm)),
    ]);
    if (ctrl.signal.aborted) return;

    clearStage();
    const skin = new SkinnedClip(clip, bones);
    const group = new THREE.Group();
    const body = new THREE.BufferGeometry();
    const count = skin.weld.length;
    body.setAttribute('position', new THREE.BufferAttribute(new Float32Array(count * 3), 3));
    body.setAttribute('normal', new THREE.BufferAttribute(new Float32Array(count * 3), 3));
    body.setAttribute('paint', new THREE.BufferAttribute(new Float32Array(count), 1));
    body.setAttribute('uv', new THREE.BufferAttribute(bones.array('uv', Uint16Array), 2, true));
    body.setIndex(new THREE.BufferAttribute(skin.indices, 1));
    const figure = new THREE.Mesh(body, createClipMuscleMaterial(tex, clipPaint));
    figure.frustumCulled = false;
    group.add(figure);

    if (fixed) group.add(buildEquipmentMesh(fixed));
    const props = [];
    if (moving) {
      const m = buildEquipmentMesh(moving);
      const joints = skin.propJoints.length ? skin.propJoints : [null];
      joints.forEach((j, idx) => props.push([j, idx ? m.clone() : m]));
      group.add(...props.map(([, o]) => o));
    }
    const parts = [];
    for (const part of clip.header.parts || []) {
      const m = buildPrimitive(part);
      group.add(m);
      if (part.length === 4) parts.push(m);
      else stretchPart(m, part, 4);
    }
    const rigidMeshes = [];
    machines.forEach((asset, idx) => {
      const m = buildEquipmentMesh(asset);
      if (idx < pieces.length) placeRigid(m, pieces[idx].slice(1), 0);
      else rigidMeshes.push(m);
      group.add(m);
    });
    if (clip.header.shadows) {
      group.add(buildContactShadows(clip.header.shadows));
    }

    scene.add(group);
    rootGroup = group;
    clipData = {
      skin, body, props, parts, rigid: rigidMeshes, entry,
      weights: { good: 1 }, mistake: null, wrong: false, change: null,
      clock: 0, running: true,
    };
    activeMode = 'clip';
    activeKey = key;

    const v = computeClipView(clip.header.camera);
    controls.target.copy(v.target);
    camera.position.copy(v.pos);
    camera.lookAt(v.target);
    controls.autoRotate = false;
    cameraGoal = null;

    updateClipFrame();
    repaintClip();
    renderMistakeDock(entry);
    calloutLayer.innerHTML = '';
    calloutSvg.innerHTML = '';
  } catch (err) {
    console.error('Clip load error:', err);
  } finally {
    loadingBadge.style.display = 'none';
  }
}

// ---------------- Floating 3D-to-2D Callouts on Home Screen ----------------
function updateCallouts() {
  if (activeMode !== 'home' || !state.showCallouts || !homeData) {
    calloutLayer.innerHTML = '';
    calloutSvg.innerHTML = '';
    return;
  }
  const camZ = camera.position.z - controls.target.z;
  const isBack = camZ < 0;
  const list = isBack ? (state.calloutsBack || []) : (state.calloutsFront || []);
  const w = canvas.clientWidth, h = canvas.clientHeight;
  if (!w || !h) return;

  calloutLayer.innerHTML = '';
  calloutSvg.innerHTML = '';
  const scaleY = homeData.rest.height / 1.82;

  list.forEach((item, idx) => {
    const rawA = ANCHORS_MALE[item.key] || [0.1, 1.2, 0.1];
    const sideSign = idx % 2 === 0 ? -1 : 1;
    const world = new THREE.Vector3(rawA[0] * sideSign, rawA[1] * scaleY, rawA[2]);
    const proj = world.clone().project(camera);
    const ax = (proj.x * 0.5 + 0.5) * w;
    const ay = (-proj.y * 0.5 + 0.5) * h;

    const chipX = sideSign < 0 ? 10 : w - 122;
    const chipY = Math.max(14, Math.min(h - 76, (item.yPct || 0.3) * h));
    const col = item.color || '#00e5ff';

    const chip = document.createElement('div');
    chip.className = 'callout-chip';
    chip.style.left = `${chipX}px`;
    chip.style.top = `${chipY}px`;
    chip.style.borderColor = col;
    chip.innerHTML = `<div class="callout-lbl" style="color:${col}">${item.lbl}</div><div class="callout-sub">${item.sub}</div>`;
    chip.onclick = () => emitMuscleTap(item.key);
    calloutLayer.appendChild(chip);

    const lineX = sideSign < 0 ? chipX + 110 : chipX;
    const lineY = chipY + 18;
    const line = document.createElementNS('http://www.w3.org/2000/svg', 'line');
    line.setAttribute('x1', lineX); line.setAttribute('y1', lineY);
    line.setAttribute('x2', ax); line.setAttribute('y2', ay);
    line.setAttribute('stroke', col);
    line.setAttribute('stroke-width', '1.15');
    line.setAttribute('stroke-opacity', '0.55');
    line.setAttribute('stroke-dasharray', '3 3');
    calloutSvg.appendChild(line);

    const dot = document.createElementNS('http://www.w3.org/2000/svg', 'circle');
    dot.setAttribute('cx', ax); dot.setAttribute('cy', ay); dot.setAttribute('r', '3.2');
    dot.setAttribute('fill', col);
    calloutSvg.appendChild(dot);
  });
}

// ---------------- 3D Raycast Tap Picking for All 20 Muscles ----------------
let downPt = [0, 0];
canvas.addEventListener('pointerdown', (e) => { downPt = [e.clientX, e.clientY]; cameraGoal = null; });
canvas.addEventListener('pointerup', (e) => {
  if (Math.hypot(e.clientX - downPt[0], e.clientY - downPt[1]) > 7) return;
  if (activeMode !== 'home' || !homeData) return;
  const rect = canvas.getBoundingClientRect();
  const ndc = new THREE.Vector2(
    ((e.clientX - rect.left) / rect.width) * 2 - 1,
    1 - ((e.clientY - rect.top) / rect.height) * 2
  );
  const ray = new THREE.Raycaster();
  ray.setFromCamera(ndc, camera);
  const hits = ray.intersectObject(homeData.mesh, false);
  if (!hits.length) return;
  const face = hits[0].face;
  if (!face) return;
  const { rest, muscleMap } = homeData;
  const mid = muscleMap[rest.weld[face.a]] || muscleMap[rest.weld[face.b]] || muscleMap[rest.weld[face.c]] || 0;
  if (mid > 0) emitMuscleTap(MUSCLE_NAMES[mid]);
});

function emitMuscleTap(muscleKey) {
  if (window.SoloChannel && window.SoloChannel.postMessage) {
    window.SoloChannel.postMessage(JSON.stringify({ type: 'muscleTap', muscle: muscleKey }));
  }
}

// ---------------- Clean 2D Biomechanics Fallback Canvas ----------------
function draw2DSchematic(tSec) {
  const ctx = canvas2d.getContext('2d');
  const dpr = Math.min(2, window.devicePixelRatio || 1);
  const w = canvas2d.clientWidth, h = canvas2d.clientHeight;
  if (!w || !h) return;
  if (canvas2d.width !== w * dpr || canvas2d.height !== h * dpr) {
    canvas2d.width = w * dpr; canvas2d.height = h * dpr;
  }
  ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
  ctx.clearRect(0, 0, w, h);

  // Ground line
  const gy = h * 0.78;
  ctx.strokeStyle = 'rgba(0, 229, 255, 0.35)';
  ctx.lineWidth = 2;
  ctx.beginPath(); ctx.moveTo(w * 0.1, gy); ctx.lineTo(w * 0.9, gy); ctx.stroke();

  // Project live 3D joint positions straight onto 2D side/front biomechanics schematic!
  if (clipData && clipData.skin) {
    const pts = clipData.skin.points;
    let minX = Infinity, maxX = -Infinity, minY = Infinity, maxY = -Infinity;
    for (let i = 0; i < pts.length; i += 3) {
      const z = pts[i + 2], y = pts[i + 1];
      if (z < minX) minX = z; if (z > maxX) maxX = z;
      if (y < minY) minY = y; if (y > maxY) maxY = y;
    }
    const span = Math.max(0.8, maxX - minX, maxY - minY);
    const scale = Math.min(w * 0.56, h * 0.58) / span;
    const cx = w * 0.5 - ((minX + maxX) * 0.5) * scale;
    const baseY = gy + minY * scale;

    // Draw clean biomechanical silhouette dots from actual grounded 3D vertices
    ctx.fillStyle = state.prMode ? 'rgba(168, 85, 247, 0.55)' : 'rgba(0, 229, 255, 0.55)';
    for (let i = 0; i < pts.length; i += 36) {
      const sx = cx + pts[i + 2] * scale;
      const sy = baseY - pts[i + 1] * scale;
      ctx.fillRect(sx, sy, 2, 2);
    }
    ctx.fillStyle = '#00e5ff';
    ctx.font = '700 11px -apple-system, sans-serif';
    ctx.textAlign = 'center';
    ctx.fillText(`2D BIOMECHANICAL SIDE PROJECTION · ${(clipData.entry?.name || state.exercise).toUpperCase()}`, w * 0.5, 28);
  }
}

// ---------------- Resize & Main Render Loop ----------------
function resize() {
  const w = canvas.clientWidth || window.innerWidth;
  const h = canvas.clientHeight || window.innerHeight;
  renderer.setSize(w, h, false);
  camera.aspect = w / h;
  camera.updateProjectionMatrix();
  if (activeMode === 'clip' && clipData) {
    const hdr = clipData.skin.clip.header;
    const framing = clipData.mistake && hdr.guides?.[clipData.mistake.id] ? hdr.guides[clipData.mistake.id] : hdr.camera;
    const v = computeClipView(framing);
    controls.target.copy(v.target);
    camera.position.copy(v.pos);
    camera.lookAt(v.target);
  }
  updateCallouts();
}
new ResizeObserver(resize).observe(canvas);
resize();

function animate(now) {
  requestAnimationFrame(animate);
  const dt = Math.min(0.05, lastTime ? (now - lastTime) / 1000 : 0.016);
  lastTime = now;
  const tSec = now * 0.001;
  homeUniforms.uTime.value = tSec;

  // Drift mana particles gently upward
  const pp = particleGeo.attributes.position.array;
  for (let i = 0; i < 42; i++) {
    pp[3 * i + 1] += dt * 0.09;
    if (pp[3 * i + 1] > 2.2) pp[3 * i + 1] = 0.05;
  }
  particleGeo.attributes.position.needsUpdate = true;

  // Smooth camera transition
  if (cameraGoal) {
    controls.target.lerp(cameraGoal.target, 0.12);
    camera.position.lerp(cameraGoal.pos, 0.12);
    if (camera.position.distanceTo(cameraGoal.pos) < 0.015) cameraGoal = null;
  }

  if (activeMode === 'clip' && clipData) {
    let dirty = false;
    if (clipData.change) {
      clipData.change.time += dt;
      const u = Math.min(1, clipData.change.time / 0.55);
      const e = u * u * (3 - 2 * u);
      const nextW = {};
      for (const [k, v] of Object.entries(clipData.change.from)) nextW[k] = v * (1 - e);
      nextW[clipData.change.to] = (nextW[clipData.change.to] || 0) + e;
      clipData.weights = u >= 1 ? { [clipData.change.to]: 1 } : nextW;
      if (u >= 1) clipData.change = null;
      dirty = true;
    }
    if (clipData.running) {
      const speed = state.slowMo ? 0.45 : 1.0;
      const rush = clipData.skin.rushes ? (clipData.weights.tempo || 0) : 0;
      const fps = clipData.skin.clip.header.fps || 30;
      const prevF = Math.floor(clipData.clock);
      clipData.clock = (clipData.clock + dt * fps * speed * (1 + rush)) % clipData.skin.frames;
      if (Math.floor(clipData.clock) !== prevF) dirty = true;
    }
    if (dirty) updateClipFrame();
  }

  controls.update();

  if (state.mode2D && activeMode === 'clip') {
    canvas.style.display = 'none';
    canvas2d.style.display = 'block';
    draw2DSchematic(tSec);
  } else {
    canvas.style.display = 'block';
    canvas2d.style.display = 'none';
    renderer.render(scene, camera);
    if (activeMode === 'home') updateCallouts();
  }
}
requestAnimationFrame(animate);

// ---------------- Flutter <-> WebView Bridge ----------------
function normalizeSex(raw) {
  return String(raw || '').toLowerCase().startsWith('f') ? 'female' : 'male';
}

window.SoloBridge = {
  setState(next) {
    state = { ...state, ...next };
    const sex = normalizeSex(state.sex);
    const ex = state.exercise || 'idle';
    if (ex === 'idle') {
      loadHomeAnatomy(sex);
    } else {
      loadExerciseClip(ex, sex);
    }
  },
  snapAngle(side) {
    if (!homeData) return;
    const h = homeData.rest.height;
    const dist = 4.15;
    const y = h * 0.54;
    const target = new THREE.Vector3(0, h * 0.50, 0);
    const pos = side === 'back'
      ? new THREE.Vector3(0, y, -dist)
      : side === 'left'
        ? new THREE.Vector3(-dist, y, 0)
        : side === 'right'
          ? new THREE.Vector3(dist, y, 0)
          : new THREE.Vector3(0, y, dist);
    cameraGoal = { target, pos };
  },
  selectMistake(id) {
    if (!clipData) return;
    if (!id) { selectMistake(null); return; }
    const found = (clipData.entry?.mistakes || []).find((m) => m.id === id);
    if (found) selectMistake(found);
  },
};

// Auto-boot cleanly when opened directly in a desktop browser for QA, and notify Flutter WebView
const params = new URLSearchParams(window.location.search);
if (params.has('exercise') || params.has('demo')) {
  window.SoloBridge.setState({
    exercise: params.get('exercise') || 'idle',
    sex: params.get('sex') || 'male',
    clothMode: params.get('cloth') || 'anatomy',
    mode: params.get('mode') || 'targets',
    showCallouts: params.get('callouts') !== '0',
  });
} else {
  loadHomeAnatomy('male');
}

if (window.SoloChannel && window.SoloChannel.postMessage) {
  window.SoloChannel.postMessage(JSON.stringify({ type: 'ready' }));
}

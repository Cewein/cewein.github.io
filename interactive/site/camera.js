// The viewer's camera: a free pose with an orbit pivot on its optical axis.
//
// Everything here is plain arithmetic on arrays -- no DOM, no GPU -- so
// viewer.js can drive it from whatever input device it likes, and the
// navigation can be tested without a browser window.
//
// Conventions are the capture's (OpenCV): +x right, +y down, +z forward, and a
// world->camera matrix stored row-major.  The pose is the camera centre `eye`
// and the three rows of that rotation, `right`, `down`, `fwd`; the pivot is not
// stored but implied, `eye + fwd * dist`, so no operation can leave the camera
// looking past the point it orbits.
//
// Every drag follows one rule: what is under the cursor moves with the cursor.
// Orbiting turns the scene the way the hand moves, panning keeps the pivot's
// depth plane pinned to the pointer, and the wheel zooms about the pointer.

// ---------------------------------------------------------------- vec helpers
export const sub = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]];
export const add = (a, b) => [a[0] + b[0], a[1] + b[1], a[2] + b[2]];
export const mul = (a, s) => [a[0] * s, a[1] * s, a[2] * s];
export const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
export const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
export const norm = (a) => { const l = Math.hypot(...a) || 1; return mul(a, 1 / l); };
const lerp = (a, b, t) => add(a, mul(sub(b, a), t));
const clamp = (x, lo, hi) => Math.max(lo, Math.min(hi, x));

/** `v` turned by `angle` about the unit `axis` (right-handed). */
function rotate(v, axis, angle) {
  const c = Math.cos(angle), s = Math.sin(angle);
  return add(add(mul(v, c), mul(cross(axis, v), s)), mul(axis, dot(axis, v) * (1 - c)));
}

/** Camera centre and camera->world map of a capture camera, from its w2c. */
export function poseOf(cam) {
  const m = cam.w2c;
  const R = [[m[0], m[1], m[2]], [m[4], m[5], m[6]], [m[8], m[9], m[10]]];
  const t = [m[3], m[7], m[11]];
  const eye = [-(R[0][0] * t[0] + R[1][0] * t[1] + R[2][0] * t[2]),
               -(R[0][1] * t[0] + R[1][1] * t[1] + R[2][1] * t[2]),
               -(R[0][2] * t[0] + R[1][2] * t[1] + R[2][2] * t[2])];
  // p_world = R^T p_cam + eye
  const toWorld = (d) => [
    R[0][0] * d[0] + R[1][0] * d[1] + R[2][0] * d[2] + eye[0],
    R[0][1] * d[0] + R[1][1] * d[1] + R[2][1] * d[2] + eye[1],
    R[0][2] * d[0] + R[1][2] * d[1] + R[2][2] * d[2] + eye[2],
  ];
  return { eye, toWorld, right: R[0], down: R[1], fwd: R[2] };
}

// ------------------------------------------------------------- rotations
// Only the glide between two poses needs these: a rotation is interpolated as
// a quaternion, since blending two matrices entry by entry shears the view.
function quatFromRows(r, d, f) {
  const tr = r[0] + d[1] + f[2];
  if (tr > 0) {
    const s = Math.sqrt(tr + 1) * 2;
    return [s / 4, (f[1] - d[2]) / s, (r[2] - f[0]) / s, (d[0] - r[1]) / s];
  }
  if (r[0] > d[1] && r[0] > f[2]) {
    const s = Math.sqrt(1 + r[0] - d[1] - f[2]) * 2;
    return [(f[1] - d[2]) / s, s / 4, (r[1] + d[0]) / s, (r[2] + f[0]) / s];
  }
  if (d[1] > f[2]) {
    const s = Math.sqrt(1 + d[1] - r[0] - f[2]) * 2;
    return [(r[2] - f[0]) / s, (r[1] + d[0]) / s, s / 4, (d[2] + f[1]) / s];
  }
  const s = Math.sqrt(1 + f[2] - r[0] - d[1]) * 2;
  return [(d[0] - r[1]) / s, (r[2] + f[0]) / s, (d[2] + f[1]) / s, s / 4];
}

function rowsFromQuat([w, x, y, z]) {
  return {
    right: [1 - 2 * (y * y + z * z), 2 * (x * y - w * z), 2 * (x * z + w * y)],
    down: [2 * (x * y + w * z), 1 - 2 * (x * x + z * z), 2 * (y * z - w * x)],
    fwd: [2 * (x * z - w * y), 2 * (y * z + w * x), 1 - 2 * (x * x + y * y)],
  };
}

function slerp(a, b, t) {
  let c = a[0] * b[0] + a[1] * b[1] + a[2] * b[2] + a[3] * b[3];
  // q and -q are the same rotation; take the short way round.
  const sign = c < 0 ? -1 : 1;
  c = Math.min(Math.abs(c), 1);
  const th = Math.acos(c);
  const sa = th > 1e-5 ? Math.sin((1 - t) * th) / Math.sin(th) : 1 - t;
  const sb = th > 1e-5 ? Math.sin(t * th) / Math.sin(th) : t;
  const q = a.map((v, i) => v * sa + b[i] * sb * sign);
  const l = Math.hypot(...q) || 1;
  return q.map((v) => v / l);
}

// ------------------------------------------------------------------- camera
// Orbiting stops this short of straight up or down, where "turn about the
// vertical" and "roll" become the same motion and the view would spin.
const MAX_ELEVATION = 88 * Math.PI / 180;

export class FreeCamera {
  constructor(meta) {
    const cams = meta.cameras;
    this.scenePivot = meta.pivot.slice();
    this.sceneRadius = meta.sceneRadius;
    // The wheel and the keys never move slower than this fraction of the scene
    // allows, or a zoom would stall as the eye reaches the pivot.
    this.minDist = meta.sceneRadius * 1e-3;
    this.minReach = meta.sceneRadius * 0.05;

    // Which way is down: the mean of the rig's image-down axes.  One camera's
    // own axis tilts the whole orbit by however that camera was mounted.
    let sum = [0, 0, 0];
    for (const c of cams) sum = add(sum, norm([c.w2c[4], c.w2c[5], c.w2c[6]]));
    const c0 = cams[0];
    this.worldDown = Math.hypot(...sum) > 0.2 * cams.length
      ? norm(sum) : norm([c0.w2c[4], c0.w2c[5], c0.w2c[6]]);

    // Free-look starts on the capture's own vertical field of view; the panel
    // can widen it without disturbing the dataset intrinsics used when locked.
    this.defaultFovY = 2 * Math.atan(0.5 * c0.height / c0.fy);
    this.fovY = this.defaultFovY;
    this.glide = null;
    this.setPose(this.capturePose(c0));
  }

  // ---- pose ----
  pose() {
    return { eye: this.eye.slice(), right: this.right.slice(), down: this.down.slice(),
             fwd: this.fwd.slice(), dist: this.dist };
  }

  /** Adopt a pose, re-squaring its axes so rounding never accumulates. */
  setPose(p) {
    this.fwd = norm(p.fwd);
    this.right = norm(sub(p.right, mul(this.fwd, dot(p.right, this.fwd))));
    this.down = cross(this.fwd, this.right);
    this.eye = p.eye.slice();
    this.dist = Math.max(p.dist, this.minDist);
  }

  pivot() { return add(this.eye, mul(this.fwd, this.dist)); }

  /** Row-major world->camera matrix. */
  viewMatrix() {
    const { right: r, down: d, fwd: f, eye } = this;
    return [
      r[0], r[1], r[2], -dot(r, eye),
      d[0], d[1], d[2], -dot(d, eye),
      f[0], f[1], f[2], -dot(f, eye),
      0, 0, 0, 1,
    ];
  }

  /** A capture camera's exact pose, pivoting where its axis passes the scene. */
  capturePose(cam) {
    const { eye, right, down, fwd } = poseOf(cam);
    const f = norm(fwd);
    let dist = dot(sub(this.scenePivot, eye), f);
    // A camera that looks away from the scene still needs something to orbit.
    if (!(dist > this.minReach)) dist = this.sceneRadius;
    return { eye, right, down, fwd: f, dist };
  }

  // ---- navigation ----
  /** Turn about the pivot.  Positive yaw and pitch carry the scene right and down. */
  orbit(yaw, pitch) { this.#turn(yaw, pitch, this.pivot()); }

  /** Turn in place, the eye fixed.  Same sign rule: the scene follows the drag. */
  look(yaw, pitch) { this.#turn(-yaw, -pitch, this.eye); }

  #turn(yaw, pitch, center) {
    // Elevation is positive looking down.  Raise it about the level axis rather
    // than the camera's own x, so a rolled capture pose orbits without wobbling.
    const elevation = Math.asin(clamp(dot(this.fwd, this.worldDown), -1, 1));
    const target = clamp(elevation + pitch, -MAX_ELEVATION, MAX_ELEVATION);
    let level = cross(this.worldDown, this.fwd);
    level = Math.hypot(...level) > 1e-4 ? norm(level) : this.right;
    const turn = (v) => rotate(rotate(v, level, elevation - target), this.worldDown, yaw);

    this.setPose({
      eye: add(center, turn(sub(this.eye, center))),
      right: turn(this.right), down: turn(this.down), fwd: turn(this.fwd), dist: this.dist,
    });
  }

  /** Slide sideways by a drag of (dx, dy) pixels, `focal` the focal length in
   *  the same pixels: the pivot's depth plane stays under the pointer. */
  pan(dx, dy, focal) {
    const k = this.dist / focal;
    this.eye = sub(this.eye, add(mul(this.right, dx * k), mul(this.down, dy * k)));
  }

  /** Scale the distance to the pivot plane by `factor`, travelling along the ray
   *  through the image point (x, y) = ((px - cx) / fx, (py - cy) / fy), so what
   *  is under the pointer stays there.  Past the pivot it keeps going forward. */
  dolly(factor, x = 0, y = 0) {
    const ray = add(this.fwd, add(mul(this.right, x), mul(this.down, y)));
    const travel = Math.max(this.dist, this.minReach) * (1 - factor);
    this.eye = add(this.eye, mul(ray, travel));
    this.dist = Math.max(this.dist - travel, this.minDist);
  }

  /** Fly: move the eye, and the pivot with it.  Up and down are the world's. */
  fly(right, down, forward) {
    this.eye = add(this.eye, add(add(mul(this.right, right), mul(this.worldDown, down)),
                                 mul(this.fwd, forward)));
  }

  /** How far a fly step travels per second: a pace that suits the current zoom. */
  flySpeed() { return Math.max(this.dist, this.minReach); }

  // ---- poses to glide to ----
  /** The pose that centres `point` and orbits it, the view direction kept. */
  focusPose(point) {
    const rel = sub(point, this.eye);
    const depth = dot(rel, this.fwd);
    if (!(depth > this.minDist)) return null;
    return { ...this.pose(), eye: add(this.eye, sub(rel, mul(this.fwd, depth))), dist: depth };
  }

  /** The pose with the horizon level again: same eye, same direction, no roll. */
  levelPose() {
    const right = cross(this.worldDown, this.fwd);
    if (Math.hypot(...right) < 1e-4) return null;       // looking straight up or down
    return { ...this.pose(), right: norm(right) };
  }

  /** The pose that frames the whole scene from the current direction. */
  framePose() {
    const dist = this.sceneRadius / Math.tan(Math.min(this.fovY, 2) / 2) * 1.1;
    return { ...this.pose(), eye: sub(this.scenePivot, mul(this.fwd, dist)), dist };
  }

  // ---- glide ----
  /** Move to `pose` over `ms`, swinging about the pivot rather than cutting
   *  through the scene.  Any direct input should call `stop()` first. */
  glideTo(pose, now, ms = 240) {
    if (!pose) return;
    const from = this.pose();
    this.glide = {
      t0: now, ms, to: pose,
      p0: add(from.eye, mul(from.fwd, from.dist)), p1: add(pose.eye, mul(norm(pose.fwd), pose.dist)),
      q0: quatFromRows(from.right, from.down, from.fwd),
      q1: quatFromRows(...this.#squared(pose)),
      d0: from.dist, d1: Math.max(pose.dist, this.minDist),
    };
  }

  #squared(p) {
    const f = norm(p.fwd);
    const r = norm(sub(p.right, mul(f, dot(p.right, f))));
    return [r, cross(f, r), f];
  }

  stop() { this.glide = null; }

  /** Advance a glide; true while one is still running (so the view is dirty). */
  update(now) {
    const g = this.glide;
    if (!g) return false;
    const u = clamp((now - g.t0) / g.ms, 0, 1);
    if (u >= 1) { this.setPose(g.to); this.glide = null; return true; }
    const e = u * u * (3 - 2 * u);                      // ease in and out
    const rows = rowsFromQuat(slerp(g.q0, g.q1, e));
    const dist = Math.exp(Math.log(g.d0) * (1 - e) + Math.log(g.d1) * e);
    this.setPose({ ...rows, eye: sub(lerp(g.p0, g.p1, e), mul(rows.fwd, dist)), dist });
    return true;
  }
}

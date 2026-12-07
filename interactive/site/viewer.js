// WebGPU viewer for a trained FreeTimeGS run.
//
// Everything per frame stays on the GPU: the `preprocess` stage evaluates and
// projects every primitive and culls what cannot contribute, sort.wgsl compacts
// the survivors and radix-sorts them front to back, and one indirect instanced
// draw splats them.  The CPU only writes a uniform buffer and reads a few
// statistics back, asynchronously.  The splat shaders are written in Slang:
// splat.*.wgsl is generated from splat.slang, which shares its surfel maths
// with the Slang trainer (see build_shaders.py), inspection modes included;
// those only change what colour a primitive contributes.
// overlay.wgsl composites the backdrop under the accumulated splats and draws
// the capture-rig gizmos over them.
//
// Frames are rendered only when something changed.  While the view is moving
// the render resolution adapts to hold the frame rate (see `adapt`); the
// moment it stops, one frame is drawn at full resolution and the GPU idles.

import { FreeCamera, poseOf, add, mul } from "./camera.js";
import { fetchPacked, halfToFloat, unpack } from "./unpack.js";

const $ = (id) => document.getElementById(id);
const status = (msg) => { $("status").textContent = msg; };

// ------------------------------------------------------------- matrix helpers
/** Row-major 4x4 product. */
function mul4(a, b) {
  const o = new Array(16);
  for (let r = 0; r < 4; r++) {
    for (let c = 0; c < 4; c++) {
      o[r * 4 + c] = a[r * 4] * b[c] + a[r * 4 + 1] * b[4 + c]
                   + a[r * 4 + 2] * b[8 + c] + a[r * 4 + 3] * b[12 + c];
    }
  }
  return o;
}

/** The pinhole projection splat.slang does by hand, written as a clip matrix.
 *
 * The splat path can divide by z directly because it rejects whole primitives
 * behind the eye, but a frustum edge can straddle the near plane, so the gizmos
 * need real w-clipping from the hardware.  Rows follow from the same pixel
 * mapping the shader uses: px = fx * x/z + cx, and NDC y points up while image
 * y points down.
 */
function projection(fx, fy, cx, cy, w, h, zn, zf) {
  return [
    2 * fx / w, 0, 2 * cx / w - 1, 0,
    0, -2 * fy / h, 1 - 2 * cy / h, 0,
    0, 0, zf / (zf - zn), -zf * zn / (zf - zn),
    0, 0, 1, 0,
  ];
}

// -------------------------------------------------------------- display modes
// `value` is what splat.slang switches on; keep the two in step. `needs` greys a
// mode out for a scene that has nothing to show in it; `cats` labels the two ends
// of a two-colour legend.
const MODES = [
  { value: 0, label: "colour" },
  { value: 1, label: "depth", ramp: "turbo", legend: "camera depth" },
  { value: 2, label: "coverage", ramp: "grey", legend: "accumulated alpha" },
  { value: 3, label: "birth time", ramp: "turbo", legend: "primitive centre t" },
  { value: 4, label: "speed", ramp: "turbo", legend: "velocity magnitude" },
  { value: 5, label: "lifetime", ramp: "turbo", legend: "primitive duration" },
  { value: 6, label: "normal" },                                   // camera-space normal as rgb
  // The method made visible (see splat.slang).
  { value: 8, label: "texel grid", needs: "texture" },
  { value: 9, label: "texel detail", ramp: "turbo", legend: "texel colour vs its surfel's mean (log-gain)",
    needs: "texture" },
  { value: 10, label: "static / moving", ramp: "cats", cats: ["static", "moving"] },
  { value: 11, label: "merged at level", ramp: "turbo", legend: "level a surfel was merged at (grey: never merged)",
    needs: "levels" },
];
const modeOf = (value) => MODES.find((m) => m.value === value) || MODES[0];

// Off the menu: splats contribute their camera depth, for the double-click pick.
const MODE_PICK = 7;

const BACKDROPS = [[0, 0, 0], [0.07, 0.08, 0.09], [1, 1, 1]];
const GIZMO_IDLE = [0.42, 0.55, 0.72, 0.8];
const GIZMO_ACTIVE = [1.0, 0.76, 0.25, 1.0];
const AXIS_COLORS = [[1, .35, .3, 1], [.4, .95, .45, 1], [.4, .62, 1, 1]];

// -------------------------------------------------------------------- gizmos
// Each segment is 10 floats: endpoint a, endpoint b, RGBA.  Rebuilt on the CPU
// whenever the selection or the size changes -- a few hundred segments, so
// there is nothing to gain from keeping it on the GPU.
const segment = (out, a, b, c) => out.push(a[0], a[1], a[2], b[0], b[1], b[2], c[0], c[1], c[2], c[3]);

function frustumSegments(out, cam, size, color) {
  const { eye, toWorld } = poseOf(cam);
  const at = (px, py) => toWorld([(px - cam.cx) / cam.fx * size,
                                  (py - cam.cy) / cam.fy * size, size]);
  const c = [at(0, 0), at(cam.width, 0), at(cam.width, cam.height), at(0, cam.height)];
  for (const corner of c) segment(out, eye, corner, color);
  for (let i = 0; i < 4; i++) segment(out, c[i], c[(i + 1) % 4], color);
  // A gable over the top edge marks which way is up.  Image y points down in
  // this convention, so the top edge is the one at py = 0.
  const apex = at(cam.width / 2, -0.32 * cam.height);
  segment(out, c[0], apex, color);
  segment(out, c[1], apex, color);
}

function axisSegments(out, origin, size) {
  [[1, 0, 0], [0, 1, 0], [0, 0, 1]].forEach((d, i) =>
    segment(out, origin, add(origin, mul(d, size)), AXIS_COLORS[i]));
}

// --------------------------------------------------------------------- main
// Sizes shared with the shaders; keep in sync with splat.slang / sort.wgsl.
const PRE_WG = 256;          // preprocess / compaction workgroup
const SORT_BLOCK = 2048;     // keys per radix block
const SORT_PASSES = 6;       // 4-bit digits covering the 24-bit depth keys
const RASTER_SORT_PASSES = 8;   // the compute raster's 32-bit tile-major keys
const RASTER_TILE = 16;         // the trainer's tile (gs_raster.slang TILE_SIZE)

/** Uniforms.sortp of the compute raster for a w x h frame: tiles across, the near plane's float bits, and the shift and
 *  bits of the depth code left beside the tile index in a 32-bit key (splat.slang tile_key; codes past 1e4 x the near
 *  plane all sort last). */
function rasterParams(w, h, near) {
  const tilesX = Math.ceil(w / RASTER_TILE), tiles = tilesX * Math.ceil(h / RASTER_TILE);
  const bits = 32 - Math.max(1, Math.ceil(Math.log2(tiles)));
  const f = new Float32Array([near, near * 1e4]), u = new Uint32Array(f.buffer);
  const shift = Math.max(0, Math.ceil(Math.log2(u[1] - u[0])) - bits);
  return [tilesX, u[0], shift, bits];
}
const KEY_SHIFT = 8;
const FRAME_BUDGET_MS = 20;  // adaptive resolution aims to stay under this
// The render's size at resolution 1.0x fits in 1080p: at most 1920 pixels along the canvas's long side and 1080
// along its short side.  A Retina window at 2x would otherwise render about 4.7 M pixels, several times what the
// scenes were captured at, and the raster's cost grows with the pixel count.
const MAX_LONG = 1920, MAX_SHORT = 1080;

// Navigation rates.  Orbit is radians per CSS pixel of drag; the wheel scales
// the pivot distance by exp(rate * pixels), a trackpad pinch ten times faster.
const ORBIT_RATE = 0.005;
const WHEEL_RATE = 0.001;
const PINCH_RATE = 0.01;
const FLY_BOOST = 4;         // shift, while flying
// Fly keys by position on the keyboard: right, down, forward per key.
const FLY_KEYS = {
  KeyW: [0, 0, 1], KeyS: [0, 0, -1], KeyA: [-1, 0, 0], KeyD: [1, 0, 0],
  KeyQ: [0, 1, 0], KeyE: [0, -1, 0],
};

/** Upper ends for the scalar display modes.
 *
 * A plain maximum is the wrong scale to colour against: one runaway primitive
 * with a huge velocity would push every real motion into the bottom of the
 * ramp.  A high percentile off a coarse histogram is stable against those
 * outliers.  Depth gets the same treatment on the GPU, off the sorted keys.
 */
function sceneStats(geom, count) {
  const speed = new Float32Array(count), dur = new Float32Array(count);
  let speedMax = 0, durMax = 0;
  for (let i = 0; i < count; i++) {
    const o = i * 16;
    const s = Math.hypot(geom[o + 5], geom[o + 6], geom[o + 7]);
    speed[i] = s; if (s > speedMax) speedMax = s;
    const d = geom[o + 4];
    dur[i] = d; if (d > durMax) durMax = d;
  }
  const percentile = (values, max, q) => {
    if (!(max > 0)) return 1;
    const bins = new Uint32Array(256), scale = 255 / max;
    for (let i = 0; i < values.length; i++) bins[(values[i] * scale) | 0]++;
    let acc = 0;
    for (let b = 0; b < 256; b++) {
      acc += bins[b];
      if (acc >= values.length * q) return ((b + 1) / 256) * max;
    }
    return max;
  };
  return { speedHi: percentile(speed, speedMax, 0.99), durationHi: percentile(dur, durMax, 0.99) };
}

// ------------------------------------------------------------------ loading
// The generated WGSL is the same for every scene, so each file is fetched once.
const shaderCache = new Map();
function shader(name) {
  if (!shaderCache.has(name)) {
    shaderCache.set(name, fetch(name).then((r) => {
      if (!r.ok) throw new Error(`${name}: ${r.status} (run python render/build_shaders.py)`);
      return r.text();
    }).catch((e) => { shaderCache.delete(name); throw e; }));
  }
  return shaderCache.get(name);
}

/** A scene's header and buffers from `dir`: export.py's raw files, or pack.py's
 *  stream turned back into them.  `progress` hears how much of a packed scene
 *  has arrived, from 0 to 1. */
async function loadScene(dir, signal, progress) {
  const get = async (name) => {
    const r = await fetch(dir + name, { signal });
    if (!r.ok) throw new Error(`${dir}${name}: ${r.status}`);
    return r;
  };
  const meta = await (await get("meta.json")).json();
  if (meta.packed) {
    const bytes = await fetchPacked(dir, meta.packed, signal, progress);
    // Unpacking holds the thread for a moment; let "unpacking" reach the screen first.
    await new Promise((done) => setTimeout(done));
    return { meta, ...unpack(meta, bytes) };
  }
  // Exports without a texture carry no "texture" entry and no texture.bin,
  // Gaussian-profile ones no "flatTop" entry and no t_radius.bin, and a model
  // without levels no "levels" entry and no levels.bin.
  const file = (name) => get(name).then((r) => r.arrayBuffer());
  const [geom, sh, tex, radius, levels] = await Promise.all([
    file("geometry.bin"),
    file("sh.bin"),
    meta.texture ? file("texture.bin") : null,
    meta.flatTop ? file("t_radius.bin") : null,
    meta.levels ? file("levels.bin") : null,
  ]);
  return { meta, geom, sh, tex, radius, levels };
}

/** The build of a texel-reading stage (fs, raster) for a texel layout (texture.layout): build_shaders.py
 *  compiles one per layout, since the trainer's lookup takes it as a define. */
function layoutShaderName(stage, texMeta) {
  const layout = (texMeta && texMeta.layout) || "linear";
  if (!["linear", "mass", "energy"].includes(layout)) throw new Error(`unknown texel layout ${layout}`);
  return layout === "linear" ? `splat.${stage}.wgsl` : `splat.${stage}.${layout}.wgsl`;
}
const fsShaderName = (texMeta) => layoutShaderName("fs", texMeta);

/** Show `scene` until `signal` aborts, which frees everything it took: the page
 *  can then call this again for another scene.  Resolves to true once the first
 *  frame is drawn. */
async function main(scene, signal, progress) {
  if (!navigator.gpu) {
    status("This viewer needs WebGPU, which this browser does not offer. Use a recent Chrome or Edge, "
           + "or a Firefox or Safari version with WebGPU turned on.");
    return false;
  }
  const adapter = await navigator.gpu.requestAdapter({ powerPreference: "high-performance" });
  if (!adapter) {
    status("WebGPU found no usable graphics adapter: check that hardware acceleration is on in the browser settings.");
    return false;
  }
  // The default 128 MB binding limit is smaller than a million primitives of
  // SH coefficients; ask for whatever the adapter has.
  const device = await adapter.requestDevice({
    requiredLimits: {
      maxStorageBufferBindingSize: adapter.limits.maxStorageBufferBindingSize,
      maxBufferSize: adapter.limits.maxBufferSize,
    },
  });
  // WebGPU reports validation failures asynchronously rather than throwing,
  // so without this a bad shader or bind group leaves the canvas empty.
  device.addEventListener("uncapturederror", (e) => {
    status("GPU error: " + e.error.message.split("\n")[0]);
    console.error(e.error.message);
  });
  // Destroying the device on the way out is what frees the last scene's buffers.
  device.lost.then((info) => {
    if (info.reason !== "destroyed") status("GPU device lost: " + info.message);
  });
  if (signal.aborted) { device.destroy(); return false; }
  signal.addEventListener("abort", () => device.destroy());
  // Every listener below goes with the scene: the next one registers its own.
  const on = (target, type, fn, options) => target.addEventListener(type, fn, { ...options, signal });

  status("loading scene...");
  // One WGSL module per entry point of splat.slang, as build_shaders.py emits them.
  // The fragment stage depends on the scene's texel layout, so it waits for meta.json.
  const scenePromise = loadScene(scene.dir, signal, progress);
  const [loadedScene, preprocessSrc, instancesSrc, vsSrc, fsSrc, rasterSrc, sortSrc, overlaySrc] = await Promise.all([
    scenePromise,
    shader("splat.preprocess.wgsl"),
    shader("splat.instances.wgsl"),
    shader("splat.vs.wgsl"),
    scenePromise.then((s) => shader(fsShaderName(s.meta.texture))),
    scenePromise.then((s) => shader(layoutShaderName("raster", s.meta.texture))),
    shader("sort.wgsl"),
    shader("overlay.wgsl"),
  ]);
  if (signal.aborted) return false;
  const { meta, geom: geomBuf, sh: shBuf, tex: texBuf, radius: radiusBuf, levels: levelsBuf } = loadedScene;
  const N = meta.numPrimitives;
  const texMeta = meta.texture || null;
  const CHANNELS = { 1: "alpha", 3: "RGB", 4: "RGBA" };

  // A texel buffer past the adapter's binding limit cannot be drawn at all, so
  // the scene falls back to its SH colours rather than failing to render.
  const texFits = !!texBuf && texBuf.byteLength <= Math.min(
    device.limits.maxStorageBufferBindingSize, device.limits.maxBufferSize);
  // A progressive model (prog.levels): every stored row, each drawn at the levels of its interval.
  const levelCounts = levelsBuf ? meta.levels : null;
  let loaded = `${N.toLocaleString()} primitives, SH degree ${meta.shDegree}`;
  if (levelCounts) loaded += `, ${levelCounts.length} levels`;
  if (texMeta) {
    loaded += texFits
      ? `, ${texMeta.resolution}x${texMeta.resolution} ${CHANNELS[texMeta.channels]} texture`
      : `, texture too large for this GPU (${(texBuf.byteLength / 1e6).toFixed(0)} MB), shown untextured`;
  }
  status(loaded);
  const stats = sceneStats(new Float32Array(geomBuf), N);

  // ---- GPU resources ----
  const canvas = $("gl");
  const ctx = canvas.getContext("webgpu");
  const format = navigator.gpu.getPreferredCanvasFormat();
  // COPY_SRC so "save PNG" can read the swap-chain texture back rather than
  // trusting canvas.toBlob, which sees an already-recycled WebGPU surface.
  ctx.configure({
    device, format, alphaMode: "opaque",
    usage: GPUTextureUsage.RENDER_ATTACHMENT | GPUTextureUsage.COPY_SRC,
  });

  const B = GPUBufferUsage;
  const buffer = (size, usage) => device.createBuffer({ size: Math.max(size, 16), usage });
  const mkStorage = (data) => {
    const b = buffer(data.byteLength, B.STORAGE | B.COPY_DST);
    device.queue.writeBuffer(b, 0, data);
    return b;
  };
  const numBlocks = Math.ceil(N / PRE_WG);
  const gGeom = mkStorage(geomBuf);
  const gSh = mkStorage(shBuf);
  // The draw always binds something at 8; without a texture it is never read.
  const gTex = texFits ? mkStorage(texBuf) : buffer(16, B.STORAGE);
  // Likewise at 9: the preprocess reads it only when cull.z flags a flat top.
  const gRadius = radiusBuf ? mkStorage(radiusBuf) : buffer(16, B.STORAGE);
  // And at 10: read only when params.z picks a level.
  const gLevels = levelsBuf ? mkStorage(levelsBuf) : buffer(16, B.STORAGE);
  const gInstCount = buffer(N * 4, B.STORAGE);          // per primitive: instances it is drawn as, from the preprocess
  const gRec = buffer(N * 80, B.STORAGE);               // 5 vec4 per primitive; keep in sync with REC in splat.slang
  const gBlockVis = buffer(numBlocks * 4, B.STORAGE);
  const gBlockPrims = buffer(numBlocks * 4, B.STORAGE);
  // Instances listed, needed and primitives kept, and at byte 16 the indirect draw arguments the GPU fills in.
  const gCounts = buffer(48, B.STORAGE | B.INDIRECT | B.COPY_SRC);   // COPY_SRC for counts() and the raster
  // The compute raster: `ranges` reads the instance count from a copy (gCounts is its indirect argument), its params
  // hold the depth bits of a key, and gRanges each 16 px tile's [start, end) (sized with the frame, in ensureHdr).
  const gCountCopy = buffer(16, B.STORAGE | B.COPY_DST);
  const gRangesParams = buffer(16, B.UNIFORM | B.COPY_DST);
  let gRanges = null, rangeTiles = 0;
  const gStats = buffer(16, B.STORAGE | B.COPY_SRC);
  const gStatsRead = buffer(16, B.COPY_DST | B.MAP_READ);
  const gUniform = buffer(240, B.UNIFORM | B.COPY_DST);   // 15 vec4, see Uniforms in splat.slang
  const gPick = buffer(16, B.COPY_DST | B.MAP_READ);      // one rgba16float pixel, read back
  const gOverlayUniform = buffer(96, B.UNIFORM | B.COPY_DST);

  // The sort's buffers hold `cap` instances: one per primitive without meta.clipCull, one per 16 px tile of its box
  // with it. A frame that needs more reports it (readStats) and the buffers grow, up to what one binding may hold
  // (8 bytes per instance reference).
  const maxCap = Math.floor(Math.min(device.limits.maxStorageBufferBindingSize, device.limits.maxBufferSize) / 8);
  // The compute raster's per-pixel window (splat.slang raster): 8 removes the staircase where large surfels cross,
  // and 16 gains little more.
  const PIXEL_WINDOW = 8;
  let lastRaster = false;                     // whether the last frame drawn was the compute raster's
  let cap = 0, sortBlocks = 0, gSortKeys = [], gSortVals = [], gInstRef = null, gHist = null, gSortParams = [];
  function allocSort(n) {
    for (const b of [...gSortKeys, ...gSortVals, gInstRef, gHist, ...gSortParams]) if (b) b.destroy();
    cap = Math.min(n, maxCap);
    sortBlocks = Math.ceil(cap / SORT_BLOCK);
    gSortKeys = [buffer(cap * 4, B.STORAGE), buffer(cap * 4, B.STORAGE)];   // ping-pong
    gSortVals = [buffer(cap * 4, B.STORAGE), buffer(cap * 4, B.STORAGE)];
    gInstRef = buffer(cap * 8, B.STORAGE);                                  // (primitive, tile) per slot
    gHist = buffer(sortBlocks * 16 * 4, B.STORAGE);
    gSortParams = [];
    for (let p = 0; p < RASTER_SORT_PASSES; p++) {
      const b = buffer(16, B.UNIFORM | B.COPY_DST);
      device.queue.writeBuffer(b, 0, new Uint32Array([4 * p, numBlocks, sortBlocks, cap]));
      gSortParams.push(b);
    }
  }
  allocSort(meta.clipCull ? Math.max(16 * N, 1 << 20) : N);

  status("building pipelines...");
  // Front-to-back accumulation with premultiplied alpha:
  //   C <- C + (1 - A) * c_src ;  A <- A + (1 - A) * a_src
  const ACCUMULATE = {
    color: { srcFactor: "one-minus-dst-alpha", dstFactor: "one", operation: "add" },
    alpha: { srcFactor: "one-minus-dst-alpha", dstFactor: "one", operation: "add" },
  };
  // The blend runs in float: an 8-bit canvas clamps every fragment, and texture
  // residuals leave [0, 1] mid-blend while the trainer clamps only the result.
  const HDR = "rgba16float";
  const preprocessModule = device.createShaderModule({ code: preprocessSrc });
  const instancesModule = device.createShaderModule({ code: instancesSrc });
  const vsModule = device.createShaderModule({ code: vsSrc });
  const fsModule = device.createShaderModule({ code: fsSrc });
  const sortModule = device.createShaderModule({ code: sortSrc });
  const computePipeline = (module, entryPoint) =>
    device.createComputePipeline({ layout: "auto", compute: { module, entryPoint } });
  const kPreprocess = computePipeline(preprocessModule, "preprocess");
  const kScanBlocks = computePipeline(sortModule, "scanBlocks");
  const kInstances = computePipeline(instancesModule, "instances");
  const rasterModule = device.createShaderModule({ code: rasterSrc });
  const kRaster = computePipeline(rasterModule, "raster");
  // The colour view's own build of the raster (splat.raster*.wgsl): the same fragments through a shading path cut
  // down to that view, which runs markedly faster.  It reads 4-channel texels as vec4s, so other layouts keep `raster`.
  const kRasterFast = computePipeline(rasterModule, "rasterFast");
  const fastTexels = !texMeta || texMeta.channels === 4;
  const kUpsweep = computePipeline(sortModule, "upsweep");
  const kScanHist = computePipeline(sortModule, "scanHist");
  const kScatter = computePipeline(sortModule, "scatter");
  const kDepthStats = computePipeline(sortModule, "depthStats");
  const kRanges = computePipeline(sortModule, "ranges");
  const pipeline = device.createRenderPipeline({
    layout: "auto",
    vertex: { module: vsModule, entryPoint: "vs" },
    fragment: {
      module: fsModule, entryPoint: "fs",
      targets: [{ format: HDR, blend: ACCUMULATE }],
    },
    primitive: { topology: "triangle-strip" },
  });

  // Auto layouts only accept the bindings an entry point uses, so
  // each stage lists exactly its own (numbers as declared in the shaders).
  const group = (p, entries) => device.createBindGroup({
    layout: p.getBindGroupLayout(0),
    entries: Object.entries(entries).map(([b, buf]) => ({ binding: +b, resource: { buffer: buf } })),
  });
  const preprocessBind = group(kPreprocess, { 0: gUniform, 1: gGeom, 2: gSh, 3: gInstCount, 4: gRec, 7: gBlockVis,
                                              9: gRadius, 10: gLevels, 11: gBlockPrims });
  // Everything that holds a sort buffer, rebuilt when allocSort grows them.
  let scanBlocksBind, instancesBind, passBinds, depthStatsBind, drawBind;
  function bindSort() {
    scanBlocksBind = group(kScanBlocks, { 0: gSortParams[0], 1: gBlockVis, 2: gCounts, 3: gBlockPrims });
    instancesBind = group(kInstances, { 0: gUniform, 3: gInstCount, 5: gRec, 7: gBlockVis,
                                        12: gSortKeys[0], 13: gSortVals[0], 14: gInstRef });
    passBinds = gSortParams.map((params, p) => {
      const i = p & 1, o = 1 - i;
      return {
        upsweep: group(kUpsweep, { 0: params, 2: gCounts, 4: gSortKeys[i], 8: gHist }),
        scanHist: group(kScanHist, { 2: gCounts, 8: gHist }),
        scatter: group(kScatter, { 0: params, 2: gCounts, 4: gSortKeys[i], 5: gSortVals[i],
                                   6: gSortKeys[o], 7: gSortVals[o], 8: gHist }),
      };
    });
    // An even number of passes lands the sorted list back in buffer 0.
    depthStatsBind = group(kDepthStats, { 2: gCounts, 4: gSortKeys[0], 9: gStats });
    drawBind = group(pipeline, { 0: gUniform, 5: gRec, 6: gSortVals[0], 8: gTex, 15: gInstRef });
    bindRaster();
  }
  // The compute raster's groups hold the sort buffers and the frame's texture and tile ranges.
  let hdrTex = null, presentBind = null;     // the frame's float target (ensureHdr)
  let rangesBind = null, rasterBind = null, rasterFastBind = null;
  function bindRaster() {
    if (!hdrTex || !gRanges) return;
    rangesBind = group(kRanges, { 0: gRangesParams, 2: gCountCopy, 4: gSortKeys[0], 10: gRanges });
    rasterBind = device.createBindGroup({
      layout: kRaster.getBindGroupLayout(0),
      entries: [
        ...Object.entries({ 0: gUniform, 5: gRec, 6: gSortVals[0], 8: gTex, 15: gInstRef, 16: gRanges })
          .map(([b, buf]) => ({ binding: +b, resource: { buffer: buf } })),
        { binding: 17, resource: hdrTex.createView() },
      ],
    });
    rasterFastBind = device.createBindGroup({
      layout: kRasterFast.getBindGroupLayout(0),
      entries: [
        ...Object.entries({ 0: gUniform, 5: gRec, 6: gSortVals[0], 15: gInstRef, 16: gRanges, 18: gTex })
          .map(([b, buf]) => ({ binding: +b, resource: { buffer: buf } })),
        { binding: 17, resource: hdrTex.createView() },
      ],
    });
  }
  bindSort();

  const overlayModule = device.createShaderModule({ code: overlaySrc });
  const bgPipeline = device.createRenderPipeline({
    layout: "auto",
    vertex: { module: overlayModule, entryPoint: "vsBg" },
    fragment: { module: overlayModule, entryPoint: "fsBg", targets: [{ format: HDR, blend: ACCUMULATE }] },
    primitive: { topology: "triangle-strip" },
  });
  const presentPipeline = device.createRenderPipeline({
    layout: "auto",
    vertex: { module: overlayModule, entryPoint: "vsBg" },
    fragment: { module: overlayModule, entryPoint: "fsPresent", targets: [{ format }] },
    primitive: { topology: "triangle-strip" },
  });
  // Rebuilt whenever the canvas changes size, with the bind group that reads it.
  function ensureHdr(w, h) {
    if (hdrTex && hdrTex.width === w && hdrTex.height === h) return;
    if (hdrTex) hdrTex.destroy();
    hdrTex = device.createTexture({
      size: [w, h], format: HDR,
      usage: GPUTextureUsage.RENDER_ATTACHMENT | GPUTextureUsage.TEXTURE_BINDING
           | GPUTextureUsage.COPY_SRC | GPUTextureUsage.STORAGE_BINDING,
    });
    presentBind = device.createBindGroup({
      layout: presentPipeline.getBindGroupLayout(0),
      entries: [{ binding: 1, resource: hdrTex.createView() }],
    });
    const tiles = Math.ceil(w / RASTER_TILE) * Math.ceil(h / RASTER_TILE);
    if (tiles > rangeTiles) {
      if (gRanges) gRanges.destroy();
      gRanges = buffer(tiles * 8, B.STORAGE | B.COPY_DST);
      rangeTiles = tiles;
    }
    bindRaster();
  }
  const linePipeline = device.createRenderPipeline({
    layout: "auto",
    vertex: {
      module: overlayModule, entryPoint: "vsLine",
      buffers: [{
        arrayStride: 40, stepMode: "instance",
        attributes: [
          { shaderLocation: 0, offset: 0, format: "float32x3" },
          { shaderLocation: 1, offset: 12, format: "float32x3" },
          { shaderLocation: 2, offset: 24, format: "float32x4" },
        ],
      }],
    },
    fragment: {
      module: overlayModule, entryPoint: "fsLine",
      targets: [{
        format,
        blend: {
          color: { srcFactor: "src-alpha", dstFactor: "one-minus-src-alpha", operation: "add" },
          alpha: { srcFactor: "one", dstFactor: "one-minus-src-alpha", operation: "add" },
        },
      }],
    },
    primitive: { topology: "triangle-strip" },
  });
  const bgBind = group(bgPipeline, { 0: gOverlayUniform });
  const lineBind = group(linePipeline, { 0: gOverlayUniform });
  status(loaded);

  /** Everything between "the uniform changed" and "the order buffer is
   *  right": one compute pass, about twenty dispatches. */
  function encodeOrdering(enc, raster = false) {
    const cp = enc.beginComputePass();
    const run = (k, bind, groups) => { cp.setPipeline(k); cp.setBindGroup(0, bind); cp.dispatchWorkgroups(groups); };
    run(kPreprocess, preprocessBind, numBlocks);
    run(kScanBlocks, scanBlocksBind, 1);
    run(kInstances, instancesBind, numBlocks);
    for (const b of passBinds.slice(0, raster ? RASTER_SORT_PASSES : SORT_PASSES)) {
      run(kUpsweep, b.upsweep, sortBlocks);
      run(kScanHist, b.scanHist, 1);
      run(kScatter, b.scatter, sortBlocks);
    }
    run(kDepthStats, depthStatsBind, 1);
    cp.end();
  }

  // ---- statistics readback ----
  // The live count and the depth percentiles come back a frame or two late,
  // which is fine: one feeds a label, the other a colour ramp that is eased
  // anyway so the depth view does not strobe as splats cross the percentile
  // edges while you orbit.
  let visible = 0, depthLo = 0, depthHi = 1, haveDepthRange = false, statsBusy = false;
  const keyBits = new Uint32Array(1), keyFloat = new Float32Array(keyBits.buffer);
  const keyToDepth = (k) => { keyBits[0] = k << KEY_SHIFT; return keyFloat[0]; };
  function readStats(raster) {        // raster: these counts come from a compute-raster frame (tile-major keys)
    statsBusy = true;
    gStatsRead.mapAsync(GPUMapMode.READ).then(() => {
      const u = new Uint32Array(gStatsRead.getMappedRange());
      const lo = keyToDepth(u[0]), hi = keyToDepth(u[1]);
      const shown = visible;
      visible = u[2];
      const needed = u[3];
      gStatsRead.unmap();
      statsBusy = false;
      // More instances than the sort holds: the frame dropped the last ones. Grow (with room) and draw again.
      if (needed > cap && cap < maxCap) {
        allocSort(Math.ceil(needed * 1.25 / (1 << 20)) * (1 << 20));
        bindSort();
        markDirty();
      } else if (needed > cap) {
        status(`${loaded}; this view needs ${needed.toLocaleString()} tile instances, the GPU holds ${cap.toLocaleString()}: some splats are missing`);
      }
      // The count lands after its frame was labelled; a view that has since gone
      // idle draws no further frame to correct the label.
      if (visible !== shown) showStats(...statsArgs);
      if (!(visible > 0) || raster) return;   // a tile-major list holds no depth percentiles
      const lo0 = depthLo, hi0 = depthHi;
      if (!haveDepthRange) { depthLo = lo; depthHi = hi; haveDepthRange = true; }
      else { depthLo += (lo - depthLo) * 0.3; depthHi += (hi - depthHi) * 0.3; }
      // Only the depth view colours by this range, and only a visible move is
      // worth a rebuild: otherwise the easing keeps the view from going idle.
      const moved = Math.max(Math.abs(depthLo - lo0), Math.abs(depthHi - hi0));
      if (state.mode === 1 && moved > 1e-3 * Math.abs(depthHi - depthLo)) markDirty();
    }).catch(() => { statsBusy = false; });
  }

  // ---- interaction state ----
  const cam = new FreeCamera(meta);
  const frames = Math.max(meta.numFrames | 0, 1);
  const captureFps = meta.fps || 30;
  let time = 0, playing = frames > 1, lastFrame = performance.now();
  let camIndex = 0;
  const uni = new Float32Array(60);
  const uniU32 = new Uint32Array(uni.buffer);
  const overlayUni = new Float32Array(24);

  // The backdrop and the playback rate have no binding below, so a scene opened
  // after another reads them off the widgets the last one left set.
  const state = {
    mode: 0, shDeg: meta.shDegree, splatScale: 1, opacity: 1, pointSize: 0,
    showCams: false, camScale: 0.08, showAxes: false, bg: +$("bg").value,
    resScale: 1, autoRes: true, cull: 0.01, lock: false, speed: +$("speed").value, loop: true,
    texture: texFits,
    level: levelCounts ? 0 : -1,
    pixelOrder: true,
  };

  // Anything that changes what the next frame should look like goes through
  // here; a frame is only rendered (and the ordering only rebuilt) when
  // something did.
  let dirty = true, lastChange = performance.now();
  const markDirty = () => { dirty = true; lastChange = performance.now(); };

  // Small two-way bindings: the same control can be driven by the widget, by a
  // keyboard shortcut, or by "reset view", and all three must agree.
  function slider(id, apply, format) {
    const el = $(id), out = $(id + "V");
    const run = () => { const v = +el.value; apply(v); if (out) out.textContent = format(v); };
    el.oninput = run;
    run();
    return { el, set: (v) => { el.value = String(v); run(); } };
  }
  function check(id, apply) {
    const el = $(id);
    const run = () => apply(el.checked);
    el.onchange = run;
    run();
    return { el, toggle: () => { el.checked = !el.checked; run(); },
             set: (v) => { el.checked = v; run(); } };
  }

  // ---- gizmo geometry ----
  let lineBuf = null, lineCount = 0;
  function rebuildGizmos() {
    const out = [];
    if (state.showCams) {
      const size = meta.sceneRadius * state.camScale;
      meta.cameras.forEach((c, i) =>
        frustumSegments(out, c, size, i === camIndex ? GIZMO_ACTIVE : GIZMO_IDLE));
    }
    if (state.showAxes) axisSegments(out, meta.pivot, meta.sceneRadius * 0.25);
    lineCount = out.length / 10;
    markDirty();
    if (!lineCount) return;
    const data = new Float32Array(out);
    if (!lineBuf || lineBuf.size < data.byteLength) {
      if (lineBuf) lineBuf.destroy();
      lineBuf = device.createBuffer({
        size: data.byteLength, usage: GPUBufferUsage.VERTEX | GPUBufferUsage.COPY_DST,
      });
    }
    device.queue.writeBuffer(lineBuf, 0, data);
  }

  // ---- display panel ----
  const modeSel = $("mode");
  modeSel.length = 0;
  const has = { texture: texFits, levels: !!levelCounts };
  MODES.forEach((m) => {
    const option = new Option(m.label, String(m.value));
    option.disabled = !!m.needs && !has[m.needs];
    if (option.disabled) option.title = `this scene has no ${m.needs}`;
    modeSel.add(option);
  });
  const setMode = (value) => {
    const m = modeOf(value);
    state.mode = m.needs && !has[m.needs] ? 0 : m.value;
    markDirty();
    modeSel.value = String(state.mode);
    const shown = modeOf(state.mode);
    $("legend").hidden = !shown.ramp;
    if (shown.ramp) {
      $("legBar").className = shown.ramp;
      $("legName").textContent = shown.legend || "";
    }
  };
  modeSel.onchange = () => setMode(+modeSel.value);
  setMode(0);

  $("shdeg").max = String(meta.shDegree);
  $("shdeg").value = String(meta.shDegree);
  $("shdeg").disabled = meta.shDegree === 0;
  slider("shdeg", (v) => { state.shDeg = v; markDirty(); }, String);
  slider("splatScale", (v) => { state.splatScale = v; markDirty(); }, (v) => v.toFixed(2));
  slider("opacity", (v) => { state.opacity = v; markDirty(); }, (v) => v.toFixed(2));
  const pointCtl = slider("pointSize", (v) => { state.pointSize = v; markDirty(); },
                          (v) => (v > 0 ? v.toFixed(1) : "off"));

  // ---- texture ----
  // On by default whenever the scene has one, so the first frame shows what the
  // trainer optimised; off draws the same primitives with their SH colours only.
  // The footer button and the panel checkbox are one control, kept in step.
  const texBtn = $("texture"), texCheck = $("textureCheck");
  const setTexture = (on) => {
    state.texture = on && texFits;
    texBtn.classList.toggle("on", state.texture);
    texBtn.textContent = state.texture ? "texture on" : "texture off";
    texCheck.checked = state.texture;
    markDirty();
  };
  const texTitle = !texMeta ? "this export has no per-primitive texture"
    : texFits ? "per-primitive texture on / off (T)"
    : "the texture is larger than this GPU can bind";
  texBtn.disabled = texCheck.disabled = !texFits;
  texBtn.title = $("textureRow").title = texTitle;
  texBtn.onclick = () => setTexture(!state.texture);
  texCheck.onchange = () => setTexture(texCheck.checked);
  setTexture(texFits);

  // ---- level ----
  // A progressive model holds several counts in one set of rows; level 0 is the finest.
  const levelSel = $("level");
  // A change of level fades over this many capture frames, as the supplement's level-switch test does (splat.slang).
  const LEVEL_FADE_FRAMES = 12;
  let levelFade = null;                     // { from: previous level, start: ms } while a switch is fading
  levelSel.hidden = !levelCounts;
  levelSel.replaceChildren();
  (levelCounts || []).forEach((n, k) =>
    levelSel.add(new Option(`level ${k}: ${Number(n).toLocaleString()}`, String(k))));
  const setLevel = (k) => {
    if (!levelCounts) return;
    const before = state.level;
    state.level = Math.max(0, Math.min(levelCounts.length - 1, k));
    if (before >= 0 && before !== state.level) levelFade = { from: before, start: performance.now() };
    levelSel.value = String(state.level);
    markDirty();
  };
  levelSel.onchange = () => setLevel(+levelSel.value);
  setLevel(0);

  const camsCtl = check("showCams", (v) => { state.showCams = v; rebuildGizmos(); });
  slider("camScale", (v) => { state.camScale = v; rebuildGizmos(); }, (v) => v.toFixed(2));
  const axesCtl = check("showAxes", (v) => { state.showAxes = v; rebuildGizmos(); });
  $("bg").onchange = () => { state.bg = +$("bg").value; markDirty(); };

  slider("resScale", (v) => { state.resScale = v; markDirty(); }, (v) => v.toFixed(1) + "x");
  const autoCtl = check("autoRes", (v) => { state.autoRes = v; markDirty(); });
  check("pixelOrder", (v) => { state.pixelOrder = v; markDirty(); });
  $("fov").value = String(Math.round(cam.fovY * 180 / Math.PI));
  const fovCtl = slider("fov", (v) => { cam.fovY = v * Math.PI / 180; markDirty(); }, (v) => v + "°");
  // The slider carries log10(epsilon); the readout is the sigma cut-off that
  // implies, the number to read when deciding how much of a primitive's tail
  // to keep.
  slider("cull", (v) => { state.cull = Math.pow(10, v); markDirty(); },
         (v) => Math.sqrt(-2 * Math.log(Math.pow(10, v))).toFixed(1) + "σ");

  // ---- transport ----
  const timeEl = $("time");
  timeEl.max = String(frames - 1);
  timeEl.value = "0";
  timeEl.disabled = frames <= 1;
  const frameIndex = () => Math.round(time * (frames - 1));
  const showFrame = () => { $("frame").textContent = `${frameIndex()} / ${frames - 1}`; };
  const setFrame = (i) => {
    const f = Math.max(0, Math.min(frames - 1, i));
    time = f / Math.max(frames - 1, 1);
    timeEl.value = String(f);
    showFrame();
    markDirty();
  };
  const setPlaying = (p) => {
    playing = p && frames > 1;
    $("play").textContent = playing ? "pause" : "play";
  };
  timeEl.oninput = () => { setPlaying(false); setFrame(+timeEl.value); };
  $("play").disabled = frames <= 1;
  $("prev").disabled = $("next").disabled = frames <= 1;
  $("play").onclick = () => setPlaying(!playing);
  $("prev").onclick = () => { setPlaying(false); setFrame(frameIndex() - 1); };
  $("next").onclick = () => { setPlaying(false); setFrame(frameIndex() + 1); };
  $("speed").onchange = () => { state.speed = +$("speed").value; };
  check("loop", (v) => { state.loop = v; });
  setPlaying(frames > 1);
  showFrame();

  const camSelect = $("camera");
  camSelect.length = 0;
  meta.cameras.forEach((c, i) => camSelect.add(new Option(c.name, String(i))));

  /** The free field of view that shows what capture camera `c` shows when locked. */
  const lockedFov = (c) => {
    const s = Math.min(canvas.clientWidth / c.width, canvas.clientHeight / c.height);
    const deg = 2 * Math.atan(canvas.clientHeight / (2 * c.fy * s)) * 180 / Math.PI;
    return Math.max(+$("fov").min, Math.min(+$("fov").max, Math.round(deg)));
  };
  // Locking puts the free camera on the capture pose too, and unlocking takes
  // over its field of view, so the picture does not jump in either direction.
  const lockCtl = check("lock", (v) => {
    if (v !== state.lock) {
      const c = meta.cameras[camIndex];
      cam.stop();
      cam.setPose(cam.capturePose(c));
      if (!v) fovCtl.set(lockedFov(c));
    }
    state.lock = v;
    markDirty();
  });
  const gotoCamera = (i) => {
    camIndex = ((i % meta.cameras.length) + meta.cameras.length) % meta.cameras.length;
    camSelect.value = String(camIndex);
    const pose = cam.capturePose(meta.cameras[camIndex]);
    // Locked, the picture is already that camera's; free, glide over to it.
    if (state.lock) { cam.stop(); cam.setPose(pose); }
    else cam.glideTo(pose, performance.now());
    rebuildGizmos();                    // the highlight follows the selection
    markDirty();
  };
  camSelect.onchange = () => gotoCamera(+camSelect.value);
  const resetView = () => {
    fovCtl.set(Math.round(cam.defaultFovY * 180 / Math.PI));
    gotoCamera(camIndex);
  };
  $("reset").onclick = resetView;

  // ---- chrome ----
  const setPanel = (on) => { $("panel").hidden = !on; $("panelToggle").classList.toggle("on", on); };
  const setHelp = (on) => { $("help").hidden = !on; $("helpToggle").classList.toggle("on", on); };
  $("panelToggle").onclick = () => setPanel($("panel").hidden);
  $("helpToggle").onclick = () => setHelp($("help").hidden);
  $("help").onclick = () => setHelp(false);
  // Buttons keep focus after a click, which would make the space bar re-fire
  // whichever button was pressed last instead of toggling playback.
  on(window, "click", (e) => { if (e.target instanceof HTMLButtonElement) e.target.blur(); });

  // A slider or a select keeps the keyboard focus after the mouse lets go of
  // it, and would then swallow every shortcut until something else is clicked.
  on(window, "pointerup", (e) => { if (e.target instanceof HTMLInputElement) e.target.blur(); });
  on(window, "change", (e) => { if (e.target instanceof HTMLSelectElement) e.target.blur(); });

  // ---- pointer ----
  // Any manual move leaves the locked camera: the view no longer matches what
  // that camera saw, so silently keeping the checkbox ticked would lie.
  const takeControl = () => {
    cam.stop();
    if (state.lock) lockCtl.set(false);
  };
  // The free camera's intrinsics in CSS pixels, the unit pointer events use.
  const focalCss = () => canvas.clientHeight / (2 * Math.tan(cam.fovY / 2));
  const imagePoint = (x, y) => {
    const f = focalCss();
    return [(x - canvas.clientWidth / 2) / f, (y - canvas.clientHeight / 2) / f];
  };

  const pointers = new Map();           // pointers down on the canvas, by id
  let gesture = "orbit";                // what a one-pointer drag does
  let pinch = null;                     // midpoint and spread of a two-finger touch
  const dragMode = (e) => {
    if (e.pointerType === "touch") return "orbit";
    if (e.button === 1 || e.button === 2 || e.shiftKey) return "pan";
    return e.altKey || e.ctrlKey ? "look" : "orbit";
  };
  const pinchNow = () => {
    const [a, b] = [...pointers.values()];
    return { x: (a.x + b.x) / 2, y: (a.y + b.y) / 2, span: Math.hypot(a.x - b.x, a.y - b.y) };
  };

  on(canvas, "pointerdown", (e) => {
    canvas.setPointerCapture(e.pointerId);
    pointers.set(e.pointerId, { x: e.offsetX, y: e.offsetY });
    takeControl();
    if (pointers.size === 1) gesture = dragMode(e);
    pinch = pointers.size >= 2 ? pinchNow() : null;
  });
  // A release, a cancelled touch and a lost capture all end the pointer's part.
  const release = (e) => {
    pointers.delete(e.pointerId);
    pinch = null;
    // The finger left on the glass after a pinch goes back to orbiting.
    if (pointers.size === 1) gesture = "orbit";
  };
  on(canvas, "pointerup", release);
  on(canvas, "pointercancel", release);
  on(canvas, "lostpointercapture", release);
  on(canvas, "contextmenu", (e) => e.preventDefault());
  // The middle button pans; without this Windows starts autoscrolling instead.
  on(canvas, "mousedown", (e) => { if (e.button === 1) e.preventDefault(); });

  on(canvas, "pointermove", (e) => {
    const p = pointers.get(e.pointerId);
    if (!p) return;
    const dx = e.offsetX - p.x, dy = e.offsetY - p.y;
    p.x = e.offsetX; p.y = e.offsetY;
    markDirty();
    // Each finger of a pair reports on its own; `frame` reads them as one gesture.
    if (pointers.size >= 2) return;

    if (gesture === "pan") cam.pan(dx, dy, focalCss());
    // One pixel of drag turns the view by one pixel's worth of angle.
    else if (gesture === "look") cam.look(dx / focalCss(), dy / focalCss());
    else cam.orbit(dx * ORBIT_RATE, dy * ORBIT_RATE);
  });

  on(canvas, "wheel", (e) => {
    e.preventDefault();
    takeControl();
    // Firefox reports the wheel in lines and others in pixels; a trackpad pinch
    // arrives as ctrl+wheel with much smaller steps.
    const px = e.deltaY * (e.deltaMode === 1 ? 16 : e.deltaMode === 2 ? canvas.clientHeight : 1);
    const step = px * (e.ctrlKey ? PINCH_RATE : WHEEL_RATE);
    cam.dolly(Math.exp(Math.max(-1, Math.min(1, step))), ...imagePoint(e.offsetX, e.offsetY));
    markDirty();
  }, { passive: false });

  // A double-click asks the next frame for the depth under the pointer; the
  // orbit pivot then moves onto that surface (see `pick`).
  let pickAt = null, pickBusy = false;
  on(canvas, "dblclick", (e) => { pickAt = { x: e.offsetX, y: e.offsetY }; markDirty(); });

  // ---- keyboard ----
  // Fly keys are read by position (e.code), so they sit under the same fingers
  // on any layout; every other shortcut is the character the key types.
  const held = new Set();
  let boost = false;
  on(window, "keyup", (e) => { held.delete(e.code); boost = e.shiftKey; });
  on(window, "blur", () => held.clear());
  on(window, "keydown", (e) => {
    // Let the widgets keep their own arrow/space handling while focused.
    const typing = e.target instanceof HTMLInputElement || e.target instanceof HTMLSelectElement;
    const k = e.key.length === 1 ? e.key.toLowerCase() : e.key;
    if (typing && k !== "Escape") return;
    // The browser's own "save page" is never what is wanted over a render.
    if ((e.metaKey || e.ctrlKey) && k === "s") { requestShot(); e.preventDefault(); return; }
    if (e.metaKey || e.ctrlKey || e.altKey) return;
    boost = e.shiftKey;
    const stride = e.shiftKey ? 10 : 1;

    if (e.code in FLY_KEYS) { held.add(e.code); takeControl(); markDirty(); }
    else if (k === " ") { setPlaying(!playing); }
    else if (k === "ArrowLeft") { setPlaying(false); setFrame(frameIndex() - stride); }
    else if (k === "ArrowRight") { setPlaying(false); setFrame(frameIndex() + stride); }
    else if (k === "Home") { setPlaying(false); setFrame(0); }
    else if (k === "End") { setPlaying(false); setFrame(frames - 1); }
    // 1 ... 9, then 0: the menu's first ten entries, in order.
    else if (k.length === 1 && k >= "0" && k <= "9") {
      const m = MODES[(+k + 9) % 10];
      if (m) setMode(m.value);
    }
    else if (k === "[") gotoCamera(camIndex - 1);
    else if (k === "]") gotoCamera(camIndex + 1);
    else if (k === "l") lockCtl.toggle();
    else if (k === "c") camsCtl.toggle();
    else if (k === "g") axesCtl.toggle();
    else if (k === "p") pointCtl.set(state.pointSize > 0 ? 0 : 2);
    else if (k === "t" && texFits) setTexture(!state.texture);
    else if (k === "." && levelCounts) setLevel(state.level + 1);
    else if (k === "," && levelCounts) setLevel(state.level - 1);
    else if (k === "v") autoCtl.toggle();
    else if (k === "r") resetView();
    else if (k === "f") { takeControl(); cam.glideTo(cam.framePose(), performance.now()); markDirty(); }
    else if (k === "u") { takeControl(); cam.glideTo(cam.levelPose(), performance.now()); markDirty(); }
    else if (k === "h") { document.body.classList.toggle("bare"); markDirty(); }
    else if (k === "?") setHelp($("help").hidden);
    else if (k === "Escape") setHelp(false);
    else if (k === "Tab") setPanel($("panel").hidden);
    else return;
    e.preventDefault();
  });

  // ---- what the camera is right now ----
  const viewMatrix = () => (state.lock ? meta.cameras[camIndex].w2c : cam.viewMatrix());
  const eyePosition = () => (state.lock ? poseOf(meta.cameras[camIndex]).eye : cam.eye);
  /** Locked, the dataset's own intrinsics letterboxed into the canvas, so a
   *  locked view compares directly with the ground-truth frame.  Free, the
   *  panel's field of view centred on the canvas. */
  function intrinsics(w, h) {
    if (state.lock) {
      const c = meta.cameras[camIndex];
      const s = Math.min(w / c.width, h / c.height);
      return { fx: c.fx * s, fy: c.fy * s,
               cx: c.cx * s + (w - c.width * s) / 2,
               cy: c.cy * s + (h - c.height * s) / 2 };
    }
    const fy = h / (2 * Math.tan(cam.fovY / 2));
    return { fx: fy, fy, cx: w / 2, cy: h / 2 };
  }

  // ---- PNG capture ----
  let shotPending = false;
  const requestShot = () => { shotPending = true; markDirty(); status("saving PNG…"); };
  $("shot").onclick = requestShot;

  async function grab(w, h) {
    const bytesPerRow = Math.ceil(w * 4 / 256) * 256;
    const staging = device.createBuffer({
      size: bytesPerRow * h, usage: GPUBufferUsage.COPY_DST | GPUBufferUsage.MAP_READ,
    });
    const enc = device.createCommandEncoder();
    enc.copyTextureToBuffer({ texture: ctx.getCurrentTexture() },
                            { buffer: staging, bytesPerRow }, { width: w, height: h });
    device.queue.submit([enc.finish()]);
    await staging.mapAsync(GPUMapMode.READ);
    const src = new Uint8Array(staging.getMappedRange());
    const img = new ImageData(w, h);
    const bgra = format.startsWith("bgra");
    for (let y = 0; y < h; y++) {
      for (let x = 0; x < w; x++) {
        const s = y * bytesPerRow + x * 4, d = (y * w + x) * 4;
        img.data[d] = src[s + (bgra ? 2 : 0)];
        img.data[d + 1] = src[s + 1];
        img.data[d + 2] = src[s + (bgra ? 0 : 2)];
        img.data[d + 3] = 255;          // the backdrop pass already made it opaque
      }
    }
    staging.unmap();
    staging.destroy();

    const out = document.createElement("canvas");
    out.width = w; out.height = h;
    const g = out.getContext("2d");
    g.putImageData(img, 0, 0);
    // A scene whose licence asks for its notice on derived images (scene.credit) carries it on the PNG too.
    if (scene.credit) {
      const px = Math.max(11, Math.round(h / 60)), pad = Math.round(px * 0.8);
      g.font = `${px}px ui-sans-serif, system-ui, sans-serif`;
      g.textBaseline = "bottom";
      const tw = g.measureText(scene.credit).width;
      g.fillStyle = "rgba(11, 13, 16, .72)";
      g.fillRect(pad - px * 0.5, h - pad - px * 1.5, tw + px, px * 1.8);
      g.fillStyle = "#e6e8ea";
      g.fillText(scene.credit, pad, h - pad);
    }
    out.toBlob((blob) => {
      const url = URL.createObjectURL(blob);
      const a = document.createElement("a");
      a.href = url;
      a.download = `prismatlas_${modeOf(state.mode).label.replace(/[\s/]+/g, "-")}_f${frameIndex()}.png`;
      a.click();
      setTimeout(() => URL.revokeObjectURL(url), 5000);
      status(loaded);
    });
  }

  // ---- picking ----
  /** Find the surface under canvas pixel (px, py) and make it the orbit pivot.
   *
   *  The splats are drawn once more with their depth as the colour (MODE_PICK),
   *  scissored to that one pixel, and the pixel is read back: red over alpha is
   *  the blended depth the trainer's depth map holds there.  `uni` is the frame's
   *  uniform block; the caller rewrites the buffer before drawing the frame.
   */
  function pick(uni, px, py, view, eye, k) {
    const pickUni = uni.slice();
    pickUni[28] = MODE_PICK;
    const pickU32 = new Uint32Array(pickUni.buffer);
    pickU32[51] = 0;
    pickU32.fill(0, 56, 60);                  // the hardware path: its depth-sorted list blends the depth
    device.queue.writeBuffer(gUniform, 0, pickUni);

    const enc = device.createCommandEncoder();
    encodeOrdering(enc);
    const pass = enc.beginRenderPass({
      colorAttachments: [{
        view: hdrTex.createView(),
        clearValue: { r: 0, g: 0, b: 0, a: 0 },
        loadOp: "clear", storeOp: "store",
      }],
    });
    pass.setScissorRect(px, py, 1, 1);
    pass.setPipeline(pipeline);
    pass.setBindGroup(0, drawBind);
    pass.drawIndirect(gCounts, 16);
    pass.end();
    enc.copyTextureToBuffer({ texture: hdrTex, origin: [px, py] }, { buffer: gPick }, [1, 1]);
    device.queue.submit([enc.finish()]);

    pickBusy = true;
    gPick.mapAsync(GPUMapMode.READ).then(() => {
      const h = new Uint16Array(gPick.getMappedRange(0, 8));
      const depthSum = halfToFloat(h[0]), alpha = halfToFloat(h[3]);
      gPick.unmap();
      pickBusy = false;
      // Mostly empty space has no surface to stand on; leave the pivot alone.
      if (!(alpha > 0.2) || !(depthSum > 0)) return;
      const z = depthSum / alpha;
      const x = (px + 0.5 - k.cx) / k.fx * z, y = (py + 0.5 - k.cy) / k.fy * z;
      const point = [0, 1, 2].map((i) => eye[i] + view[i] * x + view[4 + i] * y + view[8 + i] * z);
      cam.glideTo(cam.focusPose(point), performance.now());
      markDirty();
    }).catch(() => { pickBusy = false; });
  }

  // ---- adaptive resolution ----
  // Fill rate is what limits a splat viewer, and a Retina display has four
  // times the pixels of the same window at 1x.  While the view is changing the
  // internal resolution follows the measured frame time; the moment it settles
  // one full-resolution frame is drawn.  PNG capture always renders at full.
  let autoScale = 1, avgMs = FRAME_BUDGET_MS, goodFrames = 0;
  function adapt(ms) {
    avgMs = avgMs * 0.8 + ms * 0.2;
    if (avgMs > FRAME_BUDGET_MS * 1.15) {
      autoScale = Math.max(0.3, autoScale * 0.85);
      avgMs = FRAME_BUDGET_MS; goodFrames = 0;
    } else if (avgMs < FRAME_BUDGET_MS * 0.85 && ++goodFrames >= 30) {
      autoScale = Math.min(1, autoScale * 1.1);
      goodFrames = 0;
    }
  }

  // ---- render loop ----
  let fpsMeter = 0, lastRendered = 0, renderedLast = false, lastFull = true;
  function frame(now) {
    if (signal.aborted) return;
    const dt = (now - lastFrame) / 1000;
    lastFrame = now;

    if (playing && frames > 1) {
      // Play at the capture's own rate rather than a fixed loop duration, so a
      // 300-frame sequence takes 10 s at 30 fps instead of racing past.
      let next = time + (dt * captureFps * state.speed) / (frames - 1);
      if (next >= 1) {
        if (state.loop) next -= Math.floor(next);
        else { next = 1; setPlaying(false); }
      }
      time = next;
      timeEl.value = String(frameIndex());
      showFrame();
      markDirty();
    }

    // Two fingers: moving together pans, spreading dollies about their midpoint.
    // Read once per frame, not per finger, or half a pan would pass for a pinch.
    if (pinch && pointers.size >= 2) {
      const pair = pinchNow();
      if (pinch.span > 0 && pair.span > 0) {
        cam.pan(pair.x - pinch.x, pair.y - pinch.y, focalCss());
        cam.dolly(pinch.span / pair.span, ...imagePoint(pair.x, pair.y));
      }
      pinch = pair;
    }

    // Held fly keys move at a pace set by the zoom, per second rather than per
    // frame; a frame that took a long time must not turn into a leap.
    if (held.size) {
      let dir = [0, 0, 0];
      for (const code of held) dir = add(dir, FLY_KEYS[code]);
      const step = cam.flySpeed() * Math.min(dt, 0.1) * (boost ? FLY_BOOST : 1);
      cam.fly(dir[0] * step, dir[1] * step, dir[2] * step);
      markDirty();
    }
    if (cam.update(now)) markDirty();

    // A level switch fading in: s rises smoothly over LEVEL_FADE_FRAMES frames of the capture's clock.
    let fadeS = 1, fadeOn = 0, fadeFrom = -1;
    if (levelFade) {
      const x = (performance.now() - levelFade.start) / (1000 * LEVEL_FADE_FRAMES / captureFps);
      if (x >= 1) {
        levelFade = null;
        markDirty();                      // one more frame, with the new level alone
      } else {
        const c = Math.max(x, 0);
        fadeS = c * c * (3 - 2 * c);
        fadeOn = 1;
        fadeFrom = levelFade.from;
        markDirty();
      }
    }

    const idle = !playing && now - lastChange > 400;
    const full = shotPending || idle || !state.autoRes;
    // The trained order sorts each 16 px tile once, so where two large surfels cross the crossing is a 16 px staircase
    // (the trainer draws it too). The compute raster keeps those tiles and resorts every pixel by its own hit depth;
    // the depth view and the pick read the hardware path's one depth-sorted list.
    const raster = state.pixelOrder && state.mode !== 1;
    // At most 2 device pixels per CSS pixel, and no more than 1080p; the resolution slider scales from there.
    const cw = Math.max(1, canvas.clientWidth), ch = Math.max(1, canvas.clientHeight);
    const fit = Math.min(MAX_LONG / Math.max(cw, ch), MAX_SHORT / Math.min(cw, ch));
    const dpr = Math.min(window.devicePixelRatio || 1, 2, fit) * state.resScale * (full ? 1 : autoScale);
    const w = Math.max(1, Math.floor(canvas.clientWidth * dpr));
    const h = Math.max(1, Math.floor(canvas.clientHeight * dpr));
    const resized = canvas.width !== w || canvas.height !== h;
    if (!dirty && !resized) {
      renderedLast = false;
      if (idle && !$("stats").textContent.startsWith("idle")) showStats(true, w, h);
      requestAnimationFrame(frame);
      return;
    }
    if (resized) { canvas.width = w; canvas.height = h; }
    dirty = false;

    // Frame time only means something between two consecutive rendered
    // frames at the adaptive scale.
    const frameMs = now - lastRendered;
    lastRendered = now;
    if (renderedLast) {
      fpsMeter = fpsMeter * 0.9 + (1000 / Math.max(frameMs, 1e-3)) * 0.1;
      if (!full && !lastFull) adapt(frameMs);
    }
    renderedLast = true;
    lastFull = full;

    const view = viewMatrix();
    const { fx, fy, cx, cy } = intrinsics(w, h);
    const eye = eyePosition();
    uni.set([
      view[0], view[1], view[2], view[3],
      view[4], view[5], view[6], view[7],
      view[8], view[9], view[10], view[11],
      eye[0], eye[1], eye[2], 0,
      fx, fy, cx, cy,
      w, h, (0.5 * w) / fx, (0.5 * h) / fy,
      time, state.shDeg, state.level, meta.numSh,
      state.mode, state.splatScale, state.opacity, state.pointSize * dpr,
      depthLo, depthHi, stats.speedHi, stats.durationHi,
      // raster.clip_cull: the culls and blend order the model was trained with.
      state.cull, meta.cullNear ?? meta.near * 0.1, radiusBuf ? 1 : 0, meta.clipCull ? 1 : 0,
      // A grid spans +-rangeSigma, so it has resolution / (2 rangeSigma) texels per sigma.
      state.texture ? texMeta.channels : 0,
      texMeta ? texMeta.resolution : 0,
      texMeta ? texMeta.resolution / (2 * texMeta.rangeSigma) : 0,
      texMeta ? texMeta.border : 0,
      // How a texel's colour meets the SH colour, as the trainer's TEX_MUL_RGB / TEX_CLAMP_RGB /
      // TEX_FILTER_CENTRE; older exports have none of them.
      texMeta && texMeta.mulRgb ? 1 : 0,
      texMeta && texMeta.clampRgb ? 1 : 0,
      texMeta && texMeta.filterCentre ? 1 : 0,
      0,
    ]);
    uniU32[48] = cap;                 // Uniforms.inst.x: the instances the sort buffers hold
    uniU32[49] = levelCounts ? levelCounts.length : 0;        // inst.y: the model's levels
    uni[52] = fadeFrom; uni[53] = fadeS; uni[54] = fadeOn; uni[55] = 0;   // fade: a level switch in progress
    uniU32[50] = 0;                                           // inst.z: the hardware path's order tile (16 px)
    uniU32[51] = raster ? PIXEL_WINDOW : 0;                   // inst.w: the compute raster's per-pixel window
    const sortp = raster ? rasterParams(w, h, meta.cullNear ?? meta.near * 0.1) : [0, 0, 0, 0];
    uniU32.set(sortp, 56);                                    // sortp: 0 depth bits = the hardware path
    lastRaster = raster;
    ensureHdr(w, h);
    if (pickAt && !pickBusy) {
      const px = Math.max(0, Math.min(w - 1, Math.floor(pickAt.x * w / canvas.clientWidth)));
      const py = Math.max(0, Math.min(h - 1, Math.floor(pickAt.y * h / canvas.clientHeight)));
      pick(uni, px, py, view, eye, { fx, fy, cx, cy });
    }
    pickAt = null;
    device.queue.writeBuffer(gUniform, 0, uni);

    // world -> clip for the gizmos, stored column major for WGSL.
    const far = Math.max(meta.far, cam.dist + meta.sceneRadius * 4) * 4;
    const mvp = mul4(projection(fx, fy, cx, cy, w, h, meta.near * 0.01, far), view);
    for (let c = 0; c < 4; c++) {
      for (let r = 0; r < 4; r++) overlayUni[c * 4 + r] = mvp[r * 4 + c];
    }
    overlayUni.set([w, h, Math.max(1.5, dpr * 1.2), 0], 16);
    overlayUni.set([...BACKDROPS[state.bg], 1], 20);
    device.queue.writeBuffer(gOverlayUniform, 0, overlayUni);

    const enc = device.createCommandEncoder();
    encodeOrdering(enc, raster);
    const copyStats = !statsBusy;
    if (copyStats) enc.copyBufferToBuffer(gStats, 0, gStatsRead, 0, 16);

    if (raster) {
      // Tile ranges of the tile-major list, then one workgroup per 16 px tile writes every pixel of hdrTex.
      device.queue.writeBuffer(gRangesParams, 0, new Uint32Array([sortp[3], 0, 0, 0]));
      enc.clearBuffer(gRanges);
      enc.copyBufferToBuffer(gCounts, 0, gCountCopy, 0, 16);
      const cp = enc.beginComputePass();
      cp.setPipeline(kRanges);
      cp.setBindGroup(0, rangesBind);
      cp.dispatchWorkgroupsIndirect(gCounts, 32);
      const fast = state.mode === 0 && fastTexels;
      cp.setPipeline(fast ? kRasterFast : kRaster);
      cp.setBindGroup(0, fast ? rasterFastBind : rasterBind);
      cp.dispatchWorkgroups(Math.ceil(w / RASTER_TILE), Math.ceil(h / RASTER_TILE));
      cp.end();
    }

    const blend = enc.beginRenderPass({
      colorAttachments: [{
        view: hdrTex.createView(),
        clearValue: { r: 0, g: 0, b: 0, a: 0 },
        loadOp: raster ? "load" : "clear", storeOp: "store",
      }],
    });
    if (!raster) {
      blend.setPipeline(pipeline);
      blend.setBindGroup(0, drawBind);
      blend.drawIndirect(gCounts, 16);
    }
    // Backdrop after the splats: it fills whatever coverage they left behind.
    blend.setPipeline(bgPipeline);
    blend.setBindGroup(0, bgBind);
    blend.draw(4);
    blend.end();

    // Clamp once onto the canvas, then the gizmos on top.
    const pass = enc.beginRenderPass({
      colorAttachments: [{
        view: ctx.getCurrentTexture().createView(),
        clearValue: { r: 0, g: 0, b: 0, a: 1 },
        loadOp: "clear", storeOp: "store",
      }],
    });
    pass.setPipeline(presentPipeline);
    pass.setBindGroup(0, presentBind);
    pass.draw(4);
    if (lineCount > 0) {
      pass.setPipeline(linePipeline);
      pass.setBindGroup(0, lineBind);
      pass.setVertexBuffer(0, lineBuf);
      pass.draw(4, lineCount);
    }
    pass.end();
    device.queue.submit([enc.finish()]);
    if (copyStats) readStats(raster);

    if (shotPending) { shotPending = false; grab(w, h); }

    showStats(idle, w, h);
    if (!$("legend").hidden) {
      const cats = modeOf(state.mode).cats;
      const [lo, hi] = cats || legendRange().map(fmt);
      $("legLo").textContent = lo;
      $("legHi").textContent = hi;
    }
    requestAnimationFrame(frame);
  }

  let statsArgs = [false, 0, 0];
  function showStats(idle, w, h) {
    statsArgs = [idle, w, h];
    $("stats").textContent =
      (idle ? "idle" : `${fpsMeter.toFixed(0)} fps · ${(1000 / Math.max(fpsMeter, 1e-6)).toFixed(1)} ms`)
      + ` · ${w}×${h} · ${visible.toLocaleString()} / ${N.toLocaleString()} live`;
  }
  const fmt = (v) => (Math.abs(v) >= 100 ? v.toFixed(0) : v.toFixed(2));
  function legendRange() {
    if (state.mode === 1) return [depthLo, depthHi];
    if (state.mode === 4) return [0, stats.speedHi];
    if (state.mode === 5) return [0, stats.durationHi];
    if (state.mode === 9) return [0, 1.25];                    // DETAIL_HI in splat.slang
    if (state.mode === 11) return [0, levelCounts ? levelCounts.length - 1 : 0];
    return [0, 1];
  }

  // The live camera and settings, for the devtools console and the browser tests.
  // `visible` (primitives drawn in the last frame read back) and `cap` (instances the sort holds) are read-only;
  // counts() orders the last frame's view again and resolves to its exact counts.
  async function counts() {
    const read = buffer(16, B.COPY_DST | B.MAP_READ);
    const enc = device.createCommandEncoder();
    encodeOrdering(enc, lastRaster);
    enc.copyBufferToBuffer(gCounts, 0, read, 0, 16);
    device.queue.submit([enc.finish()]);
    await read.mapAsync(GPUMapMode.READ);
    const [listed, needed, primitives] = new Uint32Array(read.getMappedRange());
    read.unmap();
    read.destroy();
    return { listed, needed, primitives };
  }
  window.viewer = { cam, state, meta, counts, get visible() { return visible; }, get cap() { return cap; },
                    get fading() { return !!levelFade; } };

  markDirty();
  frame(performance.now());       // draws immediately, then self-schedules
  return true;
}

// ------------------------------------------------------------------- scenes
// A site built by pack.py lists its scenes in the page itself (#scenes) and gets
// a picker for them.  Served by serve.py there is the one scene, under scene/,
// and none of this shows.
function boot() {
  const listed = $("scenes") ? JSON.parse($("scenes").textContent) : [];
  const scenes = listed.length ? listed : [{ dir: "scene/" }];
  const megabytes = (bytes) => (bytes / 1e6).toFixed(0);
  const cards = [];
  let live = null, current = -1;
  /** Scroll the scene menu so `card` sits in its middle. */
  const centre = (card, behavior = "smooth") => {
    const reel = $("reel");
    reel.scrollTo({ left: card.offsetLeft - (reel.clientWidth - card.offsetWidth) / 2, behavior });
  };

  // The notice over the scene's picture while it downloads and unpacks, or why it cannot be shown.
  const notice = (title, text, fraction = null, failed = false) => {
    const box = $("loading");
    box.hidden = false;
    box.classList.toggle("busy", fraction === null && !failed);
    box.classList.toggle("failed", failed);
    $("loadTitle").textContent = title;
    $("loadText").textContent = text;
    if (fraction !== null) box.style.setProperty("--f", fraction.toFixed(3));
  };

  // The controls, once per visit, until the scene is first touched.
  let hinted = false;
  const hint = () => {
    if (hinted) return;
    hinted = true;
    const el = $("hint");
    el.hidden = false;
    const gone = () => el.classList.add("gone");
    setTimeout(gone, 9000);
    for (const type of ["pointerdown", "wheel", "keydown", "touchstart"]) {
      addEventListener(type, gone, { once: true, passive: true });
    }
  };

  // The scene's credit line (scene.credit, with scene.creditLink to its licence), kept on screen while it shows.
  const credit = (scene) => {
    const el = $("credit");
    el.replaceChildren();
    el.hidden = !scene.credit;
    if (!scene.credit) return;
    el.append(scene.credit);
    if (scene.creditLink) {
      const a = document.createElement("a");
      a.href = scene.creditLink;
      a.target = "_blank";
      a.rel = "noopener";
      a.textContent = "licence";
      el.append(a);
    }
  };

  const open = (i) => {
    if (i === current) return;
    current = i;
    if (live) live.abort();
    live = new AbortController();
    const { signal } = live, scene = scenes[i], card = cards[i];

    cards.forEach((c, k) => {
      c.setAttribute("aria-pressed", String(k === i));
      c.style.removeProperty("--loaded");
    });
    if (card) {
      centre(card);
      // The link then reopens on this scene; a frame that forbids it loses nothing else.
      try { history.replaceState(null, "", "#" + scene.name); } catch { /* sandboxed */ }
    }
    // The scene's picture stands in for it until its first frame is drawn.
    $("poster").hidden = !scene.thumb;
    if (scene.thumb) $("poster").src = scene.thumb;
    credit(scene);
    const title = scene.name || "scene";
    notice(title, "starting…");

    const progress = (f) => {
      if (signal.aborted) return;
      if (card) card.style.setProperty("--loaded", f.toFixed(3));
      if (f < 1) {
        const text = scene.bytes ? `downloading ${megabytes(f * scene.bytes)} / ${megabytes(scene.bytes)} MB`
                                 : `downloading ${Math.round(f * 100)} %`;
        status(`${text} (${title})`);
        notice(title, text, f);
      } else {
        status(`unpacking ${title}…`);
        notice(title, "unpacking…");
      }
    };
    main(scene, signal, progress).then((drawn) => {
      if (signal.aborted) return;
      if (!drawn) {                         // no WebGPU, no adapter: main said why in the status line
        notice("Cannot show this scene", $("status").textContent, null, true);
        return;
      }
      $("poster").hidden = true;
      $("loading").hidden = true;
      if (card) card.style.removeProperty("--loaded");
      hint();
    }).catch((e) => {
      if (signal.aborted) return;           // a fetch cut short by the next scene
      status("error: " + e.message);
      notice(`Could not load ${title}`, e.message, null, true);
      console.error(e);
    });
  };

  if (listed.length) {
    for (const [i, scene] of scenes.entries()) {
      const card = document.createElement("button");
      card.type = "button";
      card.className = "card";
      card.title = (scene.note ? scene.note + "\n" : "")
                 + `${scene.primitives.toLocaleString()} primitives, ${scene.frames} frames, `
                 + `${megabytes(scene.bytes)} MB to download`;
      const picture = new Image();
      picture.src = scene.thumb;
      picture.alt = "";
      const name = document.createElement("span");
      name.className = "name";
      name.textContent = scene.name;
      const size = document.createElement("span");
      size.className = "size";
      size.textContent = `${Math.round(scene.primitives / 1e3)}k · `
                       + (scene.levels ? `${scene.levels} levels · ` : "") + `${megabytes(scene.bytes)} MB`;
      card.append(picture, name, size);
      if (scene.note) {
        const note = document.createElement("span");
        note.className = "note";
        note.textContent = scene.note;
        card.append(note);
      }
      card.onclick = () => open(i);
      $("reel").append(card);
      cards.push(card);
    }
    const step = (by) => open((current + by + scenes.length) % scenes.length);
    $("pickPrev").onclick = () => step(-1);
    $("pickNext").onclick = () => step(1);
    $("pickPrev").hidden = $("pickNext").hidden = scenes.length < 2;
    // The menu folds away with its own ▴ button, the footer's "scenes" toggle or M, and comes back with either of
    // the last two.
    const setPicker = (on) => {
      $("picker").hidden = !on;
      $("scenesToggle").classList.toggle("on", on);
      if (on && cards[current]) centre(cards[current], "auto");      // a scene picked while it was away
    };
    $("scenesToggle").hidden = false;
    $("scenesToggle").onclick = () => setPicker($("picker").hidden);
    $("pickHide").onclick = () => setPicker(false);
    addEventListener("keydown", (e) => {
      const typing = e.target instanceof HTMLInputElement || e.target instanceof HTMLSelectElement;
      if (typing) return;
      if (e.key === "PageUp" || e.key === "PageDown") step(e.key === "PageUp" ? -1 : 1);
      else if (e.key.toLowerCase() === "m" && !e.metaKey && !e.ctrlKey && !e.altKey) setPicker($("picker").hidden);
      else return;
      e.preventDefault();
    });
    setPicker(true);
    // A packed site is for visitors: the scene first, the settings one click (or Tab) away.
    $("panel").hidden = true;
    $("panelToggle").classList.remove("on");
  }

  const named = scenes.findIndex((s) => s.name && s.name === location.hash.slice(1));
  open(Math.max(named, 0));
}

boot();

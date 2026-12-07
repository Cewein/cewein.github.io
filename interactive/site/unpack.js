// pack.py's stream, undone.
//
// A packed scene arrives as a stream cut into pieces, each the pixels of a PNG,
// holding each field of every primitive quantised and laid out a byte plane at
// a time (see the layout notes in pack.py).  This turns it back into the buffers
// export.py writes -- geometry, SH, texels, flat-top radii, level intervals -- so
// nothing after the download knows which of the two exporters a scene came from.
//
// The header in meta.json says, for each section, which field it is and how its
// codes map to numbers.  Every codec but the exact one is a table lookup: the
// table is the header's own levels (lut8), or built from two numbers (u16), or
// the half-float values (f16), so the loops below never do arithmetic per value.

/** IEEE half float -> number. */
export function halfToFloat(h) {
  const e = (h >> 10) & 31, m = h & 1023, sign = h & 0x8000 ? -1 : 1;
  if (e === 0) return sign * m * 2 ** -24;
  if (e === 31) return m ? NaN : sign * Infinity;
  return sign * (1 + m / 1024) * 2 ** (e - 15);
}

/** The number each code of section `s` stands for. */
function levels(s) {
  if (s.codec === "lut8" || s.codec === "palette") return Float32Array.from(s.lut);
  const t = new Float32Array(65536);
  if (s.codec === "f16") {
    for (let k = 0; k < 65536; k++) t[k] = halfToFloat(k);
    return t;
  }
  for (let k = 0; k < 65536; k++) {
    const v = s.lo + (s.hi - s.lo) * (k / 65535);
    t[k] = s.log ? Math.exp(v) : v;
  }
  return t;
}

/** Decode section `s` of `bytes` into `dst`: component c of primitive i lands
 *  at dst[i * stride + at[c]]. */
function place(bytes, s, n, dst, stride, at) {
  const { comps, offset } = s;

  if (s.codec === "f32") {
    const word = new Uint32Array(1), value = new Float32Array(word.buffer);
    for (let c = 0; c < comps; c++) {
      const p = offset + c * 4 * n, a = at[c];
      for (let i = 0; i < n; i++) {
        word[0] = bytes[p + i] | (bytes[p + n + i] << 8)
                | (bytes[p + 2 * n + i] << 16) | (bytes[p + 3 * n + i] << 24);
        dst[i * stride + a] = value[0];
      }
    }
    return;
  }

  const table = levels(s);

  // A palette: `count` rows of lut8 entries, then the row each primitive uses.
  if (s.codec === "palette") {
    const rows = s.count, palette = new Float32Array(rows * comps);
    for (let c = 0; c < comps; c++) {
      const p = offset + c * rows;
      for (let r = 0; r < rows; r++) palette[r * comps + c] = table[bytes[p + r]];
    }
    const lo = offset + rows * comps, hi = lo + n;
    for (let i = 0; i < n; i++) {
      const row = (bytes[lo + i] | (bytes[hi + i] << 8)) * comps, o = i * stride;
      for (let c = 0; c < comps; c++) dst[o + at[c]] = palette[row + c];
    }
    return;
  }

  const wide = s.codec !== "lut8";
  for (let c = 0; c < comps; c++) {
    const p = offset + c * (wide ? 2 : 1) * n, a = at[c];
    if (wide) {
      for (let i = 0; i < n; i++) dst[i * stride + a] = table[bytes[p + i] | (bytes[p + n + i] << 8)];
    } else {
      for (let i = 0; i < n; i++) dst[i * stride + a] = table[bytes[p + i]];
    }
  }
}

/** The unzipped stream `bytes` as the viewer's buffers: { geom, sh, tex, radius, levels },
 *  each an ArrayBuffer laid out as export.py's file of the same name, or null. */
export function unpack(meta, bytes) {
  const n = meta.numPrimitives, shFloats = meta.numSh * 3;
  const geom = new Float32Array(n * 16), sh = new Float32Array(n * shFloats);
  const t = meta.texture;
  const cells = t ? t.resolution * t.resolution : 0, channels = t ? t.channels : 0;
  const tex = t ? new Float32Array(n * cells * channels) : null;
  const radius = meta.flatTop ? new Float32Array(n) : null;
  // A model with levels: each row's (lo, hi), exact, then packed as levels.bin packs it.
  const interval = meta.levels ? new Float32Array(n * 2) : null;

  const run = (start, count, step = 1) => Array.from({ length: count }, (_, i) => start + i * step);
  // field -> [buffer, floats per primitive there, where each component lands].
  // Slot 10 of the geometry is the surfel's inert third scale and stays zero.
  const places = {
    position: [geom, 16, [0, 1, 2]],
    time: [geom, 16, [3]],
    duration: [geom, 16, [4]],
    velocity: [geom, 16, [5, 6, 7]],
    scale: [geom, 16, [8, 9]],
    rotation: [geom, 16, [11, 12, 13, 14]],
    opacity: [geom, 16, [15]],
    sh0: [sh, shFloats, [0, 1, 2]],
    shN: [sh, shFloats, run(3, shFloats - 3)],
    radius: [radius, 1, [0]],
    levels: [interval, 2, [0, 1]],
    // Texels are channels innermost with alpha last, as the kernel reads them.
    texRgb: [tex, cells * channels, run(0, cells * 3).map((j) => ((j / 3) | 0) * channels + j % 3)],
    texAlpha: [tex, cells * channels, run(channels - 1, cells, channels)],
  };

  for (const s of meta.packed.sections) {
    const [dst, stride, at] = places[s.name] || [];
    if (!dst) throw new Error(`packed scene has a "${s.name}" section this viewer cannot place`);
    place(bytes, s, n, dst, stride, at);
  }

  // Quantising each component moved the quaternions off the unit sphere.
  for (let o = 11; o < geom.length; o += 16) {
    const len = Math.hypot(geom[o], geom[o + 1], geom[o + 2], geom[o + 3]) || 1;
    geom[o] /= len; geom[o + 1] /= len; geom[o + 2] /= len; geom[o + 3] /= len;
  }

  let levels = null;
  if (interval) {
    const words = new Uint32Array(n);
    for (let i = 0; i < n; i++) words[i] = (interval[2 * i] | (interval[2 * i + 1] << 16)) >>> 0;
    levels = words.buffer;
  }

  return { geom: geom.buffer, sh: sh.buffer, tex: tex && tex.buffer, radius: radius && radius.buffer, levels };
}

/** The pixels of one of pack.py's PNG pieces, which are a piece of the stream.
 *
 *  pack.py writes each as an 8-bit grey image with unfiltered rows, so inflating
 *  the image data and dropping every row's leading filter byte is the whole
 *  decode.  It is done here rather than by drawing the image: canvas read-back
 *  is perturbed on purpose by some browsers' privacy modes, and one flipped bit
 *  in a byte plane moves a primitive. */
async function pngPixels(file) {
  const view = new DataView(file.buffer, file.byteOffset, file.byteLength);
  const body = [];
  let width = 0, height = 0;
  for (let p = 8; p < file.length;) {                 // after the 8-byte signature
    const size = view.getUint32(p);
    const kind = String.fromCharCode(file[p + 4], file[p + 5], file[p + 6], file[p + 7]);
    if (kind === "IHDR") { width = view.getUint32(p + 8); height = view.getUint32(p + 12); }
    if (kind === "IDAT") body.push(file.subarray(p + 8, p + 8 + size));
    p += 12 + size;
  }
  const inflate = new Blob(body).stream().pipeThrough(new DecompressionStream("deflate"));
  const rows = new Uint8Array(await new Response(inflate).arrayBuffer());
  if (rows.length !== height * (width + 1)) throw new Error("a scene piece is not a PNG pack.py wrote");
  const pixels = new Uint8Array(width * height);
  for (let y = 0; y < height; y++) {
    pixels.set(rows.subarray(y * (width + 1) + 1, (y + 1) * (width + 1)), y * width);
  }
  return pixels;
}

/** Download a packed scene's pieces from `dir` and join them into its stream.
 *  `progress` hears the fraction downloaded, from 0 to 1. */
export async function fetchPacked(dir, packed, signal, progress) {
  let got = 0;
  const pieces = await Promise.all(packed.chunks.map(async (name) => {
    const r = await fetch(dir + name, { signal });
    if (!r.ok) throw new Error(`${dir}${name}: ${r.status}`);
    const reader = r.body.getReader(), parts = [];
    for (;;) {
      const { done, value } = await reader.read();
      if (done) break;
      parts.push(value);
      got += value.length;
      progress(Math.min(1, got / packed.bytes));
    }
    return pngPixels(new Uint8Array(await new Blob(parts).arrayBuffer()));
  }));
  // Only the last piece is padded, to a whole row; the stream's length trims it.
  const stream = new Uint8Array(packed.rawBytes);
  let at = 0;
  for (const piece of pieces) {
    stream.set(piece.subarray(0, Math.min(piece.length, stream.length - at)), at);
    at += piece.length;
  }
  return stream;
}

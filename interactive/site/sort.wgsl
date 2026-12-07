// GPU ordering for the splat pass.
//
// Splat alpha blending is order dependent, so every frame needs the visible
// instances listed front to back.  splat.slang's `preprocess` has already
// counted the instances each primitive is drawn as (one, or with R1's culls
// one per tile of its box); this file and splat.slang's `instances` turn that
// into a sorted list without a round trip through the CPU:
//
//   compaction   scanBlocks: the per-workgroup instance counts the preprocess
//                wrote become slots; splat.slang's `instances` then writes the
//                dense (key, slot) list and each slot's (primitive, tile).  A
//                prefix scan rather than an atomic append, so the list order --
//                and therefore the tie-break for equal keys in the stable sort
//                below -- is the same every frame.  Atomics would let
//                co-located splats swap blend order between frames and shimmer.
//                The list holds at most P.capacity instances; scanBlocks keeps
//                the count a frame needed, and viewer.js grows the buffers.
//   radix sort   upsweep + scanHist + scatter, once per 4-bit digit.  Least
//                significant digit first; each pass is stable, so after the
//                last one the list is ordered by the whole key.  Six passes
//                cover the 24-bit keys.
//   depthStats   the sorted keys are the depth CDF, so the 1st and 99th
//                percentiles the depth view normalises against cost two loads.
//
// Every dispatch runs over the maximum count (all N primitives, or the number
// of sort blocks that would hold the capacity) and reads the live count off the
// GPU, so the CPU never has to know how many survived.  The draw is indirect
// for the same reason.

struct SortParams {
    shift : u32,            // radix pass: bit offset of the digit being sorted
    numBlocks : u32,        // preprocess / compaction blocks (256 primitives each)
    sortBlocks : u32,       // radix blocks (BLOCK elements each)
    capacity : u32,         // instances the sort buffers hold
};

// Each entry point uses a subset of these; viewer.js binds only what each
// pipeline's auto layout asks for.
@group(0) @binding(0) var<uniform> P : SortParams;
@group(0) @binding(1) var<storage, read_write> blockVisible : array<u32>;   // counts in, exclusive offsets out
@group(0) @binding(2) var<storage, read_write> counts : array<u32>;    // [0] instances listed, [1] needed, [2] primitives;
                                                                       // [4..8) indirect draw args; [8..11) `ranges` dispatch
@group(0) @binding(3) var<storage, read> blockPrims : array<u32>;      // per block: primitives kept
@group(0) @binding(4) var<storage, read> keysIn : array<u32>;
@group(0) @binding(5) var<storage, read> valsIn : array<u32>;
@group(0) @binding(6) var<storage, read_write> keysOut : array<u32>;
@group(0) @binding(7) var<storage, read_write> valsOut : array<u32>;
@group(0) @binding(8) var<storage, read_write> hist : array<u32>;      // sortBlocks x BINS digit counts, then offsets
@group(0) @binding(9) var<storage, read_write> stats : array<u32>;     // depthLo key, depthHi key, primitives, instances needed
@group(0) @binding(10) var<storage, read_write> tileRange : array<u32>; // compute raster: [start, end) of each tile's run

const WG : u32 = 256u;
const ELEMS : u32 = 8u;                  // keys per thread in a radix block
const BLOCK : u32 = WG * ELEMS;          // 2048; keep in sync with viewer.js
const BINS : u32 = 16u;                  // 4-bit digits

// ----------------------------------------------------------- scan helpers
var<workgroup> scan1 : array<u32, WG>;
var<workgroup> liveShared : u32;

/** The instances listed this frame, as a workgroup-uniform value: the radix passes are dispatched over the
 *  capacity, and a block past the live count returns at once instead of scanning empty keys.  Must be called
 *  from uniform control flow. */
fn liveCount(lid : u32) -> u32 {
    if (lid == 0u) { liveShared = counts[0]; }
    return workgroupUniformLoad(&liveShared);
}

/** Exclusive prefix sum of one value per thread across the workgroup.
 *  Returns (exclusive prefix, workgroup total).  Must be called from uniform
 *  control flow. */
fn wgScan(lid : u32, v : u32) -> vec2<u32> {
    scan1[lid] = v;
    workgroupBarrier();
    for (var o = 1u; o < WG; o = o << 1u) {
        var add = 0u;
        if (lid >= o) { add = scan1[lid - o]; }
        workgroupBarrier();
        scan1[lid] = scan1[lid] + add;
        workgroupBarrier();
    }
    let inclusive = scan1[lid];
    let total = scan1[WG - 1u];
    workgroupBarrier();                  // so the next call can overwrite scan1
    return vec2<u32>(inclusive - v, total);
}

// Sixteen digit counts per thread, packed two 16-bit lanes per word.  A block
// holds BLOCK = 2048 keys, so no lane can overflow.
//
// Locals of this type are always written `var x = Counts();`: WGSL says a
// bare `var x : Counts;` is zeroed each time the declaration runs, but at
// least one compiler hoists the zeroing out of loops, and a scan that keeps
// adding last iteration's partner value is wrong in a way that is very hard to
// see from the totals alone.
alias Counts = array<u32, 8>;
var<workgroup> scan8 : array<u32, WG * 8u>;

fn lane(c : Counts, digit : u32) -> u32 {
    return (c[digit >> 1u] >> ((digit & 1u) * 16u)) & 0xFFFFu;
}

/** Exclusive prefix of the packed counts across the workgroup.  The totals
 *  are left in the last thread's slots of `scan8`. */
fn wgScan8(lid : u32, c : Counts) -> Counts {
    for (var j = 0u; j < 8u; j++) { scan8[lid * 8u + j] = c[j]; }
    workgroupBarrier();
    for (var o = 1u; o < WG; o = o << 1u) {
        var add = Counts();
        if (lid >= o) {
            for (var j = 0u; j < 8u; j++) { add[j] = scan8[(lid - o) * 8u + j]; }
        }
        workgroupBarrier();
        for (var j = 0u; j < 8u; j++) { scan8[lid * 8u + j] = scan8[lid * 8u + j] + add[j]; }
        workgroupBarrier();
    }
    var ex = Counts();
    for (var j = 0u; j < 8u; j++) { ex[j] = scan8[lid * 8u + j] - c[j]; }
    return ex;
}

// -------------------------------------------------------------- compaction
/** Single workgroup: exclusive scan of the per-block instance counts, in
 *  place, and the totals into `counts`: the instances listed (at most the
 *  capacity) as the number the later stages read and as the instance count
 *  of the indirect draw, the instances needed, and the primitives kept. */
@compute @workgroup_size(256)
fn scanBlocks(@builtin(local_invocation_index) lid : u32) {
    let per = (P.numBlocks + WG - 1u) / WG;      // contiguous blocks per thread
    let lo = lid * per;
    let hi = min(lo + per, P.numBlocks);
    var sum = 0u;
    var prims = 0u;
    for (var b = lo; b < hi; b++) { sum += blockVisible[b]; prims += blockPrims[b]; }
    let r = wgScan(lid, sum);
    var run = r.x;
    for (var b = lo; b < hi; b++) {
        let c = blockVisible[b];
        blockVisible[b] = run;
        run += c;
    }
    let kept = wgScan(lid, prims).y;
    if (lid == 0u) {
        let listed = min(r.y, P.capacity);
        counts[0] = listed;
        counts[1] = r.y;
        counts[2] = kept;
        counts[4] = 4u;          // vertices per quad
        counts[5] = listed;      // instances
        counts[6] = 0u;
        counts[7] = 0u;
        counts[8] = (listed + WG - 1u) / WG;   // workgroups of `ranges`
        counts[9] = 1u;
        counts[10] = 1u;
    }
}

// -------------------------------------------------------------- radix sort
/** Digit counts of this thread's ELEMS consecutive keys. */
fn digitCounts(base : u32, n : u32) -> Counts {
    var c = Counts();
    for (var e = 0u; e < ELEMS; e++) {
        let i = base + e;
        if (i < n) {
            let d = (keysIn[i] >> P.shift) & (BINS - 1u);
            c[d >> 1u] += 1u << ((d & 1u) * 16u);
        }
    }
    return c;
}

/** Per block: how many keys carry each digit. */
@compute @workgroup_size(256)
fn upsweep(@builtin(local_invocation_index) lid : u32,
           @builtin(workgroup_id) wid : vec3<u32>) {
    let n = liveCount(lid);
    if (wid.x * BLOCK >= n) { return; }
    let c = digitCounts(wid.x * BLOCK + lid * ELEMS, n);
    let ex = wgScan8(lid, c);
    if (lid < BINS) {
        // Totals sit in the last thread's slots after the scan.
        hist[wid.x * BINS + lid] = (scan8[(WG - 1u) * 8u + (lid >> 1u)] >> ((lid & 1u) * 16u)) & 0xFFFFu;
    }
}

var<workgroup> binTotal : array<u32, BINS>;

/** Single workgroup: turn the per-block digit counts into the slot where each
 *  (block, digit) run starts -- digit-major, block-minor, which is what makes
 *  the scatter stable. */
@compute @workgroup_size(256)
fn scanHist(@builtin(local_invocation_index) lid : u32) {
    let live = (liveCount(lid) + BLOCK - 1u) / BLOCK;
    let per = (live + WG - 1u) / WG;
    let lo = lid * per;
    let hi = min(lo + per, live);
    for (var d = 0u; d < BINS; d++) {
        var sum = 0u;
        for (var b = lo; b < hi; b++) { sum += hist[b * BINS + d]; }
        let r = wgScan(lid, sum);
        var run = r.x;
        for (var b = lo; b < hi; b++) {
            let c = hist[b * BINS + d];
            hist[b * BINS + d] = run;
            run += c;
        }
        if (lid == 0u) { binTotal[d] = r.y; }
    }
    workgroupBarrier();
    // Every thread derives the same digit bases from the shared totals.
    var base = array<u32, BINS>();
    var acc = 0u;
    for (var d = 0u; d < BINS; d++) { base[d] = acc; acc += binTotal[d]; }
    for (var b = lo; b < hi; b++) {
        for (var d = 0u; d < BINS; d++) { hist[b * BINS + d] += base[d]; }
    }
}

/** Per block: move every key to its slot for this digit, keeping the input
 *  order among equal digits (thread order within the block, element order
 *  within the thread). */
@compute @workgroup_size(256)
fn scatter(@builtin(local_invocation_index) lid : u32,
           @builtin(workgroup_id) wid : vec3<u32>) {
    let n = liveCount(lid);
    if (wid.x * BLOCK >= n) { return; }
    let base = wid.x * BLOCK + lid * ELEMS;
    let c = digitCounts(base, n);
    let ex = wgScan8(lid, c);
    var seen = Counts();
    for (var e = 0u; e < ELEMS; e++) {
        let i = base + e;
        if (i < n) {
            let k = keysIn[i];
            let d = (k >> P.shift) & (BINS - 1u);
            let dst = hist[wid.x * BINS + d] + lane(ex, d) + lane(seen, d);
            keysOut[dst] = k;
            valsOut[dst] = valsIn[i];
            seen[d >> 1u] += 1u << ((d & 1u) * 16u);
        }
    }
}

// ------------------------------------------------------------- statistics
/** The 1st and 99th depth percentiles, read straight off the sorted keys. */
@compute @workgroup_size(1)
fn depthStats() {
    let n = counts[0];
    if (n > 0u) {
        stats[0] = keysIn[u32(f32(n) * 0.01)];
        stats[1] = keysIn[min(u32(f32(n) * 0.99), n - 1u)];
    } else {
        stats[0] = 0u;
        stats[1] = 0u;
    }
    stats[2] = counts[2];
    stats[3] = counts[1];
}

// ------------------------------------------------------- compute raster
/** One thread per sorted instance of a tile-major list (splat.slang tile_key; P.shift = the depth bits of a key): the
 *  first and one past the last instance of each tile, where the tile changes along the list. Tiles with no instance
 *  keep the [0, 0) the frame cleared them to. `counts` is bound to a copy of the counts here: the counts buffer itself
 *  is this dispatch's indirect argument, which no binding of the same dispatch may also hold. */
@compute @workgroup_size(256)
fn ranges(@builtin(global_invocation_id) gidv : vec3<u32>) {
    let n = counts[0];
    let i = gidv.x;
    if (i >= n) { return; }
    let t = keysIn[i] >> P.shift;
    if (i == 0u || (keysIn[i - 1u] >> P.shift) != t) { tileRange[2u * t] = i; }
    if (i + 1u == n || (keysIn[i + 1u] >> P.shift) != t) { tileRange[2u * t + 1u] = i + 1u; }
}

// GPU ordering for the splat pass.
//
// Splat alpha blending is order dependent, so every frame needs the visible
// primitives listed front to back.  splat.wgsl's `preprocess` has already
// given each primitive a depth key (or CULLED); this file turns that into a
// sorted index list without a round trip through the CPU:
//
//   compaction   scanBlocks + compact: the per-workgroup survivor counts the
//                preprocess wrote become slots, and survivors are copied to a
//                dense (key, id) list.  A prefix scan rather than an atomic
//                append, so the list order -- and therefore the tie-break for
//                equal keys in the stable sort below -- is the same every
//                frame.  Atomics would let co-located splats swap blend order
//                between frames and shimmer.
//   radix sort   upsweep + scanHist + scatter, once per 4-bit digit.  Least
//                significant digit first; each pass is stable, so after the
//                last one the list is ordered by the whole key.  Six passes
//                cover the 24-bit keys.
//   depthStats   the sorted keys are the depth CDF, so the 1st and 99th
//                percentiles the depth view normalises against cost two loads.
//
// Every dispatch runs over the maximum count (all N primitives, or the number
// of sort blocks that would hold N) and reads the live count off the GPU, so
// the CPU never has to know how many survived.  The draw is indirect for the
// same reason.

struct SortParams {
    shift : u32,            // radix pass: bit offset of the digit being sorted
    numBlocks : u32,        // preprocess / compaction blocks (256 primitives each)
    sortBlocks : u32,       // radix blocks (BLOCK elements each)
    pad : u32,
};

// Each entry point uses a subset of these; viewer.js binds only what each
// pipeline's auto layout asks for.
@group(0) @binding(0) var<uniform> P : SortParams;
@group(0) @binding(1) var<storage, read_write> blockVisible : array<u32>;   // counts in, exclusive offsets out
@group(0) @binding(2) var<storage, read_write> counts : array<u32>;    // [0] live count; [4..8) indirect draw args
@group(0) @binding(3) var<storage, read> keysAll : array<u32>;         // per primitive, from the preprocess
@group(0) @binding(4) var<storage, read> keysIn : array<u32>;
@group(0) @binding(5) var<storage, read> valsIn : array<u32>;
@group(0) @binding(6) var<storage, read_write> keysOut : array<u32>;
@group(0) @binding(7) var<storage, read_write> valsOut : array<u32>;
@group(0) @binding(8) var<storage, read_write> hist : array<u32>;      // sortBlocks x BINS digit counts, then offsets
@group(0) @binding(9) var<storage, read_write> stats : array<u32>;     // depthLo key, depthHi key, live count

const CULLED : u32 = 0xFFFFFFFFu;        // keep in sync with splat.wgsl
const WG : u32 = 256u;
const ELEMS : u32 = 8u;                  // keys per thread in a radix block
const BLOCK : u32 = WG * ELEMS;          // 2048; keep in sync with viewer.js
const BINS : u32 = 16u;                  // 4-bit digits

// ----------------------------------------------------------- scan helpers
var<workgroup> scan1 : array<u32, WG>;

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
/** Single workgroup: exclusive scan of the per-block survivor counts, in
 *  place, and the live total into `counts` -- both as a number the later
 *  stages read and as the instance count of the indirect draw. */
@compute @workgroup_size(256)
fn scanBlocks(@builtin(local_invocation_index) lid : u32) {
    let per = (P.numBlocks + WG - 1u) / WG;      // contiguous blocks per thread
    let lo = lid * per;
    let hi = min(lo + per, P.numBlocks);
    var sum = 0u;
    for (var b = lo; b < hi; b++) { sum += blockVisible[b]; }
    let r = wgScan(lid, sum);
    var run = r.x;
    for (var b = lo; b < hi; b++) {
        let c = blockVisible[b];
        blockVisible[b] = run;
        run += c;
    }
    if (lid == 0u) {
        counts[0] = r.y;
        counts[4] = 4u;          // vertices per quad
        counts[5] = r.y;         // instances
        counts[6] = 0u;
        counts[7] = 0u;
    }
}

/** One thread per primitive: survivors move to their dense slot. */
@compute @workgroup_size(256)
fn compact(@builtin(global_invocation_id) gidv : vec3<u32>,
           @builtin(local_invocation_index) lid : u32,
           @builtin(workgroup_id) wid : vec3<u32>) {
    let gid = gidv.x;
    var key = CULLED;
    if (gid < arrayLength(&keysAll)) { key = keysAll[gid]; }
    let flag = select(0u, 1u, key != CULLED);
    let r = wgScan(lid, flag);
    if (flag == 1u) {
        let dst = blockVisible[wid.x] + r.x;
        keysOut[dst] = key;
        valsOut[dst] = gid;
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
    let n = counts[0];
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
    let per = (P.sortBlocks + WG - 1u) / WG;
    let lo = lid * per;
    let hi = min(lo + per, P.sortBlocks);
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
    let n = counts[0];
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
    stats[2] = n;
}

// Gizmos and background for the viewer: capture frustums, world axes, and the
// backdrop the splats are composited over.
//
// The backdrop shares the accumulation the splat pipeline set up.  The splats
// leave the target holding premultiplied colour and the coverage they reached,
// so the background is drawn *after* them with the same front-to-back blend --
// it contributes bg * (1 - A), exactly as an infinitely distant splat would.
// Clearing to the background colour instead would add it unattenuated and wash
// the render out.
//
// The lines are drawn last, as screen-space quads rather than `line-list`
// primitives: WebGPU fixes line width at one device pixel, which on a 2x
// display leaves a frustum too faint to read against the scene.

struct Overlay {
    mvp : mat4x4<f32>,      // world -> clip (projection * world-to-camera)
    viewport : vec4<f32>,   // width, height, line width in px, unused
    bg : vec4<f32>,         // background colour
};

@group(0) @binding(0) var<uniform> O : Overlay;

// ------------------------------------------------------------------ backdrop
@vertex
fn vsBg(@builtin(vertex_index) vi : u32) -> @builtin(position) vec4<f32> {
    let x = f32(vi & 1u) * 2.0 - 1.0;
    let y = f32((vi >> 1u) & 1u) * 2.0 - 1.0;
    return vec4<f32>(x, y, 0.0, 1.0);
}

@fragment
fn fsBg() -> @location(0) vec4<f32> {
    return vec4<f32>(O.bg.rgb, 1.0);        // premultiplied: alpha is 1
}

// ------------------------------------------------------------------- present
// Splats and backdrop blend into a float target, because a unorm one clamps each
// fragment: texture residuals push colours past [0, 1] and the trainer clamps only
// the finished pixel.  This copies that pixel to the canvas, clamped once.
@group(0) @binding(1) var hdr : texture_2d<f32>;

@fragment
fn fsPresent(@builtin(position) pos : vec4<f32>) -> @location(0) vec4<f32> {
    let c = textureLoad(hdr, vec2<i32>(pos.xy), 0);
    return vec4<f32>(clamp(c.rgb, vec3<f32>(0.0), vec3<f32>(1.0)), 1.0);
}

// --------------------------------------------------------------------- lines
struct LineOut {
    @builtin(position) pos : vec4<f32>,
    @location(0) color : vec4<f32>,
};

@vertex
fn vsLine(@builtin(vertex_index) vi : u32,
          @location(0) a : vec3<f32>,       // per-instance segment endpoints
          @location(1) b : vec3<f32>,
          @location(2) col : vec4<f32>) -> LineOut {
    var out : LineOut;
    out.color = col;

    var ca = O.mvp * vec4<f32>(a, 1.0);
    var cb = O.mvp * vec4<f32>(b, 1.0);

    // Clip against the near plane by hand.  A segment with one endpoint behind
    // the eye has a negative w there, and dividing by it mirrors that end of the
    // line across the screen -- frustums smeared into stripes when you orbit
    // inside the capture rig.
    let EPS = 1e-4;
    if (ca.w < EPS && cb.w < EPS) {
        out.pos = vec4<f32>(0.0, 0.0, 2.0, 1.0);
        return out;
    }
    if (ca.w < EPS) { ca = mix(ca, cb, (EPS - ca.w) / (cb.w - ca.w)); }
    if (cb.w < EPS) { cb = mix(cb, ca, (EPS - cb.w) / (ca.w - cb.w)); }

    // Widen in pixels, then go back to NDC, so the line keeps its thickness
    // regardless of how far away the segment is.
    let viewHalf = vec2<f32>(O.viewport.x, O.viewport.y) * 0.5;
    let pa = ca.xy / ca.w * viewHalf;
    let pb = cb.xy / cb.w * viewHalf;
    let delta = pb - pa;
    let len = length(delta);
    let dir = select(vec2<f32>(1.0, 0.0), delta / len, len > 1e-6);
    let nrm = vec2<f32>(-dir.y, dir.x);
    let halfWidth = max(O.viewport.z, 0.5) * 0.5;

    let along = f32(vi & 1u);                       // 0 = a end, 1 = b end
    let side = f32((vi >> 1u) & 1u) * 2.0 - 1.0;
    // The `dir` term squares off the ends half a width past each endpoint, so
    // segments meeting at a frustum corner join without a notch.
    let p = mix(pa, pb, along) + dir * (along * 2.0 - 1.0) * halfWidth + nrm * (side * halfWidth);
    out.pos = vec4<f32>(p / viewHalf, 0.0, 1.0);
    return out;
}

@fragment
fn fsLine(in : LineOut) -> @location(0) vec4<f32> {
    return in.color;
}

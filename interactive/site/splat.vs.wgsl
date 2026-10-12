// GENERATED FILE -- do not edit.
//
// Entry point `vs` of render/splat.slang, compiled to WGSL by
// render/build_shaders.py (Slang 2026.12).  Change the Slang source, or the
// modules in src/slang it imports, and rerun that script.

@binding(6) @group(0) var<storage, read> order_0 : array<u32>;

@binding(5) @group(0) var<storage, read> rec_0 : array<vec4<f32>>;

struct Uniforms_std140_0
{
    @align(16) vr0_0 : vec4<f32>,
    @align(16) vr1_0 : vec4<f32>,
    @align(16) vr2_0 : vec4<f32>,
    @align(16) camPos_0 : vec4<f32>,
    @align(16) focal_0 : vec4<f32>,
    @align(16) viewport_0 : vec4<f32>,
    @align(16) params_0 : vec4<f32>,
    @align(16) display_0 : vec4<f32>,
    @align(16) range_0 : vec4<f32>,
    @align(16) cull_0 : vec4<f32>,
    @align(16) tex_0 : vec4<f32>,
};

@binding(0) @group(0) var<uniform> U_0 : Uniforms_std140_0;
fn support_center_0( Tu_0 : vec3<f32>,  Tv_0 : vec3<f32>,  Tw_0 : vec3<f32>) -> vec2<f32>
{
    const _S1 : vec3<f32> = vec3<f32>(9.0f, 9.0f, -1.0f);
    var f_0 : vec3<f32> = _S1 / vec3<f32>(dot(_S1, Tw_0 * Tw_0));
    return vec2<f32>(dot(f_0, Tu_0 * Tw_0), dot(f_0, Tv_0 * Tw_0));
}

struct VSOut_0
{
    @builtin(position) pos_0 : vec4<f32>,
    @interpolate(flat) @location(0) tu_0 : vec4<f32>,
    @interpolate(flat) @location(1) tv_0 : vec4<f32>,
    @interpolate(flat) @location(2) tw_0 : vec4<f32>,
    @interpolate(flat) @location(3) color_0 : vec3<f32>,
    @interpolate(flat) @location(4) center_0 : vec2<f32>,
    @interpolate(flat) @location(5) gid_0 : u32,
};

@vertex
fn vs(@builtin(vertex_index) vi_0 : u32, @builtin(instance_index) ii_0 : u32) -> VSOut_0
{
    var gid_1 : u32 = order_0[ii_0];
    var _S2 : u32 = gid_1 * u32(5);
    var box_0 : vec4<f32> = rec_0[_S2 + u32(4)];
    var _S3 : vec2<f32> = box_0.xy;
    var px_0 : vec2<f32> = _S3 + (vec2<f32>(f32((vi_0 & (u32(1)))), f32((((vi_0 >> (u32(1)))) & (u32(1))))) * vec2<f32>(2.0f) - vec2<f32>(1.0f)) * box_0.zw;
    var o_0 : VSOut_0;
    o_0.pos_0 = vec4<f32>(2.0f * px_0.x / U_0.viewport_0.x - 1.0f, 1.0f - 2.0f * px_0.y / U_0.viewport_0.y, 0.0f, 1.0f);
    o_0.tu_0 = rec_0[_S2];
    o_0.tv_0 = rec_0[_S2 + u32(1)];
    var _S4 : vec4<f32> = rec_0[_S2 + u32(2)];
    o_0.tw_0 = _S4;
    o_0.color_0 = rec_0[_S2 + u32(3)].xyz;
    o_0.center_0 = _S3;
    if((_S4.w) > 0.5f)
    {
        o_0.center_0 = support_center_0(o_0.tu_0.xyz, o_0.tv_0.xyz, o_0.tw_0.xyz);
    }
    o_0.gid_0 = gid_1;
    return o_0;
}

// GENERATED FILE -- do not edit, except the hand-edited `raster` and `rasterFast` entry points at the end (see there).
//
// Entry point `raster` of render/splat.slang, compiled to WGSL with -DTEX_WARP=2 by
// render/build_shaders.py (Slang 2026.12).  Change the Slang source, or the
// modules in src/slang it imports, and rerun that script.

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
    @align(16) tex2_0 : vec4<f32>,
    @align(16) inst_0 : vec4<u32>,
    @align(16) fade_0 : vec4<f32>,
    @align(16) sortp_0 : vec4<u32>,
};

@binding(0) @group(0) var<uniform> U_0 : Uniforms_std140_0;
@binding(16) @group(0) var<storage, read> tileRange_0 : array<vec2<u32>>;

@binding(6) @group(0) var<storage, read> order_0 : array<u32>;

@binding(15) @group(0) var<storage, read> instRef_0 : array<vec2<u32>>;

@binding(5) @group(0) var<storage, read> rec_0 : array<vec4<f32>>;

@binding(8) @group(0) var<storage, read> texbuf_0 : array<f32>;

@binding(17) @group(0) var hdrOut_0 : texture_storage_2d<rgba16float, write>;

struct TexTap_0
{
     idx_0 : i32,
     rgb_mask_0 : f32,
     w_rgb_0 : f32,
     w_a_0 : f32,
     rgb_0 : vec3<f32>,
     a_0 : f32,
};

struct TexSample_0
{
     rgb_1 : vec3<f32>,
     a_1 : f32,
     i0_0 : vec2<i32>,
     scale_0 : vec2<f32>,
     fractPos_0 : vec2<f32>,
     tap_0 : array<TexTap_0, i32(4)>,
};

fn BufferTexels_load_0( idx_1 : u32) -> f32
{
    return texbuf_0[idx_1];
}

fn sample_texture_rgb_0( t_0 : ptr<function, TexSample_0>,  channels_0 : i32)
{
    if(channels_0 < i32(3))
    {
        return;
    }
    var texel_0 : vec3<f32> = vec3<f32>(BufferTexels_load_0(u32((*t_0).tap_0[i32(0)].idx_0)), BufferTexels_load_0(u32((*t_0).tap_0[i32(0)].idx_0 + i32(1))), BufferTexels_load_0(u32((*t_0).tap_0[i32(0)].idx_0 + i32(2))));
    (*t_0).tap_0[i32(0)].rgb_0 = vec3<f32>((*t_0).tap_0[i32(0)].rgb_mask_0) * texel_0;
    var _S1 : vec3<f32> = vec3<f32>((*t_0).tap_0[i32(0)].w_rgb_0) * texel_0;
    var texel_1 : vec3<f32> = vec3<f32>(BufferTexels_load_0(u32((*t_0).tap_0[i32(1)].idx_0)), BufferTexels_load_0(u32((*t_0).tap_0[i32(1)].idx_0 + i32(1))), BufferTexels_load_0(u32((*t_0).tap_0[i32(1)].idx_0 + i32(2))));
    (*t_0).tap_0[i32(1)].rgb_0 = vec3<f32>((*t_0).tap_0[i32(1)].rgb_mask_0) * texel_1;
    var rgb_2 : vec3<f32> = _S1 + vec3<f32>((*t_0).tap_0[i32(1)].w_rgb_0) * texel_1;
    var texel_2 : vec3<f32> = vec3<f32>(BufferTexels_load_0(u32((*t_0).tap_0[i32(2)].idx_0)), BufferTexels_load_0(u32((*t_0).tap_0[i32(2)].idx_0 + i32(1))), BufferTexels_load_0(u32((*t_0).tap_0[i32(2)].idx_0 + i32(2))));
    (*t_0).tap_0[i32(2)].rgb_0 = vec3<f32>((*t_0).tap_0[i32(2)].rgb_mask_0) * texel_2;
    var rgb_3 : vec3<f32> = rgb_2 + vec3<f32>((*t_0).tap_0[i32(2)].w_rgb_0) * texel_2;
    var texel_3 : vec3<f32> = vec3<f32>(BufferTexels_load_0(u32((*t_0).tap_0[i32(3)].idx_0)), BufferTexels_load_0(u32((*t_0).tap_0[i32(3)].idx_0 + i32(1))), BufferTexels_load_0(u32((*t_0).tap_0[i32(3)].idx_0 + i32(2))));
    (*t_0).tap_0[i32(3)].rgb_0 = vec3<f32>((*t_0).tap_0[i32(3)].rgb_mask_0) * texel_3;
    (*t_0).rgb_1 = rgb_3 + vec3<f32>((*t_0).tap_0[i32(3)].w_rgb_0) * texel_3;
    return;
}

fn texNone_0() -> TexSample_0
{
    var t_1 : TexSample_0;
    var _S2 : vec3<f32> = vec3<f32>(0.0f);
    t_1.rgb_1 = _S2;
    t_1.a_1 = 1.0f;
    t_1.i0_0 = vec2<i32>(i32(0));
    var _S3 : vec2<f32> = vec2<f32>(0.0f);
    t_1.scale_0 = _S3;
    t_1.fractPos_0 = _S3;
    t_1.tap_0[i32(0)].idx_0 = i32(0);
    t_1.tap_0[i32(0)].rgb_mask_0 = 0.0f;
    t_1.tap_0[i32(0)].w_rgb_0 = 0.0f;
    t_1.tap_0[i32(0)].w_a_0 = 0.0f;
    t_1.tap_0[i32(0)].rgb_0 = _S2;
    t_1.tap_0[i32(0)].a_0 = 0.0f;
    t_1.tap_0[i32(1)].idx_0 = i32(0);
    t_1.tap_0[i32(1)].rgb_mask_0 = 0.0f;
    t_1.tap_0[i32(1)].w_rgb_0 = 0.0f;
    t_1.tap_0[i32(1)].w_a_0 = 0.0f;
    t_1.tap_0[i32(1)].rgb_0 = _S2;
    t_1.tap_0[i32(1)].a_0 = 0.0f;
    t_1.tap_0[i32(2)].idx_0 = i32(0);
    t_1.tap_0[i32(2)].rgb_mask_0 = 0.0f;
    t_1.tap_0[i32(2)].w_rgb_0 = 0.0f;
    t_1.tap_0[i32(2)].w_a_0 = 0.0f;
    t_1.tap_0[i32(2)].rgb_0 = _S2;
    t_1.tap_0[i32(2)].a_0 = 0.0f;
    t_1.tap_0[i32(3)].idx_0 = i32(0);
    t_1.tap_0[i32(3)].rgb_mask_0 = 0.0f;
    t_1.tap_0[i32(3)].w_rgb_0 = 0.0f;
    t_1.tap_0[i32(3)].w_a_0 = 0.0f;
    t_1.tap_0[i32(3)].rgb_0 = _S2;
    t_1.tap_0[i32(3)].a_0 = 0.0f;
    return t_1;
}

fn tex_coord_0( s_0 : vec2<f32>,  scale_1 : vec2<f32>,  res_0 : vec2<i32>,  slope_0 : ptr<function, vec2<f32>>) -> vec2<f32>
{
    var _S4 : vec2<f32> = vec2<f32>(1.41421353816986084f);
    var q_0 : vec2<f32> = clamp(s_0 * _S4, vec2<f32>(-8.0f), vec2<f32>(8.0f));
    var _S5 : vec2<f32> = vec2<f32>(1.59759998321533203f);
    var _S6 : vec2<f32> = vec2<f32>(1.0f);
    var W_0 : vec2<f32> = _S6 / (_S6 + exp((vec2<f32>(0) - _S5 * q_0 + vec2<f32>(0.07056000083684921f) * q_0 * q_0 * q_0)));
    var _S7 : vec2<f32> = vec2<f32>(res_0);
    (*slope_0) = _S7 * W_0 * (_S6 - W_0) * (_S5 + vec2<f32>(0.21167999505996704f) * q_0 * q_0) * _S4;
    return W_0 * _S7 - vec2<f32>(0.5f);
}

fn texture_tap_index_0( base_0 : i32,  res_1 : vec2<i32>,  i0_1 : vec2<i32>,  k_0 : i32,  channels_1 : i32) -> i32
{
    var ij_0 : vec2<i32> = clamp(i0_1 + vec2<i32>((k_0 & (i32(1))), (k_0 >> (u32(1)))), vec2<i32>(i32(0), i32(0)), res_1 - vec2<i32>(i32(1), i32(1)));
    return base_0 + (ij_0.y * res_1.x + ij_0.x) * channels_1;
}

fn sample_texture_alpha_at_0( base_1 : i32,  res_2 : vec2<i32>,  scale_2 : vec2<f32>,  s_1 : vec2<f32>,  channels_2 : i32,  border_0 : i32) -> TexSample_0
{
    var t_2 : TexSample_0 = texNone_0();
    var slope_1 : vec2<f32>;
    var _S8 : vec2<f32> = tex_coord_0(s_1, scale_2, res_2, &(slope_1));
    var uv_0 : vec2<f32> = clamp(_S8, vec2<f32>(-2.0f), vec2<f32>(res_2) + vec2<f32>(1.0f));
    t_2.scale_0 = slope_1;
    var f_0 : vec2<f32> = floor(uv_0);
    var _S9 : vec2<f32> = uv_0 - f_0;
    t_2.fractPos_0 = _S9;
    var _S10 : vec2<i32> = vec2<i32>(f_0);
    t_2.i0_0 = _S10;
    var _S11 : f32 = _S9.x;
    var _S12 : f32 = 1.0f - _S11;
    var _S13 : f32 = _S9.y;
    var _S14 : f32 = 1.0f - _S13;
    var hasA_0 : bool;
    if(channels_2 == i32(4))
    {
        hasA_0 = true;
    }
    else
    {
        hasA_0 = channels_2 == i32(1);
    }
    var _S15 : i32 = _S10.x;
    var inside_0 : bool;
    if(_S15 >= i32(0))
    {
        inside_0 = (_S10.y) >= i32(0);
    }
    else
    {
        inside_0 = false;
    }
    if(inside_0)
    {
        inside_0 = _S15 < (res_2.x);
    }
    else
    {
        inside_0 = false;
    }
    if(inside_0)
    {
        inside_0 = (_S10.y) < (res_2.y);
    }
    else
    {
        inside_0 = false;
    }
    var w_0 : f32 = _S12 * _S14;
    var idx_2 : i32 = texture_tap_index_0(base_1, res_2, _S10, i32(0), channels_2);
    t_2.tap_0[i32(0)].idx_0 = idx_2;
    if(inside_0)
    {
        inside_0 = true;
    }
    else
    {
        inside_0 = border_0 == i32(0);
    }
    var a_2 : f32;
    if(inside_0)
    {
        a_2 = 1.0f;
    }
    else
    {
        a_2 = 0.0f;
    }
    t_2.tap_0[i32(0)].rgb_mask_0 = a_2;
    t_2.tap_0[i32(0)].w_rgb_0 = w_0 * a_2;
    t_2.tap_0[i32(0)].w_a_0 = w_0;
    if(hasA_0)
    {
        var _S16 : f32 = BufferTexels_load_0(u32(idx_2 + channels_2 - i32(1)));
        t_2.tap_0[i32(0)].a_0 = _S16;
        a_2 = w_0 * _S16;
    }
    else
    {
        a_2 = 0.0f;
    }
    var ij_1 : vec2<i32> = _S10 + vec2<i32>(i32(1), i32(0));
    var _S17 : i32 = ij_1.x;
    if(_S17 >= i32(0))
    {
        inside_0 = (ij_1.y) >= i32(0);
    }
    else
    {
        inside_0 = false;
    }
    if(inside_0)
    {
        inside_0 = _S17 < (res_2.x);
    }
    else
    {
        inside_0 = false;
    }
    if(inside_0)
    {
        inside_0 = (ij_1.y) < (res_2.y);
    }
    else
    {
        inside_0 = false;
    }
    var w_1 : f32 = _S11 * _S14;
    var idx_3 : i32 = texture_tap_index_0(base_1, res_2, _S10, i32(1), channels_2);
    t_2.tap_0[i32(1)].idx_0 = idx_3;
    if(inside_0)
    {
        inside_0 = true;
    }
    else
    {
        inside_0 = border_0 == i32(0);
    }
    var _S18 : f32;
    if(inside_0)
    {
        _S18 = 1.0f;
    }
    else
    {
        _S18 = 0.0f;
    }
    t_2.tap_0[i32(1)].rgb_mask_0 = _S18;
    t_2.tap_0[i32(1)].w_rgb_0 = w_1 * _S18;
    t_2.tap_0[i32(1)].w_a_0 = w_1;
    if(hasA_0)
    {
        var _S19 : f32 = BufferTexels_load_0(u32(idx_3 + channels_2 - i32(1)));
        t_2.tap_0[i32(1)].a_0 = _S19;
        a_2 = a_2 + w_1 * _S19;
    }
    var ij_2 : vec2<i32> = _S10 + vec2<i32>(i32(0), i32(1));
    var _S20 : i32 = ij_2.x;
    if(_S20 >= i32(0))
    {
        inside_0 = (ij_2.y) >= i32(0);
    }
    else
    {
        inside_0 = false;
    }
    if(inside_0)
    {
        inside_0 = _S20 < (res_2.x);
    }
    else
    {
        inside_0 = false;
    }
    if(inside_0)
    {
        inside_0 = (ij_2.y) < (res_2.y);
    }
    else
    {
        inside_0 = false;
    }
    var w_2 : f32 = _S12 * _S13;
    var idx_4 : i32 = texture_tap_index_0(base_1, res_2, _S10, i32(2), channels_2);
    t_2.tap_0[i32(2)].idx_0 = idx_4;
    if(inside_0)
    {
        inside_0 = true;
    }
    else
    {
        inside_0 = border_0 == i32(0);
    }
    if(inside_0)
    {
        _S18 = 1.0f;
    }
    else
    {
        _S18 = 0.0f;
    }
    t_2.tap_0[i32(2)].rgb_mask_0 = _S18;
    t_2.tap_0[i32(2)].w_rgb_0 = w_2 * _S18;
    t_2.tap_0[i32(2)].w_a_0 = w_2;
    if(hasA_0)
    {
        var _S21 : f32 = BufferTexels_load_0(u32(idx_4 + channels_2 - i32(1)));
        t_2.tap_0[i32(2)].a_0 = _S21;
        a_2 = a_2 + w_2 * _S21;
    }
    var ij_3 : vec2<i32> = _S10 + vec2<i32>(i32(1), i32(1));
    var _S22 : i32 = ij_3.x;
    if(_S22 >= i32(0))
    {
        inside_0 = (ij_3.y) >= i32(0);
    }
    else
    {
        inside_0 = false;
    }
    if(inside_0)
    {
        inside_0 = _S22 < (res_2.x);
    }
    else
    {
        inside_0 = false;
    }
    if(inside_0)
    {
        inside_0 = (ij_3.y) < (res_2.y);
    }
    else
    {
        inside_0 = false;
    }
    var w_3 : f32 = _S11 * _S13;
    var idx_5 : i32 = texture_tap_index_0(base_1, res_2, _S10, i32(3), channels_2);
    t_2.tap_0[i32(3)].idx_0 = idx_5;
    if(inside_0)
    {
        inside_0 = true;
    }
    else
    {
        inside_0 = border_0 == i32(0);
    }
    if(inside_0)
    {
        _S18 = 1.0f;
    }
    else
    {
        _S18 = 0.0f;
    }
    t_2.tap_0[i32(3)].rgb_mask_0 = _S18;
    t_2.tap_0[i32(3)].w_rgb_0 = w_3 * _S18;
    t_2.tap_0[i32(3)].w_a_0 = w_3;
    if(hasA_0)
    {
        var _S23 : f32 = BufferTexels_load_0(u32(idx_5 + channels_2 - i32(1)));
        t_2.tap_0[i32(3)].a_0 = _S23;
        a_2 = a_2 + w_3 * _S23;
    }
    if(hasA_0)
    {
    }
    else
    {
        a_2 = 1.0f;
    }
    t_2.a_1 = a_2;
    return t_2;
}

fn support_center_0( Tu_0 : vec3<f32>,  Tv_0 : vec3<f32>,  Tw_0 : vec3<f32>) -> vec2<f32>
{
    const _S24 : vec3<f32> = vec3<f32>(9.0f, 9.0f, -1.0f);
    var f_1 : vec3<f32> = _S24 / vec3<f32>(dot(_S24, Tw_0 * Tw_0));
    return vec2<f32>(dot(f_1, Tu_0 * Tw_0), dot(f_1, Tv_0 * Tw_0));
}

fn filter_center_0( gid_0 : u32) -> vec2<f32>
{
    var _S25 : u32 = gid_0 * u32(5);
    var box_0 : vec4<f32> = rec_0[_S25 + u32(4)];
    var tw_0 : vec4<f32> = rec_0[_S25 + u32(2)];
    var _S26 : f32 = tw_0.w;
    if(_S26 > 1.5f)
    {
        return vec2<f32>(-9.9999998430674944e+17f);
    }
    if(_S26 > 0.5f)
    {
        return support_center_0(rec_0[_S25].xyz, rec_0[_S25 + u32(1)].xyz, tw_0.xyz);
    }
    return box_0.xy;
}

fn fast_div_0( a_3 : f32,  b_0 : f32) -> f32
{
    return a_3 / b_0;
}

struct Hit_0
{
     ok_0 : bool,
     planar_0 : bool,
     G_0 : f32,
     z_0 : f32,
     s_2 : vec2<f32>,
     d_0 : vec2<f32>,
     k_1 : vec3<f32>,
     l_0 : vec3<f32>,
     p_0 : vec3<f32>,
     Tw_1 : vec3<f32>,
};

fn intersect_planes_0( d_1 : vec2<f32>,  rho2d_0 : f32,  Tu_1 : vec3<f32>,  Tv_1 : vec3<f32>,  Tw_2 : vec3<f32>,  pixf_0 : vec2<f32>,  near_plane_0 : f32) -> Hit_0
{
    var h_0 : Hit_0;
    h_0.ok_0 = false;
    h_0.d_0 = d_1;
    h_0.Tw_1 = Tw_2;
    var _S27 : vec3<f32> = vec3<f32>(pixf_0.x) * Tw_2 - Tu_1;
    h_0.k_1 = _S27;
    var _S28 : vec3<f32> = vec3<f32>(pixf_0.y) * Tw_2 - Tv_1;
    h_0.l_0 = _S28;
    var _S29 : vec3<f32> = cross(_S27, _S28);
    h_0.p_0 = _S29;
    if((_S29.z) == 0.0f)
    {
        return h_0;
    }
    var _S30 : vec2<f32> = vec2<f32>(fast_div_0(h_0.p_0.x, h_0.p_0.z), fast_div_0(h_0.p_0.y, h_0.p_0.z));
    h_0.s_2 = _S30;
    var rho3d_0 : f32 = dot(_S30, _S30);
    var _S31 : bool = rho3d_0 <= rho2d_0;
    h_0.planar_0 = _S31;
    var _S32 : f32;
    if(_S31)
    {
        _S32 = h_0.s_2.x * h_0.Tw_1.x + h_0.s_2.y * h_0.Tw_1.y + h_0.Tw_1.z;
    }
    else
    {
        _S32 = h_0.Tw_1.z;
    }
    h_0.z_0 = _S32;
    if(_S32 < near_plane_0)
    {
        return h_0;
    }
    h_0.G_0 = exp(-0.5f * min(rho3d_0, rho2d_0));
    h_0.ok_0 = true;
    return h_0;
}

fn tex_coord_1( s_3 : vec2<f32>,  scale_3 : vec2<f32>,  res_3 : vec2<i32>,  slope_2 : ptr<function, vec2<f32>>) -> vec2<f32>
{
    var _S33 : vec2<f32> = vec2<f32>(1.41421353816986084f);
    var q_1 : vec2<f32> = clamp(s_3 * _S33, vec2<f32>(-8.0f), vec2<f32>(8.0f));
    var _S34 : vec2<f32> = vec2<f32>(1.59759998321533203f);
    var _S35 : vec2<f32> = vec2<f32>(1.0f);
    var W_1 : vec2<f32> = _S35 / (_S35 + exp((vec2<f32>(0) - _S34 * q_1 + vec2<f32>(0.07056000083684921f) * q_1 * q_1 * q_1)));
    var _S36 : vec2<f32> = vec2<f32>(res_3);
    (*slope_2) = _S36 * W_1 * (_S35 - W_1) * (_S34 + vec2<f32>(0.21167999505996704f) * q_1 * q_1) * _S33;
    return W_1 * _S36 - vec2<f32>(0.5f);
}

fn turbo_0( v_0 : f32) -> vec3<f32>
{
    var x_0 : f32 = clamp(v_0, 0.0f, 1.0f);
    var _S37 : f32 = x_0 * x_0;
    var _S38 : f32 = _S37 * x_0;
    var v4_0 : vec4<f32> = vec4<f32>(1.0f, x_0, _S37, _S38);
    var v2_0 : vec2<f32> = vec2<f32>(_S37, _S38) * vec2<f32>(_S37);
    return clamp(vec3<f32>(dot(v4_0, vec4<f32>(0.13572138547897339f, 4.61539268493652344f, -42.6603240966796875f, 132.1310882568359375f)) + dot(v2_0, vec2<f32>(-152.9423980712890625f, 59.28638076782226562f)), dot(v4_0, vec4<f32>(0.09140261262655258f, 2.19418835639953613f, 4.84296655654907227f, -14.18503379821777344f)) + dot(v2_0, vec2<f32>(4.2772984504699707f, 2.82956600189208984f)), dot(v4_0, vec4<f32>(0.10667330026626587f, 12.64194583892822266f, -60.5820465087890625f, 110.36277008056640625f)) + dot(v2_0, vec2<f32>(-89.903106689453125f, 27.34824943542480469f))), vec3<f32>(0.0f), vec3<f32>(1.0f));
}

fn shade_0( tu4_0 : vec4<f32>,  tv4_0 : vec4<f32>,  tw4_0 : vec4<f32>,  base_2 : vec3<f32>,  center_0 : vec2<f32>,  gid_1 : u32,  centreDepth_0 : f32,  pixf_1 : vec2<f32>,  rgba_0 : ptr<function, vec4<f32>>,  depth_0 : ptr<function, f32>) -> bool
{
    var d_2 : vec2<f32> = center_0 - pixf_1;
    var rho2d_1 : f32 = tv4_0.w * dot(d_2, d_2);
    var opacity_0 : f32 = tu4_0.w;
    var mode_0 : i32 = i32(U_0.display_0.x);
    (*rgba_0) = vec4<f32>(0.0f);
    (*depth_0) = centreDepth_0;
    var color_0 : vec3<f32>;
    var alpha_0 : f32;
    if((tw4_0.w) > 0.5f)
    {
        var h_1 : Hit_0 = intersect_planes_0(d_2, rho2d_1, tu4_0.xyz, tv4_0.xyz, tw4_0.xyz, pixf_1, U_0.cull_0.y);
        if(!h_1.ok_0)
        {
            return false;
        }
        (*depth_0) = h_1.z_0;
        var oG_0 : f32 = opacity_0 * h_1.G_0;
        if(oG_0 < 0.00784313771873713f)
        {
            return false;
        }
        var textured_0 : bool = (U_0.tex_0.x) > 0.0f;
        var t_3 : TexSample_0 = texNone_0();
        var shaded_0 : bool;
        if((U_0.tex2_0.z) > 0.5f)
        {
            shaded_0 = !h_1.planar_0;
        }
        else
        {
            shaded_0 = false;
        }
        var s_tex_0 : vec2<f32>;
        if(shaded_0)
        {
            s_tex_0 = vec2<f32>(0.0f);
        }
        else
        {
            s_tex_0 = h_1.s_2;
        }
        if(textured_0)
        {
            var channels_3 : i32 = i32(U_0.tex_0.x);
            var res_4 : i32 = i32(U_0.tex_0.y);
            t_3 = sample_texture_alpha_at_0(i32(gid_1) * res_4 * res_4 * channels_3, vec2<i32>(res_4), vec2<f32>(U_0.tex_0.z), s_tex_0, channels_3, i32(U_0.tex_0.w));
        }
        var _S39 : f32 = min(0.99000000953674316f, oG_0 * t_3.a_1);
        if(_S39 < 0.00784313771873713f)
        {
            return false;
        }
        if(mode_0 == i32(0))
        {
            shaded_0 = true;
        }
        else
        {
            shaded_0 = mode_0 == i32(8);
        }
        var inside_1 : bool;
        if(textured_0)
        {
            if(shaded_0)
            {
                inside_1 = true;
            }
            else
            {
                inside_1 = mode_0 == i32(9);
            }
        }
        else
        {
            inside_1 = false;
        }
        if(inside_1)
        {
            sample_texture_rgb_0(&(t_3), i32(U_0.tex_0.x));
        }
        if(textured_0)
        {
        }
        else
        {
            shaded_0 = false;
        }
        if(shaded_0)
        {
            if((U_0.tex2_0.x) > 0.5f)
            {
                color_0 = base_2 * exp(t_3.rgb_1);
            }
            else
            {
                if((U_0.tex2_0.y) > 0.5f)
                {
                    color_0 = max(base_2 + t_3.rgb_1, vec3<f32>(0.0f));
                }
                else
                {
                    color_0 = base_2 + t_3.rgb_1;
                }
            }
        }
        else
        {
            color_0 = base_2;
        }
        if(textured_0)
        {
            shaded_0 = mode_0 == i32(8);
        }
        else
        {
            shaded_0 = false;
        }
        if(shaded_0)
        {
            var res_5 : i32 = i32(U_0.tex_0.y);
            var slope_3 : vec2<f32>;
            var tc_0 : vec2<f32> = tex_coord_1(s_tex_0, vec2<f32>(U_0.tex_0.z), vec2<i32>(res_5), &(slope_3));
            var _S40 : vec2<f32> = tc_0 + vec2<f32>(0.5f);
            var u_0 : vec2<f32> = fract(_S40);
            var edge_0 : vec2<f32> = min(u_0, vec2<f32>(1.0f) - u_0);
            if((all((tc_0 >= vec2<f32>(-0.5f)))))
            {
                inside_1 = (all((tc_0 <= vec2<f32>((f32(res_5) - 0.5f)))));
            }
            else
            {
                inside_1 = false;
            }
            var _S41 : vec2<i32> = vec2<i32>(floor(_S40));
            if(!inside_1)
            {
                color_0 = color_0 * vec3<f32>(0.55000001192092896f);
            }
            else
            {
                if((min(edge_0.x, edge_0.y)) < 0.07000000029802322f)
                {
                    color_0 = color_0 * vec3<f32>(0.15000000596046448f);
                }
                else
                {
                    if((((_S41.x + _S41.y) & (i32(1)))) != i32(0))
                    {
                        color_0 = color_0 * vec3<f32>(0.72000002861022949f);
                    }
                }
            }
        }
        if(textured_0)
        {
            shaded_0 = mode_0 == i32(9);
        }
        else
        {
            shaded_0 = false;
        }
        if(shaded_0)
        {
            var channels_4 : i32 = i32(U_0.tex_0.x);
            var cells_0 : i32 = i32(U_0.tex_0.y) * i32(U_0.tex_0.y);
            var _S42 : vec3<f32> = vec3<f32>(0.0f);
            var meanTex_0 : vec3<f32>;
            if(channels_4 >= i32(3))
            {
                var _S43 : i32 = i32(gid_1) * cells_0 * channels_4;
                var k_2 : i32 = i32(0);
                meanTex_0 = _S42;
                for(;;)
                {
                    if(k_2 < cells_0)
                    {
                    }
                    else
                    {
                        break;
                    }
                    var at_0 : i32 = _S43 + k_2 * channels_4;
                    var meanTex_1 : vec3<f32> = meanTex_0 + vec3<f32>(texbuf_0[at_0], texbuf_0[at_0 + i32(1)], texbuf_0[at_0 + i32(2)]);
                    k_2 = k_2 + i32(1);
                    meanTex_0 = meanTex_1;
                }
                meanTex_0 = meanTex_0 / vec3<f32>(f32(cells_0));
            }
            else
            {
                meanTex_0 = _S42;
            }
            color_0 = turbo_0(length(t_3.rgb_1 - meanTex_0) / 1.25f);
        }
        if(mode_0 == i32(7))
        {
            color_0 = vec3<f32>(h_1.z_0, 0.0f, 0.0f);
        }
        alpha_0 = _S39;
    }
    else
    {
        var _S44 : f32 = min(0.99000000953674316f, opacity_0 * exp(-0.5f * rho2d_1));
        if(_S44 < 0.00784313771873713f)
        {
            return false;
        }
        alpha_0 = _S44;
        color_0 = base_2;
    }
    (*rgba_0) = vec4<f32>(color_0, alpha_0);
    return true;
}

// ---- HAND-EDITED: this entry point replaces the one build_shaders.py generates. ----
// Rerunning build_shaders.py restores the slower generated version; port this to splat.slang's raster first.
// It is the same maths and blend order (the output is pixel-identical), restructured for speed:
//  * the tile's instances are staged RB at a time in workgroup memory, each thread loading one, instead of every
//    thread chasing order -> instRef -> rec through device memory for every instance;
//  * the filter centre (per instance, not per pixel) is computed once at staging time;
//  * the per-pixel depth window is held in fixed-size arrays only ever indexed by unrolled loop counters, so it stays
//    in registers rather than spilling to thread memory (at most 8 entries; viewer.js uses 8);
//  * the workgroup stops as soon as every pixel of the tile is saturated.
const RB : u32 = 128u;                                  // instances staged per batch (~12 KB of workgroup memory)
const QK : i32 = 8;                                     // depth-window capacity
var<workgroup> sRec : array<vec4<f32>, 640>;            // RB x 5 vec4, REC layout
var<workgroup> sCtr : array<vec2<f32>, 128>;            // filter centre per staged instance
var<workgroup> sGid : array<u32, 128>;                  // primitive index per staged instance
var<workgroup> sRange : vec2<u32>;
var<workgroup> sDone : atomic<u32>;
var<workgroup> sDoneSnap : u32;

fn staged_filter_center(r0 : vec4<f32>, r1 : vec4<f32>, r2 : vec4<f32>, r4 : vec4<f32>) -> vec2<f32>
{
    if(r2.w > 1.5f)
    {
        return vec2<f32>(-9.9999998430674944e+17f);
    }
    if(r2.w > 0.5f)
    {
        return support_center_0(r0.xyz, r1.xyz, r2.xyz);
    }
    return r4.xy;
}

@compute
@workgroup_size(16, 16, 1)
fn raster(@builtin(global_invocation_id) pix : vec3<u32>, @builtin(workgroup_id) tile3 : vec3<u32>,
          @builtin(local_invocation_index) lid : u32)
{
    let vp = vec2<u32>(U_0.viewport_0.xy);
    let pixf = vec2<f32>(pix.xy) + vec2<f32>(0.5f);
    let W = min(i32(U_0.inst_0.w), QK);
    let inView = pix.x < vp.x && pix.y < vp.y;
    var done = !inView;
    if(lid == 0u)
    {
        sRange = tileRange_0[tile3.y * U_0.sortp_0.x + tile3.x];
        atomicStore(&sDone, 0u);
    }
    let range = workgroupUniformLoad(&sRange);
    if(done)
    {
        atomicAdd(&sDone, 1u);
    }

    var T : f32 = 1.0f;
    var C : vec3<f32> = vec3<f32>(0.0f);
    var qc : array<vec4<f32>, 8>;
    var qz : array<f32, 8>;
    var qn : i32 = 0;

    var total : u32 = 0u;
    if(range.y > range.x)
    {
        total = range.y - range.x;
    }
    let batches = (total + RB - 1u) / RB;
    for(var b = 0u; b < batches; b++)
    {
        workgroupBarrier();                             // last batch consumed, its saturations counted
        if(lid == 0u)
        {
            sDoneSnap = atomicLoad(&sDone);
        }
        if(workgroupUniformLoad(&sDoneSnap) >= 256u)
        {
            break;
        }
        let start = range.x + b * RB;
        let cnt = min(RB, range.y - start);
        if(lid < cnt)
        {
            let gid = instRef_0[order_0[start + lid]].x;
            let at = gid * 5u;
            let r0 = rec_0[at];
            let r1 = rec_0[at + 1u];
            let r2 = rec_0[at + 2u];
            let r3 = rec_0[at + 3u];
            let r4 = rec_0[at + 4u];
            let s = lid * 5u;
            sRec[s] = r0;
            sRec[s + 1u] = r1;
            sRec[s + 2u] = r2;
            sRec[s + 3u] = r3;
            sRec[s + 4u] = r4;
            sCtr[lid] = staged_filter_center(r0, r1, r2, r4);
            sGid[lid] = gid;
        }
        workgroupBarrier();
        if(!done)
        {
            for(var j = 0u; j < cnt; j++)
            {
                let s = j * 5u;
                let box = sRec[s + 4u];
                if(any(abs(pixf - box.xy) > box.zw))
                {
                    continue;
                }
                let c3 = sRec[s + 3u];
                var frag : vec4<f32>;
                var z : f32;
                if(!shade_0(sRec[s], sRec[s + 1u], sRec[s + 2u], c3.xyz, sCtr[j], sGid[j], c3.w, pixf, &frag, &z))
                {
                    continue;
                }
                if(W > 0)
                {
                    if(qn == W)
                    {
                        // The window is full: its nearest entry blends now, before the new fragment is placed.
                        let near = qc[0];
                        for(var m = 0; m < QK - 1; m++)
                        {
                            if(m + 1 < qn)
                            {
                                qc[m] = qc[m + 1];
                                qz[m] = qz[m + 1];
                            }
                        }
                        qn = qn - 1;
                        let nextT = T * (1.0f - near.w);
                        if(nextT < 0.00100000004749745f)
                        {
                            done = true;
                            break;
                        }
                        C = C + near.xyz * vec3<f32>(near.w) * vec3<f32>(T);
                        T = nextT;
                    }
                    // Insert by depth after every entry no farther than it (stable), shifting the rest back one.
                    var cc = frag;
                    var cz = z;
                    var moving = false;
                    for(var m = 0; m < QK; m++)
                    {
                        if(m < qn)
                        {
                            if(moving || qz[m] > cz)
                            {
                                let tc = qc[m];
                                let tz = qz[m];
                                qc[m] = cc;
                                qz[m] = cz;
                                cc = tc;
                                cz = tz;
                                moving = true;
                            }
                        }
                        else
                        {
                            if(m == qn)
                            {
                                qc[m] = cc;
                                qz[m] = cz;
                            }
                        }
                    }
                    qn = qn + 1;
                }
                else
                {
                    let nextT = T * (1.0f - frag.w);
                    if(nextT < 0.00100000004749745f)
                    {
                        done = true;
                        break;
                    }
                    C = C + frag.xyz * vec3<f32>(frag.w) * vec3<f32>(T);
                    T = nextT;
                }
            }
            if(done)
            {
                atomicAdd(&sDone, 1u);
            }
        }
    }
    // What is left in the window blends in depth order.
    if(!done)
    {
        for(var m = 0; m < QK; m++)
        {
            if(m >= qn)
            {
                break;
            }
            let nextT = T * (1.0f - qc[m].w);
            if(nextT < 0.00100000004749745f)
            {
                break;
            }
            C = C + qc[m].xyz * vec3<f32>(qc[m].w) * vec3<f32>(T);
            T = nextT;
        }
    }
    if(inView)
    {
        textureStore(hdrOut_0, pix.xy, vec4<f32>(C, 1.0f - T));
    }
}

// ---- HAND-EDITED: `rasterFast`, the colour view's raster (viewer.js picks it for display mode 0). ----
// The same fragments, in the same order, as `raster` above gives mode 0, about twice as fast:
//  * a shading path cut down to that mode: no inspection-mode branches, the four texels of a tap read as one vec4
//    (4-channel textures only), and only the values the blend needs kept live;
//  * the depth window as eight separately named slots, so nothing is indexed at run time and it stays in
//    registers, with each entry's colour and alpha packed to half floats: on average the image moves by a fiftieth
//    of an 8-bit level, though a few isolated pixels in 100 000 move by up to ~20 levels;
//  * each 32-wide SIMD group on an 8 x 4 block of the tile, whose pixels agree more often on what touches them.
@binding(18) @group(0) var<storage, read> texel4 : array<vec4<f32>>;

/** Mode 0's colour and alpha of one staged instance at pixel centre `pixf`, and the depth it is ordered by; false
 *  when it adds nothing there.  Mirrors shade_0 for mode 0 operation for operation. */
fn shade_colour(r0 : vec4<f32>, r1 : vec4<f32>, r2 : vec4<f32>, c3 : vec4<f32>, ctr : vec2<f32>, gid : u32,
                pixf : vec2<f32>, frag : ptr<function, vec4<f32>>, depth : ptr<function, f32>) -> bool
{
    let d = ctr - pixf;
    let rho2d = r1.w * dot(d, d);
    let opacity = r0.w;
    if(r2.w <= 0.5f)
    {
        let alpha = min(0.99000000953674316f, opacity * exp(-0.5f * rho2d));
        if(alpha < 0.00784313771873713f)
        {
            return false;
        }
        *depth = c3.w;
        *frag = vec4<f32>(c3.xyz, alpha);
        return true;
    }
    let Tw = r2.xyz;
    let p = cross(vec3<f32>(pixf.x) * Tw - r0.xyz, vec3<f32>(pixf.y) * Tw - r1.xyz);
    if(p.z == 0.0f)
    {
        return false;
    }
    let s = vec2<f32>(p.x / p.z, p.y / p.z);
    let rho3d = dot(s, s);
    let planar = rho3d <= rho2d;
    var z = Tw.z;
    if(planar)
    {
        z = s.x * Tw.x + s.y * Tw.y + Tw.z;
    }
    if(z < U_0.cull_0.y)
    {
        return false;
    }
    let oG = opacity * exp(-0.5f * min(rho3d, rho2d));
    if(oG < 0.00784313771873713f)
    {
        return false;
    }
    *depth = z;
    if(U_0.tex_0.x <= 0.0f)
    {
        let alpha = min(0.99000000953674316f, oG * 1.0f);
        if(alpha < 0.00784313771873713f)
        {
            return false;
        }
        *frag = vec4<f32>(c3.xyz, alpha);
        return true;
    }
    // Bilinear over the primitive's res x res grid of RGBA texels (sample_texture_alpha_at_0 / sample_texture_rgb_0).
    var st = s;
    if(U_0.tex2_0.z > 0.5f && !planar)
    {
        st = vec2<f32>(0.0f);
    }
    let res = i32(U_0.tex_0.y);
    var slope : vec2<f32>;
    let uv = clamp(tex_coord_0(st, vec2<f32>(U_0.tex_0.z), vec2<i32>(res), &slope), vec2<f32>(-2.0f),
                   vec2<f32>(vec2<i32>(res)) + vec2<f32>(1.0f));
    let f = floor(uv);
    let fr = uv - f;
    let i0 = vec2<i32>(f);
    let fx = fr.x;
    let gx = 1.0f - fx;
    let fy = fr.y;
    let gy = 1.0f - fy;
    let w0 = gx * gy;
    let w1 = fx * gy;
    let w2 = gx * fy;
    let w3 = fx * fy;
    let hi = vec2<i32>(res - 1);
    let base = i32(gid) * res * res;
    let j0 = clamp(i0, vec2<i32>(0), hi);
    let j1 = clamp(i0 + vec2<i32>(1, 0), vec2<i32>(0), hi);
    let j2 = clamp(i0 + vec2<i32>(0, 1), vec2<i32>(0), hi);
    let j3 = clamp(i0 + vec2<i32>(1, 1), vec2<i32>(0), hi);
    let t0 = texel4[u32(base + j0.y * res + j0.x)];
    let t1 = texel4[u32(base + j1.y * res + j1.x)];
    let t2 = texel4[u32(base + j2.y * res + j2.x)];
    let t3 = texel4[u32(base + j3.y * res + j3.x)];
    var a = w0 * t0.w;
    a = a + w1 * t1.w;
    a = a + w2 * t2.w;
    a = a + w3 * t3.w;
    let alpha = min(0.99000000953674316f, oG * a);
    if(alpha < 0.00784313771873713f)
    {
        return false;
    }
    // Taps outside the grid count only when the border is not dropped (border == 0 keeps them all).
    var m0 = 1.0f;
    var m1 = 1.0f;
    var m2 = 1.0f;
    var m3 = 1.0f;
    if(i32(U_0.tex_0.w) != 0)
    {
        let r = vec2<i32>(res);
        m0 = select(0.0f, 1.0f, all(i0 >= vec2<i32>(0)) && all(i0 < r));
        m1 = select(0.0f, 1.0f, all(i0 + vec2<i32>(1, 0) >= vec2<i32>(0)) && all(i0 + vec2<i32>(1, 0) < r));
        m2 = select(0.0f, 1.0f, all(i0 + vec2<i32>(0, 1) >= vec2<i32>(0)) && all(i0 + vec2<i32>(0, 1) < r));
        m3 = select(0.0f, 1.0f, all(i0 + vec2<i32>(1, 1) >= vec2<i32>(0)) && all(i0 + vec2<i32>(1, 1) < r));
    }
    var rgb = vec3<f32>(w0 * m0) * t0.xyz;
    rgb = rgb + vec3<f32>(w1 * m1) * t1.xyz;
    rgb = rgb + vec3<f32>(w2 * m2) * t2.xyz;
    rgb = rgb + vec3<f32>(w3 * m3) * t3.xyz;
    var colour : vec3<f32>;
    if(U_0.tex2_0.x > 0.5f)
    {
        colour = c3.xyz * exp(rgb);
    }
    else
    {
        if(U_0.tex2_0.y > 0.5f)
        {
            colour = max(c3.xyz + rgb, vec3<f32>(0.0f));
        }
        else
        {
            colour = c3.xyz + rgb;
        }
    }
    *frag = vec4<f32>(colour, alpha);
    return true;
}

@compute
@workgroup_size(16, 16, 1)
fn rasterFast(@builtin(workgroup_id) tile3 : vec3<u32>, @builtin(local_invocation_index) lid : u32)
{
    // Each 32-wide SIMD group takes an 8 x 4 block of the tile rather than two 16-pixel rows: a squarer block,
    // whose pixels more often agree on whether a splat touches them.
    let simd = lid >> 5u;
    let lane = lid & 31u;
    let pix = vec2<u32>(tile3.x * 16u + (simd & 1u) * 8u + (lane & 7u), tile3.y * 16u + (simd >> 1u) * 4u + (lane >> 3u));
    let vp = vec2<u32>(U_0.viewport_0.xy);
    let pixf = vec2<f32>(pix.xy) + vec2<f32>(0.5f);
    let W = min(i32(U_0.inst_0.w), QK);
    let inView = pix.x < vp.x && pix.y < vp.y;
    var done = !inView;
    if(lid == 0u)
    {
        sRange = tileRange_0[tile3.y * U_0.sortp_0.x + tile3.x];
        atomicStore(&sDone, 0u);
    }
    let range = workgroupUniformLoad(&sRange);
    if(done)
    {
        atomicAdd(&sDone, 1u);
    }

    var T : f32 = 1.0f;
    var C : vec3<f32> = vec3<f32>(0.0f);
    var qc0 : vec2<u32>;
    var qz0 : f32 = 0.0f;
    var qc1 : vec2<u32>;
    var qz1 : f32 = 0.0f;
    var qc2 : vec2<u32>;
    var qz2 : f32 = 0.0f;
    var qc3 : vec2<u32>;
    var qz3 : f32 = 0.0f;
    var qc4 : vec2<u32>;
    var qz4 : f32 = 0.0f;
    var qc5 : vec2<u32>;
    var qz5 : f32 = 0.0f;
    var qc6 : vec2<u32>;
    var qz6 : f32 = 0.0f;
    var qc7 : vec2<u32>;
    var qz7 : f32 = 0.0f;
    var qn : i32 = 0;

    var total : u32 = 0u;
    if(range.y > range.x)
    {
        total = range.y - range.x;
    }
    let batches = (total + RB - 1u) / RB;
    for(var b = 0u; b < batches; b++)
    {
        workgroupBarrier();
        if(lid == 0u)
        {
            sDoneSnap = atomicLoad(&sDone);
        }
        if(workgroupUniformLoad(&sDoneSnap) >= 256u)
        {
            break;
        }
        let start = range.x + b * RB;
        let cnt = min(RB, range.y - start);
        if(lid < cnt)
        {
            let gid = instRef_0[order_0[start + lid]].x;
            let at = gid * 5u;
            let r0 = rec_0[at];
            let r1 = rec_0[at + 1u];
            let r2 = rec_0[at + 2u];
            let r3 = rec_0[at + 3u];
            let r4 = rec_0[at + 4u];
            let s = lid * 5u;
            sRec[s] = r0;
            sRec[s + 1u] = r1;
            sRec[s + 2u] = r2;
            sRec[s + 3u] = r3;
            sRec[s + 4u] = r4;
            sCtr[lid] = staged_filter_center(r0, r1, r2, r4);
            sGid[lid] = gid;
        }
        workgroupBarrier();
        if(!done)
        {
            for(var j = 0u; j < cnt; j++)
            {
                let s = j * 5u;
                let box = sRec[s + 4u];
                if(any(abs(pixf - box.xy) > box.zw))
                {
                    continue;
                }
                var frag : vec4<f32>;
                var z : f32;
                if(!shade_colour(sRec[s], sRec[s + 1u], sRec[s + 2u], sRec[s + 3u], sCtr[j], sGid[j], pixf, &frag, &z))
                {
                    continue;
                }
                if(W > 0)
                {
                    if(qn == W)
                    {
                        let near = vec4<f32>(unpack2x16float(qc0.x), unpack2x16float(qc0.y));
                        if(1 < qn) { qc0 = qc1; qz0 = qz1; }
                        if(2 < qn) { qc1 = qc2; qz1 = qz2; }
                        if(3 < qn) { qc2 = qc3; qz2 = qz3; }
                        if(4 < qn) { qc3 = qc4; qz3 = qz4; }
                        if(5 < qn) { qc4 = qc5; qz4 = qz5; }
                        if(6 < qn) { qc5 = qc6; qz5 = qz6; }
                        if(7 < qn) { qc6 = qc7; qz6 = qz7; }
                        qn = qn - 1;
                        let nextT = T * (1.0f - near.w);
                        if(nextT < 0.00100000004749745f)
                        {
                            done = true;
                            break;
                        }
                        C = C + near.xyz * vec3<f32>(near.w) * vec3<f32>(T);
                        T = nextT;
                    }
                    var cc = vec2<u32>(pack2x16float(frag.xy), pack2x16float(frag.zw));
                    var cz = z;
                    var moving = false;
                    if(0 < qn)
                    {
                        if(moving || qz0 > cz)
                        {
                            let tc = qc0; let tz = qz0;
                            qc0 = cc; qz0 = cz; cc = tc; cz = tz;
                            moving = true;
                        }
                    }
                    else if(0 == qn)
                    {
                        qc0 = cc; qz0 = cz;
                    }
                    if(1 < qn)
                    {
                        if(moving || qz1 > cz)
                        {
                            let tc = qc1; let tz = qz1;
                            qc1 = cc; qz1 = cz; cc = tc; cz = tz;
                            moving = true;
                        }
                    }
                    else if(1 == qn)
                    {
                        qc1 = cc; qz1 = cz;
                    }
                    if(2 < qn)
                    {
                        if(moving || qz2 > cz)
                        {
                            let tc = qc2; let tz = qz2;
                            qc2 = cc; qz2 = cz; cc = tc; cz = tz;
                            moving = true;
                        }
                    }
                    else if(2 == qn)
                    {
                        qc2 = cc; qz2 = cz;
                    }
                    if(3 < qn)
                    {
                        if(moving || qz3 > cz)
                        {
                            let tc = qc3; let tz = qz3;
                            qc3 = cc; qz3 = cz; cc = tc; cz = tz;
                            moving = true;
                        }
                    }
                    else if(3 == qn)
                    {
                        qc3 = cc; qz3 = cz;
                    }
                    if(4 < qn)
                    {
                        if(moving || qz4 > cz)
                        {
                            let tc = qc4; let tz = qz4;
                            qc4 = cc; qz4 = cz; cc = tc; cz = tz;
                            moving = true;
                        }
                    }
                    else if(4 == qn)
                    {
                        qc4 = cc; qz4 = cz;
                    }
                    if(5 < qn)
                    {
                        if(moving || qz5 > cz)
                        {
                            let tc = qc5; let tz = qz5;
                            qc5 = cc; qz5 = cz; cc = tc; cz = tz;
                            moving = true;
                        }
                    }
                    else if(5 == qn)
                    {
                        qc5 = cc; qz5 = cz;
                    }
                    if(6 < qn)
                    {
                        if(moving || qz6 > cz)
                        {
                            let tc = qc6; let tz = qz6;
                            qc6 = cc; qz6 = cz; cc = tc; cz = tz;
                            moving = true;
                        }
                    }
                    else if(6 == qn)
                    {
                        qc6 = cc; qz6 = cz;
                    }
                    if(7 < qn)
                    {
                        if(moving || qz7 > cz)
                        {
                            let tc = qc7; let tz = qz7;
                            qc7 = cc; qz7 = cz; cc = tc; cz = tz;
                            moving = true;
                        }
                    }
                    else if(7 == qn)
                    {
                        qc7 = cc; qz7 = cz;
                    }
                    qn = qn + 1;
                }
                else
                {
                    let nextT = T * (1.0f - frag.w);
                    if(nextT < 0.00100000004749745f)
                    {
                        done = true;
                        break;
                    }
                    C = C + frag.xyz * vec3<f32>(frag.w) * vec3<f32>(T);
                    T = nextT;
                }
            }
            if(done)
            {
                atomicAdd(&sDone, 1u);
            }
        }
    }
    if(!done)
    {
        var stop = false;
        if(!stop && 0 < qn)
        {
            let e = vec4<f32>(unpack2x16float(qc0.x), unpack2x16float(qc0.y));
            let nextT = T * (1.0f - e.w);
            if(nextT < 0.00100000004749745f) { stop = true; }
            else { C = C + e.xyz * vec3<f32>(e.w) * vec3<f32>(T); T = nextT; }
        }
        if(!stop && 1 < qn)
        {
            let e = vec4<f32>(unpack2x16float(qc1.x), unpack2x16float(qc1.y));
            let nextT = T * (1.0f - e.w);
            if(nextT < 0.00100000004749745f) { stop = true; }
            else { C = C + e.xyz * vec3<f32>(e.w) * vec3<f32>(T); T = nextT; }
        }
        if(!stop && 2 < qn)
        {
            let e = vec4<f32>(unpack2x16float(qc2.x), unpack2x16float(qc2.y));
            let nextT = T * (1.0f - e.w);
            if(nextT < 0.00100000004749745f) { stop = true; }
            else { C = C + e.xyz * vec3<f32>(e.w) * vec3<f32>(T); T = nextT; }
        }
        if(!stop && 3 < qn)
        {
            let e = vec4<f32>(unpack2x16float(qc3.x), unpack2x16float(qc3.y));
            let nextT = T * (1.0f - e.w);
            if(nextT < 0.00100000004749745f) { stop = true; }
            else { C = C + e.xyz * vec3<f32>(e.w) * vec3<f32>(T); T = nextT; }
        }
        if(!stop && 4 < qn)
        {
            let e = vec4<f32>(unpack2x16float(qc4.x), unpack2x16float(qc4.y));
            let nextT = T * (1.0f - e.w);
            if(nextT < 0.00100000004749745f) { stop = true; }
            else { C = C + e.xyz * vec3<f32>(e.w) * vec3<f32>(T); T = nextT; }
        }
        if(!stop && 5 < qn)
        {
            let e = vec4<f32>(unpack2x16float(qc5.x), unpack2x16float(qc5.y));
            let nextT = T * (1.0f - e.w);
            if(nextT < 0.00100000004749745f) { stop = true; }
            else { C = C + e.xyz * vec3<f32>(e.w) * vec3<f32>(T); T = nextT; }
        }
        if(!stop && 6 < qn)
        {
            let e = vec4<f32>(unpack2x16float(qc6.x), unpack2x16float(qc6.y));
            let nextT = T * (1.0f - e.w);
            if(nextT < 0.00100000004749745f) { stop = true; }
            else { C = C + e.xyz * vec3<f32>(e.w) * vec3<f32>(T); T = nextT; }
        }
        if(!stop && 7 < qn)
        {
            let e = vec4<f32>(unpack2x16float(qc7.x), unpack2x16float(qc7.y));
            let nextT = T * (1.0f - e.w);
            if(nextT < 0.00100000004749745f) { stop = true; }
            else { C = C + e.xyz * vec3<f32>(e.w) * vec3<f32>(T); T = nextT; }
        }
    }
    if(inView)
    {
        textureStore(hdrOut_0, pix.xy, vec4<f32>(C, 1.0f - T));
    }
}

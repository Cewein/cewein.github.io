// GENERATED FILE -- do not edit.
//
// Entry point `fs` of render/splat.slang, compiled to WGSL with -DTEX_WARP=2 by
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
@binding(8) @group(0) var<storage, read> texbuf_0 : array<f32>;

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
     Tw_0 : vec3<f32>,
};

fn intersect_planes_0( d_1 : vec2<f32>,  rho2d_0 : f32,  Tu_0 : vec3<f32>,  Tv_0 : vec3<f32>,  Tw_1 : vec3<f32>,  pixf_0 : vec2<f32>,  near_plane_0 : f32) -> Hit_0
{
    var h_0 : Hit_0;
    h_0.ok_0 = false;
    h_0.d_0 = d_1;
    h_0.Tw_0 = Tw_1;
    var _S24 : vec3<f32> = vec3<f32>(pixf_0.x) * Tw_1 - Tu_0;
    h_0.k_1 = _S24;
    var _S25 : vec3<f32> = vec3<f32>(pixf_0.y) * Tw_1 - Tv_0;
    h_0.l_0 = _S25;
    var _S26 : vec3<f32> = cross(_S24, _S25);
    h_0.p_0 = _S26;
    if((_S26.z) == 0.0f)
    {
        return h_0;
    }
    var _S27 : vec2<f32> = vec2<f32>(fast_div_0(h_0.p_0.x, h_0.p_0.z), fast_div_0(h_0.p_0.y, h_0.p_0.z));
    h_0.s_2 = _S27;
    var rho3d_0 : f32 = dot(_S27, _S27);
    var _S28 : bool = rho3d_0 <= rho2d_0;
    h_0.planar_0 = _S28;
    var _S29 : f32;
    if(_S28)
    {
        _S29 = h_0.s_2.x * h_0.Tw_0.x + h_0.s_2.y * h_0.Tw_0.y + h_0.Tw_0.z;
    }
    else
    {
        _S29 = h_0.Tw_0.z;
    }
    h_0.z_0 = _S29;
    if(_S29 < near_plane_0)
    {
        return h_0;
    }
    h_0.G_0 = exp(-0.5f * min(rho3d_0, rho2d_0));
    h_0.ok_0 = true;
    return h_0;
}

fn tex_coord_1( s_3 : vec2<f32>,  scale_3 : vec2<f32>,  res_3 : vec2<i32>,  slope_2 : ptr<function, vec2<f32>>) -> vec2<f32>
{
    var _S30 : vec2<f32> = vec2<f32>(1.41421353816986084f);
    var q_1 : vec2<f32> = clamp(s_3 * _S30, vec2<f32>(-8.0f), vec2<f32>(8.0f));
    var _S31 : vec2<f32> = vec2<f32>(1.59759998321533203f);
    var _S32 : vec2<f32> = vec2<f32>(1.0f);
    var W_1 : vec2<f32> = _S32 / (_S32 + exp((vec2<f32>(0) - _S31 * q_1 + vec2<f32>(0.07056000083684921f) * q_1 * q_1 * q_1)));
    var _S33 : vec2<f32> = vec2<f32>(res_3);
    (*slope_2) = _S33 * W_1 * (_S32 - W_1) * (_S31 + vec2<f32>(0.21167999505996704f) * q_1 * q_1) * _S30;
    return W_1 * _S33 - vec2<f32>(0.5f);
}

fn turbo_0( v_0 : f32) -> vec3<f32>
{
    var x_0 : f32 = clamp(v_0, 0.0f, 1.0f);
    var _S34 : f32 = x_0 * x_0;
    var _S35 : f32 = _S34 * x_0;
    var v4_0 : vec4<f32> = vec4<f32>(1.0f, x_0, _S34, _S35);
    var v2_0 : vec2<f32> = vec2<f32>(_S34, _S35) * vec2<f32>(_S34);
    return clamp(vec3<f32>(dot(v4_0, vec4<f32>(0.13572138547897339f, 4.61539268493652344f, -42.6603240966796875f, 132.1310882568359375f)) + dot(v2_0, vec2<f32>(-152.9423980712890625f, 59.28638076782226562f)), dot(v4_0, vec4<f32>(0.09140261262655258f, 2.19418835639953613f, 4.84296655654907227f, -14.18503379821777344f)) + dot(v2_0, vec2<f32>(4.2772984504699707f, 2.82956600189208984f)), dot(v4_0, vec4<f32>(0.10667330026626587f, 12.64194583892822266f, -60.5820465087890625f, 110.36277008056640625f)) + dot(v2_0, vec2<f32>(-89.903106689453125f, 27.34824943542480469f))), vec3<f32>(0.0f), vec3<f32>(1.0f));
}

fn shade_0( tu4_0 : vec4<f32>,  tv4_0 : vec4<f32>,  tw4_0 : vec4<f32>,  base_2 : vec3<f32>,  center_0 : vec2<f32>,  gid_0 : u32,  centreDepth_0 : f32,  pixf_1 : vec2<f32>,  rgba_0 : ptr<function, vec4<f32>>,  depth_0 : ptr<function, f32>) -> bool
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
            t_3 = sample_texture_alpha_at_0(i32(gid_0) * res_4 * res_4 * channels_3, vec2<i32>(res_4), vec2<f32>(U_0.tex_0.z), s_tex_0, channels_3, i32(U_0.tex_0.w));
        }
        var _S36 : f32 = min(0.99000000953674316f, oG_0 * t_3.a_1);
        if(_S36 < 0.00784313771873713f)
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
            var _S37 : vec2<f32> = tc_0 + vec2<f32>(0.5f);
            var u_0 : vec2<f32> = fract(_S37);
            var edge_0 : vec2<f32> = min(u_0, vec2<f32>(1.0f) - u_0);
            if((all((tc_0 >= vec2<f32>(-0.5f)))))
            {
                inside_1 = (all((tc_0 <= vec2<f32>((f32(res_5) - 0.5f)))));
            }
            else
            {
                inside_1 = false;
            }
            var _S38 : vec2<i32> = vec2<i32>(floor(_S37));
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
                    if((((_S38.x + _S38.y) & (i32(1)))) != i32(0))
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
            var _S39 : vec3<f32> = vec3<f32>(0.0f);
            var meanTex_0 : vec3<f32>;
            if(channels_4 >= i32(3))
            {
                var _S40 : i32 = i32(gid_0) * cells_0 * channels_4;
                var k_2 : i32 = i32(0);
                meanTex_0 = _S39;
                for(;;)
                {
                    if(k_2 < cells_0)
                    {
                    }
                    else
                    {
                        break;
                    }
                    var at_0 : i32 = _S40 + k_2 * channels_4;
                    var meanTex_1 : vec3<f32> = meanTex_0 + vec3<f32>(texbuf_0[at_0], texbuf_0[at_0 + i32(1)], texbuf_0[at_0 + i32(2)]);
                    k_2 = k_2 + i32(1);
                    meanTex_0 = meanTex_1;
                }
                meanTex_0 = meanTex_0 / vec3<f32>(f32(cells_0));
            }
            else
            {
                meanTex_0 = _S39;
            }
            color_0 = turbo_0(length(t_3.rgb_1 - meanTex_0) / 1.25f);
        }
        if(mode_0 == i32(7))
        {
            color_0 = vec3<f32>(h_1.z_0, 0.0f, 0.0f);
        }
        alpha_0 = _S36;
    }
    else
    {
        var _S41 : f32 = min(0.99000000953674316f, opacity_0 * exp(-0.5f * rho2d_1));
        if(_S41 < 0.00784313771873713f)
        {
            return false;
        }
        alpha_0 = _S41;
        color_0 = base_2;
    }
    (*rgba_0) = vec4<f32>(color_0, alpha_0);
    return true;
}

struct pixelOutput_0
{
    @location(0) output_0 : vec4<f32>,
};

struct pixelInput_0
{
    @interpolate(flat) @location(0) tu_0 : vec4<f32>,
    @interpolate(flat) @location(1) tv_0 : vec4<f32>,
    @interpolate(flat) @location(2) tw_0 : vec4<f32>,
    @interpolate(flat) @location(3) color_1 : vec3<f32>,
    @interpolate(flat) @location(4) center_1 : vec2<f32>,
    @interpolate(flat) @location(5) gid_1 : u32,
};

@fragment
fn fs( _S42 : pixelInput_0, @builtin(position) pos_0 : vec4<f32>) -> pixelOutput_0
{
    var c_0 : vec4<f32>;
    var z_1 : f32;
    var _S43 : bool = shade_0(_S42.tu_0, _S42.tv_0, _S42.tw_0, _S42.color_1, _S42.center_1, _S42.gid_1, 0.0f, pos_0.xy, &(c_0), &(z_1));
    if(!_S43)
    {
        discard;
    }
    var _S44 : pixelOutput_0 = pixelOutput_0( vec4<f32>(c_0.xyz * vec3<f32>(c_0.w), c_0.w) );
    return _S44;
}

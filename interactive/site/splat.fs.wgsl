// GENERATED FILE -- do not edit.
//
// Entry point `fs` of render/splat.slang, compiled to WGSL by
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

fn texture_tap_index_0( base_0 : i32,  res_0 : vec2<i32>,  i0_1 : vec2<i32>,  k_0 : i32,  channels_1 : i32) -> i32
{
    var ij_0 : vec2<i32> = clamp(i0_1 + vec2<i32>((k_0 & (i32(1))), (k_0 >> (u32(1)))), vec2<i32>(i32(0), i32(0)), res_0 - vec2<i32>(i32(1), i32(1)));
    return base_0 + (ij_0.y * res_0.x + ij_0.x) * channels_1;
}

fn sample_texture_alpha_at_0( base_1 : i32,  res_1 : vec2<i32>,  scale_1 : vec2<f32>,  s_0 : vec2<f32>,  channels_2 : i32,  border_0 : i32) -> TexSample_0
{
    var t_2 : TexSample_0 = texNone_0();
    t_2.scale_0 = scale_1;
    var _S4 : vec2<f32> = vec2<f32>(res_1);
    var _S5 : vec2<f32> = vec2<f32>(0.5f);
    var uv_0 : vec2<f32> = clamp(s_0 * scale_1 + _S5 * _S4 - _S5, vec2<f32>(-2.0f), _S4 + vec2<f32>(1.0f));
    var f_0 : vec2<f32> = floor(uv_0);
    var _S6 : vec2<f32> = uv_0 - f_0;
    t_2.fractPos_0 = _S6;
    var _S7 : vec2<i32> = vec2<i32>(f_0);
    t_2.i0_0 = _S7;
    var _S8 : f32 = _S6.x;
    var _S9 : f32 = 1.0f - _S8;
    var _S10 : f32 = _S6.y;
    var _S11 : f32 = 1.0f - _S10;
    var hasA_0 : bool;
    if(channels_2 == i32(4))
    {
        hasA_0 = true;
    }
    else
    {
        hasA_0 = channels_2 == i32(1);
    }
    var _S12 : i32 = _S7.x;
    var inside_0 : bool;
    if(_S12 >= i32(0))
    {
        inside_0 = (_S7.y) >= i32(0);
    }
    else
    {
        inside_0 = false;
    }
    if(inside_0)
    {
        inside_0 = _S12 < (res_1.x);
    }
    else
    {
        inside_0 = false;
    }
    if(inside_0)
    {
        inside_0 = (_S7.y) < (res_1.y);
    }
    else
    {
        inside_0 = false;
    }
    var w_0 : f32 = _S9 * _S11;
    var idx_2 : i32 = texture_tap_index_0(base_1, res_1, _S7, i32(0), channels_2);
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
        var _S13 : f32 = BufferTexels_load_0(u32(idx_2 + channels_2 - i32(1)));
        t_2.tap_0[i32(0)].a_0 = _S13;
        a_2 = w_0 * _S13;
    }
    else
    {
        a_2 = 0.0f;
    }
    var ij_1 : vec2<i32> = _S7 + vec2<i32>(i32(1), i32(0));
    var _S14 : i32 = ij_1.x;
    if(_S14 >= i32(0))
    {
        inside_0 = (ij_1.y) >= i32(0);
    }
    else
    {
        inside_0 = false;
    }
    if(inside_0)
    {
        inside_0 = _S14 < (res_1.x);
    }
    else
    {
        inside_0 = false;
    }
    if(inside_0)
    {
        inside_0 = (ij_1.y) < (res_1.y);
    }
    else
    {
        inside_0 = false;
    }
    var w_1 : f32 = _S8 * _S11;
    var idx_3 : i32 = texture_tap_index_0(base_1, res_1, _S7, i32(1), channels_2);
    t_2.tap_0[i32(1)].idx_0 = idx_3;
    if(inside_0)
    {
        inside_0 = true;
    }
    else
    {
        inside_0 = border_0 == i32(0);
    }
    var _S15 : f32;
    if(inside_0)
    {
        _S15 = 1.0f;
    }
    else
    {
        _S15 = 0.0f;
    }
    t_2.tap_0[i32(1)].rgb_mask_0 = _S15;
    t_2.tap_0[i32(1)].w_rgb_0 = w_1 * _S15;
    t_2.tap_0[i32(1)].w_a_0 = w_1;
    if(hasA_0)
    {
        var _S16 : f32 = BufferTexels_load_0(u32(idx_3 + channels_2 - i32(1)));
        t_2.tap_0[i32(1)].a_0 = _S16;
        a_2 = a_2 + w_1 * _S16;
    }
    var ij_2 : vec2<i32> = _S7 + vec2<i32>(i32(0), i32(1));
    var _S17 : i32 = ij_2.x;
    if(_S17 >= i32(0))
    {
        inside_0 = (ij_2.y) >= i32(0);
    }
    else
    {
        inside_0 = false;
    }
    if(inside_0)
    {
        inside_0 = _S17 < (res_1.x);
    }
    else
    {
        inside_0 = false;
    }
    if(inside_0)
    {
        inside_0 = (ij_2.y) < (res_1.y);
    }
    else
    {
        inside_0 = false;
    }
    var w_2 : f32 = _S9 * _S10;
    var idx_4 : i32 = texture_tap_index_0(base_1, res_1, _S7, i32(2), channels_2);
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
        _S15 = 1.0f;
    }
    else
    {
        _S15 = 0.0f;
    }
    t_2.tap_0[i32(2)].rgb_mask_0 = _S15;
    t_2.tap_0[i32(2)].w_rgb_0 = w_2 * _S15;
    t_2.tap_0[i32(2)].w_a_0 = w_2;
    if(hasA_0)
    {
        var _S18 : f32 = BufferTexels_load_0(u32(idx_4 + channels_2 - i32(1)));
        t_2.tap_0[i32(2)].a_0 = _S18;
        a_2 = a_2 + w_2 * _S18;
    }
    var ij_3 : vec2<i32> = _S7 + vec2<i32>(i32(1), i32(1));
    var _S19 : i32 = ij_3.x;
    if(_S19 >= i32(0))
    {
        inside_0 = (ij_3.y) >= i32(0);
    }
    else
    {
        inside_0 = false;
    }
    if(inside_0)
    {
        inside_0 = _S19 < (res_1.x);
    }
    else
    {
        inside_0 = false;
    }
    if(inside_0)
    {
        inside_0 = (ij_3.y) < (res_1.y);
    }
    else
    {
        inside_0 = false;
    }
    var w_3 : f32 = _S8 * _S10;
    var idx_5 : i32 = texture_tap_index_0(base_1, res_1, _S7, i32(3), channels_2);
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
        _S15 = 1.0f;
    }
    else
    {
        _S15 = 0.0f;
    }
    t_2.tap_0[i32(3)].rgb_mask_0 = _S15;
    t_2.tap_0[i32(3)].w_rgb_0 = w_3 * _S15;
    t_2.tap_0[i32(3)].w_a_0 = w_3;
    if(hasA_0)
    {
        var _S20 : f32 = BufferTexels_load_0(u32(idx_5 + channels_2 - i32(1)));
        t_2.tap_0[i32(3)].a_0 = _S20;
        a_2 = a_2 + w_3 * _S20;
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

struct Hit_0
{
     ok_0 : bool,
     planar_0 : bool,
     G_0 : f32,
     z_0 : f32,
     s_1 : vec2<f32>,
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
    var _S21 : vec3<f32> = vec3<f32>(pixf_0.x) * Tw_1 - Tu_0;
    h_0.k_1 = _S21;
    var _S22 : vec3<f32> = vec3<f32>(pixf_0.y) * Tw_1 - Tv_0;
    h_0.l_0 = _S22;
    var _S23 : vec3<f32> = cross(_S21, _S22);
    h_0.p_0 = _S23;
    if((_S23.z) == 0.0f)
    {
        return h_0;
    }
    var _S24 : vec2<f32> = vec2<f32>(h_0.p_0.x / h_0.p_0.z, h_0.p_0.y / h_0.p_0.z);
    h_0.s_1 = _S24;
    var rho3d_0 : f32 = dot(_S24, _S24);
    var _S25 : bool = rho3d_0 <= rho2d_0;
    h_0.planar_0 = _S25;
    var _S26 : f32;
    if(_S25)
    {
        _S26 = h_0.s_1.x * h_0.Tw_0.x + h_0.s_1.y * h_0.Tw_0.y + h_0.Tw_0.z;
    }
    else
    {
        _S26 = h_0.Tw_0.z;
    }
    h_0.z_0 = _S26;
    if(_S26 < near_plane_0)
    {
        return h_0;
    }
    h_0.G_0 = exp(-0.5f * min(rho3d_0, rho2d_0));
    h_0.ok_0 = true;
    return h_0;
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
    @interpolate(flat) @location(3) color_0 : vec3<f32>,
    @interpolate(flat) @location(4) center_0 : vec2<f32>,
    @interpolate(flat) @location(5) gid_0 : u32,
};

@fragment
fn fs( _S27 : pixelInput_0, @builtin(position) pos_0 : vec4<f32>) -> pixelOutput_0
{
    var pixf_1 : vec2<f32> = pos_0.xy;
    var d_2 : vec2<f32> = _S27.center_0 - pixf_1;
    var rho2d_1 : f32 = _S27.tv_0.w * dot(d_2, d_2);
    var opacity_0 : f32 = _S27.tu_0.w;
    var mode_0 : i32 = i32(U_0.display_0.x);
    var color_1 : vec3<f32>;
    var alpha_0 : f32;
    if((_S27.tw_0.w) > 0.5f)
    {
        var h_1 : Hit_0 = intersect_planes_0(d_2, rho2d_1, _S27.tu_0.xyz, _S27.tv_0.xyz, _S27.tw_0.xyz, pixf_1, U_0.cull_0.y);
        if(!h_1.ok_0)
        {
            discard;
        }
        var oG_0 : f32 = opacity_0 * h_1.G_0;
        if(oG_0 < 0.00392156885936856f)
        {
            discard;
        }
        var textured_0 : bool = (U_0.tex_0.x) > 0.0f;
        var t_3 : TexSample_0 = texNone_0();
        if(textured_0)
        {
            var channels_3 : i32 = i32(U_0.tex_0.x);
            var res_2 : i32 = i32(U_0.tex_0.y);
            t_3 = sample_texture_alpha_at_0(i32(_S27.gid_0) * res_2 * res_2 * channels_3, vec2<i32>(res_2), vec2<f32>(U_0.tex_0.z), h_1.s_1, channels_3, i32(U_0.tex_0.w));
        }
        var _S28 : f32 = min(0.99000000953674316f, oG_0 * t_3.a_1);
        if(_S28 < 0.00392156885936856f)
        {
            discard;
        }
        var _S29 : bool;
        if(textured_0)
        {
            _S29 = mode_0 == i32(0);
        }
        else
        {
            _S29 = false;
        }
        if(_S29)
        {
            sample_texture_rgb_0(&(t_3), i32(U_0.tex_0.x));
            color_1 = _S27.color_0 + t_3.rgb_1;
        }
        else
        {
            color_1 = _S27.color_0;
        }
        if(mode_0 == i32(7))
        {
            color_1 = vec3<f32>(h_1.z_0, 0.0f, 0.0f);
        }
        alpha_0 = _S28;
    }
    else
    {
        var _S30 : f32 = min(0.99000000953674316f, opacity_0 * exp(-0.5f * rho2d_1));
        if(_S30 < 0.00392156885936856f)
        {
            discard;
        }
        alpha_0 = _S30;
        color_1 = _S27.color_0;
    }
    var _S31 : pixelOutput_0 = pixelOutput_0( vec4<f32>(color_1 * vec3<f32>(alpha_0), alpha_0) );
    return _S31;
}

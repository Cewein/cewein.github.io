// GENERATED FILE -- do not edit.
//
// Entry point `preprocess` of render/splat.slang, compiled to WGSL by
// render/build_shaders.py (Slang 2026.12).  Change the Slang source, or the
// modules in src/slang it imports, and rerun that script.

@binding(3) @group(0) var<storage, read_write> instCount_0 : array<u32>;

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
@binding(10) @group(0) var<storage, read> levelbuf_0 : array<u32>;

@binding(1) @group(0) var<storage, read> geom_0 : array<vec4<f32>>;

@binding(9) @group(0) var<storage, read> tradius_0 : array<f32>;

@binding(2) @group(0) var<storage, read> shbuf_0 : array<f32>;

@binding(4) @group(0) var<storage, read_write> recOut_0 : array<vec4<f32>>;

@binding(7) @group(0) var<storage, read_write> blockVisible_0 : array<u32>;

@binding(11) @group(0) var<storage, read_write> blockPrims_0 : array<u32>;

fn isnan_0( x_0 : f32) -> bool
{
    var _S1 : u32 = (bitcast<u32>((x_0)));
    var _S2 : u32 = (_S1 & (u32(8388607)));
    var _S3 : bool;
    if(((((_S1 >> (u32(23)))) & (u32(255)))) == u32(255))
    {
        _S3 = _S2 != u32(0);
    }
    else
    {
        _S3 = false;
    }
    return _S3;
}

fn isinf_0( x_1 : f32) -> bool
{
    var _S4 : u32 = (bitcast<u32>((x_1)));
    var _S5 : u32 = (_S4 & (u32(8388607)));
    var _S6 : bool;
    if(((((_S4 >> (u32(23)))) & (u32(255)))) == u32(255))
    {
        _S6 = _S5 == u32(0);
    }
    else
    {
        _S6 = false;
    }
    return _S6;
}

fn isfinite_0( x_2 : f32) -> bool
{
    var _S7 : bool;
    if(isinf_0(x_2))
    {
        _S7 = true;
    }
    else
    {
        _S7 = isnan_0(x_2);
    }
    return !_S7;
}

fn rsqrt_0( x_3 : f32) -> f32
{
    return 1.0f / sqrt(x_3);
}

fn isfinite_1( x_4 : vec2<f32>) -> vec2<bool>
{
    var result_0 : vec2<bool>;
    var i_0 : i32 = i32(0);
    for(;;)
    {
        if(i_0 < i32(2))
        {
        }
        else
        {
            break;
        }
        result_0[i_0] = isfinite_0(x_4[i_0]);
        i_0 = i_0 + i32(1);
    }
    return result_0;
}

var<workgroup> wgVisible_0 : atomic<u32>;

var<workgroup> wgPrims_0 : atomic<u32>;

fn temporal_opacity_0( t_0 : f32,  mu_t_0 : f32,  duration_0 : f32,  radius_0 : f32) -> f32
{
    var dt_0 : f32 = max(abs(t_0 - mu_t_0) - radius_0, 0.0f) / duration_0;
    return exp(-0.5f * dt_0 * dt_0);
}

fn position_at_0( t_1 : f32,  mu_0 : vec3<f32>,  mu_t_1 : f32,  velocity_0 : vec3<f32>) -> vec3<f32>
{
    return mu_0 + velocity_0 * vec3<f32>((t_1 - mu_t_1));
}

fn quat_to_rotmat_0( q_0 : vec4<f32>) -> mat3x3<f32>
{
    var w_0 : f32 = q_0.x;
    var x_5 : f32 = q_0.y;
    var y_0 : f32 = q_0.z;
    var z_0 : f32 = q_0.w;
    var _S8 : f32 = y_0 * y_0;
    var _S9 : f32 = z_0 * z_0;
    var _S10 : f32 = x_5 * y_0;
    var _S11 : f32 = w_0 * z_0;
    var _S12 : f32 = x_5 * z_0;
    var _S13 : f32 = w_0 * y_0;
    var _S14 : f32 = x_5 * x_5;
    var _S15 : f32 = y_0 * z_0;
    var _S16 : f32 = w_0 * x_5;
    return mat3x3<f32>(1.0f - 2.0f * (_S8 + _S9), 2.0f * (_S10 - _S11), 2.0f * (_S12 + _S13), 2.0f * (_S10 + _S11), 1.0f - 2.0f * (_S14 + _S9), 2.0f * (_S15 - _S16), 2.0f * (_S12 - _S13), 2.0f * (_S15 + _S16), 1.0f - 2.0f * (_S14 + _S8));
}

fn clipped_bounds_0( p_0 : vec3<f32>,  tu_0 : vec3<f32>,  tv_0 : vec3<f32>,  rho_0 : f32,  near_0 : f32,  fx_0 : f32,  fy_0 : f32,  cx_0 : f32,  cy_0 : f32,  lo_0 : ptr<function, vec2<f32>>,  hi_0 : ptr<function, vec2<f32>>) -> bool
{
    (*lo_0) = vec2<f32>(1.00000001504746622e+30f);
    (*hi_0) = vec2<f32>(-1.00000001504746622e+30f);
    var _S17 : vec3<f32> = vec3<f32>((sqrt(rho_0) / cos(0.09817477315664291f)));
    var prev_0 : vec3<f32> = p_0 + _S17 * (vec3<f32>(cos(-0.19634954631328583f)) * tu_0 + vec3<f32>(sin(-0.19634954631328583f)) * tv_0);
    var any_0 : bool = false;
    var k_0 : i32 = i32(0);
    for(;;)
    {
        if(k_0 < i32(32))
        {
        }
        else
        {
            break;
        }
        var a_0 : f32 = 0.19634954631328583f * f32(k_0);
        var cur_0 : vec3<f32> = p_0 + _S17 * (vec3<f32>(cos(a_0)) * tu_0 + vec3<f32>(sin(a_0)) * tv_0);
        var _S18 : f32 = prev_0.z;
        var _S19 : f32 = cur_0.z;
        var in_cur_0 : bool = _S19 >= near_0;
        var any_1 : bool;
        if((_S18 >= near_0) != in_cur_0)
        {
            var _S20 : vec2<f32> = prev_0.xy;
            var x_6 : vec2<f32> = _S20 + vec2<f32>(((near_0 - _S18) / (_S19 - _S18))) * (cur_0.xy - _S20);
            var q_1 : vec2<f32> = vec2<f32>(fx_0 * x_6.x / near_0 + cx_0, fy_0 * x_6.y / near_0 + cy_0);
            (*lo_0) = min((*lo_0), q_1);
            (*hi_0) = max((*hi_0), q_1);
            any_1 = true;
        }
        else
        {
            any_1 = any_0;
        }
        if(in_cur_0)
        {
            var q_2 : vec2<f32> = vec2<f32>(fx_0 * cur_0.x / _S19 + cx_0, fy_0 * cur_0.y / _S19 + cy_0);
            (*lo_0) = min((*lo_0), q_2);
            (*hi_0) = max((*hi_0), q_2);
            any_0 = true;
        }
        else
        {
            any_0 = any_1;
        }
        var k_1 : i32 = k_0 + i32(1);
        prev_0 = cur_0;
        k_0 = k_1;
    }
    if(any_0)
    {
        any_0 = (all((isfinite_1((*lo_0)))));
    }
    else
    {
        any_0 = false;
    }
    if(any_0)
    {
        any_0 = (all((isfinite_1((*hi_0)))));
    }
    else
    {
        any_0 = false;
    }
    return any_0;
}

fn support_center_0( Tu_0 : vec3<f32>,  Tv_0 : vec3<f32>,  Tw_0 : vec3<f32>) -> vec2<f32>
{
    const _S21 : vec3<f32> = vec3<f32>(9.0f, 9.0f, -1.0f);
    var f_0 : vec3<f32> = _S21 / vec3<f32>(dot(_S21, Tw_0 * Tw_0));
    return vec2<f32>(dot(f_0, Tu_0 * Tw_0), dot(f_0, Tv_0 * Tw_0));
}

fn tile_depth_0( Tu_1 : vec3<f32>,  Tv_1 : vec3<f32>,  Tw_1 : vec3<f32>,  pix_0 : vec2<f32>,  near_1 : f32) -> f32
{
    var _S22 : f32 = Tw_1.x;
    var _S23 : f32 = Tw_1.y;
    var sz_0 : f32 = 3.0f * sqrt(_S22 * _S22 + _S23 * _S23);
    var _S24 : f32 = Tw_1.z;
    var _S25 : f32 = max(near_1, _S24 - sz_0);
    var zhi_0 : f32 = _S24 + sz_0;
    var hp_0 : vec3<f32> = cross(vec3<f32>(pix_0.x) * Tw_1 - Tu_1, vec3<f32>(pix_0.y) * Tw_1 - Tv_1);
    var _S26 : f32 = hp_0.z;
    if(!(_S26 != 0.0f))
    {
        return zhi_0;
    }
    if(!((dot(Tw_1, hp_0) / _S26) > 0.0f))
    {
        return zhi_0;
    }
    var s_0 : vec2<f32> = hp_0.xy / vec2<f32>(_S26);
    var r2_0 : f32 = dot(s_0, s_0);
    var s_1 : vec2<f32>;
    if(r2_0 > 9.0f)
    {
        s_1 = s_0 * vec2<f32>((3.0f * rsqrt_0(r2_0)));
    }
    else
    {
        s_1 = s_0;
    }
    return clamp(s_1.x * _S22 + s_1.y * _S23 + _S24, _S25, zhi_0);
}

fn ramp_0( x_7 : f32,  lo_1 : f32,  hi_1 : f32) -> f32
{
    return (x_7 - lo_1) / max(hi_1 - lo_1, 9.99999997475242708e-07f);
}

fn turbo_0( v_0 : f32) -> vec3<f32>
{
    var x_8 : f32 = clamp(v_0, 0.0f, 1.0f);
    var _S27 : f32 = x_8 * x_8;
    var _S28 : f32 = _S27 * x_8;
    var v4_0 : vec4<f32> = vec4<f32>(1.0f, x_8, _S27, _S28);
    var v2_0 : vec2<f32> = vec2<f32>(_S27, _S28) * vec2<f32>(_S27);
    return clamp(vec3<f32>(dot(v4_0, vec4<f32>(0.13572138547897339f, 4.61539268493652344f, -42.6603240966796875f, 132.1310882568359375f)) + dot(v2_0, vec2<f32>(-152.9423980712890625f, 59.28638076782226562f)), dot(v4_0, vec4<f32>(0.09140261262655258f, 2.19418835639953613f, 4.84296655654907227f, -14.18503379821777344f)) + dot(v2_0, vec2<f32>(4.2772984504699707f, 2.82956600189208984f)), dot(v4_0, vec4<f32>(0.10667330026626587f, 12.64194583892822266f, -60.5820465087890625f, 110.36277008056640625f)) + dot(v2_0, vec2<f32>(-89.903106689453125f, 27.34824943542480469f))), vec3<f32>(0.0f), vec3<f32>(1.0f));
}

fn eval_sh_0( degree_0 : i32,  dir_0 : vec3<f32>,  sh_0 : array<vec3<f32>, i32(16)>) -> vec3<f32>
{
    var result_1 : vec3<f32> = vec3<f32>(0.282094806432724f) * sh_0[i32(0)];
    var result_2 : vec3<f32>;
    if(degree_0 > i32(0))
    {
        var x_9 : f32 = dir_0.x;
        var y_1 : f32 = dir_0.y;
        var z_1 : f32 = dir_0.z;
        var result_3 : vec3<f32> = result_1 - vec3<f32>((0.48860251903533936f * y_1)) * sh_0[i32(1)] + vec3<f32>((0.48860251903533936f * z_1)) * sh_0[i32(2)] - vec3<f32>((0.48860251903533936f * x_9)) * sh_0[i32(3)];
        if(degree_0 > i32(1))
        {
            var xx_0 : f32 = x_9 * x_9;
            var yy_0 : f32 = y_1 * y_1;
            var zz_0 : f32 = z_1 * z_1;
            var xy_0 : f32 = x_9 * y_1;
            var _S29 : f32 = 2.0f * zz_0;
            var _S30 : f32 = xx_0 - yy_0;
            var result_4 : vec3<f32> = result_3 + vec3<f32>((1.09254848957061768f * xy_0)) * sh_0[i32(4)] + vec3<f32>((-1.09254848957061768f * (y_1 * z_1))) * sh_0[i32(5)] + vec3<f32>((0.31539157032966614f * (_S29 - xx_0 - yy_0))) * sh_0[i32(6)] + vec3<f32>((-1.09254848957061768f * (x_9 * z_1))) * sh_0[i32(7)] + vec3<f32>((0.54627424478530884f * _S30)) * sh_0[i32(8)];
            if(degree_0 > i32(2))
            {
                var _S31 : f32 = 3.0f * xx_0;
                var _S32 : f32 = 4.0f * zz_0 - xx_0 - yy_0;
                var _S33 : f32 = 3.0f * yy_0;
                result_2 = result_4 + vec3<f32>((-0.59004360437393188f * y_1 * (_S31 - yy_0))) * sh_0[i32(9)] + vec3<f32>((2.89061141014099121f * xy_0 * z_1)) * sh_0[i32(10)] + vec3<f32>((-0.4570457935333252f * y_1 * _S32)) * sh_0[i32(11)] + vec3<f32>((0.37317633628845215f * z_1 * (_S29 - _S31 - _S33))) * sh_0[i32(12)] + vec3<f32>((-0.4570457935333252f * x_9 * _S32)) * sh_0[i32(13)] + vec3<f32>((1.44530570507049561f * z_1 * _S30)) * sh_0[i32(14)] + vec3<f32>((-0.59004360437393188f * x_9 * (xx_0 - _S33))) * sh_0[i32(15)];
            }
            else
            {
                result_2 = result_4;
            }
        }
        else
        {
            result_2 = result_3;
        }
    }
    else
    {
        result_2 = result_1;
    }
    return max(result_2 + vec3<f32>(0.5f), vec3<f32>(0.0f));
}

fn sh_color_0( gid_0 : u32,  dir_1 : vec3<f32>) -> vec3<f32>
{
    var degree_1 : i32 = i32(U_0.params_0.y);
    var _S34 : u32 = u32(U_0.params_0.w);
    var _S35 : i32 = degree_1 + i32(1);
    var _S36 : u32 = u32(_S35 * _S35);
    var _S37 : vec3<f32> = vec3<f32>(0.0f);
    var sh_1 : array<vec3<f32>, i32(16)>;
    sh_1[i32(0)] = _S37;
    sh_1[i32(1)] = _S37;
    sh_1[i32(2)] = _S37;
    sh_1[i32(3)] = _S37;
    sh_1[i32(4)] = _S37;
    sh_1[i32(5)] = _S37;
    sh_1[i32(6)] = _S37;
    sh_1[i32(7)] = _S37;
    sh_1[i32(8)] = _S37;
    sh_1[i32(9)] = _S37;
    sh_1[i32(10)] = _S37;
    sh_1[i32(11)] = _S37;
    sh_1[i32(12)] = _S37;
    sh_1[i32(13)] = _S37;
    sh_1[i32(14)] = _S37;
    sh_1[i32(15)] = _S37;
    if(u32(0) < _S36)
    {
        var at_0 : u32 = gid_0 * _S34 * u32(3);
        sh_1[u32(0)] = vec3<f32>(shbuf_0[at_0], shbuf_0[at_0 + u32(1)], shbuf_0[at_0 + u32(2)]);
    }
    if(u32(1) < _S36)
    {
        var at_1 : u32 = (gid_0 * _S34 + u32(1)) * u32(3);
        sh_1[u32(1)] = vec3<f32>(shbuf_0[at_1], shbuf_0[at_1 + u32(1)], shbuf_0[at_1 + u32(2)]);
    }
    if(u32(2) < _S36)
    {
        var at_2 : u32 = (gid_0 * _S34 + u32(2)) * u32(3);
        sh_1[u32(2)] = vec3<f32>(shbuf_0[at_2], shbuf_0[at_2 + u32(1)], shbuf_0[at_2 + u32(2)]);
    }
    if(u32(3) < _S36)
    {
        var at_3 : u32 = (gid_0 * _S34 + u32(3)) * u32(3);
        sh_1[u32(3)] = vec3<f32>(shbuf_0[at_3], shbuf_0[at_3 + u32(1)], shbuf_0[at_3 + u32(2)]);
    }
    if(u32(4) < _S36)
    {
        var at_4 : u32 = (gid_0 * _S34 + u32(4)) * u32(3);
        sh_1[u32(4)] = vec3<f32>(shbuf_0[at_4], shbuf_0[at_4 + u32(1)], shbuf_0[at_4 + u32(2)]);
    }
    if(u32(5) < _S36)
    {
        var at_5 : u32 = (gid_0 * _S34 + u32(5)) * u32(3);
        sh_1[u32(5)] = vec3<f32>(shbuf_0[at_5], shbuf_0[at_5 + u32(1)], shbuf_0[at_5 + u32(2)]);
    }
    if(u32(6) < _S36)
    {
        var at_6 : u32 = (gid_0 * _S34 + u32(6)) * u32(3);
        sh_1[u32(6)] = vec3<f32>(shbuf_0[at_6], shbuf_0[at_6 + u32(1)], shbuf_0[at_6 + u32(2)]);
    }
    if(u32(7) < _S36)
    {
        var at_7 : u32 = (gid_0 * _S34 + u32(7)) * u32(3);
        sh_1[u32(7)] = vec3<f32>(shbuf_0[at_7], shbuf_0[at_7 + u32(1)], shbuf_0[at_7 + u32(2)]);
    }
    if(u32(8) < _S36)
    {
        var at_8 : u32 = (gid_0 * _S34 + u32(8)) * u32(3);
        sh_1[u32(8)] = vec3<f32>(shbuf_0[at_8], shbuf_0[at_8 + u32(1)], shbuf_0[at_8 + u32(2)]);
    }
    if(u32(9) < _S36)
    {
        var at_9 : u32 = (gid_0 * _S34 + u32(9)) * u32(3);
        sh_1[u32(9)] = vec3<f32>(shbuf_0[at_9], shbuf_0[at_9 + u32(1)], shbuf_0[at_9 + u32(2)]);
    }
    if(u32(10) < _S36)
    {
        var at_10 : u32 = (gid_0 * _S34 + u32(10)) * u32(3);
        sh_1[u32(10)] = vec3<f32>(shbuf_0[at_10], shbuf_0[at_10 + u32(1)], shbuf_0[at_10 + u32(2)]);
    }
    if(u32(11) < _S36)
    {
        var at_11 : u32 = (gid_0 * _S34 + u32(11)) * u32(3);
        sh_1[u32(11)] = vec3<f32>(shbuf_0[at_11], shbuf_0[at_11 + u32(1)], shbuf_0[at_11 + u32(2)]);
    }
    if(u32(12) < _S36)
    {
        var at_12 : u32 = (gid_0 * _S34 + u32(12)) * u32(3);
        sh_1[u32(12)] = vec3<f32>(shbuf_0[at_12], shbuf_0[at_12 + u32(1)], shbuf_0[at_12 + u32(2)]);
    }
    if(u32(13) < _S36)
    {
        var at_13 : u32 = (gid_0 * _S34 + u32(13)) * u32(3);
        sh_1[u32(13)] = vec3<f32>(shbuf_0[at_13], shbuf_0[at_13 + u32(1)], shbuf_0[at_13 + u32(2)]);
    }
    if(u32(14) < _S36)
    {
        var at_14 : u32 = (gid_0 * _S34 + u32(14)) * u32(3);
        sh_1[u32(14)] = vec3<f32>(shbuf_0[at_14], shbuf_0[at_14 + u32(1)], shbuf_0[at_14 + u32(2)]);
    }
    if(u32(15) < _S36)
    {
        var at_15 : u32 = (gid_0 * _S34 + u32(15)) * u32(3);
        sh_1[u32(15)] = vec3<f32>(shbuf_0[at_15], shbuf_0[at_15 + u32(1)], shbuf_0[at_15 + u32(2)]);
    }
    return eval_sh_0(degree_1, dir_1, sh_1);
}

struct Splat_0
{
     ok_0 : bool,
     depth_0 : f32,
     Tu_2 : vec3<f32>,
     Tv_2 : vec3<f32>,
     Tw_2 : vec3<f32>,
     center_0 : vec2<f32>,
     ext_0 : vec2<f32>,
     invSigma2_0 : f32,
     planar_0 : f32,
     color_0 : vec3<f32>,
     opacity_0 : f32,
};

fn project_0( gid_1 : u32) -> Splat_0
{
    var s_2 : Splat_0;
    s_2.ok_0 = false;
    s_2.depth_0 = 0.0f;
    var _S38 : vec3<f32> = vec3<f32>(0.0f);
    s_2.Tu_2 = _S38;
    s_2.Tv_2 = _S38;
    s_2.Tw_2 = _S38;
    var _S39 : vec2<f32> = vec2<f32>(0.0f);
    s_2.center_0 = _S39;
    s_2.ext_0 = _S39;
    s_2.invSigma2_0 = 0.0f;
    s_2.planar_0 = 0.0f;
    s_2.color_0 = _S38;
    s_2.opacity_0 = 0.0f;
    var clip_0 : bool;
    var spans_0 : bool;
    var levelGain_0 : f32;
    if((U_0.params_0.z) >= 0.0f)
    {
        var iv_0 : u32 = levelbuf_0[gid_1];
        var lo_2 : u32 = (iv_0 & (u32(65535)));
        var hi_2 : u32 = (iv_0 >> (u32(16)));
        var L_0 : u32 = u32(U_0.params_0.z);
        if(lo_2 <= L_0)
        {
            clip_0 = L_0 < hi_2;
        }
        else
        {
            clip_0 = false;
        }
        if((U_0.fade_0.z) > 0.5f)
        {
            var P_0 : u32 = u32(U_0.fade_0.x);
            if(lo_2 <= P_0)
            {
                spans_0 = P_0 < hi_2;
            }
            else
            {
                spans_0 = false;
            }
            var _S40 : bool;
            if(!clip_0)
            {
                _S40 = !spans_0;
            }
            else
            {
                _S40 = false;
            }
            if(_S40)
            {
                return s_2;
            }
            if(clip_0 != spans_0)
            {
                if(clip_0)
                {
                    levelGain_0 = U_0.fade_0.y;
                }
                else
                {
                    levelGain_0 = 1.0f - U_0.fade_0.y;
                }
            }
            else
            {
                levelGain_0 = 1.0f;
            }
        }
        else
        {
            if(!clip_0)
            {
                return s_2;
            }
            levelGain_0 = 1.0f;
        }
    }
    else
    {
        levelGain_0 = 1.0f;
    }
    var _S41 : u32 = gid_1 * u32(4);
    var g0_0 : vec4<f32> = geom_0[_S41];
    var g1_0 : vec4<f32> = geom_0[_S41 + u32(1)];
    var g2_0 : vec4<f32> = geom_0[_S41 + u32(2)];
    var g3_0 : vec4<f32> = geom_0[_S41 + u32(3)];
    var t_2 : f32 = U_0.params_0.x;
    var mu_t_2 : f32 = g0_0.w;
    var duration_1 : f32 = g1_0.x;
    var velocity_1 : vec3<f32> = g1_0.yzw;
    var radius_1 : f32;
    if((U_0.cull_0.z) > 0.5f)
    {
        radius_1 = tradius_0[gid_1];
    }
    else
    {
        radius_1 = 0.0f;
    }
    var sigma_t_0 : f32 = temporal_opacity_0(t_2, mu_t_2, duration_1, radius_1);
    if(sigma_t_0 < (U_0.cull_0.x))
    {
        return s_2;
    }
    var mean_0 : vec3<f32> = position_at_0(t_2, g0_0.xyz, mu_t_2, velocity_1);
    var scale_0 : vec2<f32> = g2_0.xy * vec2<f32>(U_0.display_0.y);
    var quat_0 : vec4<f32> = vec4<f32>(g2_0.w, g3_0.xyz);
    var opacity_1 : f32 = min(g3_0.w * U_0.display_0.z, 1.0f) * sigma_t_0 * levelGain_0;
    if(opacity_1 < 0.00784313771873713f)
    {
        return s_2;
    }
    var W_0 : mat3x3<f32> = mat3x3<f32>(U_0.vr0_0.xyz, U_0.vr1_0.xyz, U_0.vr2_0.xyz);
    var p_cam_0 : vec3<f32> = (((mean_0) * (W_0))) + vec3<f32>(U_0.vr0_0.w, U_0.vr1_0.w, U_0.vr2_0.w);
    var near_2 : f32 = U_0.cull_0.y;
    var pointRadius_0 : f32 = U_0.display_0.w;
    if((U_0.cull_0.w) > 0.5f)
    {
        clip_0 = pointRadius_0 <= 0.0f;
    }
    else
    {
        clip_0 = false;
    }
    var _S42 : bool = !clip_0;
    if(_S42)
    {
        spans_0 = (p_cam_0.z) < near_2;
    }
    else
    {
        spans_0 = false;
    }
    if(spans_0)
    {
        return s_2;
    }
    var fx_1 : f32 = U_0.focal_0.x;
    var fy_1 : f32 = U_0.focal_0.y;
    var cx_1 : f32 = U_0.focal_0.z;
    var cy_1 : f32 = U_0.focal_0.w;
    var size_0 : vec2<f32> = U_0.viewport_0.xy;
    var R_0 : mat3x3<f32> = (((quat_to_rotmat_0(normalize(quat_0))) * (W_0)));
    var tu_1 : vec3<f32> = vec3<f32>(R_0[i32(0)][i32(0)], R_0[i32(1)][i32(0)], R_0[i32(2)][i32(0)]) * vec3<f32>(scale_0.x);
    var tv_1 : vec3<f32> = vec3<f32>(R_0[i32(0)][i32(1)], R_0[i32(1)][i32(1)], R_0[i32(2)][i32(1)]) * vec3<f32>(scale_0.y);
    var tw_0 : vec3<f32> = vec3<f32>(R_0[i32(0)][i32(2)], R_0[i32(1)][i32(2)], R_0[i32(2)][i32(2)]);
    var reach_rho_0 : f32 = 2.0f * log(opacity_1 / 0.00784313771873713f);
    var reach_0 : f32 = sqrt(reach_rho_0);
    var _S43 : f32 = p_cam_0.z;
    if(pointRadius_0 > 0.0f)
    {
        s_2.center_0 = vec2<f32>(fx_1 * p_cam_0.x, fy_1 * p_cam_0.y) / vec2<f32>(_S43) + vec2<f32>(cx_1, cy_1);
        s_2.ext_0 = vec2<f32>((pointRadius_0 * reach_0 / 3.0f));
        s_2.invSigma2_0 = 9.0f / (pointRadius_0 * pointRadius_0);
        s_2.planar_0 = 0.0f;
    }
    else
    {
        var _S44 : f32 = tu_1.z;
        var _S45 : f32 = tv_1.z;
        s_2.Tu_2 = vec3<f32>(fx_1 * tu_1.x + cx_1 * _S44, fx_1 * tv_1.x + cx_1 * _S45, fx_1 * p_cam_0.x + cx_1 * _S43);
        s_2.Tv_2 = vec3<f32>(fy_1 * tu_1.y + cy_1 * _S44, fy_1 * tv_1.y + cy_1 * _S45, fy_1 * p_cam_0.y + cy_1 * _S43);
        var _S46 : vec3<f32> = vec3<f32>(_S44, _S45, _S43);
        s_2.Tw_2 = _S46;
        var _S47 : f32 = dot(vec3<f32>(9.0f, 9.0f, -1.0f), _S46 * _S46);
        var zr_0 : f32 = 3.0f * sqrt(_S44 * _S44 + _S45 * _S45);
        if(clip_0)
        {
            spans_0 = (s_2.Tw_2.z + zr_0) < near_2;
        }
        else
        {
            spans_0 = false;
        }
        if(spans_0)
        {
            return s_2;
        }
        if(_S42)
        {
            spans_0 = _S47 >= 0.0f;
        }
        else
        {
            spans_0 = false;
        }
        if(spans_0)
        {
            return s_2;
        }
        if(clip_0)
        {
            if(_S47 >= 0.0f)
            {
                spans_0 = true;
            }
            else
            {
                spans_0 = _S43 < near_2;
            }
        }
        else
        {
            spans_0 = false;
        }
        if(spans_0)
        {
            var _S48 : f32 = min(9.69629955291748047f, 2.0f * log(max(opacity_1 / 0.00784313771873713f, 1.00000000317107685e-30f)) + 0.00100000004749745f);
            var lo_3 : vec2<f32>;
            var hi_3 : vec2<f32>;
            if(!(_S48 > 0.0f))
            {
                spans_0 = true;
            }
            else
            {
                var _S49 : bool = clipped_bounds_0(p_cam_0, tu_1, tv_1, _S48, near_2, fx_1, fy_1, cx_1, cy_1, &(lo_3), &(hi_3));
                spans_0 = !_S49;
            }
            if(spans_0)
            {
                return s_2;
            }
            var _S50 : vec2<f32> = vec2<f32>(1.0f);
            var _S51 : vec2<f32> = max(lo_3 - _S50, _S39);
            lo_3 = _S51;
            var _S52 : vec2<f32> = min(hi_3 + _S50, size_0);
            hi_3 = _S52;
            var _S53 : vec2<f32> = vec2<f32>(0.5f);
            s_2.center_0 = _S53 * (_S51 + _S52);
            s_2.ext_0 = _S53 * (_S52 - _S51);
            s_2.invSigma2_0 = 2.0f;
            s_2.planar_0 = 2.0f;
        }
        else
        {
            var _S54 : vec3<f32> = vec3<f32>(reach_rho_0, reach_rho_0, -1.0f);
            var _S55 : f32 = dot(_S54, s_2.Tw_2 * s_2.Tw_2);
            var lo_4 : vec2<f32>;
            var hi_4 : vec2<f32>;
            if(_S55 < 0.0f)
            {
                var f_1 : vec3<f32> = _S54 / vec3<f32>(_S55);
                var c_0 : vec2<f32> = vec2<f32>(dot(f_1, s_2.Tu_2 * s_2.Tw_2), dot(f_1, s_2.Tv_2 * s_2.Tw_2));
                var e_0 : vec2<f32> = sqrt(max(c_0 * c_0 - vec2<f32>(dot(f_1, s_2.Tu_2 * s_2.Tu_2), dot(f_1, s_2.Tv_2 * s_2.Tv_2)), _S39));
                var lo_5 : vec2<f32> = c_0 - e_0;
                var hi_5 : vec2<f32> = c_0 + e_0;
                var center3_0 : vec2<f32> = support_center_0(s_2.Tu_2, s_2.Tv_2, s_2.Tw_2);
                var _S56 : vec2<f32> = vec2<f32>((reach_0 * 0.70710676908493042f));
                var flo_0 : vec2<f32> = center3_0 - _S56;
                var fhi_0 : vec2<f32> = center3_0 + _S56;
                if((fhi_0.x) >= 0.0f)
                {
                    spans_0 = (flo_0.x) <= (size_0.x);
                }
                else
                {
                    spans_0 = false;
                }
                if(spans_0)
                {
                    spans_0 = (fhi_0.y) >= 0.0f;
                }
                else
                {
                    spans_0 = false;
                }
                if(spans_0)
                {
                    spans_0 = (flo_0.y) <= (size_0.y);
                }
                else
                {
                    spans_0 = false;
                }
                if(spans_0)
                {
                    var _S57 : vec2<f32> = max(hi_5, fhi_0);
                    lo_4 = min(lo_5, flo_0);
                    hi_4 = _S57;
                }
                else
                {
                    lo_4 = lo_5;
                    hi_4 = hi_5;
                }
            }
            else
            {
                lo_4 = _S39;
                hi_4 = size_0;
            }
            var _S58 : vec2<f32> = vec2<f32>(0.5f);
            s_2.center_0 = _S58 * (lo_4 + hi_4);
            s_2.ext_0 = _S58 * (hi_4 - lo_4);
            s_2.invSigma2_0 = 2.0f;
            s_2.planar_0 = 1.0f;
        }
    }
    var depth_1 : f32;
    if(clip_0)
    {
        depth_1 = tile_depth_0(s_2.Tu_2, s_2.Tv_2, s_2.Tw_2, clamp(s_2.center_0, _S39, size_0), near_2);
    }
    else
    {
        depth_1 = _S43;
    }
    if((s_2.center_0.x + s_2.ext_0.x) < 0.0f)
    {
        clip_0 = true;
    }
    else
    {
        clip_0 = (s_2.center_0.x - s_2.ext_0.x) > (size_0.x);
    }
    if(clip_0)
    {
        clip_0 = true;
    }
    else
    {
        clip_0 = (s_2.center_0.y + s_2.ext_0.y) < 0.0f;
    }
    if(clip_0)
    {
        clip_0 = true;
    }
    else
    {
        clip_0 = (s_2.center_0.y - s_2.ext_0.y) > (size_0.y);
    }
    if(clip_0)
    {
        return s_2;
    }
    var mode_0 : i32 = i32(U_0.display_0.x);
    var color_1 : vec3<f32>;
    if(mode_0 == i32(1))
    {
        color_1 = turbo_0(ramp_0(_S43, U_0.range_0.x, U_0.range_0.y));
    }
    else
    {
        if(mode_0 == i32(2))
        {
            color_1 = vec3<f32>(1.0f);
        }
        else
        {
            if(mode_0 == i32(3))
            {
                color_1 = turbo_0(mu_t_2);
            }
            else
            {
                if(mode_0 == i32(4))
                {
                    color_1 = turbo_0(length(velocity_1) / max(U_0.range_0.z, 9.99999997475242708e-07f));
                }
                else
                {
                    if(mode_0 == i32(5))
                    {
                        color_1 = turbo_0(duration_1 / max(U_0.range_0.w, 9.99999997475242708e-07f));
                    }
                    else
                    {
                        if(mode_0 == i32(6))
                        {
                            if((dot(p_cam_0, tw_0)) < 0.0f)
                            {
                                color_1 = tw_0;
                            }
                            else
                            {
                                color_1 = (vec3<f32>(0) - tw_0);
                            }
                            var _S59 : vec3<f32> = vec3<f32>(0.5f);
                            color_1 = color_1 * _S59 + _S59;
                        }
                        else
                        {
                            if(mode_0 == i32(7))
                            {
                                color_1 = vec3<f32>(_S43, 0.0f, 0.0f);
                            }
                            else
                            {
                                var _S60 : bool = mode_0 == i32(10);
                                if(_S60)
                                {
                                    clip_0 = true;
                                }
                                else
                                {
                                    clip_0 = mode_0 == i32(11);
                                }
                                if(clip_0)
                                {
                                    var shade_0 : f32 = 0.34999999403953552f + 0.64999997615814209f * clamp(dot(sh_color_0(gid_1, normalize(mean_0 - U_0.camPos_0.xyz)), vec3<f32>(0.29899999499320984f, 0.58700001239776611f, 0.11400000005960464f)), 0.0f, 1.0f);
                                    if(_S60)
                                    {
                                        var half_support_0 : f32 = 3.03485417366027832f * duration_1 + radius_1;
                                        if((mu_t_2 - half_support_0) <= 0.0f)
                                        {
                                            spans_0 = (mu_t_2 + half_support_0) >= 1.0f;
                                        }
                                        else
                                        {
                                            spans_0 = false;
                                        }
                                        if(spans_0)
                                        {
                                            color_1 = vec3<f32>(0.41999998688697815f, 0.62000000476837158f, 0.86000001430511475f);
                                        }
                                        else
                                        {
                                            color_1 = vec3<f32>(0.94999998807907104f, 0.55000001192092896f, 0.25f);
                                        }
                                        color_1 = color_1 * vec3<f32>(shade_0);
                                    }
                                    else
                                    {
                                        if((U_0.inst_0.y) > u32(1))
                                        {
                                            clip_0 = ((levelbuf_0[gid_1] & (u32(65535)))) > u32(0);
                                        }
                                        else
                                        {
                                            clip_0 = false;
                                        }
                                        if(clip_0)
                                        {
                                            color_1 = turbo_0(f32((levelbuf_0[gid_1] & (u32(65535)))) / f32(U_0.inst_0.y - u32(1))) * vec3<f32>(shade_0);
                                        }
                                        else
                                        {
                                            color_1 = vec3<f32>(shade_0);
                                        }
                                    }
                                }
                                else
                                {
                                    color_1 = sh_color_0(gid_1, normalize(mean_0 - U_0.camPos_0.xyz));
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    s_2.ok_0 = true;
    s_2.depth_0 = depth_1;
    s_2.color_0 = color_1;
    s_2.opacity_0 = opacity_1;
    return s_2;
}

fn raster_path_0() -> bool
{
    return (U_0.sortp_0.w) > u32(0);
}

fn per_tile_0() -> bool
{
    var _S61 : bool;
    if((U_0.cull_0.w) > 0.5f)
    {
        _S61 = (U_0.display_0.w) <= 0.0f;
    }
    else
    {
        _S61 = false;
    }
    return _S61;
}

fn binned_0() -> bool
{
    var _S62 : bool;
    if(raster_path_0())
    {
        _S62 = true;
    }
    else
    {
        _S62 = per_tile_0();
    }
    return _S62;
}

fn tile_px_0() -> f32
{
    var _S63 : f32;
    if((U_0.inst_0.z) > u32(0))
    {
        _S63 = f32(U_0.inst_0.z);
    }
    else
    {
        _S63 = 16.0f;
    }
    return _S63;
}

fn tile_rect_0( box_0 : vec4<f32>,  size_1 : vec2<f32>) -> vec4<i32>
{
    var _S64 : vec2<f32> = box_0.xy;
    var _S65 : vec2<f32> = box_0.zw;
    var lo_6 : vec2<f32> = max(_S64 - _S65, vec2<f32>(0.0f));
    var hi_6 : vec2<f32> = min(_S64 + _S65, size_1);
    var tp_0 : f32;
    if(raster_path_0())
    {
        tp_0 = 16.0f;
    }
    else
    {
        tp_0 = tile_px_0();
    }
    var _S66 : vec2<i32> = vec2<i32>(floor(lo_6 / vec2<f32>(tp_0)));
    return vec4<i32>(_S66, max(vec2<i32>(ceil(hi_6 / vec2<f32>(tp_0))) - _S66, vec2<i32>(i32(0))));
}

@compute
@workgroup_size(256, 1, 1)
fn preprocess(@builtin(global_invocation_id) gidv_0 : vec3<u32>, @builtin(local_invocation_index) lid_0 : u32, @builtin(workgroup_id) wid_0 : vec3<u32>)
{
    var _S67 : bool = lid_0 == u32(0);
    if(_S67)
    {
        atomicStore(&(wgVisible_0), u32(0));
        atomicStore(&(wgPrims_0), u32(0));
    }
    workgroupBarrier();
    var _S68 : vec2<u32> = vec2<u32>(arrayLength(&instCount_0), 4);
    var gid_2 : u32 = gidv_0.x;
    if(gid_2 < (_S68.x))
    {
        var s_3 : Splat_0 = project_0(gid_2);
        var n_0 : u32;
        if(s_3.ok_0)
        {
            if(binned_0())
            {
                var r_0 : vec4<i32> = tile_rect_0(vec4<f32>(s_3.center_0, s_3.ext_0), U_0.viewport_0.xy);
                n_0 = u32(r_0.z * r_0.w);
            }
            else
            {
                n_0 = u32(1);
            }
        }
        else
        {
            n_0 = u32(0);
        }
        instCount_0[gid_2] = n_0;
        if(n_0 > u32(0))
        {
            var _S69 : u32 = gid_2 * u32(5);
            recOut_0[_S69] = vec4<f32>(s_3.Tu_2, s_3.opacity_0);
            recOut_0[_S69 + u32(1)] = vec4<f32>(s_3.Tv_2, s_3.invSigma2_0);
            recOut_0[_S69 + u32(2)] = vec4<f32>(s_3.Tw_2, s_3.planar_0);
            recOut_0[_S69 + u32(3)] = vec4<f32>(s_3.color_0, s_3.depth_0);
            recOut_0[_S69 + u32(4)] = vec4<f32>(s_3.center_0, s_3.ext_0);
            var _S70 : u32 = atomicAdd(&(wgVisible_0), n_0);
            var _S71 : u32 = atomicAdd(&(wgPrims_0), u32(1));
        }
    }
    workgroupBarrier();
    if(_S67)
    {
        var _S72 : u32 = wid_0.x;
        var _S73 : u32 = atomicLoad(&(wgVisible_0));
        blockVisible_0[_S72] = _S73;
        var _S74 : u32 = atomicLoad(&(wgPrims_0));
        blockPrims_0[_S72] = _S74;
    }
    return;
}

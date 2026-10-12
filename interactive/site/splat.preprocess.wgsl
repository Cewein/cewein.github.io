// GENERATED FILE -- do not edit.
//
// Entry point `preprocess` of render/splat.slang, compiled to WGSL by
// render/build_shaders.py (Slang 2026.12).  Change the Slang source, or the
// modules in src/slang it imports, and rerun that script.

@binding(3) @group(0) var<storage, read_write> keys_0 : array<u32>;

@binding(1) @group(0) var<storage, read> geom_0 : array<vec4<f32>>;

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
@binding(9) @group(0) var<storage, read> tradius_0 : array<f32>;

@binding(2) @group(0) var<storage, read> shbuf_0 : array<f32>;

@binding(4) @group(0) var<storage, read_write> recOut_0 : array<vec4<f32>>;

@binding(7) @group(0) var<storage, read_write> blockVisible_0 : array<u32>;

var<workgroup> wgVisible_0 : atomic<u32>;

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
    var x_0 : f32 = q_0.y;
    var y_0 : f32 = q_0.z;
    var z_0 : f32 = q_0.w;
    var _S1 : f32 = y_0 * y_0;
    var _S2 : f32 = z_0 * z_0;
    var _S3 : f32 = x_0 * y_0;
    var _S4 : f32 = w_0 * z_0;
    var _S5 : f32 = x_0 * z_0;
    var _S6 : f32 = w_0 * y_0;
    var _S7 : f32 = x_0 * x_0;
    var _S8 : f32 = y_0 * z_0;
    var _S9 : f32 = w_0 * x_0;
    return mat3x3<f32>(1.0f - 2.0f * (_S1 + _S2), 2.0f * (_S3 - _S4), 2.0f * (_S5 + _S6), 2.0f * (_S3 + _S4), 1.0f - 2.0f * (_S7 + _S2), 2.0f * (_S8 - _S9), 2.0f * (_S5 - _S6), 2.0f * (_S8 + _S9), 1.0f - 2.0f * (_S7 + _S1));
}

fn support_center_0( Tu_0 : vec3<f32>,  Tv_0 : vec3<f32>,  Tw_0 : vec3<f32>) -> vec2<f32>
{
    const _S10 : vec3<f32> = vec3<f32>(9.0f, 9.0f, -1.0f);
    var f_0 : vec3<f32> = _S10 / vec3<f32>(dot(_S10, Tw_0 * Tw_0));
    return vec2<f32>(dot(f_0, Tu_0 * Tw_0), dot(f_0, Tv_0 * Tw_0));
}

fn ramp_0( x_1 : f32,  lo_0 : f32,  hi_0 : f32) -> f32
{
    return (x_1 - lo_0) / max(hi_0 - lo_0, 9.99999997475242708e-07f);
}

fn turbo_0( v_0 : f32) -> vec3<f32>
{
    var x_2 : f32 = clamp(v_0, 0.0f, 1.0f);
    var _S11 : f32 = x_2 * x_2;
    var _S12 : f32 = _S11 * x_2;
    var v4_0 : vec4<f32> = vec4<f32>(1.0f, x_2, _S11, _S12);
    var v2_0 : vec2<f32> = vec2<f32>(_S11, _S12) * vec2<f32>(_S11);
    return clamp(vec3<f32>(dot(v4_0, vec4<f32>(0.13572138547897339f, 4.61539268493652344f, -42.6603240966796875f, 132.1310882568359375f)) + dot(v2_0, vec2<f32>(-152.9423980712890625f, 59.28638076782226562f)), dot(v4_0, vec4<f32>(0.09140261262655258f, 2.19418835639953613f, 4.84296655654907227f, -14.18503379821777344f)) + dot(v2_0, vec2<f32>(4.2772984504699707f, 2.82956600189208984f)), dot(v4_0, vec4<f32>(0.10667330026626587f, 12.64194583892822266f, -60.5820465087890625f, 110.36277008056640625f)) + dot(v2_0, vec2<f32>(-89.903106689453125f, 27.34824943542480469f))), vec3<f32>(0.0f), vec3<f32>(1.0f));
}

fn eval_sh_0( degree_0 : i32,  dir_0 : vec3<f32>,  sh_0 : array<vec3<f32>, i32(16)>) -> vec3<f32>
{
    var result_0 : vec3<f32> = vec3<f32>(0.282094806432724f) * sh_0[i32(0)];
    var result_1 : vec3<f32>;
    if(degree_0 > i32(0))
    {
        var x_3 : f32 = dir_0.x;
        var y_1 : f32 = dir_0.y;
        var z_1 : f32 = dir_0.z;
        var result_2 : vec3<f32> = result_0 - vec3<f32>((0.48860251903533936f * y_1)) * sh_0[i32(1)] + vec3<f32>((0.48860251903533936f * z_1)) * sh_0[i32(2)] - vec3<f32>((0.48860251903533936f * x_3)) * sh_0[i32(3)];
        if(degree_0 > i32(1))
        {
            var xx_0 : f32 = x_3 * x_3;
            var yy_0 : f32 = y_1 * y_1;
            var zz_0 : f32 = z_1 * z_1;
            var xy_0 : f32 = x_3 * y_1;
            var _S13 : f32 = 2.0f * zz_0;
            var _S14 : f32 = xx_0 - yy_0;
            var result_3 : vec3<f32> = result_2 + vec3<f32>((1.09254848957061768f * xy_0)) * sh_0[i32(4)] + vec3<f32>((-1.09254848957061768f * (y_1 * z_1))) * sh_0[i32(5)] + vec3<f32>((0.31539157032966614f * (_S13 - xx_0 - yy_0))) * sh_0[i32(6)] + vec3<f32>((-1.09254848957061768f * (x_3 * z_1))) * sh_0[i32(7)] + vec3<f32>((0.54627424478530884f * _S14)) * sh_0[i32(8)];
            if(degree_0 > i32(2))
            {
                var _S15 : f32 = 3.0f * xx_0;
                var _S16 : f32 = 4.0f * zz_0 - xx_0 - yy_0;
                var _S17 : f32 = 3.0f * yy_0;
                result_1 = result_3 + vec3<f32>((-0.59004360437393188f * y_1 * (_S15 - yy_0))) * sh_0[i32(9)] + vec3<f32>((2.89061141014099121f * xy_0 * z_1)) * sh_0[i32(10)] + vec3<f32>((-0.4570457935333252f * y_1 * _S16)) * sh_0[i32(11)] + vec3<f32>((0.37317633628845215f * z_1 * (_S13 - _S15 - _S17))) * sh_0[i32(12)] + vec3<f32>((-0.4570457935333252f * x_3 * _S16)) * sh_0[i32(13)] + vec3<f32>((1.44530570507049561f * z_1 * _S14)) * sh_0[i32(14)] + vec3<f32>((-0.59004360437393188f * x_3 * (xx_0 - _S17))) * sh_0[i32(15)];
            }
            else
            {
                result_1 = result_3;
            }
        }
        else
        {
            result_1 = result_2;
        }
    }
    else
    {
        result_1 = result_0;
    }
    return max(result_1 + vec3<f32>(0.5f), vec3<f32>(0.0f));
}

fn sh_color_0( gid_0 : u32,  dir_1 : vec3<f32>) -> vec3<f32>
{
    var degree_1 : i32 = i32(U_0.params_0.y);
    var _S18 : u32 = u32(U_0.params_0.w);
    var _S19 : i32 = degree_1 + i32(1);
    var _S20 : u32 = u32(_S19 * _S19);
    var _S21 : vec3<f32> = vec3<f32>(0.0f);
    var sh_1 : array<vec3<f32>, i32(16)>;
    sh_1[i32(0)] = _S21;
    sh_1[i32(1)] = _S21;
    sh_1[i32(2)] = _S21;
    sh_1[i32(3)] = _S21;
    sh_1[i32(4)] = _S21;
    sh_1[i32(5)] = _S21;
    sh_1[i32(6)] = _S21;
    sh_1[i32(7)] = _S21;
    sh_1[i32(8)] = _S21;
    sh_1[i32(9)] = _S21;
    sh_1[i32(10)] = _S21;
    sh_1[i32(11)] = _S21;
    sh_1[i32(12)] = _S21;
    sh_1[i32(13)] = _S21;
    sh_1[i32(14)] = _S21;
    sh_1[i32(15)] = _S21;
    if(u32(0) < _S20)
    {
        var at_0 : u32 = gid_0 * _S18 * u32(3);
        sh_1[u32(0)] = vec3<f32>(shbuf_0[at_0], shbuf_0[at_0 + u32(1)], shbuf_0[at_0 + u32(2)]);
    }
    if(u32(1) < _S20)
    {
        var at_1 : u32 = (gid_0 * _S18 + u32(1)) * u32(3);
        sh_1[u32(1)] = vec3<f32>(shbuf_0[at_1], shbuf_0[at_1 + u32(1)], shbuf_0[at_1 + u32(2)]);
    }
    if(u32(2) < _S20)
    {
        var at_2 : u32 = (gid_0 * _S18 + u32(2)) * u32(3);
        sh_1[u32(2)] = vec3<f32>(shbuf_0[at_2], shbuf_0[at_2 + u32(1)], shbuf_0[at_2 + u32(2)]);
    }
    if(u32(3) < _S20)
    {
        var at_3 : u32 = (gid_0 * _S18 + u32(3)) * u32(3);
        sh_1[u32(3)] = vec3<f32>(shbuf_0[at_3], shbuf_0[at_3 + u32(1)], shbuf_0[at_3 + u32(2)]);
    }
    if(u32(4) < _S20)
    {
        var at_4 : u32 = (gid_0 * _S18 + u32(4)) * u32(3);
        sh_1[u32(4)] = vec3<f32>(shbuf_0[at_4], shbuf_0[at_4 + u32(1)], shbuf_0[at_4 + u32(2)]);
    }
    if(u32(5) < _S20)
    {
        var at_5 : u32 = (gid_0 * _S18 + u32(5)) * u32(3);
        sh_1[u32(5)] = vec3<f32>(shbuf_0[at_5], shbuf_0[at_5 + u32(1)], shbuf_0[at_5 + u32(2)]);
    }
    if(u32(6) < _S20)
    {
        var at_6 : u32 = (gid_0 * _S18 + u32(6)) * u32(3);
        sh_1[u32(6)] = vec3<f32>(shbuf_0[at_6], shbuf_0[at_6 + u32(1)], shbuf_0[at_6 + u32(2)]);
    }
    if(u32(7) < _S20)
    {
        var at_7 : u32 = (gid_0 * _S18 + u32(7)) * u32(3);
        sh_1[u32(7)] = vec3<f32>(shbuf_0[at_7], shbuf_0[at_7 + u32(1)], shbuf_0[at_7 + u32(2)]);
    }
    if(u32(8) < _S20)
    {
        var at_8 : u32 = (gid_0 * _S18 + u32(8)) * u32(3);
        sh_1[u32(8)] = vec3<f32>(shbuf_0[at_8], shbuf_0[at_8 + u32(1)], shbuf_0[at_8 + u32(2)]);
    }
    if(u32(9) < _S20)
    {
        var at_9 : u32 = (gid_0 * _S18 + u32(9)) * u32(3);
        sh_1[u32(9)] = vec3<f32>(shbuf_0[at_9], shbuf_0[at_9 + u32(1)], shbuf_0[at_9 + u32(2)]);
    }
    if(u32(10) < _S20)
    {
        var at_10 : u32 = (gid_0 * _S18 + u32(10)) * u32(3);
        sh_1[u32(10)] = vec3<f32>(shbuf_0[at_10], shbuf_0[at_10 + u32(1)], shbuf_0[at_10 + u32(2)]);
    }
    if(u32(11) < _S20)
    {
        var at_11 : u32 = (gid_0 * _S18 + u32(11)) * u32(3);
        sh_1[u32(11)] = vec3<f32>(shbuf_0[at_11], shbuf_0[at_11 + u32(1)], shbuf_0[at_11 + u32(2)]);
    }
    if(u32(12) < _S20)
    {
        var at_12 : u32 = (gid_0 * _S18 + u32(12)) * u32(3);
        sh_1[u32(12)] = vec3<f32>(shbuf_0[at_12], shbuf_0[at_12 + u32(1)], shbuf_0[at_12 + u32(2)]);
    }
    if(u32(13) < _S20)
    {
        var at_13 : u32 = (gid_0 * _S18 + u32(13)) * u32(3);
        sh_1[u32(13)] = vec3<f32>(shbuf_0[at_13], shbuf_0[at_13 + u32(1)], shbuf_0[at_13 + u32(2)]);
    }
    if(u32(14) < _S20)
    {
        var at_14 : u32 = (gid_0 * _S18 + u32(14)) * u32(3);
        sh_1[u32(14)] = vec3<f32>(shbuf_0[at_14], shbuf_0[at_14 + u32(1)], shbuf_0[at_14 + u32(2)]);
    }
    if(u32(15) < _S20)
    {
        var at_15 : u32 = (gid_0 * _S18 + u32(15)) * u32(3);
        sh_1[u32(15)] = vec3<f32>(shbuf_0[at_15], shbuf_0[at_15 + u32(1)], shbuf_0[at_15 + u32(2)]);
    }
    return eval_sh_0(degree_1, dir_1, sh_1);
}

struct Splat_0
{
     ok_0 : bool,
     depth_0 : f32,
     Tu_1 : vec3<f32>,
     Tv_1 : vec3<f32>,
     Tw_1 : vec3<f32>,
     center_0 : vec2<f32>,
     ext_0 : vec2<f32>,
     invSigma2_0 : f32,
     planar_0 : f32,
     color_0 : vec3<f32>,
     opacity_0 : f32,
};

fn project_0( gid_1 : u32) -> Splat_0
{
    var s_0 : Splat_0;
    s_0.ok_0 = false;
    s_0.depth_0 = 0.0f;
    var _S22 : vec3<f32> = vec3<f32>(0.0f);
    s_0.Tu_1 = _S22;
    s_0.Tv_1 = _S22;
    s_0.Tw_1 = _S22;
    var _S23 : vec2<f32> = vec2<f32>(0.0f);
    s_0.center_0 = _S23;
    s_0.ext_0 = _S23;
    s_0.invSigma2_0 = 0.0f;
    s_0.planar_0 = 0.0f;
    s_0.color_0 = _S22;
    s_0.opacity_0 = 0.0f;
    var _S24 : u32 = gid_1 * u32(4);
    var g0_0 : vec4<f32> = geom_0[_S24];
    var g1_0 : vec4<f32> = geom_0[_S24 + u32(1)];
    var g2_0 : vec4<f32> = geom_0[_S24 + u32(2)];
    var g3_0 : vec4<f32> = geom_0[_S24 + u32(3)];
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
        return s_0;
    }
    var mean_0 : vec3<f32> = position_at_0(t_2, g0_0.xyz, mu_t_2, velocity_1);
    var scale_0 : vec2<f32> = g2_0.xy * vec2<f32>(U_0.display_0.y);
    var quat_0 : vec4<f32> = vec4<f32>(g2_0.w, g3_0.xyz);
    var opacity_1 : f32 = min(g3_0.w * U_0.display_0.z, 1.0f) * sigma_t_0;
    if(opacity_1 < 0.00392156885936856f)
    {
        return s_0;
    }
    var W_0 : mat3x3<f32> = mat3x3<f32>(U_0.vr0_0.xyz, U_0.vr1_0.xyz, U_0.vr2_0.xyz);
    var p_cam_0 : vec3<f32> = (((mean_0) * (W_0))) + vec3<f32>(U_0.vr0_0.w, U_0.vr1_0.w, U_0.vr2_0.w);
    var _S25 : f32 = p_cam_0.z;
    if(_S25 < (U_0.cull_0.y))
    {
        return s_0;
    }
    var fx_0 : f32 = U_0.focal_0.x;
    var fy_0 : f32 = U_0.focal_0.y;
    var cx_0 : f32 = U_0.focal_0.z;
    var cy_0 : f32 = U_0.focal_0.w;
    var size_0 : vec2<f32> = U_0.viewport_0.xy;
    var R_0 : mat3x3<f32> = (((quat_to_rotmat_0(normalize(quat_0))) * (W_0)));
    var tu_0 : vec3<f32> = vec3<f32>(R_0[i32(0)][i32(0)], R_0[i32(1)][i32(0)], R_0[i32(2)][i32(0)]) * vec3<f32>(scale_0.x);
    var tv_0 : vec3<f32> = vec3<f32>(R_0[i32(0)][i32(1)], R_0[i32(1)][i32(1)], R_0[i32(2)][i32(1)]) * vec3<f32>(scale_0.y);
    var tw_0 : vec3<f32> = vec3<f32>(R_0[i32(0)][i32(2)], R_0[i32(1)][i32(2)], R_0[i32(2)][i32(2)]);
    var reach_rho_0 : f32 = 2.0f * log(opacity_1 / 0.00392156885936856f);
    var reach_0 : f32 = sqrt(reach_rho_0);
    var pointRadius_0 : f32 = U_0.display_0.w;
    var _S26 : bool;
    if(pointRadius_0 > 0.0f)
    {
        s_0.center_0 = vec2<f32>(fx_0 * p_cam_0.x, fy_0 * p_cam_0.y) / vec2<f32>(_S25) + vec2<f32>(cx_0, cy_0);
        s_0.ext_0 = vec2<f32>((pointRadius_0 * reach_0 / 3.0f));
        s_0.invSigma2_0 = 9.0f / (pointRadius_0 * pointRadius_0);
        s_0.planar_0 = 0.0f;
    }
    else
    {
        var _S27 : f32 = tu_0.z;
        var _S28 : f32 = tv_0.z;
        s_0.Tu_1 = vec3<f32>(fx_0 * tu_0.x + cx_0 * _S27, fx_0 * tv_0.x + cx_0 * _S28, fx_0 * p_cam_0.x + cx_0 * _S25);
        s_0.Tv_1 = vec3<f32>(fy_0 * tu_0.y + cy_0 * _S27, fy_0 * tv_0.y + cy_0 * _S28, fy_0 * p_cam_0.y + cy_0 * _S25);
        var _S29 : vec3<f32> = vec3<f32>(_S27, _S28, _S25);
        s_0.Tw_1 = _S29;
        if((dot(vec3<f32>(9.0f, 9.0f, -1.0f), _S29 * _S29)) >= 0.0f)
        {
            return s_0;
        }
        var _S30 : vec3<f32> = vec3<f32>(reach_rho_0, reach_rho_0, -1.0f);
        var _S31 : f32 = dot(_S30, s_0.Tw_1 * s_0.Tw_1);
        var lo_1 : vec2<f32>;
        var hi_1 : vec2<f32>;
        if(_S31 < 0.0f)
        {
            var f_1 : vec3<f32> = _S30 / vec3<f32>(_S31);
            var c_0 : vec2<f32> = vec2<f32>(dot(f_1, s_0.Tu_1 * s_0.Tw_1), dot(f_1, s_0.Tv_1 * s_0.Tw_1));
            var e_0 : vec2<f32> = sqrt(max(c_0 * c_0 - vec2<f32>(dot(f_1, s_0.Tu_1 * s_0.Tu_1), dot(f_1, s_0.Tv_1 * s_0.Tv_1)), _S23));
            var lo_2 : vec2<f32> = c_0 - e_0;
            var hi_2 : vec2<f32> = c_0 + e_0;
            var center3_0 : vec2<f32> = support_center_0(s_0.Tu_1, s_0.Tv_1, s_0.Tw_1);
            var _S32 : vec2<f32> = vec2<f32>((reach_0 * 0.70710676908493042f));
            var flo_0 : vec2<f32> = center3_0 - _S32;
            var fhi_0 : vec2<f32> = center3_0 + _S32;
            if((fhi_0.x) >= 0.0f)
            {
                _S26 = (flo_0.x) <= (size_0.x);
            }
            else
            {
                _S26 = false;
            }
            if(_S26)
            {
                _S26 = (fhi_0.y) >= 0.0f;
            }
            else
            {
                _S26 = false;
            }
            if(_S26)
            {
                _S26 = (flo_0.y) <= (size_0.y);
            }
            else
            {
                _S26 = false;
            }
            if(_S26)
            {
                var _S33 : vec2<f32> = max(hi_2, fhi_0);
                lo_1 = min(lo_2, flo_0);
                hi_1 = _S33;
            }
            else
            {
                lo_1 = lo_2;
                hi_1 = hi_2;
            }
        }
        else
        {
            lo_1 = _S23;
            hi_1 = size_0;
        }
        var _S34 : vec2<f32> = vec2<f32>(0.5f);
        s_0.center_0 = _S34 * (lo_1 + hi_1);
        s_0.ext_0 = _S34 * (hi_1 - lo_1);
        s_0.invSigma2_0 = 2.0f;
        s_0.planar_0 = 1.0f;
    }
    if((s_0.center_0.x + s_0.ext_0.x) < 0.0f)
    {
        _S26 = true;
    }
    else
    {
        _S26 = (s_0.center_0.x - s_0.ext_0.x) > (size_0.x);
    }
    if(_S26)
    {
        _S26 = true;
    }
    else
    {
        _S26 = (s_0.center_0.y + s_0.ext_0.y) < 0.0f;
    }
    if(_S26)
    {
        _S26 = true;
    }
    else
    {
        _S26 = (s_0.center_0.y - s_0.ext_0.y) > (size_0.y);
    }
    if(_S26)
    {
        return s_0;
    }
    var mode_0 : i32 = i32(U_0.display_0.x);
    var color_1 : vec3<f32>;
    if(mode_0 == i32(1))
    {
        color_1 = turbo_0(ramp_0(_S25, U_0.range_0.x, U_0.range_0.y));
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
                            var _S35 : vec3<f32> = vec3<f32>(0.5f);
                            color_1 = color_1 * _S35 + _S35;
                        }
                        else
                        {
                            if(mode_0 == i32(7))
                            {
                                color_1 = vec3<f32>(_S25, 0.0f, 0.0f);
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
    s_0.ok_0 = true;
    s_0.depth_0 = _S25;
    s_0.color_0 = color_1;
    s_0.opacity_0 = opacity_1;
    return s_0;
}

@compute
@workgroup_size(256, 1, 1)
fn preprocess(@builtin(global_invocation_id) gidv_0 : vec3<u32>, @builtin(local_invocation_index) lid_0 : u32, @builtin(workgroup_id) wid_0 : vec3<u32>)
{
    var _S36 : bool = lid_0 == u32(0);
    if(_S36)
    {
        atomicStore(&(wgVisible_0), u32(0));
    }
    workgroupBarrier();
    var _S37 : vec2<u32> = vec2<u32>(arrayLength(&keys_0), 4);
    var gid_2 : u32 = gidv_0.x;
    if(gid_2 < (_S37.x))
    {
        var s_1 : Splat_0 = project_0(gid_2);
        if(s_1.ok_0)
        {
            keys_0[gid_2] = ((bitcast<u32>((s_1.depth_0))) >> (u32(8)));
            var _S38 : u32 = gid_2 * u32(5);
            recOut_0[_S38] = vec4<f32>(s_1.Tu_1, s_1.opacity_0);
            recOut_0[_S38 + u32(1)] = vec4<f32>(s_1.Tv_1, s_1.invSigma2_0);
            recOut_0[_S38 + u32(2)] = vec4<f32>(s_1.Tw_1, s_1.planar_0);
            recOut_0[_S38 + u32(3)] = vec4<f32>(s_1.color_0, 0.0f);
            recOut_0[_S38 + u32(4)] = vec4<f32>(s_1.center_0, s_1.ext_0);
            var _S39 : u32 = atomicAdd(&(wgVisible_0), u32(1));
        }
        else
        {
            keys_0[gid_2] = u32(4294967295);
        }
    }
    workgroupBarrier();
    if(_S36)
    {
        var _S40 : u32 = atomicLoad(&(wgVisible_0));
        blockVisible_0[wid_0.x] = _S40;
    }
    return;
}

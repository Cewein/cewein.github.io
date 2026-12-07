// GENERATED FILE -- do not edit.
//
// Entry point `instances` of render/splat.slang, compiled to WGSL by
// render/build_shaders.py (Slang 2026.12).  Change the Slang source, or the
// modules in src/slang it imports, and rerun that script.

@binding(3) @group(0) var<storage, read_write> instCount_0 : array<u32>;

@binding(7) @group(0) var<storage, read_write> blockVisible_0 : array<u32>;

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
@binding(5) @group(0) var<storage, read> rec_0 : array<vec4<f32>>;

@binding(12) @group(0) var<storage, read_write> keysOut_0 : array<u32>;

@binding(13) @group(0) var<storage, read_write> valsOut_0 : array<u32>;

@binding(14) @group(0) var<storage, read_write> instRefOut_0 : array<vec2<u32>>;

fn rsqrt_0( x_0 : f32) -> f32
{
    return 1.0f / sqrt(x_0);
}

var<workgroup> wgScan_0 : array<u32, i32(256)>;

fn raster_path_0() -> bool
{
    return (U_0.sortp_0.w) > u32(0);
}

fn per_tile_0() -> bool
{
    var _S1 : bool;
    if((U_0.cull_0.w) > 0.5f)
    {
        _S1 = (U_0.display_0.w) <= 0.0f;
    }
    else
    {
        _S1 = false;
    }
    return _S1;
}

fn binned_0() -> bool
{
    var _S2 : bool;
    if(raster_path_0())
    {
        _S2 = true;
    }
    else
    {
        _S2 = per_tile_0();
    }
    return _S2;
}

fn tile_px_0() -> f32
{
    var _S3 : f32;
    if((U_0.inst_0.z) > u32(0))
    {
        _S3 = f32(U_0.inst_0.z);
    }
    else
    {
        _S3 = 16.0f;
    }
    return _S3;
}

fn tile_rect_0( box_0 : vec4<f32>,  size_0 : vec2<f32>) -> vec4<i32>
{
    var _S4 : vec2<f32> = box_0.xy;
    var _S5 : vec2<f32> = box_0.zw;
    var lo_0 : vec2<f32> = max(_S4 - _S5, vec2<f32>(0.0f));
    var hi_0 : vec2<f32> = min(_S4 + _S5, size_0);
    var tp_0 : f32;
    if(raster_path_0())
    {
        tp_0 = 16.0f;
    }
    else
    {
        tp_0 = tile_px_0();
    }
    var _S6 : vec2<i32> = vec2<i32>(floor(lo_0 / vec2<f32>(tp_0)));
    return vec4<i32>(_S6, max(vec2<i32>(ceil(hi_0 / vec2<f32>(tp_0))) - _S6, vec2<i32>(i32(0))));
}

fn tile_depth_0( Tu_0 : vec3<f32>,  Tv_0 : vec3<f32>,  Tw_0 : vec3<f32>,  pix_0 : vec2<f32>,  near_0 : f32) -> f32
{
    var _S7 : f32 = Tw_0.x;
    var _S8 : f32 = Tw_0.y;
    var sz_0 : f32 = 3.0f * sqrt(_S7 * _S7 + _S8 * _S8);
    var _S9 : f32 = Tw_0.z;
    var _S10 : f32 = max(near_0, _S9 - sz_0);
    var zhi_0 : f32 = _S9 + sz_0;
    var hp_0 : vec3<f32> = cross(vec3<f32>(pix_0.x) * Tw_0 - Tu_0, vec3<f32>(pix_0.y) * Tw_0 - Tv_0);
    var _S11 : f32 = hp_0.z;
    if(!(_S11 != 0.0f))
    {
        return zhi_0;
    }
    if(!((dot(Tw_0, hp_0) / _S11) > 0.0f))
    {
        return zhi_0;
    }
    var s_0 : vec2<f32> = hp_0.xy / vec2<f32>(_S11);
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
    return clamp(s_1.x * _S7 + s_1.y * _S8 + _S9, _S10, zhi_0);
}

fn tile_key_0( tile_0 : u32,  z_0 : f32) -> u32
{
    var bits_0 : u32 = U_0.sortp_0.w;
    var u_0 : u32 = (bitcast<u32>((max(z_0, 0.0f))));
    var code_0 : u32;
    if(u_0 > (U_0.sortp_0.y))
    {
        code_0 = ((u_0 - U_0.sortp_0.y) >> ((U_0.sortp_0.z)));
    }
    else
    {
        code_0 = u32(0);
    }
    return (((tile_0 << (bits_0))) | ((min(code_0, ((u32(1) << (bits_0))) - u32(1)))));
}

@compute
@workgroup_size(256, 1, 1)
fn instances(@builtin(global_invocation_id) gidv_0 : vec3<u32>, @builtin(local_invocation_index) lid_0 : u32, @builtin(workgroup_id) wid_0 : vec3<u32>)
{
    var v_0 : u32;
    var _S12 : vec2<u32> = vec2<u32>(arrayLength(&instCount_0), 4);
    var gid_0 : u32 = gidv_0.x;
    var n_0 : u32;
    if(gid_0 < (_S12.x))
    {
        n_0 = instCount_0[gid_0];
    }
    else
    {
        n_0 = u32(0);
    }
    wgScan_0[lid_0] = n_0;
    workgroupBarrier();
    var off_0 : u32 = u32(1);
    for(;;)
    {
        if(off_0 < u32(256))
        {
        }
        else
        {
            break;
        }
        if(lid_0 >= off_0)
        {
            v_0 = wgScan_0[lid_0 - off_0];
        }
        else
        {
            v_0 = u32(0);
        }
        workgroupBarrier();
        wgScan_0[lid_0] = wgScan_0[lid_0] + v_0;
        workgroupBarrier();
        off_0 = (off_0 << (u32(1)));
    }
    if(n_0 == u32(0))
    {
        return;
    }
    var slot_0 : u32 = blockVisible_0[wid_0.x] + wgScan_0[lid_0] - n_0;
    var cap_0 : u32 = U_0.inst_0.x;
    var _S13 : u32 = gid_0 * u32(5);
    var r3_0 : vec4<f32> = rec_0[_S13 + u32(3)];
    if(!binned_0())
    {
        if(slot_0 < cap_0)
        {
            keysOut_0[slot_0] = ((bitcast<u32>((r3_0.w))) >> (u32(8)));
            valsOut_0[slot_0] = slot_0;
            instRefOut_0[slot_0] = vec2<u32>(gid_0, u32(4294967295));
        }
        return;
    }
    var _S14 : vec3<f32> = rec_0[_S13].xyz;
    var _S15 : vec3<f32> = rec_0[_S13 + u32(1)].xyz;
    var _S16 : vec3<f32> = rec_0[_S13 + u32(2)].xyz;
    var _S17 : vec4<i32> = tile_rect_0(rec_0[_S13 + u32(4)], U_0.viewport_0.xy);
    var _S18 : f32 = U_0.cull_0.y;
    v_0 = u32(0);
    for(;;)
    {
        if(v_0 < n_0)
        {
        }
        else
        {
            break;
        }
        var s_2 : u32 = slot_0 + v_0;
        if(s_2 >= cap_0)
        {
            break;
        }
        var _S19 : i32 = _S17.x;
        var _S20 : u32 = u32(_S17.z);
        var _S21 : u32 = v_0 % _S20;
        var tx_0 : i32 = _S19 + i32(_S21);
        var _S22 : i32 = _S17.y;
        var _S23 : u32 = v_0 / _S20;
        var ty_0 : i32 = _S22 + i32(_S23);
        var _S24 : bool = raster_path_0();
        var tp_1 : f32;
        if(_S24)
        {
            tp_1 = 16.0f;
        }
        else
        {
            tp_1 = tile_px_0();
        }
        var z_1 : f32;
        if(per_tile_0())
        {
            z_1 = tile_depth_0(_S14, _S15, _S16, (vec2<f32>(f32(tx_0), f32(ty_0)) + vec2<f32>(0.5f)) * vec2<f32>(tp_1), _S18);
        }
        else
        {
            z_1 = r3_0.w;
        }
        if(_S24)
        {
            off_0 = tile_key_0(u32(ty_0) * U_0.sortp_0.x + u32(tx_0), z_1);
        }
        else
        {
            off_0 = ((bitcast<u32>((z_1))) >> (u32(8)));
        }
        keysOut_0[s_2] = off_0;
        valsOut_0[s_2] = s_2;
        instRefOut_0[s_2] = vec2<u32>(gid_0, (u32(tx_0) | (((u32(ty_0) << (u32(16)))))));
        v_0 = v_0 + u32(1);
    }
    return;
}

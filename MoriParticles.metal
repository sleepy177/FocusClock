#include <metal_stdlib>
using namespace metal;

struct Particle {
    float4 position;
    float4 seed;
};
struct Uniforms {
    float time;
    float intensity;
    float action;
    float chat;
    float energy;
    float aspect;
    float expansion;
    float anchorX;
    float anchorY;
    float padding;
};
struct VertexOut {
    float4 position [[position]];
    float2 uv;
    float4 color;
    float size;
    float eye;
};

vertex VertexOut moriParticleVertex(
    uint vertexID [[vertex_id]],
    uint instanceID [[instance_id]],
    const device Particle *particles [[buffer(0)]],
    constant Uniforms &u [[buffer(1)]]
) {
    Particle p = particles[instanceID];
    float t = u.time;
    float3 base = p.position.xyz;
    float phase = p.seed.x;
    float breathe = sin(t * (u.energy == 0 ? 0.42 : 0.72) + phase * 0.08);
    float flow = sin(t * 0.83 + phase) * 0.025 + cos(t * 0.37 + phase * 1.7) * 0.018;
    float thinking = u.chat == 1 ? 1.0 : 0.0;
    float responding = u.chat == 2 ? 1.0 : 0.0;
    float resting = u.action == 1.0 || u.energy == 0.0 ? 1.0 : 0.0;
    float observing = u.action == 2.0 || u.action == 8.0 ? 1.0 : 0.0;
    float stretching = u.action == 3.0 ? 1.0 : 0.0;
    float touched = u.action == 4.0 ? 1.0 : 0.0;
    float capeAdjust = u.action == 7.0 ? 1.0 : 0.0;
    float active = u.energy == 2.0 ? 1.0 : 0.0;
    float3 pos = base;
    pos += normalize(base + float3(0.001)) * (breathe * 0.025 * u.intensity);
    pos += float3(sin(t * 0.61 + phase) * flow, cos(t * 0.49 + phase * 0.7) * flow, sin(t * 0.73 + phase * 1.3) * flow);
    pos += float3(sin(t * 1.3 + phase * 2.0), cos(t * 1.1 + phase * 1.4), 0) * (observing * 0.012 + touched * 0.035);
    pos += float3(0, abs(sin(t * 1.1 + phase)) * stretching * 0.055, sin(t * 1.7 + phase) * capeAdjust * 0.04);
    float swirl = thinking * (0.055 + 0.035 * sin(t * 1.8 + phase));
    float angle = t * (0.42 + thinking * 1.8 + responding * 0.8) + phase;
    pos.xy += float2(cos(angle), sin(angle)) * swirl * (1.0 - abs(base.y) * 0.25);
    float outward = responding * (0.035 + 0.02 * sin(t * 2.1 + phase)) + active * 0.018 * sin(t + phase);
    pos += normalize(base + float3(0.001)) * outward;
    pos *= 1.0 - resting * 0.035;
    if (p.position.w > 0.5) {
        // Eye particles stay face-locked and breathe only subtly.
        float blink = pow(max(0.0, sin(t * 0.78 + 1.35)), 28.0);
        float eyeY = 0.18 + (base.y - 0.18) * (1.0 - blink * 0.94);
        pos = float3(base.x, eyeY + sin(t * 1.2) * 0.003 * u.intensity, base.z);
    }
    float3 camera = float3(0, 0, 3.4);
    float depth = max(1.2, camera.z - pos.z);
    float2 projected = pos.xy * (2.0 / depth);
    projected.x /= max(0.5, u.aspect);
    float spread = mix(1.05, 4.4, clamp(u.expansion, 0.0, 1.0));
    if (p.position.w > 0.5) spread = mix(1.05, 0.92, clamp(u.expansion, 0.0, 1.0));
    float2 anchor = float2(u.anchorX * 2.0 - 1.0, 1.0 - u.anchorY * 2.0);
    projected = anchor + projected * spread;
    float2 corners[6] = {float2(-1,-1), float2(1,-1), float2(-1,1), float2(-1,1), float2(1,-1), float2(1,1)};
    float2 corner = corners[vertexID];
    float size = p.position.w > 0.5 ? 0.024 : (0.010 + 0.003 * (0.5 + 0.5 * sin(t * 1.4 + phase)));
    size *= (1.0 + active * 0.25 + thinking * 0.18);
    float2 clip = projected + corner * size * float2(1.0, 1.0) * mix(0.58, 1.0, clamp(u.expansion, 0.0, 1.0));
    VertexOut out;
    out.position = float4(clip, 0.0, 1.0);
    out.uv = corner;
    out.eye = p.position.w;
    float depthGlow = clamp((pos.z + 0.9) / 1.8, 0.25, 1.0);
    out.color = p.position.w > 0.5 ? float4(0.035, 0.075, 0.085, 1.0) : float4(0.36, 0.73 + 0.05 * sin(phase), 0.70, 0.78 * depthGlow);
    out.size = size;
    return out;
}

fragment float4 moriParticleFragment(VertexOut in [[stage_in]]) {
    float r = length(in.uv);
    float alpha = 1.0 - smoothstep(0.55, 1.0, r);
    alpha *= in.color.a;
    if (in.eye > 0.5) {
        alpha = 1.0 - smoothstep(0.65, 1.0, r);
        return float4(in.color.rgb, alpha);
    }
    float glow = exp(-r * r * 3.5) * 0.22;
    return float4(in.color.rgb + glow * float3(0.18, 0.22, 0.20), alpha);
}

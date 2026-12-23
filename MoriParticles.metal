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
    float baseScale;
    float targetX;
    float targetY;
    float viewportScale;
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
    float kind = p.seed.y;
    bool isEye = p.position.w > 0.5 && p.position.w < 1.5;
    bool isAccent = p.position.w > 1.5;

    float breathe = sin(t * (u.energy == 0 ? 0.42 : 0.72) + phase * 0.08);
    float flow = (sin(t * 0.83 + phase) * 0.052 + cos(t * 0.37 + phase * 1.7) * 0.034) * u.intensity;
    float thinking = u.chat == 1 ? 1.0 : 0.0;
    float responding = u.chat == 2 ? 1.0 : 0.0;
    float resting = u.action == 1.0 || u.energy == 0.0 ? 1.0 : 0.0;
    float observing = u.action == 2.0 || u.action == 8.0 ? 1.0 : 0.0;
    float stretching = u.action == 3.0 ? 1.0 : 0.0;
    float touched = u.action == 4.0 ? 1.0 : 0.0;
    float detailPulse = u.action == 7.0 ? 1.0 : 0.0;
    float blinkingAction = u.action == 6.0 ? 1.0 : 0.0;
    float cancelled = u.chat == 4.0 ? 1.0 : 0.0;
    float active = u.energy == 2.0 ? 1.0 : 0.0;

    float3 pos = base;
    pos += normalize(base + float3(0.001)) * (breathe * 0.055 * u.intensity);
    pos += float3(
        sin(t * 0.61 + phase) * flow,
        cos(t * 0.49 + phase * 0.7) * flow,
        sin(t * 0.73 + phase * 1.3) * flow
    );

    // Robot hardware details retain their own restrained motion while remaining
    // attached to the same coherent particle form.
    if (isAccent) {
        float flutter = sin(t * (kind == 1.0 ? 0.92 : 0.58) + phase) * u.intensity;
        if (kind == 1.0) {
            pos.x += flutter * 0.012 * u.intensity;
            pos.y += cos(t * 0.72 + phase) * 0.009 * u.intensity;
        } else if (kind == 2.0) {
            pos.y += flutter * 0.014 * u.intensity;
            pos.z += cos(t * 0.67 + phase) * 0.012 * u.intensity;
        } else if (kind == 3.0) {
            pos.y += flutter * 0.018 * u.intensity;
            pos.x += cos(t * 0.48 + phase) * 0.012 * u.intensity;
        } else {
            pos *= 1.0 + sin(t * 1.1) * 0.025 * u.intensity;
        }
    }

    pos += float3(sin(t * 1.3 + phase * 2.0), cos(t * 1.1 + phase * 1.4), 0)
        * (observing * 0.024 + touched * 0.055) * max(0.18, u.intensity);
    pos += float3(0, abs(sin(t * 1.1 + phase)) * stretching * 0.055, sin(t * 1.7 + phase) * detailPulse * 0.04);
    float touchWave = sin(length(base) * 13.0 - t * 5.2);
    pos += normalize(base + float3(0.001)) * touchWave * touched * 0.045;
    pos *= 1.0 - cancelled * 0.018 * (0.5 + 0.5 * sin(t * 2.0));

    float swirl = thinking * (0.055 + 0.035 * sin(t * 1.8 + phase));
    float angle = t * (0.42 + thinking * 1.8 + responding * 0.8) + phase;
    pos.xy += float2(cos(angle), sin(angle)) * swirl * (1.0 - abs(base.y) * 0.25);
    float outward = responding * (0.035 + 0.02 * sin(t * 2.1 + phase)) + active * 0.018 * sin(t + phase);
    pos += normalize(base + float3(0.001)) * outward;
    pos *= 1.0 - resting * 0.035;

    if (isEye) {
        // The eyes stay face-locked and remain individually traceable through
        // the expansion/collapse; only gaze and blink subtly change.
        float blink = max(
            pow(max(0.0, sin(t * 0.78 + 1.35)), 28.0),
            blinkingAction * pow(max(0.0, sin(t * 2.4)), 18.0)
        );
        float eyeX = base.x + observing * sin(t * 0.62) * 0.018;
        float eyeY = 0.18 + (base.y - 0.18) * (1.0 - blink * 0.94);
        pos = float3(eyeX, eyeY + sin(t * 1.2) * 0.003 * u.intensity, base.z);
    }

    float3 camera = float3(0, 0, 3.4);
    float depth = max(1.2, camera.z - pos.z);
    float2 projected = pos.xy * (2.0 / depth);
    projected.x /= max(0.5, u.aspect);

    // A phase-staggered front unfolds the particle silhouette organically.
    float transitionProgress = clamp((u.expansion - fract(phase * 0.6180339) * 0.14) / 0.86, 0.0, 1.0);
    float spread = mix(u.baseScale, 4.4, transitionProgress);
    if (isEye) spread = mix(u.baseScale, 0.92, clamp(u.expansion, 0.0, 1.0));
    float2 sourceAnchor = float2(u.anchorX * 2.0 - 1.0, 1.0 - u.anchorY * 2.0);
    float2 targetAnchor = float2(u.targetX * 2.0 - 1.0, 1.0 - u.targetY * 2.0);
    // The whole organism, including both eyes, travels to the full-screen
    // hero position as one body. Per-particle phase only staggers the spread.
    float2 anchor = mix(sourceAnchor, targetAnchor, clamp(u.expansion, 0.0, 1.0));
    float twist = transitionProgress * (0.18 + 0.08 * sin(phase));
    float2 rotated = float2(
        cos(twist) * projected.x - sin(twist) * projected.y,
        sin(twist) * projected.x + cos(twist) * projected.y
    );
    projected = anchor + rotated * spread;

    float2 corners[6] = {
        float2(-1,-1), float2(1,-1), float2(-1,1),
        float2(-1,1), float2(1,-1), float2(1,1)
    };
    float2 corner = corners[vertexID];
    float size = isEye ? 0.0125 * u.viewportScale : (isAccent ? (kind == 4.0 ? 0.0095 : 0.0085) * u.viewportScale :
        (0.0068 + 0.0015 * (0.5 + 0.5 * sin(t * 1.4 + phase))) * u.viewportScale);
    size *= 1.0 + active * 0.25 + thinking * 0.18;
    float2 clip = projected + corner * size * mix(u.baseScale, 0.72, transitionProgress);

    VertexOut out;
    float clipDepth = clamp(0.5 - pos.z * 0.12, 0.0, 1.0);
    out.position = float4(clip, clipDepth, 1.0);
    out.uv = corner;
    out.eye = isEye ? 1.0 : 0.0;

    float depthGlow = clamp((pos.z + 0.9) / 1.8, 0.25, 1.0);
    float verticalTint = clamp((base.y + 1.1) / 2.2, 0.0, 1.0);
    // Cool luminous alloy palette: pearl-blue surfaces with an electric-cyan edge.
    float3 bodyColor = mix(
        float3(0.62, 0.78, 0.88),
        float3(0.20, 0.62, 0.88),
        verticalTint * 0.62 + depthGlow * 0.38
    );
    bodyColor += float3(0.06, 0.08, 0.07) * (thinking * 0.45 + responding * (0.25 + 0.15 * sin(t * 2.0)));
    bodyColor += float3(0.07, 0.12, 0.11) * (thinking * exp(-dot(base, base) * 2.5));
    bodyColor *= 1.0 - cancelled * 0.12;

    if (isAccent) {
        float3 accentColor = bodyColor;
        if (kind == 1.0) {
            accentColor = mix(float3(0.16, 0.48, 0.72), float3(0.35, 0.86, 1.0), depthGlow);
        } else if (kind == 2.0) {
            accentColor = mix(float3(0.12, 0.38, 0.68), float3(0.22, 0.72, 0.98), depthGlow);
        } else if (kind == 3.0) {
            accentColor = mix(float3(0.04, 0.40, 0.72), float3(0.20, 0.92, 1.0), depthGlow);
        } else if (kind == 4.0) {
            accentColor = float3(0.22, 0.72, 0.92);
        } else if (kind == 5.0) {
            accentColor = float3(0.42, 0.94, 1.0);
        }
        bodyColor = mix(bodyColor, accentColor, 0.94);
    }

    bodyColor = mix(bodyColor, float3(0.78, 0.60, 0.39), u.chat == 3 ? 0.42 : 0.0);
    out.color = isEye ? float4(0.94, 0.99, 1.0, 1.0) :
        float4(bodyColor, isAccent ? 0.90 * depthGlow : 0.82 * depthGlow);
    out.size = size;
    return out;
}

fragment float4 moriParticleFragment(VertexOut in [[stage_in]]) {
    float r = length(in.uv);
    float alpha = 1.0 - smoothstep(0.55, 1.0, r);
    alpha *= in.color.a;
    if (in.eye > 0.5) {
        alpha = 1.0 - smoothstep(0.65, 1.0, r);
        if (alpha < 0.01) discard_fragment();
        return float4(in.color.rgb, alpha);
    }
    if (alpha < 0.01) discard_fragment();
    float glow = exp(-r * r * 3.5) * 0.22;
    return float4(in.color.rgb + glow * float3(0.18, 0.22, 0.20), alpha);
}


// SwiftUI distortion shader for the health-card-to-Mori transition.
// The card surface spirals around its own center while the center collapses
// toward a singularity; the companion SwiftUI transform carries the card
// toward Mori's on-screen position.
[[ stitchable ]] float2 moriCardSuction(
    float2 position,
    float progress,
    float phase,
    float2 size
) {
    float2 center = size * 0.5;
    float2 delta = position - center;
    float distanceToCenter = length(delta);
    float normalizedDistance = distanceToCenter / max(1.0, length(size) * 0.5);
    float radialFalloff = exp(-normalizedDistance * 3.4);
    float eased = smoothstep(0.0, 1.0, clamp(progress, 0.0, 1.0));

    // Spiral angular velocity increases toward the singularity.
    float angle = eased * (2.8 + phase * 1.4) * radialFalloff;
    float sine = sin(angle);
    float cosine = cos(angle);
    float2 spiral = float2(
        cosine * delta.x - sine * delta.y,
        sine * delta.x + cosine * delta.y
    );

    // Pull the warped surface inward with a small traveling gravitational ripple.
    float collapse = eased * (0.78 + 0.18 * radialFalloff);
    float ripple = sin(normalizedDistance * 34.0 - eased * 22.0 + phase) *
        7.0 * eased * radialFalloff;
    float2 direction = delta / max(distanceToCenter, 0.001);
    float2 warped = center + spiral * (1.0 - collapse) + direction * ripple;
    return mix(position, warped, eased);
}

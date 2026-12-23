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
    float targetScale;
    float chatElapsed;
    float actionElapsed;
    float padding;
};
struct VertexOut {
    float4 position [[position]];
    float2 uv;
    float4 color;
    float size;
    float eye;
};

// Analytic form of the damped spring (k=170, d=18). It keeps the particle
// response frame-rate independent without a CPU-side particle scheduler.
float moriDampedSpring(float age) {
    const float stiffness = 170.0;
    const float damping = 18.0;
    float omega = sqrt(stiffness);
    float ratio = damping / (2.0 * omega);
    float dampedOmega = omega * sqrt(max(0.0001, 1.0 - ratio * ratio));
    float decay = exp(-ratio * omega * max(0.0, age));
    return 1.0 - decay * (
        cos(dampedOmega * age)
        + (ratio * omega / dampedOmega) * sin(dampedOmega * age)
    );
}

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
    bool isEye = p.position.w > 0.5 && p.position.w < 1.5;

    float breathe = sin(t * (u.energy == 0 ? 0.42 : 0.72) + phase * 0.08);
    float flow = (sin(t * 0.83 + phase) * 0.052 + cos(t * 0.37 + phase * 1.7) * 0.034) * u.intensity;
    float thinking = u.chat == 1 ? 1.0 : 0.0;
    float responding = u.chat == 2 ? 1.0 : 0.0;
    float resting = u.action == 1.0 || u.energy == 0.0 ? 1.0 : 0.0;
    float observing = u.action == 2.0 || u.action == 8.0 ? 1.0 : 0.0;
    float stretching = u.action == 3.0 ? 1.0 : 0.0;
    float touched = u.action == 4.0 ? 1.0 : 0.0;
    float settlePulse = u.action == 7.0 ? 1.0 : 0.0;
    float blinkingAction = u.action == 6.0 ? 1.0 : 0.0;
    float cancelled = u.chat == 4.0 ? 1.0 : 0.0;
    float active = u.energy == 2.0 ? 1.0 : 0.0;
    float chatAge = max(0.0, u.chatElapsed);
    float actionAge = max(0.0, u.actionElapsed);
    float springProgress = clamp(moriDampedSpring(chatAge), 0.0, 1.0);
    float thinkingBlend = thinking * springProgress;
    float reassemblyBlend = responding * (1.0 - springProgress);
    float particleMode = clamp(thinkingBlend + reassemblyBlend, 0.0, 1.0);
    float thinkingKick = exp(-4.4 * chatAge) * sin(chatAge * 13.0);
    float responseKick = exp(-4.2 * chatAge) * sin(chatAge * 12.0);
    float actionKick = exp(-4.8 * actionAge) * sin(actionAge * 13.0);

    float3 pos = base;
    // Soft-body deformation: low-frequency breathing, lateral sway and a
    // subtle travelling surface wave keep the single black orb alive at rest.
    float bodyBreath = breathe * 0.038 * u.intensity;
    float thinkingPulse = thinking * (0.014 + 0.010 * sin(t * 2.0)
        + 0.018 * thinkingKick);
    float responsePulseBody = responding * (0.024 + 0.016 * sin(t * 2.8)
        + 0.052 * max(0.0, responseKick));
    float actionPulse = actionKick * (
        stretching * 0.028 + touched * 0.048 + settlePulse * 0.020 + observing * 0.014
    );
    pos += normalize(base + float3(0.001)) *
        (bodyBreath + thinkingPulse + responsePulseBody + actionPulse);
    float surfaceWave = sin(base.y * 5.2 + t * 1.15 + phase * 0.18);
    float lateralSway = sin(t * 0.52) * 0.018 * u.intensity;
    pos += float3(
        sin(t * 0.61 + phase) * flow + lateralSway * (0.5 + base.y),
        cos(t * 0.49 + phase * 0.7) * flow + surfaceWave * 0.009 * u.intensity,
        sin(t * 0.73 + phase * 1.3) * flow
    );
    // A small, smooth squash/stretch follows high energy and touch states.
    float squash = 1.0 + active * 0.022 * sin(t * 1.8)
        + touched * (0.030 * sin(t * 4.2) + max(0.0, actionKick) * 0.028)
        + stretching * (0.020 + actionKick * 0.014)
        + responding * max(0.0, responseKick) * 0.032;
    pos.x *= squash;
    pos.y /= sqrt(max(0.92, squash));

    pos += float3(sin(t * 1.3 + phase * 2.0), cos(t * 1.1 + phase * 1.4), 0)
        * (observing * 0.024 + touched * 0.055) * max(0.18, u.intensity);
    pos += float3(0, abs(sin(t * 1.1 + phase)) * stretching * 0.055, sin(t * 1.7 + phase) * settlePulse * 0.04);
    float touchWave = sin(length(base) * 13.0 - t * 5.2);
    pos += normalize(base + float3(0.001)) * touchWave * touched * 0.045;
    pos *= 1.0 - cancelled * 0.018 * (0.5 + 0.5 * sin(t * 2.0));

    // Thinking separates the single sphere into a visible field of particles.
    // The two eyes stay face-locked; only the body shell diffuses and flows.
    float3 shellNormal = normalize(base + float3(0.001));
    float3 tangent = normalize(cross(shellNormal, float3(0.0, 0.0, 1.0))
        + float3(0.0001, 0.0, 0.0));
    float3 bitangent = normalize(cross(shellNormal, tangent)
        + float3(0.0, 0.0001, 0.0));
    float orbitPhase = t * 1.12 + phase * 1.37 + base.y * 2.1;
    float orbitA = sin(orbitPhase);
    float orbitB = cos(orbitPhase * 0.73 + phase * 0.21);
    float radialScatter = 0.105 + 0.115 * (0.5 + 0.5 * sin(t * 1.55 + phase * 1.73));
    float3 particleSeparation =
        shellNormal * radialScatter
        + tangent * (0.095 * orbitA + 0.035 * sin(t * 0.68 + phase))
        + bitangent * (0.082 * orbitB);
    pos += particleSeparation * particleMode;

    // A slower curl gives the field continuous motion instead of a static
    // exploded sphere. The same damped spring pulls particles home on response.
    float curl = thinkingBlend * (0.075 + 0.035 * sin(t * 1.72 + phase));
    pos += tangent * curl * orbitB + bitangent * curl * orbitA;
    float thoughtWave = sin(length(base) * 9.0 - t * 4.4 + phase * 0.25);
    pos += shellNormal * thoughtWave * thinkingBlend * 0.028;
    // Let the response bounce decay to zero with the same spring, so the
    // particle body reaches the exact resting silhouette before handoff.
    float responseBounce = responding * responseKick * 0.055;
    float outward = responseBounce + active * 0.018 * sin(t + phase);
    pos += shellNormal * outward;
    pos *= 1.0 - resting * 0.035;

    if (isEye) {
        // Expression rig inspired by the open-source GrokBot eye painter:
        // preserve two individually-shaped eyes, but morph their geometry
        // continuously for gaze, blink, curiosity, thinking and response.
        float blinkWave = max(
            pow(max(0.0, sin(t * 0.78 + 1.35)), 28.0),
            blinkingAction * pow(max(0.0, sin(t * 2.4)), 18.0)
        );
        float eyeSide = p.seed.y;
        float eyeCenterX = eyeSide < 0.0 ? -0.06 : 0.30;
        float gazeX = observing * sin(t * 0.62) * 0.026
            + thinking * sin(t * 1.7) * 0.010
            + responding * sin(t * 2.1) * 0.008;
        float gazeY = observing * cos(t * 0.62) * 0.012
            + thinking * sin(t * 1.1 + eyeSide * 0.5) * 0.009;
        float curious = observing * (0.5 + 0.5 * sin(t * 0.9));
        float responsePulse = responding * (0.5 + 0.5 * sin(t * 2.4));
        float eyeCenterY = 0.18 + gazeY;
        float localX = base.x - eyeCenterX;
        float localY = base.y - 0.18;
        float eyeWidth = 1.0 + curious * 0.13 + responsePulse * 0.10;
        float eyeHeight = 1.0 - blinkWave * 0.985
            + thinking * 0.12 + responsePulse * 0.16;
        // Curiosity raises one eye slightly; thinking gently narrows both.
        float browLift = curious * (eyeSide < 0.0 ? 0.018 : -0.008);
        float thinkingSquint = 1.0 - thinking * 0.12;
        pos = float3(
            eyeCenterX + localX * eyeWidth + gazeX,
            eyeCenterY + localY * eyeHeight * thinkingSquint + browLift,
            base.z + 0.006
        );
    }

    float3 camera = float3(0, 0, 3.4);
    float depth = max(1.2, camera.z - pos.z);
    float2 projected = pos.xy * (2.0 / depth);
    projected.x /= max(0.5, u.aspect);

    // One continuous bloom-and-reassembly arc. Each particle has a tiny fixed
    // phase delay, but every particle returns to the same orb at progress 1.
    float progress = clamp(u.expansion, 0.0, 1.0);
    float particleDelay = fract(phase * 0.6180339) * 0.12;
    float localProgress = clamp((progress - particleDelay) / (1.0 - particleDelay), 0.0, 1.0);
    float bloom = sin(localProgress * 3.14159265);
    float reassembly = smoothstep(0.52, 1.0, localProgress);
    float2 sourceAnchor = float2(u.anchorX * 2.0 - 1.0, 1.0 - u.anchorY * 2.0);
    float2 targetAnchor = float2(u.targetX * 2.0 - 1.0, 1.0 - u.targetY * 2.0);
    float anchorProgress = smoothstep(0.16, 0.84, progress);
    float2 anchor = mix(sourceAnchor, targetAnchor, anchorProgress);
    float twist = bloom * (0.34 + 0.22 * sin(phase));
    float2 rotated = float2(
        cos(twist) * projected.x - sin(twist) * projected.y,
        sin(twist) * projected.x + cos(twist) * projected.y
    );

    // A deterministic, evenly distributed destination field lets the same
    // particles cover the complete viewport before they converge at the hero.
    float2 field = float2(
        fract(phase * 0.6180339),
        fract(phase * 0.7548777)
    ) * 1.92 - 0.96;
    float fieldRadius = length(field);
    float2 fieldDirection = field / max(fieldRadius, 0.001);
    float ripple = sin(fieldRadius * 31.0 - t * 5.4 + phase * 2.2)
        * 0.028 * bloom;
    float fieldTwist = bloom * (0.72 + 0.24 * sin(t * 0.62 + phase));
    float2 fieldTangent = float2(-field.y, field.x);
    float2 rippledField = field + fieldDirection * ripple
        + fieldTangent * (0.018 * bloom * sin(t * 1.1 + phase));
    float2 swirledField = float2(
        cos(fieldTwist) * rippledField.x - sin(fieldTwist) * rippledField.y,
        sin(fieldTwist) * rippledField.x + cos(fieldTwist) * rippledField.y
    );

    const float orbProjectionScale = 1.94;
    float2 orbPosition = anchor + rotated * u.baseScale * orbProjectionScale;
    float2 destinationPosition = swirledField;
    projected = mix(orbPosition, destinationPosition, bloom);
    projected = mix(projected, anchor + rotated * u.targetScale * orbProjectionScale, reassembly);

    float2 corners[6] = {
        float2(-1,-1), float2(1,-1), float2(-1,1),
        float2(-1,1), float2(1,-1), float2(1,1)
    };
    float2 corner = corners[vertexID];
    float size = isEye ? 0.0125 * u.viewportScale :
        (0.0074 + 0.0018 * (0.5 + 0.5 * sin(t * 1.4 + phase))) * u.viewportScale;
    size *= 1.0 + active * 0.25 + thinking * 0.18;
    size *= mix(1.0, 1.24, bloom);
    size *= mix(1.0, 0.84, particleMode);
    float dotBaseScale = u.baseScale > 0.9 ? 1.0 : max(u.baseScale * 2.7, 0.35);
    float dotTargetScale = u.targetScale > 0.9 ? 1.0 : max(u.targetScale * 2.7, 0.35);
    float detailScale = mix(dotBaseScale, 0.72, bloom);
    detailScale = mix(detailScale, dotTargetScale, reassembly);
    float2 clip = projected + corner * size * detailScale;

    VertexOut out;
    float clipDepth = clamp(0.5 - pos.z * 0.12, 0.0, 1.0);
    out.position = float4(clip, clipDepth, 1.0);
    out.uv = corner;
    out.eye = isEye ? 1.0 : 0.0;

    // Keep the body black; a near-black silhouette rim preserves its outline
    // against dark system surfaces without introducing a second character shape.
    float silhouetteRim = 1.0 - smoothstep(0.02, 0.16, max(0.0, base.z));
    float3 bodyColor = float3(0.035, 0.035, 0.035) * silhouetteRim;
    float bodyAlpha = mix(0.88, 0.70, particleMode);
    out.color = isEye ? float4(1.0, 1.0, 1.0, 1.0) :
        float4(bodyColor, bodyAlpha);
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
    return float4(in.color.rgb, alpha);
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

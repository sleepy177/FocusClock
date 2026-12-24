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
    float chatScatterFrom;
    float chatScatterTo;
    float chatCurlFrom;
    float chatCurlTo;
    float chatEyeHeightFrom;
    float chatEyeHeightTo;
    float chatEyeWidthFrom;
    float chatEyeWidthTo;
    float chatGazeXFrom;
    float chatGazeXTo;
    float chatGazeYFrom;
    float chatGazeYTo;
    float chatBodyPulseFrom;
    float chatBodyPulseTo;
    float chatEyeAngleFrom;
    float chatEyeAngleTo;
    float chatEyeSpacingFrom;
    float chatEyeSpacingTo;
    float chatEyeRaiseFrom;
    float chatEyeRaiseTo;
    float chatEyeAsymmetryFrom;
    float chatEyeAsymmetryTo;
    float chatBodyLeanXFrom;
    float chatBodyLeanXTo;
    float chatBodyLeanYFrom;
    float chatBodyLeanYTo;
    float chatBodyRollFrom;
    float chatBodyRollTo;
    float darkBackground;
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
    bool isSurfaceEye = p.position.w > 2.5;
    bool isEye = (p.position.w > 0.5 && p.position.w < 1.5) || isSurfaceEye;
    bool isCore = p.position.w > 1.5 && p.position.w < 2.5;

    float breathe = sin(t * (u.energy == 0 ? 0.42 : 0.72) + phase * 0.08);
    // At rest the black sphere should have a clean continuous contour.
    // High-frequency per-dot jitter belongs to the thinking/transition field,
    // not the idle silhouette; coherent breathing remains visible.
    float flow = (sin(t * 0.83 + phase) * 0.012 + cos(t * 0.37 + phase * 1.7) * 0.008) * u.intensity;
    float resting = u.action == 1.0 || u.energy == 0.0 ? 1.0 : 0.0;
    float observing = u.action == 2.0 || u.action == 8.0 ? 1.0 : 0.0;
    float stretching = u.action == 3.0 ? 1.0 : 0.0;
    float touched = u.action == 4.0 ? 1.0 : 0.0;
    float settlePulse = u.action == 7.0 ? 1.0 : 0.0;
    float blinkingAction = u.action == 6.0 ? 1.0 : 0.0;
    float active = u.energy == 2.0 ? 1.0 : 0.0;
    float chatAge = max(0.0, u.chatElapsed);
    float actionAge = max(0.0, u.actionElapsed);
    float chatProgress = clamp(moriDampedSpring(chatAge), 0.0, 1.0);
    float scatter = mix(u.chatScatterFrom, u.chatScatterTo, chatProgress);
    float curlStrength = mix(u.chatCurlFrom, u.chatCurlTo, chatProgress);
    float eyeHeightPose = mix(u.chatEyeHeightFrom, u.chatEyeHeightTo, chatProgress);
    float eyeWidthPose = mix(u.chatEyeWidthFrom, u.chatEyeWidthTo, chatProgress);
    float gazeXPose = mix(u.chatGazeXFrom, u.chatGazeXTo, chatProgress);
    float gazeYPose = mix(u.chatGazeYFrom, u.chatGazeYTo, chatProgress);
    float bodyPulsePose = mix(u.chatBodyPulseFrom, u.chatBodyPulseTo, chatProgress);
    float eyeAnglePose = mix(u.chatEyeAngleFrom, u.chatEyeAngleTo, chatProgress);
    float eyeSpacingPose = mix(u.chatEyeSpacingFrom, u.chatEyeSpacingTo, chatProgress);
    float eyeRaisePose = mix(u.chatEyeRaiseFrom, u.chatEyeRaiseTo, chatProgress);
    float eyeAsymmetryPose = mix(u.chatEyeAsymmetryFrom, u.chatEyeAsymmetryTo, chatProgress);
    float bodyLeanXPose = mix(u.chatBodyLeanXFrom, u.chatBodyLeanXTo, chatProgress);
    float bodyLeanYPose = mix(u.chatBodyLeanYFrom, u.chatBodyLeanYTo, chatProgress);
    float bodyRollPose = mix(u.chatBodyRollFrom, u.chatBodyRollTo, chatProgress);
    float particleMode = clamp(scatter, 0.0, 1.0);
    // Normal expressive poses never expose particle texture. Only the actual
    // thinking/absorption pose crosses this threshold; returning phases follow
    // the same spring back through it.
    float thoughtProgress = smoothstep(0.10, 0.80, particleMode);
    // Skip the invisible shell before its costly trajectory math. Idle still
    // animates the three analytic instances on the same frame clock.
    bool stationarySurface = particleMode <= 0.10 && (u.expansion <= 0.001 || u.expansion >= 0.999);
    bool isLocal = u.baseScale > 0.9 && u.targetScale > 0.9;
    uint stableIndex = uint(round(phase / 0.137));
    bool settledThought = isLocal && thoughtProgress >= 0.999
        && (isEye || stableIndex % 47u != 0u);
    if (!isCore && !isSurfaceEye && (stationarySurface || settledThought)) {
        VertexOut invisible;
        invisible.position = float4(2.0, 2.0, 0.0, 1.0);
        invisible.uv = float2(0.0);
        invisible.color = float4(0.0);
        invisible.size = 0.0;
        invisible.eye = 0.0;
        return invisible;
    }
    float eyeGeometryWidth = 1.0;
    float eyeGeometryHeight = 1.0;
    float eyeGeometryAngle = 0.0;
    // Cancellation eases the orb back into a quiet, compact pose.
    float cancelled = u.chat == 4.0 ? 1.0 : 0.0;
    float actionKick = exp(-4.8 * actionAge) * sin(actionAge * 13.0);

    float3 pos = base;
    // Soft-body deformation: low-frequency breathing, lateral sway and a
    // subtle travelling surface wave keep the single black orb alive at rest.
    float bodyBreath = sin(t * (u.energy == 0 ? 0.42 : 0.72)) * 0.026 * u.intensity
        + breathe * 0.006 * u.intensity;
    float chatBodyPulse = bodyPulsePose * (0.84 + 0.16 * sin(t * 2.35 + phase * 0.12));
    float actionPulse = actionKick * (
        stretching * 0.028 + touched * 0.048 + settlePulse * 0.020 + observing * 0.014
    );
    pos += normalize(base + float3(0.001)) *
        (bodyBreath + chatBodyPulse + actionPulse);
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
        + bodyPulsePose * 0.34;
    pos.x *= squash;
    pos.y /= sqrt(max(0.92, squash));

    pos += float3(sin(t * 1.3 + phase * 2.0), cos(t * 1.1 + phase * 1.4), 0)
        * (observing * 0.024 + touched * 0.055) * max(0.18, u.intensity);
    pos += float3(0, abs(sin(t * 1.1 + phase)) * stretching * 0.055, sin(t * 1.7 + phase) * settlePulse * 0.04);
    float touchWave = sin(length(base) * 13.0 - t * 5.2);
    pos += normalize(base + float3(0.001)) * touchWave * touched * 0.045;
    pos *= 1.0 - cancelled * 0.018 * (0.5 + 0.5 * sin(t * 2.0));

    // One continuous field morphs the whole sphere: its body particles peel
    // away on the same interpolated pose that changes the eyes. Retargeting
    // uses the currently rendered pose, so thinking -> answer -> idle cannot pop.
    float3 shellNormal = normalize(base + float3(0.001));
    float3 tangent = normalize(cross(shellNormal, float3(0.0, 0.0, 1.0))
        + float3(0.0001, 0.0, 0.0));
    float3 bitangent = normalize(cross(shellNormal, tangent)
        + float3(0.0, 0.0001, 0.0));
    float orbitPhase = t * 1.12 + phase * 1.37 + base.y * 2.1;
    float orbitA = sin(orbitPhase);
    float orbitB = cos(orbitPhase * 0.73 + phase * 0.21);
    float radialScatter = 0.14 + 0.18 * (0.5 + 0.5 * sin(t * 1.55 + phase * 1.73));
    float3 particleSeparation =
        shellNormal * radialScatter
        + tangent * (0.12 * orbitA + 0.045 * sin(t * 0.68 + phase))
        + bitangent * (0.105 * orbitB);
    pos += particleSeparation * scatter;

    // A seeded vortex keeps the dispersed state visibly moving rather than
    // becoming a stationary cloud of dots.
    float curl = curlStrength * (0.76 + 0.24 * sin(t * 1.72 + phase));
    pos += tangent * curl * orbitB + bitangent * curl * orbitA;
    float thoughtWave = sin(length(base) * 9.0 - t * 4.4 + phase * 0.25);
    pos += shellNormal * thoughtWave * scatter * 0.050;
    float outward = active * 0.018 * sin(t + phase);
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
        float eyeCenterXBase = eyeSide < 0.0 ? -0.17 : 0.17;
        // Change spacing around the face's own centre instead of moving both
        // eyes in the same direction. This preserves the paired-eye identity.
        float eyeCenterX = eyeCenterXBase * eyeSpacingPose;
        float expansionProgress = clamp(u.expansion, 0.0, 1.0);
        float expansionExpression = sin(expansionProgress * 3.14159265);
        float gazeDriftX = sin(t * 0.54 + eyeSide * 0.18) * 0.010;
        float gazeDriftY = cos(t * 0.72 + eyeSide * 0.24) * 0.007;
        float gazeX = gazeXPose + gazeDriftX
            + observing * sin(t * 0.62) * 0.026;
        float gazeY = gazeYPose + gazeDriftY
            + observing * cos(t * 0.62) * 0.012;
        float curious = observing * (0.5 + 0.5 * sin(t * 0.9));
        float facePhase = t * 1.08 + eyeSide * 0.62;
        float faceFlow = 0.28 + scatter * 0.72;
        float faceDriftX = faceFlow * (
            sin(facePhase) * 0.015 + cos(facePhase * 0.67) * 0.009
        ) + curlStrength * 0.018 * sin(facePhase * 0.72);
        float faceDriftY = faceFlow * cos(facePhase * 0.82) * 0.012
            + curlStrength * 0.014 * sin(facePhase * 0.58);
        float eyeCenterY = 0.18 + eyeRaisePose + gazeY + faceDriftY;
        float localX = base.x - eyeCenterXBase;
        float localY = base.y - 0.17;
        // The original eye capsules are rotated by the mood delta, not
        // replaced by separate expression sprites.
        float eyeRotation = eyeAnglePose + eyeSide * eyeAsymmetryPose * 0.32;
        float rotatedEyeX = localX * cos(eyeRotation) - localY * sin(eyeRotation);
        float rotatedEyeY = localX * sin(eyeRotation) + localY * cos(eyeRotation);
        float eyeWidth = eyeWidthPose * (1.0 + curious * 0.13 + expansionExpression * 0.10);
        float eyeHeight = eyeHeightPose
            * (1.0 + eyeSide * eyeAsymmetryPose * 0.42)
            * (1.0 - blinkWave * 0.985);
        eyeHeight *= 1.0 - expansionExpression * 0.12;
        eyeGeometryWidth = max(0.1, eyeWidth);
        eyeGeometryHeight = max(0.025, eyeHeight);
        eyeGeometryAngle = -0.10 + eyeRotation;
        float browLift = curious * (eyeSide < 0.0 ? 0.018 : -0.008)
            + eyeSide * eyeAsymmetryPose * 0.035;
        pos = float3(
            eyeCenterX + rotatedEyeX * eyeWidth + gazeX + faceDriftX,
            eyeCenterY + rotatedEyeY * eyeHeight + browLift,
            base.z + 0.006
        );
    }

    // A curious lean belongs to the same orb surface as the eyes. The shared
    // rotation/translation is applied after eye shaping so body and face never
    // drift apart as the pose spring moves between moods.
    float bodyRoll = bodyRollPose + sin(t * 0.43) * 0.008 * u.intensity;
    float bodyCos = cos(bodyRoll);
    float bodySin = sin(bodyRoll);
    float2 posedBody = float2(
        pos.x * bodyCos - pos.y * bodySin,
        pos.x * bodySin + pos.y * bodyCos
    );
    pos.x = posedBody.x + bodyLeanXPose;
    pos.y = posedBody.y + bodyLeanYPose;

    float3 camera = float3(0, 0, 3.4);
    float depth = max(1.2, camera.z - pos.z);
    float2 projected = pos.xy * (2.0 / depth);
    projected.x /= max(0.2, u.aspect);

    // One continuous bloom-and-reassembly arc. Each particle has a tiny fixed
    // phase delay, but every particle returns to the same orb at progress 1.
    float progress = clamp(u.expansion, 0.0, 1.0);
    float particleDelay = fract(phase * 0.6180339) * 0.12;
    float localProgress = clamp((progress - particleDelay) / (1.0 - particleDelay), 0.0, 1.0);
    // Occupy the entire screen for a short interval at the midpoint.
    // Multiplying an early reassembly with a sine bloom previously meant
    // that the field never actually reached all four viewport corners.
    float release = smoothstep(0.025, 0.43, localProgress);
    float returnToOrb = smoothstep(0.58, 0.985, localProgress);
    float bloom = release * (1.0 - returnToOrb);
    float2 sourceAnchor = float2(u.anchorX * 2.0 - 1.0, 1.0 - u.anchorY * 2.0);
    float2 targetAnchor = float2(u.targetX * 2.0 - 1.0, 1.0 - u.targetY * 2.0);
    float anchorProgress = smoothstep(0.16, 0.84, progress);
    float2 anchor = mix(sourceAnchor, targetAnchor, anchorProgress);
    float twist = bloom * (0.34 + 0.22 * sin(phase));
    float2 rotated = float2(
        cos(twist) * projected.x - sin(twist) * projected.y,
        sin(twist) * projected.x + cos(twist) * projected.y
    );

    // Quasi-random destinations cover the full viewport, but the travel path
    // is a moving gravitational spiral rather than a linear fade into a cloud.
    // Independent hashes avoid the diagonally correlated dot lattice.
    // Overscan the square in normalized screen coordinates, then rotate
    // in physical coordinates so portrait devices do not form a tall oval.
    float2 field = float2(
        fract(sin(phase * 71.297 + 3.17) * 43758.5453),
        fract(sin(phase * 47.173 + 8.91) * 23421.631)
    ) * 2.64 - 1.32;
    float2 physical = float2(max(0.2, u.aspect), 1.0);
    float2 fieldOffset = (field - anchor) * physical;
    float fieldRadius = length(fieldOffset);
    float2 fieldDirection = fieldOffset / max(fieldRadius, 0.001);
    float2 fieldTangent = float2(-fieldDirection.y, fieldDirection.x);
    float gravity = 1.0 / (fieldRadius + 0.18);
    float ringPhase = fieldRadius * 24.0 - t * 5.5;
    float ripple = sin(ringPhase) * (0.016 + 0.018 * bloom) * bloom;
    float tangentialWave = cos(fieldRadius * 15.0 - t * 3.7 + phase * 1.6)
        * 0.018 * bloom;
    // Strong curvature near the hole but low angular displacement at the
    // edges: keep the outer field on screen instead of turning a square
    // field into a cropped, elongated column.
    float edgeWeight = 1.0 - smoothstep(0.22, 0.92, fieldRadius);
    float fieldTwist = bloom * edgeWeight * (0.30 + min(0.55, gravity * 0.16)
        + 0.11 * sin(t * 0.62 + phase));
    float2 rippledField = fieldOffset + fieldDirection * ripple
        + fieldTangent * tangentialWave;
    float2 swirledField = float2(
        cos(fieldTwist) * rippledField.x - sin(fieldTwist) * rippledField.y,
        sin(fieldTwist) * rippledField.x + cos(fieldTwist) * rippledField.y
    ) / physical + anchor;

    const float orbProjectionScale = 1.94;
    float orbScale = mix(u.baseScale, u.targetScale, anchorProgress);
    float2 orbPosition = anchor + rotated * orbScale * orbProjectionScale;
    // A small, deterministic subset travels in four interleaving tilted
    // routes during thinking. No random blizzard, lattice, or skin texture.
    // Each particle keeps its own identity as it travels back to the shell.
    bool localRenderer = u.baseScale > 0.9 && u.targetScale > 0.9;
    uint routeIndex = uint(round(phase / 0.137));
    bool thoughtDot = routeIndex % 47u == 0u && !isEye;
    if (localRenderer && thoughtDot && thoughtProgress > 0.001) {
        uint slot = routeIndex / 47u;
        float track = float(slot % 4u);
        float angle = float(slot / 4u) * (6.2831853 / 129.0)
            + t * (0.68 + 0.08 * track) * (track < 2.0 ? 1.0 : -1.0);
        float routeRadius = 0.48 + 0.095 * track;
        float depthWave = sin(angle * 2.0 + track * 1.85 + t * 0.44);
        float2 route = float2(
            cos(angle) * routeRadius,
            sin(angle) * routeRadius * (0.56 + 0.10 * track)
                + depthWave * 0.085
        );
        float turn = track * 0.79 + sin(t * 0.29 + track) * 0.38;
        route = float2(cos(turn) * route.x - sin(turn) * route.y,
                       sin(turn) * route.x + cos(turn) * route.y);
        float2 thoughtPosition = anchor + route * float2(1.0 / max(0.2, u.aspect), 1.0);
        orbPosition = mix(orbPosition, thoughtPosition, thoughtProgress);
    }
    projected = mix(orbPosition, swirledField, bloom);

    // On the 112pt local renderer, the thinking cloud must have a feathered
    // circular envelope, not be hard-clipped at the square MTKView edges.
    // Leave the full-screen entrance/exit field entirely unrestricted.
    if (u.baseScale > 0.9 && u.targetScale > 0.9 && particleMode > 0.001) {
        float2 physicalPosition = (projected - anchor) * float2(max(0.2, u.aspect), 1.0);
        float distance = length(physicalPosition);
        if (distance > 0.70) {
            float compressed = 0.70 + 0.22 * (1.0 - exp(-(distance - 0.70) / 0.22));
            float compression = mix(1.0, compressed / max(distance, 0.001),
                smoothstep(0.0, 0.25, particleMode));
            projected = anchor + (projected - anchor) * compression;
        }
    }

    float2 corners[6] = {
        float2(-1,-1), float2(1,-1), float2(-1,1),
        float2(-1,1), float2(1,-1), float2(1,1)
    };
    float2 corner = corners[vertexID];
    // A fully opaque, analytic black silhouette, never a textured mesh.
    // Both the silhouette and capsule eyes use the same pose and projection
    // as the particles, so there is no second view or cross-screen jump.
    float surfaceBloom = smoothstep(0.025, 0.43, progress) * (1.0 - smoothstep(0.58, 0.985, progress));
    float coreDissolve = max(smoothstep(0.025, 0.54, surfaceBloom), thoughtProgress);
    if (isCore) {
        float coreScale = orbScale;
        float radius = 0.84 * coreScale * (1.0 + bodyPulsePose * 0.20
            + 0.025 * sin(t * 0.66) * u.intensity + actionPulse * 0.40);
        float2 center = anchor + float2(
            (bodyLeanXPose + lateralSway * 0.5) / max(0.2, u.aspect),
            bodyLeanYPose) * coreScale * 0.85;
        float2 local = corner * radius * float2(squash, 1.0 / sqrt(max(0.92, squash)));
        local = float2(bodyCos * local.x - bodySin * local.y,
                       bodySin * local.x + bodyCos * local.y);
        VertexOut core;
        core.position = float4(center + local * float2(1.0 / max(0.2, u.aspect), 1.0), 0.99, 1.0);
        core.uv = corner;
        core.color = float4(0.0, 0.0, 0.0, 1.0 - coreDissolve);
        core.size = radius;
        core.eye = 2.0;
        return core;
    }
    if (isSurfaceEye) {
        float2 eyeExtent = float2(0.064 * eyeGeometryWidth, 0.128 * eyeGeometryHeight)
            * (2.0 / depth) * orbScale * orbProjectionScale;
        float angle = eyeGeometryAngle + bodyRoll;
        float2 offset = corner * eyeExtent;
        offset = float2(cos(angle) * offset.x - sin(angle) * offset.y,
                        sin(angle) * offset.x + cos(angle) * offset.y);
        VertexOut eye;
        eye.position = float4(orbPosition + offset * float2(1.0 / max(0.2, u.aspect), 1.0), 0.0, 1.0);
        eye.uv = corner * float2(1.0, 2.0);
        eye.color = float4(1.0, 1.0, 1.0, 1.0 - coreDissolve);
        eye.size = eyeExtent.x;
        eye.eye = 3.0;
        return eye;
    }
    float size = isEye ? 0.0125 * u.viewportScale :
        (0.0074 + 0.0018 * (0.5 + 0.5 * sin(t * 1.4 + phase))) * u.viewportScale;
    size *= 1.0 + active * 0.25 + particleMode * 0.18;
    size *= mix(1.0, 1.24, bloom);
    size *= mix(1.0, 0.84, particleMode);
    if (localRenderer && thoughtDot) {
        size = mix(size, 0.017 * (0.83 + 0.17 * sin(phase + t)), thoughtProgress);
    }
    // viewportScale already compensates for drawable height. Using scale
    // again made the full-screen handoff dots much smaller / rectangular.
    float detailScale = mix(1.0, 1.05, bloom);
    float trailStretch = 1.0 + 0.52 * bloom;
    float trailAngle = atan2(fieldTangent.y, fieldTangent.x);
    float2 trailCorner = float2(corner.x * trailStretch, corner.y * (1.0 - 0.12 * bloom));
    float2 rotatedCorner = float2(
        cos(trailAngle) * trailCorner.x - sin(trailAngle) * trailCorner.y,
        sin(trailAngle) * trailCorner.x + cos(trailAngle) * trailCorner.y
    );
    float2 clip = projected + rotatedCorner * size * detailScale * float2(1.0 / max(0.2, u.aspect), 1.0);

    VertexOut out;
    float clipDepth = clamp(0.5 - pos.z * 0.12, 0.0, 1.0);
    out.position = float4(clip, clipDepth, 1.0);
    out.uv = corner;
    out.eye = isEye ? 1.0 : 0.0;

    // Black is the material, not a lighting target. No silver rim,
    // gray highlight, or idle shell texture in either appearance.
    const float3 bodyColor = float3(0.0);
    float waveBand = 0.5 + 0.5 * cos(ringPhase);
    float travelVisibility = max(smoothstep(0.015, 0.30, bloom),
                                 smoothstep(0.10, 0.32, particleMode));
    float density = localRenderer ? (thoughtDot ? 1.0 : 1.0 - thoughtProgress) : 1.0;
    float bodyAlpha = travelVisibility * density
        * mix(1.0, 0.38 + 0.58 * pow(waveBand, 1.5), bloom);
    // Eye particles participate only in the transformation; the two
    // continuous white capsule surfaces own the resting expression.
    out.color = float4(bodyColor, isEye ? bodyAlpha * (1.0 - thoughtProgress) : bodyAlpha);
    out.size = size;
    return out;
}

fragment float4 moriParticleFragment(VertexOut in [[stage_in]]) {
    float r = length(in.uv);
    if (in.eye > 2.5) {
        r = length(float2(in.uv.x, max(abs(in.uv.y) - 1.0, 0.0)));
    }
    if (in.eye > 1.5) {
        float aa = max(fwidth(r), 0.001);
        float alpha = (1.0 - smoothstep(1.0 - aa, 1.0, r)) * in.color.a;
        if (alpha < 0.01) discard_fragment();
        return float4(in.color.rgb, alpha);
    }
    float alpha = (1.0 - smoothstep(0.45, 1.0, r)) * in.color.a;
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

    // Distortion effects use inverse sampling: sample OUTWARD to pinch the
    // rendered card inward. Sampling toward the centre instead magnifies
    // the card into a large solid polygon as the progress increases.
    float pinch = 1.0 + eased * (0.80 + 0.40 * radialFalloff);
    float ripple = sin(normalizedDistance * 34.0 - eased * 22.0 + phase) *
        5.0 * eased * radialFalloff;
    float2 direction = delta / max(distanceToCenter, 0.001);
    float2 warped = center + spiral * pinch + direction * ripple;
    float2 displacement = clamp(warped - position, float2(-160.0), float2(160.0));
    return position + displacement * eased;
}

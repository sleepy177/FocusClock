#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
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
    float actionRelease;
    float reducedMotion;
    float moriTintRed;
    float moriTintGreen;
    float moriTintBlue;
    float moriTintEnabled;
};
struct VertexOut {
    float4 position [[position]];
    float pointSize [[point_size]];
    float4 color;
    float trailAngle;
    float trailAspect;
    float glow;
    float tickShape;
    float3 haloInk;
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
    bool reduceMotion = u.reducedMotion > 0.5;
    // In accessibility mode evaluate a stable, expressive endpoint rather
    // than a random frozen blink or a continuously changing idle orbit.
    float t = reduceMotion ? 0.0 : u.time;
    float3 base = p.position.xyz;
    float phase = p.seed.x;
    bool isEye = p.position.w > 0.5;

    float breathe = sin(t * (u.energy == 0 ? 0.42 : 0.72) + phase * 0.08);
    // At rest the pearl sphere has a clean continuous contour.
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
    float chatProgress = reduceMotion ? 1.0 : clamp(moriDampedSpring(chatAge), 0.0, 1.0);
    // Local thinking/behavior keeps its same physical particle response.
    // For navigation the owner now wants the intact pearl orb to fly past
    // the viewer. Never turn the full-screen travelling renderer into a cloud.
    bool localRenderer = u.baseScale > 0.9 && u.targetScale > 0.9;
    float chatScatter = localRenderer ? mix(u.chatScatterFrom, u.chatScatterTo, chatProgress) : 0.0;
    // Idle touch remains a real subtle soft-body response, but cannot
    // inadvertently invoke the distinct true-chat thinking symbol.
    float scatter = localRenderer ? max(chatScatter, u.actionRelease * 0.12) : 0.0;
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
    // Every stable site remains in the same GPU buffer and is drawn at
    // rest, during thought, across the viewport, and upon reassembly.
    // Packing and separation change continuously; no separate solid disc.
    float thoughtProgress = smoothstep(0.08, 0.82, chatScatter);
    uint stableIndex = uint(round(phase / 0.137));
    float packedFlow = particleMode;
    // Cancellation eases the orb back into a quiet, compact pose.
    float cancelled = u.chat == 4.0 ? 1.0 : 0.0;
    float actionKick = reduceMotion ? 0.0 : exp(-4.8 * actionAge) * sin(actionAge * 13.0);

    // The same epoch drives source, travelling orb and destination. A brief
    // glance anticipates a slower lean, then the body catches up and settles.
    float vitality = reduceMotion ? 0.0 : (0.46 + 0.54 * u.intensity)
        * (1.0 - 0.48 * resting) * (1.0 - 0.72 * thoughtProgress);
    float rhythm = t * 1.62 + 0.34 * sin(t * 0.69);
    float attention = smoothstep(0.32, 0.85, sin(t * 0.97 + 0.48 * sin(t * 0.41)));
    float follow = smoothstep(0.32, 0.85, sin(t * 0.97 - 0.25 + 0.48 * sin(t * 0.41)));
    float direction = sin(t * 0.48 + 1.14);
    float nod = vitality * (0.038 * sin(rhythm) + 0.016 * sin(t * 2.47 + 0.6)
        + 0.030 * follow);
    float3 pos = base;
    // Soft-body deformation: low-frequency breathing, lateral sway and a
    // subtle travelling surface wave keep the single orb alive at rest.
    float bodyBreath = sin(t * (u.energy == 0 ? 0.42 : 0.72)) * 0.018 * u.intensity
        + breathe * 0.006 * u.intensity * particleMode;
    float chatBodyPulse = bodyPulsePose * (0.94 + 0.06 * sin(t * 2.35));
    float actionPulse = actionKick * (
        stretching * 0.028 + touched * 0.048 + settlePulse * 0.020 + observing * 0.014
    );
    pos += normalize(base + float3(0.001)) *
        (bodyBreath + chatBodyPulse + actionPulse);
    float surfaceWave = sin(base.y * 5.2 + t * 1.15 + phase * 0.18);
    float lateralSway = sin(t * 0.52) * 0.018 * u.intensity;
    pos += float3(
        sin(t * 0.61 + phase) * flow * packedFlow + lateralSway * (0.5 + base.y),
        cos(t * 0.49 + phase * 0.7) * flow * packedFlow + surfaceWave * 0.009 * u.intensity * particleMode,
        sin(t * 0.73 + phase * 1.3) * flow * packedFlow
    );
    // A small, smooth squash/stretch follows high energy and touch states.
    float squash = 1.0 - nod * 0.32 + active * 0.022 * sin(t * 1.8)
        + touched * (0.030 * sin(t * 4.2) + max(0.0, actionKick) * 0.028)
        + stretching * (0.020 + actionKick * 0.014)
        + bodyPulsePose * 0.34;
    pos.x *= squash;
    pos.y /= sqrt(max(0.92, squash));

    pos += float3(sin(t * 1.3 + phase * 2.0), cos(t * 1.1 + phase * 1.4), 0)
        * (observing * 0.024 + touched * 0.055) * max(0.18, u.intensity) * particleMode;
    pos += float3(0, abs(sin(t * 1.1 + phase)) * stretching * 0.055, sin(t * 1.7 + phase) * settlePulse * 0.04) * particleMode;
    float touchWave = sin(length(base) * 13.0 - t * 5.2);
    pos += normalize(base + float3(0.001)) * touchWave * touched * 0.045 * particleMode;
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
    float curl = curlStrength * (0.76 + 0.24 * sin(t * 1.72 + phase)) * particleMode;
    pos += tangent * curl * orbitB + bitangent * curl * orbitA;
    float thoughtWave = sin(length(base) * 9.0 - t * 4.4 + phase * 0.25);
    pos += shellNormal * thoughtWave * scatter * 0.050;
    float outward = active * 0.018 * sin(t + phase) * particleMode;
    pos += shellNormal * outward;
    pos *= 1.0 - resting * 0.035;

    if (isEye) {
        // Expression rig inspired by the open-source GrokBot eye painter:
        // preserve two individually-shaped eyes, but morph their geometry
        // continuously for gaze, blink, curiosity, thinking and response.
        float blinkWave = reduceMotion ? 0.0 : max(
            pow(max(0.0, sin(t * 1.22 + 0.62 * sin(t * 0.53) - 0.85)), 96.0),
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
        float flightGlance = localRenderer ? 0.0 : expansionExpression *
            (u.anchorX + u.targetX <= 1.0 ? 0.030 : -0.030);
        float gazeX = vitality * direction * attention * 0.069 + gazeXPose + gazeDriftX + flightGlance
            + observing * sin(t * 0.62) * 0.026;
        float gazeY = vitality * (0.026 * attention + 0.012 * sin(rhythm + 0.6)) + gazeYPose + gazeDriftY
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
        // The original oval eyes are rotated by the mood delta, not
        // replaced by separate expression sprites.
        float eyeRotation = eyeAnglePose + eyeSide * eyeAsymmetryPose * 0.32;
        float rotatedEyeX = localX * cos(eyeRotation) - localY * sin(eyeRotation);
        float rotatedEyeY = localX * sin(eyeRotation) + localY * cos(eyeRotation);
        float eyeWidth = eyeWidthPose * (1.0 + curious * 0.13 + expansionExpression * 0.10);
        float eyeHeight = eyeHeightPose * (1.0 + 0.13 * vitality * attention)
            * (1.0 + eyeSide * eyeAsymmetryPose * 0.42)
            * (1.0 - blinkWave * 0.985);
        eyeHeight *= 1.0 - expansionExpression * 0.12;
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
    float bodyRoll = bodyRollPose - vitality * direction * follow * 0.105 + sin(t * 0.43) * 0.008 * u.intensity;
    float bodyCos = cos(bodyRoll);
    float bodySin = sin(bodyRoll);
    float2 posedBody = float2(
        pos.x * bodyCos - pos.y * bodySin,
        pos.x * bodySin + pos.y * bodyCos
    );
    pos.x = posedBody.x + bodyLeanXPose + vitality * (0.019 * sin(t * 0.82) + 0.044 * follow * direction);
    pos.y = posedBody.y + bodyLeanYPose + nod;

    float3 camera = float3(0, 0, 3.4);
    float depth = max(1.2, camera.z - pos.z);
    float2 projected = pos.xy * (2.0 / depth);
    projected.x /= max(0.2, u.aspect);

    // A single geometrically coherent flight. All immutable sites use the
    // same center, scale and roll; the eyes remain physically on the pearl.
    // Metal's reversible frame clock already eases progress. The front
    // optical sweep is authored separately and reveals the real page.
    float progress = clamp(u.expansion, 0.0, 1.0);
    float2 sourceAnchor = float2(u.anchorX * 2.0 - 1.0, 1.0 - u.anchorY * 2.0);
    float2 targetAnchor = float2(u.targetX * 2.0 - 1.0, 1.0 - u.targetY * 2.0);
    float2 physical = float2(max(0.2, u.aspect), 1.0);
    float flight = localRenderer || progress <= 0.0 || progress >= 1.0 ? 0.0 : sin(progress * 3.14159265);
    float side = sourceAnchor.x + targetAnchor.x <= 0.0 ? 1.0 : -1.0;
    float orbScale = mix(u.baseScale, u.targetScale, progress) * (1.0 + 0.32 * flight);
    float2 straightAnchor = mix(sourceAnchor, targetAnchor, progress);
    float2 sweptAnchor = straightAnchor + float2(side * 0.13 / max(0.65, physical.x), 0.10) * flight;
    // Respect the real measured endpoints. During the foreground pass, bend
    // inward if the device/host is narrow, keeping the actual orb intact.
    float2 travelBound = max(float2(0.06), 1.0 - orbScale * 1.08 / physical - 0.025);
    float2 anchor = mix(sweptAnchor, clamp(sweptAnchor, -travelBound, travelBound), flight);
    float sweepRoll = side * flight * (0.16 - 0.24 * progress);
    float2 physicalProjection = projected * physical;
    float2 rotated = float2(
        cos(sweepRoll) * physicalProjection.x - sin(sweepRoll) * physicalProjection.y,
        sin(sweepRoll) * physicalProjection.x + cos(sweepRoll) * physicalProjection.y
    ) / physical;
    const float orbProjectionScale = 1.94;
    float2 orbPosition = anchor + rotated * orbScale * orbProjectionScale;
    // Thinking Orbs-inspired shape, independently drawn in the existing
    // Metal batch: 44 evenly spaced short rounded radial ticks, with the
    // same two real eyes alive in the empty center. No bead cloud, spinner
    // overlay or second sphere. Only interpolation of the actual chat pose
    // enters this state; normal gestures and the full-screen flight cannot.
    const uint thoughtTicks = 44u;
    uint tick = stableIndex % thoughtTicks;
    // 809 is coprime to 44, so exactly one immutable body site represents
    // each radial slot. Eye sites are not eligible and remain actual eyes.
    bool tickLeader = !isEye && stableIndex < thoughtTicks * 809u && stableIndex % 809u == 317u;
    float coalescence = localRenderer ? smoothstep(0.0, 0.92, chatScatter) : 0.0;
    float clock = u.reducedMotion > 0.5 ? 0.0 : t;
    float theta = float(tick) * (6.2831853 / float(thoughtTicks));
    // No bright dot/chase. Two wide, shallow breathing lobes modulate short
    // tick lengths and tint while every slot stays visibly present.
    float tickBreath = 0.5 + 0.32 * sin(theta * 2.0 - clock * 1.68)
        + 0.18 * sin(theta * 3.0 + clock * 1.12);
    float wholeBreath = 0.5 + 0.5 * sin(clock * 1.1);
    float radiusOfRing = 0.66 + 0.028 * wholeBreath
        + 0.012 * sin(theta * 3.0 + clock * 0.65);
    // Arc out and retrace the same path on reversal. Keep all 44 angular
    // gaps equal, including when the two breathing waves meet.
    float petalAngle = theta + 0.34 * sin(coalescence * 3.14159265)
        + 0.070 * sin(clock * 1.12) * coalescence;
    float2 radial = float2(cos(petalAngle), sin(petalAngle));
    if (localRenderer && coalescence > 0.0) {
        if (isEye) {
            // Same native oval-eye vertices and blink/gaze expression;
            // move them together into the transparent center of the ring.
            float2 centralEyes = (orbPosition - anchor) * physical * 0.87;
            centralEyes.y -= 0.105 * orbScale;
            orbPosition = mix(orbPosition, anchor + centralEyes / physical, coalescence);
        } else {
            float2 site = (orbPosition - anchor) * physical;
            float2 outwardRay = site / max(0.001, length(site));
            float2 path = tickLeader ? radial : mix(outwardRay, radial, smoothstep(0.32, 0.52, coalescence));
            float2 thoughtPosition = anchor + path * radiusOfRing * orbScale / physical;
            orbPosition = mix(orbPosition, thoughtPosition, coalescence);
        }
    }
    projected = orbPosition;

    // On the 112pt local renderer, the thinking cloud must have a feathered
    // circular envelope, not be hard-clipped at the square MTKView edges.
    // The full-screen flight stays a single packed, coherently scaled orb.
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

    // Pixel-sized point sprites submit one vertex per site. The same
    // packed shell sites reduce their footprint and travel apart when
    // during local thought; navigation preserves the packed shape; no analytic sphere,
    // painted dot overlay, or opacity crossfade between different bodies.
    // A quiet porcelain-like finish, computed per existing point, not on
    // a separate circular layer. Shade in projected physical coordinates:
    // front/back sites that overlap on screen receive consistent lighting
    // even though the particle renderer does not depth-sort its instances.
    float2 faceCoord = (orbPosition - anchor) * physical / max(0.001, orbScale * 0.88);
    float faceRadius = length(faceCoord);
    float2 radialCoord = faceCoord / max(1.0, faceRadius);
    float3 viewNormal = normalize(float3(radialCoord,
        sqrt(max(0.0, 1.0 - dot(radialCoord, radialCoord)))) + float3(0.0, 0.0, 0.0001));
    float3 softKey = normalize(float3(-0.46 + 0.20 * vitality * sin(t * 0.94), 0.56 + nod, 0.78));
    float diffuse = smoothstep(-0.25, 1.0, dot(viewNormal, softKey));
    float3 porcelain = mix(float3(0.59, 0.64, 0.74), float3(0.91, 0.93, 0.97), diffuse);
    float3 halfVector = normalize(softKey + float3(0.0, 0.0, 1.0));
    float highlight = 0.08 * pow(max(0.0, dot(viewNormal, halfVector)), 12.0);
    porcelain = min(float3(0.985), porcelain + highlight);
    float edgeShade = smoothstep(0.78, 1.03, faceRadius);
    porcelain *= 1.0 - 0.09 * edgeShade;
    // Optional user pigment, passed to every actual point in the same
    // geometry. Material illumination is not a second rendered sphere.
    // Keep pearl exactly for the default (strength zero). For custom
    // choices, lift very dark pigments just enough for the dark oval eyes
    // and preserve hue, depth, broad daylight and a tighter specular lobe.
    float pigmentStrength = clamp(u.moriTintEnabled, 0.0, 1.0);
    float3 pigment = clamp(float3(u.moriTintRed, u.moriTintGreen, u.moriTintBlue),
                           float3(0.0), float3(1.0));
    const float3 contrastWeights = float3(0.2126, 0.7152, 0.0722);
    float pigmentLuma = dot(pigment, contrastWeights);
    float lift = clamp(max(0.16, (0.54 - pigmentLuma) / max(0.0001, 1.0 - pigmentLuma)), 0.0, 1.0);
    float3 softPigment = mix(pigment, float3(1.0), lift);
    float shade = mix(0.82, 0.66, smoothstep(0.55, 0.98, dot(softPigment, contrastWeights)));
    float3 tintedShadow = softPigment * shade;
    float3 tintedLight = mix(softPigment, float3(0.99), 0.30);
    float facingSpec = max(0.0, dot(viewNormal, halfVector));
    float specular = 0.12 * pow(facingSpec, 18.0) + 0.035 * pow(facingSpec, 4.0);
    float3 tintedPearl = min(float3(0.985), mix(tintedShadow, tintedLight, diffuse) + specular);
    tintedPearl *= 1.0 - 0.09 * edgeShade;
    porcelain = mix(porcelain, tintedPearl, pigmentStrength);

    // The same sites separate in their pigment with readable density on
    // either canvas. Default neutral motion retains its original values.
    float detached = thoughtProgress;
    float3 tintedDetached = u.darkBackground > 0.5
        ? mix(softPigment, float3(0.96), 0.12)
        : softPigment * 0.55;
    float3 detachedInk = mix(float3(0.43, 0.48, 0.57), tintedDetached, pigmentStrength);
    float3 bodyColor = mix(porcelain, detachedInk, detached);
    const float3 eyeColor = float3(0.06, 0.07, 0.09);
    float drawableHeight = 720.0 / max(0.001, u.viewportScale);
    // Deliberate overlap in the interior removes the pinholes visible on
    // the real device. The densely sampled silhouette gets a smaller
    // footprint so its antialiased edge stays smooth instead of shaggy.
    float packingRim = smoothstep(0.68, 0.92, length(base.xy) / 0.75);
    float packedRadius = (isEye ? 0.0102 : mix(0.029, 0.018, packingRim)) * orbScale;
    // Sprite length/width morph continuously into a true radial capsule
    // only for the 44 fixed representatives. Followers converge to their
    // own slot and hand off; eyes stay fully visible.
    float tickRadius = mix(0.060, 0.074, tickBreath) * orbScale;
    float tickPresence = tickLeader ? smoothstep(0.045, 0.72, coalescence) : 0.0;
    float radius = max(0.48 * 2.0 / drawableHeight, mix(packedRadius, tickRadius, tickPresence));
    float trailAngle = -petalAngle;
    float handoffEnd = mix(0.32, 0.52, fract(phase * 0.6180339));
    float residual = 1.0 - smoothstep(0.0, handoffEnd, coalescence);
    float coverage = residual * residual;
    float mergedVisibility = (isEye || tickLeader) ? 1.0 : coverage * coverage;
    float density = mix(1.0, isEye ? 1.0 : 0.80 + 0.10 * tickBreath, coalescence) * mergedVisibility;
    float3 ringInk = u.darkBackground > 0.5
        ? mix(float3(0.65, 0.69, 0.76), float3(0.86, 0.88, 0.94), tickBreath)
        : mix(float3(0.38, 0.41, 0.48), float3(0.25, 0.30, 0.37), tickBreath);
    float3 tintedRing = u.darkBackground > 0.5
        ? mix(softPigment, float3(0.98), 0.40)
        : softPigment * 0.42;
    ringInk = mix(ringInk, tintedRing, pigmentStrength * 0.65);
    // The thoughtful center has no filled disk, so adapt actual eye ink
    // independently to either theme while retaining their native shapes.
    float3 thoughtEyeInk = u.darkBackground > 0.5
        ? mix(float3(0.83, 0.86, 0.92), softPigment, pigmentStrength * 0.35)
        : float3(0.11, 0.14, 0.19);
    float3 color = isEye ? mix(eyeColor, thoughtEyeInk, coalescence)
                        : mix(bodyColor, ringInk, tickPresence);

    // A quiet directional sweep passes over the intact pearl, not a
    // second glowing body or a field of emitted particles. Preserve the
    // user's hue and dark eyes and keep the radial symbol exclusive to thought.
    float portalGlow = flight * (0.12 + 0.12 * max(0.0, dot(viewNormal, halfVector)));
    float3 portalInk = mix(float3(0.46, 0.65, 0.88), float3(0.65, 0.55, 0.82),
                            smoothstep(-0.7, 0.8, radialCoord.x));
    float3 tintedPortal = mix(softPigment, float3(0.98), 0.30);
    portalInk = mix(portalInk, tintedPortal, pigmentStrength);
    if (!isEye) color = mix(color, portalInk, portalGlow * 0.30);

    VertexOut out;
    float clipDepth = clamp(0.5 - pos.z * 0.12, 0.0, 1.0);
    out.position = float4(projected, clipDepth, 1.0);
    out.pointSize = density < 0.005 ? 1.0 : max(1.0, radius * drawableHeight);
    out.color = float4(color, density);
    out.trailAngle = trailAngle;
    out.trailAspect = 1.0;
    out.glow = 0.0;
    out.tickShape = tickPresence;
    out.haloInk = mix(float3(0.38, 0.65, 0.98),
                          mix(softPigment, float3(0.98), 0.22), pigmentStrength);
    return out;
}

fragment float4 moriParticleFragment(VertexOut in [[stage_in]], float2 pointCoord [[point_coord]]) {
    float2 uv = pointCoord * 2.0 - 1.0;
    float ca = cos(in.trailAngle);
    float sa = sin(in.trailAngle);
    float2 local = float2(ca * uv.x + sa * uv.y, -sa * uv.x + ca * uv.y);
    local.y /= max(0.1, in.trailAspect);
    // Analytic rounded line segment along the radial sprite's x axis. At
    // tickShape=0 the exact original circle is retained; at 1 the rounded
    // tick is a short capsule, not a stretched blurry ellipse.
    float halfWidth = mix(1.0, 0.26, in.tickShape);
    float capExtent = 1.0 - halfWidth;
    float capsuleR = length(float2(local.x - clamp(local.x, -capExtent, capExtent), local.y)) / max(0.12, halfWidth);
    float r = mix(length(local), capsuleR, in.tickShape);
    float aa = clamp(fwidth(r), 0.012, 0.42);
    float coreEdge = 1.0 / (1.0 + 0.75 * in.glow);
    float core = 1.0 - smoothstep(max(0.0, coreEdge - aa), coreEdge, r);
    float halo = in.glow * 0.30 * exp(-4.0 * r * r) * (1.0 - smoothstep(0.82, 1.0, r));
    float alpha = max(core, halo) * in.color.a;
    if (alpha < 0.005) discard_fragment();
    float3 luminousInk = mix(in.color.rgb, in.haloInk, halo / max(0.001, core + halo));
    return float4(luminousInk, alpha);
}


// Inverse optical mapping of the actual on-screen card. Radial strain
// stretches it along the singularity, tangential compression sends it
// into the orbit, and a differential twist curls the far side behind it.
// RGB sampling separates wavelengths at the moving, warped edges.
// SwiftUI samples have premultiplied alpha. Outside a finite real
// card's raster there is no material. Never clamp a displaced finite
// corner to the edge of its opaque color (the device recording's blocks).
inline half4 moriOpticalSample(SwiftUI::Layer layer, float2 point, float2 lo, float2 hi,
                                bool transparentEdges) {
    if (transparentEdges && (any(point < lo) || any(point > hi))) return half4(0.0);
    return layer.sample(clamp(point, lo, hi));
}

[[ stitchable ]] half4 moriCardSuction(
    float2 position, SwiftUI::Layer layer,
    float progress, float phase, float2 inward, float2 overscan, float4 bounds
) {
    float p = clamp(progress, 0.0, 1.0);
    float2 center = bounds.xy + bounds.zw * 0.5;
    float2 ext = max(float2(1.0), bounds.zw * 0.5 - overscan);
    inward = normalize(inward + float2(1e-5, 0.0));
    float2 tangent = float2(-inward.y, inward.x);
    float2 d = position - center;
    float x = dot(d, inward);
    float y = dot(d, tangent);
    float pulse = sin(M_PI_F * p);
    float contraction = max(0.018, pow(1.0 - p, 1.35));
    float stretch = contraction * (1.0 + 2.30 * pulse);
    float squeeze = contraction * (1.0 - 0.62 * pulse);
    float span = max(1.0, length(ext));
    // A continuous hook-like tide; sampling the inverse removes any
    // polygon or circular silhouette left by a post-warp clipping mask.
    float curve = 0.42 * pulse * span;
    float u = x / stretch;
    float v = (y - curve * (u / span) * (u / span) * (u < 0.0 ? -1.0 : 1.0)) / squeeze;
    float spin = (0.64 * pulse + phase * 0.75 * p)
        * clamp(1.0 - length(float2(u, v)) / (span * 2.0), 0.0, 1.0);
    float cs = cos(spin), sn = sin(spin);
    float2 base = center + inward * (u * cs - v * sn)
                         + tangent * (u * sn + v * cs);
    // Discard only outside the actual sampled tile plus the dispersion halo.
    // SwiftUI provides the matching per-axis output extent and sampling budget.
    if (any(abs(base - center) > ext + 7.0)) return half4(0.0);
    float split = min(4.8, (2.4 + 3.2 * p) * pulse);
    float2 lo = bounds.xy + 0.5;
    float2 hi = max(lo, bounds.xy + bounds.zw - 0.5);
    if (any(base < lo - 6.0) || any(base > hi + 6.0)) return half4(0.0);
    half4 central = moriOpticalSample(layer, base, lo, hi, true);
    half4 warm = moriOpticalSample(layer, base + tangent * split + inward * (split * 0.38), lo, hi, true);
    half4 cool = moriOpticalSample(layer, base - tangent * split - inward * (split * 0.38), lo, hi, true);
    half alpha = max(central.a, max(warm.a, cool.a) * half(0.72));
    half3 rgb = half3(warm.r, central.g, cool.b) * half(0.76) + central.rgb * half(0.24);
    // Preserve premultiplied alpha through the optical fringe.
    return half4(min(rgb, half3(alpha)), alpha);
}

// A compact gravitational lens shared by the actual theme backdrop and each
// rasterizable health tile. Native glass/MTKView are kept in their own live
// hierarchy, not sampled as if they were bitmap layers.
[[ stitchable ]] half4 moriPortalLens(
    float2 position, SwiftUI::Layer layer,
    float2 origin, float radius, float energy, float phase, float transparentTile, float4 b
) {
    float2 d = position - origin;
    float r = max(1.0, length(d));
    float2 n = d / r;
    float2 t = float2(-n.y, n.x);
    float band = (r - radius) / 64.0;
    float pulse = exp(-band * band) * energy;
    float2 displacement = (n * (21.0 + 5.0 * sin(phase * 6.0)) + t * 7.0) * pulse;
    float2 source = position + displacement;
    float2 split = (n * 3.2 + t * 1.5) * pulse;
    float2 lo = b.xy + 0.5, hi = max(lo, b.xy + b.zw - 0.5);
    bool finiteTile = transparentTile > 0.5;
    half4 middle = moriOpticalSample(layer, source, lo, hi, finiteTile);
    half4 warm = moriOpticalSample(layer, source + split, lo, hi, finiteTile);
    half4 cool = moriOpticalSample(layer, source - split, lo, hi, finiteTile);
    half4 softA = moriOpticalSample(layer, source + t * 4.0 * pulse, lo, hi, finiteTile);
    half4 softB = moriOpticalSample(layer, source - t * 4.0 * pulse, lo, hi, finiteTile);
    half3 refracted = half3(warm.r, middle.g, cool.b);
    refracted = mix(refracted, (softA.rgb + 2.0h * middle.rgb + softB.rgb) * 0.25h, half(pulse * 0.45));
    half3 tint = mix(half3(0.42, 0.62, 0.86), half3(0.63, 0.49, 0.76), half(smoothstep(-0.7, 0.8, n.x))) * middle.a;
    half edge = half(exp(-band * band * 1.8) * energy * 0.12);
    return half4(min(mix(refracted, tint, edge), half3(middle.a)), middle.a);
}

// Premultiplied optical emission locked to the same front as the page lens.
// Signed distance keeps the cyan/yellow wake inside the moving white crest.
[[ stitchable ]] half4 moriPrismFront(float2 position, half4 sourceColor,
    float2 origin, float radius, float span, float progress) {
    float2 delta = position - origin;
    float d = length(delta);
    float x = (d - radius) / max(1.0, span);
    if (x < -1.65 || x > 0.68) return half4(0.0h);
    float envelope = smoothstep(0.0, 0.14, progress)
        * (1.0 - smoothstep(0.66, 0.995, progress))
        * smoothstep(0.0, 0.88, radius / span);
    float2 axis = delta / max(1.0, d);
    float variation = sin(5.0 * axis.x + 2.6 * axis.y + progress * 6.0);
    x += variation * 0.026;
    float core = exp(-x*x*220.0);
    float cyan = exp(-((x + 0.15) * (x + 0.15)) * 48.0);
    float gold = exp(-((x + 0.39 + 0.045 * variation) * (x + 0.39 + 0.045 * variation)) * 14.0);
    float rose = exp(-((x + 0.76) * (x + 0.76)) * 5.0);
    float violet = exp(-((x - 0.085) * (x - 0.085)) * 22.0);
    float3 ink = float3(0.95, 0.12, 0.53);
    ink = mix(ink, float3(1.0, 0.54, 0.14), smoothstep(-0.94, -0.43, x));
    ink = mix(ink, float3(1.0, 0.98, 0.25), gold);
    ink = mix(ink, float3(0.08, 1.0, 1.0), smoothstep(-0.34, -0.14, x));
    ink = mix(ink, float3(0.76, 0.22, 1.0), smoothstep(-0.05, 0.12, x));
    ink = mix(ink, float3(1.0, 0.995, 1.0), min(1.0, 1.24 * core));
    float alpha = min(0.975, core + 0.86 * cyan + 0.72 * gold + 0.36 * rose + 0.50 * violet);
    alpha *= envelope * float(sourceColor.a);
    return half4(half3(ink * alpha), half(alpha));
}

// Sample the overscanned photo, never the controls. The second pass
// runs along lines of constant radius, preserving the first pass.
[[ stitchable ]] half4 focusEdgeGaussian(float2 pos, SwiftUI::Layer layer,
    float startY, float height, float top, float horizontal, float4 bounds) {
    float v = clamp((pos.y - startY) / max(1.0, height), 0.0, 1.0);
    float amount = smoothstep(0.0, 1.0, top > 0.5 ? 1.0 - v : v);
    if (amount < 0.001) return layer.sample(pos);
    float2 axis = horizontal > 0.5 ? float2(1,0) : float2(0,1);
    float2 stepVector = axis * (amount * 3.0);
    float2 lo = bounds.xy + 0.5;
    float2 hi = max(lo, bounds.xy + bounds.zw - 0.5);
    float4 sum = float4(layer.sample(pos));
    float norm = 1.0;
    for (int k = 1; k <= 8; ++k) {
        float weight = exp(-float(k*k) / 24.5);
        float2 offset = float(k) * stepVector;
        sum += weight * (float4(layer.sample(clamp(pos + offset, lo, hi)))
                      + float4(layer.sample(clamp(pos - offset, lo, hi))));
        norm += 2.0 * weight;
    }
    return half4(sum / norm);
}

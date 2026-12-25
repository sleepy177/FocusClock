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
    float t = u.time;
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
    float chatProgress = clamp(moriDampedSpring(chatAge), 0.0, 1.0);
    // Real movement releases every site; settled appearance is fully
    // magnetically locked. Fullscreen movement uses the same bloom field.
    float scatter = max(mix(u.chatScatterFrom, u.chatScatterTo, chatProgress), u.actionRelease);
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
    float thoughtProgress = smoothstep(0.08, 0.82, particleMode);
    uint stableIndex = uint(round(phase / 0.137));
    float packedFlow = particleMode;
    // Cancellation eases the orb back into a quiet, compact pose.
    float cancelled = u.chat == 4.0 ? 1.0 : 0.0;
    float actionKick = exp(-4.8 * actionAge) * sin(actionAge * 13.0);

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
    float squash = 1.0 + active * 0.022 * sin(t * 1.8)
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
        // The original oval eyes are rotated by the mood delta, not
        // replaced by separate expression sprites.
        float eyeRotation = eyeAnglePose + eyeSide * eyeAsymmetryPose * 0.32;
        float rotatedEyeX = localX * cos(eyeRotation) - localY * sin(eyeRotation);
        float rotatedEyeY = localX * sin(eyeRotation) + localY * cos(eyeRotation);
        float eyeWidth = eyeWidthPose * (1.0 + curious * 0.13 + expansionExpression * 0.10);
        float eyeHeight = eyeHeightPose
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
    float particleDelay = fract(phase * 0.6180339) * 0.055;
    float localProgress = clamp((progress - particleDelay) / (1.0 - particleDelay), 0.0, 1.0);
    // Occupy the entire screen for a short interval at the midpoint.
    // Multiplying an early reassembly with a sine bloom previously meant
    // that the field never actually reached all four viewport corners.
    float release = smoothstep(0.015, 0.34, localProgress);
    float returnToOrb = smoothstep(0.68, 0.99, localProgress);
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

    // Low-discrepancy destinations cover the viewport evenly even after
    // adaptive instance selection. Unlike independent random hashes, no
    // sparse corner or dense vertical band appears at full displacement.
    // The small ripple/twist below animates a position, not a black-hole object.
    float site = float(stableIndex) + 0.5;
    float2 field = fract(site * float2(0.754877666, 0.569840296)) * 2.24 - 1.12;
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
    float edgeWeight = 1.0 - smoothstep(0.17, 0.70, fieldRadius);
    float fieldTwist = bloom * edgeWeight * (0.22 + min(0.35, gravity * 0.10)
        + 0.09 * sin(t * 0.62 + phase));
    float2 rippledField = fieldOffset + fieldDirection * ripple
        + fieldTangent * tangentialWave;
    float2 swirledField = float2(
        cos(fieldTwist) * rippledField.x - sin(fieldTwist) * rippledField.y,
        sin(fieldTwist) * rippledField.x + cos(fieldTwist) * rippledField.y
    ) / physical + anchor;

    const float orbProjectionScale = 1.94;
    float orbScale = mix(u.baseScale, u.targetScale, anchorProgress);
    float2 orbPosition = anchor + rotated * orbScale * orbProjectionScale;
    // The owner rejected a cloud of tens of thousands of tiny points on a
    // small avatar. Each existing site now physically travels into one of
    // 60 calm, much larger beads on three evolving orbital bands. No new
    // spinner or separate opaque core is introduced. Group members remain
    // in the same immutable GPU batch and unpack back to their own sites.
    bool localRenderer = u.baseScale > 0.9 && u.targetScale > 0.9;
    const uint thoughtGroups = 60u;
    uint group = stableIndex % thoughtGroups;
    // The first 60 Fibonacci samples form a tiny polar cap. Instead, walk
    // the full shell at a near-golden angular interval. 611 is coprime to 60,
    // so each orbit slot still has exactly one representative, never an eye.
    bool groupLeader = stableIndex < thoughtGroups * 611u && stableIndex % 611u == 407u;
    // Use the full spring travel, not a second narrow easing window that
    // collapses the entire release into just a couple of display frames.
    float coalescence = localRenderer ? smoothstep(0.0, 0.92, particleMode) : 0.0;
    float groupDepth = 0.5;
    if (localRenderer && coalescence > 0.0) {
        float clock = u.reducedMotion > 0.5 ? 0.0 : t;
        float band = float(group / 20u) - 1.0;
        float slot = float(group % 20u);
        float theta = slot * (6.2831853 / 20.0) + band * 0.38
            + clock * (0.40 + band * 0.07);
        float latitude = band * 0.42 + 0.065 * sin(theta * 2.0 - clock * 0.55 + band);
        float ring = sqrt(max(0.0, 1.0 - latitude * latitude));
        float3 bead = float3(cos(theta) * ring, latitude, sin(theta) * ring);
        float tilt = 0.56 + 0.10 * sin(clock * 0.48);
        float2 route = float2(bead.x, bead.y * cos(tilt) - bead.z * sin(tilt));
        float depth = bead.y * sin(tilt) + bead.z * cos(tilt);
        groupDepth = 0.5 + 0.5 * clamp(depth, -1.0, 1.0);
        float turn = 0.22 * sin(clock * 0.37);
        route = float2(cos(turn) * route.x - sin(turn) * route.y,
                       sin(turn) * route.x + cos(turn) * route.y);
        float breathing = 0.74 + 0.025 * sin(clock * 1.5);
        route *= breathing * (0.95 + 0.10 * groupDepth);
        float2 thoughtPosition = anchor + route / physical;
        orbPosition = mix(orbPosition, thoughtPosition, coalescence);
    }
    // The full-screen field is rectangular only while it actually occupies
    // the viewport. A direct linear contraction of that rectangle produces a
    // narrow portrait-shaped curtain during recapture. Map the SAME stable
    // sites through a continuous square-to-disc transform in physical
    // coordinates during release/recapture, then blend to the unmodified
    // viewport field at full displacement. No clipping, extra particles,
    // texture, opacity substitution or change to the endpoint anchors.
    float2 travellingField = swirledField;
    if (bloom > 0.0 && bloom < 0.92) {
        float2 squareSite = clamp(field / 1.12, float2(-1.0), float2(1.0));
        float2 discSite = squareSite * sqrt(max(float2(0.0), 1.0 - 0.5 * squareSite.yx * squareSite.yx));
        float discRadius = 0.88 * max(physical.x, physical.y);
        float discAngle = bloom * (0.18 + 0.10 * sin(phase));
        float2 discSwirl = float2(
            cos(discAngle) * discSite.x - sin(discAngle) * discSite.y,
            sin(discAngle) * discSite.x + cos(discAngle) * discSite.y
        );
        float2 roundedField = anchor + discSwirl * discRadius / physical;
        float rectangularCoverage = smoothstep(0.44, 0.92, bloom);
        travellingField = mix(roundedField, swirledField, rectangularCoverage);
    }
    projected = mix(orbPosition, travellingField, bloom);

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

    // Pixel-sized point sprites submit one vertex per site. The same
    // packed shell sites reduce their footprint and travel apart when
    // thinking or entering/exiting the conversation; no analytic sphere,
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
    float3 softKey = normalize(float3(-0.46, 0.56, 0.78));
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
    float detached = max(thoughtProgress, smoothstep(0.06, 0.65, bloom));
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
    // At full thought every aggregate has a readable ~3–4 point core at
    // the local avatar size, rather than the former ~one-pixel noise.
    float thoughtRadius = mix(0.022, 0.035, groupDepth) * orbScale;
    float travelRadius = (1.00 + 0.60 * (0.5 + 0.5 * sin(phase * 0.61 + t))) * 2.0 / drawableHeight;
    float beadPresence = groupLeader ? smoothstep(0.0, 0.55, coalescence) : coalescence;
    float radius = mix(packedRadius, thoughtRadius, beadPresence);
    radius = mix(radius, travelRadius, bloom);
    radius = max(0.48 * 2.0 / drawableHeight, radius);
    float trailStretch = 1.0 + 0.52 * bloom;
    float trailAngle = atan2(fieldTangent.y, fieldTangent.x);
    float waveBand = 0.5 + 0.5 * cos(ringPhase);
    float eyeDissolve = max(thoughtProgress, smoothstep(0.08, 0.55, bloom));
    // Avoid carrying thousands of high-contrast eye samples across the face.
    eyeDissolve = max(eyeDissolve, smoothstep(0.0, 0.16, coalescence));
    float3 color = isEye ? mix(eyeColor, bodyColor, eyeDissolve) : bodyColor;
    // Hundreds of moving sites overlap per group with source-over blending.
    // A small linear fade is still effectively opaque. Stagger the handoff by
    // immutable phase, not frame time, so the same paths reverse on return.
    // At 0.48 even the latest follower is below the fragment cutoff of 0.005.
    float handoffEnd = mix(0.48, 0.72, fract(phase * 0.6180339));
    float residual = 1.0 - smoothstep(0.0, handoffEnd, coalescence);
    float coverage = residual * residual;
    float mergedVisibility = groupLeader ? 1.0 : coverage * coverage;
    float density = mix(1.0, mix(0.78, 1.0, groupDepth), coalescence) * mergedVisibility;
    density *= mix(1.0, 0.48 + 0.52 * pow(waveBand, 1.4), bloom);
    // Quiet Siri-inspired cool illumination, with contrast on either canvas.
    // The soft halo is emitted by the actual same bead point sprite.
    float3 thoughtInk = u.darkBackground > 0.5
        ? mix(float3(0.38, 0.63, 0.93), float3(0.73, 0.83, 1.0), groupDepth)
        : mix(float3(0.26, 0.36, 0.62), float3(0.08, 0.28, 0.67), groupDepth);
    float3 tintedThought = u.darkBackground > 0.5
        ? mix(softPigment, float3(0.98), 0.24 + 0.20 * groupDepth)
        : softPigment * mix(0.52, 0.44, groupDepth);
    thoughtInk = mix(thoughtInk, tintedThought, pigmentStrength);
    color = mix(color, thoughtInk, beadPresence);
    float beadGlow = groupLeader ? beadPresence * (0.55 + 0.20 * groupDepth) : 0.0;
    // Full-space entry uses the same particles, lit by a narrow optical
    // band. Keep the monochrome resting sphere and existing coverage.
    float portalGlow = bloom * smoothstep(0.66, 1.0, waveBand);
    float3 portalInk = mix(float3(0.30, 0.56, 0.88), float3(0.58, 0.48, 0.81),
                           0.5 + 0.5 * sin(ringPhase * 0.64));
    float portalPhase = 0.5 + 0.5 * sin(ringPhase * 0.64);
    float3 tintedPortal = mix(softPigment * 0.72, mix(softPigment, float3(0.98), 0.35), portalPhase);
    portalInk = mix(portalInk, tintedPortal, pigmentStrength);
    color = mix(color, portalInk, portalGlow * 0.68);
    beadGlow = max(beadGlow, portalGlow * 0.30);

    VertexOut out;
    float clipDepth = clamp(0.5 - pos.z * 0.12, 0.0, 1.0);
    out.position = float4(projected, clipDepth, 1.0);
    out.pointSize = density < 0.005 ? 1.0 : max(1.0, radius * drawableHeight * trailStretch * (1.0 + 0.75 * beadGlow));
    out.color = float4(color, density);
    out.trailAngle = trailAngle;
    out.trailAspect = (1.0 - 0.12 * bloom) / trailStretch;
    out.glow = beadGlow;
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
    float r = length(local);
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
[[ stitchable ]] half4 moriCardSuction(
    float2 position, SwiftUI::Layer layer,
    float progress, float phase, float2 inward, float overscan, float4 bounds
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
    // Do not advertise more displacement than the caller's sampling budget.
    if (any(abs(base - position) > 370.0)) return half4(0.0);
    float split = min(4.8, (2.4 + 3.2 * p) * pulse);
    float2 lo = bounds.xy + 0.5;
    float2 hi = max(lo, bounds.xy + bounds.zw - 0.5);
    if (any(base < lo - 6.0) || any(base > hi + 6.0)) return half4(0.0);
    half4 central = layer.sample(clamp(base, lo, hi));
    half4 warm = layer.sample(clamp(base + tangent * split + inward * (split * 0.38), lo, hi));
    half4 cool = layer.sample(clamp(base - tangent * split - inward * (split * 0.38), lo, hi));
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
    float2 origin, float radius, float energy, float phase, float4 b
) {
    float2 d = position - origin;
    float r = max(1.0, length(d));
    float2 n = d / r;
    float2 t = float2(-n.y, n.x);
    float band = (r - radius) / 46.0;
    float pulse = exp(-band * band) * energy;
    float2 displacement = (n * (18.0 + 6.0 * sin(phase * 6.0)) + t * 9.0) * pulse;
    float2 source = position + displacement;
    float2 split = (n * 2.8 + t * 1.4) * pulse;
    float2 lo = b.xy + 0.5, hi = max(lo, b.xy + b.zw - 0.5);
    half4 middle = layer.sample(clamp(source, lo, hi));
    half4 warm = layer.sample(clamp(source + split, lo, hi));
    half4 cool = layer.sample(clamp(source - split, lo, hi));
    half3 refracted = half3(warm.r, middle.g, cool.b);
    half3 sheen = half3(0.48, 0.67, 0.98) * middle.a;
    half edge = half(exp(-band * band * 7.0) * energy * 0.15);
    return half4(min(mix(refracted, sheen, edge), half3(middle.a)), middle.a);
}

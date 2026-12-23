# DistortionWavesKit (vendored source)
Source: https://github.com/Jakubantalik/Libraries.dev/tree/main/packages/distortion-waves/ports/ios/DistortionWavesKit
Verified source tree: 3c1c839d49f8505ad79d8006c127795291322afb. MIT license, Copyright (c) 2026 Jakub Antalik, see LICENSE.
The native SwiftUI/Metal sources are supplied offline. The only vendor code adaptation is replacing SwiftPM's generated Bundle.module references with ShaderLibrary.default because XcodeGen compiles the Metal file directly into the FocusClock target. The app integrates the wave front, animated rim, sparks and lens in MoriWaveTransition.swift; live UIKit and MTKView layers are deliberately not sampled by the shader. No web view or remote assets are used.

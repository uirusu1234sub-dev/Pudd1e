// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — full-screen warp for the Pudd1eShare and
// camera-read effects. The whole effect scene, not only
// the grains inside a frame, twists and is sucked toward
// the centre on the sending side; a negative strength
// reverses the mapping so the scene streams back out on
// the receiving side and after a camera read.
#include <metal_stdlib>
using namespace metal;

[[ stitchable ]]
float2 pudd1eScreenWarp(float2 position, float2 size,
                        float strength, float time) {
    float2 center = size * 0.5;
    float2 delta = position - center;
    float minDimension = max(min(size.x, size.y), 1.0);
    float2 normalized = delta / minDimension;
    float radius = length(normalized);

    // Strongest around the core, still clearly present at
    // the corners, so the edges of the screen bend too.
    float falloff = 1.0 / (1.0 + 1.65 * radius * radius);
    // Gentle pulse and ripple only: the strength itself is
    // eased and phase-blended on the Swift side, so nothing
    // here may introduce a sudden change.
    float pulse = 1.0 + 0.055 * sin(time * 4.6 - radius * 6.0);
    float ripple = 0.028 * sin(radius * 16.0 - time * 6.5)
        * falloff;
    float amount = clamp(strength, -0.85, 1.0);

    // A positive amount samples farther from the centre
    // than the destination pixel, so the pictured screen
    // itself collapses inward. A negative amount samples
    // nearer the centre, so it opens back outward.
    float scale = 1.0 + amount * (0.92 * falloff * pulse
                                  + ripple);
    scale = max(scale, 0.18);

    float twist = amount * (0.22 + 0.95 * falloff);
    float cosine = cos(twist);
    float sine = sin(twist);
    float2 rotated = float2(
        delta.x * cosine - delta.y * sine,
        delta.x * sine + delta.y * cosine);
    return center + rotated * scale;
}

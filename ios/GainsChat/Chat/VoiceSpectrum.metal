#include <metal_stdlib>
using namespace metal;

struct SpectrumUniforms {
    float4 metrics; // xy resolution, z time, w level
    float4 tint;    // rgb primary color, w reduce motion
};

struct SpectrumVaryings {
    float4 position [[position]];
};

static float pingPong(float time, float oneWaySeconds) {
    float phase = time / max(oneWaySeconds, 0.001);
    float leg = fract(phase);
    float goingRight = fmod(floor(phase), 2.0) < 0.5;
    return goingRight ? leg : 1.0 - leg;
}

static float wallSplash(float across, float crest, float amount) {
    float nearWall = smoothstep(0.24, 0.02, min(crest, 1.0 - crest));
    float onLeft = step(crest, 0.5);
    float along = onLeft > 0.5 ? across : 1.0 - across;
    // The sheet against the wall climbs. It thins within a few columns, then falls off.
    float cascade = exp(-along * along / 0.0011);
    return nearWall * cascade * amount;
}

vertex SpectrumVaryings voice_spectrum_vertex(uint vertexID [[vertex_id]]) {
    float2 positions[3] = {
        float2(-1.0, -1.0),
        float2(3.0, -1.0),
        float2(-1.0, 3.0)
    };
    SpectrumVaryings out;
    out.position = float4(positions[vertexID], 0.0, 1.0);
    return out;
}

fragment float4 voice_spectrum_fragment(SpectrumVaryings in [[stage_in]],
                                        constant SpectrumUniforms &uniforms [[buffer(0)]]) {
    float2 resolution = uniforms.metrics.xy;
    float time = uniforms.metrics.z;
    float level = uniforms.metrics.w;
    if (resolution.x < 1.0 || resolution.y < 1.0) {
        return float4(0.0);
    }

    float amplitude = saturate(level);
    // Fine squares across the bar. The stack stays in the bottom band.
    float pitch = clamp(resolution.x / 100.0, 7.0, 11.0);
    float2 pixel = in.position.xy;
    float fromBottom = resolution.y - pixel.y;
    float col = floor(pixel.x / pitch);
    float row = floor(fromBottom / pitch);
    float columns = max(resolution.x / pitch, 1.0);
    float across = saturate((col + 0.5) / columns);

    float motionTime = uniforms.tint.w > 0.5 ? 0.0 : time;
    // Constant speed across the bar, then a reverse at the wall. No acceleration through the middle.
    float ping = pingPong(motionTime, 7.6);
    float packet = exp(-pow(across - ping, 2.0) / 0.016);
    float body = saturate(packet);
    float splash = wallSplash(across, ping, packet);
    // The body stays between one and three squares. Only the water on the wall climbs higher, then falls back.
    float oceanRows = 1.0 + 2.0 * body + 4.4 * splash;
    float crestLight = saturate(body + splash);
    float hill = pow(sin(across * M_PI_F), 0.9);
    float crest = mix(2.05, 5.1, amplitude);
    float activeRows = max(1.0, mix(1.0, crest, hill) * (0.92 + 0.08 * body));
    float rows = mix(oceanRows, activeRows, smoothstep(0.0, 0.4, amplitude));
    float columnTop = rows * pitch;
    if (fromBottom > columnTop + pitch) { return float4(0.0); }

    float2 center = (float2(col, row) + 0.5) * pitch;
    float2 delta = float2(pixel.x, fromBottom) - center;
    float square = (row + 0.5 < rows) ? step(max(abs(delta.x), abs(delta.y)), pitch * 0.33) : 0.0;
    float above = max(fromBottom - columnTop, 0.0);
    float acrossCell = fract(pixel.x / pitch) - 0.5;
    float haze = exp(-acrossCell * acrossCell * 18.0) * exp(-above / (pitch * 0.42));
    haze *= 0.16 + 0.14 * amplitude;
    if (square < 0.5 && haze < 0.02) { return float4(0.0); }

    float presence = mix(0.4 + 0.28 * crestLight, 1.0, amplitude);
    float alpha = square * presence + haze * (1.0 - square);
    return float4(uniforms.tint.rgb, saturate(alpha));
}

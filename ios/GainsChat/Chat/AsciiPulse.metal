#include <metal_stdlib>
using namespace metal;

struct PulseUniforms {
    float4 metrics; // xy resolution, z time, w style (0 reveal, 2 ambient, 3 logged set)
    float4 tint;    // rgb primary color, w reduce motion
    float2 card;    // display scale, logged-set duration
};

struct PulseVaryings {
    float4 position [[position]];
};

vertex PulseVaryings ascii_pulse_vertex(uint vertexID [[vertex_id]]) {
    float2 positions[3] = {
        float2(-1.0, -1.0),
        float2(3.0, -1.0),
        float2(-1.0, 3.0)
    };
    PulseVaryings out;
    out.position = float4(positions[vertexID], 0.0, 1.0);
    return out;
}

// Crest climbs from below the card to past the top over the first 45% of the reveal.
// Keep the 2.2s duration in step with AsciiPulseStyle.revealDuration.
static float reveal_progress(float time) {
    return saturate(time / 2.2);
}

static float reveal_crest(float t, float u) {
    float climb = smoothstep(0.0, 0.45, t);
    float front = mix(-0.08, 1.20, climb);
    float arc = max(sin(u * M_PI_F), 0.0);
    return front + 0.16 * arc;
}

// Ordered thresholds keep neighboring squares locked to the same lattice as the
// wave passes. Sparse areas resolve into diagonals, then into a solid grid.
static float bayer_rank(uint2 cell) {
    const uint rank[4] = {0, 2, 3, 1};
    uint value = 0;
    for (uint bit = 0; bit < 3; ++bit) {
        uint2 pair = (cell >> bit) & 1u;
        value = 4u * value + rank[pair.x + 2u * pair.y];
    }
    return (float(value) + 0.5) / 64.0;
}

static float gaussian(float offset, float width) {
    float x = offset / width;
    return exp(-0.5 * x * x);
}

static float4 logged_set_pulse(float2 pixel, constant PulseUniforms &uniforms,
                               texture2d<float> content) {
    constexpr sampler imageSampler(filter::linear, address::clamp_to_edge);
    float2 size = uniforms.metrics.xy;
    float2 uv = pixel / size;
    float time = uniforms.metrics.z;
    float finish = uniforms.card.y;
    float4 original = content.sample(imageSampler, uv);
    if (time >= finish || original.a < 0.001) { return float4(0.0); }

    float scale = uniforms.card.x;
    float pitch = 3.2 * scale;
    float2 cell = floor(pixel / pitch);
    float2 center = (cell + 0.5) * pitch;
    float2 gridUV = center / size;
    float2 offset = abs(pixel - center);
    float square = 1.0 - smoothstep(0.33 * pitch, 0.33 * pitch + 1.0, max(offset.x, offset.y));
    float threshold = bayer_rank(uint2(cell));

    // Charge the bottom rows, then send a broad elliptical front upwards.
    // Evaluate coverage per cell so the front switches on whole squares.
    float charge = smoothstep(0.02, 0.43, time) * (1.0 - smoothstep(0.52, 0.76, time));
    float foot = smoothstep(0.56, 0.98, gridUV.y);
    float2 origin = float2(0.50, 1.36);
    float2 axes = float2(1.65, 1.0);
    float radius = 0.53 + 1.63 * smoothstep(0.35, 1.39, time);
    float ripple = 0.025 * sin(8.0 * gridUV.x + 2.0 * gridUV.y - 2.2 * time);
    float distanceToFront = length((gridUV - origin) * axes) - radius + ripple;
    float waveOn = smoothstep(0.44, 0.60, time);
    float wave = gaussian(distanceToFront, 0.20) * waveOn;
    float crest = gaussian(distanceToFront, 0.061) * waveOn;

    float density = max(0.51 * foot * charge, wave);
    float ink = square * smoothstep(threshold - 0.025, threshold + 0.025, density)
                       * smoothstep(0.0, 0.065, density);

    // The lettering shifts vertically, then bends radially at the crest.
    // Sample continuously for type and at cell centers for the dithered imprint.
    float localWave = gaussian(length((uv - origin) * axes) - radius, 0.18) * waveOn;
    float pull = smoothstep(0.05, 0.34, time) * (1.0 - smoothstep(0.50, 0.74, time));
    // Let the text glide home after the blue wave clears, before revealing the live card.
    float waveFade = 1.0 - smoothstep(0.90, 1.0, time);
    float returnEnd = finish - 0.10;
    float displacement = 1.0 - smoothstep(0.90, returnEnd, time);
    float spread = smoothstep(0.78, 0.90, time);
    float2 direction = normalize((uv - origin) * axes);
    float2 drift = (direction * (0.060 * localWave + 0.030 * spread) - float2(0.0, 0.031 * pull))
                   * displacement * size.y / size;
    float pixelation = max(charge * foot, wave * 0.84) * waveFade;
    float2 sampleUV = mix(uv, gridUV, pixelation) + drift;
    float4 sampled = content.sample(imageSampler, sampleUV);
    float3 base = sampled.rgb / max(sampled.a, 0.001);
    float3 originalRGB = original.rgb / max(original.a, 0.001);
    float light = dot(originalRGB, float3(0.2126, 0.7152, 0.0722));
    float highlight = crest * mix(0.30, 0.08, smoothstep(0.52, 0.90, light));
    float3 pigment = mix(uniforms.tint.rgb, float3(1.0), highlight);
    float3 rgb = mix(base, pigment, ink * waveFade * (0.75 + 0.23 * crest));
    float opacity = 1.0 - smoothstep(returnEnd, finish, time);
    return float4(rgb, opacity * original.a);
}

fragment float4 ascii_pulse_fragment(PulseVaryings in [[stage_in]],
                                     constant PulseUniforms &uniforms [[buffer(0)]],
                                     texture2d<float> content [[texture(0)]]) {
    float2 resolution = uniforms.metrics.xy;
    float time = uniforms.metrics.z;
    float style = uniforms.metrics.w;
    if (uniforms.tint.w > 0.5 || resolution.x < 1.0 || resolution.y < 1.0) {
        return float4(0.0);
    }

    if (style > 2.5) { return logged_set_pulse(in.position.xy, uniforms, content); }

    float2 pixel = in.position.xy;

    if (style < 0.5) {
        float pitch = clamp(min(resolution.x, resolution.y) / 22.0, 4.0, 8.0);
        float fromBottom = resolution.y - pixel.y;
        float col = floor(pixel.x / pitch);
        float row = floor(fromBottom / pitch);
        float2 center = (float2(col, row) + 0.5) * pitch;
        float2 delta = float2(pixel.x, fromBottom) - center;
        float square = step(max(abs(delta.x), abs(delta.y)), pitch * 0.34);
        float hash = fract(sin(col * 127.1 + row * 311.7) * 43758.5453);
        float u = saturate(pixel.x / resolution.x);
        float v = saturate(fromBottom / resolution.y);

        float t = reveal_progress(time);
        float crest = reveal_crest(t, u);
        float fromCrest = v - crest;
        float settle = 1.0 - smoothstep(0.42, 0.62, t);
        float influence = exp(-pow(fromCrest / 0.40, 2.0)) * smoothstep(-0.14, 0.02, fromCrest);
        float push = 0.11 * influence * settle;

        constexpr sampler imageSampler(filter::linear, address::clamp_to_edge);
        float2 uv = float2(u, pixel.y / resolution.y);
        float4 base = content.sample(imageSampler, uv + float2(0.0, push));

        float band = exp(-pow((crest - v) / 0.055, 2.0));
        float covered = 1.0 - smoothstep(crest - 0.012, crest + 0.02, v);
        float centerDist = length(float2((u - 0.5) * 1.2, (v - 0.5) * 1.35));
        float clearMiddle = smoothstep(0.45, 0.70, t);
        float keep = 1.0 - clearMiddle * (1.0 - smoothstep(0.22, 0.85, centerDist));
        float fade = 1.0 - smoothstep(0.70, 1.0, t);
        float field = covered * keep * step(hash, 0.72) * 0.9;
        float crestDots = band * step(hash, 0.98);
        float dotAlpha = square * fade * max(field, crestDots);

        float3 baseRGB = base.rgb / max(base.a, 0.001);
        float3 straight = base.a < 0.01 ? uniforms.tint.rgb : mix(baseRGB, uniforms.tint.rgb, dotAlpha);
        float alpha = base.a + (1.0 - base.a) * dotAlpha;
        return float4(straight, saturate(alpha));
    }

    // Scale-aware, anti-aliased radial Bayer vignette for ambient empty states.
    float scale = max(uniforms.card.x, 1.0);
    float pitch = 4.0 * scale;
    float2 cell = floor(pixel / pitch);
    float2 center = (cell + 0.5) * pitch;
    float2 uv = center / resolution;
    float2 offset = abs(pixel - center);
    float square = 1.0 - smoothstep(0.30 * pitch, 0.30 * pitch + 1.0, max(offset.x, offset.y));
    if (square < 0.001) { return float4(0.0); }

    float vignette = 1.0 - smoothstep(0.16, 0.50, length(uv - 0.5));
    if (vignette < 0.001) { return float4(0.0); }

    float breathe = 0.5 + 0.5 * sin(time * 1.15 + uv.x * 4.8 + uv.y * 3.6);
    float density = vignette * mix(0.26, 0.68, breathe);
    float threshold = bayer_rank(uint2(cell));
    float lit = smoothstep(threshold - 0.04, threshold + 0.04, density)
              * smoothstep(0.0, 0.08, density);
    float alpha = square * lit * vignette * 0.50;
    return float4(uniforms.tint.rgb, saturate(alpha));
}

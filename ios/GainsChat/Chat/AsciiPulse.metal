#include <metal_stdlib>
using namespace metal;

struct PulseUniforms {
    float4 metrics; // xy resolution, z time, w style (0 reveal, 2 ambient, 3 logged set)
    float4 tint;    // rgb primary color, w reduce motion
    float4 card;    // display scale, corner radius in points, logged-set duration, unused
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
    float finish = uniforms.card.z;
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

    // After the interior clears, small unequal clusters cling to the rounded rim.
    float corner = min(uniforms.card.y * scale, 0.5 * min(size.x, size.y));
    float2 cornerOffset = abs(center - size * 0.5) - (size * 0.5 - corner);
    float inset = corner - length(max(cornerOffset, 0.0))
                         - min(max(cornerOffset.x, cornerOffset.y), 0.0);
    float edgePhase = sin(9.0 * gridUV.x + 5.0 * gridUV.y);
    float breakup = 0.5 + 0.5 * sin(13.0 * gridUV.y - 8.0 * gridUV.x + edgePhase);
    float tail = smoothstep(0.79, 1.04, time) *
                 (1.0 - smoothstep(1.29 + 0.20 * breakup, finish, time));
    float thickness = mix(0.007, 0.10, 1.0 - smoothstep(1.0, 1.85, time));
    float rim = exp(-max(inset - 0.65 * pitch, 0.0) / max(pitch * 0.36, size.y * thickness * (0.3 + breakup)));
    float density = max(max(0.51 * foot * charge, wave), rim * tail);
    float ink = square * smoothstep(threshold - 0.025, threshold + 0.025, density)
                       * smoothstep(0.0, 0.065, density);

    // The lettering first separates vertically, then bends radially at the crest.
    // Sample continuously for type and at cell centers for the dithered imprint.
    float localWave = gaussian(length((uv - origin) * axes) - radius, 0.18) * waveOn;
    float pull = smoothstep(0.05, 0.34, time) * (1.0 - smoothstep(0.50, 0.74, time));
    float settle = smoothstep(0.78, 0.93, time) * (1.0 - smoothstep(0.95, 1.40, time));
    float2 direction = normalize((uv - origin) * axes);
    float2 drift = (direction * (0.060 * localWave + 0.030 * settle) - float2(0.0, 0.031 * pull)) * size.y / size;
    float2 fringe = (direction * (0.021 * localWave + 0.012 * settle) + float2(0.0, 0.017 * pull)) * size.y / size;
    float pixelation = max(charge * foot, wave * 0.84);
    float2 sampleUV = mix(uv, gridUV, pixelation) + drift;
    float3 base = float3(content.sample(imageSampler, sampleUV - fringe).r,
                         content.sample(imageSampler, sampleUV).g,
                         content.sample(imageSampler, sampleUV + fringe).b);

    // Warm leading edge, pale crest and violet/blue wake. The hue continues
    // to travel around the perimeter after the central wave has gone by.
    float hue = 0.10 - 0.25 * gridUV.x
              + waveOn * (0.49 * distanceToFront - 0.13 * (time - 0.7));
    float3 spectrum = saturate(abs(fract(hue + float3(0.0, 2.0/3.0, 1.0/3.0)) * 6.0 - 3.0) - 1.0);
    float light = dot(original.rgb, float3(0.2126, 0.7152, 0.0722));
    float3 pigment = mix(spectrum, float3(1.0), 0.14 + 0.43 * crest);
    pigment *= mix(1.0, 0.73, smoothstep(0.52, 0.90, light));
    float3 rgb = mix(base, pigment, ink * (0.75 + 0.23 * crest));
    // Let the live view take over under the thinning edge dots.
    float opacity = max(ink, 1.0 - smoothstep(1.16, 1.40, time));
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

    float divisor = style < 0.5 ? 22.0 : 18.0;
    float pitch = clamp(min(resolution.x, resolution.y) / divisor, 4.0, 8.0);
    float2 pixel = in.position.xy;
    float fromBottom = resolution.y - pixel.y;
    float col = floor(pixel.x / pitch);
    float row = floor(fromBottom / pitch);
    float2 center = (float2(col, row) + 0.5) * pitch;
    float2 delta = float2(pixel.x, fromBottom) - center;
    float square = step(max(abs(delta.x), abs(delta.y)), pitch * 0.34);
    float hash = fract(sin(col * 127.1 + row * 311.7) * 43758.5453);
    float u = saturate(pixel.x / resolution.x);
    float v = saturate(fromBottom / resolution.y);

    if (style < 0.5) {
        float t = reveal_progress(time);
        float crest = reveal_crest(t, u);
        float fromCrest = v - crest;
        float settle = 1.0 - smoothstep(0.42, 0.62, t);
        float influence = exp(-pow(fromCrest / 0.40, 2.0)) * smoothstep(-0.14, 0.02, fromCrest);
        float push = 0.11 * influence * settle;
        float split = 0.022 * influence * settle;

        constexpr sampler imageSampler(filter::linear, address::clamp_to_edge);
        float2 uv = float2(u, pixel.y / resolution.y);
        float4 red = content.sample(imageSampler, uv + float2(0.0, push + split));
        float4 green = content.sample(imageSampler, uv + float2(0.0, push));
        float4 blue = content.sample(imageSampler, uv + float2(0.0, max(push - split, 0.0)));
        float4 base = float4(red.r, green.g, blue.b, green.a);

        float band = exp(-pow((crest - v) / 0.055, 2.0));
        float covered = 1.0 - smoothstep(crest - 0.012, crest + 0.02, v);
        float centerDist = length(float2((u - 0.5) * 1.2, (v - 0.5) * 1.35));
        float clearMiddle = smoothstep(0.45, 0.70, t);
        float keep = 1.0 - clearMiddle * (1.0 - smoothstep(0.22, 0.85, centerDist));
        float fade = 1.0 - smoothstep(0.70, 1.0, t);
        float field = covered * keep * step(hash, 0.72) * 0.9;
        float crestDots = band * step(hash, 0.98);
        float dotAlpha = square * fade * max(field, crestDots);

        float3 straight = base.a < 0.01 ? uniforms.tint.rgb : mix(base.rgb, uniforms.tint.rgb, dotAlpha);
        float alpha = base.a + (1.0 - base.a) * dotAlpha;
        return float4(straight, saturate(alpha));
    }

    if (square < 0.5) { return float4(0.0); }

    float breathe = 0.3 + 0.7 * (0.5 + 0.5 * sin(time * 1.15 + row * 0.25 + col * 0.15));
    float edge = min(min(u, 1.0 - u), min(v, 1.0 - v));
    float gather = 1.0 - smoothstep(0.0, 0.42, edge);
    float alpha = step(hash, mix(0.22, 0.55, gather)) * breathe * 0.55;
    return float4(uniforms.tint.rgb, saturate(alpha));
}

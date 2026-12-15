#include <metal_stdlib>
using namespace metal;

struct SpectrumUniforms {
    float4 geometry; // drawable width and height, pixels per point, corner radius in points
    float4 motion;   // elapsed time, response time, response strength, microphone level
    float4 input;    // ages of the three latest keystrokes, light appearance
    float4 tint;     // resolved app accent
};

struct SpectrumVaryings {
    float4 position [[position]];
};

vertex SpectrumVaryings voice_spectrum_vertex(uint vertexID [[vertex_id]]) {
    const float2 corners[] = {float2(-1, -1), float2(3, -1), float2(-1, 3)};
    return {float4(corners[vertexID], 0, 1)};
}

static float bell(float distance, float width) {
    float x = distance / width;
    return exp(-0.5 * x * x);
}

// Most of the lifted dots stay near the middle. Two smaller crests run out
// from each keystroke and settle back through the older ripples.
static float keyWave(float x, float age, float center) {
    if (age >= 1.0) { return 0; }
    float lift = smoothstep(0.0, 0.065, age) * (1.0 - smoothstep(0.10, 1.0, age));
    float d = abs(x - center);
    return lift * (3.2 * bell(d, 0.17) + 2.4 * bell(d - age * 0.46, 0.065));
}

static float thresholdAt(uint2 cell) {
    const uint order[4] = {0, 2, 3, 1};
    uint rank = 0;
    for (uint bit = 0; bit < 3; ++bit) {
        uint2 pair = (cell >> bit) & 1u;
        rank = rank * 4u + order[pair.x + pair.y * 2u];
    }
    return (float(rank) + 0.5) / 64.0;
}

static float responseCenter(float time) {
    // One traverse takes 0.88 s. The slower turnaround lets the crest
    // collect against the corner before it heads back across the floor.
    return 0.5 + 0.51 * sin(time * M_PI_F / 0.88);
}

fragment float4 voice_spectrum_fragment(SpectrumVaryings in [[stage_in]],
                                        constant SpectrumUniforms &u [[buffer(0)]]) {
    float2 size = u.geometry.xy;
    float scale = u.geometry.z;
    float radius = min(u.geometry.w * scale, 0.5 * min(size.x, size.y));
    float pitch = 3.15 * scale;
    float2 p = float2(in.position.x, size.y - in.position.y);
    if (p.y > radius + 12.0 * pitch) { return 0; }

    float2 cell = floor(p / pitch);
    float2 center = (cell + 0.5) * pitch;
    float x = center.x / size.x;
    float row = center.y / pitch;
    float time = u.motion.x;
    float responseTime = u.motion.y;
    float wall = u.motion.z;

    // Sample the impact at each end of the actual rounded floor. This keeps
    // low rows visible as they turn up the side of the composer.
    float distanceToWall = max(0.0, min(center.x, size.x - center.x));
    float cornerX = max(0.0, radius - distanceToWall);
    float floorY = radius - sqrt(max(0.0, radius * radius - cornerX * cornerX));
    float floorRow = max(0.25, row - floorY / pitch);
    float front = responseCenter(responseTime);
    float head = bell(x - front, 0.135);
    float wake = bell(x - responseCenter(max(0.0, responseTime - 0.13)), 0.19);
    float hit = bell(min(abs(front), abs(1.0 - front)), 0.090);
    float splash = hit * head * exp(-distanceToWall / (pitch * 2.8));
    float responseRows = 3.5 * head + 1.9 * wake + 3.2 * splash;
    float responseInk = smoothstep(-1.6, 2.9, responseRows - floorRow)
                      * saturate(head + 0.58 * wake);
    float flecks = 0.24 * smoothstep(0.15, 0.72, responseTime) * saturate((4.0 - floorRow) / 2.7);
    responseInk = max(responseInk, flecks) * wall;

    // Derive each strike's position from its time, so an older strike keeps
    // its original center when a new character arrives.
    float inputRows = 0;
    for (uint i = 0; i < 3; ++i) {
        float age = u.input[i];
        if (age < 1.0) {
            float origin = 0.50 + 0.10 * sin((time - age) * 5.7);
            inputRows += keyWave(x, age, origin);
        }
    }
    inputRows = 8.2 * (1.0 - exp(-inputRows / 6.5));
    float voiceWindow = smoothstep(0.14, 0.26, x) * (1.0 - smoothstep(0.74, 0.86, x));
    float lobeLeft = bell(x - (0.31 + 0.03 * sin(time * 3.4)), 0.12) * (0.72 + 0.28 * sin(time * 5.2 + 1.1));
    float lobeCenter = bell(x - (0.50 + 0.04 * sin(time * 4.1)), 0.15) * (0.85 + 0.15 * cos(time * 6.3));
    float lobeRight = bell(x - (0.69 - 0.03 * cos(time * 3.7)), 0.12) * (0.72 + 0.28 * sin(time * 4.8 + 2.4));
    float voiceCrest = voiceWindow * (lobeLeft + 1.15 * lobeCenter + lobeRight);
    float voiceHarmonic = 4.2 + 1.6 * cos(14.0 * x - time * 6.8) + 0.9 * sin(23.0 * x + time * 4.9);
    inputRows += u.motion.w * voiceCrest * voiceHarmonic;
    float inputInk = smoothstep(-1.3, 2.4, inputRows - row) * saturate(inputRows * 0.7);

    float density = max(responseInk, inputInk * (1.0 - wall));
    if (density < 0.004) { return 0; }
    uint2 index = uint2(cell);
    float noise = fract(sin(dot(cell, float2(37.7, 113.1))) * 17423.17);
    float threshold = mix(thresholdAt(index), noise, 0.15);
    float lit = smoothstep(threshold - 0.06, threshold + 0.06, density)
              * smoothstep(0.0, 0.10, density);
    float2 delta = abs(p - center);
    float square = 1.0 - smoothstep(0.30 * pitch, 0.30 * pitch + 0.85, max(delta.x, delta.y));
    float alpha = lit * square * (0.49 + 0.50 * density);
    // A faint glow only in the densest part of the crest.
    alpha += (1.0 - alpha) * 0.18 * density * density * density;

    float highlight = bell(density - 0.78, 0.19) * mix(0.26, 0.08, u.input.w);
    float3 rgb = mix(u.tint.rgb, float3(1.0), highlight);
    return float4(rgb * alpha, alpha);
}

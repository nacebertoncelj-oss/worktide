/// Metal source for the focus orb, compiled at runtime by `OrbRenderer`. Kept as a string
/// instead of a `.metal` file so the app builds without the separate Metal toolchain download.
enum OrbShader {
    static let source = #"""
#include <metal_stdlib>
using namespace metal;

// A sphere of points whose radius is distorted by travelling simplex noise. Every particle is
// placed by the vertex shader from a fixed direction on the unit sphere, so the CPU only
// updates a handful of uniforms per frame.

struct OrbUniforms {
    // Stage colours (see OrbStages.swift): this phase (A) fading into the next (B) by `p`.
    float4 dotA0, dotA1, dotB0, dotB1;  // shell, two colours per phase (half the points each)
    float4 haloA, haloB;
    float4 coreA, coreB;
    float4 rimDot, rimHalo;             // the sun's orange rim
    float phase;       // wave time, integrated on the CPU so a speed change never jumps
    float spin;        // rotation around the vertical axis, radians
    float intensity;   // 0 = calm (idle), 1 = full (session running)
    float aspect;      // drawable width / height
    float pointScale;  // drawable pixels per point
    float halo;        // 0 = core pass, 1 = halo pass (bigger, fainter sprites)
    float zoom;        // orb frame / drawable side: the drawable is bigger so stage 5 and the sun are not clipped
    float p;           // eased step progress into the next stage, 0 in a hold
    float patternA, patternB;       // motion pattern of this phase and the next
    float amplitudeA, amplitudeB;   // wave amplitude of this phase and the next
    float size;        // sphere size relative to stage 1
    float haloSize, haloAlpha, gain;
    float coreGain, coreHaloAlpha, coreRadius, coreLum;
    float born;        // 0..1: the core's points (seed < 0.2) are core
    float tilt, yaw;
    float sunW;        // 0..1: every point is core (the sun)
    float rim;         // 1 in the sun: gold at the centre, orange towards the rim
    float typeA, typeB, cycleBlend, cycleTime, ramp;  // the sun's core types, changing every 2 s
    float2 prominence; // rim direction of the current prominence (screen xy)
    float prominenceAmount;
    float coronaAlpha;
    float digitMix;    // 0..1: the core's points gather into the focus time (`digits`)
    float digitCount;  // points in `digits`
    float2 ink;        // x: 1 draws dark ink over a light background; y is padding
};

struct VertexOut {
    float4 position [[position]];
    float pointSize [[point_size]];
    float alpha;
    float3 color;
};

struct CoronaOut {
    float4 position [[position]];
    float2 uv;
};

// Ashima / Gustavson 3D simplex noise.
static float3 mod289(float3 x) { return x - floor(x * (1.0 / 289.0)) * 289.0; }
static float4 mod289(float4 x) { return x - floor(x * (1.0 / 289.0)) * 289.0; }
static float4 permute(float4 x) { return mod289(((x * 34.0) + 1.0) * x); }
static float4 taylorInvSqrt(float4 r) { return 1.79284291400159 - 0.85373472095314 * r; }

static float snoise(float3 v) {
    const float2 C = float2(1.0 / 6.0, 1.0 / 3.0);
    const float4 D = float4(0.0, 0.5, 1.0, 2.0);

    float3 i = floor(v + dot(v, C.yyy));
    float3 x0 = v - i + dot(i, C.xxx);

    float3 g = step(x0.yzx, x0.xyz);
    float3 l = 1.0 - g;
    float3 i1 = min(g.xyz, l.zxy);
    float3 i2 = max(g.xyz, l.zxy);

    float3 x1 = x0 - i1 + C.xxx;
    float3 x2 = x0 - i2 + C.yyy;
    float3 x3 = x0 - D.yyy;

    i = mod289(i);
    float4 p = permute(permute(permute(
        i.z + float4(0.0, i1.z, i2.z, 1.0))
        + i.y + float4(0.0, i1.y, i2.y, 1.0))
        + i.x + float4(0.0, i1.x, i2.x, 1.0));

    float n_ = 0.142857142857;
    float3 ns = n_ * D.wyz - D.xzx;

    float4 j = p - 49.0 * floor(p * ns.z * ns.z);
    float4 x_ = floor(j * ns.z);
    float4 y_ = floor(j - 7.0 * x_);

    float4 x = x_ * ns.x + ns.yyyy;
    float4 y = y_ * ns.x + ns.yyyy;
    float4 h = 1.0 - abs(x) - abs(y);

    float4 b0 = float4(x.xy, y.xy);
    float4 b1 = float4(x.zw, y.zw);

    float4 s0 = floor(b0) * 2.0 + 1.0;
    float4 s1 = floor(b1) * 2.0 + 1.0;
    float4 sh = -step(h, float4(0.0));

    float4 a0 = b0.xzyw + s0.xzyw * sh.xxyy;
    float4 a1 = b1.xzyw + s1.xzyw * sh.zzww;

    float3 p0 = float3(a0.xy, h.x);
    float3 p1 = float3(a0.zw, h.y);
    float3 p2 = float3(a1.xy, h.z);
    float3 p3 = float3(a1.zw, h.w);

    float4 norm = taylorInvSqrt(float4(dot(p0, p0), dot(p1, p1), dot(p2, p2), dot(p3, p3)));
    p0 *= norm.x; p1 *= norm.y; p2 *= norm.z; p3 *= norm.w;

    float4 m = max(0.6 - float4(dot(x0, x0), dot(x1, x1), dot(x2, x2), dot(x3, x3)), 0.0);
    m = m * m;
    return 42.0 * dot(m * m, float4(dot(p0, x0), dot(p1, x1), dot(p2, x2), dot(p3, x3)));
}

// Each phase's own motion, per shell point: displacement, an azimuth twist, a radius multiplier,
// a light multiplier. Pattern 0 is the app's ripples (stage 1); the passage and the sun move like it.
static void pattern(int id, float3 dir, float seed, float broad, float fine, float amp, float ph,
                    thread float &disp, thread float &twist, thread float &rad, thread float &lum) {
    float baseD = amp * (broad + 0.45 * fine);
    disp = baseD; twist = 0.0; rad = 1.0; lum = 1.0;
    float lon = atan2(dir.z, dir.x), lat = asin(clamp(dir.y, -1.0, 1.0));
    switch (id) {
        case 1: // tide: one wave travels round
            disp = baseD * 0.6 + 0.17 * sin(lon * 2.0 + ph * 1.1) * (1.0 - 0.5 * dir.y * dir.y); break;
        case 2: // vortex: a twist along the axis, rings pole to pole
            twist = dir.y * sin(ph * 0.3) * 1.8; disp = baseD * 0.85 + 0.06 * sin(lat * 5.0 - ph * 1.4); break;
        case 3: { // filaments: crests become bright strands, troughs dim
            float c = saturate(baseD / amp * 0.5 + 0.5); lum = 0.4 + 1.2 * c * c * c; disp = baseD * 1.1; break; }
        case 4: { // unstable: points drift out slowly (the axis wobbles on the CPU)
            float s4 = seed * seed * seed * seed;
            rad = 1.0 + 0.3 * s4 * (0.5 + 0.5 * sin(ph * 0.35 + seed * 6.2831853));
            lum = 1.0 - 0.3 * s4 + 0.12 * sin(ph * 1.1 + seed * 6.2831853); break; }
        default: break;
    }
}

// The sun's core types: how much a point's radius and light change under each. 0 (steady) changes nothing.
static void coreType(int id, float seed, float ph, float u, thread float &r, thread float &l) {
    r = 1.0; l = 1.0;
    if (id == 1) { l = 1.0 + 0.25 * sin(M_PI_F * u / 2.0); }                         // pulse: one soft breath per turn
    else if (id == 2) { l = 1.0 + 0.3 * sin(ph * 2.2 + seed * 31.4); }                 // shimmer: points twinkle
    else if (id == 3) { float n = snoise(float3(seed * 40.0, ph * 0.9, 0.0)); l = 1.0 + 0.3 * n; r = 1.0 + 0.04 * n; } // ember
}

vertex VertexOut orb_vertex(uint vid [[vertex_id]],
                            const device float4 *particles [[buffer(0)]],
                            constant OrbUniforms &u [[buffer(1)]],
                            const device float2 *digits [[buffer(2)]]) {
    float4 particle = particles[vid];
    float3 dir = particle.xyz;
    float seed = particle.w;
    float k = u.intensity;
    float ph = u.phase;

    // Two octaves of travelling noise: broad swells plus finer ripples. The amplitude grows
    // with intensity; the phase is shared so the pattern only speeds up, never jumps.
    float ampA = mix(0.03, u.amplitudeA, k), ampB = mix(0.03, u.amplitudeB, k);
    float broad = snoise(dir * 2.3 + float3(0.0, ph * 0.37, ph * 0.23));
    float fine = snoise(dir * 5.1 - float3(ph * 0.5, 0.0, ph * 0.31));
    float displacement, twist, rad, lum, amplitude = ampA;
    pattern(int(u.patternA), dir, seed, broad, fine, ampA, ph, displacement, twist, rad, lum);
    if (u.p > 0.001) {
        float dB, tB, rB, lB;
        pattern(int(u.patternB), dir, seed, broad, fine, ampB, ph, dB, tB, rB, lB);
        displacement = mix(displacement, dB, u.p); twist = mix(twist, tB, u.p);
        rad = mix(rad, rB, u.p); lum = mix(lum, lB, u.p); amplitude = mix(ampA, ampB, u.p);
    }

    // The core: a fifth of the points once born; every point in the sun. The sun ripples fully,
    // like stage 1; the small core inside a shell is damped.
    float cw = seed < 0.2 ? u.born : u.sunW;
    if (cw > 0.0) {
        float cr = u.coreRadius, cl = u.coreLum;
        if (u.ramp > 0.0) {
            float r1, l1, r2, l2;
            coreType(int(u.typeA), seed, ph, u.cycleTime, r1, l1);
            coreType(int(u.typeB), seed, ph, 0.0, r2, l2);
            cr *= 1.0 + (mix(r1, r2, u.cycleBlend) - 1.0) * u.ramp;
            cl *= 1.0 + (mix(l1, l2, u.cycleBlend) - 1.0) * u.ramp;
        }
        rad = mix(rad, cr, cw);
        displacement *= mix(1.0, 0.3, cw * (1.0 - u.sunW));
        lum = mix(lum, cl, cw);
    }

    // The calm orb is smaller, so it visibly grows when a session starts; the stages grow it further.
    float rr = (1.0 + displacement) * rad * mix(0.82, 1.0, k) * u.size;
    float3 pos = dir * rr;

    // Slow spin around the vertical axis, with a tilt so the poles are not dead centre.
    float cs = cos(u.spin + u.yaw + twist), sn = sin(u.spin + u.yaw + twist);
    pos = float3(pos.x * cs + pos.z * sn, pos.y, -pos.x * sn + pos.z * cs);
    float ct = cos(u.tilt), st = sin(u.tilt);
    pos = float3(pos.x, pos.y * ct - pos.z * st, pos.y * st + pos.z * ct);

    // A prominence: points near the event's rim direction lift along their normal and glow.
    if (u.prominenceAmount > 0.0) {
        float pw = saturate((dot(pos.xy, u.prominence) / rr - 0.95) / 0.05) * u.prominenceAmount;
        pos *= 1.0 + 0.45 * pw;
        lum *= 1.0 + 1.4 * pw;
    }

    // Simple perspective: camera on +z looking at the origin.
    const float cameraZ = 3.4;
    float depth = cameraZ - pos.z;
    float scale = 1.75 / depth;
    float2 ndc = pos.xy * scale * u.zoom;

    VertexOut out;
    out.position = float4(ndc.x / u.aspect, ndc.y, 0.0, 1.0);

    // Front points are brighter than the ones seen through the sphere; crests glow more than
    // troughs, which is what gives the reference its ridged, lit-from-within look.
    float facing = saturate((pos.z + 1.2 * u.size) / (2.4 * u.size));
    float crest = saturate(displacement / max(amplitude, 1e-4) * 0.5 + 0.5);
    float twinkle = 0.8 + 0.2 * sin(ph * 1.7 + seed * 6.2831853);
    float brightness = mix(0.18, 1.0, facing * facing) * mix(0.45, 1.0, crest) * twinkle;
    bool isCore = cw > 0.5;
    float alpha = min(1.0, brightness * mix(0.5, 1.0, k) * (isCore ? u.coreGain : u.gain) * lum);

    float size = mix(1.4, 2.0, k) * u.pointScale * scale * 1.9 * u.size;
    bool isHalo = u.halo > 0.5;
    if (isHalo) {
        size *= u.haloSize;
        alpha *= isCore ? u.coreHaloAlpha : u.haloAlpha;
    }
    out.pointSize = max(size, 1.0);
    out.alpha = alpha;

    // Colour changes only in the step: this phase's colour fading into the next by p. Core points
    // wear the core colour. The sun's photosphere: gold at the centre, orange towards the rim.
    float3 colorA = isCore ? u.coreA.rgb : (isHalo ? u.haloA.rgb : (seed < 0.5 ? u.dotA0.rgb : u.dotA1.rgb));
    float3 colorB = isCore ? u.coreB.rgb : (isHalo ? u.haloB.rgb : (seed < 0.5 ? u.dotB0.rgb : u.dotB1.rgb));
    float rim = u.rim * (1.0 - pow(facing, 1.5));
    out.color = mix(mix(colorA, colorB, u.p), isHalo ? u.rimHalo.rgb : u.rimDot.rgb, rim);

    // The focus time drawn by the orb itself: a fifth of the points leave the sphere for a place
    // in the digits, where they keep a little of the orb's motion.
    if (u.digitMix > 0.0 && seed < 0.2 && u.digitCount > 0.5) {
        float2 t = digits[vid % uint(u.digitCount)];
        float R = u.size * 1.75 / 3.4 * u.zoom * mix(0.82, 1.0, k);
        float2 jitter = 0.01 * float2(snoise(float3(seed * 50.0, ph * 0.6, 0.0)), snoise(float3(0.0, seed * 50.0, ph * 0.6)));
        float2 target = (t * 1.3 + jitter) * R;
        float2 at = mix(ndc, target, u.digitMix);
        out.position = float4(at.x / u.aspect, at.y, 0.0, 1.0);
        float lit = isHalo ? 0.12 : 0.9;
        out.alpha = mix(out.alpha, lit, u.digitMix);
        out.pointSize = mix(out.pointSize, isHalo ? out.pointSize * 0.3 : out.pointSize, u.digitMix);
        out.color = mix(out.color, float3(u.ink.x > 0.5 ? 0.0 : 1.0), 0.5 * u.digitMix);
    }
    return out;
}

fragment float4 orb_fragment(VertexOut in [[stage_in]],
                             float2 pointCoord [[point_coord]],
                             constant OrbUniforms &u [[buffer(1)]]) {
    float d = length(pointCoord - 0.5) * 2.0;
    float falloff = smoothstep(1.0, 0.0, d);
    falloff *= falloff;
    float a = in.alpha * falloff;
    // Ink: the same hue, deep, and laid over the background instead of added to it.
    // Each point is denser: one light point is faint and many add up, ink points only lay over.
    if (u.ink.x > 0.5) { float ia = min(1.0, a * 3.0); return float4(in.color * 0.3 * ia, ia); }
    return float4(in.color * a, a); // premultiplied, blended additively
}

// The sun's corona: one full-drawable quad with a radial golden glow, drawn under the points.
vertex CoronaOut corona_vertex(uint vid [[vertex_id]], constant OrbUniforms &u [[buffer(1)]]) {
    float2 corner = float2(vid & 1 ? 1.0 : -1.0, vid & 2 ? 1.0 : -1.0);
    CoronaOut out;
    out.position = float4(corner, 0.0, 1.0);
    out.uv = corner * float2(u.aspect, 1.0);
    return out;
}

fragment float4 corona_fragment(CoronaOut in [[stage_in]], constant OrbUniforms &u [[buffer(1)]]) {
    // R is the sun's projected radius; the glow runs from 0.6 R to 2.6 R.
    float R = u.size * 1.75 / 3.4 * u.zoom;
    float t = saturate((length(in.uv) - 0.6 * R) / (2.0 * R));
    float3 c; float a;
    if (t < 0.35) {
        float s = t / 0.35;
        c = mix(float3(1.0, 0.745, 0.353), float3(1.0, 0.588, 0.235), s);
        a = u.coronaAlpha * mix(1.0, 0.35, s);
    } else {
        float s = (t - 0.35) / 0.65;
        c = mix(float3(1.0, 0.588, 0.235), float3(1.0, 0.471, 0.157), s);
        a = u.coronaAlpha * 0.35 * (1.0 - s);
    }
    return float4(c * a, a);
}
"""#
}

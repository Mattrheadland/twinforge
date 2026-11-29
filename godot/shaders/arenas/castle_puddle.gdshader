// Castle Courtyard puddle (round 7): its own soft, transparent sheet of water
// instead of an opaque decal with a muddy ring. The water is clear in the
// middle and thins to nothing at its broken edge, so the damp cobbles (dark,
// glossy, painted by castle_cobble) show through and the rim stones poke out.
// It mirrors a fake world (the warm wall low down, the sky above with a soft
// cloud), bent by a slow ripple, with a sun glint on the ripples.
// UV.x: 0 middle .. 1 outer edge of the sheet.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
#include "res://shaders/kit/kit_common.gdshaderinc"
uniform vec3 sky_hi : source_color = vec3(0.24, 0.47, 0.82);
uniform vec3 sky_lo : source_color = vec3(1.0, 0.72, 0.47);
uniform vec3 sun_dir = vec3(0.86, 0.26, 0.44);
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float rim = UV.x;
	float t = TIME * 0.35;
	vec2 q = wpos.xz * 5.0;
	// a slight ripple: two slow noise layers bend the normal
	float r1 = kn(vec3(q, t));
	float r2 = kn(vec3(q + vec2(0.06, 0.0), t));
	float r3 = kn(vec3(q + vec2(0.0, 0.06), t));
	float r4 = kn(vec3(q * 2.3 + 7.0, t * 1.6));
	float r5 = kn(vec3(q * 2.3 + vec2(7.06, 7.0), t * 1.6));
	// a ring of tiny ripples spreading from a drip now and then
	vec2 dc = vec2(2.35, 3.3);
	float dr = length(wpos.xz - dc);
	float ph = fract(TIME * 0.22);
	float ring = sin((dr - ph * 0.9) * 40.0) * exp(-abs(dr - ph * 0.9) * 14.0) * (1.0 - ph);
	vec2 rn = (wpos.xz - dc) / max(dr, 0.001) * ring * 0.06;
	vec3 nw = normalize(vec3(-(r2 - r1) * 0.12 - (r5 - r4) * 0.06 + rn.x, 1.0, -(r3 - r1) * 0.12 - (r5 - r4) * 0.05 + rn.y));
	vec3 nv = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	NORMAL = nv;
	vec3 rv = reflect(-VIEW, nv);
	vec3 rw = normalize((INV_VIEW_MATRIX * vec4(rv, 0.0)).xyz);
	// where the reflected ray meets the wall plane (z = -10)
	float dz = max(-rw.z, 0.05);
	float hy = wpos.y + rw.y * (wpos.z + 10.0) / dz;
	float hx = wpos.x + rw.x * (wpos.z + 10.0) / dz;
	vec3 sky = mix(sky_lo, sky_hi * 1.15, smoothstep(0.0, 0.5, rw.y));
	float cl = smoothstep(0.45, 0.75, kn(vec3(rw.xz / max(rw.y, 0.15) * 1.5, 3.0)));
	sky = mix(sky, vec3(1.0, 0.95, 0.88), cl * 0.45);
	float blur = 0.3 + fwidth(hy) * 2.0;
	// the wall, gatehouse and towers stand 6 to 9 m tall in the reflection
	float ax = abs(hx);
	// (pulled lower than life, so the warm wall sits under a band of sky)
	float top = mix(4.7, 5.5, smoothstep(5.0, 9.0, ax)) + 0.12 * sin(hx * 0.9);
	float course = smoothstep(0.75, 0.95, fract(hy / 0.4)) * (1.0 - smoothstep(top - 0.6, top, hy)) * (1.0 - smoothstep(0.08, 0.3, fwidth(hy)));
	// sunlit sandstone on the left, the tower's warm shade on the right, and
	// the glowing gate opening in the middle (the clearest thing to mirror)
	vec3 wallc = mix(vec3(0.86, 0.62, 0.4), vec3(0.52, 0.42, 0.36), smoothstep(-1.0, 6.0, hx));
	wallc *= 1.0 - 0.06 * course;
	wallc *= 0.7 + 0.35 * smoothstep(0.0, 5.5, hy);
	float gate = (1.0 - smoothstep(1.3, 1.6, abs(hx))) * (1.0 - smoothstep(4.2, 4.7, hy + 0.3 * (1.0 - hx * hx / 2.6)));
	wallc = mix(wallc, vec3(1.0, 0.62, 0.28) * 1.3, gate);
	vec3 refl = mix(wallc, sky * 1.2, smoothstep(top - blur, top + blur, hy));
	float nd = clamp(dot(nv, VIEW), 0.0, 1.0);
	float fres = mix(0.4, 1.0, pow(1.0 - nd, 3.0));
	float glint = pow(clamp(dot(rw, normalize(sun_dir)), 0.0, 1.0), 180.0) * 6.0;
	// the edge: the sheet thins out over a broken, noisy margin, no outline
	float brk = (kn(vec3(wpos.xz * 3.2, 1.3)) - 0.5) * 0.35 + (kn(vec3(wpos.xz * 9.0, 5.1)) - 0.5) * 0.12;
	float a = 1.0 - smoothstep(0.62, 0.98, rim + brk);
	ALBEDO = vec3(0.012, 0.014, 0.018);
	ROUGHNESS = 0.22;
	SPECULAR = 0.12;
	EMISSION = refl * fres * 1.15 + vec3(1.0, 0.85, 0.6) * glint;
	ALPHA = clamp(a * mix(0.86, 0.96, fres), 0.0, 1.0);
}

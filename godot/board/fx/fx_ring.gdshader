// MapFx ground rings, all in one MultiMesh: the soft pulsing halo round each board
// space, splash rings where a fish leaves and re-enters the water, bubble ripples on
// the bog pond and the glow pools under the forest's mushrooms.
// Per instance (INSTANCE_CUSTOM): x = phase, y = mode + 8 * palette index,
// z = period (s), w = delay (s) or, for halos, strength (over 1 also brightens:
// the night forest).
// The mesh is a flat 2x2 plane; the instance scale is the ring's half size.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;

uniform vec4 palette[16];
uniform float disc_r = 0.52; // the space disc's edge, as a fraction of the half size

varying vec4 v_col;
varying vec4 v_cu;
varying float v_mode;

void vertex() {
	v_cu = INSTANCE_CUSTOM;
	float m = floor(v_cu.y + 0.5);
	v_mode = mod(m, 8.0);
	v_col = palette[int(floor(m / 8.0))];
}

float band(float r, float at, float w) {
	return smoothstep(w, 0.0, abs(r - at));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = 0.0;
	float hot = 0.0;
	if (v_mode < 0.5) {
		// space halo: a soft band hugging the disc that breathes, and a ripple that
		// rolls outward every period
		float r0 = disc_r;
		float halo = smoothstep(r0 - 0.03, r0 + 0.03, r) * exp(-max(r - r0, 0.0) * 5.5);
		float breathe = 0.72 + 0.28 * sin(TIME * 2.3 + v_cu.x);
		float tr = fract(TIME / v_cu.z + v_cu.x * 0.159);
		float rr = mix(r0 + 0.02, 0.97, tr);
		float ripple = band(r, rr, 0.045) * pow(1.0 - tr, 1.4) * smoothstep(0.0, 0.08, tr);
		// tiny dashes on the ripple so it reads as a toy, not a smear
		float ang = atan(p.y, p.x);
		ripple *= 0.65 + 0.35 * smoothstep(-0.2, 0.6, sin(ang * 12.0 + TIME * 1.5));
		a = halo * breathe * 0.8 + ripple;
		hot = 0.3 * ripple + max(v_cu.w - 1.0, 0.0);
		a *= min(v_cu.w, 1.0);
	} else if (v_mode < 2.5) {
		// splash (1) and bubble ripple (2): rings racing outward after the event time
		float t = mod(TIME + v_cu.x, v_cu.z) - v_cu.w;
		float life = v_mode < 1.5 ? 1.1 : 1.6;
		if (t > 0.0 && t < life) {
			float u = t / life;
			float fade = pow(1.0 - u, 1.6);
			float r1 = pow(u, 0.55) * 0.92;
			float r2 = pow(max(u - 0.16, 0.0), 0.55) * 0.92;
			a = band(r, r1, 0.06) * fade + band(r, r2, 0.045) * fade * 0.7;
			if (v_mode < 1.5) {
				// white foam burst at the moment of the splash
				a += smoothstep(0.35, 0.0, r) * smoothstep(0.25, 0.0, u) * 0.9;
			}
			hot = a;
		}
	} else {
		// glow pool: soft light on the ground that pulses
		float pulse = 0.45 + 0.55 * pow(0.5 + 0.5 * sin(TIME * 1.6 + v_cu.x), 2.0);
		a = exp(-r * r * 4.0) * pulse * (1.0 - smoothstep(0.85, 1.0, r));
		hot = pulse * exp(-r * r * 12.0) * 0.6;
	}
	vec3 c = v_col.rgb;
	ALBEDO = c * (1.0 + 0.5 * hot) * v_col.a;
	ALPHA = clamp(a, 0.0, 1.0);
}

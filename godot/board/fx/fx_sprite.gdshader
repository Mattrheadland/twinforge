// MapFx camera-facing glows, all in one additive MultiMesh: twinkles over the stars
// and castle towers, glints that ride on the shop coins, splash droplets, will-o-wisps
// with little comet tails, rising mushroom spores and pulsing mushroom glows.
// Per instance (INSTANCE_CUSTOM): x = phase, y = mode + 8 * palette index, z, w = mode
// parameters (see vertex()). The instance origin is the anchor, its scale the size.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, skip_vertex_transform, shadows_disabled, fog_disabled;

uniform vec4 palette[16];

varying vec4 v_col;
varying float v_mode;
varying float v_fade;

vec3 hash3(float n) {
	return fract(sin(vec3(n, n + 1.31, n + 2.73)) * 43758.5453);
}

void vertex() {
	vec4 cu = INSTANCE_CUSTOM;
	float m = floor(cu.y + 0.5);
	float mode = mod(m, 8.0);
	v_col = palette[int(floor(m / 8.0))];
	float ph = cu.x;
	float t = TIME;
	vec3 off = vec3(0.0);
	float s = 1.0;
	float fade = 1.0;
	float rot = 0.0;
	if (mode < 0.5) {
		// twinkle: z = rate. Grows, flashes and shrinks away, slowly turning.
		float k = max(sin(t * cu.z + ph), 0.0);
		s = 0.2 + 0.8 * pow(k, 2.5);
		fade = pow(k, 1.5);
		rot = t * 0.7 + ph;
	} else if (mode < 1.5) {
		// will-o-wisp: z = drift radius, w = lag (tail sprites follow the head)
		float tt = t * 0.5 - cu.w;
		off = vec3(sin(tt * 0.61 + ph) * cu.z,
			0.32 * sin(tt * 1.7 + ph * 2.0) + 0.12 * sin(tt * 3.3 + ph),
			sin(tt * 0.47 + ph * 1.9) * cu.z * 0.6);
		fade = 0.8 + 0.2 * sin(t * 9.0 + ph * 5.0) * sin(t * 4.3 + ph);
	} else if (mode < 2.5) {
		// splash droplet: z = period, w = delay. A little ballistic burst.
		float lt = mod(t + ph, cu.z) - cu.w;
		vec3 h = hash3(float(INSTANCE_ID) * 7.13);
		float ang = h.x * 6.2832;
		vec3 v = vec3(cos(ang) * (0.5 + h.z * 0.7), 2.0 + h.y * 1.6, sin(ang) * (0.5 + h.z * 0.7));
		if (lt > 0.0 && lt < 0.8) {
			off = v * lt + vec3(0.0, -6.0, 0.0) * lt * lt;
			fade = 1.0 - lt / 0.8;
		} else {
			s = 0.0;
		}
	} else if (mode < 3.5) {
		// coin glint: z = orbit radius, w = orbit speed (matches the coin), short flash
		float a = t * cu.w + ph;
		off = vec3(cos(a) * cu.z, 0.06 * sin(t * 2.0 + ph), sin(a) * cu.z);
		float k = fract(t * 0.3 + ph * 0.159);
		s = smoothstep(0.0, 0.05, k) * smoothstep(0.2, 0.06, k);
		fade = s;
		rot = t * 1.5;
	} else if (mode < 4.5) {
		// spore: z = period, w = rise height. Drifts up and fades.
		float lt = fract(t / cu.z + ph);
		vec3 h = hash3(float(INSTANCE_ID) * 3.7);
		off = vec3(sin(lt * 5.0 + h.x * 6.0) * 0.22, lt * cu.w, cos(lt * 4.0 + h.z * 6.0) * 0.22);
		fade = sin(lt * 3.14159);
	} else {
		// pulsing glow over a mushroom cap
		fade = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(t * 1.6 + ph), 2.0);
		s = 0.85 + 0.15 * fade;
	}
	vec3 anchor = MODEL_MATRIX[3].xyz + off;
	float size = length(MODEL_MATRIX[0].xyz) * s;
	vec2 q = VERTEX.xy;
	float cr = cos(rot);
	float sr = sin(rot);
	q = vec2(cr * q.x - sr * q.y, sr * q.x + cr * q.y);
	vec3 wp = anchor + (INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y) * size;
	VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
	v_mode = mode;
	v_fade = fade;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r2 = dot(p, p);
	float a;
	float core;
	if (v_mode < 0.5 || (v_mode > 2.5 && v_mode < 3.5)) {
		// four-point star: thin rays, hot core, faint halo
		float rx = max(0.0, 1.0 - abs(p.y) * 14.0) * pow(max(0.0, 1.0 - abs(p.x)), 2.0);
		float ry = max(0.0, 1.0 - abs(p.x) * 14.0) * pow(max(0.0, 1.0 - abs(p.y)), 2.0);
		core = exp(-r2 * 30.0);
		a = rx + ry + core + exp(-r2 * 6.0) * 0.25;
	} else {
		// soft orb with a bright heart
		core = exp(-r2 * 26.0);
		a = exp(-r2 * 5.0) * 0.55 + core;
	}
	a *= v_fade;
	ALBEDO = mix(v_col.rgb, vec3(1.0), core * 0.55) * v_col.a;
	ALPHA = clamp(a, 0.0, 1.0);
}

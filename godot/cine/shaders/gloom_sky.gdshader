// The Gloom's sky (cine/sets/gloom.gd), on an inward sphere round the set: no colour at all.
// Pitch black overhead, a dead grey haze round the middle, a pale grey glow far below (the
// abyss the upside-down mountains point into), dead grey stars that never twinkle, slow grey
// mist bands, and one jagged crack: through it, the warm night of the toy box world and the
// tiny gold Forge Star (the only warm light in the whole Gloom).
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, fog_disabled, shadows_disabled;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 crack_dir = vec3(-0.5, 0.75, 0.43);   // centre of the crack (unit, set space)
uniform vec3 crack_up = vec3(0.0, 1.0, 0.0);       // which way the crack runs across
uniform float crack_len = 0.30;                    // half length (radians-ish)
uniform float crack_w = 0.022;                     // widest gap
uniform float crack_open = 1.0;                    // 0 shut .. 1 open
uniform float crack_glow = 1.0;
uniform float dim = 1.0;                           // whole sky brightness

varying vec3 dir;

void vertex() {
	dir = normalize(VERTEX);
}

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.71, 0.113, 0.419));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

// dead stars: one per cell at most, grey, a few bigger ones with a faint cross
float stars(vec3 d, float scale, float keep) {
	vec3 p = d * scale;
	vec3 c = floor(p);
	vec3 f = fract(p) - 0.5;
	float h = hash(c);
	if (h > keep) return 0.0;
	vec3 o = vec3(hash(c + 1.3), hash(c + 2.7), hash(c + 4.1)) - 0.5;
	vec3 q = f - o * 0.6;
	float r = length(q);
	float sz = mix(0.035, 0.11, pow(hash(c + 7.7), 6.0));
	float s = smoothstep(sz, 0.0, r);
	float cross = (smoothstep(0.012, 0.0, abs(q.x)) + smoothstep(0.012, 0.0, abs(q.y))) * smoothstep(sz * 3.5, 0.0, r) * step(0.9, hash(c + 9.1));
	return (s + cross * 0.35) * mix(0.25, 1.0, hash(c + 5.5));
}

void fragment() {
	vec3 d = normalize(dir);
	float y = d.y;
	// the grey: black above, a dead haze round the middle, a pale glow from the abyss below
	vec3 top = vec3(0.012, 0.012, 0.014);
	vec3 mid = vec3(0.105, 0.105, 0.112);
	vec3 low = vec3(0.30, 0.30, 0.31);
	vec3 col = mix(mid, top, smoothstep(0.02, 0.7, y));
	col = mix(col, low, smoothstep(-0.05, -0.75, y));
	// slow mist bands
	float az = atan(d.z, d.x);
	vec2 mp = vec2(az * 0.6 + TIME * 0.004, y * 2.4);
	float m = texture(noise, mp * 0.7).r * 0.6 + texture(noise, mp * 1.9 + 0.37).r * 0.4;
	float band = smoothstep(0.45, 0.85, m) * (1.0 - smoothstep(0.1, 0.55, abs(y + 0.08)));
	col += vec3(0.07) * band;
	float under = smoothstep(0.5, 0.9, texture(noise, vec2(az * 0.9, y * 1.3) * 0.8 - TIME * 0.003).r) * smoothstep(-0.1, -0.6, y);
	col += vec3(0.08) * under;
	// dead stars, fewer near the haze
	float sv = stars(d, 70.0, 0.22) * 0.55 + stars(d, 150.0, 0.16) * 0.32 + stars(d, 34.0, 0.08) * 0.75;
	col += vec3(0.62, 0.62, 0.64) * sv * smoothstep(-0.25, 0.25, y);

	// the crack: local coords round its centre
	vec3 cr = normalize(cross(crack_up, crack_dir));
	vec3 cu = normalize(cross(crack_dir, cr));
	float facing = dot(d, crack_dir);
	if (facing > 0.0) {
		float x = dot(d, cr) / crack_len;       // -1 .. 1 along the crack
		float v = dot(d, cu);
		float ax = abs(x);
		// a jagged centre line: straight runs and sharp kinks, like cracked glass
		float zig = (abs(fract(x * 2.3 + 0.17) - 0.5) - 0.25) * 0.05 + (abs(fract(x * 5.9 + 0.61) - 0.5) - 0.25) * 0.022 + (abs(fract(x * 13.0) - 0.5) - 0.25) * 0.008;
		float w = crack_w * crack_open * pow(max(0.0, 1.0 - ax * ax), 1.3) * (0.75 + 0.5 * abs(fract(x * 3.7 + 0.3) - 0.5));
		float dv = abs(v - zig);
		// two side branches
		float b1x = (x - 0.32) / 0.28;
		float b1 = abs(v - zig - (x - 0.32) * 0.55) - crack_w * 0.35 * crack_open * max(0.0, 1.0 - b1x * b1x) * step(0.0, b1x + 1.0) * step(x, 0.6);
		float b2x = (x + 0.42) / 0.22;
		float b2 = abs(v - zig + (x + 0.42) * 0.7) - crack_w * 0.3 * crack_open * max(0.0, 1.0 - b2x * b2x) * step(-0.64, x) * step(x, -0.2);
		float in_main = step(dv, w) * step(ax, 1.0);
		float in_br = max(step(b1, 0.0) * step(0.04, x) * step(x, 0.6), step(b2, 0.0) * step(-0.64, x) * step(x, -0.2));
		float inside = max(in_main, in_br) * step(0.0005, crack_open);
		// a rim on the main gap's broken edges only (the thin branches stay rimless: their two
		// edges would merge into one stray line)
		float rim = smoothstep(0.007, 0.0, abs(dv - w)) * step(ax, 1.0) * step(0.0002, w) * crack_open;
		float halo = smoothstep(0.09, 0.0, max(dv - w, 0.0)) * smoothstep(1.2, 0.2, ax) * crack_open;
		// the toy box world through the gap: a warm deep night, brighter toward the star
		vec2 sp = vec2(x * 0.5, (v - zig) / max(0.001, crack_w));
		float star_glow = exp(-ax * 4.0);
		vec3 warm = mix(vec3(0.05, 0.07, 0.2), vec3(0.95, 0.62, 0.22), star_glow * 0.85);
		warm += vec3(1.0, 0.85, 0.5) * stars(d, 260.0, 0.3) * 0.9;
		col = mix(col, warm * crack_glow, inside);
		// a cold white rim on the broken edges, and a faint grey spill round it
		col += vec3(0.85, 0.85, 0.9) * rim * 0.9 * crack_glow;
		col += vec3(0.16, 0.16, 0.17) * halo * (1.0 - inside) * crack_glow;
	}
	ALBEDO = col * dim;
}

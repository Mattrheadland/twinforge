// Bedroom: painted toy surfaces from vertex colour (art pass, Nov 29): the
// alphabet block panels and raised letters, the quilt patches and the rug
// fringe all share this one material, so they cost a single draw.
// COLOR.a: 1 = painted block panel (paint chips at the edges show the wood),
//          0.6 = raised letter (glossier), 0.3 = fabric (soft, fuzzy).
// UV: -1..1 across a panel, used to find its edges.
// Round 6: 0.15 = wallpaper (UV = wall metres): dusty-blue stripes and small
// pale stars, darker toward floor and ceiling; 0.05 = a crayon drawing on
// paper (UV 0..1, UV2.x = picture: 0 house and sun, 1 rainbow).
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 wood : source_color = vec3(0.78, 0.6, 0.38);
uniform vec3 moon : source_color = vec3(0.55, 0.65, 1.0);
varying vec3 wpos;
varying vec3 wn;
float bp_seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}
float bp_star(vec2 p, float r) {
	// five-point star distance (after Inigo Quilez's sdStar5), r = outer radius
	const vec2 k1 = vec2(0.809016994375, -0.587785252292);
	const vec2 k2 = vec2(-0.809016994375, -0.587785252292);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= r;
	vec2 ba = 0.45 * vec2(-k1.y, k1.x) - vec2(0.0, 1.0);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float kind = COLOR.a;
	vec3 c = COLOR.rgb;
	float n = texture(noise_tex, wpos.xz * 1.7 + wpos.y * 0.9).r;
	float n2 = texture(noise_tex, (wpos.xy + wpos.zy) * 3.3).r;
	float rough = 0.55;
	float spec = 0.4;
	if (kind < 0.1) {
		// crayon drawing on cream paper, waxy grain, colours kept soft
		vec2 p = UV;
		float asp = UV2.y;
		float pic = UV2.x;
		float grain = texture(noise_tex, p * vec2(5.0, 5.0 * asp) + pic * 0.37).r;
		float fine = texture(noise_tex, p * vec2(19.0, 19.0 * asp) + 0.13).r;
		float wob = (texture(noise_tex, p * 2.3 + pic).r - 0.5) * 0.02;
		vec3 paper = c * (0.94 + 0.08 * grain);
		vec3 ink = paper;
		float lw = 0.018;
		vec2 q = p + wob;
		if (pic < 0.5) {
			// grass, a house with a roof and door, a sun with rays
			float grass = step(q.y, 0.2 + 0.02 * sin(q.x * 40.0));
			float sky = smoothstep(0.62, 0.72, q.y) * (0.35 + 0.65 * step(0.5, fract(q.x * 14.0 + q.y * 9.0)));
			ink = mix(ink, vec3(0.42, 0.56, 0.72), sky * 0.5);
			ink = mix(ink, vec3(0.34, 0.56, 0.3), grass * (0.55 + 0.45 * step(0.4, fract(q.x * 30.0 - q.y * 12.0))));
			float wall = step(0.24, q.x) * step(q.x, 0.62) * step(0.2, q.y) * step(q.y, 0.48);
			ink = mix(ink, vec3(0.74, 0.4, 0.34), wall * (0.5 + 0.5 * step(0.45, fract((q.x + q.y) * 26.0))));
			float roof = step(abs(q.x - 0.43) * 1.3, 0.72 - q.y) * step(0.48, q.y);
			ink = mix(ink, vec3(0.5, 0.32, 0.24), roof * (0.55 + 0.45 * step(0.4, fract((q.x - q.y) * 24.0))));
			float line = 1.0 - smoothstep(lw * 0.5, lw, min(min(bp_seg(q, vec2(0.24, 0.2), vec2(0.24, 0.48)), bp_seg(q, vec2(0.62, 0.2), vec2(0.62, 0.48))),
				min(bp_seg(q, vec2(0.2, 0.47), vec2(0.43, 0.72)), bp_seg(q, vec2(0.43, 0.72), vec2(0.66, 0.47)))));
			ink = mix(ink, vec3(0.36, 0.22, 0.18), line);
			float door = step(0.38, q.x) * step(q.x, 0.47) * step(0.2, q.y) * step(q.y, 0.36);
			ink = mix(ink, vec3(0.38, 0.28, 0.5), door);
			vec2 sp = (q - vec2(0.84, 0.82)) * vec2(1.0, asp);
			float sun = 1.0 - smoothstep(0.075, 0.09, length(sp));
			float ang = atan(sp.y, sp.x);
			float rays = step(0.11, length(sp)) * step(length(sp), 0.17) * step(0.75, fract(ang * 1.9));
			ink = mix(ink, vec3(0.86, 0.72, 0.3), max(sun * (0.7 + 0.3 * step(0.4, fract(q.x * 40.0))), rays));
		} else {
			// a rainbow with a cloud at each foot and two little stars
			vec2 rp = (q - vec2(0.5, 0.18)) * vec2(1.0, asp);
			float rr = length(rp);
			vec3 rc = vec3(0.0);
			float on = step(0.0, rp.y);
			if (rr > 0.42 && rr < 0.5) rc = vec3(0.76, 0.36, 0.32);
			else if (rr > 0.34 && rr < 0.42) rc = vec3(0.84, 0.62, 0.3);
			else if (rr > 0.26 && rr < 0.34) rc = vec3(0.82, 0.78, 0.38);
			else if (rr > 0.18 && rr < 0.26) rc = vec3(0.44, 0.64, 0.4);
			else if (rr > 0.1 && rr < 0.18) rc = vec3(0.4, 0.52, 0.74);
			else on = 0.0;
			ink = mix(ink, rc, on * (0.55 + 0.45 * step(0.35, fract(atan(rp.y, rp.x) * 9.0 + rr * 30.0))));
			for (int i = 0; i < 2; i++) {
				vec2 cc = vec2(i == 0 ? 0.2 : 0.8, 0.2);
				vec2 d = (q - cc) * vec2(1.0, asp);
				float cl = min(min(length(d - vec2(-0.06, 0.0)), length(d - vec2(0.06, 0.0))), length(d - vec2(0.0, 0.04)));
				ink = mix(ink, vec3(0.86, 0.86, 0.9), 1.0 - smoothstep(0.07, 0.085, cl));
			}
			for (int i = 0; i < 2; i++) {
				vec2 sc = vec2(i == 0 ? 0.18 : 0.8, i == 0 ? 0.8 : 0.86);
				float st = bp_star((q - sc) * vec2(1.0, asp), 0.07);
				ink = mix(ink, vec3(0.84, 0.72, 0.34), 1.0 - smoothstep(0.0, 0.01, st));
			}
		}
		// crayon is waxy and patchy: paper shows through the strokes
		float wax = smoothstep(0.25, 0.6, fine);
		c = mix(paper, mix(paper, ink, 0.82), wax * 0.6 + 0.4);
		c *= 0.92;
		rough = 0.8;
		spec = 0.25;
	} else if (kind < 0.22) {
		// wallpaper: soft two-tone stripes, a small pale star in every other
		// cell, a faint paper texture, darker near the floor and the ceiling
		vec2 w = UV;
		float stripe = smoothstep(0.42, 0.5, abs(fract(w.x / 0.9) - 0.5) * 2.0 - 0.04);
		c *= mix(1.0, 0.9, stripe);
		vec2 cell = vec2(0.9, 0.8);
		vec2 id = floor(w / cell);
		vec2 f = fract(w / cell) - 0.5;
		f.x += mod(id.y, 2.0) * 0.5;
		f.x = fract(f.x + 0.5) - 0.5;
		float st = bp_star(f * cell, 0.085);
		float aa = fwidth(st);
		float starm = 1.0 - smoothstep(-aa, aa, st);
		c = mix(c, vec3(0.62, 0.58, 0.46), starm * 0.4);
		float dot2 = 1.0 - smoothstep(0.02, 0.03, length((fract(w / cell + vec2(0.5, 0.5)) - 0.5) * cell));
		c = mix(c, vec3(0.7, 0.72, 0.74), dot2 * 0.25);
		c *= 0.94 + 0.08 * n2;
		c *= mix(0.82, 1.0, smoothstep(0.0, 1.6, w.y)) * mix(1.0, 0.85, smoothstep(5.0, 9.0, w.y));
		rough = 0.9;
		spec = 0.15;
	} else if (kind > 0.8) {
		// paint: worn and chipped near the panel edges, faint brush streaks
		float edge = max(abs(UV.x), abs(UV.y));
		float chip = smoothstep(0.86, 0.9, edge + (n2 - 0.5) * 0.35);
		chip = max(chip, smoothstep(0.83, 0.86, n2) * 0.8);
		c *= 0.9 + 0.18 * n;
		c = mix(c, wood * (0.85 + 0.3 * n), chip);
		rough = mix(0.42, 0.8, chip);
	} else if (kind > 0.45) {
		c *= 0.95 + 0.1 * n;
		rough = 0.32;
		spec = 0.55;
	} else {
		// fabric
		float f = texture(noise_tex, wpos.xz * 11.0 + wpos.y * 7.0).r;
		c *= 0.82 + 0.3 * f;
		rough = 0.95;
		spec = 0.2;
	}
	// faint cool moonlight catching surfaces that face up, strongest by the window
	float up = smoothstep(0.6, 0.95, wn.y);
	float side = smoothstep(-3.0, 6.0, wpos.x);
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = moon * up * side * 0.07 * (kind > 0.45 ? 1.0 : 0.4);
}

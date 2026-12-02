// The board night game mat: printed card. A navy border with gold stars, a pale-blue track
// ring the coloured spaces sit on, a gold sunburst in the middle, paper grain and scuffs.
// Works in the mat's own space (a disc of radius ~3 on its top face).
shader_type spatial;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float r_out = 3.0;
varying vec3 lpos;
varying vec3 lnrm;
void vertex() {
	lpos = VERTEX;
	lnrm = NORMAL;
}
void fragment() {
	vec2 p = lpos.xz;
	float r = length(p);
	float a = atan(p.y, p.x);
	vec3 card = vec3(0.95, 0.88, 0.72);
	vec3 navy = vec3(0.12, 0.17, 0.38);
	vec3 gold = vec3(0.93, 0.71, 0.25);
	vec3 track = vec3(0.62, 0.8, 0.92);
	vec3 col = card;
	// sunburst rays in the middle
	float rays = smoothstep(0.0, 0.08, sin(a * 16.0)) * smoothstep(1.85, 1.2, r);
	col = mix(col, mix(card, gold, 0.35), rays);
	col = mix(col, gold * 1.05, smoothstep(0.05, 0.0, abs(r - 1.95)) * 0.9);
	// the track ring and its dashed edges
	float tr = smoothstep(0.02, 0.0, abs(r - 2.45) - 0.36);
	col = mix(col, track, tr);
	float edge = smoothstep(0.025, 0.0, abs(abs(r - 2.45) - 0.31));
	float dash = step(0.5, fract(a * 40.0 / 6.2832));
	col = mix(col, vec3(1.0), edge * dash);
	// navy border with stars
	float bd = smoothstep(2.83, 2.86, r);
	col = mix(col, navy, bd);
	float sa = fract(a * 24.0 / 6.2832) - 0.5;
	vec2 sp = vec2(sa * 6.2832 * 2.94 / 24.0, r - 2.94);
	float ang = atan(sp.y, sp.x);
	float star = length(sp) - 0.045 * (0.6 + 0.4 * cos(ang * 5.0));
	col = mix(col, gold, smoothstep(0.012, 0.0, star) * bd);
	col = mix(col, gold, smoothstep(0.012, 0.0, abs(r - 2.81)) * 0.9);
	// side of the mat
	if (abs(lnrm.y) < 0.5) col = navy * 0.9;
	float n1 = texture(noise, p * 1.3).r;
	float n2 = texture(noise, p * 9.0 + 0.3).r;
	col *= 0.9 + 0.12 * n1 + 0.06 * (n2 - 0.5);
	float scuff = smoothstep(0.72, 0.8, texture(noise, p * 0.6 + 0.7).r);
	col = mix(col, card * 1.02, scuff * 0.25);
	ALBEDO = col;
	ROUGHNESS = 0.72 + 0.1 * n2;
	SPECULAR = 0.35;
}

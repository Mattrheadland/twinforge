// Skull Cove: the sea boulder up front (round 5 material pass). The mesh is a
// subdivided icosphere pushed out by fbm once in GDScript, flattened where it
// sits in the sand, with smooth normals; COLOR.r = cavity (how far a vertex
// sits below its neighbours), COLOR.g = ridge (how far above).
// Shading, bottom to top: a little sand caked round the very foot, a dark wet
// band, a crust of barnacles (jittered cells, so no rows) in a ragged band just
// above it, then grey stone in warped strata with dark partings, deep cavity
// darkening, pale weathered ridges, lichen rosettes on the sides and moss over
// the top. A two-scale bump (pits and knobs, then grain) fades with screen
// size so it never sparkles on a phone. Dry stone is matte: high roughness,
// low specular; only the wet band shines.
shader_type spatial;
#include "res://shaders/kit/kit_common.gdshaderinc"
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 stone_lo : source_color = vec3(0.36, 0.36, 0.37);
uniform vec3 stone_hi : source_color = vec3(0.62, 0.61, 0.6);
uniform vec3 moss_col : source_color = vec3(0.27, 0.34, 0.17);
uniform vec3 lichen_col : source_color = vec3(0.74, 0.74, 0.62);
uniform vec3 lichen_col2 : source_color = vec3(0.86, 0.62, 0.22);
uniform vec3 barn_col : source_color = vec3(0.72, 0.7, 0.64);
uniform vec3 sand_col : source_color = vec3(0.84, 0.72, 0.5);
uniform float foot_y = 0.0;
varying vec3 wpos;
float h3(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float vn(vec3 p) { return kn(p); }  // shared lattice-texture noise (kit_common)
float fbm(vec3 p) { return vn(p) * 0.55 + vn(p * 2.1 + 3.1) * 0.3 + vn(p * 4.3 + 7.7) * 0.15; }
// nearest jittered cell point among the 8 cells round p: x = distance, y = cell hash
vec2 cell(vec3 p) {
	vec3 b = floor(p - 0.5);
	float best = 9.0;
	float id = 0.0;
	for (int k = 0; k < 8; k++) {
		vec3 o = vec3(float(k & 1), float((k >> 1) & 1), float((k >> 2) & 1));
		vec3 c = b + o;
		vec3 j = c + 0.15 + 0.7 * vec3(h3(c), h3(c + 1.7), h3(c + 4.3));
		float d = length(p - j);
		if (d < best) { best = d; id = h3(c + 9.1); }
	}
	return vec2(best, id);
}
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float fw = length(fwidth(wpos));
	float fine = 1.0 - smoothstep(0.004, 0.02, fw);
	float mid = 1.0 - smoothstep(0.015, 0.06, fw);
	float cav = COLOR.r;
	float ridge = COLOR.g;
	float lift = wpos.y - foot_y;
	float hgt = clamp(lift / 1.1, 0.0, 1.0);
	// two-scale height for the bump and for per-pixel cavities
	float e = 0.03;
	vec3 p1 = wpos * 4.5;
	vec3 p2 = wpos * 13.0 + 5.0;
	float h1 = fbm(p1), h2 = vn(p2);
	// perf: the bump gradients are scaled by mid / fine below; skip them where those are 0
	vec3 g1 = vec3(0.0);
	vec3 g2 = vec3(0.0);
	if (mid > 0.0) {
		g1 = vec3(fbm(p1 + vec3(e, 0, 0)) - h1, fbm(p1 + vec3(0, e, 0)) - h1, fbm(p1 + vec3(0, 0, e)) - h1) / e * 4.5;
	}
	if (fine > 0.0) {
		g2 = vec3(vn(p2 + vec3(e, 0, 0)) - h2, vn(p2 + vec3(0, e, 0)) - h2, vn(p2 + vec3(0, 0, e)) - h2) / e * 13.0;
	}
	// grey stone in warped beds, alternately lighter and darker, with thin dark
	// partings between some of them
	float warp = fbm(wpos * 1.3) * 0.5;
	float bed = dot(wpos, vec3(0.16, 1.0, 0.1)) * 26.0 + warp * 6.0 + fbm(wpos * 4.0) * 1.5;
	float band = 0.5 + 0.5 * sin(bed);
	float parting = (1.0 - smoothstep(0.0, 0.05 + fw * 6.0, abs(fract(bed / 6.2832 + 0.5) - 0.5))) * step(0.45, vn(vec3(floor(bed / 6.2832), 1.0, 2.0)));
	parting *= smoothstep(0.3, 0.55, vn(wpos * 2.5 + vec3(floor(bed / 6.2832))));
	vec3 c = mix(stone_lo, stone_hi, 0.3 + 0.35 * hgt + 0.35 * fbm(wpos * 2.2));
	c *= mix(vec3(1.06, 1.03, 0.98), vec3(0.76, 0.78, 0.83), smoothstep(0.2, 0.8, band));
	c *= 1.0 - parting * 0.38;
	c *= 0.85 + 0.3 * h1;
	// pits
	float pit = smoothstep(0.7, 0.82, h2) * fine;
	c *= 1.0 - 0.25 * pit;
	// joints: thin dark cracks running mostly up the faces, broken by noise
	float jn = vn(wpos * vec3(2.2, 0.9, 2.2) + 13.0);
	float crk = (1.0 - smoothstep(0.0, 0.018 + fw * 3.0, abs(jn - 0.5))) * smoothstep(0.45, 0.65, vn(wpos * 1.7 + 2.0)) * smoothstep(0.08, 0.3, lift);
	c *= 1.0 - 0.55 * crk;
	// cavities go properly dark, ridges are pale and weathered
	float cv = clamp(smoothstep(0.0, 0.7, cav) + smoothstep(0.5, 0.25, h1) * 0.25, 0.0, 1.0);
	c *= mix(1.0, 0.5, cv);
	c = mix(c, c * 1.28 + vec3(0.05), smoothstep(0.1, 0.7, ridge) * (0.6 + 0.4 * smoothstep(0.5, 0.7, h1)));
	float rgh = 0.93;
	float spec = 0.18;
	// moss over the top, lichen rosettes (grey-green and a few ochre) on the sides
	float up = wn.y + (fbm(wpos * 2.6) - 0.5) * 0.7;
	float moss = smoothstep(0.5, 0.82, up) * smoothstep(0.3, 0.55, hgt);
	c = mix(c, moss_col * (0.7 + 0.6 * vn(wpos * 9.0)), moss * 0.88);
	rgh = mix(rgh, 1.0, moss);
	if (fine > 0.0) {   // perf: lichen is scaled by fine
		float ln = vn(wpos * 24.0 + 11.0);
		float side = smoothstep(0.25, 0.55, hgt) * (1.0 - moss);
		side *= smoothstep(0.35, 0.6, vn(wpos * 2.0 + 17.0));
		float lic = smoothstep(0.72, 0.76, ln) * side;
		float lring = (smoothstep(0.68, 0.72, ln) - smoothstep(0.72, 0.76, ln)) * side;
		float lic2 = smoothstep(0.8, 0.84, vn(wpos * 18.0 + 31.0)) * side * (1.0 - cv);
		c = mix(c, lichen_col * (0.85 + 0.25 * vn(wpos * 30.0)), lic * 0.28 * fine);
		c *= 1.0 - 0.06 * lring * fine;
		c = mix(c, lichen_col2, lic2 * 0.18 * fine);
	}
	// barnacle crust: jittered cells in a ragged band just above the wet foot
	float bz = (1.0 - smoothstep(0.18, 0.34, lift + (vn(wpos * 3.0) - 0.5) * 0.18)) * smoothstep(0.05, 0.1, lift);
	// perf: outside the band (bz = 0) no cell can be present, so skip the search
	float barn = 0.0;
	if (bz > 0.0) {
		vec2 bc = cell(wpos * 22.0);
		float present = step(1.0 - bz * 0.9, bc.y);
		float rad = 0.3 + 0.14 * fract(bc.y * 7.0);
		barn = (1.0 - smoothstep(rad - 0.08, rad, bc.x)) * present;
		float hole = 1.0 - smoothstep(0.08, 0.15, bc.x);
		vec3 barnc = mix(barn_col * (0.75 + 0.3 * fract(bc.y * 13.0)), vec3(0.2, 0.18, 0.16), hole * 0.7);
		// each barnacle is a little cone: lit on its upper side, shaded below
		barnc *= 0.6 + 0.5 * smoothstep(rad, 0.08, bc.x);
		c = mix(c, barnc, barn * mix(0.5, 1.0, fine));
	}
	c = mix(c, c * 0.85 + barn_col * 0.1, bz * 0.3 * (1.0 - fine));
	// the wet dark band, then sand caked round the very foot
	float wet = 1.0 - smoothstep(0.04, 0.2, lift + (vn(wpos * 4.0) - 0.5) * 0.06);
	c *= mix(1.0, 0.5, wet * (1.0 - barn * 0.5));
	rgh = mix(rgh, 0.35, wet);
	spec = mix(spec, 0.5, wet);
	float sand = 1.0 - smoothstep(0.02, 0.09, lift + (vn(wpos * 9.0) - 0.5) * 0.06);
	c = mix(c, sand_col * (0.8 + 0.3 * vn(wpos * 25.0)), sand * 0.9);
	rgh = mix(rgh, 0.95, sand);
	spec = mix(spec, 0.2, sand);
	// bump: knobs and pits, then grain close up; barnacles stand proud
	vec3 g = g1 * 0.035 * mid + g2 * 0.012 * fine;
	g -= wn * dot(g, wn);
	vec3 pn = normalize(wn - g * (1.0 - sand * 0.7));
	NORMAL = normalize((VIEW_MATRIX * vec4(pn, 0.0)).xyz);
	ALBEDO = stage_light(c, wpos);
	ROUGHNESS = rgh;
	SPECULAR = spec;
}

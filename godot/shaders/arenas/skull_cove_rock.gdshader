// Skull Cove: the smooth sea boulder up front (round 4). The mesh is a
// subdivided icosphere pushed out by fbm once in GDScript, flattened where it
// sits in the sand, with smooth normals; COLOR.r = cavity (how far a vertex
// sits below its neighbours), COLOR.g = ridge (how far above).
// Shading: sandy grey stone in soft sedimentary strata, dark cavities and
// sun-bleached ridges, moss and lichen on what faces up, a crust of barnacles
// and limpets in a band above the wet dark foot, and a fine grain bump that
// fades out with screen size so it never sparkles on a phone.
shader_type spatial;
#include "res://shaders/kit/kit_common.gdshaderinc"
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 stone_lo : source_color = vec3(0.29, 0.285, 0.275);
uniform vec3 stone_hi : source_color = vec3(0.56, 0.54, 0.5);
uniform vec3 moss_col : source_color = vec3(0.27, 0.34, 0.15);
uniform vec3 lichen_col : source_color = vec3(0.78, 0.76, 0.6);
uniform vec3 barn_col : source_color = vec3(0.88, 0.85, 0.78);
uniform float foot_y = 0.0;
varying vec3 wpos;
float h3(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float vn(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { return vn(p) * 0.55 + vn(p * 2.1 + 3.1) * 0.3 + vn(p * 4.3 + 7.7) * 0.15; }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float fw = length(fwidth(wpos));
	float fine = 1.0 - smoothstep(0.004, 0.02, fw);
	float cav = COLOR.r;
	float ridge = COLOR.g;
	float hgt = clamp((wpos.y - foot_y) / 1.1, 0.0, 1.0);
	// soft strata: warped horizontal beds, alternately warm and cool, with a
	// thin darker parting between some of them
	float warp = fbm(wpos * 1.3) * 0.5;
	float bed = wpos.y * 5.5 + warp * 3.0;
	float band = 0.5 + 0.5 * sin(bed);
	float parting = (1.0 - smoothstep(0.0, 0.08 + fw * 6.0, abs(fract(bed / 6.2832 + 0.5) - 0.5))) * step(0.45, vn(vec3(floor(bed / 6.2832), 1.0, 2.0)));
	vec3 c = mix(stone_lo, stone_hi, 0.35 + 0.45 * hgt + 0.2 * fbm(wpos * 2.2));
	c *= mix(vec3(1.07, 1.01, 0.92), vec3(0.9, 0.95, 1.03), band);
	c *= 1.0 - parting * 0.3;
	// cavities collect dark grime, ridges are sun-bleached
	c *= mix(1.0, 0.62, smoothstep(0.0, 0.8, cav));
	c = mix(c, c * 1.18 + vec3(0.04, 0.035, 0.025), smoothstep(0.1, 0.8, ridge));
	float rgh = 0.85;
	// moss on the top, lichen rosettes on the sunny sides
	float up = wn.y + (fbm(wpos * 2.6) - 0.5) * 0.7;
	float moss = smoothstep(0.6, 0.9, up) * smoothstep(0.3, 0.55, hgt);
	c = mix(c, moss_col * (0.75 + 0.5 * vn(wpos * 9.0)), moss * 0.8);
	rgh = mix(rgh, 0.95, moss);
	float lic = smoothstep(0.74, 0.8, vn(wpos * 12.0 + 11.0)) * smoothstep(0.4, 0.6, vn(wpos * 2.0 + 4.0)) * (1.0 - moss) * smoothstep(0.2, 0.5, hgt);
	c = mix(c, lichen_col * (0.8 + 0.3 * vn(wpos * 30.0)), lic * 0.4 * mix(0.4, 1.0, fine));
	// barnacle crust: a band of pale cones just above the wet foot, thinning upward
	float bz = (1.0 - smoothstep(0.15, 0.5, wpos.y - foot_y + (vn(wpos * 3.0) - 0.5) * 0.2)) * smoothstep(0.02, 0.08, wpos.y - foot_y);
	vec3 bc = wpos * 18.0;
	vec3 bi = floor(bc);
	vec3 bf = fract(bc) - 0.5;
	float bh = h3(bi);
	float bd = length(bf + (vec3(h3(bi + 1.3), h3(bi + 2.7), h3(bi + 5.1)) - 0.5) * 0.4);
	float barn = (1.0 - smoothstep(0.18, 0.3, bd)) * step(1.0 - bz * 0.9, bh);
	float hole = 1.0 - smoothstep(0.03, 0.08, bd);
	vec3 barnc = mix(barn_col * (0.85 + 0.2 * bh), vec3(0.18, 0.16, 0.14), hole * 0.8);
	c = mix(c, barnc, barn * mix(0.35, 1.0, fine));
	c = mix(c, c * 0.8 + barn_col * 0.12, bz * 0.35 * (1.0 - fine));
	// the wet dark foot where the sand stays damp
	float wet = 1.0 - smoothstep(0.0, 0.12, wpos.y - foot_y + (vn(wpos * 4.0) - 0.5) * 0.06);
	c *= mix(1.0, 0.55, wet);
	rgh = mix(rgh, 0.2, wet);
	// fine grain bump from the 3D noise, close up only
	float e = 0.03;
	float n0 = fbm(wpos * 11.0);
	vec3 g = vec3(fbm((wpos + vec3(e, 0, 0)) * 11.0) - n0, fbm((wpos + vec3(0, e, 0)) * 11.0) - n0, fbm((wpos + vec3(0, 0, e)) * 11.0) - n0) / e;
	g -= wn * dot(g, wn);
	vec3 pn = normalize(wn - g * mix(0.012, 0.035, fine));
	NORMAL = normalize((VIEW_MATRIX * vec4(pn, 0.0)).xyz);
	ALBEDO = stage_light(c, wpos);
	ROUGHNESS = rgh;
	SPECULAR = mix(0.4, 0.65, wet);
}

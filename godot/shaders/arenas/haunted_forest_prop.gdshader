// Haunted Forest sculpted props (round 3/4 art pass): the stones, standing
// stones, glowing mushrooms, crawling roots, hollow logs and rising spores in
// one vertex-coloured mesh. COLOR.rgb = linear albedo (moss, strata, wet foot
// baked per vertex), COLOR.a = cavity (0 crevice .. 1 exposed).
// UV.x = material: 0 stone, 1 mushroom cap (painted spots), 2 gills, 3 stem
// and skirt, 4 cap with raised spot domes, 5 spot dome, 6 spore, 7 bark (roots
// and logs), 8 log end grain and hollow. UV.y = per-piece seed (+ 10 for the
// violet mushrooms; spore phase). UV2: cap coordinates (x round the cap 0..1,
// y stem 0 .. crown 1); stone x = crack, y = cyan bounce from the nearest
// cluster; bark x = round 0..1, y = metres along; end grain x = 0 rim .. 1
// inner edge, > 1 down the hollow; spore = quad corner.
// Fine patterns fade by screen derivative.
shader_type spatial;
#include "res://shaders/kit/kit_common.gdshaderinc"
uniform vec3 glow_a : source_color = vec3(0.25, 0.92, 1.0);
uniform vec3 glow_b : source_color = vec3(0.75, 0.45, 1.0);
uniform float gill_e = 3.2;
uniform float cap_e = 0.35;
uniform vec4 cl_pts[10];            // glowing clusters: world xyz + reach (bark bounce)
uniform int cl_count = 0;
varying vec3 wpos;
float hf_h(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float hf_n(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hf_h(i), hf_h(i + vec3(1,0,0)), f.x), mix(hf_h(i + vec3(0,1,0)), hf_h(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hf_h(i + vec3(0,0,1)), hf_h(i + vec3(1,0,1)), f.x), mix(hf_h(i + vec3(0,1,1)), hf_h(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float hf_aa(float q) { return 1.0 - smoothstep(0.18, 0.45, fwidth(q)); }
void vertex() {
	if (UV.x > 5.5 && UV.x < 6.5) {
		// spore: drift up from the cluster, swell then fade, always face the camera
		float ph = UV.y;
		float t = fract(TIME * 0.055 + ph);
		float sz = 0.04 * sin(t * 3.14159) * (0.7 + 0.6 * fract(ph * 7.3));
		VERTEX += vec3(sin(TIME * 0.6 + ph * 40.0) * 0.18 * t, t * 2.2, cos(TIME * 0.5 + ph * 23.0) * 0.12 * t);
		VERTEX += (INV_VIEW_MATRIX[0].xyz * UV2.x + INV_VIEW_MATRIX[1].xyz * UV2.y) * sz;
	}
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 alb = COLOR.rgb;
	float cav = COLOR.a;
	float id = floor(UV.x + 0.001);
	float seed = mod(UV.y, 10.0);
	vec3 gc = UV.y >= 10.0 ? glow_b : glow_a;
	vec2 q = UV2;
	float rough = 0.85;
	float spec = 0.4;
	float soil = 1.0;
	vec3 em = vec3(0.0);
	float m = hf_n(wpos * 2.7) * 0.6 + hf_n(wpos * 7.9) * 0.4;
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	if (id < 0.5) {
		// stone: grain bump, broad mottle, thin strata lines in world height that
		// fade with distance, pale lichen rosettes, dark crack lines (q.x)
		float fw = length(fwidth(wpos));
		float fine = 1.0 - smoothstep(0.004, 0.02, fw);
		float e = 0.035;
		float g0 = hf_n(wpos * 11.0);
		vec3 gb = vec3(hf_n(wpos * 11.0 + vec3(e, 0.0, 0.0)) - g0, hf_n(wpos * 11.0 + vec3(0.0, e, 0.0)) - g0, hf_n(wpos * 11.0 + vec3(0.0, 0.0, e)) - g0) / e;
		NORMAL = normalize(NORMAL - (VIEW_MATRIX * vec4(gb, 0.0)).xyz * 0.018 * fine);
		alb *= 0.82 + 0.42 * m;
		float sl = wpos.y * 7.0 + hf_n(wpos * 1.3) * 3.0;
		alb *= 1.0 - 0.3 * smoothstep(0.62, 1.0, sin(sl * 3.14159)) * hf_aa(sl);
		alb *= 1.0 + 0.2 * smoothstep(0.6, 1.0, sin(sl * 3.14159 + 1.6)) * hf_aa(sl);
		float lich = smoothstep(0.68, 0.76, hf_n(wpos * 6.5 + 3.0)) * cav * hf_aa(wpos.x * 6.5);
		float speck = smoothstep(0.8, 0.86, hf_n(wpos * 23.0 + 9.0)) * fine * cav;
		alb = mix(alb, vec3(0.6, 0.66, 0.52), lich * 0.55);
		alb = mix(alb, vec3(0.78, 0.8, 0.7), speck * 0.5);
		alb *= mix(0.35, 1.0, cav);
		alb *= 1.0 - 0.8 * q.x;
		rough = mix(0.92, 0.6, cav * (1.0 - lich));
		// faint cool moonlit edge, and the cyan glow thrown by the mushrooms
		em = vec3(0.22, 0.28, 0.55) * (fr * 0.45 + 0.03) * cav;
		em += glow_a * q.y * (0.22 + 0.8 * fr) * mix(0.5, 1.0, cav) * 0.7;
	} else if (id < 1.5 || (id > 3.5 && id < 4.5)) {
		// cap: soft spots (painted ones only on the small caps), a darker band
		// toward the rim, a glowing rim lip and a cyan fresnel edge
		vec2 g = vec2(q.x * 9.0, q.y * 3.4) + seed * 3.1;
		vec2 gi = floor(g);
		vec2 o = vec2(hf_h(vec3(gi, seed)), hf_h(vec3(gi, seed + 4.0))) * 0.5 + 0.25;
		float d = length((fract(g) - o) * vec2(1.0, 1.6));
		float keep = step(0.35, hf_h(vec3(gi, seed + 9.0))) * smoothstep(0.15, 0.4, q.y) * (1.0 - smoothstep(0.88, 0.98, q.y));
		float spot = (1.0 - smoothstep(0.12 + 0.06 * hf_h(vec3(gi, seed + 2.0)), 0.2 + 0.06 * hf_h(vec3(gi, seed + 2.0)), d)) * keep * hf_aa(g.x);
		spot *= id < 1.5 ? 1.0 : 0.0;
		// fine radial streaks on the dome
		float st = hf_n(vec3(q.x * 60.0, q.y * 4.0, seed)) * hf_aa(q.x * 60.0);
		alb *= mix(0.62, 1.06, smoothstep(0.0, 0.7, q.y)) * (0.92 + 0.12 * st);
		alb = mix(alb, vec3(0.86, 0.94, 0.98), spot);
		float rim = 1.0 - smoothstep(0.0, 0.09, q.y);
		alb *= mix(0.6, 1.0, cav);
		float f2 = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
		em = gc * (cap_e * (0.35 + 1.1 * f2) + rim * 2.0) + vec3(0.75, 0.92, 1.0) * spot * 0.45;
		rough = 0.4;
		spec = 0.55;
	} else if (id < 2.5) {
		// gills: fine radial ribs glowing from inside, brightest at the rim
		float rq = q.x * 64.0;
		float rib = smoothstep(0.2, 0.9, abs(sin(rq * 3.14159)));
		float aa = hf_aa(rq);
		float lum = mix(0.65, 0.65 + 0.45 * rib, aa);
		alb = mix(alb, gc * 0.5, 0.5) * lum;
		em = gc * gill_e * lum * mix(0.35, 1.0, q.y);
		rough = 0.6;
	} else if (id < 3.5) {
		// stem and skirt: soft vertical fibres, a faint glow wicking up from the gills
		float fq = q.x * 24.0;
		alb *= 0.9 + 0.12 * hf_n(vec3(fq, q.y * 3.0, seed)) * hf_aa(fq);
		alb *= mix(0.55, 1.0, cav);
		em = gc * 0.28 * smoothstep(0.4, 1.0, q.y) + gc * fr * 0.25;
		rough = 0.6;
	} else if (id < 5.5) {
		// raised spot dome: pale, a touch glossy, lit faintly from inside
		alb = vec3(0.82, 0.9, 0.95) * (0.9 + 0.1 * m);
		em = vec3(0.7, 0.92, 1.0) * (0.4 + 0.5 * smoothstep(1.0, 0.0, q.y)) + gc * fr * 0.6;
		rough = 0.35;
		spec = 0.6;
		soil = 0.0;
	} else if (id < 6.5) {
		// spore: a soft glowing dot
		if (length(q) > 1.0) discard;
		alb = vec3(0.0);
		em = gc * (2.6 * (1.0 - smoothstep(0.0, 1.0, length(q))) + 0.6);
		rough = 1.0;
		soil = 0.0;
	} else if (id < 7.5) {
		// bark: deep grooves running along the wood, broken by noise, pale ridges
		float gq = q.x * 26.0 + hf_n(vec3(q.y * 1.6, seed, 0.0)) * 3.0;
		float aa = hf_aa(gq);
		float groove = smoothstep(0.55, 0.95, abs(sin(gq * 3.14159))) * aa;
		float plate = hf_n(vec3(q.x * 9.0, q.y * 2.2, seed));
		alb *= (0.85 + 0.3 * plate) * (1.0 - 0.38 * groove);
		alb *= mix(0.6, 1.0, cav);
		// moonlit rim and a little sheen on the ridges so the logs read against the floor
		em = vec3(0.22, 0.26, 0.55) * (fr * 1.5 + 0.05 + 0.08 * (1.0 - groove)) * cav;
		rough = 0.9;
		// cyan light thrown onto the wood by the mushrooms growing nearby
		float g = 0.0;
		for (int i = 0; i < cl_count; i++) {
			vec3 dv = cl_pts[i].xyz - wpos;
			float dl = length(dv);
			g += clamp(dot(NORMAL, (VIEW_MATRIX * vec4(dv / max(dl, 0.01), 0.0)).xyz), 0.0, 1.0) * pow(1.0 - clamp(dl / cl_pts[i].w, 0.0, 1.0), 2.0);
		}
		em += glow_a * min(g, 1.2) * 0.5 * mix(0.6, 1.0, cav);
	} else {
		// end grain: growth rings on the broken rim, then a black hollow
		if (q.x <= 1.0) {
			float rq = q.x * 7.0 + hf_n(wpos * 6.0) * 0.6;
			alb *= 0.82 + 0.25 * smoothstep(0.3, 0.9, abs(sin(rq * 3.14159))) * hf_aa(rq);
			alb *= 0.9 + 0.2 * m;
		} else {
			alb *= 0.6 + 0.4 * m;
		}
		rough = 0.92;
	}
	// wear: soil and damp creeping up from the floor
	float foot = 1.0 - smoothstep(-0.05, 0.35, wpos.y);
	float dirt = clamp(foot * 0.8 + (1.0 - cav) * 0.3, 0.0, 1.0) * grime * soil;
	alb = mix(alb, alb * grime_col * 2.2, dirt * 0.75);
	rough = clamp(rough + dirt * 0.1, 0.05, 1.0);
	ALBEDO = stage_light(alb, wpos);
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = em;
}

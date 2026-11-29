// Castle Courtyard cobbles (graphics thread, art-review pass).
// Round 4: a Voronoi pavement in one mesh. Each stone is its cell: a
// bevelled shoulder up from the joint and a low domed top. COLOR.rgb = the
// stone's tint (linear), COLOR.a = polish (worn smooth and pale in the fight
// lane); UV.x = height up the stone (0 at the joint, 0.86 at the shoulder, 1
// at the crown); UV.y = old per-stone wetness (unused since round 7); UV2.x =
// per-stone id, UV2.y = closeness to the walls (darker, mossier).
// Dirt and moss pack the joints and creep up the shoulders away from the
// lane, a fine stone grain bump fades with screen footprint, and contrast
// eases off with distance so the floor stays calm behind the fighters.
shader_type spatial;
uniform vec3 moss_col : source_color = vec3(0.24, 0.32, 0.16);
uniform vec3 dirt_col : source_color = vec3(0.1, 0.085, 0.07);
uniform vec3 calm_col : source_color = vec3(0.47, 0.44, 0.4);
uniform vec4 glow_pts[8];          // world xyz + radius: warm pools (inner yard)
uniform int glow_count = 0;
uniform vec3 glow_col : source_color = vec3(1.0, 0.6, 0.3);
uniform float glow_energy = 1.4;
// round 7: the puddle (centre, radii, turn) so the damp halo is painted per
// pixel, a soft fade instead of a stepped ring of whole wet stones
uniform vec2 pud_c = vec2(2.55, 3.35);
uniform vec2 pud_r = vec2(1.05, 0.55);
uniform float pud_rot = -0.25;
#include "res://shaders/kit/kit_common.gdshaderinc"
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float polish = COLOR.a;
	float h = UV.x;
	vec2 po = wpos.xz - pud_c;
	vec2 pq = vec2(po.x * cos(pud_rot) + po.y * sin(pud_rot), -po.x * sin(pud_rot) + po.y * cos(pud_rot));
	float pd = length(pq / pud_r) + (kn(vec3(wpos.xz * 1.6, 2.0)) - 0.5) * 0.6;
	float wet = 1.0 - smoothstep(0.7, 2.1, pd);
	wet *= wet * (3.0 - 2.0 * wet);
	float id = UV2.x;
	float wall = UV2.y;
	float fp = fwidth(wpos.x) + fwidth(wpos.z);
	float fine = 1.0 - smoothstep(0.012, 0.04, fp);
	float far = smoothstep(7.0, 17.0, length(wpos - CAMERA_POSITION_WORLD));
	float m1 = kn(wpos * 5.0 + id * 31.0); float m2 = kn(wpos * 17.0 + 3.0);
	float macro = kn(wpos * 0.35 + 11.0);
	vec3 c = COLOR.rgb * (0.88 + 0.2 * m1 * (1.0 - 0.5 * polish)) * (1.0 + 0.12 * (m2 - 0.5) * fine);
	c *= 0.9 + 0.2 * macro;
	// dirt packed in the joints, moss creeping up the shoulders away from the lane
	float cav = smoothstep(0.05, 0.75, h);
	float mossy = clamp(smoothstep(0.4, 0.68, kn(wpos * 1.6 + 7.0) * 0.7 + macro * 0.5) + wall * 0.55, 0.0, 1.0) * (1.0 - polish);
	float mz = (1.0 - smoothstep(0.0, 0.6 + wall * 0.25, h + (m1 - 0.5) * 0.3)) * mossy;
	c = mix(dirt_col * (0.75 + 0.4 * m1), c, mix(mix(0.25, 0.65, far), 1.0, cav));
	c = mix(c, moss_col * (0.8 + 0.4 * m2), mz * mix(0.9, 0.5, far));
	// moss caps on the odd edge stone, sun-dusted crowns, a worn sheen in the lane
	c = mix(c, moss_col * 1.1, smoothstep(0.76, 0.9, kn(wpos * 3.1 + 2.0) + wall * 0.12) * smoothstep(0.6, 1.0, h) * (1.0 - polish) * 0.6);
	// round 5: only a faint lift on the crowns (the top highlight was the
	// busiest thing on screen); the lane gets a soft dusty pallor instead
	c *= 1.0 + 0.04 * smoothstep(0.75, 1.0, h);
	c = mix(c, c * 0.9 + vec3(0.05, 0.045, 0.04), polish * 0.5);
	// damp halo round the puddle: darker, slightly cooler, glossy stone with the
	// joints soaked almost black, fading out softly over a stone or two
	c = mix(c, c * vec3(0.34, 0.35, 0.38), wet * 0.92);
	c *= 1.0 - 0.35 * wet * (1.0 - cav);
	// calm with distance: stone-to-stone contrast drops toward one soft average
	c = mix(c, mix(c, calm_col * (0.85 + 0.3 * macro), 0.55), far);
	ALBEDO = stage_light(c, wpos);
	float rough = mix(0.92, 0.48, polish * cav) + (m2 - 0.5) * 0.1 * fine;
	// damp, not mirror-wet: a soft gloss (a hard mirror picked up the bright
	// sky and turned the damp stones paler instead of darker)
	ROUGHNESS = clamp(mix(rough, 0.55, wet * cav), 0.04, 1.0);
	SPECULAR = mix(0.4, 0.28, wet);
	// fine pitted grain on the stone faces
	float e = 0.02;
	vec3 gp = wpos * 23.0;
	float g0 = kn(gp);
	vec2 gb = vec2(kn(gp + vec3(e * 23.0, 0.0, 0.0)) - g0, kn(gp + vec3(0.0, 0.0, e * 23.0)) - g0);
	NORMAL = normalize(NORMAL - (VIEW_MATRIX * vec4(gb.x, 0.0, gb.y, 0.0)).xyz * 0.35 * fine * cav * (1.0 - polish * 0.7) * (1.0 - wet * 0.8));
	vec3 glow = vec3(0.0);
	for (int i = 0; i < glow_count; i++) {
		float a = clamp(1.0 - distance(wpos.xz, glow_pts[i].xz) / glow_pts[i].w, 0.0, 1.0);
		glow += vec3(a * a);
	}
	EMISSION = c * glow_col * glow * glow_energy;
}

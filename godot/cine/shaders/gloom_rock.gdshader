// The Gloom's stone (cine/sets/gloom.gd): black rock, the throne's glossy obsidian, the forge's
// iron and the frozen toys all share this one shader (one compile), each with its own values.
// No colour: greys and black. Detail is procedural (triplanar noise, strata, ash on the tops),
// and the only warm light is a fake point light from the forge's red mouth (glow_*), so the
// set needs no real lights beyond the two dim directional ones.
shader_type spatial;
render_mode cull_back;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 base_col : source_color = vec3(0.06, 0.06, 0.065);
uniform vec3 top_col : source_color = vec3(0.32, 0.32, 0.33);   // ash settled on the tops
uniform float top_k = 1.0;
uniform float detail = 0.25;          // triplanar scale (1/m)
uniform float strata = 0.6;           // banding strength
uniform float strata_f = 0.9;         // bands per metre
uniform float gloss = 0.0;            // 0 rough rock .. 1 polished obsidian
uniform float metal = 0.0;
uniform float use_vcol = 0.0;         // frozen toys: the grey the paint drained to, from COLOR.r
uniform float frost = 0.0;            // frozen toys: a fine grey frost speckle
uniform vec3 rim_col : source_color = vec3(0.45, 0.45, 0.5);
uniform float rim_k = 0.5;
uniform vec3 glow_pos = vec3(0.0);    // the forge's mouth (world)
uniform vec3 glow_col : source_color = vec3(1.0, 0.16, 0.06);
uniform float glow_e = 0.0;
uniform float glow_r = 9.0;
uniform vec3 glow2_pos = vec3(0.0);   // a second warm source (Czernobog's eyes when they flare)
uniform vec3 glow2_col : source_color = vec3(1.0, 0.1, 0.06);
uniform float glow2_e = 0.0;
uniform float glow2_r = 4.0;

varying vec3 wp;
varying vec3 wn;
varying vec4 vc;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vc = COLOR;
}

float tri(vec3 p, vec3 n) {
	vec3 b = pow(abs(n), vec3(4.0));
	b /= (b.x + b.y + b.z + 0.0001);
	return texture(noise, p.zy).r * b.x + texture(noise, p.xz).r * b.y + texture(noise, p.xy).r * b.z;
}

vec3 fake_light(vec3 lp, vec3 lc, float e, float r, vec3 n, vec3 alb) {
	vec3 d = lp - wp;
	float dd = dot(d, d);
	float att = r * r / (dd + r * r);
	att *= att;
	float lam = max(0.0, dot(n, normalize(d))) * 0.85 + 0.15;
	return lc * e * att * lam * (alb + 0.04);
}

void fragment() {
	vec3 n = normalize(wn);
	float n1 = tri(wp * detail, n);
	float n2 = tri(wp * detail * 4.1 + 0.37, n);
	float n3 = tri(wp * detail * 13.0 + 0.71, n);
	float warp = n1 * 2.0;
	float band = 0.5 + 0.5 * sin((wp.y + warp * 1.6) * strata_f * 6.2832);
	band = smoothstep(0.2, 0.95, band);
	vec3 base = base_col;
	if (use_vcol > 0.5) {
		base = vec3(vc.r);
	}
	vec3 c = base * (0.72 + 0.5 * n2) * (1.0 - strata * 0.35 * band);
	c *= 0.8 + 0.4 * n3;
	// cracks: thin dark lines where the noise folds
	float crk = smoothstep(0.03, 0.0, abs(n2 - 0.5)) * (1.0 - gloss * 0.7);
	c *= 1.0 - crk * 0.6;
	// ash on everything that faces up
	float up = smoothstep(0.35, 0.9, n.y + (n2 - 0.5) * 0.5) * top_k;
	c = mix(c, top_col * (0.8 + 0.4 * n3), up * (use_vcol > 0.5 ? 0.45 : 1.0));
	// frost speckle on the frozen toys
	float sp = smoothstep(0.78, 0.86, tri(wp * 9.0, n)) * frost;
	c = mix(c, vec3(0.78), sp * 0.6);
	ALBEDO = c;
	METALLIC = metal;
	ROUGHNESS = mix(0.86, 0.18, gloss) + n3 * 0.08;
	SPECULAR = mix(0.35, 0.7, gloss);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 em = rim_col * fres * rim_k * (0.6 + 0.4 * n3);
	em += fake_light(glow_pos, glow_col, glow_e, glow_r, n, c);
	em += fake_light(glow2_pos, glow2_col, glow2_e, glow2_r, n, c);
	em += vec3(0.9) * sp * 0.08;
	EMISSION = em;
}

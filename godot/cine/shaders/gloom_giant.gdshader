// Czernobog in the Gloom (cine/sets/gloom.gd): his own model's paint drained to charcoal and
// black, with a glossy purple-black sheen on the highlights (the one colour the Gloom keeps
// besides his eyes), his red cracks dead until his eyes flare (crack_e), and a fake warm light
// from the forge and from his own eyes. The same shader paints his big hands and wing bones,
// which have no texture: use_tex = false gives them a procedural leathery, scaled skin, with
// COLOR marking claws (g: glossy black) and the gauntlet's metal (r) and gem (b).
// hide_a / hide_b: spheres (world) where his model's own fists are cut away, so the detailed
// hands can take their place in the close shot.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform sampler2D emit_tex : hint_default_black, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform bool use_tex = true;
uniform float bright = 0.62;
uniform float skin_scale = 3.0;
uniform vec3 sheen_col : source_color = vec3(0.44, 0.42, 0.48);
uniform float sheen_k = 0.55;
uniform vec3 rim_col : source_color = vec3(0.5, 0.5, 0.56);
uniform float rim_k = 0.7;
uniform vec3 crack_col : source_color = vec3(1.0, 0.12, 0.08);
uniform float crack_e = 0.0;
uniform vec3 gem_col : source_color = vec3(0.55, 0.25, 0.95);
uniform float gem_e = 0.35;
uniform vec3 glow_pos = vec3(0.0);
uniform vec3 glow_col : source_color = vec3(1.0, 0.16, 0.06);
uniform float glow_e = 0.0;
uniform float glow_r = 9.0;
uniform vec3 glow2_pos = vec3(0.0);
uniform vec3 glow2_col : source_color = vec3(1.0, 0.1, 0.06);
uniform float glow2_e = 0.0;
uniform float glow2_r = 3.0;
uniform vec3 hide_a = vec3(0.0);
uniform float hide_ar = 0.0;
uniform vec3 hide_b = vec3(0.0);
uniform float hide_br = 0.0;
uniform float shade = 0.0;            // 1 = a black silhouette (rim only)

varying vec3 wp;
varying vec3 wn;
varying vec3 op;
varying vec4 vc;
varying vec3 onm;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	op = VERTEX;
	onm = NORMAL;
	vc = COLOR;
}

vec3 fake_light(vec3 lp, vec3 lc, float e, float r, vec3 n, vec3 alb) {
	vec3 d = lp - wp;
	float dd = dot(d, d);
	float att = r * r / (dd + r * r);
	att *= att;
	float lam = max(0.0, dot(n, normalize(d))) * 0.85 + 0.15;
	return lc * e * att * lam * (alb + 0.05);
}

void fragment() {
	if (hide_ar > 0.0 && distance(wp, hide_a) < hide_ar) discard;
	if (hide_br > 0.0 && distance(wp, hide_b) < hide_br) discard;
	vec3 n = normalize(wn);
	vec3 c;
	float gl = 0.0;
	float crack = 0.0;
	float metal = 0.0;
	float gem = 0.0;
	if (use_tex) {
		vec3 t = texture(albedo_tex, UV).rgb;
		float l = dot(t, vec3(0.299, 0.587, 0.114));
		c = vec3(pow(l, 1.15)) * bright;
		vec2 em = texture(emit_tex, UV).rg;
		gl = em.g;
		crack = em.r;
		// his purple paint (the cracks and gem gauntlets on the toy) goes dead grey here
		NORMAL_MAP = texture(normal_tex, UV).rgb;
		NORMAL_MAP_DEPTH = 0.7;
	} else {
		// leathery skin with small scales, darker in the creases
		vec3 p = op * skin_scale;
		vec3 b = pow(abs(normalize(onm)), vec3(3.0));
		b /= (b.x + b.y + b.z + 0.0001);
		float s1 = texture(noise, p.zy * 1.0).r * b.x + texture(noise, p.xz * 1.0).r * b.y + texture(noise, p.xy * 1.0).r * b.z;
		float s2 = texture(noise, p.zy * 5.0).r * b.x + texture(noise, p.xz * 5.0).r * b.y + texture(noise, p.xy * 5.0).r * b.z;
		float scales = smoothstep(0.42, 0.62, s2);
		c = vec3(0.11 + 0.07 * s1) * (0.75 + 0.35 * scales) * bright / 0.62;
		gl = 0.25 + 0.35 * scales;
		float claw = vc.g;
		metal = vc.r;
		gem = vc.b;
		c = mix(c, vec3(0.025), claw);
		gl = mix(gl, 1.0, claw);
		c = mix(c, vec3(0.32) * (0.8 + 0.3 * s1), metal);
		c = mix(c, vec3(0.08, 0.06, 0.1), gem);
		gl = max(gl, max(metal * 0.7, gem));
	}
	c *= 1.0 - shade;
	ALBEDO = c;
	METALLIC = metal * 0.8;
	ROUGHNESS = mix(0.7, 0.16, gl);
	SPECULAR = 0.5 + 0.3 * gl;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	vec3 em = rim_col * fres * rim_k;
	// the glossy purple-black sheen rides the highlights' edge
	em += sheen_col * pow(fres, 1.6) * gl * sheen_k * (1.0 - shade * 0.5);
	em += crack_col * crack * crack_e * (0.8 + 0.2 * sin(TIME * 3.0 + UV.y * 20.0));
	em += gem_col * gem * gem_e;
	em += fake_light(glow_pos, glow_col, glow_e, glow_r, n, c) * (1.0 - shade);
	em += fake_light(glow2_pos, glow2_col, glow2_e, glow2_r, n, c);
	EMISSION = em;
}

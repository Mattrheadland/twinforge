// Haunted Forest distant forest (round 6): three pine rows and a far ridge
// receding into moonlit fog, with fog banks between the rows. One mesh, drawn
// back to front in index order (transparent, but the pines are opaque and
// write depth), so each bank veils only the rows behind it. Colour and height
// fog are baked per vertex; this adds the moonlit rim on the crowns, a halo
// round the moon in the banks and slow wisps. No scene fog on top.
// UV.x: 0 pine, 1 fog bank. UV.y: rim strength. COLOR.a: bank alpha.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, blend_mix, depth_draw_always, cull_back;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 moon_dir = vec3(0.17, 0.12, -0.98);
uniform vec3 rim_col : source_color = vec3(0.6, 0.72, 1.0);
uniform vec3 halo_col : source_color = vec3(0.42, 0.52, 0.95);
varying vec3 wpos;
varying vec3 wn;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 c = COLOR.rgb;
	float a = COLOR.a;
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	vec3 vd = normalize(wpos - cam);
	vec3 md = normalize(moon_dir);
	// how close to the moon this pixel looks (wide and tight lobes)
	float mh = max(dot(normalize(vec3(vd.x, vd.y * 0.35, vd.z)), normalize(vec3(md.x, md.y * 0.35, md.z))), 0.0);
	float halo = pow(mh, 18.0) * 0.7 + pow(mh, 90.0) * 0.6;
	if (UV.x > 0.5) {
		vec2 q = vec2(wpos.x * 0.045 + TIME * 0.006, wpos.y * 0.16 + wpos.z * 0.05);
		float n1 = texture(noise_tex, q).r;
		float n2 = texture(noise_tex, q * 2.7 + vec2(0.37, -TIME * 0.004)).r;
		a *= smoothstep(0.18, 0.62, n1 * 0.65 + n2 * 0.45);
		c += halo_col * halo * 0.35;
	} else {
		vec3 n = normalize(wn);
		float ndv = clamp(dot(n, -vd), 0.0, 1.0);
		float fres = pow(1.0 - ndv, 3.0);
		// skirt edges turned toward the moon (up and to the right) catch its light
		float side = smoothstep(0.25, 0.85, n.x * 0.85 + n.y * 0.35 - n.z * 0.2);
		// needle clumps: soft light/dark breakup on the crowns
		float nn = texture(noise_tex, vec2(wpos.x * 0.55 + wpos.z * 0.31, wpos.y * 0.8)).r;
		c *= 0.82 + 0.36 * nn;
		c += rim_col * (fres * 0.6 + 0.4) * side * UV.y * (0.1 + halo * 0.45) * (0.7 + 0.6 * nn);
		c += halo_col * halo * 0.04;
	}
	ALBEDO = c;
	ALPHA = a;
}

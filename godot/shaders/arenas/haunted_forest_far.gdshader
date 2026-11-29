// Haunted Forest distant forest (round 6; round 7: soft flat-fill silhouettes): three pine rows and a far ridge
// receding into moonlit fog, with fog banks between the rows. One mesh, drawn
// back to front in index order (transparent, but the pines are opaque and
// write depth), so each bank veils only the rows behind it. Colour and height
// fog are baked per vertex; this adds the moonlit rim on the crowns, a halo
// round the moon in the banks and slow wisps. No scene fog on top.
// UV.x: 0 pine skirt, 0.25 pine underside, 1 fog bank. UV.y: rim strength.
// UV2: pine trunk axis (x, z). COLOR.a: bank alpha.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, blend_mix, depth_draw_always, cull_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 moon_dir = vec3(0.17, 0.12, -0.98);
uniform vec3 rim_col : source_color = vec3(0.6, 0.72, 1.0);
uniform vec3 halo_col : source_color = vec3(0.42, 0.52, 0.95);
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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
		// round 7: broad, slow wisps only (no fine noise), so a bank reads as
		// a soft veil of fog between the rows
		vec2 q = vec2(wpos.x * 0.022 + TIME * 0.005, wpos.y * 0.08 + wpos.z * 0.03);
		float n1 = texture(noise_tex, q).r;
		float n2 = texture(noise_tex, q * 1.9 + vec2(0.37, -TIME * 0.003)).r;
		a *= mix(0.55, 1.0, smoothstep(0.25, 0.7, n1 * 0.7 + n2 * 0.3));
		c += halo_col * halo * 0.35;
	} else {
		// round 7: a soft silhouette. The fill stays flat per row (baked in
		// COLOR with its height fog); only a very broad tonal drift breaks it
		// up. The moonlit edge comes from the true radial direction round the
		// trunk (UV2 = trunk x, z), not the mesh normals, so it rolls softly
		// round the silhouette with no facets: a thin cool rim on both edges,
		// brighter on the side toward the moon. Undersides (UV.x 0.25) get none.
		vec2 rd = normalize(wpos.xz - UV2 + vec2(0.0001));
		vec2 vh = normalize(vd.xz + vec2(0.0001));
		float sil = 1.0 - abs(dot(rd, vh));
		float edge = smoothstep(0.72, 0.99, sil);
		vec2 m2 = normalize(md.xz);
		float toward = clamp(dot(rd, vec2(m2.x, 0.0)) * 3.0 + 0.5, 0.0, 1.0);
		float skirt = 1.0 - step(0.1, UV.x);
		float drift = texture(noise_tex, vec2(wpos.x * 0.03 + wpos.z * 0.02, wpos.y * 0.04)).r;
		c *= 0.95 + 0.1 * drift;
		c += rim_col * edge * skirt * mix(0.35, 1.0, toward) * UV.y * (0.06 + halo * 0.35);
		c += halo_col * halo * 0.04;
	}
	ALBEDO = c;
	ALPHA = a;
}

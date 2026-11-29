// Board ground: real material detail on top of the baked palette colours.
// Four layers per world, each a tileable detail map (RGB around mid-grey, A = roughness)
// plus a normal map: top (floor, meadow, beach, moss), path, cliff (triplanar) and shore.
// Vertex data from the bake: COLOR = palette tint, UV.x = path mask, UV.y = baked AO.
// Compatibility-renderer safe: no derivatives tricks, 8 samplers, ~10 fetches a pixel.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D top_a : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D top_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_a : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_a : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shore_a : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D shore_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

// metres per texture tile
uniform float top_size = 3.0;
uniform float path_size = 2.0;
uniform float cliff_size = 3.0;
uniform float shore_size = 3.0;
uniform float top_rot = 0.0;      // radians, so floorboards can run along the room
uniform float path_rot = 0.0;
// how strongly each layer's normal map bends the light
uniform float top_bump = 1.0;
uniform float path_bump = 1.0;
uniform float cliff_bump = 1.2;
uniform float shore_bump = 0.8;
uniform float detail_contrast = 1.0;
uniform float water_level = -0.9;
uniform float ao_strength = 1.0;
uniform vec3 ao_tint : source_color = vec3(0.32, 0.30, 0.42);
uniform float sheen = 0.0;        // soft fabric rim on the rug
uniform vec3 path_col : source_color = vec3(0.8, 0.6, 0.4);
uniform float path_width = 1.05;  // metres from the centre line to the path edge
uniform float path_soft = 0.06;
uniform vec4 path_border = vec4(1.0, 1.0, 1.0, 0.0); // rgb, width in metres (0 = none)
uniform float cliff_lo = 0.6;     // surface slope (normal.y) where cliffs take over
uniform float cliff_hi = 0.78;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec2 rot2(vec2 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

vec3 to_lin(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

// tangent-space normal (GL, +Y up in the image) on a ground plane -> world-space tilt
vec3 plane_n(vec3 tn, float a, float bump) {
	vec2 t = rot2(vec2(tn.x, -tn.y), a) * bump;
	return vec3(t.x, 0.0, t.y);
}

void fragment() {
	vec3 n = normalize(wnrm);
	float slope = n.y;
	// layer weights
	float w_cliff = smoothstep(cliff_hi, cliff_lo, slope);
	float w_shore = smoothstep(water_level + 0.62, water_level + 0.22, wpos.y) * (1.0 - w_cliff);
	float pd = (1.0 - UV.x) * 2.0;
	float in_path = 1.0 - smoothstep(path_width - path_soft, path_width + path_soft, pd);
	float w_path = in_path * (1.0 - w_cliff) * (1.0 - w_shore * 0.7);
	float border = path_border.a > 0.0 ? smoothstep(path_width - path_border.a - path_soft, path_width - path_border.a + path_soft, pd) * w_path : 0.0;
	float w_top = max(0.0, 1.0 - w_cliff - w_shore - w_path);

	vec4 da = vec4(0.0);
	vec3 dn = vec3(0.0);

	// flat layers: one planar projection each
	if (w_top > 0.001) {
		vec2 uv = rot2(wpos.xz, top_rot) / top_size;
		da += texture(top_a, uv) * w_top;
		dn += plane_n(texture(top_n, uv).xyz * 2.0 - 1.0, -top_rot, top_bump) * w_top;
	}
	if (w_path > 0.001) {
		vec2 uv = rot2(wpos.xz, path_rot) / path_size;
		da += texture(path_a, uv) * w_path;
		dn += plane_n(texture(path_n, uv).xyz * 2.0 - 1.0, -path_rot, path_bump) * w_path;
	}
	if (w_shore > 0.001) {
		vec2 uv = wpos.xz / shore_size;
		da += texture(shore_a, uv) * w_shore;
		dn += plane_n(texture(shore_n, uv).xyz * 2.0 - 1.0, 0.0, shore_bump) * w_shore;
	}
	// cliffs: triplanar on the two side axes plus the top, sharp blend
	if (w_cliff > 0.001) {
		vec3 bw = pow(abs(n), vec3(6.0));
		bw /= (bw.x + bw.y + bw.z);
		vec2 ux = vec2(wpos.z, -wpos.y) / cliff_size;
		vec2 uz = vec2(wpos.x, -wpos.y) / cliff_size + vec2(0.37, 0.11);
		vec2 uy = wpos.xz / cliff_size;
		vec4 ax = texture(cliff_a, ux);
		vec4 az = texture(cliff_a, uz);
		vec4 ay = texture(cliff_a, uy);
		vec3 nx = texture(cliff_n, ux).xyz * 2.0 - 1.0;
		vec3 nz = texture(cliff_n, uz).xyz * 2.0 - 1.0;
		vec3 ny = texture(cliff_n, uy).xyz * 2.0 - 1.0;
		vec3 wx = vec3(0.0, nx.y, nx.x * sign(n.x)) * cliff_bump;
		vec3 wz = vec3(nz.x * sign(n.z), nz.y, 0.0) * cliff_bump;
		vec3 wy = plane_n(ny, 0.0, cliff_bump);
		da += (ax * bw.x + az * bw.z + ay * bw.y) * w_cliff;
		dn += (wx * bw.x + wz * bw.z + wy * bw.y) * w_cliff;
	}

	// bend the smooth surface normal by the detail tilt (UDN-style blend)
	vec3 wn = normalize(n + dn - n * dot(dn, n));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);

	vec3 detail = mix(vec3(1.0), da.rgb * 2.0, detail_contrast);
	vec3 tint = mix(COLOR.rgb, path_col, w_path);
	tint = mix(tint, path_border.rgb, border);
	vec3 col = to_lin(clamp(tint * detail, 0.0, 1.0));
	// baked ambient occlusion with a cool tint in the creases (reads as soft sky shadow)
	float ao = mix(1.0, UV.y, ao_strength * (1.0 - 0.45 * w_cliff));
	col *= mix(ao_tint * 1.6, vec3(1.0), smoothstep(0.25, 1.0, ao)) * mix(0.55, 1.0, ao);
	// wet sand darkens and shines right at the waterline
	float wet = smoothstep(water_level + 0.25, water_level - 0.05, wpos.y);
	col *= mix(1.0, 0.72, wet);
	ALBEDO = col;
	ROUGHNESS = clamp(mix(da.a, 0.25, wet), 0.05, 1.0);
	SPECULAR = 0.4;
	AO = ao;
	AO_LIGHT_AFFECT = 0.35;
	if (sheen > 0.0) {
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		ALBEDO += col * rim * sheen * w_path;
	}
}

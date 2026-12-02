// Felt and fabric: fuzzy fibre breakup, a soft sheen at grazing angles (felt catches the light
// round its silhouette), optional tiny printed dots for a lining. Colour times vertex colour.
shader_type spatial;
uniform vec3 felt : source_color = vec3(0.36, 0.62, 0.28);
uniform vec3 felt_hi : source_color = vec3(0.7, 0.9, 0.5);
uniform float dots = 0.0;
uniform vec3 dot_col : source_color = vec3(0.95, 0.8, 0.4);
uniform float dot_scale = 3.0;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 wpos;
varying vec3 wnrm;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 an = abs(wnrm);
	vec2 uv = an.y > max(an.x, an.z) ? wpos.xz : (an.x > an.z ? wpos.zy : wpos.xy);
	float n1 = texture(noise, uv * 2.3).r;
	float n2 = texture(noise, uv * 13.0 + 0.5).r;
	float n3 = texture(noise, uv * 41.0 + 0.2).r;
	vec3 col = felt * COLOR.rgb * (0.82 + 0.26 * n1) * (0.93 + 0.14 * n2) * (0.95 + 0.1 * n3);
	if (dots > 0.0) {
		vec2 g = uv * dot_scale;
		g.x += floor(g.y) * 0.5;
		float d = length(fract(g) - 0.5);
		col = mix(col, dot_col, smoothstep(0.17, 0.13, d) * dots);
	}
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = col + felt_hi * COLOR.rgb * fr * 0.32;
	ROUGHNESS = 0.96;
	SPECULAR = 0.12;
}

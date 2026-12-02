// Painted wood for the toy box world: lacquered colour over wood grain, soft brush streaks,
// and wood showing through where the paint has chipped off the bevelled edges. The colour is
// multiplied by the vertex colour, so a whole stack of blocks is one mesh and one draw.
shader_type spatial;
uniform vec3 paint : source_color = vec3(0.56, 0.16, 0.16);
uniform vec3 paint_hi : source_color = vec3(0.72, 0.27, 0.23);
uniform vec3 wood : source_color = vec3(0.62, 0.42, 0.24);
uniform float y0 = 0.0;
uniform float y1 = 3.0;
uniform float wear = 0.6;
uniform float gloss = 0.55;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 wpos;
varying vec3 wnrm;
varying float bevel;
void vertex() {
	bevel = UV2.x;   // 1 on a chamfer's bevel faces (set by the dressing's mesh builders)
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 an = abs(wnrm);
	vec2 uv = an.y > max(an.x, an.z) ? wpos.xz : (an.x > an.z ? wpos.zy : wpos.xy);
	float g = texture(noise, vec2(uv.x * 0.11, uv.y * 2.3)).r;
	float rings = sin(uv.y * 21.0 + g * 11.0) * 0.5 + 0.5;
	float brush = texture(noise, vec2(uv.x * 0.35, uv.y * 7.0) + 0.37).r;
	float t = clamp((wpos.y - y0) / max(0.001, y1 - y0), 0.0, 1.0);
	vec3 col = mix(paint, paint_hi, t) * COLOR.rgb;
	col *= 0.93 + 0.07 * rings + 0.16 * (brush - 0.5);
	float edge = clamp(bevel, 0.0, 1.0);
	float chip = smoothstep(0.5, 0.68, texture(noise, uv * 1.9 + 0.11).r);
	float w = clamp(edge * chip * wear * 1.8, 0.0, 1.0);
	col = mix(col, wood * (0.78 + 0.32 * rings), w);
	col += paint_hi * COLOR.rgb * edge * (1.0 - w) * 0.12;
	ALBEDO = col;
	ROUGHNESS = mix(1.0 - gloss, 0.8, w) + (brush - 0.5) * 0.12;
	SPECULAR = 0.5;
	RIM = 0.2;
	RIM_TINT = 0.6;
}

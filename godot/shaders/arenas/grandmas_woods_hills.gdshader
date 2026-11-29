// Grandma's Woods backdrop (round 5): four ranges of hills receding into a
// warm afternoon haze, all in one vertex-coloured mesh and one draw. Colour,
// valley mist and the sun-side warmth are baked per vertex; the shader adds a
// soft wooded texture on the nearer ranges and keeps the haze its own colour
// (no scene fog on top). COLOR.a = how wooded the range is (0 bare .. 1 forest).
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 haze : source_color = vec3(0.86, 0.88, 0.82);
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 c = COLOR.rgb;
	float wood = COLOR.a;
	// tree crowns: blobby light and shade at a few metres, finer leaf breakup
	vec2 p = vec2(wpos.x + wpos.z * 0.37, wpos.y * 1.3);
	float n1 = texture(noise_tex, p * 0.045).r;
	float n2 = texture(noise_tex, p * 0.13 + 0.31).r;
	float n3 = texture(noise_tex, p * 0.37 + 0.77).r;
	float crowns = n1 * 0.45 + n2 * 0.35 + n3 * 0.2;
	c *= mix(1.0, 0.72 + 0.56 * crowns, wood);
	// a few paler meadow clearings on the bare ranges
	c = mix(c, c * 1.12 + vec3(0.02, 0.025, 0.0), smoothstep(0.62, 0.72, n1) * (1.0 - wood) * 0.6);
	ALBEDO = c;
}

// Skull Cove: a sparkle band of sun glints on the sea (art pass, Nov 29).
// Each fragment checks whether a rippled water facet would bounce the sun
// into the camera; the hits twinkle. Additive, so it only ever brightens.
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 sun_dir = vec3(0.42, 0.3, -0.86);
uniform vec3 col : source_color = vec3(1.0, 0.92, 0.75);
uniform float strength = 1.6;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wpos.xz;
	float t = TIME * 0.05;
	float a = texture(noise_tex, p * 0.35 + vec2(t, t * 0.7)).r;
	float b = texture(noise_tex, p * 1.1 - vec2(t * 1.6, -t)).r;
	vec3 n = normalize(vec3((a - 0.5) * 1.4 + (b - 0.5) * 0.9, 1.0, (b - 0.5) * 1.4 - (a - 0.5) * 0.6));
	vec3 v = normalize(CAMERA_POSITION_WORLD - wpos);
	vec3 r = reflect(-v, n);
	float al = max(dot(r, normalize(sun_dir)), 0.0);
	float g = pow(al, 60.0);
	float tw = texture(noise_tex, p * 2.7 + vec2(TIME * 0.11, 0.0)).r;
	g *= smoothstep(0.45, 0.7, tw);
	float fade = smoothstep(9.0, 14.0, -wpos.z) * (1.0 - smoothstep(70.0, 110.0, -wpos.z));
	ALBEDO = vec3(0.0);
	EMISSION = col * g * strength * fade;
}

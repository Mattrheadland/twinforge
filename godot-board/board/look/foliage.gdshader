// Grass, reeds and flowers for the party board (graphics pass, Nov 29).
// MultiMesh with per-instance colour (multiplied into COLOR); vertex colour alpha = height along the blade
// (0 at the root, 1 at the tip) drives wind sway, root darkening and tip highlight.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform float wind = 0.08;
uniform float wind_speed = 1.6;
uniform float root_dark = 0.55;
uniform float tip_light = 1.18;
uniform float glow = 0.0;      // >0: tips glow (haunted forest)
uniform vec4 glow_col : source_color = vec4(0.6, 0.9, 1.0, 1.0);

varying float hgt;
varying vec3 tint;

void vertex() {
	hgt = COLOR.a;
	tint = COLOR.rgb;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float ph = wp.x * 0.35 + wp.z * 0.27;
	float s = sin(TIME * wind_speed + ph) + 0.4 * sin(TIME * wind_speed * 2.3 + ph * 1.7);
	VERTEX.x += s * wind * hgt * hgt;
	VERTEX.z += s * wind * 0.5 * hgt * hgt;
	// normals lean up so tufts shade like soft ground cover, not cards
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.55));
}

void fragment() {
	vec3 c = tint * mix(root_dark, tip_light, hgt);
	ALBEDO = c;
	ROUGHNESS = 0.7;
	SPECULAR = 0.3;
	BACKLIGHT = c * 0.35;
	if (glow > 0.0) {
		EMISSION = glow_col.rgb * glow * smoothstep(0.7, 1.0, hgt);
	}
}

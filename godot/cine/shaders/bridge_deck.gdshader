// The Star Bridge's deck (cine, own work): a road of frosted starglass tiles in a gold frame,
// lit from inside, with a pulse of light running along it. UV.x across (0..1), UV.y along (metres).
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 glass : source_color = vec3(0.3, 0.62, 0.95);
uniform vec3 gold : source_color = vec3(0.95, 0.72, 0.32);
uniform float lit = 1.0;      // the bridge's own light (dims when the lamps die)
uniform float tile = 1.4;     // tiles per metre along

void fragment() {
	float x = UV.x;
	float y = UV.y * tile;
	float rim = 1.0 - smoothstep(0.06, 0.075, min(x, 1.0 - x));
	vec2 f = vec2(fract(x * 3.0), fract(y));
	float grout = 1.0 - smoothstep(0.0, 0.05, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
	float n = texture(noise, vec2(x * 1.7, UV.y * 0.21)).r;
	float sparkle = pow(texture(noise, vec2(x * 9.0, UV.y * 3.0 + TIME * 0.05)).r, 12.0) * 6.0;
	float pulse = pow(fract(UV.y * 0.06 - TIME * 0.25), 10.0);
	vec3 col = glass * (0.35 + 0.4 * n);
	ALBEDO = mix(mix(col, col * 0.4, grout), gold, rim);
	METALLIC = mix(0.1, 0.85, rim);
	ROUGHNESS = mix(0.12, 0.3, rim);
	EMISSION = (glass * (0.5 + 0.6 * n + pulse * 1.6) * (1.0 - grout) + vec3(0.9, 0.95, 1.0) * sparkle) * lit * (1.0 - rim);
}

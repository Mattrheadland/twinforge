// Look B screen pass: soft vignette, light unsharp-mask, faint film grain.
// Cheap enough for phones: 5 screen taps per pixel.
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float sharpen = 0.35;
uniform float vignette = 0.22;
uniform float grain = 0.018;

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec3 c = texture(screen, SCREEN_UV).rgb;
	vec3 blur = (texture(screen, SCREEN_UV + vec2(px.x, 0.0)).rgb + texture(screen, SCREEN_UV - vec2(px.x, 0.0)).rgb
		+ texture(screen, SCREEN_UV + vec2(0.0, px.y)).rgb + texture(screen, SCREEN_UV - vec2(0.0, px.y)).rgb) * 0.25;
	c += (c - blur) * sharpen;
	vec2 d = SCREEN_UV - 0.5;
	c *= 1.0 - vignette * smoothstep(0.25, 0.85, dot(d, d) * 2.2);
	float n = fract(sin(dot(SCREEN_UV * 1000.0 + fract(TIME) * 37.0, vec2(12.9898, 78.233))) * 43758.5453);
	c += (n - 0.5) * grain;
	COLOR = vec4(c, 1.0);
}

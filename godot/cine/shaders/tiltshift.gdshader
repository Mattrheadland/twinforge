// Tilt-shift miniature look (cine preview C): the top and bottom of the screen go soft,
// a sharp band across the middle, so the board reads like a tabletop diorama. No depth
// buffer needed (works on the web renderer); 12 taps.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float center = 0.55;    // sharp band centre (0 top .. 1 bottom)
uniform float band = 0.16;      // half-height of the sharp band
uniform float strength = 1.0;
uniform float max_px = 7.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	float d = abs(uv.y - center);
	float k = smoothstep(band, band + 0.32, d) * strength;
	vec2 px = SCREEN_PIXEL_SIZE * max_px * k;
	vec4 c = texture(screen, uv) * 0.2;
	c += texture(screen, uv + vec2(px.x, 0.0)) * 0.1;
	c += texture(screen, uv - vec2(px.x, 0.0)) * 0.1;
	c += texture(screen, uv + vec2(0.0, px.y)) * 0.1;
	c += texture(screen, uv - vec2(0.0, px.y)) * 0.1;
	c += texture(screen, uv + px * vec2(0.7, 0.7)) * 0.075;
	c += texture(screen, uv + px * vec2(-0.7, 0.7)) * 0.075;
	c += texture(screen, uv + px * vec2(0.7, -0.7)) * 0.075;
	c += texture(screen, uv + px * vec2(-0.7, -0.7)) * 0.075;
	c += texture(screen, uv + px * vec2(1.6, 0.4)) * 0.025;
	c += texture(screen, uv + px * vec2(-1.6, -0.4)) * 0.025;
	c += texture(screen, uv + px * vec2(0.4, -1.6)) * 0.025;
	c += texture(screen, uv + px * vec2(-0.4, 1.6)) * 0.025;
	// a touch more saturation in the band, like a toy-photo
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	c.rgb = mix(vec3(l), c.rgb, 1.12);
	COLOR = vec4(c.rgb, 1.0);
}

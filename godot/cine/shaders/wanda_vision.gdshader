// "Seen in the brew" (cine/styles/arrival_lore_wanda.gd, own work): a full-screen overlay for
// the shots that show Wanda's message. A green bubbling rim round the picture, as if the film is
// looking up through the cauldron's brew, and a faint green in the middle. `fill` floods the
// whole screen green (the dive into the brew and back out); `rim` is the rim's strength.
// No screen texture (cheap on the iPhone): it only draws over the picture.
shader_type canvas_item;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float rim = 0.0;
uniform float fill = 0.0;
uniform float aspect = 1.777;
uniform vec3 green : source_color = vec3(0.32, 1.0, 0.42);
uniform vec3 deep : source_color = vec3(0.03, 0.2, 0.07);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 q = (UV - 0.5) * vec2(aspect, 1.0);
	float a = atan(q.y, q.x);
	// noise is looked up round a circle (cos, sin of the angle), not by the raw angle: atan jumps
	// from -PI to PI on the left edge, which drew a hard seam across the rim at mid-height
	vec2 dw = vec2(cos(a + TIME * 0.13), sin(a + TIME * 0.13));
	float wob = texture(noise, dw * 0.3 + vec2(0.0, TIME * 0.05)).r - 0.5;
	// an ellipse that fits the frame
	float e = length(q / vec2(aspect * 0.5, 0.5));
	float edge = smoothstep(0.7 + wob * 0.12, 1.05 + wob * 0.1, e);
	// swirling brew in the rim
	vec2 ds = vec2(cos(a - TIME * 0.08), sin(a - TIME * 0.08));
	float sw = texture(noise, ds * 0.6 + vec2(0.37, e * 1.5 + TIME * 0.03)).r;
	vec3 c = mix(deep, green * (0.6 + 0.9 * sw), smoothstep(0.85, 1.2, e + sw * 0.2));
	// bubbles drifting up through the rim
	vec2 cell = vec2(UV.x * aspect * 9.0, UV.y * 9.0 + TIME * 0.6);
	vec2 id = floor(cell);
	vec2 f = fract(cell) - 0.5;
	float life = fract(TIME * (0.5 + hash(id) * 0.8) + hash(id + 2.7));
	float br = 0.06 + 0.22 * life;
	float bub = smoothstep(0.045, 0.0, abs(length(f) - br)) * step(0.5, hash(id + 0.9)) * (1.0 - life);
	c += green * bub * 1.4 * edge;
	float al = edge * (0.85 + 0.15 * sw) * rim + 0.06 * rim;
	vec3 col = mix(green * 0.6, c, clamp(edge * 1.2, 0.0, 1.0));
	// the flood: everything green and bright, swirling
	vec3 flood = green * (0.85 + 0.5 * sw) + green * bub * 0.6;
	col = mix(col, flood, fill);
	COLOR = vec4(col, clamp(max(al, fill), 0.0, 1.0));
}

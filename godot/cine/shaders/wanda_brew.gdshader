// The brew in Wanda's cauldron (cine/styles/arrival_lore_wanda.gd, own work), on a disc with
// UV 0..1 across it. `bubble` takes it from a cold, still, murky skin (0) to a glowing green
// swirl full of bubbles (1); `vision` clears the middle into a dark window with a red glow in it
// (the Gloom forge, the picture Wanda's message is coming through).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float bubble = 0.0;
uniform float vision = 0.0;
uniform vec3 cold : source_color = vec3(0.05, 0.075, 0.06);
uniform vec3 hot : source_color = vec3(0.3, 1.0, 0.38);
uniform float energy = 2.2;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float a = atan(q.y, q.x);
	float spin = TIME * (0.12 + 0.55 * bubble);
	vec2 sw = vec2(cos(a + spin + r * 2.5), sin(a + spin + r * 2.5)) * r;
	float n1 = texture(noise, sw * 0.6 + vec2(TIME * 0.02, 0.0)).r;
	float n2 = texture(noise, q * 0.9 - vec2(0.0, TIME * 0.03 * (0.2 + bubble))).r;
	float swirl = smoothstep(0.35, 0.75, n1 * 0.7 + n2 * 0.5);
	vec3 c = cold * (0.7 + 0.6 * n2) + vec3(0.05, 0.07, 0.06) * swirl * 0.5;
	vec3 g = hot * (0.45 + 0.9 * swirl) * energy * (1.0 - 0.35 * r);
	// bubbles: little rings that swell and pop on a moving grid
	vec2 cell = q * 6.0 + vec2(0.0, TIME * 0.15);
	vec2 id = floor(cell);
	vec2 f = fract(cell) - 0.5;
	float life = fract(TIME * (0.4 + hash(id) * 0.7) + hash(id + 3.1));
	float br = 0.08 + 0.3 * life;
	float ring = smoothstep(0.05, 0.0, abs(length(f - (vec2(hash(id + 1.3), hash(id + 7.7)) - 0.5) * 0.4) - br)) * step(0.45, hash(id + 0.5));
	g += hot * ring * energy * 1.2 * (1.0 - life);
	vec3 col = mix(c, g, bubble);
	// the picture forming: the middle clears to a dark grey window with a red glow low in it
	float win = smoothstep(0.72, 0.25, r + (n1 - 0.5) * 0.25) * vision;
	vec3 gloom = vec3(0.09, 0.09, 0.1) * (0.7 + 0.6 * n2);
	gloom += vec3(1.0, 0.2, 0.08) * 1.8 * smoothstep(0.45, 0.0, length(q - vec2(-0.12, 0.18)));
	col = mix(col, gloom, win * 0.85);
	// the rim against the iron is always a little darker
	col *= smoothstep(1.02, 0.86, r);
	ALBEDO = col;
}

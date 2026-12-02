// The toy box floor: varnished planks running side to side, dark seams, a tone per plank,
// stretched grain, a few knots.
shader_type spatial;
uniform vec3 wood : source_color = vec3(0.48, 0.31, 0.18);
uniform vec3 wood_hi : source_color = vec3(0.66, 0.45, 0.27);
uniform float plank = 0.34;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 wpos;
varying vec3 wnrm;
float h1(float x) { return fract(sin(x * 91.17) * 43758.5453); }
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 an = abs(wnrm);
	vec2 uv = an.y > max(an.x, an.z) ? wpos.xz : (an.x > an.z ? wpos.zy : wpos.xy);
	float row = floor(uv.y / plank);
	float fy = fract(uv.y / plank);
	float x = uv.x + h1(row) * 7.0;
	float seg = floor(x / 2.4);
	float fx = fract(x / 2.4);
	float id = h1(row * 7.3 + seg * 1.7);
	float g = texture(noise, vec2(x * 0.08, uv.y * 1.6 + id)).r;
	float grain = sin(uv.y * 60.0 + g * 14.0 + id * 9.0) * 0.5 + 0.5;
	vec3 col = mix(wood, wood_hi, id * 0.7 + 0.15) * (0.86 + 0.14 * grain);
	float seam = smoothstep(0.035, 0.0, min(fy, 1.0 - fy)) + smoothstep(0.006, 0.0, min(fx, 1.0 - fx) * 2.4);
	col *= 1.0 - 0.55 * clamp(seam, 0.0, 1.0);
	float knot = smoothstep(0.86, 0.95, texture(noise, vec2(x * 0.4, uv.y * 0.9) + id).r);
	col *= 1.0 - knot * 0.35;
	ALBEDO = col;
	ROUGHNESS = 0.38 + 0.2 * g;
	SPECULAR = 0.5;
}

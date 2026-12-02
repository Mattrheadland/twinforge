// The purple gloom (cine/sets/gloom.gd): swirling, glossy purple smoke. In the jar it fills
// from the bottom (fill: 0 empty .. 1 full, with a churning surface); on the stream that pours
// into the jar it flows along its length (flow: how far it has run, 0 .. 1, UV.y along it).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.16, 0.03, 0.32);
uniform vec3 bright : source_color = vec3(0.8, 0.45, 1.0);
uniform float energy = 1.4;
uniform float alpha = 0.92;
uniform bool stream = false;
uniform float fill = 1.0;
uniform float y0 = 0.0;      // object-space height of an empty jar's floor
uniform float y1 = 1.0;      // ... and of a full jar
uniform float flow = 1.0;
uniform float tail = 0.0;    // the stream's end draining away (0 .. 1)
uniform float spin = 1.0;

varying vec3 op;

void vertex() {
	op = VERTEX;
}

void fragment() {
	float t = TIME * spin;
	float a = atan(op.z, op.x);
	float k;
	if (stream) {
		vec2 p = vec2(UV.x * 2.0 + UV.y * 3.0, UV.y * 4.0 - t * 1.6);
		k = texture(noise, p * 0.5).r * 0.6 + texture(noise, p * 1.3 + 0.4).r * 0.4;
		float on = step(UV.y, flow) * step(tail, UV.y);
		float soft = smoothstep(0.0, 0.08, flow - UV.y) * smoothstep(0.0, 0.05, UV.y - tail);
		if (on * soft < 0.01) discard;
		// smoky: the tube's edges fade out and the noise tears gaps in it as it pours
		float edge = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		ALPHA = alpha * soft * smoothstep(0.22, 0.7, k) * smoothstep(0.05, 0.6, edge);
	} else {
		float h = mix(y0, y1, fill);
		float surf = h + (texture(noise, vec2(a * 0.32 + t * 0.15, t * 0.1)).r - 0.5) * 0.06 * (y1 - y0);
		if (op.y > surf || fill <= 0.001) discard;
		vec2 p = vec2(a / 6.2832 * 2.0 + op.y * 1.4 - t * 0.35, op.y * 2.0 + t * 0.12);
		k = texture(noise, p).r * 0.55 + texture(noise, p * 2.7 + 0.21).r * 0.45;
		float arms = 0.5 + 0.5 * sin(a * 3.0 + op.y * 9.0 - t * 2.6 + k * 4.0);
		k = mix(k, arms, 0.45);
		float top_glow = smoothstep(0.12 * (y1 - y0), 0.0, surf - op.y);
		k += top_glow * 0.5;
		ALPHA = alpha;
	}
	vec3 c = mix(deep, bright, smoothstep(0.25, 0.85, k));
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	c += bright * fres * 0.4;
	ALBEDO = c * energy;
}

// Skull Cove: canvas sails that breathe in the wind, and the Jolly Roger
// (art pass, Nov 29). UV across/down the cloth; COLOR.r = 1 marks the flag.
// Sails stay pinned along the yard (UV.y = 0); the flag along the hoist (UV.x = 0).
shader_type spatial;
render_mode cull_disabled;
uniform vec3 canvas : source_color = vec3(0.93, 0.89, 0.78);
uniform vec3 seam : source_color = vec3(0.72, 0.66, 0.54);
varying float flag;
void vertex() {
	flag = COLOR.r;
	if (flag > 0.5) {
		float k = UV.x;
		VERTEX.z += sin(UV.x * 7.0 - TIME * 5.0) * 0.18 * k;
		VERTEX.y += sin(UV.x * 5.0 - TIME * 4.0) * 0.05 * k;
	} else {
		float k = sin(UV.y * 3.14159) * sin(UV.x * 3.14159);
		VERTEX += NORMAL * (sin(TIME * 1.3 + UV.y * 2.0) * 0.12 + 0.06) * k;
	}
}
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float disc(vec2 p, vec2 c, vec2 r) { return 1.0 - smoothstep(0.9, 1.0, length((p - c) / r)); }
float bar(vec2 p, vec2 a, vec2 b, float w) {
	vec2 pa = p - a, ba = b - a;
	float t = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return 1.0 - smoothstep(w * 0.8, w, length(pa - ba * t));
}
void fragment() {
	vec3 c;
	if (flag > 0.5) {
		// skull and crossbones on black
		vec2 p = vec2(UV.x * 1.5, UV.y);
		float sk = disc(p, vec2(0.75, 0.42), vec2(0.2, 0.2)) + disc(p, vec2(0.75, 0.56), vec2(0.12, 0.08));
		float holes = disc(p, vec2(0.68, 0.42), vec2(0.05, 0.06)) + disc(p, vec2(0.82, 0.42), vec2(0.05, 0.06)) + disc(p, vec2(0.75, 0.52), vec2(0.025, 0.035));
		float bones = bar(p, vec2(0.45, 0.62), vec2(1.05, 0.88), 0.045) + bar(p, vec2(0.45, 0.88), vec2(1.05, 0.62), 0.045);
		bones += disc(p, vec2(0.45, 0.6), vec2(0.04, 0.04)) + disc(p, vec2(1.05, 0.6), vec2(0.04, 0.04)) + disc(p, vec2(0.45, 0.9), vec2(0.04, 0.04)) + disc(p, vec2(1.05, 0.9), vec2(0.04, 0.04));
		float wht = clamp(clamp(sk, 0.0, 1.0) - holes + bones, 0.0, 1.0);
		c = mix(vec3(0.04, 0.04, 0.05), vec3(0.95, 0.93, 0.86), wht);
		// frayed fly end
		if (UV.x > 0.9 && h(vec2(floor(UV.y * 22.0), 1.0)) < (UV.x - 0.9) * 8.0) discard;
	} else {
		// sewn canvas panels, patched, grubby toward the foot
		float s = smoothstep(0.0, 0.03, abs(fract(UV.x * 6.0) - 0.5) * 2.0 - 0.94);
		c = mix(canvas, seam, s * 0.8);
		float pid = h(floor(vec2(UV.x * 6.0, UV.y * 3.0)));
		c *= 0.94 + 0.08 * pid;
		vec2 pq = abs(UV - vec2(0.68, 0.62));
		float patch = step(pq.x, 0.07) * step(pq.y, 0.06);
		c = mix(c, vec3(0.8, 0.7, 0.52), patch);
		c *= 1.0 - 0.18 * smoothstep(0.6, 1.0, UV.y);
		// reef points: a row of little ties across the sail
		float rp = step(abs(UV.y - 0.18), 0.012) * step(fract(UV.x * 14.0), 0.25);
		c = mix(c, seam * 0.7, rp);
	}
	ALBEDO = c;
	ROUGHNESS = 0.9;
	BACKLIGHT = vec3(0.35);
}

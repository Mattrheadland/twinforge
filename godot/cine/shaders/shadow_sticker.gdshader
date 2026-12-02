// A toy's shadow peeling off the felt like a sticker (v5 shot 24). The quad lies flat, its
// foot at v = 0 (under the toy) and its head at v = 1; peel lifts it from the head end,
// curling round a small roll, until it hangs from the foot. Glossy black, toy-shaped
// (a head, ears or a hat brim, a body, arms).
shader_type spatial;
render_mode cull_disabled;
uniform float peel = 0.0;
uniform float len_m = 1.0;
uniform float roll = 0.12;
uniform float shape = 0.0;       // 0 ears, 1 a hat brim, 2 a tail
varying vec2 uvv;
varying float lift;   // 0 flat on the felt .. 1 curled right over
void vertex() {
	uvv = UV;
	lift = 0.0;
	// PlaneMesh: the foot at z = -len/2 (v = 0), the head at z = +len/2 (v = 1)
	float zf = len_m * 0.5 - peel * len_m * 1.15;   // the peel line, moving from head to foot
	float d = VERTEX.z - zf;
	if (d > 0.0) {
		float TH = 2.4;
		float th = min(d / roll, TH);
		float z2 = zf + roll * sin(th);
		float y2 = roll * (1.0 - cos(th));
		float rest = max(0.0, d - roll * TH);
		z2 += rest * cos(TH);
		y2 += rest * sin(TH);
		VERTEX.z = z2;
		VERTEX.y += y2;
		NORMAL = vec3(0.0, cos(th), -sin(th));
		lift = clamp(th / 1.6, 0.0, 1.0);
	}
}
float sdseg(vec2 p, vec2 a, vec2 b, float r) {
	vec2 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h) - r;
}
void fragment() {
	vec2 p = vec2(uvv.x - 0.5, uvv.y) * vec2(2.0, 1.0);
	float d = sdseg(p, vec2(0.0, 0.12), vec2(0.0, 0.55), 0.3);           // body
	d = min(d, length(p - vec2(0.0, 0.78)) - 0.2);                         // head
	d = min(d, sdseg(p, vec2(-0.25, 0.5), vec2(-0.55, 0.35), 0.08));       // arms
	d = min(d, sdseg(p, vec2(0.25, 0.5), vec2(0.55, 0.62), 0.08));
	if (shape < 0.5) {
		d = min(d, sdseg(p, vec2(-0.1, 0.88), vec2(-0.22, 0.98), 0.06));
		d = min(d, sdseg(p, vec2(0.1, 0.88), vec2(0.22, 0.98), 0.06));
	} else if (shape < 1.5) {
		d = min(d, sdseg(p, vec2(-0.3, 0.9), vec2(0.3, 0.9), 0.04));
		d = min(d, sdseg(p, vec2(-0.1, 0.94), vec2(0.1, 0.94), 0.09));
	} else {
		d = min(d, sdseg(p, vec2(0.2, 0.15), vec2(0.6, 0.05), 0.07));
	}
	if (d > 0.0) discard;
	// matte black on the felt (no sheen: a glossy black picks up the room's warm light and reads
	// brown on a phone), a thin pale edge all round, brighter and with a sheen where it has
	// lifted; the underside is pale sticker backing
	float edge = smoothstep(-0.03, -0.004, d);
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	if (!FRONT_FACING) {
		ALBEDO = vec3(0.74, 0.75, 0.78);
		ROUGHNESS = 0.75;
		SPECULAR = 0.3;
		EMISSION = vec3(0.16, 0.17, 0.19) + vec3(0.3) * edge;
	} else {
		ALBEDO = vec3(0.0);
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
		EMISSION = vec3(0.4, 0.42, 0.46) * fres * 0.6 * lift + vec3(0.62, 0.64, 0.68) * edge * mix(0.3, 1.0, lift);
	}
}

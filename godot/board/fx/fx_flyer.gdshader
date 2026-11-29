// MapFx fliers: gulls circling the pier and butterflies over the castle flowers.
// Wings flap in the vertex shader; the flight path is worked out here too, so the
// whole flock is one MultiMesh and no script runs per frame.
// Per instance (INSTANCE_CUSTOM): x = phase, y = path radius, z = speed (sign = way
// round), w = palette index (-1 = no tint). The instance origin is the path centre.
// Mesh: forward is +Z. UV.x = 1 on wing vertices, UV.y = 1 where the tint applies.
shader_type spatial;
render_mode cull_disabled, shadows_disabled;

uniform int mode = 0; // 0 = circle and glide (gull), 1 = wander and flutter (butterfly)
uniform vec3 palette[8];
uniform float flap_rate = 6.0;
uniform float flap_amp = 0.6;
uniform float flap_bias = 0.1;
uniform float rough = 0.6;
uniform float emit = 0.0;

varying vec3 v_col;

void vertex() {
	vec4 cu = INSTANCE_CUSTOM;
	float ph = cu.x;
	float t = TIME;
	float flap = sin(t * flap_rate + ph * 3.0);
	float a;
	if (mode == 0) {
		// gulls beat a few times, then glide with wings held up a touch
		float beat = smoothstep(-0.2, 0.5, sin(t * 0.55 + ph));
		a = flap_bias + flap_amp * flap * beat;
	} else {
		a = flap_bias + flap_amp * flap;
	}
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	if (UV.x > 0.5) {
		float sg = sign(v.x);
		float ang = sg * a;
		float c = cos(ang);
		float s = sin(ang);
		v = vec3(c * v.x - s * v.y, s * v.x + c * v.y, v.z);
		n = vec3(c * n.x - s * n.y, s * n.x + c * n.y, n.z);
	}
	vec3 pos;
	vec3 vel;
	float bank = 0.0;
	if (mode == 0) {
		float th = t * cu.z + ph;
		pos = vec3(cos(th) * cu.y, 0.35 * sin(t * 0.5 + ph), sin(th) * cu.y);
		vel = vec3(-sin(th), 0.0, cos(th)) * cu.z;
		bank = -sign(cu.z) * 0.32;
	} else {
		float tt = t * cu.z + ph;
		float R = cu.y;
		pos = vec3(sin(tt * 0.7) * R, 0.22 * sin(tt * 2.1) + 0.05 * flap, sin(tt * 0.53 + 1.3) * R * 0.7);
		vel = vec3(cos(tt * 0.7) * 0.7 * R, 0.0, cos(tt * 0.53 + 1.3) * 0.53 * R * 0.7);
		bank = 0.25 * sin(tt * 1.3);
	}
	vec3 f = normalize(vel + vec3(0.0001, 0.0, 0.0));
	vec3 rgt = normalize(cross(vec3(0.0, 1.0, 0.0), f));
	vec3 up = cross(f, rgt);
	float cb = cos(bank);
	float sb = sin(bank);
	vec3 r2 = rgt * cb + up * sb;
	vec3 u2 = -rgt * sb + up * cb;
	mat3 B = mat3(r2, u2, f);
	VERTEX = B * v + pos;
	NORMAL = B * n;
	vec3 col = COLOR.rgb;
	if (cu.w > -0.5 && UV.y > 0.5) {
		col *= palette[int(cu.w + 0.5)];
	}
	v_col = pow(col, vec3(2.2));
}

void fragment() {
	ALBEDO = v_col;
	ROUGHNESS = rough;
	SPECULAR = 0.4;
	RIM = 0.3;
	RIM_TINT = 0.5;
	EMISSION = v_col * emit;
}

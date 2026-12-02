// MapFx solid toys animated on the GPU (one MultiMesh per mesh, this shader for all):
// spinning stars, orbiting coins, tumbling toy blocks, swaying balloons, bobbing lily
// pads, hopping frogs and jumping fish. `mode` picks the motion for a material.
// Per instance (INSTANCE_CUSTOM): x = phase, y = palette index (-1 = no tint),
// z, w = motion parameters (see vertex()). A star with z = 1 is a used shard space: smaller,
// slower and greyed (MapFx.set_shard_used).
// Mesh: vertex colour is sRGB; UV.x = 1 marks the parts the instance tint colours.
shader_type spatial;
render_mode cull_disabled, shadows_disabled;

uniform int mode = 0;
uniform vec3 palette[8];
uniform float spin = 1.0;
uniform float bob = 0.1;
uniform float bob_rate = 1.6;
uniform float period = 4.0;
uniform float rough = 0.5;
uniform float spec = 0.5;
uniform float rim_amt = 0.3;
uniform float emit = 0.0;

varying vec3 v_col;

mat3 rot_x(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c, s), vec3(0.0, -s, c));
}
mat3 rot_y(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat3(vec3(c, 0.0, -s), vec3(0.0, 1.0, 0.0), vec3(s, 0.0, c));
}
mat3 rot_z(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat3(vec3(c, s, 0.0), vec3(-s, c, 0.0), vec3(0.0, 0.0, 1.0));
}

void vertex() {
	vec4 cu = INSTANCE_CUSTOM;
	float ph = cu.x;
	float t = TIME;
	mat3 R = mat3(1.0);
	vec3 off = vec3(0.0);
	vec3 v = VERTEX;
	float used = 0.0;
	if (mode == 0) {
		// star: spin on the spot, bob, and rock a little
		used = step(0.5, cu.z);
		v *= 1.0 - 0.3 * used;
		R = rot_y(t * spin * (1.0 - 0.6 * used) + ph) * rot_z(0.16 * sin(t * 1.3 + ph));
		off.y = sin(t * bob_rate + ph) * bob;
	} else if (mode == 1) {
		// coin: z = orbit radius, w = orbit speed; each coin spins as it goes
		float a = t * cu.w + ph;
		off = vec3(cos(a) * cu.z, sin(t * bob_rate + ph * 2.0) * bob, sin(a) * cu.z);
		R = rot_y(t * spin + ph * 3.0);
	} else if (mode == 2) {
		// toy block: z = tumble speed. Floats and turns over slowly.
		R = rot_y(t * 0.45 * cu.z + ph) * rot_x(0.4 * sin(t * 0.6 + ph)) * rot_z(0.35 * sin(t * 0.5 + ph * 1.3));
		off.y = sin(t * bob_rate + ph) * bob;
	} else if (mode == 3) {
		// balloon: sways from its knot and bobs on the breeze
		R = rot_y(0.5 * sin(t * 0.3 + ph)) * rot_z(0.13 * sin(t * 0.9 + ph)) * rot_x(0.1 * sin(t * 0.7 + ph * 1.7));
		off.y = sin(t * bob_rate + ph) * bob;
	} else if (mode == 4) {
		// lily pad: rides the ripples
		R = rot_x(0.06 * sin(t * 1.1 + ph)) * rot_z(0.06 * sin(t * 0.9 + ph * 1.3)) * rot_y(ph);
		off.y = sin(t * 1.3 + ph) * 0.025;
	} else if (mode == 5) {
		// frog: z, w = hop to the other pad and back; hops take 0.55 s. It crouches and
		// turns round before each hop, stretches in the air and squashes on landing.
		float lt = mod(t + ph, period);
		float half_p = period * 0.5;
		bool back = lt >= half_p;
		float lth = mod(lt, half_p);
		float u = clamp(lth / 0.55, 0.0, 1.0);
		float air = lth < 0.55 ? sin(u * 3.14159) : 0.0;
		float crouch = smoothstep(half_p - 0.3, half_p, lth) + (lth > 0.55 ? smoothstep(0.75, 0.55, lth) : 0.0);
		v.y *= 1.0 + 0.3 * air - 0.25 * crouch;
		v.xz *= 1.0 - 0.1 * air + 0.1 * crouch;
		vec2 d = cu.zw;
		float k = back ? 1.0 - u : u;
		off = vec3(d.x * k, air * 0.6, d.y * k);
		float yaw = atan(d.x, d.y) + (back ? 3.14159 : 0.0) + 3.14159 * smoothstep(half_p - 0.6, half_p - 0.35, lth);
		float pitch = lth < 0.55 ? 0.5 * cos(u * 3.14159) : 0.0;
		R = rot_y(yaw) * rot_x(-pitch);
		// throat puff while sitting
		v.y += (1.0 - air) * 0.015 * sin(t * 7.0 + ph) * step(0.0, v.z);
	} else if (mode == 6) {
		// fish: z = period, w = heading. Leaps in an arc, then hides under water.
		float lt = mod(t + ph, cu.z);
		float dur = 1.1;
		if (lt < dur) {
			float u = lt / dur;
			mat3 H = rot_y(cu.w);
			off = H * vec3(0.0, sin(u * 3.14159) * 1.5 - 0.15, (u - 0.5) * 2.2);
			R = H * rot_x(-0.95 * cos(u * 3.14159));
			// tail wag
			v.x += sin(t * 22.0) * 0.08 * max(-v.z, 0.0);
		} else {
			v = vec3(0.0);
			off = vec3(0.0, -3.0, 0.0);
		}
	}
	VERTEX = R * v + off;
	NORMAL = R * NORMAL;
	vec3 c = COLOR.rgb;
	if (cu.y > -0.5 && UV.x > 0.5) {
		c *= palette[int(cu.y + 0.5)];
	}
	c = mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))) * vec3(0.95, 0.92, 0.86), 0.75 * used);
	v_col = pow(c, vec3(2.2));
}

void fragment() {
	ALBEDO = v_col;
	ROUGHNESS = rough;
	SPECULAR = spec;
	RIM = rim_amt;
	RIM_TINT = 0.45;
	EMISSION = v_col * emit;
}

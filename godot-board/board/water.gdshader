// Board sea: depth colour from the baked shore map (no depth texture, works in WebGL2),
// animated surf where water meets land, soft waves, sky fresnel. One draw call.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform sampler2D shore : filter_linear, repeat_disable;
uniform vec4 rect = vec4(-22.0, -16.0, 184.0, 33.0); // x0, z0, width, depth
uniform vec3 sky_col : source_color = vec3(0.62, 0.8, 1.0);
uniform float night = 0.0;

varying vec3 wpos;

float wave(vec2 p, float t) {
	return sin(p.x * 0.55 + t * 1.1) * 0.045 + sin(p.y * 0.8 - t * 1.35) * 0.035 + sin((p.x + p.y) * 1.7 + t * 2.1) * 0.012;
}

// per-world water: bedroom bright toy blue, castle blue, pier turquoise, bog green, forest violet
vec3 pick(float w, vec3 a, vec3 b, vec3 c, vec3 d, vec3 e) {
	vec3 r = mix(a, b, smoothstep(0.5, 1.0, w));
	r = mix(r, c, smoothstep(1.5, 2.0, w));
	r = mix(r, d, smoothstep(2.5, 3.0, w));
	return mix(r, e, smoothstep(3.5, 4.0, w));
}

vec3 lin(vec3 c) { return pow(c, vec3(2.2)); }

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += wave(wpos.xz, TIME);
	wpos.y += wave(wpos.xz, TIME);
}

void fragment() {
	vec2 uv = (wpos.xz - rect.xy) / rect.zw;
	float h = -3.2;
	if (uv.x > 0.0 && uv.x < 1.0 && uv.y > 0.0 && uv.y < 1.0) {
		h = texture(shore, uv).r * 4.2 - 3.2;
	}
	float depth = clamp((-0.9 - h) / 2.3, 0.0, 1.0);
	float w = wpos.x / 34.0;
	vec3 shallow = pick(w, vec3(0.45, 0.86, 0.95), vec3(0.42, 0.85, 0.85), vec3(0.38, 0.92, 0.86), vec3(0.52, 0.66, 0.36), vec3(0.42, 0.42, 0.66));
	vec3 deep = pick(w, vec3(0.1, 0.42, 0.85), vec3(0.08, 0.36, 0.72), vec3(0.04, 0.45, 0.7), vec3(0.16, 0.3, 0.2), vec3(0.12, 0.1, 0.3));
	vec3 col = lin(mix(shallow, deep, smoothstep(0.0, 1.0, depth)));
	// ripple normals from the same waves
	float e = 0.15;
	float hx = wave(wpos.xz + vec2(e, 0.0), TIME) - wave(wpos.xz - vec2(e, 0.0), TIME);
	float hz = wave(wpos.xz + vec2(0.0, e), TIME) - wave(wpos.xz - vec2(0.0, e), TIME);
	float far = smoothstep(18.0, 45.0, length(wpos - CAMERA_POSITION_WORLD));
	float fine = sin(wpos.x * 5.0 + TIME * 3.0) * sin(wpos.z * 4.3 - TIME * 2.4) * 0.05 * (1.0 - far);
	vec3 n = normalize(vec3(-hx / (2.0 * e) * 1.6 + fine, 1.0, -hz / (2.0 * e) * 1.6 + fine));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	// surf: two moving foam lines hugging the shore
	float surf = 0.0;
	if (depth < 0.35) {
		float ph = depth * 18.0 - TIME * 1.6 + sin(wpos.x * 1.3 + wpos.z * 0.9) * 0.6;
		surf = smoothstep(0.75, 0.95, sin(ph)) * smoothstep(0.35, 0.05, depth);
		surf = max(surf, smoothstep(0.06, 0.0, depth - 0.02 * sin(TIME * 2.0 + wpos.x * 3.0)));
	}
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	col = mix(col, sky_col, fres * 0.55);
	col = mix(col, vec3(1.0), surf * 0.85);
	ALBEDO = col * (1.0 - night * 0.25);
	ROUGHNESS = mix(mix(0.06, 0.22, far), 0.6, surf);
	SPECULAR = 0.7;
	EMISSION = vec3(surf) * 0.08 + col * night * 0.18;
}

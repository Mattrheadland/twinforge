// Star Bridge planets (art pass): banded gas giants lit from one side, and a
// tilted ring with gaps and the planet's shadow across it (and its shadow on
// the planet). COLOR.rgb = tint, COLOR.a = 1 ring / 0 planet;
// UV = centre xy, UV2 = (centre z, radius). Unshaded, lit by hand.
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 light_dir = vec3(-0.55, 0.35, 0.75);
uniform vec3 tilt_n = vec3(0.32, 0.92, 0.22);
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 cen = vec3(UV.x, UV.y, UV2.x);
	float R = UV2.y;
	vec3 p = (wpos - cen) / R;
	vec3 L = normalize(light_dir);
	vec3 rn = normalize(tilt_n);
	vec3 col;
	if (COLOR.a < 0.5) {
		vec3 nrm = normalize(p);
		float lat = dot(nrm, rn);
		float turb = texture(noise_tex, vec2(atan(nrm.x, nrm.z) * 0.25, lat * 0.6) + cen.xy * 0.01).r;
		float bands = sin(lat * 18.0 + turb * 5.0) * 0.5 + 0.5;
		float bands2 = sin(lat * 41.0 + turb * 9.0) * 0.5 + 0.5;
		col = mix(COLOR.rgb * 0.55, COLOR.rgb * 1.25 + vec3(0.08), bands) * (0.85 + 0.25 * bands2);
		float storm = 1.0 - smoothstep(0.08, 0.13, length(vec2(atan(nrm.x, nrm.z) - 0.6, (lat + 0.25) * 2.0)));
		col = mix(col, COLOR.rgb * vec3(1.4, 0.9, 0.8), storm * 0.7);
		float lit = smoothstep(-0.15, 0.6, dot(nrm, L));
		// ring shadow: march toward the light to the ring plane
		float tr = -dot(nrm, rn) / max(abs(dot(L, rn)), 0.001) * sign(dot(L, rn));
		vec3 hit = nrm + L * tr;
		float rr = length(hit - rn * dot(hit, rn));
		float rs = step(0.0, tr) * smoothstep(1.35, 1.45, rr) * (1.0 - smoothstep(2.0, 2.1, rr));
		lit *= 1.0 - rs * 0.65;
		float atm = pow(1.0 - clamp(abs(dot(normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), normalize(CAMERA_POSITION_WORLD - wpos))), 0.0, 1.0), 2.5);
		col = col * (0.05 + lit) + COLOR.rgb * atm * 0.5 * (0.3 + lit);
	} else {
		float rr = length(p - rn * dot(p, rn));
		float n = texture(noise_tex, vec2(rr * 0.9, 0.3)).r;
		float rings = smoothstep(0.35, 0.6, n) * (0.6 + 0.4 * sin(rr * 60.0));
		float gap = smoothstep(1.66, 1.7, rr) * (1.0 - smoothstep(1.73, 1.77, rr));
		float a = smoothstep(1.38, 1.45, rr) * (1.0 - smoothstep(2.0, 2.08, rr)) * (0.35 + 0.65 * rings) * (1.0 - gap);
		if (a < 0.3) discard;
		// planet shadow on the ring
		float b = dot(p, L);
		float d2 = dot(p, p) - b * b;
		float shadow = step(b, 0.0) * (1.0 - smoothstep(0.85, 1.0, d2));
		col = COLOR.rgb * (0.6 + 0.6 * rings) * (1.0 - shadow * 0.8);
	}
	ALBEDO = col;
}

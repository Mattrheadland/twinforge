// Skull Cove open sea and far islands (round 6). One mesh: the sea overlay
// first, then the islands, drawn in that order (transparent, but the islands
// are opaque and write depth). The kit water keeps the turquoise shallows and
// the foam at the beach; the overlay fades in from a few metres out and takes
// over: turquoise deepening to blue toward the horizon, soft swell crests,
// a broad sheen on the sun's side and darker water away from it, the round-5
// sparkle band, and its own haze into the horizon (no scene fog on top).
// Islands: vertex colour lit from the sun side, a little canopy breakup, and
// haze per layer (UV.y), thickest at the waterline. UV.x: 0 sea, 1 island.
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, blend_mix, depth_draw_always, cull_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec2 island = vec2(12.0, 6.5);
uniform vec2 island_c = vec2(0.0, -0.5);
uniform vec3 shallow : source_color = vec3(0.16, 0.74, 0.76);
uniform vec3 mid : source_color = vec3(0.04, 0.47, 0.64);
uniform vec3 deep : source_color = vec3(0.03, 0.25, 0.5);
uniform vec3 sky_tint : source_color = vec3(0.46, 0.68, 0.86);
uniform vec3 haze : source_color = vec3(0.74, 0.84, 0.86);
uniform vec3 sun_dir = vec3(0.82, 0.34, -0.3);
uniform vec3 glint_dir = vec3(0.3, 0.22, -0.93);
uniform vec3 glint_col : source_color = vec3(1.0, 0.92, 0.75);
varying vec3 wpos;
varying vec3 wn;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 cam = CAMERA_POSITION_WORLD;
	vec3 v = normalize(cam - wpos);
	float dist = length(wpos.xz - cam.xz);
	vec3 sd = normalize(sun_dir);
	if (UV.x < 0.5) {
		vec2 p = wpos.xz;
		vec2 q = (p - island_c) / island;
		float shore = (length(q) - 1.0) * min(island.x, island.y);
		float t = TIME * 0.02;
		float a = texture(noise_tex, p * 0.045 + vec2(t, t * 0.6)).r;
		float b = texture(noise_tex, p * 0.16 - vec2(t * 1.3, -t * 0.4)).r;
		// turquoise near the beach, blue-turquoise further out, deep blue toward the horizon
		float d1 = smoothstep(3.0, 16.0, shore + (a - 0.5) * 4.0);
		float d2 = smoothstep(14.0, 55.0, shore + (a - 0.5) * 8.0);
		vec3 c = mix(shallow, mid, d1);
		c = mix(c, deep, d2);
		// rippled normal, flattening with distance so the far sea stays calm
		float calm = smoothstep(20.0, 90.0, dist);
		vec3 n = normalize(vec3(((a - 0.5) * 0.5 + (b - 0.5) * 0.35) * (1.0 - calm * 0.7), 1.0, ((b - 0.5) * 0.5 - (a - 0.5) * 0.2) * (1.0 - calm * 0.7)));
		float ndv = clamp(dot(n, v), 0.0, 1.0);
		float fres = pow(1.0 - ndv, 5.0);
		c = mix(c, sky_tint, fres * 0.5);
		// soft swell crests running along the shore
		float sw = texture(noise_tex, vec2(p.x * 0.018 + t * 0.4, p.y * 0.09 - t * 1.6)).r;
		float crest = smoothstep(0.62, 0.72, sw * 0.7 + b * 0.4) * (1.0 - smoothstep(0.74, 0.86, sw * 0.7 + b * 0.4) * 0.6);
		c += vec3(0.16, 0.22, 0.22) * crest * (1.0 - d2 * 0.5) * (1.0 - smoothstep(25.0, 80.0, dist));
		// brighter toward the sun's side of the view, darker away from it
		vec2 va = normalize(-v.xz);
		float side = dot(va, normalize(sd.xz));
		c *= mix(0.74, 1.1, smoothstep(-0.5, 0.85, side));
		vec3 r = reflect(-v, n);
		float rs = max(dot(r, sd), 0.0);
		c += vec3(1.0, 0.9, 0.7) * (pow(rs, 16.0) * 0.22 + pow(rs, 180.0) * 0.8);
		// the sparkle band (round 5 glints), twinkling on the ripples in view
		float ga = texture(noise_tex, p * 0.35 + vec2(t * 2.5, t * 1.75)).r;
		float gb = texture(noise_tex, p * 1.1 - vec2(t * 4.0, -t * 2.5)).r;
		vec3 gn = normalize(vec3((ga - 0.5) * 1.4 + (gb - 0.5) * 0.9, 1.0, (gb - 0.5) * 1.4 - (ga - 0.5) * 0.6));
		float g = pow(max(dot(reflect(-v, gn), normalize(glint_dir)), 0.0), 60.0);
		g *= smoothstep(0.45, 0.7, texture(noise_tex, p * 2.7 + vec2(TIME * 0.11, 0.0)).r);
		g *= smoothstep(9.0, 14.0, -wpos.z) * (1.0 - smoothstep(70.0, 110.0, -wpos.z));
		c += glint_col * g * 1.6;
		// haze into the horizon
		c = mix(c, haze, smoothstep(30.0, 170.0, dist) * 0.8);
		ALBEDO = c;
		ALPHA = smoothstep(1.6, 5.5, shore);
	} else {
		vec3 c = COLOR.rgb;
		vec3 n = normalize(wn);
		float l = clamp(dot(n, normalize(vec3(sd.x, 0.6, sd.z))), 0.0, 1.0);
		c *= 0.6 + 0.6 * l;
		float nn = texture(noise_tex, vec2(wpos.x * 0.11 + wpos.z * 0.05, wpos.y * 0.3)).r;
		c *= 0.86 + 0.28 * nn;
		float hz = UV.y + (1.0 - smoothstep(-0.2, 1.6, wpos.y)) * 0.25 * (1.0 - UV.y);
		c = mix(c, haze, clamp(hz, 0.0, 1.0));
		ALBEDO = c;
		ALPHA = 1.0;
	}
}

// Board sea: depth colour from the baked shore map (no depth texture, works in WebGL2),
// animated surf where water meets land, soft waves, sky fresnel. One draw call.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform sampler2D shore : filter_linear, repeat_disable;
uniform sampler2D ripple_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D foam_m : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 sky_top : source_color = vec3(0.3, 0.58, 0.95);
uniform vec4 rect = vec4(-28.6, -20.8, 239.2, 42.9); // x0, z0, width, depth (set from Terrain by BoardWorld)
uniform float world_gap = 44.2; // BoardData.WORLD_GAP
uniform vec3 sky_col : source_color = vec3(0.62, 0.8, 1.0);
uniform float night = 0.0;

varying vec3 wpos;

float wave(vec2 p, float t) {
	return sin(p.x * 0.55 + t * 1.1) * 0.045 + sin(p.y * 0.8 - t * 1.35) * 0.035 + sin((p.x + p.y) * 1.7 + t * 2.1) * 0.012;
}

// per-world water: bedroom bright toy blue, castle blue, pier turquoise, bog green, forest violet
vec3 pick(float w, vec3 a, vec3 b, vec3 c, vec3 d, vec3 e) {
	// blend across the whole channel between islands so no hard seam shows from high up
	vec3 r = mix(a, b, smoothstep(0.2, 0.85, w));
	r = mix(r, c, smoothstep(1.2, 1.85, w));
	r = mix(r, d, smoothstep(2.2, 2.85, w));
	return mix(r, e, smoothstep(3.2, 3.85, w));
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
	float w = wpos.x / world_gap;
	vec3 shallow = pick(w, vec3(0.45, 0.86, 0.95), vec3(0.42, 0.85, 0.85), vec3(0.38, 0.92, 0.86), vec3(0.4, 0.52, 0.4), vec3(0.42, 0.42, 0.66));
	vec3 deep = pick(w, vec3(0.1, 0.42, 0.85), vec3(0.08, 0.36, 0.72), vec3(0.04, 0.45, 0.7), vec3(0.11, 0.22, 0.2), vec3(0.12, 0.1, 0.3));
	vec3 col = lin(mix(shallow, deep, smoothstep(0.0, 1.0, depth)));
	// ripple normals: the big waves plus two scrolling detail layers that cross each other
	// central differences of wave() over +-e, worked out with sin(a+d) - sin(a-d) = 2 cos(a) sin(d):
	// the same values from three cosines instead of twelve sines
	float e = 0.15;
	float cxz = cos((wpos.x + wpos.z) * 1.7 + TIME * 2.1) * (0.024 * sin(1.7 * e));
	float hx = cos(wpos.x * 0.55 + TIME * 1.1) * (0.09 * sin(0.55 * e)) + cxz;
	float hz = cos(wpos.z * 0.8 - TIME * 1.35) * (0.07 * sin(0.8 * e)) + cxz;
	float dist = length(wpos - CAMERA_POSITION_WORLD);
	float far = smoothstep(14.0, 45.0, dist);
	vec2 r1 = texture(ripple_n, wpos.xz / 7.0 + vec2(TIME * 0.035, TIME * 0.02)).xy * 2.0 - 1.0;
	vec2 r2 = texture(ripple_n, wpos.xz / 3.1 * mat2(vec2(0.8, -0.6), vec2(0.6, 0.8)) - vec2(TIME * 0.05, -TIME * 0.03)).xy * 2.0 - 1.0;
	vec2 rip = (r1 * 0.55 + r2 * 0.45) * mix(1.0, 0.35, far);
	vec3 n = normalize(vec3(-hx / (2.0 * e) * 1.6 + rip.x * 0.55, 1.0, -hz / (2.0 * e) * 1.6 - rip.y * 0.55));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	// light dancing on the sea bed in the shallows (caustic web, wobbled by the ripples)
	float caus = 0.0;
	if (depth < 0.7) {
		vec2 cuv = wpos.xz / 2.6 + rip * 0.06;
		float c1 = texture(foam_m, cuv + vec2(TIME * 0.03, TIME * 0.017)).b;
		float c2 = texture(foam_m, cuv * 1.37 - vec2(TIME * 0.021, TIME * 0.033)).b;
		caus = min(c1, c2) * 2.2 * smoothstep(0.7, 0.08, depth) * (1.0 - night * 0.6);
	}
	// the bog's shallows lie still and murky: fewer caustics, a skin of duckweed near the shore
	float bogw = smoothstep(2.2, 2.85, w) * (1.0 - smoothstep(3.2, 3.85, w));
	caus *= 1.0 - 0.75 * bogw;
	col += lin(shallow) * caus * 0.55;
	if (bogw > 0.01 && depth < 0.6) {
		vec2 duv = wpos.xz / 1.3 + vec2(TIME * 0.006, TIME * 0.004);
		float dw = texture(foam_m, duv).g * texture(foam_m, duv * 0.37 + 0.3).r;
		float weed = smoothstep(0.22, 0.32, dw) * smoothstep(0.6, 0.15, depth) * bogw;
		col = mix(col, lin(vec3(0.42, 0.6, 0.22)) * (0.85 + 0.3 * texture(foam_m, duv * 3.0).b), weed * 0.85);
	}
	// surf: moving foam lines hugging the shore, broken up by foam clumps and bubbles
	float surf = 0.0;
	if (depth < 0.4) {
		vec2 fuv = wpos.xz / 4.0;
		float clump = texture(foam_m, fuv + vec2(TIME * 0.02, 0.0)).r;
		float bub = texture(foam_m, fuv * 2.3 - vec2(0.0, TIME * 0.04)).g;
		float ph = depth * 18.0 - TIME * 1.6 + sin(wpos.x * 1.3 + wpos.z * 0.9) * 0.6;
		float line = smoothstep(0.7, 0.95, sin(ph)) * smoothstep(0.4, 0.05, depth);
		float edge = smoothstep(0.08, 0.0, depth - 0.02 * sin(TIME * 2.0 + wpos.x * 3.0));
		surf = max(line * (0.45 + 0.75 * clump), edge * (0.6 + 0.4 * bub));
		surf = max(surf, bub * smoothstep(0.2, 0.02, depth) * 0.55);
		surf = clamp(surf, 0.0, 1.0);
	}
	// sky reflection: horizon to zenith along the reflected ray, strong at grazing angles
	vec3 vdir = normalize(wpos - CAMERA_POSITION_WORLD);
	vec3 refl = reflect(vdir, n);
	vec3 skyr = lin(mix(sky_col, sky_top, smoothstep(0.0, 0.6, refl.y)));
	float fres = 0.04 + 0.96 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
	col = mix(col, skyr, clamp(fres * 1.25, 0.0, 0.85));
	// wave crests catch light through the water (cheap subsurface)
	float crest = clamp((wpos.y - (-0.9)) / 0.08, 0.0, 1.0);
	col += lin(shallow) * crest * 0.12 * (1.0 - depth * 0.5);
	col = mix(col, mix(vec3(0.95, 0.98, 1.0), lin(shallow) * 1.4, night * 0.6), surf * mix(0.9, 0.55, night));
	ALBEDO = col * (1.0 - night * 0.25);
	ROUGHNESS = mix(mix(0.04, 0.2, far) + night * 0.12, 0.65, surf);
	SPECULAR = mix(0.8, 0.45, night);
	EMISSION = vec3(surf) * 0.06 + col * night * 0.18 + lin(shallow) * caus * 0.08;
}

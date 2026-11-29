// Castle Courtyard banners (graphics thread, art-review pass). A cloth wave
// pinned at the top rod, a woven texture, a stitched gold border, a frayed
// swallowtail hem, and an embroidered sun emblem with a raised rim and rays.
// Banner colour comes from COLOR, so every banner shares one material.
shader_type spatial;
render_mode cull_disabled;
uniform vec3 trim : source_color = vec3(0.92, 0.72, 0.25);
uniform float aspect = 1.45;   // height / width
#include "res://shaders/kit/kit_common.gdshaderinc"
varying vec3 wpos;
varying float fold;
void vertex() {
	float t = UV.y;
	float w = sin(TIME * 1.9 + UV.y * 5.0 + UV.x * 2.5 + VERTEX.x) * 0.07 + sin(TIME * 3.1 + UV.y * 9.0) * 0.025;
	VERTEX.z += w * t;
	fold = cos(TIME * 1.9 + UV.y * 5.0 + UV.x * 2.5 + VERTEX.x) * t;
	VERTEX.x += sin(TIME * 1.3 + UV.y * 3.0) * 0.03 * t;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
float emblem(vec2 uv) {
	vec2 p = (uv - vec2(0.5, 0.4)) * vec2(1.0, aspect);
	float r = length(p);
	float a = atan(p.y, p.x);
	float disc = 1.0 - smoothstep(0.15, 0.16, r);
	float rim = smoothstep(0.17, 0.18, r) * (1.0 - smoothstep(0.205, 0.215, r));
	float ray = smoothstep(0.55, 0.8, cos(a * 12.0)) * smoothstep(0.22, 0.23, r) * (1.0 - smoothstep(0.3 - 0.04 * cos(a * 24.0), 0.31, r));
	return max(disc * 0.6, max(rim, ray * 0.8));
}
void fragment() {
	vec2 uv = UV;
	// swallowtail hem, frayed threads at the bottom edge
	float cut = 0.86 + 0.14 * abs(uv.x * 2.0 - 1.0);
	float fray = (kn(vec3(uv.x * 90.0, 0.0, 0.0)) - 0.5) * 0.025;
	if (uv.y > cut + fray) discard;
	float weave = 0.9 + 0.1 * sin(uv.x * 260.0) * sin(uv.y * 260.0 / aspect);
	vec3 c = COLOR.rgb * weave * (0.85 + 0.2 * kn(vec3(uv * 8.0, 1.0)));
	// stitched gold border
	float bd = min(min(uv.x, 1.0 - uv.x), uv.y * 1.5);
	float hem = cut - uv.y;
	bd = min(bd, hem * 1.2);
	float border = 1.0 - smoothstep(0.045, 0.055, bd);
	float stitch = (1.0 - smoothstep(0.07, 0.075, bd)) * smoothstep(0.062, 0.065, bd) * step(0.5, fract((uv.x + uv.y) * 30.0));
	c = mix(c, trim * (0.85 + 0.15 * weave), max(border, stitch));
	// embroidered emblem: threads plus a bump from the emblem's height field
	float e = emblem(uv);
	float ex = emblem(uv + vec2(0.004, 0.0)); float ey = emblem(uv + vec2(0.0, 0.004));
	float thread = 0.85 + 0.15 * sin((uv.x - uv.y) * 400.0);
	c = mix(c, trim * thread * 1.05, smoothstep(0.1, 0.5, e));
	ALBEDO = stage_light(c, wpos);
	ROUGHNESS = mix(0.9, 0.55, smoothstep(0.1, 0.5, max(e, border)));
	SPECULAR = mix(0.3, 0.6, smoothstep(0.1, 0.5, e));
	NORMAL_MAP = normalize(vec3((e - ex) * 6.0, (e - ey) * 6.0, 1.0)) * 0.5 + 0.5;
	// darker inside folds, brighter on the crests
	ALBEDO *= 0.8 + 0.25 * smoothstep(-0.8, 0.8, fold);
}

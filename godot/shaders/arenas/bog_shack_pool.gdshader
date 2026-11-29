// Bog Shack: still black bog water ringed by wet glossy mud, with duckweed
// rafts at the edges (art pass, Nov 29). One material for every pool and for
// the mud bands along the fight lane, so they all cost one draw.
// COLOR.r = radial position e/1.5 (0 centre, 1/1.5 waterline, 1.35/1.5 outer fade)
// COLOR.g = 1 for pools, 0 for mud-only bands.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.03, 0.05, 0.04);
uniform vec3 shallow : source_color = vec3(0.07, 0.1, 0.07);
uniform vec3 sky : source_color = vec3(0.85, 0.62, 0.48);
uniform vec3 mud : source_color = vec3(0.17, 0.12, 0.08);
uniform vec3 mud_dry : source_color = vec3(0.28, 0.22, 0.14);
uniform vec3 weed : source_color = vec3(0.32, 0.44, 0.13);
varying vec3 wpos;
float nz(vec2 p) { return texture(noise_tex, p).r; }
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// decal: pull toward the camera so the coarse ground mesh never pokes through
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(normalize(cam - wpos) * 0.09, 0.0)).xyz;
}
void fragment() {
	float e = COLOR.r * 1.5;
	float pool = COLOR.g;
	vec2 p = wpos.xz;
	float n1 = nz(p * 0.21); float n2 = nz(p * 0.9); float n3 = nz(p * 3.1);
	// ragged waterline
	float wl = 1.0 + (n2 - 0.5) * 0.22;
	float water = (1.0 - smoothstep(wl - 0.025, wl + 0.02, e)) * pool;
	// wet mud: darker and glossier near the water, drying outwards
	float dry = smoothstep(1.02, 1.3, e + (n3 - 0.5) * 0.2);
	vec3 mc = mix(mud, mud_dry, dry) * (0.85 + 0.3 * n3);
	// hoof/foot prints and ripples of silt
	float prints = smoothstep(0.7, 0.78, nz(p * 2.6 + 3.0));
	mc *= 1.0 - prints * 0.18;
	float mr = mix(0.26, 0.8, dry) + prints * 0.1;
	vec2 mn = vec2(nz(p * 3.1 + vec2(0.02, 0.0)) - n3, nz(p * 3.1 + vec2(0.0, 0.02)) - n3) * 2.5;
	// water: slow ripples, deep centre, fresnel toward the dusk sky
	float tt = TIME * 0.012;
	float a = nz(p * 0.5 + vec2(tt, tt * 0.7));
	float ax = nz(p * 0.5 + vec2(tt, tt * 0.7) + vec2(0.01, 0.0)) - a;
	float az = nz(p * 0.5 + vec2(tt, tt * 0.7) + vec2(0.0, 0.01)) - a;
	float b = nz(p * 1.6 - vec2(tt * 1.4, -tt));
	float bx = nz(p * 1.6 - vec2(tt * 1.4, -tt) + vec2(0.01, 0.0)) - b;
	vec2 wn = vec2(ax + bx * 0.5, az) * 0.7;
	float depth = smoothstep(0.15, 0.85, 1.0 - e / wl);
	vec3 wc = mix(shallow, deep, depth);
	// faked reflection (the real one only shows a flat sky): dark treeline, a
	// warm band of dusk sky in the ripples, and small sun glints
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float rip = nz(p * vec2(0.9, 2.6) + vec2(tt * 2.0, 0.0));
	vec3 refl = mix(vec3(0.015, 0.03, 0.025), sky * 0.3, smoothstep(0.15, 0.85, fres * 0.9 + (rip - 0.5) * 0.7));
	float glint = smoothstep(0.76, 0.8, nz(p * vec2(1.4, 4.0) + vec2(tt * 4.0, tt)) * 0.6 + rip * 0.5);
	vec3 wem = refl * 0.9 + vec3(1.0, 0.75, 0.45) * glint * 0.9;
	// duckweed rafts hugging the banks: drifts of tiny speckled leaves
	float raft = smoothstep(0.62, 0.8, n2 * 0.7 + smoothstep(0.75, 1.0, e / wl) * 0.3 + (n1 - 0.5) * 0.5);
	float sp1 = nz(p * 6.3 + 1.7); float sp2 = nz(p * 13.0 + 4.1);
	float dw = clamp(raft * 1.4 - 0.25 + (sp1 - 0.5) * 0.9, 0.0, 1.0);
	dw = smoothstep(0.35, 0.6, dw);
	vec3 dc = mix(weed * 0.55, weed * 1.15, sp2);
	wc = mix(wc, dc, dw);
	float wr = mix(0.5, 0.85, dw);
	vec3 c = mix(mc, wc, water);
	// bank shadow just inside the waterline
	c *= 1.0 - water * 0.5 * smoothstep(0.75, 0.98, e / wl);
	ALBEDO = c;
	ROUGHNESS = mix(mr, wr, water);
	SPECULAR = mix(0.35, 0.04, water * (1.0 - dw));
	EMISSION = wem * water * (1.0 - dw);
	vec2 nm = mix(mn, wn * (1.0 - dw), water);
	NORMAL_MAP = normalize(vec3(-nm.x, -nm.y, 1.0)) * 0.5 + 0.5;
	ALPHA = 1.0 - smoothstep(1.18, 1.34 + (n2 - 0.5) * 0.06, e + (n3 - 0.5) * 0.12);
}

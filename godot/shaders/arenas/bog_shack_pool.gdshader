// Bog Shack: black bog water ringed by wet glossy mud, with duckweed rafts at
// the edges. One material for every pool and for the mud bands along the fight
// lane, so they all cost one draw.
// Round 3 (review: "flat dark discs, reads as dry ground with holes"): the
// water is now a glossy mirror. A fake reflection of the dusk sky (warm misty
// horizon, teal zenith) with dark cypress trunks and canopy across it, a strong
// fresnel toward the grazing fight camera, a sun glint path on the back pools,
// slow swell plus little expanding ripple rings (bugs, drips), reflected
// fireflies blinking in the dark, a bright meniscus at the waterline and a
// soft, dark wet-mud bank that feathers out into the grass.
// COLOR.r = radial position e/1.5 (0 centre, 1/1.5 waterline, 1.5/1.5 outer fade)
// COLOR.g = 1 for pools, 0 for mud-only bands.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.02, 0.035, 0.03);
uniform vec3 shallow : source_color = vec3(0.07, 0.085, 0.05);
uniform vec3 sky_zen : source_color = vec3(0.145, 0.275, 0.35);
uniform vec3 sky_hor : source_color = vec3(0.95, 0.69, 0.44);
uniform vec3 mist : source_color = vec3(0.54, 0.64, 0.59);
uniform vec3 sun_dir = vec3(-0.35, 0.1, -0.93);
uniform vec3 mud : source_color = vec3(0.13, 0.095, 0.06);
uniform vec3 mud_dry : source_color = vec3(0.26, 0.21, 0.13);
uniform vec3 weed : source_color = vec3(0.27, 0.37, 0.11);
uniform vec3 fly : source_color = vec3(0.85, 1.0, 0.4);
varying vec3 wpos;
float nz(vec2 p) { return texture(noise_tex, p).r; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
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
	float water = (1.0 - smoothstep(wl - 0.02, wl + 0.015, e)) * pool;
	float ew = e / wl;
	// ---- mud bank: black and glossy at the water, drying and paling outward ----
	float bank = e - wl;
	float dry = smoothstep(0.05, 0.38, bank + (n3 - 0.5) * 0.16) * pool + (1.0 - pool) * smoothstep(1.02, 1.3, e + (n3 - 0.5) * 0.2);
	vec3 mc = mix(mud * 0.7, mud_dry, dry) * (0.85 + 0.3 * n3);
	// trampled prints and silt ripples
	float prints = smoothstep(0.7, 0.78, nz(p * 2.6 + 3.0));
	mc *= 1.0 - prints * 0.22;
	// green scum creeping onto the wet bank
	float scum = smoothstep(0.62, 0.8, nz(p * 1.7 + 6.0)) * (1.0 - dry) * pool;
	mc = mix(mc, weed * 0.3, scum * 0.45);
	float mr = mix(0.3, 0.85, dry) + prints * 0.1;
	vec2 mn = vec2(nz(p * 3.1 + vec2(0.02, 0.0)) - n3, nz(p * 3.1 + vec2(0.0, 0.02)) - n3) * 2.5;
	// ---- water surface: slow swell + ripple rings ----
	float tt = TIME * 0.015;
	vec2 q1 = p * 0.45 + vec2(tt, tt * 0.7);
	vec2 q2 = p * 1.5 - vec2(tt * 1.4, -tt);
	float a = nz(q1); float b = nz(q2);
	vec2 wn = vec2(nz(q1 + vec2(0.012, 0.0)) - a, nz(q1 + vec2(0.0, 0.012)) - a) * 0.9
		+ vec2(nz(q2 + vec2(0.012, 0.0)) - b, nz(q2 + vec2(0.0, 0.012)) - b) * 0.45;
	// expanding rings from bugs and drips, one per cell in about half the cells
	vec2 cg = p / 1.4;
	vec2 ci = floor(cg);
	float h = hash(ci);
	vec2 cc = ci + 0.3 + 0.4 * vec2(hash(ci + 1.3), hash(ci + 7.1));
	float age = fract(TIME * 0.28 + h * 9.0);
	vec2 dv = cg - cc;
	float dd = length(dv);
	float rr = age * 0.38;
	float wave = sin((dd - rr) * 70.0) * exp(-pow((dd - rr) * 16.0, 2.0)) * (1.0 - age) * step(0.45, h);
	wn += (dv / max(dd, 0.001)) * wave * 0.35;
	float ringhi = max(wave, 0.0);
	// ---- duckweed rafts hugging the banks ----
	float raft = smoothstep(0.62, 0.8, n2 * 0.7 + smoothstep(0.72, 1.0, ew) * 0.32 + (n1 - 0.5) * 0.5);
	float sp1 = nz(p * 6.3 + 1.7); float sp2 = nz(p * 13.0 + 4.1);
	float dw = clamp(raft * 1.4 - 0.25 + (sp1 - 0.5) * 0.9, 0.0, 1.0);
	dw = smoothstep(0.35, 0.6, dw);
	vec3 dc = mix(weed * 0.45, weed * 0.95, sp2);
	float open = water * (1.0 - dw);
	// ---- fake reflection ----
	vec3 vd = normalize(wpos - CAMERA_POSITION_WORLD);
	vec3 nw = normalize(vec3(-wn.x * 0.35, 1.0, -wn.y * 0.35));
	vec3 r = reflect(vd, nw);
	// the mirrored shapes follow the slow swell only, so they wobble as bands
	// instead of breaking into speckle on every ripple
	vec3 r0 = reflect(vd, normalize(vec3(-wn.x * 0.12, 1.0, -wn.y * 0.12)));
	float ry = max(r0.y, 0.0);
	float az = atan(r0.x, -r0.z);
	// misty warm horizon glow under a teal zenith, brightest toward the low sun
	float sunward = pow(max(dot(normalize(r * vec3(1.0, 0.0, 1.0) + vec3(0.0, 0.0, 1e-4)), normalize(sun_dir * vec3(1.0, 0.0, 1.0))), 0.0), 3.0);
	vec3 skyc = mix(mix(mist, sky_hor, 0.45 + 0.4 * sunward), sky_zen, smoothstep(0.04, 0.55, ry));
	// mirrored cypress: trunk columns over the misty gaps, the canopy high up
	// with sky holes in it, and a low dark treeline along the far shore
	float col = nz(vec2(az * 2.4, 0.37)) + sin(ry * 30.0 + az * 4.0) * 0.012;
	float trunks = smoothstep(0.54, 0.6, col) * (0.8 + 0.2 * smoothstep(0.1, 0.4, ry));
	float canopy = smoothstep(0.44, 0.54, ry + (nz(vec2(az * 1.7, 0.9)) - 0.5) * 0.25);
	float shore = 1.0 - smoothstep(0.02, 0.07, ry - (nz(vec2(az * 2.3, 0.1)) - 0.5) * 0.08);
	float sil = clamp(max(max(trunks, canopy * 0.9), shore * 0.85), 0.0, 1.0);
	vec3 refl = mix(skyc * vec3(0.85, 0.92, 0.8), vec3(0.03, 0.05, 0.035) + sky_hor * 0.03, sil);
	// sun glint path and rim of light on the ripple crests
	float sd = max(dot(r, normalize(sun_dir)), 0.0);
	float glint = pow(sd, 220.0) * 3.0 + pow(sd, 24.0) * 0.4 * (1.0 - sil);
	float cosv = clamp(dot(nw, -vd), 0.0, 1.0);
	float fres = mix(0.3, 1.0, pow(1.0 - cosv, 3.0));
	// shallow silty edge, near-black depths
	float depth = smoothstep(0.1, 0.8, 1.0 - ew);
	vec3 body = mix(shallow, deep, depth);
	// fireflies hovering low: their reflections blink in the open water
	vec2 fg = p / 0.85 + vec2(sin(TIME * 0.3), cos(TIME * 0.23)) * 0.15;
	vec2 fi = floor(fg);
	float fh = hash(fi + 3.7);
	vec2 fc = fi + 0.25 + 0.5 * vec2(hash(fi + 2.1), hash(fi + 5.9));
	float blink = smoothstep(0.55, 1.0, sin(TIME * (1.2 + fh * 1.5) + fh * 40.0));
	float flyd = length((fg - fc) * vec2(1.0, 0.6));
	float flies = step(0.84, fh) * blink * (exp(-flyd * flyd * 900.0) * 2.5 + exp(-flyd * flyd * 60.0) * 0.25);
	// bright meniscus where the water meets the mud, and a bank shadow inside it
	float men = smoothstep(0.86, 0.97, ew) * (1.0 - smoothstep(0.97, 1.0, ew));
	float bshadow = smoothstep(0.7, 0.96, ew) * 0.35;
	vec3 wem = (refl * fres * (1.0 - bshadow) + skyc * men * 0.35 + sky_hor * glint + skyc * ringhi * 0.25 * fres) * 0.95 + fly * flies;
	vec3 wc = mix(body * (1.0 - fres * 0.6), dc, dw);
	vec3 c = mix(mc, wc, water);
	ALBEDO = c;
	ROUGHNESS = mix(mr, mix(0.3, 0.85, dw), water);
	SPECULAR = mix(0.3, 0.08 * (1.0 - dw), water);
	EMISSION = wem * open;
	vec2 nm = mix(mn, wn * (1.0 - dw) * 0.4, water);
	NORMAL_MAP = normalize(vec3(-nm.x, -nm.y, 1.0)) * 0.5 + 0.5;
	// feather the mud out into the grass over a wide ragged band
	ALPHA = 1.0 - smoothstep(mix(1.18, 1.16, pool), mix(1.34, 1.48, pool), e + (n3 - 0.5) * 0.14 + (n1 - 0.5) * 0.12);
}

// Bog Shack cypress bark (round 5): trunks, buttress roots and knees in one
// mesh. The mesh carries real bark ridges; this adds stringy vertical fibres,
// dark fissures, grey weathered ridge tops, a glossy wet band and algae line
// at the water, moss on the shaded upward faces and pale lichen speckle.
// UV = (around, along) in metres; COLOR.r = ridge (0 fissure .. 1 ridge),
// COLOR.g = kind (0 trunk, 1 knee or root: paler, smoother, wetter).
// Round 6: knees carry COLOR.b = 1 and COLOR.a = height up the knee (0 foot ..
// 1 top) and take their own pass: dark matte weathered bark with fine vertical
// ridges, moss settled on the knobby tops, a wet dark foot at the water.
shader_type spatial;
#include "res://shaders/kit/kit_common.gdshaderinc"
uniform vec3 bark_dark : source_color = vec3(0.09, 0.065, 0.05);
uniform vec3 bark_mid : source_color = vec3(0.44, 0.33, 0.25);
uniform vec3 bark_pale : source_color = vec3(0.70, 0.64, 0.56);
uniform vec3 moss_col : source_color = vec3(0.30, 0.40, 0.18);
uniform float water_y = -0.3;
varying vec3 wpos;
varying vec3 wnrm;
// bump from a procedural height without tangents (screen-space surface gradient)
vec3 bump(vec3 n, vec3 p, float hgt) {
	vec3 dpx = dFdx(p);
	vec3 dpy = dFdy(p);
	float dhx = dFdx(hgt);
	float dhy = dFdy(hgt);
	vec3 r1 = cross(dpy, n);
	vec3 r2 = cross(n, dpx);
	float det = dot(dpx, r1);
	vec3 g = sign(det) * (dhx * r1 + dhy * r2);
	return normalize(abs(det) * n - g);
}
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	if (COLOR.b > 0.15 && COLOR.b < 0.5) {
		// round 7: painted boat wood (the rowboat's gunwale and stem caps).
		// COLOR.r = tone (0 cream rail, 1 teal hull paint). Old flaking paint
		// over grey wood along the grain, darker and wet near the water, with
		// a glossy wet highlight along the top so the rim reads at a glance.
		vec2 uv = UV;
		float tone = COLOR.r;
		vec3 paint = mix(vec3(0.86, 0.8, 0.66), vec3(0.16, 0.48, 0.44), tone);
		float grain = kn(vec3(uv.x * 30.0, uv.y * 2.5, 3.0));
		float flake = smoothstep(0.75, 0.8, kn(vec3(uv.x * 30.0, uv.y * 14.0, 7.0)) * 0.8 + kn(vec3(uv.x * 6.0, uv.y * 2.0, 1.0)) * 0.2) * 0.85;
		vec3 c = mix(paint * (0.9 + 0.15 * grain), vec3(0.24, 0.2, 0.16) * (0.8 + 0.4 * grain), flake);
		float h = wpos.y - water_y;
		float wet = 1.0 - smoothstep(0.32, 0.55, h);
		c *= mix(1.0, 0.62, wet);
		c = mix(c, vec3(0.1, 0.14, 0.07), (1.0 - smoothstep(0.3, 0.38, h)) * 0.5);
		float top = smoothstep(0.35, 0.85, wnrm.y);
		ALBEDO = stage_light(c, wpos);
		ROUGHNESS = mix(mix(0.6, 0.85, flake), 0.12, max(top * (1.0 - flake), wet * 0.6));
		SPECULAR = mix(0.4, 0.75, top);
	} else if (COLOR.b > 0.5) {
		float t = COLOR.a;
		float rd = COLOR.r;
		vec2 uv = UV;
		// fine vertical ridges and stringy fibres, wavering up the knee
		float kf = uv.x * 34.0 + 0.9 * sin(uv.y * 7.0 + uv.x * 5.0);
		float kfine = 1.0 - smoothstep(0.35, 0.9, fwidth(kf));
		float kr = mix(0.6, pow(abs(sin(kf)), 0.5), kfine);
		float fibk = kn(vec3(uv.x * 70.0, uv.y * 5.0, 13.0));
		float knot = smoothstep(0.66, 0.8, kn(vec3(uv * vec2(9.0, 7.0), 21.0)));
		float hk = (kr * 0.01 + fibk * 0.004 * kfine - knot * 0.006) * (1.0 - 0.6 * smoothstep(0.75, 0.95, t));
		NORMAL = bump(NORMAL, VERTEX, hk);
		float rr = clamp(rd * 0.55 + kr * 0.45 + (fibk - 0.5) * 0.4 * kfine, 0.0, 1.0);
		vec3 furrow_c = vec3(0.014, 0.011, 0.008);
		vec3 mid_c = vec3(0.085, 0.066, 0.05);
		vec3 pale_c = vec3(0.21, 0.19, 0.165);
		vec3 c = mix(furrow_c, mid_c, smoothstep(0.1, 0.6, rr));
		c = mix(c, pale_c, smoothstep(0.62, 1.0, rr) * (0.45 + 0.4 * smoothstep(0.3, 0.9, t)));
		c *= 1.0 - 0.45 * knot;
		c *= 0.78 + 0.4 * kn(wpos * 3.3);
		// grey-green lichen flecks on the upper ridges
		float lic = smoothstep(0.74, 0.8, kn(wpos * 9.0 + 5.0)) * smoothstep(0.5, 0.85, rr) * smoothstep(0.3, 0.7, t);
		c = mix(c, vec3(0.25, 0.28, 0.2), lic * 0.6);
		// moss settled on the knobby top and spilling down the shaded side
		float mn = kn(wpos * 7.0) * 0.6 + kn(wpos * 19.0) * 0.4;
		float mz = smoothstep(0.7, 0.92, t + (mn - 0.5) * 0.5 + wnrm.y * 0.1) * smoothstep(-0.2, 0.4, wnrm.y);
		mz *= smoothstep(0.3, 0.55, mn + 0.15);
		mz = max(mz, smoothstep(0.72, 0.86, mn) * smoothstep(0.45, 0.75, t) * 0.6);
		vec3 moss = mix(moss_col * vec3(0.38, 0.4, 0.34), moss_col * vec3(0.72, 0.76, 0.58), mn);
		c = mix(c, moss, clamp(mz, 0.0, 1.0));
		// wet dark foot: soaked from the water or the mud, an algae tide line
		float h = wpos.y - water_y;
		float wb = 0.32 + 0.12 * kn(vec3(uv.x * 4.0, 0.0, 3.0));
		float wet = max(1.0 - smoothstep(0.04, wb, t), 1.0 - smoothstep(0.05, 0.4, h));
		c = mix(c, c * vec3(0.36, 0.38, 0.33), wet * (1.0 - mz));
		float alg = smoothstep(wb - 0.12, wb - 0.02, t) * (1.0 - smoothstep(wb - 0.02, wb + 0.06, t));
		c = mix(c, vec3(0.05, 0.075, 0.03), alg * 0.6);
		ALBEDO = stage_light(c, wpos);
		ROUGHNESS = mix(0.97, 0.45, wet * (1.0 - mz));
		SPECULAR = mix(0.12, 0.45, wet * (1.0 - mz));
		AO = mix(0.5, 1.0, smoothstep(0.1, 0.7, rr));
		AO_LIGHT_AFFECT = 0.6;
	} else {
	float ridge = COLOR.r;
	float knee = COLOR.g;
	vec2 uv = UV;
	float fw = length(fwidth(uv));
	float fine = 1.0 - smoothstep(0.02, 0.09, fw);
	// stringy fibres running up the bark, wavering
	float wob = kn(vec3(uv.y * 0.9, uv.x * 0.6, 3.0)) * 0.6;
	float fib = kn(vec3((uv.x + wob) * 9.0, uv.y * 0.55, 1.0));
	float fib2 = kn(vec3((uv.x + wob) * 23.0, uv.y * 1.2, 7.0));
	float strings = mix(0.5, fib * 0.65 + fib2 * 0.35, fine);
	// fine fissures between the fibre bundles
	float fis = smoothstep(0.34, 0.14, fib) * fine;
	float r = clamp((ridge - 0.55) * 1.6 + 0.35 + (strings - 0.5) * 1.1 - fis * 0.55, 0.0, 1.0);
	// carved relief: deep vertical furrows between broad stringy ridges
	float furrow = pow(abs(sin(uv.x * 4.5 + 1.3 * sin(uv.y * 0.7 + uv.x * 0.4) + wob * 2.0)), 0.6);
	float strip = kn(vec3(uv.x * 3.0, uv.y * 0.18, 11.0));
	float hgt = (furrow * 0.055 + strings * 0.02 - fis * 0.015) * (1.0 - knee * 0.4);
	NORMAL = bump(NORMAL, VERTEX, hgt * fine);
	r = clamp(r * 0.6 + furrow * 0.55 - 0.15 + (strip - 0.5) * 0.3, 0.0, 1.0);
	vec3 c = mix(bark_dark, bark_mid, smoothstep(0.05, 0.5, r));
	c = mix(c, bark_pale, smoothstep(0.55, 0.95, r) * (0.5 + 0.5 * kn(vec3(uv * 0.7, 2.0))));
	// cavity: the furrows stay dark whatever the light
	c *= mix(0.3, 1.0, smoothstep(0.0, 0.55, furrow * (1.0 - knee * 0.5) + knee * 0.3));
	// knees and roots: paler grey, smoother
	c = mix(c, mix(c, bark_mid * 1.1, 0.35), knee);
	// big blotches so trunks are not evenly toned
	c *= 0.85 + 0.3 * kn(wpos * vec3(0.6, 0.25, 0.6));
	// moss creeping up the shaded, upward-tilted faces and the fissures near the foot
	float up = clamp(wnrm.y * 1.5 + 0.35, 0.0, 1.0);
	float mz = smoothstep(0.62, 0.85, kn(wpos * 1.7 + 4.0) * 0.7 + up * 0.4) * (1.0 - smoothstep(0.4, 2.6, wpos.y - water_y));
	mz = max(mz, smoothstep(0.65, 0.9, kn(wpos * 2.3)) * (1.0 - r) * 0.5);
	c = mix(c, moss_col * (0.75 + 0.5 * kn(wpos * 8.0)), clamp(mz, 0.0, 1.0) * (1.0 - knee * 0.8));
	// pale green-grey lichen speckle on the ridges
	float lic = smoothstep(0.72, 0.78, kn(wpos * 5.5 + 9.0)) * smoothstep(0.4, 0.8, r) * fine;
	c = mix(c, vec3(0.62, 0.66, 0.52), lic * 0.65);
	// wet: dark glossy band above the waterline, a green algae line on it
	float h = wpos.y - water_y;
	float wet = 1.0 - smoothstep(0.05, 0.55 + 0.25 * kn(vec3(uv.x * 2.0, 0.0, 5.0)), h);
	c = mix(c, c * vec3(0.42, 0.44, 0.38), wet);
	float alg = smoothstep(0.0, 0.08, h) * (1.0 - smoothstep(0.12, 0.3 + 0.12 * kn(vec3(uv.x * 3.0, 1.0, 2.0)), h));
	c = mix(c, vec3(0.16, 0.24, 0.10), alg * 0.75);
	float rgh = mix(0.92, 0.35, wet);
	ALBEDO = stage_light(c, wpos);
	ROUGHNESS = rgh;
	SPECULAR = mix(0.3, 0.6, wet);
	AO = mix(0.55, 1.0, smoothstep(0.0, 0.6, r));
	AO_LIGHT_AFFECT = 0.6;
	}
}

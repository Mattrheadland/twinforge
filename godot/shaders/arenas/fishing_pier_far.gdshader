// Fishing Pier backdrop (round 5): the lighthouse, the harbour town and four
// ranges of headlands in one vertex-coloured mesh, one draw. Lit by hand with
// the low sunset sun from the right (warm on the sides that face it, cool
// lavender sky light on the rest), then sunk into a sunset haze that is warmer
// toward the sun, so each range reads further off than the one in front.
// Lit windows and the lamp glow through the haze.
// COLOR.rgb = albedo (linear), COLOR.a = glow (x8); UV2.x = 1 for the ridges,
// whose shading is baked into COLOR (they skip the hand lighting).
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 sun_dir = vec3(0.52, 0.035, -0.86);
uniform vec3 sun_col : source_color = vec3(1.0, 0.72, 0.45);
uniform vec3 sky_lo : source_color = vec3(0.56, 0.46, 0.66);
uniform vec3 sky_hi : source_color = vec3(0.78, 0.6, 0.62);
uniform vec3 haze_sun : source_color = vec3(1.0, 0.68, 0.5);
uniform vec3 haze_far : source_color = vec3(0.86, 0.58, 0.6);
uniform vec3 cam = vec3(0.0, 2.0, 8.5);
uniform float haze_k = 0.018;
uniform float haze_start = 25.0;
varying vec3 wpos;
varying vec3 wn;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 alb = COLOR.rgb;
	float glow = COLOR.a;
	vec3 c;
	if (UV2.x > 0.5) {
		c = alb;
		// soft scrub and rock texture on the ranges
		vec2 p = vec2(wpos.x + wpos.z * 0.3, wpos.y * 1.4);
		float n = texture(noise_tex, p * 0.05).r * 0.6 + texture(noise_tex, p * 0.17 + 0.4).r * 0.4;
		c *= 0.86 + 0.28 * n;
	} else {
		vec3 n = normalize(wn);
		vec3 L = normalize(sun_dir);
		float ndl = dot(n, L);
		vec3 sky = mix(sky_lo, sky_hi, n.y * 0.5 + 0.5);
		vec3 lit = sky * 0.75 + sun_col * (max(ndl, 0.0) * 1.7 + smoothstep(-0.2, 0.3, ndl) * 0.15);
		// a little surface breakup so walls and roofs are not flat fills
		float b = texture(noise_tex, wpos.xy * 0.9 + wpos.z * 0.37).r;
		c = alb * lit * (0.88 + 0.24 * b);
	}
	vec3 v = wpos - cam;
	float d = length(v);
	float f = 1.0 - exp(-max(d - haze_start, 0.0) * haze_k);
	float toward = smoothstep(-0.2, 0.9, dot(normalize(v.xz), normalize(sun_dir.xz)));
	vec3 hz = mix(haze_far, haze_sun, toward);
	// haze thickens near the water line
	f = clamp(f + (1.0 - smoothstep(-0.5, 6.0, wpos.y)) * 0.12, 0.0, 0.96);
	c = mix(c, hz, f);
	c += alb * glow * 8.0 * (1.0 - f * 0.55);
	ALBEDO = c;
}

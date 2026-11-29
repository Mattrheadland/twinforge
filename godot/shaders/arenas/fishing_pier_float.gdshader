// Fishing Pier floaters (art pass): boats and buoys in one mesh, coloured per
// vertex, each bobbing and rolling on the swell in the vertex shader.
// UV = the object's pivot (x, z), UV2 = (phase, bob amount).
shader_type spatial;
#include "res://shaders/kit/kit_common.gdshaderinc"
uniform float rough = 0.55;
uniform float speed = 1.0;
varying vec3 wpos;
varying float hgt;
void vertex() {
	vec3 piv = vec3(UV.x, 0.0, UV.y);
	float ph = UV2.x; float amp = UV2.y;
	float t = TIME * speed + ph;
	vec3 lp = VERTEX - piv;
	float roll = sin(t * 0.8) * amp * 0.35;
	float pitch = sin(t * 0.63 + 1.7) * amp * 0.22;
	lp = vec3(lp.x, lp.y * cos(roll) - lp.z * sin(roll), lp.y * sin(roll) + lp.z * cos(roll));
	lp = vec3(lp.x * cos(pitch) - lp.y * sin(pitch), lp.x * sin(pitch) + lp.y * cos(pitch), lp.z);
	VERTEX = piv + lp + vec3(0.0, sin(t) * amp, 0.0);
	hgt = lp.y;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 c = COLOR.rgb;
	float n = kn(wpos * 6.0) * 0.6 + kn(wpos * 21.0) * 0.4;
	c *= 0.9 + 0.2 * n;
	// waterline: wet dark band and green growth just above the sea
	float wl = 1.0 - smoothstep(-0.55, -0.25, wpos.y);
	c = mix(c, c * vec3(0.35, 0.45, 0.35), wl);
	float rr = rough;
	c = weather(c, wpos + vec3(0.0, 0.6, 0.0), 0.0, rr);
	ALBEDO = stage_light(c, wpos);
	ROUGHNESS = mix(rr, 0.2, wl);
	EMISSION = COLOR.rgb * COLOR.a * 0.0;
}

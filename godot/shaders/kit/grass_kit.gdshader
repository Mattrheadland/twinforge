// Arena ground cover (graphics thread): grass tufts drawn as one MultiMesh.
// COLOR.a = height up the blade (sways in the wind, lighter at the tip);
// the instance colour (multiplied into COLOR.rgb) tints each tuft.
shader_type spatial;
render_mode cull_disabled;
uniform vec3 root : source_color = vec3(0.2, 0.35, 0.12);
uniform vec3 tip : source_color = vec3(0.55, 0.75, 0.3);
uniform float wind = 1.0;
#include "res://shaders/kit/kit_common.gdshaderinc"
varying float hgt;
varying vec3 gw;
void vertex() {
	hgt = COLOR.a;
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float s = sin(TIME * 1.7 + w.x * 0.6 + w.z * 0.4) * 0.6 + sin(TIME * 3.1 + w.x * 1.3) * 0.25;
	VERTEX.x += s * 0.09 * wind * hgt * hgt;
	VERTEX.z += s * 0.04 * wind * hgt * hgt;
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.6));
	gw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 c = mix(root, tip, smoothstep(0.0, 1.0, hgt)) * COLOR.rgb;
	ALBEDO = stage_light(c * mix(0.55, 1.0, hgt), gw);
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
	BACKLIGHT = vec3(0.35, 0.45, 0.2) * hgt;
}

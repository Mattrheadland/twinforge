// Haunted roots: grow up out of the ground along their length, ember veins.
shader_type spatial;
uniform float grow = 0.0;
uniform vec3 bark : source_color = vec3(0.12, 0.09, 0.14);
uniform vec3 vein : source_color = vec3(1.0, 0.35, 0.05);
varying float along;
void vertex() { along = UV.y; }
void fragment() {
	if (along > grow) discard;
	vec3 fn = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = fn;
	ALBEDO = bark;
	ROUGHNESS = 0.8;
	float v = smoothstep(0.92, 1.0, sin(UV.x * 40.0 + along * 25.0) * 0.5 + 0.5);
	float tip = smoothstep(grow - 0.08, grow, along);
	EMISSION = vein * (v * 3.0 + tip * 6.0);
}

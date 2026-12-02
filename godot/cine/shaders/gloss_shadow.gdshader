// Glossy shadow stuff (cine, own work): the shadow dimension's ink tendrils and blobs. Near
// black, very shiny (it catches the room's lights), a violet glow round the edges. With
// tendril = true the mesh is a unit tube that the vertex step bends into a curling, growing
// tentacle (reach 0 .. 1); phase (per instance) keeps each one moving on its own.
shader_type spatial;
render_mode cull_back, shadows_disabled;

uniform bool tendril = false;
uniform float reach = 1.0;
uniform float length_m = 1.6;
uniform float radius_m = 0.09;
uniform vec3 rim_col : source_color = vec3(0.62, 0.26, 1.0);
uniform float rim_k = 1.4;
instance uniform float phase = 0.0;

void vertex() {
	if (tendril) {
		float k = VERTEX.y;
		float L = length_m * reach;
		float t = TIME * 1.6 + phase * 6.2831;
		vec3 c = vec3(sin(k * 4.0 - t + phase * 3.0) * 0.22 * k, k * L, cos(k * 3.0 - t * 0.8 + phase * 5.0) * 0.18 * k);
		c.x += k * k * 0.35 * sin(phase * 6.2831);   // each curls its own way at the tip
		float r = radius_m * (1.0 - k * 0.9) * smoothstep(0.0, 0.15, reach);
		VERTEX = c + vec3(VERTEX.x, 0.0, VERTEX.z) * r;
	}
}

void fragment() {
	ALBEDO = vec3(0.025, 0.008, 0.045);
	ROUGHNESS = 0.12;
	SPECULAR = 0.9;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	EMISSION = rim_col * fres * rim_k + vec3(0.05, 0.0, 0.09);
}

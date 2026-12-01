// Shadow Twin look (campaign story): laid over a toy as its material_overlay, so the
// toy keeps its own paint, rig and shading underneath. The middle goes a deep glossy
// gloom-violet, the edges glow purple, and a slow gloom ripple runs up the body.
// One extra pass for the foe toy only; no textures, no lights.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, specular_disabled, shadows_disabled;

uniform vec3 gloom : source_color = vec3(0.13, 0.05, 0.26);
uniform vec3 edge : source_color = vec3(0.72, 0.36, 1.0);
uniform float amount = 0.84;     // how dark the middle goes (0 = off)
uniform float edge_pow = 2.0;
uniform float edge_k = 1.3;
uniform float pop = 0.0;         // 0..1 when the shadow pops: flashes to light

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), edge_pow);
	float ripple = 0.5 + 0.5 * sin(wpos.y * 7.0 - TIME * 2.2 + sin(wpos.x * 3.0 + TIME) * 0.8);
	vec3 col = mix(gloom * (0.85 + 0.3 * ripple), edge * (1.2 + 0.4 * ripple), clamp(fres * edge_k, 0.0, 1.0));
	col = mix(col, vec3(1.0, 0.92, 1.0), pop);
	ALBEDO = col;
	ALPHA = clamp(mix(amount, 0.96, clamp(fres * edge_k, 0.0, 1.0)) * (1.0 - pop * 0.3), 0.0, 1.0);
}

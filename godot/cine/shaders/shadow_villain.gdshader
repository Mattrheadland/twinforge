// A film villain's Shadow Twin look (the arrival films): the board's shaders/shadow_twin.gdshader
// made darker and glossier, with only a thin violet rim. Laid over a toy as its material_overlay.
// Not "unshaded" on purpose: in the Compatibility renderer a rigged (skinned) toy's NORMAL is not
// reliable in an unshaded overlay, so the board look's fresnel reads as rim colour all over (a
// glowing lavender toy); a lit pass gets the skinned normals, plus a glossy highlight for free.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;

uniform vec3 gloom : source_color = vec3(0.03, 0.01, 0.07);
uniform vec3 edge : source_color = vec3(0.62, 0.22, 1.0);
uniform float amount = 0.97;     // how dark the middle goes
uniform float edge_pow = 4.5;
uniform float edge_k = 1.25;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float fres = clamp(pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), edge_pow) * edge_k, 0.0, 1.0);
	float ripple = 0.5 + 0.5 * sin(wpos.y * 7.0 - TIME * 2.2 + sin(wpos.x * 3.0 + TIME) * 0.8);
	ALBEDO = vec3(0.0);
	ROUGHNESS = 0.22;
	SPECULAR = 0.6;
	EMISSION = mix(gloom * (0.8 + 0.4 * ripple), edge * (1.1 + 0.3 * ripple), fres);
	ALPHA = mix(amount, 0.98, fres);
}

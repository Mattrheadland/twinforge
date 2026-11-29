// Pumpkin Patch carved faces (art pass): every jack-o'-lantern's cut-out face
// and the pale flesh of its cut walls in one mesh, flickering like candles.
// COLOR.rgb = colour, COLOR.a = flicker phase, UV.x = glow energy.
shader_type spatial;
render_mode cull_disabled, shadows_disabled;
void fragment() {
	float ph = COLOR.a * 40.0;
	float f = 0.82 + 0.1 * sin(TIME * 9.0 + ph) + 0.06 * sin(TIME * 23.0 + ph * 1.7) + 0.05 * sin(TIME * 3.1 + ph * 0.3);
	ALBEDO = COLOR.rgb * 0.35;
	ROUGHNESS = 0.8;
	EMISSION = COLOR.rgb * UV.x * f;
}

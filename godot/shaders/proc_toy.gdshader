// TwinForge toy paint for the code-built toys (Crookhook, Jack-Knife, Wolfgang,
// Galactic Hunter): the same look as toy.gdshader, but each part's paint comes
// from its vertex colour (rgb = the live game's sRGB paint, a = shiny), so a
// toy's whole body draws with this one material.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform float sat = 1.18;
uniform float contrast = 1.08;
uniform float metal_k = 0.0;
uniform float rim_k = 1.04;
uniform vec3 rim_color : source_color = vec3(0.55, 0.65, 1.0);
// the arena's rim tint (rgb) and how far it takes over the toy's own rim colour (a, 0 = off);
// set per fighter by arena_kit.gd from the arena theme ("rim", "rim_take"), e.g. Star Bridge gold
instance uniform vec4 arena_rim : source_color = vec4(0.0);
uniform float rim_pow = 3.0;
uniform float flash = 0.0;
uniform vec3 flash_color : source_color = vec3(1.0);
uniform float gloss_k = 1.0;
uniform float fill_k = 0.0;
uniform vec3 fill_color : source_color = vec3(1.0, 0.93, 0.85);

varying float shiny;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void vertex() {
	shiny = COLOR.a;
}

void fragment() {
	vec3 c = to_linear(COLOR.rgb);   // sRGB paint, made linear like a source_color texture
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, sat);
	c = clamp((c - 0.5) * contrast + 0.5, 0.0, 1.0);
	float mx = max(c.r, max(c.g, c.b)), mn = min(c.r, min(c.g, c.b));
	float grey = smoothstep(0.14, 0.04, mx - mn) * smoothstep(0.30, 0.55, l);
	float metal = grey * metal_k;
	ALBEDO = mix(c, flash_color, flash * 0.8);
	METALLIC = metal * 0.85;
	float gloss = shiny * gloss_k;
	ROUGHNESS = mix(mix(0.52, 0.28, metal), 0.14, gloss);
	SPECULAR = 0.5 + 0.25 * gloss;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_pow);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 fill = c * fill_color * fill_k * (0.3 + 0.7 * clamp(wn.y * 0.5 + 0.5, 0.0, 1.0));
	EMISSION = mix(rim_color, arena_rim.rgb, arena_rim.a) * fres * rim_k * (1.0 + 0.6 * arena_rim.a) + fill + flash_color * flash * 1.6;
}

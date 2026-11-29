// TwinForge toy paint: the toy's own texture, pushed toward painted vinyl/metal,
// with a cool rim light, ember glow from a mask and a hit flash.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D emit_tex : hint_default_black, filter_linear_mipmap;
uniform float sat = 1.25;
uniform float contrast = 1.08;
uniform float normal_k = 0.55;
uniform float metal_k = 0.0;          // how much the grey plating reads as metal
uniform vec3 emit_color : source_color = vec3(1.0, 0.42, 0.08);
uniform float emit_energy = 0.0;
uniform float emit_pulse = 0.25;
uniform float rim_k = 0.45;
uniform vec3 rim_color : source_color = vec3(0.55, 0.65, 1.0);
// the arena's rim tint (rgb) and how far it takes over the toy's own rim colour (a, 0 = off);
// set per fighter by arena_kit.gd from the arena theme ("rim", "rim_take"), e.g. Star Bridge gold
instance uniform vec4 arena_rim : source_color = vec4(0.0);
uniform float flash = 0.0;
uniform vec3 flash_color : source_color = vec3(1.0);
uniform float gloss_k = 0.0;
uniform float fill_k = 0.0;           // soft sky fill that lifts the toy's own paint (0 = off)
uniform vec3 fill_color : source_color = vec3(1.0, 0.93, 0.85);
uniform float rim_pow = 3.0;          // shine from the emit texture's green channel (0 = off)
uniform float dissolve = 0.0;         // unused by default; kept for KO fades

void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, sat);
	c = clamp((c - 0.5) * contrast + 0.5, 0.0, 1.0);
	float mx = max(c.r, max(c.g, c.b)), mn = min(c.r, min(c.g, c.b));
	float grey = smoothstep(0.14, 0.04, mx - mn) * smoothstep(0.30, 0.55, l);
	float metal = grey * metal_k;
	ALBEDO = mix(c, flash_color, flash * 0.8);
	METALLIC = metal * 0.85;
	vec2 em = texture(emit_tex, UV).rg;  // r = glow mask, g = shine (painted plastic, scales, eyes)
	float gloss = em.g * gloss_k;
	ROUGHNESS = mix(mix(0.52, 0.28, metal), 0.14, gloss);
	SPECULAR = 0.5 + 0.25 * gloss;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = normal_k;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_pow);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 fill = c * fill_color * fill_k * (0.3 + 0.7 * clamp(wn.y * 0.5 + 0.5, 0.0, 1.0));
	float pulse = 1.0 - emit_pulse + emit_pulse * sin(TIME * 3.1 + UV.y * 18.0);
	EMISSION = em.r * emit_color * emit_energy * pulse
		+ mix(rim_color, arena_rim.rgb, arena_rim.a) * fres * rim_k * (1.0 + 0.6 * arena_rim.a)
		+ fill
		+ flash_color * flash * 1.6;
}

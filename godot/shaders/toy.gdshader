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
uniform float flash = 0.0;
uniform vec3 flash_color : source_color = vec3(1.0);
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
	ROUGHNESS = mix(0.52, 0.28, metal);
	SPECULAR = 0.5;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = normal_k;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float pulse = 1.0 - emit_pulse + emit_pulse * sin(TIME * 3.1 + UV.y * 18.0);
	EMISSION = texture(emit_tex, UV).r * emit_color * emit_energy * pulse
		+ rim_color * fres * rim_k
		+ flash_color * flash * 1.6;
}

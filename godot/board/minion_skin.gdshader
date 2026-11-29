// Board minions: vertex-coloured toys with a real surface. The parts painted in the
// minion's main colour get that minion's own texture (tin, bark, scales, fur, pebbly
// skin, shell or velvet); every other painted part gets a fine plastic orange-peel.
// Eyes and mouths stay clean. Detail comes from one small tiling texture sampled three
// ways in the part's own space, turned into a bump with screen-space derivatives,
// so the code-built meshes need no UVs or tangents.
// Compatibility (WebGL2) safe: 6 texture reads (fine and coarse), no screen reads.
// Textures: board/minion_tex/*.png, made by board/tools/gen_minion_tex.py.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform sampler2D detail_tex : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 main_col = vec3(0.5);      // the minion's main paint, sRGB like COLOR
uniform float tiles = 5.0;              // texture repeats per metre of the part
uniform float bump_body = 0.003;        // body bump depth (metres)
uniform float bump_paint = 0.0008;      // plastic orange-peel depth on the other parts
uniform float colour_k = 1.0;           // strength of the body colour variation
uniform float macro_k = 0.6;            // a coarser copy of the body colour pattern, so it still reads at fight distance
uniform float rough = 0.72;
uniform float rough_var = 0.2;
uniform float rough_body = -1.0;        // >= 0: roughness of the body parts (tin is glossier)
uniform float metal_body = 0.0;
uniform float rim_amt = 0.3;

varying vec3 opos;
varying vec3 onrm;

vec3 to_lin(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }

void vertex() {
	opos = VERTEX;
	onrm = NORMAL;
}

void fragment() {
	vec3 col = COLOR.rgb;
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	float lm = dot(main_col, vec3(0.299, 0.587, 0.114));
	float sat = max(col.r, max(col.g, col.b)) - min(col.r, min(col.g, col.b));
	// how much this pixel is "the minion's own body": same hue, similar brightness
	float hue_d = length(col / max(l, 0.03) - main_col / max(lm, 0.03));
	float lr = l / max(lm, 0.03);
	float body = (1.0 - smoothstep(0.14, 0.34, hue_d)) * smoothstep(0.5, 0.66, lr) * (1.0 - smoothstep(1.3, 1.55, lr));
	// eye whites, pupils and mouths stay clean
	float clean = max(smoothstep(0.85, 0.93, l) * (1.0 - smoothstep(0.05, 0.12, sat)), 1.0 - smoothstep(0.1, 0.16, l));
	float k = 1.0 - clamp(clean, 0.0, 1.0);

	vec3 w = pow(abs(normalize(onrm)), vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec3 p = opos * tiles;
	vec4 d = texture(detail_tex, p.zy) * w.x + texture(detail_tex, p.xz) * w.y + texture(detail_tex, p.xy) * w.z;

	float h = mix(d.b * bump_paint, d.r * bump_body, body) * k;
	vec3 q = opos * (tiles * 0.27) + vec3(0.37, 0.11, 0.53);
	float big = texture(detail_tex, q.zy).g * w.x + texture(detail_tex, q.xz).g * w.y + texture(detail_tex, q.xy).g * w.z;
	float cv = mix(1.0 + (d.a - 0.5) * 0.5, 1.0 + ((d.g - 0.5) * 2.0 * colour_k) + (big - 0.5) * 2.0 * macro_k * colour_k, body);
	// same colour handling as the plain vertex-colour material (Art.vmat): the
	// Compatibility renderer already works in sRGB, Forward+ wants linear
	vec3 c = (OUTPUT_IS_SRGB ? col : to_lin(col)) * mix(1.0, cv, k);

	// bump from the height's screen-space slope (view space)
	vec3 dpdx = dFdx(VERTEX);
	vec3 dpdy = dFdy(VERTEX);
	vec3 n = normalize(NORMAL);
	vec3 r1 = cross(dpdy, n);
	vec3 r2 = cross(n, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	NORMAL = normalize(abs(det) * n - grad);

	ALBEDO = c;
	float hn = mix(d.b, d.r, body);
	float rb = rough_body >= 0.0 ? mix(rough, rough_body, body) : rough;
	ROUGHNESS = clamp(rb + (0.5 - hn) * rough_var * k, 0.06, 1.0);
	METALLIC = metal_body * body * k;
	SPECULAR = 0.35;
	RIM = rim_amt;
	RIM_TINT = 0.4;
}

// Sculpted ground for the party board (graphics pass, Nov 29).
// Planar world-space textures for the tops, path and shore, triplanar carved stone
// on cliffs, height-aware blending, macro variation to hide tiling, baked AO.
// Vertex colour: r = path, g = shore sand, b = second surface, a = AO.
// Works on the Compatibility (WebGL2) renderer: plain textures, no compute.
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform sampler2D top_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D top_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D alt_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D alt_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec4 top_tint : source_color = vec4(1.0);
uniform vec4 alt_tint : source_color = vec4(1.0);
uniform vec4 path_tint : source_color = vec4(1.0);
uniform vec4 sand_tint : source_color = vec4(1.0);
uniform vec4 cliff_tint : source_color = vec4(1.0);
uniform vec4 cliff_tint2 : source_color = vec4(1.0);
uniform float top_scale = 3.0;   // metres per texture repeat
uniform float alt_scale = 3.0;
uniform float path_scale = 2.0;
uniform float sand_scale = 3.0;
uniform float cliff_scale = 3.0;
uniform float alt_border = 0.0;  // >0: rug edge band (bedroom)
uniform vec4 border_tint : source_color = vec4(1.0);
uniform float nrm_strength = 1.0;
uniform float macro = 0.12;
uniform float water_y = -0.9;
uniform float ao_strength = 1.0;
uniform float path_rot = 0.0;
uniform float path_border = 0.0;
uniform vec4 path_border_tint : source_color = vec4(1.0);    // radians, rotates path texture (planks across)

// option B: extra detail and realism (worn edges, grime, moss, puddles)
uniform float detail_b = 0.0;
uniform float moss_amt = 0.0;
uniform float puddle_amt = 0.0;
uniform vec4 grime_col : source_color = vec4(0.35, 0.27, 0.18, 1.0);
uniform float wear = 0.5;
uniform vec4 dust : source_color = vec4(1.0);

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 unpack_n(vec4 t) { vec2 xy = t.xy * 2.0 - 1.0; return vec3(xy, sqrt(max(0.0, 1.0 - dot(xy, xy)))); }
// Value noise. The lattice corner hashes, fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453),
// are baked into `lattice` (GroundBake.noise_lattice: texel (x, y) = corner (x - 146, y - 143)),
// so one linear-filtered fetch at the smoothstepped fraction replaces four sin() hashes and
// the bilinear blend, with the same result.
uniform sampler2D lattice : filter_linear, repeat_disable;
const vec2 LAT_ORIGIN = vec2(-146.0, -143.0);
const vec2 LAT_SIZE = vec2(1624.0, 302.0);
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return texture(lattice, (i - LAT_ORIGIN + f + 0.5) / LAT_SIZE).r;
}

// planar sample with a second rotated, scaled tap blended by macro noise (anti-tiling)
void planar(sampler2D a, sampler2D nm, vec2 uv, float m, out vec4 col, out vec3 tn) {
	vec4 c1 = texture(a, uv);
	vec2 uv2 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * uv * 0.71 + vec2(0.37, 0.11);
	vec4 c2 = texture(a, uv2);
	vec3 n1 = unpack_n(texture(nm, uv));
	vec3 n2 = unpack_n(texture(nm, uv2));
	n2.xy = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8)) * n2.xy;
	col = mix(c1, c2, m);
	tn = normalize(mix(n1, n2, m));
}

void fragment() {
	vec3 n = normalize(wnrm);
	vec2 uv = wpos.xz;
	float m = smoothstep(0.25, 0.75, vnoise(uv * 0.09));
	float mv = vnoise(uv * 0.23 + 13.0);

	vec4 ct; vec3 nt;
	planar(top_alb, top_nrm, uv / top_scale, m, ct, nt);
	ct.rgb *= top_tint.rgb * mix(1.0 - macro, 1.0 + macro, mv);
	if (detail_b > 0.5) {
		// broad dry and lush patches, the way real ground is never one colour
		float dry = smoothstep(0.35, 0.8, vnoise(uv * 0.045 + 3.0));
		ct.rgb *= mix(vec3(0.94, 1.03, 0.97), vec3(1.07, 1.01, 0.84), dry);
	}
	vec4 ca; vec3 na;
	planar(alt_alb, alt_nrm, uv / alt_scale, m, ca, na);
	ca.rgb *= alt_tint.rgb;
	vec2 puv = mat2(vec2(cos(path_rot), sin(path_rot)), vec2(-sin(path_rot), cos(path_rot))) * uv;
	vec4 cp = texture(path_alb, puv / path_scale);
	vec3 np = unpack_n(texture(path_nrm, puv / path_scale));
	np.xy = mat2(vec2(cos(path_rot), -sin(path_rot)), vec2(sin(path_rot), cos(path_rot))) * np.xy;
	cp.rgb *= path_tint.rgb;
	vec4 cs = texture(sand_alb, uv / sand_scale);
	vec3 ns = unpack_n(texture(sand_nrm, uv / sand_scale));
	cs.rgb *= sand_tint.rgb;

	// height-aware blends (luminance as a height proxy gives crisp, organic edges)
	float alt_w = COLOR.b;
	if (alt_border > 0.0) {
		// rug: hard edge with a woven border band
		float edge = smoothstep(0.45, 0.55, alt_w);
		float band = edge * (1.0 - smoothstep(0.55, 0.55 + alt_border, alt_w));
		ca.rgb = mix(ca.rgb, ca.rgb / max(alt_tint.rgb, vec3(0.05)) * border_tint.rgb, band);
		alt_w = edge;
	} else {
		float h = dot(ca.rgb, vec3(0.33));
		alt_w = smoothstep(0.35, 0.65, alt_w + (h - 0.4) * 0.6);
	}
	vec4 col = mix(ct, ca, alt_w);
	vec3 tn = normalize(mix(nt, na, alt_w));

	float ph = dot(cp.rgb, vec3(0.33));
	float path_w;
	if (path_border > 0.0) {
		// sewn runner: crisp edge with a stitched trim band
		path_w = smoothstep(0.40, 0.46, COLOR.r);
		float trim = path_w * (1.0 - smoothstep(0.46 + path_border, 0.50 + path_border, COLOR.r));
		float stitch = step(0.5, fract((wpos.x + wpos.z) * 3.0));
		cp.rgb = mix(cp.rgb, cp.rgb / max(path_tint.rgb, vec3(0.05)) * path_border_tint.rgb * mix(0.85, 1.05, stitch), trim);
	} else {
		float pr = COLOR.r;
		if (detail_b > 0.5) {
			// broken, organic edge: grass creeps in, stones spill out
			pr += (vnoise(uv * 2.2) - 0.5) * 0.42 + (vnoise(uv * 6.5 + 5.0) - 0.5) * 0.16;
		}
		path_w = smoothstep(0.35, 0.65, pr + (ph - 0.35) * 0.5);
	}
	col = mix(col, cp, path_w);
	tn = normalize(mix(tn, np, path_w));
	float puddle = 0.0;
	if (detail_b > 0.5) {
		// dirt packed along the path edge, a lighter worn track down the middle
		float edge = smoothstep(0.15, 0.55, COLOR.r) * (1.0 - smoothstep(0.55, 0.85, COLOR.r));
		float gn = vnoise(uv * 1.7 + 9.0);
		col.rgb = mix(col.rgb, col.rgb * 0.55 + grime_col.rgb * 0.45, edge * (0.55 + 0.4 * gn));
		float centre = smoothstep(0.75, 1.0, COLOR.r) * path_w;
		col.rgb *= 1.0 + centre * wear * 0.12;
		col.a = mix(col.a, col.a * 0.8, centre * wear);
		// hairline cracks and chips across the path surface (not on the sewn bedroom runner)
		if (path_border <= 0.0) {
			float rn = vnoise(uv * 1.9 + 41.0) + 0.5 * vnoise(uv * 4.1 + 3.0);
			float crack = 1.0 - smoothstep(0.0, 0.035, abs(rn - 0.75));
			crack *= smoothstep(0.35, 0.6, vnoise(uv * 0.6 + 21.0));
			float chip = smoothstep(0.8, 0.86, vnoise(uv * 7.0 + 11.0));
			col.rgb *= 1.0 - (crack * 0.35 + chip * 0.12) * path_w;
		}
		// rain puddles sitting in the dips of the path
		puddle = smoothstep(0.62, 0.68, vnoise(uv * 0.7 + 17.0)) * smoothstep(0.6, 0.9, COLOR.r) * puddle_amt;
	}

	float sg = COLOR.g;
	if (detail_b > 0.5) {
		// grass gives way to sand in tufts and fingers, not along a clean line
		sg += (vnoise(uv * 1.6 + 31.0) - 0.5) * 0.34 + (vnoise(uv * 5.0 + 7.0) - 0.5) * 0.14;
	}
	float sand_w = smoothstep(0.3, 0.7, sg + (0.5 - dot(col.rgb, vec3(0.33))) * 0.3);
	if (detail_b > 0.5) {
		// a darker, sparser fringe where the grass thins out over the sand
		float fringe = smoothstep(0.15, 0.5, sand_w) * (1.0 - smoothstep(0.5, 0.85, sand_w)) * (1.0 - path_w);
		col.rgb *= 1.0 - fringe * 0.16;
	}
	col = mix(col, cs, sand_w * (1.0 - path_w));
	tn = normalize(mix(tn, ns, sand_w * (1.0 - path_w)));

	// planar normal into world space (texture x -> world x, texture y -> world -z)
	vec3 nw = normalize(n + vec3(tn.x, 0.0, -tn.y) * nrm_strength);

	// cliffs: triplanar carved stone with strata
	float ny = n.y;
	if (detail_b > 0.5) {
		// ragged grass lip over the cliff edge: turf hangs over in some places, rock pokes up in others
		ny += (vnoise(uv * 2.6 + wpos.y) - 0.5) * 0.16;
	}
	float cliff = smoothstep(0.8, 0.53, ny) * (1.0 - path_w);
	if (alt_border > 0.0) {
		// bedroom: the rug drapes over gentle hills; bare floorboards only on the steep sides
		cliff *= 1.0 - alt_w * smoothstep(0.3, 0.5, ny);
	}
	if (cliff > 0.001) {
		vec3 bw = pow(abs(n), vec3(4.0));
		bw /= (bw.x + bw.y + bw.z);
		vec2 ux = wpos.zy / cliff_scale;
		vec2 uz = wpos.xy / cliff_scale;
		vec2 uy = wpos.xz / cliff_scale;
		vec4 cx = texture(cliff_alb, ux);
		vec4 cz = texture(cliff_alb, uz);
		vec4 cy = texture(cliff_alb, uy);
		vec3 tx = unpack_n(texture(cliff_nrm, ux));
		vec3 tz = unpack_n(texture(cliff_nrm, uz));
		vec3 ty = unpack_n(texture(cliff_nrm, uy));
		vec4 cc = cx * bw.x + cy * bw.y + cz * bw.z;
		float strata = 0.5 + 0.5 * sin(wpos.y * 4.2 + vnoise(wpos.xz * 0.5) * 2.0);
		cc.rgb *= mix(cliff_tint.rgb, cliff_tint2.rgb, strata);
		if (detail_b > 0.5) {
			// height-aware edge: the rock's own relief decides where turf or rug gives way, so the
			// change is crisp and organic instead of a soft see-through smear on gentle slopes
			float relief = dot(cc.rgb / max(mix(cliff_tint.rgb, cliff_tint2.rgb, strata), vec3(0.05)), vec3(0.33));
			cliff = smoothstep(0.4, 0.6, cliff + (relief - 0.45) * 0.45);
		}
		// whiteout triplanar normal
		vec3 nx_ = vec3(0.0, tx.y, tx.x) * sign(n.x);
		vec3 nz_ = vec3(tz.x, tz.y, 0.0) * sign(n.z);
		vec3 ny_ = vec3(ty.x, 0.0, -ty.y);
		vec3 nc = normalize(n + (nx_ * bw.x + ny_ * bw.y + nz_ * bw.z) * nrm_strength * 1.4);
		if (detail_b > 0.5) {
			// worn, lighter edges where the carved stone turns a corner
			float curv = clamp(length(fwidth(n)) * 6.0, 0.0, 1.0);
			cc.rgb *= 1.0 + curv * 0.22;
			// moss gathering on the up-facing ledges, grime streaks running down
			float up = smoothstep(0.4, 0.75, nc.y) * smoothstep(0.3, 0.6, vnoise(wpos.xz * 1.3 + wpos.y));
			cc.rgb = mix(cc.rgb, top_tint.rgb * vec3(0.55, 0.72, 0.42), up * moss_amt);
			float streak = smoothstep(0.55, 0.9, vnoise(vec2(wpos.x * 3.0 + wpos.z * 3.0, wpos.y * 0.4)));
			cc.rgb *= 1.0 - streak * 0.18;
		}
		if (detail_b > 0.5 && alt_border <= 0.0) {
			// sea-washed foot: dark wet stone with a band of weed and barnacle grime at the waterline
			float foot = smoothstep(water_y + 1.1, water_y + 0.1, wpos.y + (vnoise(wpos.xz * 2.0) - 0.5) * 0.3);
			float weed = foot * smoothstep(water_y - 0.2, water_y + 0.25, wpos.y) * smoothstep(0.35, 0.65, vnoise(wpos.xz * 3.0 + wpos.y * 2.0));
			cc.rgb *= mix(1.0, 0.6, foot);
			cc.rgb = mix(cc.rgb, vec3(0.16, 0.2, 0.08), weed * 0.6);
		}
		col = mix(col, cc, cliff);
		nw = normalize(mix(nw, nc, cliff));
		if (detail_b > 0.5 && alt_border <= 0.0) {
			// a band of dark soil and roots just under the turf, where the top meets the rock
			float lip = smoothstep(0.0, 0.35, cliff) * (1.0 - smoothstep(0.35, 0.8, cliff));
			col.rgb = mix(col.rgb, col.rgb * 0.45 + grime_col.rgb * 0.35, lip * 0.7);
		}
	}

	// wet line and shallows
	float wet = smoothstep(water_y + 0.35, water_y + 0.02, wpos.y);
	if (detail_b > 0.5) {
		// damp band above the wet line, ragged rather than a ruler-straight stripe
		float damp = smoothstep(water_y + 0.9, water_y + 0.2, wpos.y + (vnoise(uv * 1.5) - 0.5) * 0.25);
		wet = max(wet, damp * 0.45);
	}
	col.rgb *= mix(1.0, 0.62, wet);
	float rough = mix(col.a, 0.18, wet);
	if (detail_b > 0.5) {
		// the swash: a thin sheet of water running up the beach and back, glossy as it goes
		float run = water_y + 0.12 + 0.1 * (0.5 + 0.5 * sin(TIME * 0.9 + wpos.x * 0.35 + wpos.z * 0.2));
		float sheet = smoothstep(run + 0.04, run - 0.02, wpos.y) * smoothstep(water_y - 0.05, water_y + 0.05, wpos.y);
		rough = mix(rough, 0.04, sheet);
		col.rgb *= 1.0 - sheet * 0.12;
		// the tide line: a ragged ribbon of dried weed and shell grit at the high-water mark
		float tide = water_y + 0.45 + (vnoise(uv * 0.8) - 0.5) * 0.14;
		float wrack = smoothstep(0.06, 0.0, abs(wpos.y - tide)) * smoothstep(0.4, 0.7, vnoise(uv * 4.5)) * sand_w * (1.0 - cliff);
		col.rgb = mix(col.rgb, grime_col.rgb * 0.7, wrack * 0.55);
	}
	if (puddle > 0.001) {
		col.rgb = mix(col.rgb, col.rgb * 0.45 + dust.rgb * 0.08, puddle);
		rough = mix(rough, 0.05, puddle);
		nw = normalize(mix(nw, vec3(0.0, 1.0, 0.0), puddle));
	}

	float ao = mix(1.0, COLOR.a, ao_strength);
	if (detail_b > 0.5) {
		// grime settles in the corners and creases
		col.rgb = mix(col.rgb, col.rgb * grime_col.rgb * 1.6, (1.0 - smoothstep(0.45, 0.95, COLOR.a)) * 0.45);
	}
	ALBEDO = col.rgb * mix(0.55, 1.0, ao);
	ROUGHNESS = rough;
	SPECULAR = 0.4;
	AO = ao;
	AO_LIGHT_AFFECT = 0.35;
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
}

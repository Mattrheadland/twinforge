// Pumpkin Patch hand-built props (round 3 art pass): the hay bales and the
// scarecrow's burlap head in one vertex-coloured mesh.
// COLOR.rgb = linear albedo, COLOR.a = cavity. UV.x = material: 0 straw bale,
// 1 loose straw, 2 burlap. On bales UV.y = position along the bale (m) and
// UV2 = position across it (m), so strands run lengthwise and the twine bands
// sit at fixed spots; the cut ends get bristly stubble instead.
// Round 4 adds: 3 soil clod, 4 pumpkin (UV.x fraction = lobes / 100, UV2 =
// cos/sin round the gourd), 5 wood (stems, handles; UV2.y = metres along),
// 6 plain, 7 chipped red paint over rust, 8 plaid flannel, 9 denim. Warm
// lights (the scarecrow's lantern, the jack-o'-lanterns) are painted on every
// prop nearby from `lights`, so the hero reads lit on the web build too.
// Round 6: 10 = loose ground straw (pale gold, no soil dirt, little lantern
// tint); ghost pumpkins get broad soft lobes with no rib lines and a cool
// moonlit lift; bale strands are coarser so they survive the distance, with
// clumps and a twisted, lit twine.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/kit/kit_common.gdshaderinc"
uniform vec3 twine_col : source_color = vec3(0.42, 0.27, 0.16);
uniform float half_len = 0.9;
uniform vec4 lights[6];
uniform int light_count = 0;
uniform vec3 light_col : source_color = vec3(1.0, 0.62, 0.25);
uniform float light_gain = 1.6;
uniform vec3 moon_col : source_color = vec3(0.55, 0.6, 0.85);
varying vec3 wpos;
float pp_h(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float pp_n(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(pp_h(i), pp_h(i + vec3(1,0,0)), f.x), mix(pp_h(i + vec3(0,1,0)), pp_h(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(pp_h(i + vec3(0,0,1)), pp_h(i + vec3(1,0,1)), f.x), mix(pp_h(i + vec3(0,1,1)), pp_h(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float pp_aa(float q) { return 1.0 - smoothstep(0.18, 0.45, fwidth(q)); }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 alb = COLOR.rgb;
	float cav = COLOR.a;
	float id = floor(UV.x + 0.001);
	float rough = 0.9;
	float spec = 0.3;
	float ghost = 0.0;
	float nodirt = 0.0;
	float warm_k = 1.0;
	if (id < 0.5) {
		float lx = UV.y;
		vec2 c = UV2;
		float endf = smoothstep(half_len - 0.06, half_len - 0.01, abs(lx));
		// strands: stretched noise along the bale, two scales, faded by distance
		float sa = pp_n(vec3(lx * 1.2, c.x * 9.0, c.y * 9.0));
		float sb = pp_n(vec3(lx * 2.5, c.x * 24.0, c.y * 24.0));
		float sc = pp_n(vec3(lx * 0.6, c.x * 3.5, c.y * 3.5));
		float fa = pp_aa(c.x * 9.0 + c.y * 9.0);
		float fb = pp_aa(c.x * 24.0 + c.y * 24.0);
		float strand = mix(0.5, sa, fa) * 0.5 + mix(0.5, sb, fb) * 0.3 + sc * 0.2;
		// cut ends: short stubble pointing out of the bale
		float stub = pp_n(vec3(c.x * 30.0, c.y * 30.0, lx));
		strand = mix(strand, mix(0.5, stub, pp_aa(c.x * 30.0)), endf);
		alb *= 0.62 + 0.7 * strand;
		// a few darker gaps between straw bundles
		float gap = pp_n(vec3(lx * 0.8, c.x * 9.0, c.y * 9.0));
		alb *= 1.0 - 0.22 * smoothstep(0.6, 0.85, gap) * pp_aa(c.x * 9.0 + c.y * 9.0) * (1.0 - endf);
		alb = mix(alb, alb * vec3(0.85, 0.9, 0.7), smoothstep(0.6, 0.8, pp_n(wpos * 1.6)) * 0.5);
		// twine bands round the bale at +-0.45 m, a twist pattern along them
		float tb = 0.0;
		for (int k = 0; k < 2; k++) {
			float x0 = k == 0 ? -0.45 : 0.45;
			tb = max(tb, 1.0 - smoothstep(0.03, 0.042, abs(lx - x0)));
		}
		float twist = 0.7 + 0.3 * sin((c.x + c.y) * 60.0 + lx * 140.0) * pp_aa((c.x + c.y) * 60.0);
		alb = mix(alb, twine_col * twist * 1.25, tb);
		alb *= mix(0.45, 1.0, cav);
		rough = mix(0.95, 0.7, tb);
	} else if (id < 1.5) {
		// thin wisps: light them from the bale face they stick out of, both sides
		if (!FRONT_FACING) NORMAL = -NORMAL;
		alb *= mix(0.6, 1.0, cav);
		rough = 0.85;
	} else if (id > 2.5 && id < 3.5) {
		// soil clod: crumbly mottle, a cool moonlit crown
		alb *= 0.8 + 0.35 * pp_n(wpos * 18.0) * pp_aa(wpos.x * 18.0) + 0.1 * pp_n(wpos * 5.0);
		alb *= mix(0.5, 1.0, cav);
		rough = 0.97;
		spec = 0.2;
	} else if (id > 3.5 && id < 4.5) {
		// pumpkin: dark crevices between the lobes, a paler band down each
		// lobe, fine ribbing, waxy
		// round 5: lobes >= 50 marks a pale ghost pumpkin: soft, shallow
		// crevices with a cool green-grey tint instead of hard dark lines
		float nl = floor(fract(UV.x + 0.0001) * 100.0 + 0.5);
		float gh = step(40.0, nl);
		nl -= 50.0 * gh;
		float th = atan(UV2.y, UV2.x);
		float L = th * nl / 6.28318;
		float lobe = abs(cos(3.14159 * L));
		float crev = 1.0 - smoothstep(0.0, mix(0.32, 0.75, gh), lobe);
		crev = mix(crev, crev * crev, gh);
		float cmask = crev * smoothstep(0.03, 0.15, UV.y) * (1.0 - smoothstep(0.86, 0.97, UV.y));
		alb *= mix(1.0, mix(0.42, 0.84, gh), cmask);
		alb = mix(alb, alb * vec3(0.84, 0.94, 0.88), cmask * gh);
		alb *= 1.0 + mix(0.1, 0.06, gh) * smoothstep(0.75, 1.0, lobe);
		float rib = sin(L * 6.28318 * 4.0);
		alb *= 1.0 + 0.05 * rib * pp_aa(L * 4.0) * (1.0 - gh);
		ghost = gh;
		alb *= 0.94 + 0.12 * pp_n(wpos * 7.0);
		alb *= mix(0.55, 1.0, cav);
		rough = mix(0.42, 0.34, gh);
		spec = 0.55;
	} else if (id > 4.5 && id < 5.5) {
		// wood / woody stem: fibres along it
		float f = pp_n(vec3(UV2.x * 3.0, UV2.y * 26.0, 0.0));
		alb *= 0.8 + 0.35 * mix(0.5, f, pp_aa(UV2.y * 26.0));
		alb *= mix(0.5, 1.0, cav);
		rough = 0.88;
	} else if (id > 5.5 && id < 6.5) {
		alb *= mix(0.55, 1.0, cav);
		rough = 0.75;
	} else if (id > 6.5 && id < 7.5) {
		// painted sheet metal: red paint chipped away to rust at the edges and
		// in blotches, rust streaks running down
		float chip = smoothstep(0.55, 0.62, pp_n(wpos * 6.0) * 0.7 + pp_n(wpos * 17.0) * 0.3 + (1.0 - cav) * 0.35);
		float streak = smoothstep(0.6, 0.8, pp_n(vec3(wpos.x * 14.0, wpos.y * 1.5, wpos.z * 14.0)));
		vec3 rust = vec3(0.32, 0.13, 0.05) * (0.7 + 0.6 * pp_n(wpos * 23.0));
		alb = mix(alb, rust, clamp(chip + streak * 0.35, 0.0, 1.0));
		alb *= mix(0.55, 1.0, cav);
		rough = mix(0.5, 0.95, chip);
		spec = mix(0.5, 0.2, chip);
	} else if (id > 7.5 && id < 8.5) {
		// plaid flannel: red with dark crossing bands and a thin yellow line
		vec3 p = wpos * 5.0;
		float bx = smoothstep(0.35, 0.45, abs(fract(p.x + p.z) - 0.5));
		float by = smoothstep(0.35, 0.45, abs(fract(p.y) - 0.5));
		float aa = pp_aa(p.y);
		alb = mix(alb, alb * 0.35, (bx * 0.5 + by * 0.5) * aa);
		float ln = 1.0 - smoothstep(0.02, 0.05, abs(fract(p.y + 0.25) - 0.5));
		alb = mix(alb, vec3(0.7, 0.55, 0.15), ln * 0.6 * aa);
		alb *= mix(0.5, 1.0, cav);
		rough = 0.95;
		spec = 0.2;
	} else if (id > 8.5 && id < 9.5) {
		// denim: fine diagonal twill, faded on the high spots
		vec3 p = wpos * 60.0;
		float tw = sin(p.x + p.y + p.z) * 0.5 + 0.5;
		alb *= mix(1.0, 0.88 + 0.2 * tw, pp_aa(p.x + p.y));
		alb = mix(alb, alb * 1.35 + vec3(0.03), smoothstep(0.6, 0.8, pp_n(wpos * 4.0)) * cav * 0.6);
		alb *= mix(0.5, 1.0, cav);
		rough = 0.96;
		spec = 0.2;
	} else if (id > 9.5 && id < 10.5) {
		// loose ground straw: pale gold, a little lighter at the tip end, dry
		alb *= mix(0.75, 1.05, cav) * (0.9 + 0.2 * pp_n(wpos * 40.0));
		if (!FRONT_FACING) NORMAL = -NORMAL;
		rough = 0.8;
		spec = 0.35;
		nodirt = 1.0;
		warm_k = 0.35;
	} else {
		// burlap: a coarse even weave, darker in the folds
		vec3 p = wpos * 34.0;
		float aa = pp_aa(p.x + p.y + p.z);
		float wv = (sin(p.x + p.z) * sin(p.y * 1.0)) * 0.5 + 0.5;
		alb *= mix(1.0, 0.85 + 0.25 * wv, aa);
		alb *= 0.9 + 0.2 * pp_n(wpos * 6.0);
		alb *= mix(0.5, 1.0, cav);
		rough = 0.97;
	}
	float foot = 1.0 - smoothstep(-0.05, 0.4, wpos.y);
	float blot = smoothstep(0.55, 0.8, pp_n(wpos * 1.8 + 7.0));
	float dirt = clamp(foot * 0.85 + blot * 0.3 + (1.0 - cav) * 0.25, 0.0, 1.0) * grime * (1.0 - nodirt) * (1.0 - 0.6 * ghost);
	alb = mix(alb, alb * grime_col * 2.2, dirt * 0.75);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// cool moonlight catching whatever faces the sky (clods, pumpkin tops)
	alb = mix(alb, alb * 0.75 + moon_col * 0.05, smoothstep(0.75, 1.0, wn.y) * 0.35);
	vec3 lit = vec3(0.0);
	for (int i = 0; i < light_count; i++) {
		vec3 L = lights[i].xyz - wpos;
		float d = length(L);
		float a = clamp(1.0 - d / lights[i].w, 0.0, 1.0);
		lit += a * a * (0.25 + 0.75 * max(dot(wn, L / max(d, 0.001)), 0.0));
	}
	ALBEDO = stage_light(alb, wpos);
	// ghost pumpkins (no shadow of their own) get a faint cool sky lift on
	// their shaded side, so they read as soft pale gourds, not chalk caps
	EMISSION = alb * light_col * lit * light_gain * warm_k * (1.0 - 0.45 * ghost)
		+ alb * vec3(0.1, 0.11, 0.15) * ghost * (0.6 + 0.4 * wn.y);
	ROUGHNESS = clamp(rough + dirt * 0.08, 0.05, 1.0);
	SPECULAR = spec;
}

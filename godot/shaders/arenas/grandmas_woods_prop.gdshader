// Grandma's Woods hand-built framing props (round 3 art pass): the mossy log,
// the fern clumps and the patchwork quilts, all in one vertex-coloured mesh.
// COLOR.rgb = linear albedo baked per vertex (moss, dirt, gradients), COLOR.a =
// cavity (0 deep crevice .. 1 exposed). UV.x = material id (+ pattern / 10 for
// fabric), UV.y = a material parameter, UV2 = local surface coordinates.
// 0 bark, 1 cut wood end, 2 moss, 3 quilt fabric, 4 fern frond, 5 plain, 6 stone.
// Round 4: 7 cottage plaster, 8 timber (UV2 = across, along in metres), 9 the
// gill ring under a toadstool (UV2 = round 0..1, out-to-in 0..1). The cottage
// pieces (6 to 8) only take part of the stage falloff, so the focal point
// stays warm cream instead of sinking into the blue shade.
// Patterns fade out by screen-space derivative so nothing shimmers on a phone.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/kit/kit_common.gdshaderinc"
varying vec3 wpos;
float gw_h(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float gw_n(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(gw_h(i), gw_h(i + vec3(1,0,0)), f.x), mix(gw_h(i + vec3(0,1,0)), gw_h(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(gw_h(i + vec3(0,0,1)), gw_h(i + vec3(1,0,1)), f.x), mix(gw_h(i + vec3(0,1,1)), gw_h(i + vec3(1,1,1)), f.x), f.y), f.z);
}
// fade factor for a pattern whose coordinate is q: 1 when its period covers
// many pixels, 0 when it would alias
float gw_aa(float q) { return 1.0 - smoothstep(0.18, 0.45, fwidth(q)); }
// round 6: the quilts (id 3) sway in the breeze, pinned at the pegs and freest
// at the hem (UV.y = hang depth 0..1). The prop mesh sits at the origin, so
// VERTEX is world space here.
void vertex() {
	if (UV.x > 2.999 && UV.x < 3.999) {
		float h = UV.y;
		float s = sin(TIME * 1.5 + VERTEX.x * 1.3) * 0.6 + sin(TIME * 2.7 + VERTEX.x * 3.4 - h * 2.2) * 0.4;
		vec3 wdir = vec3(-0.146, 0.0, 0.989);
		float k = pow(h, 1.4);
		VERTEX += wdir * s * 0.07 * k;
		VERTEX.y += 0.015 * s * k * h;
		NORMAL = normalize(NORMAL - wdir * 0.12 * k * cos(TIME * 2.7 + VERTEX.x * 3.4 - h * 2.2));
	}
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 alb = COLOR.rgb;
	float cav = COLOR.a;
	float id = floor(UV.x + 0.001);
	float sub = fract(UV.x + 0.001) * 10.0;
	vec2 q = UV2;
	float rough = 0.85;
	float spec = 0.35;
	float back = 0.0;
	float m = gw_n(wpos * 3.1) * 0.6 + gw_n(wpos * 8.3) * 0.4;
	if (id < 0.5) {
		// bark: long fibres in the ridges, lichen speckle, deep dark crevices
		// q = round-the-trunk position on a circle (periodic, no seam), UV.y = metres along
		float fib = gw_n(vec3(q.x, q.y, UV.y * 1.6));
		alb *= 0.84 + 0.26 * fib * gw_aa(q.x + q.y);
		alb *= 0.9 + 0.2 * m;
		alb *= mix(0.42, 1.0, smoothstep(0.0, 0.85, cav));
		// worn pale ridge tops catch the light
		alb *= 1.0 + 0.18 * smoothstep(0.75, 1.0, cav);
		rough = 0.95;
	} else if (id < 1.5) {
		// cut end: pale sapwood, growth rings, darker heart, two radial checks
		float r = q.x;
		float a = q.y;
		float wob = gw_n(vec3(cos(a) * 3.0, sin(a) * 3.0, 0.0)) * 0.06;
		float rq = (r + wob) * 13.0;
		float ring = smoothstep(0.55, 1.0, abs(sin(rq * 3.14159))) * gw_aa(rq);
		alb *= 1.0 - 0.34 * ring;
		alb = mix(alb, alb * vec3(0.72, 0.56, 0.44), smoothstep(0.45, 0.0, r) * 0.6);
		float chk = 0.0;
		for (int k = 0; k < 2; k++) {
			float ca = float(k) * 2.6 + 0.7;
			float da = abs(mod(a - ca + 3.14159, 6.28318) - 3.14159);
			chk = max(chk, (1.0 - smoothstep(0.0, 0.05 * (1.0 - r * 0.6), da)) * smoothstep(0.15, 0.4, r));
		}
		alb *= 1.0 - 0.65 * chk;
		alb *= 0.9 + 0.15 * m;
		alb *= mix(0.55, 1.0, cav);
		rough = 0.9;
	} else if (id < 2.5) {
		// moss: soft fuzzy mottle, lighter tips
		float f = gw_n(wpos * 14.0) * 0.5 + gw_n(wpos * 5.0) * 0.5;
		alb *= 0.78 + 0.45 * f;
		alb *= mix(0.55, 1.0, cav);
		rough = 1.0;
		spec = 0.2;
		back = 0.35;
	} else if (id < 3.5) {
		// quilt fabric (round 6): q = distance to the nearest vertical and
		// horizontal patch edge in metres, so prints keep one scale on every
		// patch size and sit mirrored about the patch centre. Seams pull in
		// dark, a dashed running stitch sits just inside each seam.
		float pat = floor(sub + 0.05);
		float lum = dot(alb, vec3(0.3, 0.55, 0.15));
		vec3 cream = vec3(0.86, 0.78, 0.6);
		vec3 lite_c = mix(alb, cream, 0.68);
		vec3 acc = lum > 0.45 ? vec3(0.6, 0.2, 0.17) : lite_c;
		float d = min(q.x, q.y);
		float along = q.x < q.y ? q.y : q.x;
		if (pat > 0.5 && pat < 1.5) {
			// gingham: crossing translucent bands, darkest where they cross
			vec2 g = q / 0.085;
			float aa = gw_aa(g.x) * gw_aa(g.y);
			float bx = smoothstep(0.4, 0.6, abs(fract(g.x) - 0.5) * 2.0);
			float by = smoothstep(0.4, 0.6, abs(fract(g.y) - 0.5) * 2.0);
			vec3 ground = lum > 0.45 ? vec3(0.88, 0.82, 0.68) : cream;
			vec3 band = lum > 0.45 ? vec3(0.62, 0.24, 0.2) : alb;
			float t = (bx + by) * 0.5;
			vec3 gg = mix(ground, band, t * 0.85);
			alb = mix(mix(alb, lite_c, 0.35), gg, aa);
		} else if (pat > 1.5 && pat < 2.5) {
			vec2 g = q / 0.07 + vec2(0.5 * step(1.0, mod(floor(q.y / 0.07), 2.0)), 0.0);
			float dd = length(fract(g) - 0.5);
			alb = mix(alb, acc, (1.0 - smoothstep(0.15, 0.22, dd)) * gw_aa(g.x));
		} else if (pat > 2.5 && pat < 3.5) {
			// ditsy floral: little five-petal flowers, jittered per cell
			vec2 cell = floor(q / 0.1);
			vec2 g = fract(q / 0.1) - 0.5 + (vec2(gw_h(vec3(cell, 1.0)), gw_h(vec3(cell, 2.0))) - 0.5) * 0.3;
			float rot = gw_h(vec3(cell, 3.0)) * 6.28;
			float fl = 0.0;
			for (int k = 0; k < 5; k++) {
				float a = float(k) * 1.2566 + rot;
				fl = max(fl, 1.0 - smoothstep(0.07, 0.11, length(g - vec2(cos(a), sin(a)) * 0.13)));
			}
			float ctr = 1.0 - smoothstep(0.05, 0.08, length(g));
			float aa = gw_aa(q.x / 0.1);
			alb = mix(alb, lite_c, fl * aa);
			alb = mix(alb, vec3(0.85, 0.55, 0.12), ctr * aa);
		} else if (pat > 3.5 && pat < 4.5) {
			// ticking stripes: a wide and a hairline pale stripe
			float g = q.x / 0.06;
			float sx = abs(fract(g) - 0.5) * 2.0;
			alb = mix(alb, lite_c, (smoothstep(0.7, 0.8, sx) * 0.9 + (1.0 - smoothstep(0.06, 0.12, sx)) * 0.5) * gw_aa(g));
		} else if (pat > 4.5 && pat < 5.5) {
			// rose print on a light ground: rose blooms with a darker swirl,
			// sage leaves beside them
			vec2 cell = floor(q / 0.14);
			vec2 g = fract(q / 0.14) - 0.5 + (vec2(gw_h(vec3(cell, 4.0)), gw_h(vec3(cell, 5.0))) - 0.5) * 0.25;
			float aa = gw_aa(q.x / 0.14);
			float rr = length(g);
			vec3 rose = gw_h(vec3(cell, 6.0)) > 0.5 ? vec3(0.62, 0.2, 0.2) : vec3(0.7, 0.32, 0.38);
			float bloom = 1.0 - smoothstep(0.15, 0.19, rr);
			float swirl = smoothstep(0.55, 0.9, abs(sin(rr * 40.0 + atan(g.y, g.x) * 1.0)));
			float leaf = 1.0 - smoothstep(0.05, 0.08, length((g - vec2(0.2, -0.15)) * vec2(1.0, 2.2)));
			leaf = max(leaf, 1.0 - smoothstep(0.05, 0.08, length((g - vec2(-0.2, 0.17)) * vec2(2.2, 1.0))));
			alb = mix(alb, vec3(0.3, 0.42, 0.22), leaf * aa);
			alb = mix(alb, mix(rose, rose * 0.6, swirl), bloom * aa);
		} else if (pat > 8.5) {
			// rolled binding: a soft highlight down its middle
			alb *= 0.88 + 0.2 * smoothstep(0.004, 0.02, d);
		} else {
			// plain cotton: faint slub and weave
			alb *= 0.95 + 0.08 * gw_n(vec3(wpos.x * 40.0, wpos.y * 9.0, wpos.z * 40.0)) * gw_aa(wpos.x * 40.0);
		}
		// running stitch: kept as a soft line where it gets small, never cut
		float sw = max(fwidth(d), 0.004);
		float line = (1.0 - smoothstep(0.0, sw * 1.2, abs(d - 0.028))) * clamp(0.01 / sw, 0.15, 1.0);
		float dash = mix(0.6, step(0.45, fract(along / 0.045)), gw_aa(along / 0.045));
		vec3 thread = lum > 0.5 ? vec3(0.42, 0.3, 0.22) : vec3(0.95, 0.9, 0.78);
		if (pat < 8.5) alb = mix(alb, thread, line * dash * 0.6);
		// the seam pulls in: a dark crease that still reads at a distance
		float sd = max(fwidth(d), 0.002);
		alb *= mix(0.68, 1.0, smoothstep(0.0, max(0.016, sd * 1.3), d));
		// washed cotton: a touch faded and warm
		float l2 = dot(alb, vec3(0.3, 0.55, 0.15));
		alb = mix(vec3(l2), alb, 0.62) * vec3(1.16, 1.12, 1.04);
		alb *= 0.94 + 0.08 * gw_n(wpos * 6.0);
		// fold shadow from the drape (COLOR.a), deeper toward the hem
		alb *= mix(0.5, 1.0, cav);
		if (!FRONT_FACING) alb *= 0.74;
		rough = 0.97;
		spec = 0.15;
		back = 0.55;
		float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		alb += alb * fr * 0.25;
	} else if (id < 4.5) {
		// fern frond: q.x across the leaflet (-1..1), q.y along it (0..1)
		float vein = exp(-q.x * q.x * 40.0);
		alb = mix(alb, alb * vec3(1.25, 1.3, 0.95), vein * 0.6);
		alb *= 0.85 + 0.15 * (1.0 - abs(q.x));
		alb *= mix(0.55, 1.0, cav);
		if (!FRONT_FACING) alb *= vec3(0.75, 0.85, 0.7);
		rough = 0.62;
		spec = 0.4;
		back = 0.9;
	} else if (id < 5.5) {
		alb *= mix(0.5, 1.0, cav);
	} else if (id < 6.5) {
		// fieldstone: broad mottling and a few pits, calm at a distance
		alb *= 0.82 + 0.3 * m;
		alb *= 1.0 - 0.25 * smoothstep(0.62, 0.7, gw_n(wpos * 11.0)) * gw_aa(wpos.x * 11.0);
		alb *= mix(0.55, 1.0, cav);
		rough = 0.92;
	} else if (id < 7.5) {
		// lime plaster: soft trowelled patches, faint rain streaks, a few
		// hairline cracks, warmer than the shade it stands in
		float pt = gw_n(wpos * 1.3) * 0.6 + gw_n(wpos * 4.1) * 0.4;
		alb *= 0.9 + 0.16 * pt;
		float streak = gw_n(vec3(wpos.x * 9.0, wpos.y * 0.7, wpos.z * 9.0));
		alb *= 1.0 - 0.1 * smoothstep(0.55, 0.85, streak) * gw_aa(wpos.x * 9.0 + wpos.z * 9.0);
		float ck = abs(gw_n(wpos * 2.6 + 3.0) - 0.5);
		alb *= 1.0 - 0.3 * (1.0 - smoothstep(0.0, 0.012, ck)) * smoothstep(0.6, 0.75, gw_n(wpos * 0.9)) * gw_aa(wpos.x * 30.0);
		alb *= mix(0.6, 1.0, cav);
		rough = 0.95;
		spec = 0.25;
	} else if (id < 8.5) {
		// timber: fibres along the beam, darker knots, pale worn arrises
		float g = gw_n(vec3(q.x * 26.0, q.y * 1.6, wpos.y * 0.3));
		alb *= 0.78 + 0.36 * mix(0.5, g, gw_aa(q.x * 26.0));
		alb *= 1.0 - 0.3 * smoothstep(0.72, 0.8, gw_n(vec3(q.x * 4.0, q.y * 3.0, 1.7)));
		alb *= 0.9 + 0.2 * m;
		alb *= mix(0.55, 1.0, cav);
		rough = 0.82;
	} else {
		// gills: fine radial blades, shadowed deeper in toward the stem
		float gl = abs(fract(q.x * 54.0) - 0.5) * 2.0;
		alb *= 1.0 - 0.35 * (1.0 - smoothstep(0.2, 0.6, gl)) * gw_aa(q.x * 54.0);
		alb *= mix(1.0, 0.55, q.y);
		rough = 0.9;
		spec = 0.15;
		back = 0.3;
	}
	// wear from the theme: dirt soaked up from the soil, darkest at the foot
	float foot = 1.0 - smoothstep(-0.05, 0.38, wpos.y);
	float blot = smoothstep(0.5, 0.8, gw_n(wpos * 1.7 + 4.0));
	float dirt = clamp(foot * 0.85 + blot * 0.25 * (1.0 - cav) + (1.0 - cav) * 0.25, 0.0, 1.0) * grime * (id > 2.5 && id < 3.5 ? 0.25 : 1.0);
	alb = mix(alb, alb * grime_col * 2.0, dirt * 0.8);
	rough = clamp(rough + dirt * 0.1, 0.05, 1.0);
	float focal = id > 5.5 && id < 8.5 ? 0.6 : (id > 2.5 && id < 3.5 ? 0.4 : 0.0);
	ALBEDO = mix(stage_light(alb, wpos), alb, focal);
	// sunlit meadow bouncing warm light back onto the plaster in the shade
	if (id > 6.5 && id < 7.5) EMISSION = alb * vec3(0.34, 0.27, 0.15);
	ROUGHNESS = rough;
	SPECULAR = spec;
	BACKLIGHT = alb * back;
}

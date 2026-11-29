// Star Bridge deck: an inlaid star-glass floor floating over open space.
// Round 8 (review: "still a plain glossy tile sheet; the grid lines are the
// brightest lines in the lane"): the rectangular tile grid is gone. The deck
// is now a crafted, elliptical rosette that follows the rim:
// - a small etched compass-star medallion at the centre, then five rings of
//   inset star-glass panels, staggered like masonry, held in a dark bevelled
//   metal lattice with little gold studs where the rings meet the spokes;
// - each panel is sunk a few cm into the lattice (a soft bevel catches the
//   light), has its own tint, gloss and a tiny tilt, so reflections vary panel
//   by panel instead of one mirror sheet;
// - inside the glass: two parallax star layers and a slow nebula swirl far
//   below, and on some panels a faint etched constellation;
// - a thin glowing inlay runs down the middle of each lattice strip, with a
//   gentle ripple travelling outward; it fades almost out round the fighters
//   and stays dim near the camera, so the fighters are the brightest thing.
// Kept from earlier rounds: fresnel sky and castle-glow reflection, mirrored
// lantern streaks (now softer and broken up per panel), the calm cool zone and
// the dark band behind the lane, the gold glow at the rim, lamp pools.
shader_type spatial;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 glass : source_color = vec3(0.05, 0.06, 0.16);
uniform vec3 frost : source_color = vec3(0.16, 0.17, 0.34);
uniform vec3 seam_col : source_color = vec3(0.45, 0.85, 1.0);
uniform vec3 seam_col2 : source_color = vec3(0.75, 0.5, 1.0);
uniform vec3 metal_col : source_color = vec3(0.06, 0.06, 0.11);
uniform vec3 stud_col : source_color = vec3(0.72, 0.52, 0.22);
uniform vec3 neb_a : source_color = vec3(0.7, 0.25, 0.85);
uniform vec3 neb_b : source_color = vec3(0.15, 0.5, 0.95);
uniform vec3 sky_col : source_color = vec3(0.36, 0.28, 0.7);
uniform vec3 castle_col : source_color = vec3(1.0, 0.74, 0.42);
uniform vec3 haze_col : source_color = vec3(0.34, 0.37, 0.62);
uniform float haze_em = 0.15;
uniform float seam_gain = 1.0;
uniform float band_dark = 0.6;
uniform vec3 lant[10];
uniform int lant_n = 0;
uniform vec3 edge_gold : source_color = vec3(1.0, 0.72, 0.3);
uniform vec2 deck = vec2(10.25, 4.3);
uniform vec2 deck_c = vec2(0.0, -0.6);
uniform vec4 glow_pts[12];
uniform int glow_count = 0;
uniform float glow_energy = 1.2;
uniform vec3 glow_col : source_color = vec3(1.0, 0.75, 0.35);
varying vec3 wpos;
const float R0 = 0.16;     // medallion radius (deck units)
const float RW = 0.165;    // ring width (deck units)
const float FHW = 0.034;   // half width of a lattice strip (m)
const float BEV = 0.07;    // width of the panel bevel (m)
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
// One layer of stars on a plane `depth` below the deck, seen along d.
float star_layer(vec2 at, vec3 d, float depth, float cell, float thr, float rad, float seed) {
	vec2 p = (at + d.xz * (depth / max(-d.y, 0.03))) / cell;
	vec2 ci = floor(p);
	float h = hash(ci + seed);
	vec2 o = fract(p) - 0.5 - (vec2(hash(ci + seed + 2.0), hash(ci + seed + 5.0)) - 0.5) * 0.55;
	float px = fwidth(p.x) + fwidth(p.y);
	float r = max(rad, px * 0.6);
	float tw = 0.65 + 0.35 * sin(TIME * (1.0 + h * 3.0) + h * 60.0);
	return step(thr, h) * smoothstep(r, r * 0.2, length(o)) * min(1.0, (rad * rad) / (r * r)) * tw * (1.0 - smoothstep(0.35, 0.7, px));
}
// iq's star distance: n points, m sets how slender they are
float sd_star(vec2 p, float r, float n, float m) {
	float an = 3.141593 / n;
	float en = 3.141593 / m;
	vec2 acs = vec2(cos(an), sin(an));
	vec2 ecs = vec2(cos(en), sin(en));
	float bn = mod(atan(p.x, p.y), 2.0 * an) - an;
	p = length(p) * vec2(cos(bn), abs(sin(bn)));
	p -= r * acs;
	p += ecs * clamp(-dot(p, ecs), 0.0, r * acs.y / ecs.y);
	return length(p) * sign(p.x);
}
// distance from p to segment ab, in a space scaled by s
float seg(vec2 p, vec2 a, vec2 b, vec2 s) {
	vec2 pa = (p - a) * s; vec2 ba = (b - a) * s;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
	return length(pa - ba * h);
}
void fragment() {
	vec3 v = normalize(wpos - CAMERA_POSITION_WORLD);
	float dn = max(-v.y, 0.03);
	float fw = max(fwidth(wpos.x), fwidth(wpos.z)) * 0.7 + 0.0005;
	// ---- rosette layout in elliptical polar coordinates ----
	vec2 q = (wpos.xz - deck_c) / deck;
	float r = max(length(q), 1e-4);
	float ang = atan(q.y, q.x);
	vec2 dr = vec2(q.x / deck.x, q.y / deck.y) / r;                 // d r / d world
	vec2 da = vec2(-q.y / deck.x, q.x / deck.y) / (r * r);          // d ang / d world
	float gr = length(dr);
	float ga = length(da);
	float rc = (r - R0) / RW;
	float ring = floor(rc);
	float fr = fract(rc);
	float med = step(rc, 0.0);
	float N = 12.0 + 6.0 * clamp(ring, 0.0, 4.0);
	float sc = ang / 6.2831853 * N + 0.31 + 0.43 * ring;
	float cell = floor(sc);
	float fs = fract(sc);
	float er = min(fr, 1.0 - fr) * RW / gr;
	float es = min(fs, 1.0 - fs) * (6.2831853 / N) / ga;
	er = mix(er, (R0 - r) / gr, med);
	es = mix(es, 1e3, med);
	float e = min(er, es);
	float pid = mod(cell, N);
	float id = mix(hash(vec2(ring, pid) + 0.37), 0.5, med);
	float id2 = mix(hash(vec2(ring + 7.0, pid)), 0.4, med);
	float id3 = mix(hash(vec2(ring + 3.0, pid + 11.0)), 0.5, med);
	// gradient direction of e (away from the nearest edge, into the panel)
	vec2 edir = (er < es) ? normalize(dr) * (fr < 0.5 ? 1.0 : -1.0) : normalize(da) * (fs < 0.5 ? 1.0 : -1.0);
	edir = mix(edir, -normalize(dr), med);
	// ---- lattice, bevel, studs ----
	float frame = 1.0 - smoothstep(FHW - fw * 0.6, FHW + fw * 0.6, e);
	float bev = (1.0 - smoothstep(FHW + BEV * 0.6, FHW + BEV, e)) * (1.0 - frame);
	float corner = length(vec2(min(er, 0.2), min(es, 0.2)));
	float stud = (1.0 - smoothstep(0.052 - fw * 0.6, 0.052 + fw * 0.6, corner)) * (1.0 - med);
	// the calm zone: the lane the fighters stand in and the deck behind them
	float lane = 1.0 - smoothstep(1.1, 2.7, abs(wpos.z - 0.15));
	float back = 1.0 - smoothstep(-1.2, 0.8, wpos.z);
	float calm = clamp(max(lane, back * 0.85), 0.0, 1.0) * (1.0 - smoothstep(6.0, 9.8, abs(wpos.x)));
	// quiet: an oval round both fighters and the deck behind, where the inlay
	// light nearly goes out
	float near_l = 1.0 - smoothstep(1.3, 3.2, abs(wpos.z - 0.15));
	float near_b = (1.0 - smoothstep(-2.6, -0.4, wpos.z)) * 0.8;
	float quiet = clamp(max(near_l, near_b), 0.0, 1.0) * (1.0 - smoothstep(5.0, 8.6, abs(wpos.x)));
	// toward the camera the inlay dims too, so the front lip is not a neon grid
	float front = smoothstep(1.8, 4.0, wpos.z);
	// the dark band: deck just behind the lane, fading out to the sides
	float band = smoothstep(-0.6, -1.7, wpos.z) * (1.0 - smoothstep(-3.6, -4.6, wpos.z) * 0.4) * (1.0 - smoothstep(6.5, 9.8, abs(wpos.x))) * band_dark;
	// ---- surface normal: sunk panels, rounded lattice, a tiny tilt per panel ----
	float ein = clamp((e - FHW) / BEV, 0.0, 1.0);
	float bslope = bev * (1.0 - ein) * 0.75;
	float fslope = frame * clamp((FHW - e) / FHW, 0.0, 1.0) * 0.55;
	vec2 tilt = edir * (bslope - fslope);
	tilt += (vec2(id2, id3) - 0.5) * 0.035 * (1.0 - frame);
	vec3 nw = normalize(vec3(tilt.x, 1.0, tilt.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	// ---- space below, refracted a little differently through each panel ----
	vec3 d = normalize(v + vec3((id2 - 0.5) * 0.03 + tilt.x * 0.08, 0.0, (id3 - 0.5) * 0.03 + tilt.y * 0.08));
	float s1 = star_layer(wpos.xz, d, 1.6, 0.55, 0.9, 0.07, 11.0);
	float s2 = star_layer(wpos.xz, d, 6.0, 0.8, 0.8, 0.05, 37.0);
	// a slow nebula swirl on a plane far below the deck
	vec2 np = wpos.xz + d.xz * (4.0 / dn) - deck_c;
	float nr = length(np / vec2(1.0, 0.6));
	float sw = nr * 0.18 - TIME * 0.025;
	np = mat2(vec2(cos(sw), sin(sw)), vec2(-sin(sw), cos(sw))) * np;
	float n1 = texture(noise_tex, np * 0.045 + 0.2).r;
	float n2 = texture(noise_tex, np * 0.11 + 0.6).r;
	float n3 = texture(noise_tex, np * 0.3 + vec2(0.3, 0.9)).r;
	vec3 neb = mix(neb_a, neb_b, smoothstep(0.3, 0.7, n2)) * smoothstep(0.38, 0.8, n1 + (n3 - 0.5) * 0.25) * 0.55;
	vec3 space = neb + vec3(0.9, 0.95, 1.0) * (s1 * 2.2 + s2 * 1.4) + vec3(1.0, 0.85, 0.7) * s1 * step(0.8, id) * 0.6;
	// ---- a faint etched constellation on some panels ----
	vec2 pl = vec2(fs, fr);
	vec2 sz = vec2((6.2831853 / N) / ga, RW / gr);
	vec2 p0 = vec2(hash(vec2(id, 1.0)), hash(vec2(id, 2.0))) * 0.5 + 0.25;
	vec2 p1 = vec2(hash(vec2(id, 3.0)), hash(vec2(id, 4.0))) * 0.5 + 0.25;
	vec2 p2 = vec2(hash(vec2(id, 5.0)), hash(vec2(id, 6.0))) * 0.5 + 0.25;
	vec2 p3 = vec2(hash(vec2(id, 7.0)), hash(vec2(id, 8.0))) * 0.5 + 0.25;
	float dl = min(min(seg(pl, p0, p1, sz), seg(pl, p1, p2, sz)), seg(pl, p2, p3, sz));
	float lw = 0.006;
	float etch = (1.0 - smoothstep(lw, lw + fw, dl)) * min(1.0, lw * 2.0 / fw);
	float dots = 0.0;
	dots = max(dots, 1.0 - smoothstep(0.018, 0.018 + fw, length((pl - p0) * sz)));
	dots = max(dots, 1.0 - smoothstep(0.024, 0.024 + fw, length((pl - p1) * sz)));
	dots = max(dots, 1.0 - smoothstep(0.016, 0.016 + fw, length((pl - p2) * sz)));
	dots = max(dots, 1.0 - smoothstep(0.02, 0.02 + fw, length((pl - p3) * sz)));
	float has_c = step(0.58, id3) * (1.0 - med) * (1.0 - smoothstep(0.03, 0.08, fw));
	etch = max(etch * 0.6, dots) * has_c * (1.0 - bev) * (1.0 - frame);
	// the medallion: an etched eight-point compass star and two fine rings
	vec2 m = q / R0;
	float mr = length(m);
	float mfw = fwidth(mr) + 1e-4;
	float st1 = sd_star(m, 0.86, 4.0, 2.6);
	float st2 = sd_star(mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * m, 0.52, 4.0, 2.4);
	float mline = 1.0 - smoothstep(mfw * 0.6, mfw * 1.6, abs(st1));
	mline = max(mline, (1.0 - smoothstep(mfw * 0.6, mfw * 1.6, abs(st2))) * step(0.0, st1));
	mline = max(mline, 1.0 - smoothstep(mfw * 0.5, mfw * 1.5, abs(mr - 0.2)));
	mline = max(mline, 1.0 - smoothstep(mfw * 0.5, mfw * 1.5, abs(mr - 0.93)));
	mline *= med;
	// ---- glass reflection ----
	float fres = pow(1.0 - dn, 5.0);
	float ry = dn;
	vec3 skyr = mix(sky_col * 1.3, sky_col * 0.25, smoothstep(0.05, 0.45, ry));
	float caz = atan(-wpos.x, 48.0 + wpos.z);
	float az = atan(v.x, -v.z) + tilt.x * 0.6;
	float cs = exp(-pow((az - caz) * 6.0, 2.0)) * (1.0 - smoothstep(0.12, 0.4, ry));
	vec3 refl = skyr * mix(0.75, 1.15, id2) + castle_col * cs * 0.7;
	// rail lanterns mirrored in the glass: soft streaks, sharper on glossy
	// panels, broken at the lattice
	float lr = 0.0;
	float lsharp = mix(900.0, 300.0, id2);
	for (int i = 0; i < lant_n; i++) {
		vec3 tn = normalize(vec3(lant[i].x, -lant[i].y, lant[i].z) - wpos);
		float hx = atan(tn.x, -tn.z) - az;
		float vy = tn.y - v.y;
		lr += exp(-hx * hx * lsharp) * exp(-vy * vy * 60.0);
	}
	lr *= (1.0 - frame) * mix(0.55, 1.0, id3);
	// smudges on the walked glass
	float smudge = smoothstep(0.5, 0.82, texture(noise_tex, wpos.xz * 0.27 + 0.4).r) * (0.45 + 0.55 * lane);
	// ---- the inlay: a thin glowing line down the middle of each strip ----
	float iw = 0.007;
	float inl = (1.0 - smoothstep(iw, iw + fw, e)) * min(1.0, iw * 2.5 / fw);
	// a gentle ripple running outward ring by ring, plus a slow drift
	float ph = fract(r * 1.4 - TIME * 0.11);
	float ripple = smoothstep(0.0, 0.08, ph) * (1.0 - smoothstep(0.08, 0.45, ph));
	float drift = 0.75 + 0.25 * sin(ang * 3.0 + TIME * 0.4 + r * 4.0);
	vec3 icol = mix(seam_col, seam_col2, 0.5 + 0.5 * sin(ang * 2.0 + r * 3.0 - TIME * 0.15));
	float ik = (0.32 * drift + 0.9 * ripple) * mix(1.0, 0.07, quiet) * mix(1.0, 0.35, front) * mix(1.0, 0.5, calm) * seam_gain;
	// a faint halo of that light on the bevel
	float ihalo = bev * (1.0 - ein) * 0.25;
	// ---- compose ----
	vec3 pan = glass * mix(vec3(0.85, 0.9, 1.2), vec3(1.15, 0.95, 1.05), id);
	pan = mix(pan, frost, 0.08 * id2 + smudge * 0.3);
	pan = mix(pan, haze_col * 0.6, calm * 0.45);
	pan = mix(pan, glass * 0.5, band);
	pan += vec3(0.35, 0.38, 0.55) * etch * 0.25;
	vec3 alb = mix(pan, metal_col, frame);
	alb = mix(alb, stud_col, stud);
	alb = mix(alb, mix(pan, vec3(0.4, 0.34, 0.25), 0.4), mline * 0.6);
	float glass_k = (1.0 - frame) * (1.0 - stud);
	vec3 em = space * (1.0 - fres * 0.6) * mix(1.0, 0.42, calm) * (1.0 - smudge * 0.35) * (1.0 - bev * 0.5) * glass_k;
	em += haze_col * calm * haze_em * (1.0 - band) * glass_k;
	em *= 1.0 - band * 0.45;
	em += refl * fres * mix(1.15, 1.35, id3) * (1.0 - frame * 0.5);
	em += castle_col * lr * 0.6 * mix(1.0, 0.5, calm) * (1.0 - smudge * 0.4);
	em += icol * (inl * ik * 1.6 + ihalo * ik) * (1.0 - band * 0.5);
	em += vec3(0.7, 0.8, 1.0) * etch * 0.16 * mix(1.0, 0.45, quiet);
	em += vec3(1.0, 0.82, 0.5) * mline * 0.1;
	em += stud_col * stud * 0.12;
	float rim = length((wpos.xz - deck_c) / deck);
	em += edge_gold * smoothstep(0.84, 1.0, rim) * 0.3;
	vec3 glow = vec3(0.0);
	for (int i = 0; i < glow_count; i++) {
		vec4 gp = glow_pts[i];
		float dd = distance(wpos + vec3(0.0, 0.0, 12.0), gp.xyz);
		float a = clamp(1.0 - dd / gp.w, 0.0, 1.0);
		glow += vec3(a * a);
	}
	ALBEDO = alb;
	METALLIC = max(frame * 0.6, stud * 0.9);
	float rgh = mix(mix(0.05, 0.22, id2), 0.42, max(smudge, lane * 0.2));
	rgh = mix(rgh, 0.35, frame);
	ROUGHNESS = mix(rgh, 0.25, stud);
	SPECULAR = 0.55;
	EMISSION = em + glow_col * glow * glow_energy * 0.35;
}

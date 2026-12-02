// The rip (v5 shots 18-31): a jagged tear in the air like cracked glass, and through it the
// Gloom: no colour at all, dead grey stars, upside-down black mountains hanging from the sky,
// far off one red forge glow, and Czernobog's eyes. The only colour is that glow and the
// eyes. Drawn on one quad (rip space -1..1 plus a margin for the fracture lines); the layers
// behind the tear sit at real depths, so the view moves with the camera (a push reads deep).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_opaque;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float open = 1.0;          // 0 a hairline .. 1 torn wide
uniform float zip = 0.0;           // 0 open .. 1 zipped shut (closing from the right to the left)
uniform float scar = 0.0;          // what's left after the zip: a dark seam (fades with scar -> 0)
uniform float cracks = 1.0;        // the fracture lines round it
uniform float eyes_open = 0.0;     // Czernobog's eyes: 0 shut .. 1 open
uniform vec2 eyes_look = vec2(0.0);// where they look (rip units)
uniform float eye_glow = 1.0;
uniform float forge_glow = 1.0;
uniform float flash = 0.0;         // lightning inside the Gloom
uniform float margin = 1.6;        // the quad's half size, in rip units (the tear is ~1 across)
uniform vec2 aspect = vec2(1.0, 0.72);
varying vec3 wpos;
varying vec3 lpos;

float hsh(float x) { return fract(sin(x * 127.1) * 43758.5453); }
float hsh2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

// the tear's outline: a radius per angle with sharp glassy spikes (piecewise linear)
float edge_r(float a) {
	// a ragged hole in glass: uneven shards (no two alike), a lopsided overall shape, fine chips
	float n = 21.0;
	float f = (a / 6.2831853 + 0.5) * n;
	float i0 = floor(f);
	float t = fract(f);
	float h0 = hsh(mod(i0, n) + 3.0);
	float h1 = hsh(mod(i0 + 1.0, n) + 3.0);
	// shallow notches: a broken-glass hole, not a starburst of long black spikes
	float k0 = mod(i0, 2.0) < 1.0 ? 1.0 : 0.84 + 0.08 * hsh(mod(i0, n) + 40.0);
	float k1 = mod(i0 + 1.0, 2.0) < 1.0 ? 1.0 : 0.84 + 0.08 * hsh(mod(i0 + 1.0, n) + 40.0);
	float r = mix((0.8 + 0.24 * h0) * k0, (0.8 + 0.24 * h1) * k1, t);
	float shape = 1.0 + 0.16 * sin(a + 1.3) + 0.1 * sin(2.0 * a + 0.4);
	float g = (a / 6.2831853 + 0.5) * 67.0;
	float chip = 0.045 * (hsh(mod(floor(g), 67.0) + 90.0) - 0.5) * (1.0 - abs(fract(g) * 2.0 - 1.0));
	return (r * shape + chip) * 0.8;
}

void vertex() {
	lpos = VERTEX;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 gloom(vec2 uv, vec3 rd) {
	// rd: the view ray in rip space (z < 0 looks in). Each layer sits d behind the plane.
	float iz = 1.0 / max(0.08, -rd.z);
	vec2 sky = uv + rd.xy * iz * 3.5;
	vec2 far = uv + rd.xy * iz * 2.2;
	vec2 mid = uv + rd.xy * iz * 1.1;
	vec2 eye = uv + rd.xy * iz * 0.7;
	// grey sky, lighter low down (the upside-down horizon is at the top)
	float g = mix(0.38, 0.16, smoothstep(-1.2, 1.4, sky.y));
	g += 0.03 * (texture(noise, sky * 0.35 + vec2(TIME * 0.004, 0.0)).r - 0.5);
	vec3 col = vec3(g);
	// dead grey stars
	vec2 sg = sky * 9.0;
	vec2 cell = floor(sg);
	vec2 sp = fract(sg) - 0.5 - (vec2(hsh2(cell), hsh2(cell + 7.1)) - 0.5) * 0.7;
	float star = smoothstep(0.08, 0.0, length(sp)) * step(0.72, hsh2(cell + 2.3));
	col += vec3(0.42) * star;
	// grey mist bands
	float mist = texture(noise, vec2(far.x * 0.4 + TIME * 0.01, far.y * 1.4)).r;
	col = mix(col, vec3(0.42), smoothstep(0.55, 0.85, mist) * 0.35);
	// far mountains hanging from the top, and the red forge glow at the tip of the biggest
	float fm = 0.85 - 0.55 * abs(sin(far.x * 1.7 + 0.6)) - 0.25 * texture(noise, vec2(far.x * 0.6, 0.3)).r;
	float tipx = -0.35;
	float big = -0.12 + 1.15 * smoothstep(0.0, 0.6, abs(far.x - tipx)) + 0.06 * abs(sin(far.x * 9.0));
	fm = min(fm, big);
	col = mix(col, vec3(0.1), step(fm, far.y));
	float dg = length((far - vec2(tipx, -0.16)) * vec2(1.0, 1.3));
	vec3 red = vec3(1.0, 0.18, 0.06);
	col += red * forge_glow * (0.9 * smoothstep(0.09, 0.0, dg) + 0.35 * exp(-dg * 7.0));
	// near mountains, blacker
	float nm = 1.05 - 0.4 * abs(sin(mid.x * 2.6 + 1.9)) - 0.35 * texture(noise, vec2(mid.x * 0.9 + 3.0, 0.7)).r;
	col = mix(col, vec3(0.015), step(nm, mid.y));
	// lightning in the Gloom (grey-white)
	col += vec3(0.5) * flash * (0.4 + 0.6 * texture(noise, sky * 0.8 + TIME).r);
	// the eyes: two burning almonds, a hot core, a slit
	if (eyes_open > 0.001) {
		vec2 e = (eye - eyes_look - vec2(0.0, 0.17)) * vec2(1.0, 1.0);   // high in the tear: the arm comes out below them
		for (int s = -1; s <= 1; s += 2) {
			vec2 q = e - vec2(float(s) * 0.33, 0.0);
			q.y -= q.x * float(s) * 0.25;                    // a slant: stern, not cute
			float hgt = 0.125 * eyes_open;
			float almond = (q.x * q.x) / (0.22 * 0.22) + (q.y * q.y) / max(0.0001, hgt * hgt);
			float inside = smoothstep(1.05, 0.9, almond);
			float core = smoothstep(0.6, 0.0, almond);
			float slit = smoothstep(0.035, 0.012, abs(q.x - eyes_look.x * 0.05)) * inside;
			vec3 ec = mix(vec3(1.0, 0.32, 0.06), vec3(1.0, 0.85, 0.45), core);
			col = mix(col, ec * (1.4 + 1.6 * eye_glow), inside);
			col = mix(col, vec3(0.05, 0.0, 0.0), slit * 0.85);
			col += vec3(1.0, 0.3, 0.05) * eye_glow * 0.5 * exp(-almond * 0.35) * eyes_open;
		}
	}
	return col;
}

void fragment() {
	vec2 p = lpos.xy / aspect;
	float r = length(p);
	float a = atan(p.y, p.x);
	float er = edge_r(a);
	// the zip closes from the right: past the zip front the tear pinches to nothing
	float zx = mix(1.3, -1.3, zip);
	float pinch = smoothstep(zx - 0.35, zx + 0.05, p.x);
	float er_open = er * open * (1.0 - pinch);
	// an open tear is a squashed shape: it starts as a jagged slit
	float sl = mix(0.08, 1.0, smoothstep(0.0, 0.6, open));
	vec2 ps = vec2(p.x, p.y / max(0.05, sl));
	float rs = length(ps);
	float as = atan(ps.y, ps.x);
	float ers = edge_r(as) * mix(0.6, 1.0, open) * (1.0 - pinch) * step(0.001, open);
	float inside = step(rs, ers);
	// cracked glass round the hole: thin bright fractures running out from the rim, each with a
	// kink or two, a branch and a couple of hairlines off it (drawn only outside the hole)
	float fl = 0.0;
	float hair = 0.0;
	float aa = max(fwidth(p.x), 0.0015);
	for (int i = 0; i < 11; i++) {
		float fi = float(i);
		float fa = fi * 0.5712 + (hsh(fi) - 0.5) * 0.35;
		vec2 d = vec2(cos(fa), sin(fa));
		vec2 n = vec2(-d.y, d.x);
		float along = dot(p, d);
		// a crack is a few straight runs with sharp kinks, not a wiggle
		float side = dot(p, n) + 0.05 * (abs(fract(along * 1.6 + hsh(fi + 3.0)) - 0.5) - 0.25);
		float len = 0.95 + 0.75 * hsh(fi + 9.0);
		float w = mix(0.006, 0.0018, smoothstep(0.7, len + 0.5, along));
		float main_l = smoothstep(w + aa, w * 0.3, abs(side)) * step(0.25, along) * smoothstep(len + 0.55, len, along);
		// a branch partway along, peeling off to one side
		float bsg = hsh(fi + 17.0) < 0.5 ? -1.0 : 1.0;
		float b0 = 0.95 + 0.4 * hsh(fi + 21.0);
		float ba_ = 0.5 + 0.25 * hsh(fi + 23.0);
		vec2 bd = d * cos(ba_) + n * (sin(ba_) * bsg);
		vec2 q = p - d * b0;
		float bal = dot(q, bd);
		float bside = dot(q, vec2(-bd.y, bd.x)) + 0.025 * (abs(fract(bal * 3.0 + fi) - 0.5) - 0.25);
		float blen = 0.25 + 0.3 * hsh(fi + 29.0);
		float branch = smoothstep(0.003 + aa, 0.0008, abs(bside)) * step(0.0, bal) * smoothstep(blen, blen * 0.4, bal);
		// hairlines: short, faint ticks off the main split
		for (int j = 0; j < 2; j++) {
			float fj = float(j);
			float h0 = 0.7 + 0.55 * hsh(fi * 3.0 + fj + 41.0);
			vec2 hd = d * 0.55 + n * (fj < 0.5 ? 0.83 : -0.83);
			vec2 hq = p - d * h0;
			float hal = dot(hq, hd);
			float hs = dot(hq, vec2(-hd.y, hd.x));
			hair = max(hair, smoothstep(0.0016 + aa, 0.0, abs(hs)) * step(0.0, hal) * smoothstep(0.12 + 0.08 * hsh(fi + fj + 50.0), 0.0, hal));
		}
		fl = max(fl, max(main_l, branch * 0.9));
	}
	float crack_k = cracks * smoothstep(0.0, 0.3, open) * (1.0 - zip) * (1.0 - inside);
	fl *= crack_k;
	hair *= crack_k * 0.6;
	// the broken edge itself: a thin bright glass rim, a faint glassy bevel just inside it, and
	// only a thin dark lip outside (no soot spikes)
	float rim = smoothstep(0.016 + aa, 0.0, abs(rs - ers)) * step(0.001, ers);
	float bevel = smoothstep(0.07, 0.0, ers - rs) * inside * step(0.001, ers);
	float soot = smoothstep(0.05, 0.0, rs - ers) * (1.0 - inside) * step(0.001, ers);
	// the scar: a dark seam along the middle after the zip
	float seam = scar * smoothstep(0.03, 0.0, abs(p.y + 0.06 * sin(p.x * 9.0))) * smoothstep(1.0, 0.7, abs(p.x));
	float alpha = max(max(inside, rim), max(max(fl, hair), max(soot * 0.35, seam)));
	if (alpha < 0.02) discard;
	vec3 ro = CAMERA_POSITION_WORLD;
	vec3 rd_w = normalize(wpos - ro);
	mat3 inv = inverse(mat3(MODEL_MATRIX[0].xyz, MODEL_MATRIX[1].xyz, MODEL_MATRIX[2].xyz));
	vec3 rd = normalize(inv * rd_w);
	vec3 col = inside > 0.5 ? gloom(p, rd) : vec3(0.0);
	col = mix(col, vec3(0.0), soot * (1.0 - inside) * 0.6);
	col = mix(col, vec3(0.62, 0.64, 0.68), bevel * 0.45);
	col = mix(col, vec3(0.9, 0.92, 0.95) * 1.2, rim);
	col = mix(col, vec3(0.95, 0.96, 0.98) * 1.35, fl);
	col = mix(col, vec3(0.85, 0.87, 0.9), hair);
	col = mix(col, vec3(0.04), seam);
	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 1.0);
}

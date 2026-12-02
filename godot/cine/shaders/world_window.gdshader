// A window into another world (cine, own work, all procedural). Drawn on the inside faces of a
// box behind a door, or on a rift's quad: every pixel looks out along the camera's ray, so the
// world reads infinitely far away with true parallax as the camera moves.
//   mode 0: deep space. A teal and magenta nebula, twinkling stars, a ringed planet, a ship's
//           light, and the Star Bridge running off into the dark (a ray-plane hit, so it lines
//           up with anyone standing on it).
//   mode 1: the shadow dimension. A purple-black void, swirling ink with violet veins, a slow
//           vortex eye and glossy shadow orbs drifting past.
// rift = 1 cuts a ragged, glowing tear out of a quad (UV) for a portal hanging in the air.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform int mode = 0;
uniform float open = 1.0;         // 0 black .. 1 fully there
uniform float energy = 1.0;
uniform vec3 bridge_at = vec3(2.4, 0.24, -8.35);   // world: where the bridge meets the door
uniform float bridge_w = 0.6;
uniform float bridge = 1.0;
uniform vec2 ship_at = vec2(0.3, 0.55);            // the ship's light, in view angles (radians)
uniform float ship = 0.0;
uniform float rift = 0.0;
uniform float rift_open = 1.0;
uniform float arc = 0.0;          // the Star Bridge climbing away into the sky: a string of lamps
uniform float arc_lit = 1.0;      // their brightness (the lamps die when the Hunter comes)
uniform vec2 arc_from = vec2(-0.02, -0.04);   // where it leaves the horizon (view angles)
uniform vec2 arc_size = vec2(0.42, 0.4);      // how far right and up it climbs
uniform float far_rip = 0.0;      // v5: the Gloom's rip left open at the bridge's far end (grey)
uniform float far_rip_back = 12.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 h22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float stars(vec2 uv, float cells, float sz, float density) {
	vec2 g = uv * cells;
	vec2 id = floor(g);
	vec2 f = fract(g) - 0.5;
	vec2 h = h22(id);
	vec2 h2 = h22(id + 17.0);
	float on = step(1.0 - density, h.x);
	float d = length(f - (h2 - 0.5) * 0.7);
	float tw = 0.65 + 0.35 * sin(TIME * (1.3 + h.y * 3.0) + h.x * 50.0);
	return on * (0.35 + 0.65 * h.y) * tw * smoothstep(sz, 0.0, d);
}

vec3 space(vec3 d, vec2 a, vec3 cam, bool main) {
	vec3 col = vec3(0.006, 0.009, 0.03);
	float n1 = texture(noise, a * 0.32 + vec2(0.13, 0.41)).r;
	float n2 = texture(noise, a * 0.85 + vec2(n1 * 0.35, 0.07) + vec2(TIME * 0.003, 0.0)).r;
	float n3 = texture(noise, a * 2.1 - vec2(0.3, n2 * 0.2)).r;
	float neb = smoothstep(0.4, 0.88, n1 * 0.65 + n2 * 0.45);
	vec3 teal = vec3(0.04, 0.4, 0.62);
	vec3 pink = vec3(0.62, 0.12, 0.6);
	col += mix(teal, pink, smoothstep(0.35, 0.68, n2)) * neb * (0.45 + 0.55 * n3);
	float band = exp(-pow((a.y - a.x * 0.32 - 0.05) * 3.2, 2.0));
	col += vec3(0.2, 0.25, 0.48) * band * (0.35 + n3 * 0.6) * 0.5;
	float s = stars(a, 60.0, 0.11, 0.45) + 0.8 * stars(a + 3.7, 140.0, 0.09, 0.5) + band * stars(a + 9.1, 260.0, 0.1, 0.6);
	col += vec3(0.85, 0.92, 1.0) * s * 1.7;
	if (!main) {
		return col;
	}
	// a ringed planet up and to the left
	vec2 pc = a - vec2(-0.42, 0.3);
	float pr = 0.15;
	vec2 rp = mat2(vec2(0.94, 0.34), vec2(-0.34, 0.94)) * pc;
	float re = length(rp * vec2(1.0, 3.6));
	float ring = smoothstep(pr * 1.3, pr * 1.38, re) * (1.0 - smoothstep(pr * 1.95, pr * 2.05, re));
	vec3 ringc = vec3(0.95, 0.78, 0.55) * (0.55 + 0.45 * sin(re * 260.0));
	float pd = length(pc);
	if (rp.y > 0.0) {
		col = mix(col, ringc, ring * 0.8);   // the far half of the ring, behind the planet
	}
	if (pd < pr) {
		vec2 q = pc / pr;
		vec3 n = vec3(q, sqrt(max(0.0, 1.0 - dot(q, q))));
		float lit = clamp(dot(n, normalize(vec3(0.55, 0.45, 0.7))), 0.0, 1.0);
		float bands = 0.5 + 0.5 * sin(q.y * 14.0 + texture(noise, q * 0.3 + 0.5).r * 5.0);
		vec3 pcol = mix(vec3(0.85, 0.42, 0.3), vec3(1.0, 0.8, 0.55), bands);
		col = pcol * (0.06 + lit * 1.05) + vec3(0.3, 0.6, 1.0) * pow(1.0 - n.z, 3.0) * 0.6;
	} else {
		col += vec3(0.25, 0.55, 1.0) * exp(-(pd - pr) * 30.0) * 0.35;
	}
	if (rp.y <= 0.0) {
		col = mix(col, ringc, ring * 0.85);  // the near half, in front of it
	}
	// the Star Bridge climbing into the sky: a soft glowing road and a string of lamps
	if (arc > 0.0) {
		float road = 0.0;
		float lamps = 0.0;
		vec2 prev = arc_from;
		for (int i = 1; i <= 18; i++) {
			float t = float(i) / 18.0;
			vec2 q = arc_from + vec2(0.9 * t * t + 0.1 * t, sin(t * 1.5)) * arc_size;
			vec2 e = q - prev;
			float h = clamp(dot(a - prev, e) / dot(e, e), 0.0, 1.0);
			float dd = length(a - prev - e * h);
			float wdt = mix(0.03, 0.006, t) * arc_size.y * 2.0;
			road = max(road, (1.0 - smoothstep(0.0, wdt, dd)) * (1.0 - t * 0.6));
			float ld = length(a - q);
			float sz = mix(0.02, 0.005, t) * arc_size.y * 2.0;
			float tw = 0.8 + 0.2 * sin(TIME * 3.0 + float(i) * 1.7);
			lamps += exp(-ld / sz) * 1.6 * tw + exp(-ld / (sz * 5.0)) * 0.25;
			prev = q;
		}
		col += vec3(0.35, 0.75, 1.0) * road * 0.55 * arc * arc_lit;
		col += vec3(1.0, 0.82, 0.45) * lamps * arc * arc_lit;
	}
	// the ship's light: a hot point, a soft glow and a long thin flare
	vec2 sp = a - ship_at;
	float sd = length(sp);
	col += vec3(0.7, 0.92, 1.0) * ship * (exp(-sd * 90.0) * 3.0 + exp(-sd * 16.0) * 0.45 + exp(-abs(sp.y) * 280.0) * exp(-abs(sp.x) * 8.0) * 1.3);
	// the Star Bridge: a glass road of light from the door out into space
	if (bridge > 0.0 && d.y < -0.0005) {
		float t = (bridge_at.y - cam.y) / d.y;
		vec3 h = cam + d * t;
		float back = bridge_at.z - h.z;
		if (t > 0.0 && back > -0.05) {
			float lat = abs(h.x - bridge_at.x);
			float deck = 1.0 - smoothstep(bridge_w - 0.04, bridge_w, lat);
			float rail = exp(-abs(lat - bridge_w) * 55.0);
			float far_k = 1.0 - smoothstep(8.0, 30.0, back);
			float tiles = smoothstep(0.08, 0.0, abs(fract(back * 1.4) - 0.5) - 0.42) * far_k;
			float pulse = pow(fract(back * 0.18 + TIME * 0.35), 8.0) * far_k;
			float fade = exp(-back * 0.05);
			vec3 bc = vec3(0.35, 0.8, 1.0);
			col = mix(col, col * 0.4 + bc * (0.22 + 0.35 * tiles + pulse * 1.2), deck * fade * 0.85 * bridge);
			col += vec3(0.6, 0.9, 1.0) * rail * fade * 1.4 * bridge;
		}
	}
	// v5: the rip that stays open at the far end of the Star Bridge (Forest 4, Mountaintop 4
	// and 14; it seals in Finale 7). Colourless: a grey jagged slit standing over the deck.
	if (far_rip > 0.0) {
		vec3 fr = bridge_at + vec3(0.0, 1.1, -far_rip_back);
		vec3 fd = normalize(fr - cam);
		vec2 fa = vec2(atan(fd.x, -fd.z), asin(clamp(fd.y, -1.0, 1.0)));
		float sc = 1.0 / max(0.5, distance(fr, cam));
		vec2 q = (a - fa) / sc;
		float hgt = 1.15;
		float yy = clamp(abs(q.y) / hgt, 0.0, 1.0);
		float wob = (0.22 + 0.1 * sin(q.y * 9.0 + 1.3) + 0.07 * sign(sin(q.y * 17.0))) * (1.0 - yy * yy);
		float shp = abs(q.x + 0.06 * sin(q.y * 5.0)) - wob;
		float inside = step(shp, 0.0) * step(abs(q.y), hgt);
		float rim = smoothstep(0.035, 0.0, abs(shp)) * step(abs(q.y), hgt);
		float crk = 0.0;
		for (int i = 0; i < 5; i++) {
			float ca = float(i) * 1.26 + 0.4;
			vec2 cd = vec2(cos(ca), sin(ca));
			float al = dot(q, cd);
			float sd = abs(dot(q, vec2(-cd.y, cd.x)) + 0.03 * sin(al * 14.0));
			crk = max(crk, smoothstep(0.02, 0.0, sd) * step(0.25, al) * smoothstep(1.1, 0.5, al));
		}
		vec3 gl = vec3(0.13, 0.13, 0.15) + vec3(0.7, 0.12, 0.04) * exp(-length(q * vec2(4.0, 1.6)) * 2.5) * 0.5;
		col = mix(col, gl, inside * far_rip);
		col += vec3(0.72, 0.74, 0.8) * max(rim, crk * 0.6) * far_rip * 1.3;
	}
	return col;
}

vec3 shadow_void(vec2 a) {
	vec3 col = vec3(0.016, 0.005, 0.03);
	vec2 q = a * 0.7;
	float w1 = texture(noise, q + vec2(TIME * 0.012, -TIME * 0.006)).r;
	float w2 = texture(noise, q * 1.9 + vec2(w1 * 0.7, w1 * 0.4) - vec2(0.0, TIME * 0.02)).r;
	float w3 = texture(noise, q * 4.0 + w2 * 0.5 + TIME * 0.01).r;
	col = mix(col, vec3(0.13, 0.03, 0.24), smoothstep(0.4, 0.78, w2));
	col = mix(col, vec3(0.03, 0.0, 0.06), smoothstep(0.55, 0.8, w3) * 0.8);
	float vein = 1.0 - smoothstep(0.0, 0.02, abs(w2 - 0.62));
	col += vec3(0.55, 0.18, 0.95) * vein * (0.4 + 0.6 * w3);
	vec2 e = a - vec2(0.02, 0.06);
	float r = length(e);
	float arms = 0.5 + 0.5 * sin(atan(e.y, e.x) * 3.0 + log(r + 0.02) * 6.0 - TIME * 0.8);
	col += vec3(0.35, 0.08, 0.55) * arms * exp(-r * 4.0) * 0.6;
	col += vec3(0.8, 0.5, 1.0) * exp(-r * 30.0) * 0.5;
	for (int i = 0; i < 5; i++) {
		float fi = float(i);
		vec2 c = vec2(sin(TIME * 0.11 * (1.0 + fi * 0.3) + fi * 2.1) * 0.5, cos(TIME * 0.09 * (1.0 + fi * 0.2) + fi * 1.3) * 0.28 + 0.05);
		float rr = 0.05 + 0.035 * fract(fi * 0.618);
		vec2 o = (a - c) / rr;
		float dd = dot(o, o);
		if (dd < 1.0) {
			vec3 n = vec3(o.x, o.y, sqrt(1.0 - dd));
			float spec = pow(max(0.0, dot(n, normalize(vec3(-0.45, 0.6, 0.66)))), 40.0);
			float fres = pow(1.0 - n.z, 2.5);
			col = vec3(0.02, 0.005, 0.04) + vec3(0.6, 0.25, 1.0) * fres * 0.9 + vec3(1.0, 0.9, 1.0) * spec * 1.4;
		}
	}
	col += vec3(0.75, 0.45, 1.0) * stars(a + 5.0, 45.0, 0.1, 0.25) * 0.9;
	return col;
}

void fragment() {
	vec3 cam = CAMERA_POSITION_WORLD;
	vec3 d = normalize(wpos - cam);
	vec2 a = vec2(atan(d.x, -d.z), asin(clamp(d.y, -1.0, 1.0)));
	vec3 col;
	if (mode == 1) {
		col = shadow_void(a);
	} else {
		col = space(d, a, cam, true);
		// the angle map wraps behind the viewer (a.x = +-PI): fade to a copy turned half round
		// there, so the sky has no seam whichever way the camera looks
		float wseam = smoothstep(2.3, 3.0, abs(a.x));
		if (wseam > 0.0) {
			vec2 b = vec2(atan(-d.x, d.z), a.y);
			col = mix(col, space(d, b, cam, false), wseam);
		}
	}
	if (rift > 0.5) {
		vec2 p = UV * 2.0 - 1.0;
		float ang = atan(p.y, p.x);
		float rag = texture(noise, vec2(ang * 0.16 + TIME * 0.02, 0.3 + TIME * 0.03)).r;
		float edge = rift_open * (0.6 + 0.4 * rag);
		float r = length(p * vec2(1.0, 0.8));
		if (r > edge) {
			discard;
		}
		float rim = smoothstep(edge - 0.16, edge, r);
		col += vec3(0.7, 0.3, 1.0) * rim * 2.0 + vec3(1.0, 0.85, 1.0) * pow(rim, 6.0) * 1.4;
	}
	ALBEDO = col * energy * open;
}

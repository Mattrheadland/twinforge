// The Hunter's cockpit console (cine, own work): round gauges with swinging needles, a radar
// screen with a sweep, a scrolling readout and rows of blinking buttons, all procedural on one
// curved panel (UV 0..1 across, 0..1 up). `radio` lights the radio's purple lamp at the right.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float radio = 0.0;
uniform float power = 1.0;

float circ(vec2 p, vec2 c, float r) {
	return 1.0 - smoothstep(r - 0.004, r, length(p - c));
}

void fragment() {
	vec2 p = vec2(UV.x * 3.2, UV.y);              // the panel is ~3.2x wider than tall
	vec3 base = vec3(0.07, 0.08, 0.1) * (0.8 + 0.4 * texture(noise, p * 2.0).r);
	vec3 emit = vec3(0.0);
	// two round gauges
	for (int i = 0; i < 2; i++) {
		vec2 c = vec2(0.55 + float(i) * 0.5, 0.55);
		float ring = circ(p, c, 0.19) - circ(p, c, 0.17);
		float face = circ(p, c, 0.17);
		vec2 d = p - c;
		float ang = atan(d.x, d.y);
		float ticks = face * step(0.13, length(d)) * smoothstep(0.85, 0.95, abs(cos(ang * 9.0)));
		float sw = sin(TIME * (1.1 + float(i) * 0.7) + float(i)) * 0.8 + float(i) * 0.6 - 0.3;
		vec2 nd = vec2(sin(sw), cos(sw));
		float t = clamp(dot(d, nd), 0.0, 0.15);
		float needle = face * (1.0 - smoothstep(0.004, 0.009, length(d - nd * t)));
		base = mix(base, vec3(0.5, 0.52, 0.56), ring);
		emit += vec3(0.25, 0.75, 1.0) * (face * 0.08 + ticks * 0.6) + vec3(1.0, 0.5, 0.2) * needle * 1.6;
	}
	// the radar: a round screen with rings and a sweep
	vec2 rc = vec2(1.6, 0.52);
	vec2 rd = p - rc;
	float rr = length(rd);
	float scr = circ(p, rc, 0.24);
	float sweep_a = mod(atan(rd.y, rd.x) - TIME * 2.2, 6.2832);
	float sweep = scr * exp(-sweep_a * 2.4);
	float rings = scr * (1.0 - smoothstep(0.0, 0.006, abs(fract(rr * 12.5) - 0.5) - 0.46));
	float blip = scr * (1.0 - smoothstep(0.0, 0.018, length(rd - vec2(-0.09, 0.1)))) * (0.5 + 0.5 * sin(TIME * 4.0));
	base = mix(base, vec3(0.6, 0.62, 0.66), circ(p, rc, 0.26) - scr);
	emit += vec3(0.2, 1.0, 0.6) * (scr * 0.06 + sweep * 0.7 + rings * 0.25 + blip * 2.0);
	// a scrolling readout
	vec2 sq = (p - vec2(2.05, 0.36)) / vec2(0.5, 0.36);
	if (sq.x > 0.0 && sq.x < 1.0 && sq.y > 0.0 && sq.y < 1.0) {
		float line = step(0.5, fract(sq.y * 9.0 + TIME * 0.6));
		float txt = step(0.45, texture(noise, vec2(floor(sq.x * 22.0) * 0.07, floor(sq.y * 9.0 + TIME * 0.6) * 0.13)).r);
		emit += vec3(0.3, 0.8, 1.0) * line * txt * 0.6 + vec3(0.05, 0.15, 0.25);
	}
	// rows of buttons
	vec2 bq = vec2(fract(p.x * 14.0) - 0.5, fract(p.y * 14.0) - 0.5);
	vec2 bid = floor(vec2(p.x * 14.0, p.y * 14.0));
	if (p.y < 0.18 && p.y > 0.05) {
		float b = 1.0 - smoothstep(0.25, 0.32, max(abs(bq.x), abs(bq.y)));
		float on = step(0.5, fract(sin(dot(bid, vec2(12.9, 78.2))) * 43758.5 + floor(TIME * 1.5) * 0.37));
		vec3 bc = mix(vec3(1.0, 0.25, 0.2), vec3(0.3, 1.0, 0.5), step(0.5, fract(bid.x * 0.37)));
		emit += bc * b * on * 0.9;
		base = mix(base, vec3(0.2), b);
	}
	// the radio's purple lamp and speaker grille, far right
	vec2 rp = p - vec2(2.85, 0.7);
	float lamp = 1.0 - smoothstep(0.035, 0.05, length(rp));
	float grille = step(abs(p.x - 2.85), 0.17) * step(abs(p.y - 0.38), 0.12) * step(0.5, fract(p.y * 60.0));
	base = mix(base, vec3(0.16), grille);
	emit += vec3(0.75, 0.25, 1.0) * (lamp * 3.0 + exp(-length(rp) * 9.0) * 0.6) * radio;
	ALBEDO = base;
	METALLIC = 0.4;
	ROUGHNESS = 0.4;
	EMISSION = emit * power;
}

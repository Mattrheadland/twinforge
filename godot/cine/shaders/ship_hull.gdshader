// The Galactic Hunter's ship hull (cine, own work, all procedural): battered gunmetal plating in
// staggered panels with seams and rivets, his blue paint with an orange pinstripe along the
// flanks (chipped where the steel shows through), scratches, dents, grime, and engine soot
// toward the tail. Box-projected in object space, so one material dresses the fuselage, wings,
// fins, nacelles and greebles merged into a single mesh (one draw call).
shader_type spatial;
render_mode cull_back;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 steel : source_color = vec3(0.47, 0.5, 0.55);
uniform vec3 paint : source_color = vec3(0.1, 0.26, 0.62);
uniform vec3 stripe : source_color = vec3(1.0, 0.52, 0.12);
uniform float panel = 1.7;          // panels per metre
uniform float band_y = 0.02;        // the paint band's centre height (object space)
uniform float band_h = 0.17;        // its half height
uniform float soot_from = 1.2;      // object z where the engine soot starts (the tail is +z)
uniform float frost = 0.0;          // cold frost creeping over the hull (unused unless set)
uniform float dark = 0.0;           // 0 .. 1: the glossy-dark Shadow Hunter's ship

varying vec3 op;
varying vec3 on;

void vertex() {
	op = VERTEX;
	on = NORMAL;
}

float h1(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec3 w = abs(normalize(on));
	vec2 uv;
	if (w.x >= w.y && w.x >= w.z) {
		uv = op.zy;
	} else if (w.y >= w.z) {
		uv = op.xz;
	} else {
		uv = op.xy;
	}
	vec2 g = uv * panel;
	float row = floor(g.y);
	g.x += h1(vec2(row, 3.0)) * 0.7;           // staggered plates, like real hull plating
	vec2 id = floor(g);
	vec2 f = fract(g);
	float edge = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	float seam = 1.0 - smoothstep(0.0, 0.03, edge);
	// rivets in a line just inside each seam
	vec2 rq = vec2(fract(g.x * 7.0) - 0.5, fract(g.y * 7.0) - 0.5);
	float near_x = 1.0 - smoothstep(0.05, 0.085, min(f.x, 1.0 - f.x));
	float near_y = 1.0 - smoothstep(0.05, 0.085, min(f.y, 1.0 - f.y));
	float rx = near_x * (1.0 - smoothstep(0.1, 0.2, length(vec2((min(f.x, 1.0 - f.x) - 0.065) * 7.0, rq.y))));
	float ry = near_y * (1.0 - smoothstep(0.1, 0.2, length(vec2(rq.x, (min(f.y, 1.0 - f.y) - 0.065) * 7.0))));
	float rivet = max(rx, ry);
	float tone = h1(id);
	float n1 = texture(noise, op.xz * 0.07 + op.y * 0.05).r;
	float n2 = texture(noise, uv * 0.3 + 0.37).r;
	float n3 = texture(noise, uv * 1.1 + 0.71).r;
	float scr = texture(noise, vec2(uv.x * 0.12 + uv.y * 0.3, uv.y * 3.5 - uv.x * 0.8)).r;
	vec3 col = steel * (0.84 + 0.22 * tone);
	// the blue paint band along the flanks, chipped to bare steel by wear
	float side = smoothstep(0.18, 0.32, abs(op.x));
	float bd = abs(op.y - band_y) - band_h;
	float band = (1.0 - smoothstep(0.0, 0.015, bd)) * side;
	float chip = smoothstep(0.74, 0.8, n3 + n2 * 0.3);
	vec3 painted = paint * (0.9 + 0.15 * tone);
	col = mix(col, painted, band * (1.0 - chip));
	// the orange pinstripe on the band's edges
	float pin = (1.0 - smoothstep(0.008, 0.016, abs(bd + 0.02))) * side * (1.0 - chip * 0.8);
	col = mix(col, stripe, pin);
	// scratches, grime in the seams, scorch and engine soot toward the tail
	col += vec3(0.16) * smoothstep(0.8, 0.86, scr) * (1.0 - band * 0.5);
	col *= 1.0 - 0.28 * smoothstep(0.5, 0.85, n1);
	col *= mix(1.0, 0.42, smoothstep(soot_from, soot_from + 1.4, op.z) * (0.5 + 0.5 * n2));
	col *= 1.0 - 0.55 * seam;
	col *= 1.0 + 0.25 * rivet;
	// cold frost (the Hunter's light frosts what it touches)
	float fr = frost * smoothstep(0.35, 0.75, n3 + w.y * 0.3);
	col = mix(col, vec3(0.75, 0.9, 1.0), fr * 0.7);
	// the Shadow Hunter's glossy-dark version
	col = mix(col, col * vec3(0.12, 0.08, 0.2), dark);
	ALBEDO = col;
	METALLIC = mix(mix(0.5, 0.15, band * (1.0 - chip)), 0.35, dark);
	ROUGHNESS = clamp(0.42 + 0.22 * n2 + 0.25 * seam - 0.15 * rivet + fr * 0.2 - dark * 0.25, 0.08, 1.0);
	// dents and plate ripples: a normal from the noise's slope
	float e = 0.02;
	float hc = texture(noise, uv * 0.22).r;
	float hx = texture(noise, uv * 0.22 + vec2(e, 0.0)).r;
	float hy = texture(noise, uv * 0.22 + vec2(0.0, e)).r;
	vec2 slope = vec2(hx - hc, hy - hc) * 4.0;
	slope += vec2(f.x < 0.5 ? -1.0 : 1.0, f.y < 0.5 ? -1.0 : 1.0) * (1.0 - smoothstep(0.0, 0.06, edge)) * 0.35;
	NORMAL_MAP = vec3(clamp(slope * 0.5 + 0.5, vec2(0.0), vec2(1.0)), 1.0);
	NORMAL_MAP_DEPTH = 0.45;
}

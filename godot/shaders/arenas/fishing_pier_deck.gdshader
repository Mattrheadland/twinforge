// Fishing Pier deck (art pass): every plank is real geometry; this shades them.
// COLOR.rgb = plank tint, COLOR.a = plank id. UV.x = metres along the plank,
// UV.y = 0..1 across it (sides and chamfers sit at 0 or 1). UV2.x = plank
// length, UV2.y = kind (0 board along x, 0.3 board along z, 1 dark water gap
// under the deck).
// Round 3: wide boards, and every
// fine detail (grain, rings, edge cavities, nails, splats) fades out with the
// screen footprint (fwidth), so nothing stripes or shimmers on a phone. One
// large-scale (3 to 5 m) colour drift breaks the board-by-board look, and
// grime rings sit round the feet of the deck props.
// Round 4: all boards run along x; the gaps between them fade out far away.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/kit/kit_common.gdshaderinc"
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 salt_col : source_color = vec3(0.86, 0.84, 0.78);
uniform float salt = 0.55;
uniform float droppings = 1.0;
uniform float plank_w = 0.3;
uniform vec4 dry_box = vec4(-10.0, -4.4, 10.0, 2.3);
uniform vec4 dirt_pts[24];          // world x, z, radius, amount
uniform int dirt_count = 0;
uniform vec3 grime_tint : source_color = vec3(0.5, 0.45, 0.36);
varying vec3 wpos;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float nz(vec2 p) { return texture(noise_tex, p).r; }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (UV2.y > 0.5) {
		// the dark wet gap between boards: water and shadow under the deck
		float n = nz(wpos.xz * 0.35);
		// far away a gap is thinner than a pixel: fade it toward a shadowed
		// board tone so the joints never alias into dark stripes
		float gf = smoothstep(0.006, 0.03, fwidth(wpos.z));
		ALBEDO = mix(vec3(0.03, 0.045, 0.05) * (0.75 + 0.5 * n), vec3(0.2, 0.15, 0.11), gf * 0.75);
		ROUGHNESS = 0.3;
		SPECULAR = 0.3;
	} else {
		bool along_z = UV2.y > 0.15;
		float id = COLOR.a;
		float len = UV2.x;
		vec2 uv = UV;
		// screen footprint in metres per pixel, along and across the board
		float fx = fwidth(wpos.x);
		float fz = fwidth(wpos.z);
		float m_al = along_z ? fz : fx;
		float m_ac = along_z ? fx : fz;
		float fine_ac = 1.0 - smoothstep(0.008, 0.03, m_ac);   // 1 close up, 0 when a board is only a few pixels wide
		float fine_al = 1.0 - smoothstep(0.01, 0.04, m_al);
		float fine = fine_ac * fine_al;
		// long grain streaks, growth rings and the odd knot (fine parts fade with distance)
		float g1 = nz(vec2(uv.x * 0.04 + id * 7.0, uv.y * 0.14 + id * 3.1));
		float g2 = nz(vec2(uv.x * 0.18 + id * 3.0, uv.y * 0.6 + id * 5.0));
		float g3 = nz(vec2(uv.x * 0.9 + id * 11.0, uv.y * 1.6));
		float rings = sin((uv.y * 4.0 + g1 * 14.0) * 3.14159) * fine_ac;
		vec3 c = COLOR.rgb * (0.84 + 0.3 * g2) * (0.96 + 0.04 * rings) * (1.0 + 0.08 * (g3 - 0.5) * fine);
		vec2 kc = vec2(fract(id * 13.7) * len, 0.3 + 0.4 * fract(id * 7.3));
		float kd = length((uv - kc) * vec2(1.0, plank_w * 6.0));
		float knot = (1.0 - smoothstep(0.04, 0.09, kd)) * step(0.6, fract(id * 3.9));
		c = mix(c, c * 0.5, knot * mix(0.5, 1.0, fine));
		// large-scale drift: whole patches of deck sun-bleached silver or darker and warmer
		float mac = nz(wpos.xz * 0.045 + 0.3) * 0.65 + nz(wpos.xz * 0.12 + 5.0) * 0.35;
		c *= 0.84 + 0.32 * mac;
		vec3 silver = vec3(dot(c, vec3(0.333))) * vec3(1.04, 1.02, 0.98) * 1.12;
		c = mix(c, silver, smoothstep(0.5, 0.78, mac) * 0.45);
		c = mix(c, c * vec3(1.06, 0.94, 0.84), smoothstep(0.42, 0.18, mac) * 0.5);
		float rr = 0.74 + 0.16 * g2;
		// cavity: board edges and end grain go dark. The band never gets thinner than
		// about a pixel and a half, and it softens as the boards shrink on screen.
		// Round 4: the boards nearly touch, so this band IS the visible seam; once a
		// board is only a few pixels tall the seam fades out instead of aliasing.
		float ev = min(uv.y, 1.0 - uv.y) * plank_w;
		float bw = max(0.03, m_ac * 1.8);
		float seam_fade = 1.0 - smoothstep(0.035, 0.09, m_ac);
		float sd = mix(1.0, mix(0.5, 0.8, 1.0 - fine_ac), seam_fade);
		c *= mix(sd, 1.0, smoothstep(0.0, bw, ev));
		float eu = min(uv.x, len - uv.x);
		float bu = max(0.04, m_al * 1.8);
		float joint_fade = 1.0 - smoothstep(0.04, 0.1, m_al);
		c *= mix(mix(1.0, mix(0.55, 0.85, 1.0 - fine_al), joint_fade), 1.0, smoothstep(0.0, bu, eu));
		// nail heads at every joist (two per board), with a rust halo; they fade
		// to nothing before they can sparkle
		float ja = along_z ? wpos.z : wpos.x;
		float dx = (fract(ja / 1.2 + 0.5) - 0.5) * 1.2;
		float nail = 0.0; float halo = 0.0;
		for (int k = 0; k < 2; k++) {
			float dv = (uv.y - (k == 0 ? 0.22 : 0.78)) * plank_w;
			float d = length(vec2(dx, dv));
			nail = max(nail, 1.0 - smoothstep(0.009, 0.015, d));
			halo = max(halo, 1.0 - smoothstep(0.012, 0.05, d + (g3 - 0.5) * 0.02));
		}
		float nail_vis = 1.0 - smoothstep(0.006, 0.018, max(m_al, m_ac));
		float halo_vis = 1.0 - smoothstep(0.012, 0.04, max(m_al, m_ac));
		c = mix(c, c * vec3(0.66, 0.46, 0.34), halo * 0.5 * halo_vis);
		c = mix(c, vec3(0.17, 0.16, 0.16), nail * nail_vis);
		rr = mix(rr, 0.35, nail * nail_vis);
		// the fight lane: boards sanded pale by feet, less salt and mess
		float lane = (1.0 - smoothstep(1.1, 2.6, abs(wpos.z - 0.15) + (g1 - 0.5) * 0.6)) * (1.0 - smoothstep(5.0, 8.5, abs(wpos.x)));
		c = mix(c, mix(c, vec3(dot(c, vec3(0.333))), 0.2) * 1.14, lane * 0.5);
		// sea-salt bleaching in drifts, heaviest along the board edges
		float sn = nz(wpos.xz * 0.09 + 3.0) * 0.65 + nz(wpos.xz * 0.45) * 0.35;
		float sl = smoothstep(0.54, 0.76, sn + (1.0 - smoothstep(0.0, 0.07, ev)) * 0.14 * fine_ac) * salt * (1.0 - lane * 0.75);
		c = mix(c, salt_col * (0.9 + 0.16 * g2), sl * 0.55);
		rr = mix(rr, 0.95, sl * 0.5);
		// grime rings: trodden dirt, fish scales and damp round the props' feet
		float grime_r = 0.0;
		for (int i = 0; i < dirt_count; i++) {
			vec4 p = dirt_pts[i];
			float d = distance(wpos.xz, p.xy) / p.z + (nz(wpos.xz * 0.9 + float(i)) - 0.5) * 0.45;
			grime_r = max(grime_r, (1.0 - smoothstep(0.35, 1.15, d)) * p.w);
		}
		c = mix(c, c * grime_tint, grime_r * 0.9 * (1.0 - lane * 0.5));
		rr = mix(rr, 0.5, grime_r * 0.4);
		// gull droppings, sparse, never in the lane; they fade out far away
		vec2 cell = floor(wpos.xz / 0.95);
		vec2 f = fract(wpos.xz / 0.95);
		float r = h2(cell);
		float drop_vis = 1.0 - smoothstep(0.015, 0.05, max(fx, fz));
		if (r < 0.07 * droppings && drop_vis > 0.0) {
			vec2 cp = vec2(h2(cell + 3.1), h2(cell + 7.7)) * 0.6 + 0.2;
			float d = length((f - cp) * vec2(0.95, 0.95 * 1.3)) + (nz(wpos.xz * 1.6) - 0.5) * 0.05;
			float rad = 0.045 + 0.045 * h2(cell + 1.3);
			float sp = 1.0 - smoothstep(rad * 0.7, rad, d);
			float core = 1.0 - smoothstep(0.0, rad * 0.45, d);
			vec3 dc = mix(vec3(0.92, 0.91, 0.87), vec3(0.45, 0.42, 0.38), core * 0.6);
			c = mix(c, dc, sp * (1.0 - lane) * drop_vis);
		}
		// wet band where the sea splashes the outer boards, with a green slime line
		float wx = smoothstep(dry_box.z - 0.8, dry_box.z + 1.2, abs(wpos.x));
		float wz = smoothstep(dry_box.w - 0.4, dry_box.w + 1.0, wpos.z) + smoothstep(dry_box.y + 0.4, dry_box.y - 1.0, wpos.z);
		float wet = clamp(max(wx, wz) + (nz(wpos.xz * 0.4) - 0.5) * 0.5, 0.0, 1.0);
		c *= mix(1.0, 0.55, wet);
		c = mix(c, vec3(0.16, 0.22, 0.1), wet * wet * smoothstep(0.55, 0.8, nz(wpos.xz * 0.9)) * 0.55);
		rr = mix(rr, 0.18, wet);
		ALBEDO = stage_light(c, wpos);
		ROUGHNESS = rr;
		SPECULAR = mix(0.35, 0.6, wet);
		// cross-grain bumps, only close up
		float bx = nz(vec2(uv.x * 0.18 + 0.01 + id * 3.0, uv.y * 0.6 + id * 5.0)) - nz(vec2(uv.x * 0.18 + id * 3.0, uv.y * 0.6 + id * 5.0));
		NORMAL_MAP = normalize(vec3(-bx * 5.0 * fine, -(rings * 0.07 + (g3 - 0.5) * 0.16) * fine, 1.0)) * 0.5 + 0.5;
	}
}

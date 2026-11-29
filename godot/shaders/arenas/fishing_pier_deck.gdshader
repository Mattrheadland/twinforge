// Fishing Pier deck (art pass): every plank is real geometry; this shades them.
// COLOR.rgb = plank tint, COLOR.a = plank id. UV.x = metres along the plank,
// UV.y = 0..1 across it (sides and chamfers sit at 0 or 1). UV2.x = plank
// length, UV2.y = kind (0 plank, 1 dark water gap under the deck).
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/kit/kit_common.gdshaderinc"
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 salt_col : source_color = vec3(0.86, 0.84, 0.78);
uniform float salt = 0.6;
uniform float droppings = 1.0;
uniform float plank_w = 0.22;
uniform vec4 dry_box = vec4(-10.0, -4.4, 10.0, 2.3);
varying vec3 wpos;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float nz(vec2 p) { return texture(noise_tex, p).r; }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (UV2.y > 0.5) {
		// the dark wet gap between boards: water and shadow under the deck
		float n = nz(wpos.xz * 0.7);
		ALBEDO = vec3(0.025, 0.04, 0.045) * (0.7 + 0.6 * n);
		ROUGHNESS = 0.25;
		SPECULAR = 0.3;
	} else {
		float id = COLOR.a;
		float len = UV2.x;
		vec2 uv = UV;
		// long grain streaks, growth rings and the odd knot
		float g1 = nz(vec2(uv.x * 0.045 + id * 7.0, uv.y * 0.16 + id * 3.1));
		float g2 = nz(vec2(uv.x * 0.25 + id * 3.0, uv.y * 0.8 + id * 5.0));
		float g3 = nz(vec2(uv.x * 1.3 + id * 11.0, uv.y * 2.2));
		float rings = sin((uv.y * 5.0 + g1 * 16.0) * 3.14159);
		vec3 c = COLOR.rgb * (0.78 + 0.38 * g2) * (0.95 + 0.05 * rings) * (0.95 + 0.1 * g3);
		vec2 kc = vec2(fract(id * 13.7) * len, 0.3 + 0.4 * fract(id * 7.3));
		float kd = length((uv - kc) * vec2(1.0, plank_w * 6.0));
		float knot = (1.0 - smoothstep(0.03, 0.07, kd)) * step(0.55, fract(id * 3.9));
		c = mix(c, c * 0.45, knot);
		float rr = 0.72 + 0.18 * g2;
		// cavity: board edges and end grain go dark
		float ev = min(uv.y, 1.0 - uv.y);
		c *= mix(0.55, 1.0, smoothstep(0.0, 0.1, ev));
		float eu = min(uv.x, len - uv.x);
		c *= mix(0.55, 1.0, smoothstep(0.0, 0.07, eu));
		// nail heads at every joist (two per board), with a rust halo
		float dx = (fract(wpos.x / 1.2 + 0.5) - 0.5) * 1.2;
		float nail = 0.0; float halo = 0.0;
		for (int k = 0; k < 2; k++) {
			float dv = (uv.y - (k == 0 ? 0.24 : 0.76)) * plank_w;
			float d = length(vec2(dx, dv));
			nail = max(nail, 1.0 - smoothstep(0.007, 0.012, d));
			halo = max(halo, 1.0 - smoothstep(0.01, 0.04, d + (g3 - 0.5) * 0.02));
		}
		c = mix(c, c * vec3(0.62, 0.42, 0.3), halo * 0.55);
		c = mix(c, vec3(0.16, 0.15, 0.15), nail);
		rr = mix(rr, 0.35, nail);
		// the fight lane: boards sanded pale by feet, less salt and mess
		float lane = (1.0 - smoothstep(1.1, 2.6, abs(wpos.z - 0.15) + (g1 - 0.5) * 0.6)) * (1.0 - smoothstep(5.0, 8.5, abs(wpos.x)));
		c = mix(c, mix(c, vec3(dot(c, vec3(0.333))), 0.25) * 1.18, lane * 0.55);
		// sea-salt bleaching in drifts, heaviest along the board edges
		float sn = nz(wpos.xz * 0.11 + 3.0) * 0.6 + nz(wpos.xz * 0.8) * 0.4;
		float sl = smoothstep(0.52, 0.74, sn + (1.0 - smoothstep(0.0, 0.25, ev)) * 0.18) * salt * (1.0 - lane * 0.75);
		c = mix(c, salt_col * (0.88 + 0.2 * g2), sl * 0.6);
		rr = mix(rr, 0.95, sl * 0.5);
		// gull droppings, sparse, never in the lane
		vec2 cell = floor(wpos.xz / 0.85);
		vec2 f = fract(wpos.xz / 0.85);
		float r = h2(cell);
		if (r < 0.085 * droppings) {
			vec2 cp = vec2(h2(cell + 3.1), h2(cell + 7.7)) * 0.6 + 0.2;
			float d = length((f - cp) * vec2(0.85, 0.85 * 1.3)) + (nz(wpos.xz * 2.4) - 0.5) * 0.06;
			float rad = 0.035 + 0.04 * h2(cell + 1.3);
			float sp = 1.0 - smoothstep(rad * 0.75, rad, d);
			float core = 1.0 - smoothstep(0.0, rad * 0.45, d);
			float spl = (1.0 - smoothstep(rad, rad * 1.9, d)) * step(0.6, nz(wpos.xz * 5.0 + r * 9.0));
			vec3 dc = mix(vec3(0.93, 0.92, 0.88), vec3(0.42, 0.4, 0.36), core * 0.7);
			c = mix(c, dc, max(sp, spl * 0.8) * (1.0 - lane));
		}
		// wet band where the sea splashes the outer boards, with a green slime line
		float wx = smoothstep(dry_box.z - 0.8, dry_box.z + 1.2, abs(wpos.x));
		float wz = smoothstep(dry_box.w - 0.4, dry_box.w + 1.0, wpos.z) + smoothstep(dry_box.y + 0.4, dry_box.y - 1.0, wpos.z);
		float wet = clamp(max(wx, wz) + (nz(wpos.xz * 0.5) - 0.5) * 0.5, 0.0, 1.0);
		c *= mix(1.0, 0.52, wet);
		c = mix(c, vec3(0.16, 0.22, 0.1), wet * wet * smoothstep(0.55, 0.8, nz(wpos.xz * 1.7)) * 0.6);
		rr = mix(rr, 0.16, wet);
		ALBEDO = stage_light(c, wpos);
		ROUGHNESS = rr;
		SPECULAR = mix(0.35, 0.6, wet);
		// cross-grain bumps
		float bx = nz(vec2(uv.x * 0.25 + 0.01 + id * 3.0, uv.y * 0.8 + id * 5.0)) - nz(vec2(uv.x * 0.25 + id * 3.0, uv.y * 0.8 + id * 5.0));
		NORMAL_MAP = normalize(vec3(-bx * 6.0, -(rings * 0.08 + (g3 - 0.5) * 0.2), 1.0)) * 0.5 + 0.5;
	}
}

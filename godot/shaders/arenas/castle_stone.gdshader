// Castle Courtyard building stone (round 3): every wall, gatehouse, tower,
// well and rubble block in one mesh. COLOR.rgb = the block's colour (linear,
// darker at its foot), COLOR.a = block id; UV.x = 1 on the chamfered edges;
// UV2.x = kind (0 stone, 1 the puddle's water surface).
// Weathering: rain streaks running down from the copings and merlons, a few
// pale lime blooms, damp and moss creeping up from the ground, moss on the top
// faces, worn pale arrises, soot above the torches. Fine noise fades with the
// screen footprint so the walls never sparkle on a phone.
shader_type spatial;
#include "res://shaders/kit/kit_common.gdshaderinc"
uniform vec4 torch_pts[2];          // x, y, z of the bracket, radius of the soot
uniform vec3 moss_col : source_color = vec3(0.25, 0.31, 0.15);
uniform vec3 streak_col : source_color = vec3(0.36, 0.33, 0.29);
uniform vec3 lime_col : source_color = vec3(0.86, 0.84, 0.78);
uniform float streaks = 1.0;
varying vec3 wpos;
varying vec3 wn;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	if (UV2.x > 0.5) {
		// puddle: still, muddy-dark water that mirrors the sky, with faint ripples
		float r1 = kn(vec3(wpos.xz * 6.0, TIME * 0.4));
		float r2 = kn(vec3(wpos.xz * 6.0 + 0.05, TIME * 0.4));
		ALBEDO = vec3(0.012, 0.011, 0.01);
		ROUGHNESS = 0.05;
		SPECULAR = 0.85;
		float r3 = kn(vec3(wpos.xz * 6.0 + vec2(0.0, 0.05), TIME * 0.4));
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4((r2 - r1) * 0.9, 0.0, (r3 - r1) * 0.9, 0.0)).xyz);
	} else {
		float id = COLOR.a;
		float edge = UV.x;
		float fp = fwidth(wpos.x) + fwidth(wpos.y) + fwidth(wpos.z);
		float fine = 1.0 - smoothstep(0.015, 0.05, fp);
		vec3 c = COLOR.rgb;
		// mottling within a stone, and a slight per-stone shift
		float m1 = kn(wpos * 2.2 + id * 17.0);
		float m2 = kn(wpos * 8.0 + 4.0);
		c *= (0.86 + 0.26 * m1) * (1.0 + 0.12 * (m2 - 0.5) * fine);
		float rr = 0.88 + 0.08 * m1;
		// horizontal coordinate that runs along walls and round towers alike
		float hx = wpos.x * 0.8 + wpos.z * 0.6;
		bool vertical = abs(wn.y) < 0.5;
		// rain streaks: long vertical runs, heaviest under the tops of walls and towers
		float s1 = kn(vec3(hx * 3.2, wpos.y * 0.22, 1.7));
		float s2 = kn(vec3(hx * 9.0, wpos.y * 0.5, 4.3));
		float run = smoothstep(0.46, 0.76, s1 * 0.75 + s2 * 0.35 * fine);
		float height = smoothstep(0.5, 3.0, wpos.y) * (0.55 + 0.45 * kn(vec3(hx * 0.7, 0.0, 9.0)));
		float streak = run * height * streaks * (vertical ? 1.0 : 0.3);
		c = mix(c, c * streak_col * 1.6, streak * 0.8);
		// pale lime bloom bleeding out of the joints here and there
		float lime = smoothstep(0.78, 0.93, kn(vec3(hx * 2.0, wpos.y * 0.45, 7.7))) * smoothstep(0.4, 0.8, s2) * (vertical ? 1.0 : 0.0);
		c = mix(c, lime_col * (0.9 + 0.2 * m1), lime * 0.35);
		// rising damp and moss at the foot, moss on the top faces
		float foot = 1.0 - smoothstep(0.0, 1.0 + 0.9 * kn(vec3(hx * 1.3, 0.0, 2.0)), wpos.y);
		c *= mix(1.0, 0.72, foot);
		float mpatch = kn(wpos * 1.7 + 3.0) * 0.7 + m2 * 0.3 * fine;
		float moss = smoothstep(0.5, 0.72, mpatch) * foot * 0.6;
		moss = max(moss, smoothstep(0.6, 0.9, wn.y) * smoothstep(0.48, 0.7, mpatch) * 0.6);
		c = mix(c, moss_col * (0.75 + 0.5 * m2), moss * 0.85);
		rr = mix(rr, 0.95, moss);
		// worn pale arrises on the chamfers, catching the low sun
		float wear = edge * smoothstep(0.35, 0.65, kn(wpos * 6.0 + id * 5.0));
		c = mix(c, c * 1.22 + vec3(0.025), wear * 0.55 * (1.0 - moss));
		// soot licking up the wall above each torch
		for (int i = 0; i < 2; i++) {
			vec4 t = torch_pts[i];
			vec2 d = vec2((wpos.x - t.x) * (1.0 + max(wpos.y - t.y, 0.0) * 0.25), (wpos.y - t.y - 0.6) * 0.42);
			float soot = (1.0 - smoothstep(0.2, t.w, length(d) + (m1 - 0.5) * 0.3)) * step(t.y - 0.4, wpos.y) * (1.0 - smoothstep(0.6, 1.4, abs(wpos.z - t.z)));
			c = mix(c, c * 0.22, soot * 0.85);
		}
		ALBEDO = stage_light(c, wpos);
		ROUGHNESS = rr;
		SPECULAR = 0.35;
	}
}

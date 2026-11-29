// Bedroom: marks on the floorboards and rug (art pass, Nov 29): crayon
// scribbles, scuffs, dust, the rug's fibre and the warm/cool pools of lamp and
// nightlight. One transparent mesh lying on the floor; pulled toward the
// camera so it never fights the floor. UV2.x picks the mark:
// 0 crayon stroke (UV.y -1..1 across), 1 rug fibre, 2 soft blob (scuff/dust,
// UV = -1..1), 3 light pool (additive look via emission, UV = -1..1),
// 4 (round 5) the whole floor: real plank gaps on the kit's board layout (dark
// gap, a soft shadow on one lip, a light catch on the other), end joints with
// nail heads, scratches along the grain, heel scuffs and dull worn patches.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 wpos;
float h2(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(normalize(cam - wpos) * 0.03, 0.0)).xyz;
}
void fragment() {
	float mode = UV2.x;
	vec2 p = wpos.xz;
	float n = texture(noise_tex, p * 2.3).r;
	float a = 0.0;
	vec3 c = COLOR.rgb;
	vec3 em = vec3(0.0);
	float rough = 0.9;
	if (mode < 0.5) {
		// waxy crayon: broken where the boards' grain skipped it
		float skip = texture(noise_tex, vec2(p.x * 9.0, p.y * 30.0)).r;
		a = (1.0 - smoothstep(0.5, 1.0, abs(UV.y))) * smoothstep(0.25, 0.45, skip) * COLOR.a;
		rough = 0.6;
	} else if (mode < 1.5) {
		// rug fibre: little light and dark tufts and a twisted pile direction
		float f1 = texture(noise_tex, p * vec2(14.0, 9.0)).r;
		float f2 = texture(noise_tex, p * vec2(31.0, 37.0) + 0.3).r;
		float lite = smoothstep(0.55, 0.85, f2);
		c = mix(vec3(0.0), vec3(1.0), lite);
		a = (abs(f1 - 0.5) * 0.5 + lite * 0.22) * COLOR.a;
		a *= 1.0 - smoothstep(0.85, 1.0, length(UV));
		rough = 1.0;
	} else if (mode < 2.5) {
		float r = length(UV);
		a = (1.0 - smoothstep(0.2, 1.0, r + (n - 0.5) * 0.4)) * COLOR.a;
	} else if (mode > 3.5) {
		// same board layout as the kit floor (pattern 1): 0.42 m rows along z,
		// 2.4 m boards along x, each row offset by h2(row, 3) * 4
		float bw = 0.42;
		float row = floor(p.y / bw);
		float gz = fract(p.y / bw);
		float off = h2(vec2(row, 3.0)) * 4.0;
		float gx = fract((p.x + off) / 2.4);
		float plank = floor((p.x + off) / 2.4);
		float id = h2(vec2(row, plank));
		float fz = fwidth(gz) + 0.0001;
		float fx = fwidth(gx) + 0.0001;
		// gap width varies board to board (older boards shrank more)
		float gwz = 0.022 + 0.03 * id;
		float gap = 1.0 - smoothstep(gwz, gwz + fz * 1.5, gz);
		float shade = (1.0 - smoothstep(gwz, gwz + 0.13, gz)) * (1.0 - gap);
		float catchl = smoothstep(1.0 - 0.05, 1.0 - 0.01, gz) * (1.0 - smoothstep(1.0 - 0.01, 1.0, gz));
		float gwx = 0.0035 + 0.003 * id;
		float joint = 1.0 - smoothstep(gwx, gwx + fx * 1.5, min(gx, 1.0 - gx));
		// two nail heads at each board end
		vec2 nl = vec2(min(gx, 1.0 - gx) * 2.4, gz * bw);
		float nail = 0.0;
		for (int k = 0; k < 2; k++) {
			float nz = (k == 0 ? 0.11 : 0.31);
			nail = max(nail, 1.0 - smoothstep(0.012, 0.012 + fz * bw * 1.5, length(nl - vec2(0.05, nz))));
		}
		// scratches along the grain and heel scuffs, densest round the rug
		float traffic = 1.0 - smoothstep(4.0, 9.0, length(p * vec2(0.6, 1.0)));
		float sc = texture(noise_tex, vec2(p.x * 0.35, p.y * 14.0) + id * 3.0).r;
		float scratch = (1.0 - smoothstep(0.0, 0.02 + fz * 0.6, abs(sc - 0.5))) * smoothstep(0.55, 0.75, texture(noise_tex, p * 0.9 + 0.2).r);
		float heel = smoothstep(0.62, 0.74, texture(noise_tex, p * vec2(1.6, 3.2) + 7.0).r) * (0.4 + 0.6 * traffic);
		float worn = smoothstep(0.45, 0.75, texture(noise_tex, p * 0.18 + 0.5).r) * traffic;
		// the floor fades out under the rug and its fringe
		float rugm = smoothstep(1.02, 1.08, length(vec2(p.x / 5.2, p.y / 2.86)));
		vec3 dark = vec3(0.06, 0.035, 0.02);
		c = dark;
		a = max(gap * 0.85, max(joint * 0.8, nail * 0.7));
		a = max(a, shade * 0.32);
		a = max(a, scratch * 0.38);
		a = max(a, heel * 0.3);
		// light catch on the far lip and the dull worn patches lighten instead
		float lite = max(catchl * 0.35, worn * 0.16) * (1.0 - a);
		c = mix(c, vec3(0.95, 0.8, 0.6), lite / max(a + lite, 0.001));
		a = (a + lite) * rugm;
		// far boards: let the gaps thin out so they never moire
		a *= 1.0 - smoothstep(0.25, 0.6, fz);
		rough = mix(0.9, 0.45, worn);
	} else {
		float r = length(UV);
		float fall = 1.0 - smoothstep(0.0, 1.0, r);
		// blend_mix adds em * a and dims the floor by (1 - a); keep a small
		em = c * 2.2 * (0.85 + 0.3 * n);
		a = fall * fall * COLOR.a * 0.3;
	}
	ALBEDO = c;
	EMISSION = em;
	ROUGHNESS = rough;
	ALPHA = clamp(a, 0.0, 1.0);
}

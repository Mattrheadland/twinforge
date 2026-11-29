// Star Bridge castle stone: cut stone blocks, a deep blue body that darkens
// upward, a glow at the base that fades into the sky, a magenta rim.
// Round 3: pushed a little darker, cooler and hazier so the fighters in front
// of it separate, and aged like a fairy-tale keep: worn pale block edges and
// chipped corners, a few cracked blocks, soot streaks running down from the
// ledges, pale stardust settled on every upward face, and tiny glowing
// star-moss in the low mortar. Roofs get shingle rows.
// Round 4: blocks bevel toward their joints (normal tilt), towers are built
// from real chamfered courses, so the walls catch the light stone by stone.
// COLOR.rgb = part tint; COLOR.a = 1 for stone blocks, 0 for smooth roofs.
shader_type spatial;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float base_y = 0.0;
uniform float top_y = 16.0;
uniform vec3 base_glow : source_color = vec3(0.42, 0.38, 0.95);
uniform vec3 rim_col : source_color = vec3(0.8, 0.4, 1.0);
uniform vec3 haze : source_color = vec3(0.1, 0.09, 0.26);
uniform float haze_amt = 0.22;
uniform vec3 dust : source_color = vec3(0.72, 0.7, 0.9);
uniform vec3 moss_glow : source_color = vec3(0.4, 1.0, 0.85);
varying vec3 wpos;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float nz(vec2 p) { return texture(noise_tex, p).r; }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float t = clamp((wpos.y - base_y) / (top_y - base_y), 0.0, 1.0);
	vec3 c = COLOR.rgb * mix(1.0, 0.5, t);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float side = 1.0 - smoothstep(0.7, 0.95, abs(wn.y));
	float row = floor(wpos.y / 0.7);
	float u = (wpos.x + wpos.z * 0.7) / 1.3 + hash(vec2(row, 1.0)) * 3.0;
	float fy = fract(wpos.y / 0.7); float fu = fract(u);
	float mortar = (1.0 - smoothstep(0.0, 0.06, fy) * smoothstep(1.0, 0.94, fy)) + (1.0 - smoothstep(0.0, 0.04, fu) * smoothstep(1.0, 0.96, fu));
	mortar = clamp(mortar, 0.0, 1.0) * COLOR.a * side;
	vec2 bid = vec2(row, floor(u));
	float blk = hash(bid);
	c *= mix(1.0, 0.8 + 0.32 * blk, COLOR.a);
	// worn edges: a pale band just inside each block, broken up so corners chip
	float de = min(min(fy, 1.0 - fy) * 0.7, min(fu, 1.0 - fu) * 1.3);
	float worn = (1.0 - smoothstep(0.05, 0.14, de)) * (1.0 - mortar) * smoothstep(0.45, 0.7, nz(wpos.xy * 1.9 + wpos.z * 0.7)) * COLOR.a * side;
	c = mix(c, c * 1.35 + vec3(0.03, 0.03, 0.05), worn * 0.7);
	// a crack across the odd block
	vec2 bl = vec2(fu, fy) - 0.5;
	float crack = (1.0 - smoothstep(0.0, 0.035, abs(bl.y - bl.x * (hash(bid + 3.0) - 0.5) * 1.6 + sin(bl.x * 14.0 + blk * 9.0) * 0.06)))
		* step(0.86, hash(bid + 7.0)) * (1.0 - smoothstep(0.3, 0.45, abs(bl.x))) * COLOR.a * side;
	c = mix(c, c * 0.3, crack * 0.85);
	c = mix(c, c * 0.32, mortar);
	// soot and rain streaks running down the walls from every ledge
	float streak = smoothstep(0.55, 0.8, nz(vec2((wpos.x + wpos.z) * 0.9, wpos.y * 0.04 + 0.3))) * smoothstep(0.3, 0.65, nz(vec2((wpos.x - wpos.z) * 0.35, wpos.y * 0.2)));
	c *= 1.0 - streak * 0.35 * side * COLOR.a;
	// stardust on everything that faces up, thicker in the noise
	float up = smoothstep(0.45, 0.85, wn.y) * smoothstep(0.35, 0.65, nz(wpos.xz * 0.8 + 2.0));
	c = mix(c, dust * 0.55, up * 0.55);
	// roofs: shingle rows with dark lower lips
	float sr = fract(wpos.y / 0.32 + hash(vec2(floor(wpos.y / 0.32), 2.0)) * 0.2);
	c *= mix(1.0, 0.72 + 0.28 * smoothstep(0.0, 0.3, sr), 1.0 - COLOR.a);
	// star-moss: specks glowing in the mortar near the base
	float moss = mortar * smoothstep(0.62, 0.8, nz(wpos.xy * 3.1 + wpos.z)) * (1.0 - smoothstep(0.05, 0.3, t));
	// Round 4: dressed blocks. Each block face bevels toward its joints, so the
	// key light picks out every stone instead of painting lines on a flat wall.
	// The bevel is turned into a world-space normal tilt (the mesh has no
	// tangents) and fades out once a block is only a few pixels on screen.
	float fwb = fwidth(wpos.y) / 0.7;
	float bev = (1.0 - smoothstep(0.08, 0.3, fwb)) * COLOR.a * side;
	float tu = (1.0 - smoothstep(0.0, 0.12, fu)) - (1.0 - smoothstep(0.0, 0.12, 1.0 - fu));
	float tv = (1.0 - smoothstep(0.0, 0.16, fy)) - (1.0 - smoothstep(0.0, 0.16, 1.0 - fy));
	vec3 wt = normalize(vec3(wn.z, 0.0, -wn.x) + vec3(1e-4, 0.0, 0.0));
	vec3 pn = normalize(wn - (wt * tu * 0.55 + vec3(0.0, 1.0, 0.0) * tv * 0.6) * bev);
	NORMAL = normalize((VIEW_MATRIX * vec4(pn, 0.0)).xyz);
	// a slightly bolder block-to-block colour step, cooler in the joints
	c *= mix(1.0, 0.9 + 0.2 * hash(bid + 11.0), COLOR.a * side);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = c * (1.0 - haze_amt);
	ROUGHNESS = mix(0.8, 0.45, 1.0 - COLOR.a) + up * 0.1;
	EMISSION = base_glow * pow(1.0 - t, 3.0) * 0.4 + rim_col * fres * 0.28 * (1.0 - t * 0.5) + haze * haze_amt + moss_glow * moss * 0.9;
}

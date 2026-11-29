// Castle Courtyard building stone (round 3): every wall, gatehouse, tower,
// well and rubble block in one mesh. COLOR.rgb = the block's colour (linear,
// darker at its foot), COLOR.a = block id; UV.x = 1 on the chamfered edges;
// UV2.x = kind (0 stone, 1 the puddle's water surface), UV2.y = puddle rim.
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
uniform vec3 sky_hi : source_color = vec3(0.24, 0.47, 0.82);   // puddle reflection
uniform vec3 sky_lo : source_color = vec3(1.0, 0.72, 0.47);
varying vec3 wpos;
varying vec3 wn;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	if (UV2.x > 0.5) {
		// puddle (round 4): still, muddy water. Slow ripples bend the normal; the
		// surface mirrors a fake world: the warm sunlit wall low down, the sky
		// gradient above it, blended in by fresnel; a muddy rim fades it out.
		float rim = UV2.y;
		float t = TIME * 0.35;
		vec2 q = wpos.xz * 5.0;
		float r1 = kn(vec3(q, t));
		float r2 = kn(vec3(q + vec2(0.06, 0.0), t));
		float r3 = kn(vec3(q + vec2(0.0, 0.06), t));
		float r4 = kn(vec3(q * 2.3 + 7.0, t * 1.6));
		float r5 = kn(vec3(q * 2.3 + vec2(7.06, 7.0), t * 1.6));
		vec3 nw = normalize(vec3(-(r2 - r1) * 0.09 - (r5 - r4) * 0.05, 1.0, -(r3 - r1) * 0.09 - (r5 - r4) * 0.03));
		vec3 nv = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
		NORMAL = nv;
		vec3 rv = reflect(-VIEW, nv);
		vec3 rw = normalize((INV_VIEW_MATRIX * vec4(rv, 0.0)).xyz);
		// where does the reflected ray meet the wall plane (z = -10)?
		float dz = max(-rw.z, 0.05);
		float hy = wpos.y + rw.y * (wpos.z + 10.0) / dz;
		// round 5: a clean sky-and-wall mirror. The old crenel step and the
		// near-black blue wall read as a black comb; now the wall is lit
		// stone (warm left, cool shade right but never dark), its courses
		// soft, its top one straight soft coping line (no teeth), and above
		// it the sky gradient with soft cloud.
		vec3 sky = mix(sky_lo, sky_hi * 1.15, smoothstep(0.0, 0.5, rw.y));
		float cl = smoothstep(0.45, 0.75, kn(vec3(rw.xz / max(rw.y, 0.15) * 1.5, 3.0)));
		sky = mix(sky, vec3(1.0, 0.95, 0.88), cl * 0.45);
		float hx = wpos.x + rw.x * (wpos.z + 10.0) / dz;
		float blur = 0.12 + fwidth(hy) * 2.0;
		float course = smoothstep(0.75, 0.95, fract(hy / 0.4)) * (1.0 - smoothstep(4.8, 5.3, hy)) * (1.0 - smoothstep(0.08, 0.3, fwidth(hy)));
		vec3 wallc = mix(vec3(0.68, 0.54, 0.4), vec3(0.52, 0.54, 0.6), smoothstep(-2.0, 3.0, hx));
		wallc *= 1.0 - 0.12 * course;
		wallc *= 0.85 + 0.25 * smoothstep(0.0, 4.5, hy);
		float top = 5.5 + 0.08 * sin(hx * 0.7);
		vec3 refl = mix(wallc, sky * 1.2, smoothstep(top - blur, top + blur, hy));
		float nd = clamp(dot(nv, VIEW), 0.0, 1.0);
		float fres = mix(0.45, 1.0, pow(1.0 - nd, 3.0));
		// a bright sun glint sparkling on the ripples, and a pale sky sheen at the far edge
		vec3 sd = normalize(vec3(0.86, 0.26, 0.44));
		float glint = pow(clamp(dot(rw, sd), 0.0, 1.0), 180.0) * 6.0;
		// round 6: a lighter, wider muddy margin, so the rim no longer reads as a dark outline
		vec3 mud = vec3(0.15, 0.13, 0.1);
		float wet = 1.0 - smoothstep(0.7, 1.0, rim);
		ALBEDO = mix(vec3(0.01, 0.012, 0.016), mud, smoothstep(0.6, 1.0, rim));
		ROUGHNESS = mix(0.2, 0.5, smoothstep(0.8, 1.0, rim));
		SPECULAR = 0.15;
		EMISSION = (refl * fres * 1.15 + vec3(1.0, 0.85, 0.6) * glint) * wet;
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
		// round 6: dressed kerb (UV2.y 1) and gutter slabs (0.5) sit at floor
		// level but are not wall feet: far less damp and moss on them
		float dressed = UV2.y;
		foot *= 1.0 - 0.75 * dressed;
		c *= mix(1.0, 0.72, foot);
		float mpatch = kn(wpos * 1.7 + 3.0) * 0.7 + m2 * 0.3 * fine;
		float moss = smoothstep(0.5, 0.72, mpatch) * foot * 0.6;
		moss = max(moss, smoothstep(0.6, 0.9, wn.y) * smoothstep(0.48, 0.7, mpatch) * 0.6 * (1.0 - 0.8 * dressed));
		// a damp dark film in the gutter channel
		c *= 1.0 - 0.18 * step(0.25, dressed) * step(dressed, 0.75);
		c = mix(c, moss_col * (0.75 + 0.5 * m2), moss * 0.85);
		rr = mix(rr, 0.95, moss);
		// worn pale arrises on the chamfers, catching the low sun (round 7:
		// more of them, and chipped dark nicks breaking the edge here and there)
		float wn1 = kn(wpos * 6.0 + id * 5.0);
		float wear = edge * smoothstep(0.3, 0.6, wn1);
		c = mix(c, c * 1.28 + vec3(0.03, 0.025, 0.015), wear * 0.6 * (1.0 - moss));
		float chip = edge * smoothstep(0.7, 0.85, kn(wpos * 11.0 + id * 9.0)) * fine;
		c *= 1.0 - 0.35 * chip;
		// mortar depth (round 7): a coursed block's sides sit down in the raked
		// joint, so they fall into shadow, darkest at the back of the joint
		float jside = UV.y;
		c *= mix(1.0, 0.62, smoothstep(0.35, 0.95, jside) * (1.0 - 0.6 * smoothstep(0.5, 0.9, wn.y)));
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
		// round 7: warm light bounced off the sunlit courtyard into the shade,
		// so the shaded tower reads as warm stone, not cold blue (strongest on
		// the right, where the tower drops the wall into shade)
		EMISSION = c * vec3(1.0, 0.75, 0.5) * mix(0.12, 0.34, smoothstep(1.0, 6.0, wpos.x)) * (1.0 - jside * 0.5);
	}
}

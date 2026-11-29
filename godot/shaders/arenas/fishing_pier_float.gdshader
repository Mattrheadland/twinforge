// Fishing Pier floaters and pier timbers (art pass; round 5 adds the timbers).
// One vertex-coloured mesh, one draw, no shadow casting:
//  - boats and buoys bob and roll on the swell (UV = pivot x, z; UV2 = phase,
//    bob amount); COLOR.a = 1.
//  - pilings, cross-beams and the rim board (UV2 = 0, so they never move):
//    COLOR.a picks the surface, COLOR.rgb carries its data.
//      a ~ 0.00  wood side: r = ridge (0 groove .. 1 ridge), g = rope wear,
//                b = tone; UV = (across, along the grain) in metres
//      a ~ 0.12  end grain: UV = offset from the pith in metres
//      a ~ 0.25  barnacle: UV.x = 0 at the opening .. 1 at the foot
//      a ~ 0.37  shadowed void under the deck: UV.y = 0 at the deck .. 1 at the sea
//  - round 6 fishing boat (bobs like the floaters): a ~ 0.95 hull paint (red
//    antifouling and a boot stripe painted from the undisplaced height, rust
//    streaks from the rail, chips, grime), 0.93 painted superstructure, 0.91
//    varnished wood, 0.89 glass, 0.87 metal.
shader_type spatial;
#include "res://shaders/kit/kit_common.gdshaderinc"
uniform float rough = 0.55;
uniform float speed = 1.0;
uniform float water_y = -0.6;
varying vec3 wpos;
varying vec3 lpos;
void vertex() {
	lpos = VERTEX;
	vec3 piv = vec3(UV.x, 0.0, UV.y);
	float ph = UV2.x; float amp = UV2.y;
	if (amp > 0.0) {
		float t = TIME * speed + ph;
		vec3 lp = VERTEX - piv;
		float roll = sin(t * 0.8) * amp * 0.35;
		float pitch = sin(t * 0.63 + 1.7) * amp * 0.22;
		lp = vec3(lp.x, lp.y * cos(roll) - lp.z * sin(roll), lp.y * sin(roll) + lp.z * cos(roll));
		lp = vec3(lp.x * cos(pitch) - lp.y * sin(pitch), lp.x * sin(pitch) + lp.y * cos(pitch), lp.z);
		VERTEX = piv + lp + vec3(0.0, sin(t) * amp, 0.0);
	}
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
// wet line, green slime and a pale salt tide mark just above the sea
vec3 sea_wear(vec3 c, float h, float n, inout float rr) {
	float wet = 1.0 - smoothstep(0.12, 0.45 + 0.12 * n, h);
	c = mix(c, c * vec3(0.26, 0.24, 0.22), wet);
	float slime = (1.0 - smoothstep(0.08, 0.26 + 0.1 * n, h)) * smoothstep(-0.05, 0.02, h);
	vec3 alg = mix(vec3(0.05, 0.11, 0.02), vec3(0.16, 0.27, 0.05), n);
	c = mix(c, alg, slime * 0.9);
	float under = 1.0 - smoothstep(-0.12, 0.0, h);
	c = mix(c, vec3(0.01, 0.02, 0.012), under * 0.8);
	float salt = smoothstep(0.035, 0.0, abs(h - 0.46 - 0.05 * n)) * 0.3;
	c = mix(c, vec3(0.45, 0.43, 0.38), salt);
	rr = mix(rr, 0.18, max(wet, slime));
	return c;
}
void fragment() {
	float kind = COLOR.a;
	float rr = rough;
	vec3 c;
	float h = wpos.y - water_y;
	float spec = 0.5;
	if (kind > 0.96) {
		// buoys, fenders, the rowboat
		c = COLOR.rgb;
		float n = kn(wpos * 6.0) * 0.6 + kn(wpos * 21.0) * 0.4;
		c *= 0.9 + 0.2 * n;
		float wl = 1.0 - smoothstep(-0.1, 0.2, h);
		c = mix(c, c * vec3(0.35, 0.45, 0.35), wl);
		c = weather(c, wpos + vec3(0.0, 0.6, 0.0), 0.0, rr);
		rr = mix(rr, 0.2, wl);
	} else if (kind > 0.86) {
		// the fishing boat
		c = COLOR.rgb;
		float hl = lpos.y - water_y;
		float n = kn(lpos * 5.0) * 0.6 + kn(lpos * 17.0) * 0.4;
		float along = lpos.x * 0.94 + lpos.z * 0.34;
		bool paint = kind > 0.92;
		if (kind > 0.94) {
			// waterline: red antifouling under a white boot stripe
			float bt = 0.06 + 0.02 * sin(along * 0.7);
			c = mix(c, vec3(0.92, 0.9, 0.85), 1.0 - smoothstep(bt + 0.1, bt + 0.115, hl));
			c = mix(c, vec3(0.42, 0.07, 0.05), 1.0 - smoothstep(bt - 0.005, bt + 0.005, hl));
			// green-brown scum just above the sea
			c = mix(c, c * vec3(0.45, 0.5, 0.35), (1.0 - smoothstep(0.0, 0.18, hl)) * smoothstep(-0.05, 0.0, hl) * 0.6);
		}
		if (paint) {
			// rust streaks bleeding down from the rail and the fittings
			float col = kn(vec3(along * 9.0, 0.0, 3.0));
			float st = kn(vec3(along * 26.0, lpos.y * 1.1, 1.0));
			float src = kind > 0.94 ? smoothstep(0.35, 1.2, hl) : 0.6 + 0.4 * kn(vec3(along * 3.0, lpos.y * 2.0, 8.0));
			float rust = smoothstep(0.62, 0.85, st) * smoothstep(0.55, 0.8, col) * src;
			c = mix(c, vec3(0.3, 0.1, 0.035), rust * 0.55);
			// chipped paint: small flecks showing dark primer
			float chip = smoothstep(0.84, 0.87, kn(lpos * 19.0 + 4.0)) * smoothstep(0.5, 0.75, n);
			c = mix(c, vec3(0.1, 0.075, 0.06), chip * 0.55);
			c *= 0.9 + 0.16 * n;
			rr = 0.62 - 0.15 * (1.0 - rust);
			spec = 0.45;
			// warm sunset bounce off the sea, so the sun-shaded paint stays
			// warm cream and blue instead of sinking into lavender
			EMISSION = c * vec3(0.3, 0.2, 0.1) * (kind > 0.94 ? 0.5 : 1.0);
		} else if (kind > 0.9) {
			// varnished wood: grain, worn dull patches
			float g = kn(vec3(along * 3.0, lpos.y * 40.0, lpos.z * 40.0));
			c *= 0.8 + 0.4 * g;
			c *= 0.85 + 0.2 * n;
			rr = 0.5;
			spec = 0.5;
		} else if (kind > 0.88) {
			// glass: dark, reflecting a warm sky band, a soft cabin glow
			float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
			c = mix(vec3(0.02, 0.025, 0.035), vec3(0.6, 0.34, 0.26), 0.08 + 0.4 * fr);
			EMISSION = vec3(0.16, 0.09, 0.035) * (0.6 + 0.4 * n);
			rr = 0.08;
			spec = 0.8;
		} else {
			// metal: galvanised, rust at the joints
			c *= 0.75 + 0.35 * n;
			c = mix(c, vec3(0.28, 0.1, 0.04), smoothstep(0.7, 0.85, kn(lpos * 11.0)) * 0.6);
			rr = 0.4;
			spec = 0.7;
		}
		c = weather(c, lpos + vec3(0.0, 0.6, 0.0), 0.0, rr);
	} else if (kind < 0.06) {
		// weathered timber: silver-grey sun-bleached top, brown below, grain
		vec2 uv = UV;
		float ridge = COLOR.r;
		float fw = length(fwidth(uv));
		float fine = 1.0 - smoothstep(0.015, 0.07, fw);
		float wob = kn(vec3(uv.y * 1.3, uv.x * 2.0, COLOR.b * 9.0)) * 0.5;
		float g1 = kn(vec3((uv.x + wob) * 18.0, uv.y * 0.9, COLOR.b * 7.0));
		float g2 = kn(vec3((uv.x + wob) * 47.0, uv.y * 2.2, 3.0));
		float grain = mix(0.5, g1 * 0.6 + g2 * 0.4, fine);
		vec3 dry = mix(vec3(0.15, 0.11, 0.075), vec3(0.27, 0.235, 0.19), smoothstep(0.45, 1.1, h));
		dry *= 0.85 + 0.3 * COLOR.b;
		float lines = smoothstep(0.42, 0.3, g1) * fine;
		c = dry * (0.5 + 0.85 * grain) * mix(0.35, 1.0, smoothstep(0.0, 0.7, ridge)) * (1.0 - lines * 0.45);
		// dark streaks running down from the bolts and the deck
		float st = smoothstep(0.6, 0.85, kn(vec3(uv.x * 4.0, uv.y * 0.3, 2.0))) * smoothstep(0.2, 0.9, h);
		c *= 1.0 - st * 0.35;
		// rope wear: a polished, paler, frayed band where lines rub
		float rope = COLOR.g;
		c = mix(c, c * 1.5 + vec3(0.03, 0.025, 0.012), rope * (0.6 + 0.4 * g1));
		rr = mix(0.85, 0.55, rope);
		c = sea_wear(c, h, kn(vec3(uv.x * 2.5, 0.0, COLOR.b * 5.0)), rr);
	} else if (kind < 0.18) {
		// end grain: growth rings round the pith, radial checks
		float d = length(UV);
		float a = atan(UV.y, UV.x);
		float rings = 0.5 + 0.5 * sin(d * 120.0 + kn(vec3(UV * 9.0, 1.0)) * 4.0);
		c = mix(vec3(0.17, 0.12, 0.08), vec3(0.34, 0.27, 0.18), rings);
		float chk = smoothstep(0.06, 0.0, abs(fract(a * 0.95 + 0.3) - 0.5)) * smoothstep(0.02, 0.1, d);
		c *= 1.0 - chk * 0.6;
		c *= 0.8 + 0.25 * kn(vec3(UV * 20.0, 4.0));
		rr = 0.9;
	} else if (kind < 0.31) {
		// barnacle: chalky ridged plates round a dark opening
		float u = UV.x;
		float plates = 0.6 + 0.4 * kn(wpos * 90.0);
		c = mix(vec3(0.02, 0.02, 0.02), vec3(0.5, 0.48, 0.42) * plates, smoothstep(0.12, 0.3, u));
		c = mix(c, c * vec3(0.55, 0.6, 0.5), smoothstep(0.7, 1.0, u) * 0.6);
		c = mix(c, c * 0.45, 1.0 - smoothstep(-0.05, 0.12, h));
		rr = 0.75;
	} else {
		// the dark under the deck: deeper toward the back, a little sea light at the foot
		float v = UV.y;
		c = mix(vec3(0.012, 0.012, 0.016), vec3(0.05, 0.06, 0.08), smoothstep(0.4, 1.0, v));
		c *= 0.8 + 0.4 * kn(vec3(wpos.x * 3.0, wpos.y * 9.0 + TIME * 0.6, 0.0)) * smoothstep(0.5, 1.0, v);
		rr = 1.0;
		spec = 0.0;
	}
	ALBEDO = stage_light(c, wpos);
	ROUGHNESS = rr;
	SPECULAR = spec;
}

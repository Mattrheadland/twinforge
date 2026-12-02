// Wanda's shack at night (cine/sets/wanda_shack.gd, own work): planks, stone, iron and cloth in
// one merged mesh, lit by hand so the room needs no engine lights and no shadow maps:
//   - the moon through the back window: each point traces back toward the moon to the window's
//     plane, so only what the window can see is lit, with the cross of the mullions in the patch
//     (soft edges that widen with distance, like a real window's light)
//   - a cool sky glow through the open door
//   - the cauldron's green light (glow_*) and Pip's warm glow (pip_*) as soft point lights
//   - a dim blue ambient, darker low down and in the corners
// COLOR.rgb is the surface's tint; COLOR.a says what it is: 0 planks running along X, 0.2 along
// Y, 0.4 along Z, 0.6 stone, 0.8 iron, 1.0 cloth or paper. No colour outside the story's own:
// cold moon blue, the brew's green, Pip's gold.
shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 amb_up : source_color = vec3(0.13, 0.15, 0.25);
uniform vec3 amb_dn : source_color = vec3(0.05, 0.05, 0.08);
uniform float amb_e = 1.0;
uniform float floor_y = 0.0;
uniform vec3 moon_col : source_color = vec3(0.62, 0.72, 1.0);
uniform float moon_e = 1.0;
uniform vec3 moon_dir = vec3(-0.25, -0.62, 0.78);   // the way the moonlight travels
uniform vec4 win = vec4(0.05, 0.75, 0.8, 1.5);      // the window's opening: x0, x1, y0, y1 (world)
uniform float win_z = -1.9;                          // ... in the plane z = win_z (world)
uniform float win_cross = 0.022;                      // half width of the mullions
uniform vec3 door_pos = vec3(-2.3, 0.65, 0.8);
uniform vec3 door_col : source_color = vec3(0.3, 0.4, 0.7);
uniform float door_e = 0.35;
uniform vec3 glow_pos = vec3(0.0);
uniform vec3 glow_col : source_color = vec3(0.35, 1.0, 0.42);
uniform float glow_e = 0.0;
uniform float glow_r = 2.8;
uniform vec3 pip_pos = vec3(0.0, -50.0, 0.0);
uniform vec3 pip_col : source_color = vec3(1.0, 0.8, 0.45);
uniform float pip_e = 0.0;
uniform float pip_r = 2.0;
uniform float dust = 0.55;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float pt(vec3 p, vec3 n, vec3 at, float r) {
	vec3 l = at - p;
	float d = length(l);
	float att = clamp(1.0 - d / r, 0.0, 1.0);
	att *= att;
	return att * (0.25 + 0.75 * max(dot(n, l / max(d, 0.001)), 0.0));
}

void fragment() {
	vec3 n = normalize(wnrm);
	float kind = COLOR.a;
	vec3 tint = COLOR.rgb;
	// grain: planks streak along their own axis, stone and cloth are blotchy
	vec2 gc;
	if (kind < 0.1) gc = vec2(wpos.x * 0.18, (wpos.y + wpos.z) * 4.0);
	else if (kind < 0.3) gc = vec2(wpos.y * 0.18, (wpos.x + wpos.z) * 4.0);
	else if (kind < 0.5) gc = vec2(wpos.z * 0.18, (wpos.x + wpos.y) * 4.0);
	else gc = wpos.xz * 1.3 + wpos.y * 0.7;
	float g = texture(noise, gc).r;
	float g2 = texture(noise, gc * 3.1 + vec2(0.37, 0.11)).r;
	vec3 alb = tint;
	if (kind < 0.5) {
		float streak = 0.5 + 0.5 * sin(g * 38.0 + g2 * 6.0);
		alb *= 0.78 + 0.3 * streak + 0.12 * (g2 - 0.5);
	} else if (kind < 0.7) {
		alb *= 0.7 + 0.5 * g * g2 + 0.2 * (g2 - 0.5);
	} else if (kind < 0.9) {
		alb *= 0.75 + 0.4 * g2;
	} else {
		alb *= 0.88 + 0.22 * g2;
	}
	// dust settled on everything that faces up
	alb = mix(alb, vec3(0.42, 0.42, 0.45), dust * smoothstep(0.55, 1.0, n.y) * (0.5 + 0.5 * g2));
	// ambient: a little light from above, darker low down
	float low = smoothstep(0.0, 0.5, wpos.y - floor_y);
	vec3 light = mix(amb_dn, amb_up, n.y * 0.5 + 0.5) * amb_e * (0.6 + 0.4 * low);
	// the moon through the window: trace back toward the moon to the window's plane
	float lit = 0.0;
	if (moon_dir.z > 0.01 && wpos.z > win_z + 0.002) {
		float t = (wpos.z - win_z) / moon_dir.z;
		vec3 h = wpos - moon_dir * t;
		float pen = 0.008 + 0.025 * t;
		float inx = smoothstep(win.x - pen, win.x + pen, h.x) * smoothstep(win.y + pen, win.y - pen, h.x);
		float iny = smoothstep(win.z - pen, win.z + pen, h.y) * smoothstep(win.w + pen, win.w - pen, h.y);
		float cx = smoothstep(win_cross + pen, win_cross - pen * 0.5, abs(h.x - (win.x + win.y) * 0.5));
		float cy = smoothstep(win_cross + pen, win_cross - pen * 0.5, abs(h.y - (win.z + win.w) * 0.5));
		lit = inx * iny * (1.0 - max(cx, cy)) * max(dot(n, -moon_dir), 0.0);
		// the old glass is dusty: the patch is a little mottled
		lit *= 0.8 + 0.25 * texture(noise, h.xy * 2.0).r;
	}
	light += moon_col * moon_e * lit;
	light += door_col * door_e * pt(wpos, n, door_pos, 3.2);
	light += glow_col * glow_e * pt(wpos, n, glow_pos, glow_r);
	light += pip_col * pip_e * pt(wpos, n, pip_pos, pip_r);
	vec3 col = alb * light;
	// iron catches a sheen of whatever light is about
	if (kind > 0.7 && kind < 0.9) {
		vec3 v = normalize(CAMERA_POSITION_WORLD - wpos);
		float rim = pow(1.0 - max(dot(n, v), 0.0), 3.0);
		col += rim * (glow_col * glow_e * pt(wpos, n, glow_pos, glow_r) * 1.6 + moon_col * 0.06 + pip_col * pip_e * pt(wpos, n, pip_pos, pip_r));
	}
	ALBEDO = col;
}

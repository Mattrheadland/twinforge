// The night outside Wanda's shack (cine/sets/wanda_shack.gd, own work), on the inside of a big
// sphere round the room: what the window and the open door look out on. A deep blue night with
// stars, thin clouds silvered on the moon's side, a ragged black treeline of cypress and moss,
// the bog's dark water under it with a low mist, and fireflies far off in the trees. The moon
// itself sits high above the window (only its light shows in the room and on the clouds).
shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, shadows_disabled, depth_draw_opaque;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 center = vec3(0.0);
uniform vec3 moon_at = vec3(0.25, 0.62, -0.78);        // direction to the moon
uniform vec3 zenith : source_color = vec3(0.015, 0.025, 0.075);
uniform vec3 horizon : source_color = vec3(0.1, 0.14, 0.27);
uniform vec3 moon_col : source_color = vec3(0.7, 0.8, 1.0);
uniform vec3 trees : source_color = vec3(0.012, 0.018, 0.03);
uniform vec3 water : source_color = vec3(0.03, 0.045, 0.07);
uniform vec3 mist : source_color = vec3(0.2, 0.25, 0.38);

varying vec3 dir;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	dir = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - center;
}

void fragment() {
	vec3 d = normalize(dir);
	vec3 m = normalize(moon_at);
	float az = atan(d.x, -d.z);
	float el = d.y;
	float mk = max(dot(d, m), 0.0);
	vec3 sky = mix(horizon, zenith, smoothstep(0.0, 0.7, el));
	sky += moon_col * (pow(mk, 12.0) * 0.18 + pow(mk, 3.0) * 0.05);
	// stars, twinkling
	vec2 sc = vec2(az * 60.0, el * 60.0);
	vec2 sid = floor(sc);
	float s = step(0.965, hash(sid)) * smoothstep(0.42, 0.0, length(fract(sc) - 0.5));
	s *= 0.5 + 0.5 * sin(TIME * (1.0 + hash(sid + 2.0) * 3.0) + hash(sid) * 40.0);
	sky += vec3(0.75, 0.82, 1.0) * s * smoothstep(0.03, 0.2, el) * 0.9;
	// thin clouds drifting, lit on the moon's side
	vec2 cc = vec2(az * 1.6 + TIME * 0.004, el * 5.0);
	float cl = smoothstep(0.5, 0.8, texture(noise, cc * 0.5).r * 0.7 + texture(noise, cc * 1.7).r * 0.4);
	cl *= smoothstep(0.02, 0.15, el) * smoothstep(0.75, 0.3, el);
	vec3 cloud = mix(vec3(0.05, 0.06, 0.12), moon_col * 0.42, pow(mk, 2.0));
	sky = mix(sky, cloud, cl * 0.8);
	// the treeline: cypress spires and humps, ragged with moss
	float tl = 0.035 + 0.05 * texture(noise, vec2(az * 0.9, 0.3)).r + 0.06 * pow(texture(noise, vec2(az * 3.7, 0.7)).r, 3.0);
	tl += 0.05 * pow(max(0.0, sin(az * 23.0 + texture(noise, vec2(az, 0.1)).r * 8.0)), 18.0);
	float below_trees = smoothstep(tl + 0.004, tl - 0.004, el);
	vec3 col = mix(sky, trees, below_trees);
	// fireflies, far off in the trees
	vec2 fc = vec2(az * 40.0, el * 90.0 + TIME * 0.05);
	vec2 fid = floor(fc);
	float ff = step(0.985, hash(fid + 9.0)) * smoothstep(0.35, 0.0, length(fract(fc) - 0.5));
	ff *= 0.5 + 0.5 * sin(TIME * 2.0 + hash(fid) * 30.0);
	col += vec3(0.7, 1.0, 0.35) * ff * below_trees * step(0.0, el) * 0.8;
	// the bog's water under the trees: dark, a dim copy of the sky, mist lying on it
	if (el < 0.0) {
		vec3 refl = mix(horizon, zenith, smoothstep(0.0, 0.5, -el)) * 0.5;
		col = mix(water, refl, 0.4 + 0.2 * texture(noise, vec2(az * 6.0, -el * 30.0 + TIME * 0.02)).r);
	}
	col = mix(col, mist, smoothstep(0.06, 0.0, abs(el - 0.01)) * 0.45);
	ALBEDO = col;
}

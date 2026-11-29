// Fishing Pier sea (art pass): the kit water plus a bright sun-glint path aimed
// at the low sun, sparse whitecaps, and foam rings round pilings and rocks.
shader_type spatial;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.07, 0.16, 0.3);
uniform vec3 shallow : source_color = vec3(0.12, 0.36, 0.45);
uniform vec3 sky : source_color = vec3(0.95, 0.62, 0.5);
uniform vec3 sun_dir = vec3(0.45, 0.06, -0.88);
uniform vec3 sun_col : source_color = vec3(1.0, 0.75, 0.45);
uniform float glint = 6.0;
uniform float ripple = 0.7;
uniform float caps = 0.6;
uniform vec4 foam_pts[16];
uniform int foam_count = 0;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float nz(vec2 p) { return texture(noise_tex, p).r; }
void fragment() {
	float tt = TIME * 0.02;
	vec2 p = wpos.xz;
	vec2 o1 = vec2(tt, tt * 0.6); vec2 o2 = vec2(-tt * 1.3, tt * 0.4); vec2 o3 = vec2(tt * 0.5, -tt * 1.8);
	float a = nz(p * 0.045 + o1); float b = nz(p * 0.16 + o2); float c3 = nz(p * 0.55 + o3);
	float ax = nz(p * 0.045 + o1 + vec2(0.01, 0.0)) - a; float az = nz(p * 0.045 + o1 + vec2(0.0, 0.01)) - a;
	float bx = nz(p * 0.16 + o2 + vec2(0.01, 0.0)) - b; float bz = nz(p * 0.16 + o2 + vec2(0.0, 0.01)) - b;
	float cx = nz(p * 0.55 + o3 + vec2(0.01, 0.0)) - c3; float cz = nz(p * 0.55 + o3 + vec2(0.0, 0.01)) - c3;
	float dist = length(CAMERA_POSITION_WORLD - wpos);
	float nearf = smoothstep(5.0, 20.0, dist);
	vec2 slope = vec2(ax + bx * 0.7 + cx * 0.35 * nearf, az + bz * 0.7 + cz * 0.35 * nearf) * 7.0 * ripple * mix(0.2, 1.0, nearf);
	vec3 wn = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 v = normalize(CAMERA_POSITION_WORLD - wpos);
	float fres = pow(1.0 - clamp(dot(wn, v), 0.0, 1.0), 4.0);
	vec3 col = mix(shallow, deep, smoothstep(0.3, 0.7, a));
	// deep shade right under the deck front
	col *= mix(0.45, 1.0, nearf);
	col = mix(col, sky, clamp(fres * 0.85, 0.0, 0.85) * mix(0.3, 1.0, nearf));
	// sun glint path: tight sparkles plus a broad warm band toward the sun
	vec3 sd = normalize(sun_dir);
	vec3 r = reflect(-v, wn);
	float s = max(dot(r, sd), 0.0);
	float spark = pow(s, 1400.0) * 40.0 + pow(s, 160.0) * 2.0;
	float band = pow(s, 14.0) * 0.6;
	vec3 em = sun_col * (spark + band) * glint * 0.1;
	// whitecaps, fading out with distance so they never shimmer
	float wc = smoothstep(0.74, 0.8, b * 0.6 + c3 * 0.55 + a * 0.2 - 0.05) * caps * smoothstep(9.0, 16.0, dist) * (1.0 - smoothstep(30.0, 70.0, dist));
	// foam rings round pilings and rocks
	float fm = 0.0;
	for (int i = 0; i < foam_count; i++) {
		vec4 f = foam_pts[i];
		float d = length(p - f.xy) - f.z;
		float ringf = (1.0 - smoothstep(0.0, f.w, d)) * step(-0.05, d);
		ringf *= smoothstep(0.32, 0.6, c3 + 0.3 * sin(d * 9.0 - TIME * 1.6));
		fm = max(fm, ringf * 0.75);
	}
	float foam = clamp(max(wc, fm), 0.0, 1.0);
	col = mix(col, vec3(0.95, 0.9, 0.86), foam);
	ALBEDO = col;
	ROUGHNESS = mix(mix(0.4, 0.08, nearf), 0.7, foam);
	SPECULAR = mix(0.2, 0.55, nearf);
	EMISSION = em * (1.0 - foam) + col * foam * 0.15;
	NORMAL_MAP = normalize(vec3(-slope.x, -slope.y, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.6;
}

// Inverted-hull ink line, same idea as the three.js game's outline, thinner.
shader_type spatial;
render_mode cull_front, unshaded, depth_draw_opaque;
uniform float width = 0.010;
uniform vec3 ink : source_color = vec3(0.078, 0.067, 0.102);
void vertex() { VERTEX += NORMAL * width; }
void fragment() { ALBEDO = ink; }

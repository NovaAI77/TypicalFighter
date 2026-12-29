shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
uniform float dark = .6;
void fragment() { vec2 p = UV * 2.0 - 1.0; float r = dot(p, p); ALBEDO = vec3(.02, .015, .03); ALPHA = dark * pow(max(1.0 - r, 0.0), 1.6); }

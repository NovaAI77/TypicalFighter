shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform float width = .009; // the soft normals are kept in the vertex colours, so the line has no gaps at sharp edges
void vertex() { VERTEX += normalize(COLOR.rgb * 2.0 - 1.0) * width; }
void fragment() { ALBEDO = vec3(.006, .003, .005); }

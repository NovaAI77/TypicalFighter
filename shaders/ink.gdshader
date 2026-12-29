shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
#include "flop_inc.gdshaderinc"
uniform float width = .0068; uniform float unit = .01;
void vertex() { flap(VERTEX, NORMAL, CUSTOM0.r); tail(VERTEX, NORMAL, COLOR.r); VERTEX += soft(NORMAL, COLOR, UV2) + NORMAL * width * unit; }
void fragment() { ALBEDO = vec3(.006, .003, .005); }

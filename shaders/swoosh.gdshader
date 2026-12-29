shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec4 col : source_color = vec4(1.0);
void fragment() { float u = clamp(UV.x, 0.0, 1.0), v = clamp(UV.y, 0.0, 1.0); float f = pow(max(1.0 - u, .0001), 1.6) * clamp(COLOR.a, 0.0, 1.0); float s = 1.0 - smoothstep(.1, 1.0, v); float lines = .75 + .25 * sin(v * 40.0); ALBEDO = col.rgb * .9; ALPHA = clamp(f * s * s * lines * .5, 0.0, 1.0); }

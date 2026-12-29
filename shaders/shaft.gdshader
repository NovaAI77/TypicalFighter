shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never, cull_disabled;
uniform vec4 col : source_color = vec4(1.0, .75, .4, 1.0); uniform float top = .10; uniform float lean = 0.0; uniform float amount = .2;
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1, 0), vec2(127.1, 311.7)), dot(i + vec2(0, 1), vec2(127.1, 311.7)), dot(i + vec2(1, 1), vec2(127.1, 311.7)))) * 43758.5); return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y); }
void fragment() { float y = UV.y; float x = (UV.x - .5 - lean * (y - .5)) / mix(top, .46, y); float body = smoothstep(1.0, .25, abs(x)); float streak = .55 + .45 * n2(vec2(x * 7.0 + TIME * .05, TIME * .12)); float dust = .7 + .3 * n2(vec2(UV.x * 9.0 - TIME * .10, y * 7.0 + TIME * .06)); ALBEDO = col.rgb; ALPHA = amount * body * streak * dust * smoothstep(1.0, .15, y) * smoothstep(.0, .05, y); }

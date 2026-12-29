shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never, depth_test_disabled, cull_disabled;
uniform vec4 col : source_color = vec4(1.0, .92, .6, 1.0); uniform float amount = 0.0; uniform float bolt = 0.0; uniform float seed = 0.0;
float h1(float x) { return fract(sin(x * 91.7 + seed) * 43758.5); }
float zig(float y, float f) { float i = floor(y * f); return mix(h1(i), h1(i + 1.0), fract(y * f)) - .5; }
void fragment() { float x = UV.x - .5; float beam = smoothstep(.5, .10, abs(x) / mix(.55, 1.0, UV.y)); float streak = .7 + .3 * sin(x * 40.0 + TIME * 1.5) * sin(x * 17.0 - TIME); float edge = smoothstep(.0, .06, UV.y) * smoothstep(1.0, .93, UV.y); float a = beam * streak * .5 * edge;
	float w = zig(UV.y, 9.0) * .55 * (1.0 - UV.y * .7) + zig(UV.y, 25.0) * .16; float d = abs(x - w); float core = smoothstep(.055, .02, d) * bolt; float glow = smoothstep(.30, .0, d) * .6 * bolt; ALBEDO = mix(col.rgb, vec3(1.0), core) * (1.0 + core * 1.5); ALPHA = clamp((a + core + glow) * amount, 0.0, 1.0); }

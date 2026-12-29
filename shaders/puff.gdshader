shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
uniform vec4 col : source_color = vec4(.7, .72, .78, 1.0); uniform float age = 0.0; uniform float seed = 0.0; uniform float inked = 1.0;
float h(float n) { return fract(sin(n * 91.7 + seed) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); float a = h(dot(i, vec2(1.0, 57.0))), b = h(dot(i + vec2(1, 0), vec2(1.0, 57.0))), c = h(dot(i + vec2(0, 1), vec2(1.0, 57.0))), d = h(dot(i + vec2(1, 1), vec2(1.0, 57.0))); return mix(mix(a, b, f.x), mix(c, d, f.x), f.y); }
float cloud(vec2 p) { // how far outside the lumps
	float d = length(p) - .50;
	for (int i = 0; i < 8; i++) { float a = (float(i) + h(float(i)) * .7) * .785 + age * .5; float r = .20 + .13 * h(float(i) + 9.0); d = min(d, length(p - vec2(cos(a), sin(a)) * .46) - r); }
	return d; }
void vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz * length(MODEL_MATRIX[0].xyz), 0.0), vec4(INV_VIEW_MATRIX[1].xyz * length(MODEL_MATRIX[1].xyz), 0.0), vec4(INV_VIEW_MATRIX[2].xyz * length(MODEL_MATRIX[2].xyz), 0.0), MODEL_MATRIX[3]); }
void fragment() {
	vec2 p = (UV - .5) * 2.0; p.y = -p.y; float d = cloud(p); float n = vn(p * 3.2 + seed) * .6 + vn(p * 7.0 - seed) * .4;
	float hole = smoothstep(.40, 1.0, age) * 1.15 - n; // worn through as it gets old
	float w = fwidth(d) + .004; if (d > 0.0 || hole > 0.0) discard;
	float line = max(smoothstep(-.075 - w, -.075, d), smoothstep(-.10, -.07, hole)) * inked;
	float sh = cloud(p - vec2(-.16, .20)); float swirl = smoothstep(.030, .012, abs(length(p - vec2(h(3.0) - .5, h(4.0) - .6) * .5) - .20 - n * .12)) * step(p.x * .6 - p.y, .25);
	vec3 c = col.rgb; c = mix(c, c * vec3(.62, .64, .76), smoothstep(-.17, -.15, sh)); c = mix(c, c * 1.28 + .03, smoothstep(-.52, -.56, cloud(p - vec2(-.10, .14)) - n * .10)); c = mix(c, c * .55, swirl * .55 * inked);
	ALBEDO = mix(c, vec3(.03, .03, .05), line); ALPHA = 1.0;
}

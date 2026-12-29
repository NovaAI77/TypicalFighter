shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
uniform float age = 0.0; uniform float seed = 0.0; uniform vec4 hot : source_color = vec4(1.0, .35, .12, 1.0);
float h(float n) { return fract(sin(n * 91.7 + seed) * 43758.5453); }
void fragment() {
	vec2 p = (UV - .5) * 2.0; float r = length(p), a = atan(p.y, p.x) / 6.28318 + .5; float grow = smoothstep(0.0, .06, age); float d = 1.0;
	for (int i = 0; i < 11; i++) { // each arm wanders outward and thins, some split
		float k = float(i); float len = (.55 + .45 * h(k)) * grow; float c = (k + h(k + 20.0) * .8) / 11.0; float wob = 0.0; float s = r * 9.0; float j = floor(s); wob = mix(h(k * 7.0 + j), h(k * 7.0 + j + 1.0), fract(s)) - .5;
		float e = abs(fract(a - c + wob * .055 / (r + .22) * r + .5) - .5) * 6.28318 * r; d = min(d, e - .034 * (1.0 - r / max(len, .01)));
		if (h(k + 40.0) > .4 && r > .3) { float e2 = abs(fract(a - c - (r - .3) * .10 * sign(h(k + 50.0) - .5) + wob * .03 + .5) - .5) * 6.28318 * r; d = min(d, e2 - .020 * (1.0 - r / max(len * .85, .01))); } }
	float pit = r - .13 * grow * (1.0 + .5 * (h(floor(a * 17.0)) - .5)); d = min(d, pit);
	float m = smoothstep(.006, -.004, d); float rim = smoothstep(.030, .004, d) * (1.0 - m); float cool = 1.0 - smoothstep(.05, .35, age); float fade = 1.0 - smoothstep(.70, 1.0, age);
	if (m + rim < .02) discard;
	ALBEDO = mix(mix(vec3(.30, .34, .42), hot.rgb, cool), mix(vec3(.012, .012, .018), hot.rgb * 1.4, cool * smoothstep(.5, .0, r)), m); ALPHA = max(m, rim * .8) * fade * smoothstep(1.0, .8, r);
}

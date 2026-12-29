shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back, depth_draw_never;
uniform float pop = 0.0;
void fragment() {
	float f = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0); vec3 n = normalize(NORMAL); float w = fwidth(f);
	float ink = smoothstep(.93 - w, .93, f); float rim = smoothstep(.55, .92, f); float hex = 0.0;
	vec2 p = n.xy * 7.0; vec2 q = vec2(p.x + p.y * .57735, p.y * 1.1547); vec2 i = fract(q) - .5; hex = smoothstep(.40, .47, max(abs(i.x), abs(i.y))) * (.10 + pop * .55);
	float shine = smoothstep(.24, .20, length((n.xy - vec2(-.45, .52)) * vec2(1.0, 1.7))) + .6 * smoothstep(.08, .06, length(n.xy - vec2(-.66, .22))); float low = smoothstep(.05, .0, abs(length(n.xy) - .80)) * step(n.y, -.2) * step(0.0, n.x);
	ALBEDO = mix(mix(vec3(.10, .42, .95), vec3(.75, .93, 1.0), clamp(shine + low * .7 + pop * .4, 0.0, 1.0)), vec3(.01, .03, .10), ink); ALPHA = clamp(.13 + rim * .42 + hex + shine * .75 + low * .5 + ink + pop * .18, 0.0, 1.0);
}

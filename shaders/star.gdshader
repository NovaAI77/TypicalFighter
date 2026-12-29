shader_type spatial;
render_mode unshaded, depth_test_disabled, blend_mix, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0); uniform float t = 0.0; uniform float seed = 0.0; uniform float ring = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p), a = atan(p.y, p.x); float grow = 1.0 - pow(1.0 - t, 3.0);
	if (ring < .5) {
		float k = 9.0; float w = abs(fract(a / 6.28318 * k + seed) - .5) * 2.0; float len = .45 + .5 * fract(sin(floor(a / 6.28318 * k + seed) * 12.9 + seed) * 43758.5);
		float edge = mix(.22, len, pow(w, 2.6)) * (.45 + .6 * grow); float s = 1.0 - smoothstep(edge - .02, edge, r); float core = 1.0 - smoothstep(edge * .55 - .03, edge * .55, r); float hole = smoothstep(t * 1.1 - .35, t * 1.1 - .25, r);
		ALBEDO = mix(col.rgb * 1.3, vec3(1.35), core); ALPHA = s * hole * (1.0 - smoothstep(.7, 1.0, t));
	} else { float q = .25 + .65 * grow; float s = smoothstep(q - .035 - .10 * (1.0 - t), q - .02, r) * (1.0 - smoothstep(q, q + .02, r)); ALBEDO = col.rgb * 1.2; ALPHA = s * (1.0 - t) * .8; }
}

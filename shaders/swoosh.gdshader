shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never;
// u runs from the fist back along its path, v from the outer edge in. Look 0: light. 1: ink and flat colour. 2: both, bigger.
uniform vec4 col : source_color = vec4(1.0); uniform int look = 1;
float h(float x) { return fract(sin(x * 127.1) * 43758.5); }
float n1(float x) { float i = floor(x), f = fract(x); return mix(h(i), h(i + 1.0), f * f * (3.0 - 2.0 * f)); }
void fragment() {
	float u = clamp(UV.x, 0.0, 1.0), v = clamp(UV.y, 0.0, 1.0); float life = COLOR.a; float hair = n1(v * 26.0) * .6 + n1(v * 61.0 + 7.0) * .4;
	float reach = 1.0 - u * 1.02; vec3 c = vec3(0.0); float a = 0.0; float solid = 0.0;
	if (look != 1) { // light: a hot edge, colour falling away behind it
		float edge = exp(-pow((v - .10) / .10, 2.0)); float body = pow(1.0 - v, 1.7) * (.45 + .75 * hair); float fade = pow(max(reach, 0.0), 1.25) * smoothstep(0.0, .35, life) * smoothstep(0.0, .04, v);
		c = mix(col.rgb * 1.5, vec3(1.0), clamp(edge * 1.1, 0.0, 1.0)) * (edge * 1.15 + body * .8) * fade * (look == 2 ? 1.15 : .95); a = clamp((edge * .5 + body * .28) * fade, 0.0, 1.0); solid = a;
	}
	if (look >= 1) { // a brush stroke: dry at the end, ink round the outside
		float dry = step(u * 1.18 + (1.0 - life) * .55, .55 + hair * .62); float inn = .80 + .16 * n1(u * 9.0) ; float shape = step(v, inn) * dry;
		vec3 band = v < .085 ? vec3(.02, .02, .03) : v < .30 ? vec3(1.0, .99, .95) : v < .60 ? mix(col.rgb, vec3(1.0), .18) : col.rgb * .62; float rim = step(inn - .07, v); band = mix(band, vec3(.02, .02, .03), rim);
		float k = shape * (look == 2 ? step(v, .34) * .92 : (v > .60 ? .72 : .95)); c = mix(c, band * k, k); a = max(a, k); solid = max(solid, k);
	}
	ALBEDO = c; ALPHA = a; PREMUL_ALPHA_FACTOR = solid;
}

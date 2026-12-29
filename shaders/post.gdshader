shader_type canvas_item;
// The last coat: a darker frame, a little film grain, and when somebody gets hit hard the picture jumps outward.
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap, repeat_disable; uniform float kick = 0.0; uniform vec2 at = vec2(.5); uniform float drawn = 0.0; uniform float low = 0.0;
void fragment() {
	vec2 uv = SCREEN_UV; vec2 d = uv - at; float r = length(d * vec2(1.6, 1.0)); vec3 c = vec3(0.0);
	if (kick > .01) { float a = kick * .045 * smoothstep(.08, .7, r); for (int i = 0; i < 6; i++) { float k = float(i) / 5.0; vec2 o = d * a * k; c.r += texture(scr, uv - o * 1.25).r; c.g += texture(scr, uv - o).g; c.b += texture(scr, uv - o * .75).b; } c /= 6.0; } else c = texture(scr, uv).rgb;
	if (drawn < .5) { float l = dot(c, vec3(.3, .59, .11)); c = mix(c, c * c * (3.0 - 2.0 * c), .28); c = mix(vec3(l), c, 1.10); c += (vec3(.02, .035, .06) * (1.0 - l) - vec3(.0, .006, .02) * l) * .55; } // deeper, cooler shadows, warmer lights
	float v = length((uv - .5) * vec2(1.15, 1.0)); c *= 1.0 - smoothstep(.40, .82, v) * (drawn > .5 ? .22 : .52); c = mix(c, c * vec3(1.15, .55, .50), low * smoothstep(.35, .75, v) * (.55 + .45 * sin(TIME * 6.0)));
	c += (fract(sin(dot(FRAGCOORD.xy + fract(TIME) * 61.0, vec2(12.98, 78.2))) * 43758.5) - .5) * (drawn > .5 ? .0 : .022); COLOR = vec4(c, 1.0);
}

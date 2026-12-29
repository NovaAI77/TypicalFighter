shader_type spatial;
render_mode depth_draw_never, shadows_disabled, blend_mix;
uniform float grow = 0.0; uniform float seed = 0.0;
void fragment() { vec2 p = (UV - .5) * 2.0; float a = atan(p.y, p.x); float edge = .72 + .10 * sin(a * 3.0 + seed) + .07 * sin(a * 5.0 - seed * 2.0) + .04 * sin(a * 9.0 + seed); float r = length(p) / max(edge * grow, .001); float body = smoothstep(1.0, .96, r); if (body < .02) discard; float ink = smoothstep(.86, .93, r); float shine = smoothstep(.10, .06, abs(length(p - vec2(-.12, -.10)) - .34)) * step(p.x + p.y, -.25);
	ALBEDO = mix(mix(vec3(.93, .74, .10), vec3(1.0, .90, .35), smoothstep(.7, .1, r)), vec3(.05, .04, .02), ink); ALBEDO = mix(ALBEDO, vec3(1.0), shine * .8); ROUGHNESS = .08; SPECULAR = .8; ALPHA = body * mix(.82, 1.0, ink); }

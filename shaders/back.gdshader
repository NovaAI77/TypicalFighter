shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float drawn = 0.0;
varying vec3 w; void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { float h = clamp(w.y / 11.0, 0.0, 1.0); vec3 c = mix(vec3(.205, .225, .275), vec3(.060, .072, .098), pow(h, .65)); float glow = exp(-dot(vec2(w.x * .075, (w.y - 2.5) * .16), vec2(w.x * .075, (w.y - 2.5) * .16))); c += vec3(.105, .085, .110) * glow; c += (fract(sin(dot(FRAGCOORD.xy, vec2(12.98, 78.2))) * 43758.5) - .5) / 200.0; ALBEDO = pow(c, vec3(2.2)); 
	if (drawn > .5) { // speed lines behind them, dots fading upward
		vec2 q = mat2(vec2(.7071, .7071), vec2(-.7071, .7071)) * FRAGCOORD.xy / 8.5; float dt = length(fract(q) - .5); vec2 o = w.xy - vec2(0.0, 1.2); float a = atan(o.y, o.x); float ray = step(.5, fract(a * 9.0 / 3.14159)); vec3 k = mix(vec3(.99, .80, .30), vec3(.99, .70, .20), ray); k = mix(k, vec3(.93, .36, .16), step(dt, smoothstep(2.0, 15.0, length(o)) * .72)); k = mix(k, vec3(1.0, .95, .78), exp(-dot(o, o) * .022) * .7); ALBEDO = pow(k, vec3(2.2)) * .92; }
}

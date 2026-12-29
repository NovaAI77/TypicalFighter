shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
// Plain floor: a line every half metre, a brighter one every two, and the two edges you can't walk past.
varying vec3 w; uniform float edge = 6.4; uniform float drawn = 0.0;
float line(vec2 p, float every, float wide) { vec2 q = abs(fract(p / every + .5) - .5) * every; vec2 e = fwidth(p) * 1.2 + .0001; vec2 l = 1.0 - smoothstep(vec2(wide), vec2(wide) + e, q); l *= clamp(wide * 5.0 / e, 0.0, 1.0); return max(l.x, l.y); }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float far = smoothstep(8.0, 25.0, length(w.xz - vec2(0.0, 2.0)));
	vec3 c = vec3(.150, .172, .205); c = mix(c, vec3(.27, .31, .37), line(w.xz, .5, .006) * .8); c = mix(c, vec3(.42, .49, .58), line(w.xz, 2.0, .014));
	float e = 1.0 - smoothstep(.02, .02 + fwidth(w.x) * 1.5, abs(abs(w.x) - edge)); c = mix(c, vec3(1.0, .55, .15), e);
	vec3 lin = pow(c * 1.12, vec3(2.2)); vec3 haze = pow(vec3(.205, .225, .275), vec3(2.2)); // the colours above are as seen on the screen
	float pool = exp(-dot(w.xz * vec2(.17, .30), w.xz * vec2(.17, .30))); // light falls on the middle of the floor
	ALBEDO = lin * (1.0 - far) * (.75 + pool * .7); EMISSION = haze * far * .92 + lin * (.10 + .30 * pool) * (1.0 - far); ROUGHNESS = .22; METALLIC = .35; SPECULAR = .5;
	if (drawn > .5) { // printed on paper
		vec3 paper = vec3(.93, .87, .72); vec3 ink = vec3(.03, .03, .05); float fog = smoothstep(6.0, 16.0, length(w.xz - vec2(0.0, 2.0)));
		vec2 q = mat2(vec2(.7071, .7071), vec2(-.7071, .7071)) * FRAGCOORD.xy / 8.5; float dt = length(fract(q) - .5); float tone = smoothstep(-6.0, 5.0, w.z) * .30 + .10; vec3 k = mix(vec3(.96, .52, .22), paper, .25); k = mix(k, k * vec3(.80, .52, .38), step(dt, tone));
		k = mix(k, ink, max(line(w.xz, 2.0, .020), line(w.xz, .5, .004) * .35) * (1.0 - fog)); k = mix(k, ink, e); vec3 kl = pow(k, vec3(2.2)); ALBEDO = kl * .12; EMISSION = kl * .74; ROUGHNESS = 1.0; METALLIC = 0.0; SPECULAR = 0.0; }
}

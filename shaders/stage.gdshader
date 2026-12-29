shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
// A painted picture thrown onto a real back wall and a real floor, from the spot it was painted from. One picture, true depth.
uniform sampler2D pic : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float drawn = 0.0; uniform float level = 0.0; // 1: the floor
const float FAR = -3.67; const float EYE = 5.4; const float WIDE = 16.1; const float TALL = 6.71; const float HORIZON = .452; const float H = 1.657;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float s = (EYE - FAR) / max(EYE - w.z, .35); vec2 uv = vec2(.5 + w.x * s / WIDE, HORIZON - (w.y - H) * s / TALL);
	float past = max(uv.y - 1.0, 0.0); vec2 q = vec2(uv.x < 0.0 ? -uv.x : uv.x > 1.0 ? 2.0 - uv.x : uv.x, uv.y > 1.0 ? 2.0 - uv.y : max(uv.y, .002)); q = clamp(q, vec2(.002), vec2(.998));
	vec3 c = texture(pic, q).rgb;
	if (level > .5) { // past the bottom of the picture: more of the same bare concrete
		vec2 g = abs(fract(w.xz * vec2(.17, .30) + vec2(.5, .2)) * 2.0 - 1.0); vec3 bare = texture(pic, vec2(mix(.385, .60, g.x), mix(.835, .975, g.y))).rgb; float mixin = max(smoothstep(.90, .995, uv.y), smoothstep(.06, .0, uv.x) + smoothstep(.94, 1.0, uv.x)); c = mix(c, bare * .82, clamp(mixin, 0.0, 1.0)); }
	float side = smoothstep(-.10, .06, uv.x) * smoothstep(1.10, .94, uv.x); if (level > .5) side = smoothstep(9.5, 6.5, abs(w.x)); float roof = smoothstep(-.35, .05, uv.y); float front = level > .5 ? mix(1.0, .30, smoothstep(.6, 3.6, w.z)) : 1.0;
	// the monitors flicker, the bulb swings a little in its brightness
	float cyan = smoothstep(.02, .16, min(c.g, c.b) - c.r) * step(.38, q.x) * step(q.x, .57) * step(.34, q.y) * step(q.y, .60); float t = TIME; float flick = .5 + .5 * sin(t * 11.0 + sin(t * 3.7) * 4.0) * sin(t * 2.3); float scan = .92 + .08 * sin(q.y * 1400.0 + t * 9.0);
	c = mix(c, c * (1.35 + flick * .35) * scan, cyan);
	float bulb = exp(-dot((q - vec2(.253, .06)) * vec2(3.2, 1.4), (q - vec2(.253, .06)) * vec2(3.2, 1.4)) * 9.0); c *= 1.0 + bulb * (.22 + .10 * sin(t * 1.7) + .05 * sin(t * 23.0) * step(.93, sin(t * .9)));
	c += vec3(.02, .10, .14) * exp(-dot((q - vec2(.476, .50)) * vec2(3.0, 2.0), (q - vec2(.476, .50)) * vec2(3.0, 2.0)) * 6.0) * (.25 + .20 * flick);
	if (level < .5) c = mix(c, vec3(dot(c, vec3(.33))) * vec3(.9, .95, 1.1), .16) * .80; // the wall steps back a little, so the fighters read
	c *= side * roof * front;
	if (drawn > .5) {
		vec3 f = textureLod(pic, q, 2.6).rgb; float l0 = max(dot(f, vec3(.3, .55, .15)), .0008); float l1 = pow((floor(pow(l0, .4545) * 6.0) + .75) / 6.0, 2.2); f *= l1 / l0; f = clamp(mix(vec3(dot(f, vec3(.33))), f, 1.7), 0.0, 1.0);
		vec2 h = mat2(vec2(.7071, .7071), vec2(-.7071, .7071)) * FRAGCOORD.xy / 8.5; float dt = length(fract(h) - .5); float dark = 1.0 - smoothstep(.0, .55, pow(l0, .4545)); f = mix(f * 1.5, f * .62, step(dt, dark * .46)); float line = smoothstep(.55, .35, dot(c, vec3(.33)) / max(dot(textureLod(pic, q, 4.5).rgb, vec3(.33)) * side * roof * front, .001)); c = mix(f, vec3(.01), line) * side * roof * front; }
	ALBEDO = c; EMISSION = c * (level > .5 ? .60 : 1.32); ROUGHNESS = 1.0;
}
void light() { if (level > .5) DIFFUSE_LIGHT += LIGHT_COLOR * min(ATTENUATION, 1.0) * smoothstep(.0, .3, dot(NORMAL, LIGHT)) * .42; }

shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap, repeat_disable; uniform sampler2D past : filter_linear, repeat_disable; uniform int kind = 1; uniform float lines = 102.0; uniform sampler2D cut : filter_nearest, repeat_disable;
vec3 hue(vec3 c, float a) { const vec3 k = vec3(.57735); float s = sin(a), o = cos(a); return c * o + cross(k, c) * s + k * dot(k, c) * (1.0 - o); }
float bay(vec2 p) { ivec2 i = ivec2(mod(p, vec2(4.0))); int m[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5}; return (float(m[i.y * 4 + i.x]) + .5) / 16.0 - .5; }
void fragment() {
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE; vec2 uv = SCREEN_UV; vec3 c;
	if (kind == 2) { // 200 lines, a handful of colours, a checkerboard for everything in between
		float px = max(2.0, floor(res.y / lines)); vec2 cell = floor(uv * res / px); vec2 u0 = (cell + .5) * px / res; if (texture(cut, u0 / (ceil(res / px) * px / res)).a < .5) { COLOR = texture(scr, uv); } else { vec2 q = px * .25 / res; c = vec3(0.0); for (int i = 0; i < 4; i++) c += textureLod(scr, u0 + q * vec2(float(i % 2) * 2.0 - 1.0, float(i / 2) * 2.0 - 1.0), 0.0).rgb; c *= .25;
		float l = dot(c, vec3(.3, .59, .11)); c = mix(vec3(l), c, 1.45); c = pow(max(c, 0.0), vec3(.88)) * 1.06; c = floor(c * vec3(9.0, 9.0, 8.0) + .5 + bay(cell) * .22) / vec3(9.0, 9.0, 8.0); c *= .95 + .05 * step(.5, fract(uv.y * res.y / px));
		COLOR = vec4(c, 1.0); }
	} else { // the walls breathe, colours slide, everything leaves itself behind
		float t = TIME; vec2 d = uv - .5; float r = length(d * vec2(res.x / res.y, 1.0)); float edge = smoothstep(.06, .55, r); vec2 w = vec2(sin(uv.y * 11.0 + t * 1.3) + .5 * sin(uv.y * 23.0 - t * 1.9 + uv.x * 6.0), cos(uv.x * 9.0 - t * 1.1) + .5 * sin(uv.x * 19.0 + t * 1.6 + uv.y * 5.0)) * (.0035 + .0095 * edge); float sw = sin(t * .45) * .22 * edge; vec2 u2 = .5 + mat2(vec2(cos(sw), sin(sw)), vec2(-sin(sw), cos(sw))) * d * (1.0 + .025 * sin(t * .9 + r * 9.0)) + w; u2 = 1.0 - abs(1.0 - abs(u2)); float s = .004 + .010 * edge; vec2 n = normalize(d + 1e-4);
		c = vec3(textureLod(scr, u2 + n * s, 0.0).r, textureLod(scr, u2, 0.0).g, textureLod(scr, u2 - n * s, 0.0).b); float l = dot(c, vec3(.3, .59, .11));
		vec3 rb = .5 + .5 * cos(6.283 * (vec3(0.0, .33, .67) + l * 1.4 + r * .9 - t * .11 + .12 * sin(uv.x * 7.0 + t))); c = hue(c, (.55 + 1.5 * edge) * sin(t * .35 + r * 4.0)); c = mix(c, rb * (.25 + l * 1.25), .22 + .42 * edge); c = mix(vec3(dot(c, vec3(.33))), c, 1.25);
		vec3 g = vec3(0.0); for (int i = 1; i < 4; i++) { float k = float(i); vec2 p = .5 + d * (1.0 - .035 * k) + w * k; g = max(g, hue(texture(past, clamp(p, .001, .999)).rgb, k * 1.9 + t * .5) * (.62 - .13 * k)); } c = max(c, g * (.35 + .65 * edge)); COLOR = vec4(c, 1.0); }
}

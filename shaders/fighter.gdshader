shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
#include "flop_inc.gdshaderinc"
// Painted look: a soft-edged shadow with a warm blush where it starts, cool light from the floor and sky, a bright edge from behind, and a sheen on hair, leather and denim.
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic;
uniform float raven = 0.0; // 1: her blacks are glossy hair, not cloth
uniform vec3 tint = vec3(1.0); // other clothes for the second player
uniform float cold = 0.0; // 1: locked, all the colour gone
uniform float drawn = 0.0; // 1: flat, like a drawing. One clean shadow, no shine
uniform float flash = 0.0; uniform float debug = 0.0;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic; uniform sampler2D rm : filter_linear_mipmap; uniform float detail = 0.0; // the dents, seams and creases, and what is shiny
uniform float room = 0.0; // 1: lit by the basement: monitors behind, the bulb up on the left, the kitchen door on the right
varying float shine; varying float metal;
varying vec4 vc; varying float tallness; varying float flesh; varying vec3 paint;
void vertex() { vc = COLOR; tallness = UV2.y; flap(VERTEX, NORMAL, CUSTOM0.r); tail(VERTEX, NORMAL, COLOR.r); VERTEX += soft(NORMAL, COLOR, UV2); }
void fragment() {
	vec3 c = texture(skin, UV).rgb;
	if (drawn > .5) { vec3 flat_ = textureLod(skin, UV, 4.2).rgb; float grit = dot(c, vec3(.33)) / max(dot(textureLod(skin, UV, 5.5).rgb, vec3(.33)), .01); float l0 = max(dot(flat_, vec3(.3, .55, .15)), .001); float l1 = pow((floor(pow(l0, .4545) * 5.0) + .62) / 5.0, 2.2); flat_ *= l1 / l0; float g0 = dot(flat_, vec3(.33)); c = clamp(mix(vec3(g0), flat_, 1.45), 0.0, 1.0); c = mix(c, c * .12, smoothstep(.42, .30, grit)); }
	float mx = max(c.r, max(c.g, c.b)), mn = min(c.r, min(c.g, c.b)), sat = (mx - mn) / max(mx, .01);
	float hue = smoothstep(.65, 1.05, (c.r - c.g) / max(c.g - c.b + .02, .02)) * step(c.b, c.g + .02);
	flesh = smoothstep(.45, .65, mx) * hue * smoothstep(.76, .64, sat) * smoothstep(.035, .08, sat); // peach to brown, but not cloth, hair or cream socks
	float pale = flesh * smoothstep(.40, .10, sat);
	c = mix(c, c * vec3(1.0, .88, .80), pale * .8); // some were painted nearly white: a little life in the skin
	c = mix(c * tint, c, flesh);
	c = mix(c, vec3(dot(c, vec3(.33))) * vec3(.75, .95, 1.35) + vec3(.02, .035, .07), cold * .85);
	float gloss = raven * smoothstep(.05, .015, mx) * smoothstep(.76, .82, tallness); // only up on the head c += gloss * vec3(.009, .007, .020);
	c = mix(c, vc.rgb + vc.a * vec3(1.0, 1.0, 0.0), debug); paint = c; ALBEDO = c; ROUGHNESS = .8;
	vec3 n = normalize(NORMAL); shine = .25; metal = 0.0;
	if (detail > .0) {
		vec3 nt = texture(bumps, UV).xyz * 2.0 - 1.0; vec3 p1 = dFdx(VERTEX), p2 = dFdy(VERTEX); vec2 u1 = dFdx(UV), u2 = dFdy(UV); vec3 q1 = cross(p2, n), q2 = cross(n, p1);
		vec3 T = q1 * u1.x + q2 * u2.x, Bt = q1 * u1.y + q2 * u2.y; float mxl = max(dot(T, T), dot(Bt, Bt)); if (mxl > 0.0) { float iv = inversesqrt(mxl); n = normalize(T * iv * nt.x * detail - Bt * iv * nt.y * detail + n * max(nt.z, .2)); NORMAL = n; }
		vec2 o = texture(rm, UV).rg; shine = 1.0 - o.r; metal = o.g; }
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz; float sky = dot(n, up) * .5 + .5;
	vec3 fill = mix(vec3(.30, .27, .33), vec3(.42, .47, .58), sky); // from below and from above
	float edge = pow(1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0), 3.4); vec3 back = normalize((VIEW_MATRIX * vec4(-.55, .45, -.7, 0.0)).xyz); vec3 back2 = normalize((VIEW_MATRIX * vec4(.75, .1, -.65, 0.0)).xyz);
	float rim = smoothstep(.12, .42, edge * smoothstep(-.1, .7, dot(n, back))); float rim2 = smoothstep(.12, .5, edge * smoothstep(0.0, .8, dot(n, back2)));
	rim *= 1.0 - vc.a * .85; rim2 *= 1.0 - vc.a * .85;
	float ground = mix(.72, 1.0, smoothstep(0.0, .45, tallness)); // legs stand in a little more shade
	float band = pow(clamp(1.0 - abs(dot(n, normalize(up + VIEW * .9)) - .78) * 5.0, 0.0, 1.0), 2.0);
	EMISSION = gloss * (band * vec3(.05, .045, .12) + edge * vec3(.10, .08, .22)) + c * fill * ground + (c * 1.1 + .025) * (rim * vec3(.95, .82, .62) + rim2 * vec3(.35, .55, .95)) * .7;
	if (room > .5 && drawn < .5) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 v = normalize(VIEW); float nv = 1.0 - clamp(dot(n, v), 0.0, 1.0); vec3 sum = vec3(0.0);
		vec3 at[3] = { vec3(-.4, 1.9, -2.3), vec3(-3.9, 4.0, -.9), vec3(3.9, 2.8, -2.0) }; vec3 tone[3] = { vec3(.22, .78, 1.0), vec3(1.0, .66, .30), vec3(1.0, .74, .40) }; float power[3] = { 1.7, 3.2, 3.0 };
		for (int i = 0; i < 3; i++) { vec3 L = at[i] - wp; float far_ = length(L); L = (VIEW_MATRIX * vec4(L / far_, 0.0)).xyz; float nl = dot(n, L); float fall = power[i] / (1.0 + far_ * far_ * .32); float r = smoothstep(.20, .42, pow(nv, 1.7) * smoothstep(-.15, .75, nl)); float s = pow(max(dot(n, normalize(L + v)), 0.0), mix(12.0, 70.0, shine)) * (.10 + shine * .9 + metal * 1.6); sum += tone[i] * fall * (r * (.16 + c * 2.1) + smoothstep(.0, .55, nl) * c * .20 + smoothstep(.25, .55, s) * (.10 + c * .5) * (1.0 - vc.a * .6)); }
		float low = smoothstep(-.02, .55, wp.y); vec3 amb = mix(vec3(.29, .22, .19), vec3(.25, .29, .38), sky); // warm off the floor, cold from the dark ceiling
		EMISSION = c * amb * mix(.55, 1.0, low) + sum + gloss * edge * vec3(.05, .05, .12); }
	{ float hit_ = smoothstep(.40, .52, flash); vec3 blast = mix(vec3(1.0, .42, .10), vec3(1.0, .97, .90), smoothstep(.10, .45, dot(n, normalize(VIEW)))); EMISSION = mix(EMISSION, blast * 1.05, hit_); ALBEDO = mix(ALBEDO, vec3(0.0), hit_); } // a hit burns white for a blink, hot at the edges
	if (drawn > .5) EMISSION = c * vec3(.46, .36, .66) + vec3(1.0, .93, .8) * flash * .35;
}
void light() {
	float d = dot(NORMAL, LIGHT); float w = fwidth(d) + .05; float shade = min(ATTENUATION, 1.0);
	if (drawn > .5) { // two tones, and printed dots where they meet
		vec2 q = mat2(vec2(.7071, .7071), vec2(-.7071, .7071)) * FRAGCOORD.xy / 8.5; float dot_ = length(fract(q) - .5); float lit2 = d * smoothstep(.45, .55, shade); float e = smoothstep(-.10, .10, smoothstep(-.05, .55, lit2) * .86 - dot_); e = max(e, step(.52, lit2)) * step(.0, lit2);
		DIFFUSE_LIGHT += LIGHT_COLOR * e * mix(vec3(.235, .275, .15), vec3(.235, .275, .15), 1.0); }
	else {
	float lit = smoothstep(.04 - w, .10 + w, d) * smoothstep(.25, .75, shade); float deep = smoothstep(.45, .95, d);
	float blush = smoothstep(-.35, .05, d) * (1.0 - smoothstep(.05, .35, d)) * flesh; // light glowing through at the edge of the shadow
	DIFFUSE_LIGHT += LIGHT_COLOR * (lit * (.245 + deep * .09) + blush * vec3(.055, .008, .0));
	vec3 h = normalize(LIGHT + VIEW); float s = smoothstep(.55, .75, pow(max(dot(NORMAL, h), 0.0), mix(46.0, 14.0, vc.r))) * lit * (1.0 - flesh * .75);
	DIFFUSE_LIGHT += LIGHT_COLOR * s * (.05 + vc.r * .06);
	float g = pow(max(dot(NORMAL, h), 0.0), mix(18.0, 90.0, shine)); DIFFUSE_LIGHT += LIGHT_COLOR * smoothstep(.35, .65, g) * lit * (shine * .22 + metal * .5);
	}
}

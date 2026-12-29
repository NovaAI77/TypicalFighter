// The soft parts, shared by the skin and its ink line so they never come apart. Everything is in the mesh's own space; rig.gd sets it.
uniform vec3 s_hair = vec3(0.0); uniform vec3 s_chest = vec3(0.0); uniform vec3 s_belly = vec3(0.0); uniform vec3 s_behind = vec3(0.0);
uniform vec3 s_chest_r = vec3(0.0); uniform vec3 s_behind_r = vec3(0.0); // the right side swings by itself
uniform float ripple = 0.0; uniform float ripple_t = 0.0;
vec3 soft(vec3 n, vec4 c, vec2 at) {
	float x = abs(at.x), h = at.y;
	float legs = (1.0 - smoothstep(.17, .20, x)) * smoothstep(.16, .26, h) * (1.0 - smoothstep(.38, .46, h));
	float arms = smoothstep(.14, .19, x) * (1.0 - smoothstep(.25, .29, x)) * smoothstep(.50, .58, h);
	float skin = max(max(c.b, c.a), max(c.g * .8, max(arms * .8, legs)));
	float lr = smoothstep(-.045, .045, at.x); vec3 ch = mix(s_chest_r, s_chest, lr), be = mix(s_behind_r, s_behind, lr);
	return s_hair * c.r + ch * c.g + s_belly * (c.b + arms * .40) + be * (c.a + legs * .30 * (1.0 - c.a)) + n * ripple * skin * sin(h * 52.0 + x * 16.0 - ripple_t);
}

// A long ponytail hangs from one point and bends more toward its end. rig.gd works out where the end is.
uniform vec4 tail_q = vec4(0.0, 0.0, 0.0, 1.0); uniform vec3 tail_p = vec3(0.0);
void tail(inout vec3 v, inout vec3 n, float t) {
	if (t < .003 || tail_q.w > .99999) return;
	float a = acos(clamp(tail_q.w, -1.0, 1.0)) * smoothstep(0.0, .8, t); vec3 ax = normalize(tail_q.xyz); vec4 q = vec4(ax * sin(a), cos(a));
	v = tail_p + (v - tail_p) + 2.0 * cross(q.xyz, cross(q.xyz, v - tail_p) + q.w * (v - tail_p)); n = n + 2.0 * cross(q.xyz, cross(q.xyz, n) + q.w * n);
}

// A long gown: a front and a back panel, each a flap on a hinge at the hips.
uniform vec4 flap_f = vec4(0.0, 0.0, 0.0, 1.0); uniform vec4 flap_b = vec4(0.0, 0.0, 0.0, 1.0); uniform vec3 flap_fp = vec3(0.0); uniform vec3 flap_bp = vec3(0.0); uniform float gown = 0.0;
void flap(inout vec3 v, inout vec3 n, float t) {
	if (gown < .5 || abs(t) < .002) return;
	vec4 f = t > 0.0 ? flap_f : flap_b; vec3 p = t > 0.0 ? flap_fp : flap_bp; float a = acos(clamp(f.w, -1.0, 1.0)); if (a < .001) return;
	a *= smoothstep(0.0, .5, abs(t)) * (1.0 - .35 * smoothstep(.45, 1.0, abs(t))); vec4 q = vec4(normalize(f.xyz) * sin(a), cos(a)); vec3 d = v - p;
	v += 2.0 * cross(q.xyz, cross(q.xyz, d) + q.w * d); n += 2.0 * cross(q.xyz, cross(q.xyz, n) + q.w * n);
}

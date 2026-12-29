shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0); uniform float t = 0.0;
void fragment() { vec2 p = vec2(UV.x * 4.4, (UV.y - .5) * 3.0); float r = length(p); float a = abs(atan(p.y, p.x)); float zig = abs(fract(atan(p.y, p.x) * 9.0) - .5) * .035; float d = abs(r - zig - (.15 + t * 3.6)); float w = mix(.10, .035, t); float open_ = smoothstep(.55, .42, a); float face_ = smoothstep(w, w * .55, d) * open_; float ink = smoothstep(w + .055, w + .03, d) * open_; if (ink < .02) discard; ALBEDO = mix(vec3(.02, .02, .04), col.rgb * 1.15, face_); ALPHA = ink * (1.0 - smoothstep(.55, 1.0, t)); }

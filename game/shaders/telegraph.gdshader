shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Ground danger marker. shape 0 circle, 1 cone (angle = half width), 2 rect (lane).
// UV spans the quad: circle/cone centered, rect from one end.
instance uniform float progress = 0.0;
instance uniform float shape = 0.0;
instance uniform float half_angle = 1.0;
instance uniform vec4 tint = vec4(1.0, 0.2, 0.1, 1.0);

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float inside = 0.0;
	float fill = 0.0;
	float edge = 0.0;
	if (shape < 0.5) {
		float r = length(uv);
		inside = step(r, 1.0);
		edge = smoothstep(0.86, 0.97, r) * inside;
		fill = step(r, progress) * inside;
	} else if (shape < 1.5) {
		float r = length(uv);
		float a = abs(atan(uv.x, -uv.y));
		inside = step(r, 1.0) * step(a, half_angle);
		float ea = smoothstep(half_angle - 0.08, half_angle, a);
		edge = max(smoothstep(0.88, 0.98, r), ea) * inside;
		fill = step(r, progress) * inside;
	} else {
		// rect: x across (-1..1), y along (0..1 mapped from -1..1)
		float along = UV.y;
		inside = 1.0;
		edge = max(smoothstep(0.82, 0.97, abs(uv.x)), smoothstep(0.96, 1.0, along));
		fill = step(1.0 - along, progress);
	}
	float pulse = 0.75 + 0.25 * sin(TIME * 14.0);
	vec3 c = tint.rgb * (inside * 0.14 + fill * 0.32 + edge * 0.9 * pulse);
	ALBEDO = c * tint.a;
}

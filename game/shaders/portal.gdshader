shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Exit whirlpool on the ground.
uniform vec4 tint : source_color = vec4(0.4, 0.95, 1.0, 1.0);
void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float r = length(uv);
	float a = atan(uv.y, uv.x);
	float sw = sin(a * 5.0 + r * 12.0 - TIME * 6.0) * 0.5 + 0.5;
	float ring = smoothstep(1.0, 0.85, r) * smoothstep(0.2, 0.6, r);
	float core = smoothstep(0.5, 0.0, r);
	ALBEDO = tint.rgb * (ring * (0.4 + sw * 0.9) + core * 1.2) * tint.a;
}

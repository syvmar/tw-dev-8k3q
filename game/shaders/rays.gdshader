shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Sun shafts through water: tall soft planes that fade at ends and sway.
uniform vec4 tint : source_color = vec4(0.5, 0.9, 1.0, 0.12);
void fragment() {
	float x = UV.x;
	float s = sin(x * 9.0 + TIME * 0.4) * 0.5 + 0.5;
	s *= sin(x * 23.0 - TIME * 0.7) * 0.5 + 0.5;
	float fade = smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.55, UV.y);
	float side = smoothstep(0.0, 0.2, x) * smoothstep(1.0, 0.8, x);
	ALBEDO = tint.rgb * s * fade * side * tint.a;
}

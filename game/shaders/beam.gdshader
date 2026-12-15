shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Glowing beam/streak. UV.x across, UV.y along.
instance uniform vec4 tint = vec4(0.5, 0.9, 1.0, 1.0);
void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float core = smoothstep(1.0, 0.0, x);
	core = pow(core, 2.0);
	float flick = 0.8 + 0.2 * sin(TIME * 40.0 + UV.y * 30.0);
	ALBEDO = tint.rgb * core * tint.a * flick * 2.5;
}

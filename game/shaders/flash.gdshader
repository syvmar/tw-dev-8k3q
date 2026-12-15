shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
// Overlay used on creatures: white hit flash, red wind-up glow, elite rim.
instance uniform float flash = 0.0;
instance uniform float windup = 0.0;
instance uniform vec4 rim_col = vec4(0.0);
void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	vec3 c = vec3(1.0) * flash * 0.9;
	c += vec3(1.0, 0.15, 0.05) * windup * (0.25 + fres * 1.4);
	c += rim_col.rgb * rim_col.a * fres * 2.0;
	c += vec3(0.25, 0.55, 0.65) * fres * 0.35;
	ALBEDO = c;
}

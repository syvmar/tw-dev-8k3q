shader_type spatial;
render_mode cull_back;
// Procedural seabed / ground: two-tone noise, ripples, sun caustics, lava cracks.
uniform vec3 col1 : source_color = vec3(0.75, 0.68, 0.5);
uniform vec3 col2 : source_color = vec3(0.45, 0.55, 0.5);
uniform sampler2D noise_a : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_b : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float caustic = 1.0;
uniform float lava = 0.0;
uniform float ripple = 1.0;
uniform vec2 arena = vec2(26.0, 34.0);
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float caus(vec2 p, float t) {
	// layered moving cell pattern approximating water caustics
	vec2 q = p * 0.55;
	float c = 0.0;
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		vec2 o = vec2(sin(t * 0.35 + fi * 2.1), cos(t * 0.28 + fi * 1.3)) * 1.7;
		float n = texture(noise_b, q * (0.18 + fi * 0.07) + o * 0.05).r;
		c += pow(1.0 - abs(n * 2.0 - 1.0), 7.0);
	}
	return c / 3.0;
}

void fragment() {
	vec2 p = wpos.xz;
	float big = texture(noise_a, p * 0.025).r;
	float mid = texture(noise_a, p * 0.11 + 3.1).r;
	float fine = texture(noise_b, p * 0.45).r;
	vec3 c = mix(col2, col1, smoothstep(0.25, 0.75, big * 0.7 + mid * 0.3));
	c *= 0.85 + fine * 0.3;
	// sand ripples
	float rp = sin(p.x * 2.2 + p.y * 0.8 + mid * 6.0) * 0.5 + 0.5;
	c *= 1.0 - ripple * 0.08 * rp;
	// darken toward arena edge
	vec2 e = abs(p) / arena;
	float edge = smoothstep(0.85, 1.15, max(e.x, e.y));
	c *= 1.0 - edge * 0.55;
	ALBEDO = c;
	ROUGHNESS = 0.85 - fine * 0.15;
	NORMAL_MAP = texture(noise_n, p * 0.3).rgb;
	NORMAL_MAP_DEPTH = 0.8;
	vec3 em = vec3(0.0);
	if (caustic > 0.0) {
		float cs = caus(p, TIME);
		em += vec3(0.55, 0.9, 1.0) * cs * caustic * 0.55 * (1.0 - edge);
	}
	if (lava > 0.0) {
		float cr = texture(noise_b, p * 0.06).r;
		float crack = smoothstep(0.47, 0.5, cr) * (1.0 - smoothstep(0.5, 0.53, cr));
		float pulse = 0.7 + 0.3 * sin(TIME * 1.7 + p.x * 0.3);
		em += vec3(1.0, 0.35, 0.05) * crack * 3.0 * pulse * lava;
	}
	EMISSION = em;
}

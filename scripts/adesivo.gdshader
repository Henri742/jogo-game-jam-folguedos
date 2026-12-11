shader_type spatial;
render_mode unshaded, cull_disabled;
// Silhueta branca um pouco maior que o desenho: a borda de papel de figurinha recortada.
uniform sampler2D tex : source_color, filter_linear, repeat_disable;
const float BORDA = 0.035;

void fragment() {
	float a = texture(tex, UV).a;
	for (int k = 0; k < 8; k++) {
		float ang = float(k) * 0.785398;
		vec2 uv = UV + vec2(cos(ang), sin(ang)) * BORDA;
		if (uv.x > 0.0 && uv.x < 1.0 && uv.y > 0.0 && uv.y < 1.0) {  // fora da figura não conta (evita risco na borda)
			a = max(a, texture(tex, uv).a);
		}
	}
	if (a < 0.5) {
		discard;
	}
	ALBEDO = vec3(1.0, 0.99, 0.95);
}

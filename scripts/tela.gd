extends CanvasLayer
## Autoload "Tela": filtro por cima de tudo (capa, abertura, jogo, menus): brilho e daltonismo (Acess).

const SHADER := """
shader_type canvas_item;
uniform sampler2D tela : hint_screen_texture, filter_linear;
uniform int tipo = 0;        // daltonismo: 1 protanopia, 2 deuteranopia, 3 tritanopia
uniform float brilho = 1.0;
uniform bool gravura = true;
// Daltonize: simula o que a pessoa não vê e joga essa diferença pros canais que ela enxerga
void fragment() {
	vec3 c = texture(tela, SCREEN_UV).rgb;
	if (gravura) {
		// tinta de xilogravura: onde a cor muda de repente vira traço escuro; e um granulado de papel
		vec2 px = 1.0 / vec2(textureSize(tela, 0));
		float l = dot(c, vec3(0.3, 0.59, 0.11));
		float lx = dot(texture(tela, SCREEN_UV + vec2(px.x, 0.0)).rgb, vec3(0.3, 0.59, 0.11));
		float ly = dot(texture(tela, SCREEN_UV + vec2(0.0, px.y)).rgb, vec3(0.3, 0.59, 0.11));
		float borda = smoothstep(0.08, 0.22, abs(l - lx) + abs(l - ly));
		c = mix(c, c * 0.25, borda * 0.6);
		float grao = fract(sin(dot(floor(FRAGCOORD.xy / 2.0), vec2(12.9898, 78.233))) * 43758.5453);
		c *= 0.97 + 0.05 * grao;
	}
	if (tipo > 0) {
		float L = 17.8824 * c.r + 43.5161 * c.g + 4.11935 * c.b;
		float M = 3.45565 * c.r + 27.1554 * c.g + 3.86714 * c.b;
		float S = 0.0299566 * c.r + 0.184309 * c.g + 1.46709 * c.b;
		if (tipo == 1) { L = 2.02344 * M - 2.52581 * S; }
		else if (tipo == 2) { M = 0.494207 * L + 1.24827 * S; }
		else { S = -0.395913 * L + 0.801109 * M; }
		vec3 sim = vec3(0.0809444479 * L - 0.130504409 * M + 0.116721066 * S,
			-0.0102485335 * L + 0.0540193266 * M - 0.113614708 * S,
			-0.000365296938 * L - 0.00412161469 * M + 0.693511405 * S);
		vec3 e = c - sim;
		c = clamp(c + vec3(0.0, 0.7 * e.r + e.g, 0.7 * e.r + e.b), 0.0, 1.0);
	}
	// brilho em gama: clareia o escuro sem estourar o claro
	c = pow(c, vec3(1.0 / brilho));
	COLOR = vec4(c, 1.0);
}
"""

var _filtro := ColorRect.new()


func _ready() -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS
	Acess.carregar()
	_filtro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_filtro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = SHADER
	_filtro.material = sm
	add_child(_filtro)


func _process(_delta: float) -> void:
	_filtro.visible = Acess.daltonismo > 0 or absf(Acess.brilho - 1.0) > 0.01 or Acess.gravura
	var sm := _filtro.material as ShaderMaterial
	sm.set_shader_parameter("tipo", Acess.daltonismo)
	sm.set_shader_parameter("brilho", Acess.brilho)
	sm.set_shader_parameter("gravura", Acess.gravura)

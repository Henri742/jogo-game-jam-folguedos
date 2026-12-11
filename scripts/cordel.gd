class_name Cordel
## Visual de folheto de cordel para os menus e letreiros: papel, moldura de xilogravura, títulos em Xilosa.

const PAPEL := Color(0.97, 0.93, 0.82)
const TINTA := Color(0.08, 0.06, 0.05)
const ENCARNADO := Color(0.62, 0.1, 0.1)
const CLARO := Color(1.0, 0.96, 0.86)

static var titulo_fonte: Font = load("res://arte/fontes/xilosa.ttf")
static var texto_fonte: Font = ThemeDB.fallback_font


## Folha de cordel: sombra, papel, moldura dupla, serrilhado de goiva em cima e embaixo e losangos nos cantos.
static func papel(ci: CanvasItem, r: Rect2, a := 1.0) -> void:
	ci.draw_rect(Rect2(r.position + Vector2(10, 10), r.size), Color(0, 0, 0, 0.35 * a))
	ci.draw_rect(r, Color(PAPEL, a))
	ci.draw_rect(r, Color(TINTA, a), false, 7.0)
	var dentro := r.grow(-14)
	ci.draw_rect(dentro, Color(TINTA, a), false, 2.5)
	var n := int(dentro.size.x / 26.0)
	var passo := dentro.size.x / n
	for i in n:  # serrilhado
		var x := dentro.position.x + i * passo
		for y_borda in [[dentro.position.y, 1.0], [dentro.end.y, -1.0]]:
			ci.draw_colored_polygon(PackedVector2Array([Vector2(x, y_borda[0]), Vector2(x + passo, y_borda[0]),
				Vector2(x + passo / 2.0, y_borda[0] + 11.0 * y_borda[1])]), Color(TINTA, a))
	for c in [dentro.position, Vector2(dentro.end.x, dentro.position.y), dentro.end, Vector2(dentro.position.x, dentro.end.y)]:
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -12), c + Vector2(12, 0), c + Vector2(0, 12), c + Vector2(-12, 0)]), Color(ENCARNADO, a))


## Título em letra de cordel, centrado em `c` (linha de base), com contorno grosso.
static func titulo(ci: CanvasItem, texto: String, c: Vector2, tam: int, cor := TINTA, contorno := Color(0, 0, 0, 0), a := 1.0, max_w := 1200.0) -> void:
	var w := titulo_fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	if w > max_w:  # nome comprido encolhe pra caber (a Rye é larga)
		tam = int(tam * max_w / w)
		w = titulo_fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var p := c - Vector2(w / 2.0, 0)
	if contorno.a > 0.0:
		ci.draw_string_outline(titulo_fonte, p, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, maxi(6, tam / 7), Color(contorno, a * contorno.a))
	ci.draw_string(titulo_fonte, p, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(cor, a * cor.a))


## Faixa de destaque (item escolhido): encarnado com letra clara, nunca branco no branco.
static func faixa(ci: CanvasItem, r: Rect2) -> void:
	ci.draw_rect(r, ENCARNADO)
	ci.draw_colored_polygon(PackedVector2Array([r.position + Vector2(-14, r.size.y / 2.0), r.position, r.position + Vector2(0, r.size.y)]), ENCARNADO)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(r.end.x + 14, r.position.y + r.size.y / 2.0), Vector2(r.end.x, r.position.y), r.end]), ENCARNADO)


## Nome do botão de uma ação no aparelho que a pessoa está usando agora (teclado, Xbox ou PlayStation).
static func botao(acao: String) -> String:
	var t: int = Controles.tipo
	if t == Icones.TECLADO:
		return {"confirmar": "Enter", "voltar": "Esc", "pular": "Espaço", "atacar": "clique", "cima": "W", "baixo": "S",
			"esq_dir": "A/D", "pausa": "Esc"}.get(acao, acao)
	if t == Icones.PS:
		return {"confirmar": "✕", "voltar": "○", "pular": "✕", "atacar": "□", "cima": "↑", "baixo": "↓",
			"esq_dir": "←/→", "pausa": "Options"}.get(acao, acao)
	return {"confirmar": "A", "voltar": "B", "pular": "A", "atacar": "X", "cima": "↑", "baixo": "↓",
		"esq_dir": "←/→", "pausa": "Menu"}.get(acao, acao)

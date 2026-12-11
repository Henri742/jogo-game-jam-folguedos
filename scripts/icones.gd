class_name Icones
## Ícones de botão (tecla, botão do mouse ou do controle), tudo desenhado por código.
## Nas dicas eles se mexem: botão afunda quando é pra apertar, analógico vai pro lado que é pra
## empurrar (ou faz círculo, no de desenhar).
## tipo: 0 = teclado, 1 = Xbox, 2 = PS (igual a Controles.Tipo).

const TECLADO := 0
const XBOX := 1
const PS := 2

const COR_XBOX := {"A": Color(0.4, 0.85, 0.3), "B": Color(1.0, 0.3, 0.3), "X": Color(0.3, 0.6, 1.0), "Y": Color(1.0, 0.8, 0.2)}
const COR_PS := {"A": Color(0.5, 0.7, 1.0), "B": Color(1.0, 0.4, 0.4), "X": Color(1.0, 0.55, 0.85), "Y": Color(0.3, 0.85, 0.7)}

## Quais botões cada ação usa.
static func alvos(acao: String, tipo: int) -> Array:
	if tipo == TECLADO:
		return {
			"andar": ["A", "D"], "pular": ["Espaço"], "atacar": ["MOUSE_E"], "cima": ["W"],
			"desenhar": ["MOUSE_D"], "rascunho": ["Q"], "sugar": ["E"], "pausa": ["Esc"], "empurrar": ["Shift"],
			"confirmar": ["Enter"], "voltar": ["Esc"], "baixo": ["S"], "cima_baixo": ["W", "S"], "esq_dir": ["A", "D"],
		}.get(acao, [])
	return {
		"andar": ["LS"], "pular": ["A"], "atacar": ["X"], "cima": ["LS"],
		"desenhar": ["RT", "RS"], "rascunho": ["LT"], "sugar": ["LB"], "pausa": ["START"], "empurrar": ["B"],
		"confirmar": ["A"], "voltar": ["B"], "baixo": ["LS"], "cima_baixo": ["LS"], "esq_dir": ["LS"],
	}.get(acao, [])


static func nome(id: String, tipo: int) -> String:
	if tipo == PS:
		return {"RT": "R2", "LT": "L2", "LB": "L1", "LS": "L", "RS": "R", "BACK": "Create", "START": "Options"}.get(id, id)
	return {"LS": "L", "RS": "R", "BACK": "View", "START": "Menu"}.get(id, id)


static func texto(ci: CanvasItem, f: Font, s: String, c: Vector2, tam: int, cor: Color) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	ci.draw_string(f, c + Vector2(-w / 2.0, tam * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


static func caixa(ci: CanvasItem, r: Rect2, fundo: Color, borda: Color, raio: float, largura := 2.0) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fundo
	sb.border_color = borda
	sb.set_border_width_all(int(largura))
	sb.set_corner_radius_all(int(raio))
	sb.anti_aliasing = true
	ci.draw_style_box(sb, r)


## Polígono suave passando pelos pontos (fechado).
static func suave(pts: Array) -> PackedVector2Array:
	var c := Curve2D.new()
	var n := pts.size()
	for i in n + 1:
		var p: Vector2 = pts[i % n]
		var tangente: Vector2 = (pts[(i + 1) % n] - pts[(i - 1 + n) % n]) * 0.22
		c.add_point(p, -tangente, tangente)
	return c.tessellate(5, 3)


## Largura que o ícone ocupa (pra enfileirar vários).
static func largura(f: Font, id: String, r: float, tipo: int) -> float:
	if tipo == TECLADO and not id.begins_with("MOUSE"):
		return maxf(r * 2.0, f.get_string_size(id, HORIZONTAL_ALIGNMENT_LEFT, -1, int(r)).x + r * 1.2)
	if id in ["BACK", "START"]:
		return r * 3.2
	return r * 2.2


## aperto: 0 = solto, 1 = apertado (afunda). dir: pra onde o analógico está empurrado (-1..1).
static func botao(ci: CanvasItem, f: Font, id: String, c: Vector2, r: float, tipo: int, a := 1.0,
		aperto := 0.0, dir := Vector2.ZERO) -> void:
	var escuro := Color(0.16, 0.17, 0.2, a)
	var branco := Color(1, 1, 1, a)
	if tipo == TECLADO:
		if id.begins_with("MOUSE"):
			_mouse(ci, c, r, a, id == "MOUSE_D", aperto)
			return
		var w := largura(f, id, r, tipo)
		var rect := Rect2(c - Vector2(w / 2.0, r), Vector2(w, r * 2.0))
		# tecla com "altura": base escura e topo claro, que desce até a base quando aperta
		var desce := Vector2(0, r * 0.2 * aperto)
		caixa(ci, Rect2(rect.position + Vector2(0, r * 0.22), rect.size), Color(0.55, 0.57, 0.62, a), escuro, r * 0.35)
		caixa(ci, Rect2(rect.position + desce, rect.size), Color(0.99, 0.99, 1.0, a).darkened(0.12 * aperto), escuro, r * 0.35)
		texto(ci, f, id, c + desce, int(r * 0.85), escuro)
		return
	var sombra := c + Vector2(0, r * 0.12)
	c += Vector2(0, r * 0.12 * aperto)  # botão afundado encosta na sombra
	match id:
		"A", "B", "X", "Y":
			ci.draw_circle(sombra, r, Color(0, 0, 0, 0.35 * a))
			ci.draw_circle(c, r, escuro)
			ci.draw_arc(c, r * 0.92, PI * 1.1, PI * 1.6, 8, Color(1, 1, 1, 0.25 * a), r * 0.12, true)
			if tipo == XBOX:
				var cor: Color = COR_XBOX[id]
				texto(ci, f, id, c, int(r * 1.15), Color(cor, a))
			else:
				var cor: Color = COR_PS[id]
				cor.a = a
				var s := r * 0.5
				match id:
					"A":
						ci.draw_line(c + Vector2(-s, -s), c + Vector2(s, s), cor, r * 0.22, true)
						ci.draw_line(c + Vector2(-s, s), c + Vector2(s, -s), cor, r * 0.22, true)
					"B":
						ci.draw_arc(c, s, 0, TAU, 24, cor, r * 0.2, true)
					"X":
						ci.draw_rect(Rect2(c - Vector2(s, s) * 0.9, Vector2(s, s) * 1.8), cor, false, r * 0.2)
					"Y":
						var tri := PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, s * 0.75), c + Vector2(-s, s * 0.75), c + Vector2(0, -s)])
						ci.draw_polyline(tri, cor, r * 0.2, true)
		"LS", "RS":
			ci.draw_circle(sombra, r, Color(0.08, 0.08, 0.1, a))
			var topo := sombra + dir.limit_length(1.0) * r * 0.38
			if dir != Vector2.ZERO:  # rastro do lado pra onde está empurrando
				ci.draw_line(sombra, topo, Color(1.0, 0.85, 0.15, 0.7 * a), r * 0.5, true)
			ci.draw_circle(topo, r * 0.72, Color(0.3, 0.31, 0.35, a))
			ci.draw_arc(topo, r * 0.5, 0, TAU, 20, Color(0.45, 0.46, 0.5, a), r * 0.12, true)
			texto(ci, f, nome(id, tipo), topo, int(r * 0.85), branco)
		"RT", "LT":
			var pts := suave([c + Vector2(-r * 1.1, r * 0.7), c + Vector2(-r * 0.9, -r * 0.7), c + Vector2(r * 0.9, -r * 0.7), c + Vector2(r * 1.1, r * 0.7)])
			ci.draw_colored_polygon(pts, escuro)
			texto(ci, f, nome(id, tipo), c, int(r * 0.8), branco)
		"LB":
			caixa(ci, Rect2(c - Vector2(r * 1.1, r * 0.5), Vector2(r * 2.2, r * 1.0)), escuro, escuro, r * 0.45)
			texto(ci, f, nome(id, tipo), c, int(r * 0.7), branco)
		"BACK", "START":
			caixa(ci, Rect2(c - Vector2(r * 1.6, r * 0.6), Vector2(r * 3.2, r * 1.2)), escuro, escuro, r * 0.6)
			texto(ci, f, nome(id, tipo), c, int(r * 0.6), branco)


## Mouse com o botão da ação (esquerdo ou direito) aceso.
static func _mouse(ci: CanvasItem, c: Vector2, r: float, a: float, direito: bool, aperto := 0.0) -> void:
	var escuro := Color(0.16, 0.17, 0.2, a)
	var corpo := suave([c + Vector2(0, -r * 1.25), c + Vector2(r * 0.85, -r * 0.7), c + Vector2(r * 0.85, r * 0.6),
		c + Vector2(0, r * 1.3), c + Vector2(-r * 0.85, r * 0.6), c + Vector2(-r * 0.85, -r * 0.7)])
	# fio
	ci.draw_polyline(PackedVector2Array([c + Vector2(0, -r * 1.25), c + Vector2(r * 0.2, -r * 1.7), c + Vector2(-r * 0.1, -r * 2.1)]), escuro, 2.0, true)
	ci.draw_colored_polygon(corpo, Color(0.98, 0.98, 1.0, a))
	var lado := 1.0 if direito else -1.0
	var pts: Array[Vector2] = [c + Vector2(lado * r * 0.05, -r * 0.1), c + Vector2(lado * r * 0.05, -r * 1.24)]
	for p in corpo:
		if (p.x - c.x) * lado > 1.0 and p.y < c.y - r * 0.1:
			pts.append(p)
	# em ordem de ângulo em volta do meio do botão (na ordem do contorno o polígono se cruzava e não aparecia)
	var meio := c + Vector2(lado * r * 0.45, -r * 0.65)
	pts.sort_custom(func(u: Vector2, v: Vector2) -> bool: return (u - meio).angle() < (v - meio).angle())
	var aceso := PackedVector2Array(pts)
	if aceso.size() >= 3:
		ci.draw_colored_polygon(aceso, Color(1.0, 0.75, 0.15, a).darkened(0.3 * aperto))
	if aperto > 0.5:  # risquinhos de "clique" do lado do botão
		var lado_c := c + Vector2((1.0 if direito else -1.0) * r * 1.15, -r * 1.05)
		for k in 3:
			var ang := (-0.5 + k * 0.5) + (0.0 if direito else PI)
			ci.draw_line(lado_c + Vector2(cos(ang), sin(ang)) * r * 0.2, lado_c + Vector2(cos(ang), sin(ang)) * r * 0.5, Color(Tema.CONTORNO, a), 2.0, true)
	var fechado := corpo.duplicate()
	fechado.append(corpo[0])
	ci.draw_polyline(fechado, escuro, 2.5, true)
	ci.draw_line(c + Vector2(0, -r * 1.25), c + Vector2(0, -r * 0.1), escuro, 2.0)
	ci.draw_line(c + Vector2(-r * 0.85, -r * 0.1), c + Vector2(r * 0.85, -r * 0.1), escuro, 2.0)
	caixa(ci, Rect2(c + Vector2(-r * 0.12, -r * 0.95), Vector2(r * 0.24, r * 0.45)), Color(0.4, 0.4, 0.45, a), escuro, r * 0.1, 1.0)


## Rodapé de menu: [[ação, "o que faz"], ...] numa linha centrada em y, com o desenho do botão de verdade
## (tecla ou botão do controle que está sendo usado) no lugar de setas e letras digitadas.
static func rodape(ci: CanvasItem, f: Font, pares: Array, y: float, tipo: int, cor: Color, tam := 18) -> void:
	var r := tam * 0.8
	var largs := []
	var total := 0.0
	for p in pares:
		var w := 0.0
		for id in alvos(p[0], tipo):
			w += largura(f, id, r, tipo) + 4.0
		w += 8.0 + f.get_string_size(p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		largs.append(w)
		total += w + 34.0
	var x := 640.0 - (total - 34.0) / 2.0
	for i in pares.size():
		var p: Array = pares[i]
		var cx := x
		for id in alvos(p[0], tipo):
			var w := largura(f, id, r, tipo)
			var dir := Vector2.ZERO
			if id == "LS":  # o analógico mostra pra onde empurrar
				dir = {"cima_baixo": Vector2(0, -1), "baixo": Vector2(0, 1), "esq_dir": Vector2(1, 0)}.get(p[0], Vector2.ZERO)
			botao(ci, f, id, Vector2(cx + w / 2.0, y - tam * 0.35), r, tipo, 1.0, 0.0, dir)
			cx += w + 4.0
		ci.draw_string(f, Vector2(cx + 4.0, y), p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)
		x += largs[i] + 34.0


## Os botões da ação lado a lado, pulsando, com uma seta apontando cada um.
static func dica(ci: CanvasItem, f: Font, acao: String, o: Vector2, tipo: int, t: float, a := 1.0) -> void:
	var lista := alvos(acao, tipo)
	if lista.is_empty():
		return
	var pulso := 1.0 + 0.08 * sin(t * 8.0)
	var r := 22.0
	var total := 0.0
	for id in lista:
		total += largura(f, id, r, tipo) + 18.0
	var x := o.x - total / 2.0 + 9.0
	for i in lista.size():
		var id: String = lista[i]
		var w := largura(f, id, r, tipo)
		var c := Vector2(x + w / 2.0, o.y)
		if tipo != TECLADO:  # aro amarelo atrás do botão do controle
			ci.draw_circle(c, r * 1.25 * pulso, Color(1.0, 0.85, 0.15, 0.85 * a))
		var mov := movimento(acao, id, i, t)
		botao(ci, f, id, c, r, tipo, a, mov[0], mov[1])
		_seta(ci, c + Vector2(0, -r * (1.45 if id.begins_with("MOUSE") else 1.2) - 4.0), t, a)
		x += w + 18.0


## [aperto, direção do analógico] do botão `id` (o i-ésimo da ação) no instante t.
static func movimento(acao: String, id: String, i: int, t: float) -> Array:
	if id == "LS" or id == "RS":
		match acao:
			"andar":  # vai e volta pros dois lados
				return [0.0, Vector2(clampf(sin(t * 2.4) * 1.8, -1.0, 1.0), 0)]
			"cima":
				return [0.0, Vector2(0, -clampf(sin(t * 3.0) * 1.8, 0.0, 1.0))]
			"desenhar":  # rabisca um círculo
				return [0.0, Vector2(cos(t * 3.2), sin(t * 3.2))]
		return [0.0, Vector2.ZERO]
	match acao:
		"andar":  # A e D, um de cada vez
			return [1.0 if int(t * 1.2) % 2 == i else 0.0, Vector2.ZERO]
		"desenhar", "rascunho", "sugar", "empurrar":  # segura um tempo e solta
			return [1.0 if fmod(t, 1.6) < 1.1 else 0.0, Vector2.ZERO]
	return [1.0 if fmod(t * 1.5, 1.0) < 0.22 else 0.0, Vector2.ZERO]  # toque rápido


## Setinha reta pra baixo, com contorno, balançando de leve.
static func _seta(ci: CanvasItem, ponta: Vector2, t: float, a: float) -> void:
	var p := ponta + Vector2(0, -2.0 + sin(t * 7.0) * 3.0)
	var forma := PackedVector2Array([p, p + Vector2(-9, -10), p + Vector2(-3.5, -10), p + Vector2(-3.5, -22),
		p + Vector2(3.5, -22), p + Vector2(3.5, -10), p + Vector2(9, -10)])
	ci.draw_colored_polygon(forma, Color(Tema.VERMELHO, a))
	var borda := forma.duplicate()
	borda.append(forma[0])
	ci.draw_polyline(borda, Color(Tema.CONTORNO, a), 1.5, true)

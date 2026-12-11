class_name MenuCordel
extends Control
## Menu desenhado como folha de cordel (capa, pausa, configurações, acessibilidade).
## Itens: {"texto", "tipo": "acao"|"liga"|"lista"|"faixa", "acao": Callable, "obter": Callable, "definir": Callable,
##         "opcoes": Array (lista), "min"/"max"/"passo" (faixa), "ativo": Callable (opcional; falso = apagado)}.
## ↑/↓ escolhe, ←/→ muda o valor, confirmar aciona/troca, voltar emite `voltou`. Mouse também funciona.

signal voltou

var titulo := ""
var subtitulo := ""
var itens: Array = []
var sel := 0
var largura := 760.0
var escurecer := true
var centro_y := 360.0
var extra: Callable  # desenha algo a mais embaixo do item escolhido (ex.: referência de brilho): (ci, item, rect)
var _linhas: Array[Rect2] = []
var _rolagem := 0  # primeiro item visível: lista grande (ou letra enorme) rola em vez de sair da tela


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP


func abrir(s := 0) -> void:
	sel = s
	visible = true
	_pular_apagados(1)


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _ativo(i: int) -> bool:
	var it: Dictionary = itens[i]
	return not it.has("ativo") or it.ativo.call()


func _pular_apagados(d: int) -> void:
	for _k in itens.size():
		if _ativo(sel):
			return
		sel = posmod(sel + d, itens.size())


func _input(e: InputEvent) -> void:
	if not visible or not is_visible_in_tree():
		return
	if e is InputEventJoypadMotion and not Controles.empurrou(e):
		return  # analógico: um passo por empurrada
	var it: Dictionary = itens[sel]
	if e.is_action_pressed("ui_down"):
		sel = posmod(sel + 1, itens.size())
		_pular_apagados(1)
		Musica.sfx("clique", 0.05)
	elif e.is_action_pressed("ui_up"):
		sel = posmod(sel - 1, itens.size())
		_pular_apagados(-1)
		Musica.sfx("clique", 0.05)
	elif e.is_action_pressed("ui_left"):
		_mudar(it, -1)
	elif e.is_action_pressed("ui_right"):
		_mudar(it, 1)
	elif e.is_action_pressed("ui_accept"):
		_acionar(it)
	elif e.is_action_pressed("ui_cancel") or e.is_action_pressed("pausa"):
		voltou.emit()
	elif e is InputEventMouseMotion:
		for i in _linhas.size():
			if _linhas[i].has_point(e.position) and _ativo(i):
				sel = i
		return
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for i in _linhas.size():
			if _linhas[i].has_point(e.position) and _ativo(i):
				sel = i
				_acionar(itens[i])
	else:
		return
	get_viewport().set_input_as_handled()


func _acionar(it: Dictionary) -> void:
	match it.tipo:
		"acao":
			Musica.sfx("checkpoint", 0.0)
			it.acao.call()
		_:
			_mudar(it, 1)


func _mudar(it: Dictionary, d: int) -> void:
	match it.tipo:
		"liga":
			it.definir.call(not it.obter.call())
		"lista":
			it.definir.call(posmod(int(it.obter.call()) + d, it.opcoes.size()))
		"faixa":
			it.definir.call(clampf(snappedf(float(it.obter.call()) + d * it.passo, it.passo), it.min, it.max))
		_:
			return
	Musica.sfx("clique", 0.1)


func _valor(it: Dictionary) -> String:
	match it.tipo:
		"liga": return "SIM" if it.obter.call() else "NÃO"
		"lista": return "◀  %s  ▶" % it.opcoes[int(it.obter.call())]
		"faixa": return "◀  %d%%  ▶" % roundi(float(it.obter.call()) * 100.0)
	return ""


func _draw() -> void:
	var esc := minf(Acess.escala(), 1.3)
	var tam := int(26 * esc)
	var alt := 46.0 * esc
	var topo_txt := 150.0 if subtitulo != "" else 110.0
	var cabe := maxi(1, int((682.0 - topo_txt - 70.0) / alt))  # quantas linhas cabem no papel
	var vis := mini(cabe, itens.size())
	_rolagem = clampi(_rolagem, maxi(0, sel - vis + 1), mini(sel, itens.size() - vis))
	var h := topo_txt + vis * alt + 70.0
	var r := Rect2(640 - largura / 2.0, clampf(centro_y - h / 2.0, 6.0, 688.0 - h), largura, h)
	if escurecer:
		draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, 0.55))
	Cordel.papel(self, r)
	Cordel.titulo(self, titulo, Vector2(640, r.position.y + 82), 56, Cordel.TINTA, Color(0, 0, 0, 0), 1.0, largura - 90.0)
	if subtitulo != "":
		var f := Cordel.texto_fonte
		draw_string(f, Vector2(r.position.x + 40, r.position.y + 122), subtitulo, HORIZONTAL_ALIGNMENT_CENTER, largura - 80, int(20 * esc), Cordel.TINTA)
	_linhas.clear()
	var y := r.position.y + topo_txt
	for i in itens.size():
		if i < _rolagem or i >= _rolagem + vis:
			_linhas.append(Rect2())  # fora da janela: o mouse não acha
			continue
		var it: Dictionary = itens[i]
		var linha := Rect2(r.position.x + 50, y, largura - 100, alt - 6)
		_linhas.append(linha)
		var ligado := _ativo(i)
		var cor := Cordel.TINTA if ligado else Color(0.5, 0.45, 0.4)
		if i == sel:
			Cordel.faixa(self, linha)
			cor = Cordel.CLARO
		var base := linha.position.y + linha.size.y * 0.5 + tam * 0.36
		var f := Cordel.texto_fonte
		if it.tipo == "acao":
			draw_string(f, Vector2(linha.position.x, base), it.texto, HORIZONTAL_ALIGNMENT_CENTER, linha.size.x, tam, cor)
		else:
			draw_string(f, Vector2(linha.position.x + 16, base), it.texto, HORIZONTAL_ALIGNMENT_LEFT, linha.size.x * 0.55, tam, cor)
			draw_string(f, Vector2(linha.position.x + linha.size.x * 0.5, base), _valor(it), HORIZONTAL_ALIGNMENT_RIGHT, linha.size.x * 0.5 - 16, tam, cor)
		y += alt
	# setinhas de rolagem: tem mais item em cima / embaixo
	var cx := 640.0
	if _rolagem > 0:
		var ty := r.position.y + topo_txt - 10.0
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 14, ty), Vector2(cx + 14, ty), Vector2(cx, ty - 14)]), Cordel.ENCARNADO)
	if _rolagem + vis < itens.size():
		var by := r.position.y + topo_txt + vis * alt + 2.0
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 14, by), Vector2(cx + 14, by), Vector2(cx, by + 14)]), Cordel.ENCARNADO)
	if extra.is_valid():
		extra.call(self, itens[sel], r)
	# faixa de papel com tinta preta: os botões (inclusive o analógico escuro) ficam bem visíveis
	draw_rect(Rect2(0, 692, 1280, 28), Cordel.PAPEL)
	draw_line(Vector2(0, 692), Vector2(1280, 692), Cordel.TINTA, 3.0)
	Icones.rodape(self, Cordel.texto_fonte, [["cima_baixo", "escolher"], ["esq_dir", "mudar"], ["confirmar", "confirmar"],
		["voltar", "voltar"]], 713, Controles.tipo, Cordel.TINTA, int(15 * esc))

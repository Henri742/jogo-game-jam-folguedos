class_name Enigma
extends Node3D
## Sala do desafio, uma em cada ilha secreta lá no alto. No mapa é uma casinha com porta; chegando nela,
## abre a sala em tela cheia: as peças ficam grandes e separadas, e um cursor escolhe uma de cada vez
## (←/→ escolhe, confirmar bate). Resolvido, cai uma medalha na porta.
## - "zabumba" (Lagoa, coco de roda): a zabumba toca um ritmo novo a cada vez; repete na mesma ordem.
## - "candeeiro" (Sertão, São João): bater num candeeiro vira ele e os vizinhos (aceso ↔ apagado); acender todos.
## - "carranca" (Velho Chico): bater numa carranca gira ela e a da direita; todas de boca pro rio (←).

signal resolvido

const TOMS := [0.75, 1.0, 1.3]  # zabumba grave, média, aguda
const CORES := [Color(0.85, 0.15, 0.18), Color(0.12, 0.42, 0.9), Color(0.97, 0.76, 0.12)]
const TAMANHO_RITMO := 4
const N := {"zabumba": 3, "candeeiro": 4, "carranca": 3}
const INICIO_CARRANCA := [1, 3, 2]  # quartos de volta a partir de "olhando pro rio"
const ALCANCE := 1.4  # distância da porta pra entrar

const BATIDA := 60.0 / 112.0  # um tempo da musica_batuque (112 bpm, tools/gen_audio.gd)
var tipo := "zabumba"
var estado: Array = []  # zabumba: quantas batidas certas; candeeiro: aceso?; carranca: quartos de volta
var ritmo: Array = []
var feito := false
var aberta := false
var cursor := 0
var _mostrando := false
var _aceso := -1          # zabumba: tambor tocando agora (pulinho)
var _errou := 0.0         # segundos do "ERROU!" na tela
var _valeu := 0.0
var _t := 0.0
var _auto := true         # abre sozinha na primeira chegada; depois só com ↑
var _tela := CanvasLayer.new()
var _desenho := Control.new()
var _aviso: Label3D


func _ready() -> void:
	var n: int = N[tipo]
	match tipo:
		"zabumba": estado = [0]
		"candeeiro":
			for i in n:
				estado.append(i % 2 == 0)  # aceso, apagado, aceso, apagado
		"carranca": estado = INICIO_CARRANCA.duplicate()
	_sortear()
	_casinha()
	_tela.layer = 50
	_tela.visible = false
	_tela.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_tela)
	_desenho.set_anchors_preset(Control.PRESET_FULL_RECT)
	_desenho.draw.connect(_desenhar)
	_tela.add_child(_desenho)
	process_mode = Node.PROCESS_MODE_ALWAYS


func _sortear() -> void:
	ritmo.clear()
	for k in TAMANHO_RITMO:
		ritmo.append(randi() % 3)


## Casinha de taipa no mapa com a placa "DESAFIO" em letra de cordel.
func _casinha() -> void:
	var parede := Modelos.caixa(Vector3(1.6, 1.3, 0.6), Color(0.86, 0.68, 0.48))
	parede.position = Vector3(1.4, 0.65, -0.4)
	add_child(parede)
	var telhado := Modelos.caixa(Vector3(1.9, 0.22, 0.75), Color(0.62, 0.22, 0.14))
	telhado.position = Vector3(1.4, 1.38, -0.4)
	add_child(telhado)
	var porta := Modelos.caixa(Vector3(0.5, 0.85, 0.05), Color(0.32, 0.2, 0.12))
	porta.position = Vector3(1.4, 0.43, -0.08)
	add_child(porta)
	var placa := Label3D.new()
	placa.text = "DESAFIO"
	placa.font = Cordel.titulo_fonte
	placa.font_size = 72
	placa.pixel_size = 0.0045
	placa.outline_size = 14
	placa.modulate = Cordel.ENCARNADO
	placa.outline_modulate = Cordel.PAPEL
	placa.position = Vector3(1.4, 1.75, -0.05)
	add_child(placa)
	_aviso = Label3D.new()
	_aviso.add_to_group("aviso_botao")  # o HUD desenha o botão de "cima" na frente do texto
	_aviso.font_size = 44
	_aviso.pixel_size = 0.0045
	_aviso.outline_size = 12
	_aviso.outline_modulate = Color(0.05, 0.05, 0.08)
	_aviso.position = Vector3(1.4, 2.15, 0)
	_aviso.visible = false
	add_child(_aviso)


func _borracha() -> Node3D:
	var main := get_parent()
	if main == null or not ("borracha" in main) or main.borracha == null:
		return null
	return main.borracha


func _process(delta: float) -> void:
	_t += delta
	_errou = maxf(0.0, _errou - delta)
	if aberta:
		_desenho.queue_redraw()
		if _valeu > 0.0:
			_valeu -= delta
			if _valeu <= 0.0:
				fechar()
		return
	var b := _borracha()
	if b == null or get_tree().paused:
		return
	var perto: bool = absf(b.global_position.x - (global_position.x + 1.4)) < ALCANCE and absf(b.global_position.y - global_position.y) < 1.5
	_aviso.visible = perto and not feito
	_aviso.text = "     entrar"
	if not perto:
		_auto = true
	elif not feito and b.is_on_floor() and (_auto or Input.is_action_just_pressed("cima")):
		_auto = false
		abrir()


func abrir() -> void:
	aberta = true
	cursor = 0
	_tela.visible = true
	get_tree().paused = true
	Musica.sfx("checkpoint", 0.0)
	# cada sala tem a sua música; no batuque só a marcação, pro ritmo da zabumba cair no tempo dela
	Musica.tocar_faixa("musica_batuque" if tipo == "zabumba" else "musica_enigma")
	if tipo == "zabumba":
		_sortear()  # ritmo novo toda vez que entra
		estado[0] = 0
		_mostrar.call_deferred(0.6)


func fechar() -> void:
	aberta = false
	_tela.visible = false
	get_tree().paused = false
	Musica.sem_faixa()
	Hud.despausou_em = Engine.get_process_frames()


func _input(e: InputEvent) -> void:
	if not aberta:
		return
	if e is InputEventJoypadMotion and not Controles.empurrou(e):
		return  # analógico: um passo por empurrada
	var n: int = N[tipo]
	if e.is_action_pressed("ui_left") or e.is_action_pressed("esquerda"):
		cursor = posmod(cursor - 1, n)
		if tipo != "zabumba":  # no batuque o clique atrapalhava a marcação
			Musica.sfx("clique", 0.05)
	elif e.is_action_pressed("ui_right") or e.is_action_pressed("direita"):
		cursor = posmod(cursor + 1, n)
		if tipo != "zabumba":  # no batuque o clique atrapalhava a marcação
			Musica.sfx("clique", 0.05)
	elif e.is_action_pressed("ui_accept") or e.is_action_pressed("atacar") or e.is_action_pressed("pular"):
		_bateu(cursor)
	elif e.is_action_pressed("ui_cancel") or e.is_action_pressed("pausa"):
		fechar()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for i in n:
			if absf(e.position.x - _x_peca(i)) < 110:
				cursor = i
				_bateu(i)
	else:
		return
	get_viewport().set_input_as_handled()


## Zabumba: batida com som (tom do tambor); a legenda diz "zabumba".
func _tocar(i: int) -> void:
	Musica.sfx_tom("pouso", TOMS[i], "zabumba")
	_aceso = i
	get_tree().create_timer(0.25, true).timeout.connect(func(): if _aceso == i: _aceso = -1)


func _bateu(i: int) -> void:
	if feito or _mostrando:
		return
	match tipo:
		"zabumba":
			_tocar(i)
			if i == ritmo[estado[0]]:
				estado[0] += 1
				if estado[0] == ritmo.size():
					_pronto()
			else:  # errou o ritmo: aviso bem grande e a zabumba toca de novo
				estado[0] = 0
				_errou = 1.4
				Musica.sfx("poof", 0.0)
				Musica.sfx("dano", 0.0)
				if aberta:
					_mostrar.call_deferred(1.5)
		"candeeiro":
			for k in [i - 1, i, i + 1]:
				if k >= 0 and k < estado.size():
					estado[k] = not estado[k]
			Musica.sfx("brilho", 0.1)
			if not estado.has(false):
				_pronto()
		"carranca":
			for k in [i, i + 1]:
				if k < estado.size():
					estado[k] = (estado[k] + 1) % 4
			Musica.sfx("clique", 0.1)
			if estado.all(func(e): return e == 0):
				_pronto()


func _pronto() -> void:
	feito = true
	_valeu = 2.2
	_aviso.visible = false
	Musica.sfx("checkpoint", 0.0)
	resolvido.emit()
	if not aberta:
		_valeu = 0.0


func _mostrar(espera := 0.0) -> void:
	_mostrando = true
	await get_tree().create_timer(espera, true).timeout
	# espera o próximo tempo da marcação e bate uma pancada por tempo, junto com a música
	var falta := BATIDA - fmod(Musica.tempo_faixa(), BATIDA)
	await get_tree().create_timer(falta, true).timeout
	for i in ritmo:
		if not aberta:
			break
		_tocar(i)
		await get_tree().create_timer(BATIDA, true).timeout
	_mostrando = false


# ---------------------------------------------------------------- desenho da sala

func _x_peca(i: int) -> float:
	var n: int = N[tipo]
	return 640.0 + (i - (n - 1) / 2.0) * (260.0 if n == 3 else 220.0)


func _desenhar() -> void:
	var ci := _desenho
	var tremor := Vector2(sin(_t * 70.0), 0) * 10.0 * (_errou / 1.4)
	ci.draw_set_transform(tremor)
	# sala de taipa: parede, vigas, chão de terra batida
	ci.draw_rect(Rect2(0, 0, 1280, 720), Color(0.86, 0.68, 0.48))
	for k in 30:
		var y := 40.0 + k * 23.0
		ci.draw_line(Vector2(fmod(k * 137.0, 300.0), y), Vector2(fmod(k * 137.0, 300.0) + 160, y), Color(0.7, 0.52, 0.34), 3.0)
		ci.draw_line(Vector2(700 + fmod(k * 91.0, 400.0), y + 8), Vector2(820 + fmod(k * 91.0, 400.0), y + 8), Color(0.7, 0.52, 0.34), 3.0)
	ci.draw_rect(Rect2(0, 0, 1280, 26), Color(0.32, 0.2, 0.12))
	ci.draw_rect(Rect2(0, 560, 1280, 160), Color(0.58, 0.38, 0.22))
	ci.draw_line(Vector2(0, 560), Vector2(1280, 560), Cordel.TINTA, 5.0)
	# letreiro do desafio em folha de cordel
	Cordel.papel(ci, Rect2(190, 40, 900, 150))
	Cordel.titulo(ci, Tema.TEXTOS["enigma_" + tipo], Vector2(640, 116), 46)
	var f := Cordel.texto_fonte
	var esc := Acess.escala()
	ci.draw_string(f, Vector2(210, 160), _explicacao(), HORIZONTAL_ALIGNMENT_CENTER, 860, int(22 * esc), Cordel.TINTA)
	match tipo:
		"zabumba": _desenhar_zabumba(ci)
		"candeeiro": _desenhar_candeeiros(ci)
		"carranca": _desenhar_carrancas(ci)
	if not feito:  # cursor: seta encarnada em cima da peça escolhida
		var cx := _x_peca(cursor)
		var cy := 250.0 + sin(_t * 6.0) * 6.0
		ci.draw_colored_polygon(PackedVector2Array([Vector2(cx - 26, cy - 30), Vector2(cx + 26, cy - 30), Vector2(cx, cy)]), Cordel.ENCARNADO)
		ci.draw_polyline(PackedVector2Array([Vector2(cx - 26, cy - 30), Vector2(cx + 26, cy - 30), Vector2(cx, cy), Vector2(cx - 26, cy - 30)]), Cordel.TINTA, 3.0)
	ci.draw_set_transform(Vector2.ZERO)
	var dica := "%s escolher    %s bater    %s sair" % [Cordel.botao("esq_dir"), Cordel.botao("confirmar"), Cordel.botao("voltar")]
	ci.draw_rect(Rect2(0, 672, 1280, 48), Color(0, 0, 0, 0.6))
	ci.draw_string(f, Vector2(0, 705), dica, HORIZONTAL_ALIGNMENT_CENTER, 1280, int(24 * esc), Cordel.CLARO)
	if _errou > 0.0:
		ci.draw_rect(Rect2(0, 0, 1280, 720), Color(0.6, 0.0, 0.0, 0.25 * _errou))
		Cordel.titulo(ci, "ERROU!", Vector2(640, 420), 150, Color(1, 0.3, 0.25), Cordel.TINTA)
		ci.draw_string_outline(f, Vector2(0, 480), "Escuta a zabumba de novo...", HORIZONTAL_ALIGNMENT_CENTER, 1280, 34, 10, Cordel.TINTA)
		ci.draw_string(f, Vector2(0, 480), "Escuta a zabumba de novo...", HORIZONTAL_ALIGNMENT_CENTER, 1280, 34, Cordel.CLARO)
	if feito:
		Cordel.titulo(ci, "VALEU, VISSE!", Vector2(640, 420), 110, Color(1, 0.85, 0.2), Cordel.TINTA)


func _explicacao() -> String:
	match tipo:
		"zabumba":
			if _mostrando:
				return "Ouve e olha: a zabumba toca %d batidas..." % ritmo.size()
			return "Sua vez! Bata nos tambores na mesma ordem (%d de %d)." % [estado[0], ritmo.size()]
		"candeeiro":
			return "Bater num candeeiro vira ele e os do lado (aceso ↔ apagado)."
	return "Bater numa carranca gira ela e a da direita. Todas de boca pro rio!"


func _desenhar_zabumba(ci: Control) -> void:
	var f := Cordel.texto_fonte
	for i in 3:
		var c := Vector2(_x_peca(i), 430)
		var r := 100.0 - i * 10.0
		if _aceso == i:  # tocando: cresce e brilha
			r *= 1.15
			ci.draw_circle(c, r + 26, Color(1, 0.85, 0.2, 0.6))
		ci.draw_rect(Rect2(c.x - r, c.y - r * 0.35, r * 2, r * 1.1), CORES[i])  # corpo do tambor
		ci.draw_rect(Rect2(c.x - r, c.y - r * 0.35, r * 2, r * 1.1), Cordel.TINTA, false, 4.0)
		for k in 5:  # cordas
			var x := c.x - r + (k + 0.5) * r * 0.4
			ci.draw_line(Vector2(x, c.y - r * 0.3), Vector2(x + r * 0.2, c.y + r * 0.7), Cordel.TINTA, 3.0)
		_elipse(ci, c - Vector2(0, r * 0.35), Vector2(r, r * 0.35), Color(0.96, 0.9, 0.75))  # couro
		ci.draw_string_outline(f, c + Vector2(-20, -r * 0.22), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 40, 52, 8, Color.WHITE)
		ci.draw_string(f, c + Vector2(-20, -r * 0.22), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 40, 52, Cordel.TINTA)
	for k in ritmo.size():  # bolinhas do progresso
		var p := Vector2(640 + (k - (ritmo.size() - 1) / 2.0) * 50, 620)
		ci.draw_circle(p, 16, Cordel.TINTA)
		ci.draw_circle(p, 12, Color(1, 0.85, 0.2) if k < estado[0] else Cordel.PAPEL)


func _desenhar_candeeiros(ci: Control) -> void:
	var f := Cordel.texto_fonte
	for i in estado.size():
		var x := _x_peca(i)
		ci.draw_rect(Rect2(x - 8, 420, 16, 140), Color(0.3, 0.2, 0.12))  # cabo
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 50, 420), Vector2(x + 50, 420), Vector2(x + 34, 350), Vector2(x - 34, 350)]), Color(0.45, 0.3, 0.18))
		ci.draw_polyline(PackedVector2Array([Vector2(x - 50, 420), Vector2(x + 50, 420), Vector2(x + 34, 350), Vector2(x - 34, 350), Vector2(x - 50, 420)]), Cordel.TINTA, 4.0)
		if estado[i]:
			ci.draw_circle(Vector2(x, 310), 70, Color(1, 0.8, 0.2, 0.3))
			ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 26, 350), Vector2(x + 26, 350), Vector2(x + 6, 300),
				Vector2(x, 270 + sin(_t * 9.0 + i) * 6.0), Vector2(x - 6, 300)]), Color(1, 0.7, 0.1))
			ci.draw_string(f, Vector2(x - 60, 610), "ACESO", HORIZONTAL_ALIGNMENT_CENTER, 120, 26, Cordel.TINTA)
		else:
			ci.draw_line(Vector2(x, 350), Vector2(x, 326), Color(0.2, 0.2, 0.2), 5.0)
			ci.draw_string(f, Vector2(x - 60, 610), "apagado", HORIZONTAL_ALIGNMENT_CENTER, 120, 26, Color(0.25, 0.2, 0.15))


func _desenhar_carrancas(ci: Control) -> void:
	# o rio na esquerda, com ondinhas
	ci.draw_rect(Rect2(0, 230, 120, 330), Color(0.2, 0.45, 0.7))
	for k in 6:
		var y := 260.0 + k * 50.0
		ci.draw_arc(Vector2(40 + fmod(_t * 30.0 + k * 17.0, 60.0), y), 14, PI, TAU, 8, Color(0.8, 0.92, 1.0), 4.0)
	Cordel.titulo(ci, "RIO", Vector2(60, 220), 40, Color(0.12, 0.3, 0.6), Cordel.PAPEL)
	for i in estado.size():
		var c := Vector2(_x_peca(i), 410)
		ci.draw_rect(Rect2(c.x - 10, c.y + 60, 20, 90), Color(0.3, 0.2, 0.12))  # poste
		ci.draw_set_transform(c, -estado[i] * PI / 2.0)
		# cabeça olhando pra esquerda (boca = pra onde olha)
		ci.draw_rect(Rect2(-60, -60, 120, 120), Color(0.55, 0.32, 0.16))
		ci.draw_rect(Rect2(-60, -60, 120, 120), Cordel.TINTA, false, 5.0)
		for y in [-45, -15, 15]:  # juba
			ci.draw_rect(Rect2(52, y, 34, 30), Color(0.2, 0.12, 0.06))
		ci.draw_circle(Vector2(-25, -25), 14, Color.WHITE)
		ci.draw_circle(Vector2(-29, -25), 7, Cordel.TINTA)
		ci.draw_rect(Rect2(-110, -5, 56, 44), Color(0.85, 0.2, 0.15))  # bocão
		ci.draw_rect(Rect2(-110, -5, 56, 44), Cordel.TINTA, false, 4.0)
		for k in 3:
			ci.draw_colored_polygon(PackedVector2Array([Vector2(-108 + k * 18, -5), Vector2(-92 + k * 18, -5), Vector2(-100 + k * 18, 8)]), Color.WHITE)
		ci.draw_set_transform(Vector2.ZERO)
		var certo: bool = estado[i] == 0
		ci.draw_string(Cordel.texto_fonte, Vector2(c.x - 80, 610), "olhando pro rio" if certo else "virada", HORIZONTAL_ALIGNMENT_CENTER, 160, 24,
			Color(0.1, 0.4, 0.15) if certo else Color(0.45, 0.1, 0.08))


func _elipse(ci: Control, c: Vector2, raio: Vector2, cor: Color) -> void:
	var pts := PackedVector2Array()
	for k in 24:
		pts.append(c + Vector2(cos(k * TAU / 24.0) * raio.x, sin(k * TAU / 24.0) * raio.y))
	ci.draw_colored_polygon(pts, cor)
	pts.append(pts[0])
	ci.draw_polyline(pts, Cordel.TINTA, 4.0)

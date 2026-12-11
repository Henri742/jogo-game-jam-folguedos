class_name Apontador
extends Node3D
## O Boi do Reisado (o nome da classe ficou do jogo antigo). Se soltou da festa e faz um fuá danado:
## corre, dá cabeçada no chão e acorda os bichos, que ficam arengueiros. Não carrega nada.
## No começo passa correndo e derrubando tudo (correr); no meio da fase volta e solta bichos (atacar);
## no fim, manso, vira amigo (main._terminar).

var main
var m: Dictionary
var visual := Node3D.new()
var fala := Label3D.new()
var t := 0.0
var correndo := false
var _fala_t := 0.0
signal vencido
var vida := 0  # batalha final
var vivo := false  # só leva golpe quando está tonto (bateu na parede)
var investindo := false
var _rastro: CPUParticles3D  # poeira que segue os pés do Boi na corrida
var _tonto := 0.0
var _dica_tonto_dada := false
var _y_chao := NAN  # o Boi anda no chão: os tweens só mexem em x e a altura vem do chão (pula buraco)
var _pulo := 0.0


func _ready() -> void:
	add_child(visual)
	m = Personagens.apontador()
	m.raiz.scale = Vector3.ONE * 1.3
	visual.add_child(m.raiz)
	visual.scale.x = -1.0  # chega pela direita, olhando pro Chapéu
	fala.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	fala.font_size = 56
	fala.pixel_size = 0.006
	fala.outline_size = 14
	fala.modulate = Color(0.55, 0.08, 0.1)
	fala.position.y = 1.9
	fala.width = 700
	fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fala.visible = false
	add_child(fala)


func _process(delta: float) -> void:
	t += delta
	_fala_t -= delta
	_tonto -= delta
	if investindo and main and is_instance_valid(main.chapeu):  # na corrida, atropela o Chapéu
		var b: Chapeu = main.chapeu
		var d: Vector3 = b.global_position - global_position
		if absf(d.x) < 1.1 and d.y > -0.6 and d.y < 1.0:
			if b.invul <= 0.0:
				b.dano(global_position.x)
				b.velocity.y = 12.0  # chifrada: joga o Chapéu pro alto
	if is_instance_valid(_rastro):
		_rastro.global_position = global_position + Vector3(0, 0.15, 0.4)
	if vivo:  # tonto: cambaleia
		m.corpo.rotation.z = sin(t * 7.0) * 0.18
		return
	fala.visible = _fala_t > 0.0
	if correndo and main:
		var c: float = main._chao_em(global_position.x, global_position.y if is_nan(_y_chao) else _y_chao)
		if not is_nan(c) and (is_nan(_y_chao) or c < _y_chao + 1.6):
			_y_chao = c
		_pulo = move_toward(_pulo, 1.3 if is_nan(c) else 0.0, 6.0 * delta)  # sobre buraco: salta
		if not is_nan(_y_chao):
			global_position.y = _y_chao + _pulo
	var passo := 16.0 if correndo else 5.0
	m.corpo.position.y = Personagens._A_CORPO + absf(sin(t * passo * 0.5)) * (0.08 if correndo else 0.02)
	m.corpo.rotation.z = sin(t * passo * 0.5) * (0.08 if correndo else 0.03)
	for i in m.pernas.size():
		m.pernas[i].rotation.z = sin(t * passo + i * PI) * (0.7 if correndo else 0.15)
	if not correndo and main and is_instance_valid(main.chapeu):  # parado, fica de olho no Chapéu
		var d: Vector3 = main.chapeu.global_position - global_position
		if absf(d.x) > 0.3:
			Personagens.virar(visual, signf(d.x), minf(1.0, 6.0 * delta))
		m.rosto.olhar = Vector2(0.0, clampf(d.y / 3.0, -1.0, 1.0))


## Espera presa a ele: se ele for tirado da fase (volta ao checkpoint), a ação para junto.
func _pausa(s: float) -> void:
	await create_tween().tween_interval(s).finished


func falar(texto: String, segundos := 2.0) -> void:
	fala.text = texto
	if main and main.hud:  # o balão vai pro HUD, grande e na frente de tudo; Boi longe da tela não fala
		var olho: float = main.camera.global_position.x if is_nan(main._cena_x) else main._cena_x  # nas cenas, onde a câmera vai parar
		if absf(global_position.x - olho) < 12.0:
			main.hud.falar_boi(texto, segundos)
	else:
		_fala_t = segundos
	Musica.sfx("mugido" if texto.length() > 20 else "mugido_curto", 0.06)
	m.rosto.expressar("risada", segundos)
	m.rosto.falar(minf(segundos, 0.3 + texto.length() * 0.06))


## Passa correndo em linha reta de `de` até `ate`, aos pulos, e some.
func correr(de: Vector3, ate: Vector3, segundos: float) -> void:
	global_position = de
	correndo = true
	Personagens.virar(visual, signf(ate.x - de.x), 1.0)
	m.rosto.expressar("risada")
	var tw := create_tween()
	tw.tween_property(self, "global_position:x", ate.x, segundos)
	await tw.finished
	queue_free()


## Volta no meio da fase: corre até cada alvo, dá uma cabeçada no chão e dali sai um bicho arengueiro.
## alvos: [[posição, tipo do bicho], ...]
func atacar(alvos: Array) -> void:
	var chegada := global_position
	global_position = chegada + Vector3(8, 0, 0)  # chega correndo pela direita, no chão
	await _ir(chegada, 1.0)
	falar(Tema.TEXTOS.apontador, 3.0)
	await _pausa(2.2)
	for alvo in alvos:
		await _ir(alvo[0] + Vector3(0.9, 0.0, 0), 0.6)
		await _cabecada(alvo[0], alvo[1])
	falar(Tema.TEXTOS.risada, 1.5)
	await _pausa(0.8)
	await _ir(global_position + Vector3(12, 0, 0), 1.0)
	queue_free()


func _ir(destino: Vector3, segundos: float) -> void:
	correndo = true
	Personagens.virar(visual, signf(destino.x - global_position.x + 0.001), 1.0)
	var tw := create_tween()
	tw.tween_property(self, "global_position:x", destino.x, segundos).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	correndo = false


func _cabecada(alvo: Vector3, tipo: String) -> void:
	Personagens.virar(visual, signf(alvo.x - global_position.x + 0.001), 1.0)
	m.rosto.expressar("bravo")
	var tw := create_tween()  # empina e bate a cabeça no chão
	tw.tween_property(m.corpo, "rotation:z", 0.35, 0.2)
	tw.tween_property(m.corpo, "rotation:z", -0.45, 0.08)
	await tw.finished
	Musica.sfx("pouso", 0.0)
	main.criar_rabisco(alvo, tipo)
	await _pausa(0.4)
	m.rosto.expressar(m.rosto.padrao)


# ---------------------------------------------------------------- batalha final

## O Boi corre de um lado pro outro da arena. Bate na porteira e fica tonto: aí é a hora do bastão.
## A cada duas corridas dá uma cabeçada no chão e acorda um calango. Com metade da vida corre mais.
func batalha(x0: float, x1: float, y: float) -> void:
	add_to_group("chefe")
	vida = 8
	global_position = Vector3(x1 - 1.6, y, 0.3)
	_y_chao = y
	Personagens.virar(visual, -1.0, 1.0)
	falar(Tema.TEXTOS.boi_desafio, 3.0)
	await _pausa(2.6)
	var lado := -1.0
	var n := 0
	var meio_dito := false
	while vida > 0:
		Personagens.virar(visual, lado, 1.0)
		m.rosto.expressar("bravo")
		for i in 3:  # bate a pata no chão: é o aviso
			var tw := create_tween()
			tw.tween_property(m.corpo, "rotation:z", 0.25 * -lado, 0.12)
			tw.tween_property(m.corpo, "rotation:z", 0.0, 0.12)
			await tw.finished
			main.pisao()
		var vel := 8.0 if vida > 4 else 11.5
		var destino: float = (x0 + 1.5) if lado < 0.0 else (x1 - 1.5)
		investindo = true
		var rastro := _fumaca(global_position, 18, 1.2)  # fumacinha atrás enquanto corre
		rastro.emitting = true
		_rastro = rastro
		await _ir(Vector3(destino, y, 0), absf(destino - global_position.x) / vel)
		investindo = false
		_rastro = null
		rastro.emitting = false
		get_tree().create_timer(1.0).timeout.connect(rastro.queue_free)
		# trombou na porteira: fica tonto
		main._tremor = 0.4
		Musica.sfx("pouso", 0.0)
		m.rosto.expressar("desmaio")
		_poeira_trombada(global_position.x + lado * 0.9, y)  # bateu: poeira subindo da porteira
		vivo = true
		_tonto = 2.6
		if not _dica_tonto_dada:
			_dica_tonto_dada = true
			main.hud.dica_temporaria("dica_boi_tonto", "atacar", 3.0)
		while _tonto > 0.0 and vida > 0:
			await _pausa(0.05)  # espera presa ao Boi: se ele sumir (voltou ao checkpoint), a luta para junto
		vivo = false
		if vida <= 0:
			break
		m.corpo.rotation.z = 0.0
		m.rosto.expressar(m.rosto.padrao)
		n += 1
		if vida <= 4 and not meio_dito:
			meio_dito = true
			falar(Tema.TEXTOS.boi_bravo, 2.0)
		if n % 2 == 0:
			await _cabecada(Vector3((x0 + x1) / 2.0, y, 0), "calango" if vida > 4 else "calango_vermelho")
		lado = -lado
	remove_from_group("chefe")
	m.corpo.rotation.z = 0.0
	vencido.emit()


## Fumaça de poeira (só enfeite): bolinhas cor de terra que crescem e somem.
func _fumaca(pos: Vector3, quantas: int, forca: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.45, 0.45)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.vertex_color_use_as_albedo = true
	var g := GradientTexture2D.new()  # bolinha macia
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	g.gradient = gr
	mt.albedo_texture = g
	q.material = mt
	p.mesh = q
	p.amount = quantas
	p.lifetime = 0.7
	p.direction = Vector3(0, 1, 0)
	p.spread = 70.0
	p.initial_velocity_min = forca * 0.4
	p.initial_velocity_max = forca
	p.gravity = Vector3(0, 0.6, 0)
	p.damping_min = 3.0
	p.damping_max = 5.0
	var cs := Curve.new()
	cs.add_point(Vector2(0, 0.5))
	cs.add_point(Vector2(1, 1.6))
	p.scale_amount_curve = cs
	var cor := Gradient.new()
	cor.set_color(0, Color(0.86, 0.72, 0.55, 0.9))
	cor.set_color(1, Color(0.86, 0.72, 0.55, 0.0))
	p.color_ramp = cor
	main.add_child(p)
	p.global_position = pos
	return p


## Trombada na porteira: nuvem de poeira que sobe e some.
func _poeira_trombada(x: float, y: float) -> void:
	var p := _fumaca(Vector3(x, y + 0.5, 0.5), 22, 3.5)
	p.one_shot = true
	p.explosiveness = 0.9
	p.emitting = true
	get_tree().create_timer(1.5).timeout.connect(p.queue_free)


func levar_golpe(_dano: int, de_lado: float) -> void:
	if not vivo or vida <= 0:
		Musica.sfx("clique")  # correndo ele não sente nada
		return
	vida -= 1
	Musica.sfx("acerto")
	Musica.sfx("mugido_curto", 0.1)
	_tonto = minf(_tonto, 1.0) if vida % 2 == 0 else _tonto  # dá pra acertar 2 vezes por tontura
	var tw := create_tween()
	tw.tween_property(m.raiz, "scale", Vector3(1.5, 1.05, 1.3), 0.06)
	tw.tween_property(m.raiz, "scale", Vector3.ONE * 1.3, 0.15)
	global_position.x += de_lado * 0.25

extends Node3D
## Final do jogo (depois de amansar o Boi): de volta ao arraial o Boi pede desculpa, o povo levanta a festa,
## passa o desfile do folguedo, a câmera se afasta e sobem os créditos. Num canto dos créditos o Chapéu e o
## Boi brincam de pega-pega entrando por uma porta e saindo por outra (gag de desenho animado).
## Confirmar nos créditos volta pra capa.

const FALAS := [
	["BOI", "Desculpa o fuá, gente! Eu me assustei com os fogos e saí correndo..."],
	["MESTRA", "Tá perdoado, Boi! Bora botar a festa de pé de novo!"],
	["CHAPÉU", "Arretado! Agora o folguedo vai até o sol raiar!"],
]
const CREDITOS := [
	["O FUÁ DO BOI", 64], ["", 20], ["um dia de folguedo alagoano", 28], ["", 40],
	["Feito para a Game Jam de Folguedos", 26], ["", 30],
	["EQUIPE", 34], ["Henrique Leandro Ramos Silva", 30], ["e Claude, a IA da Anthropic", 24], ["", 20],
	["JOGO, ARTE, ROTEIRO, PROGRAMAÇÃO E MÚSICA", 34], ["Henrique Leandro Ramos Silva", 26], ["", 30],
	["ELENCO", 34], ["", 6],
	["Siri da Lagoa", 26], ["no papel de Siri da Lagoa", 18], ["Siri Cascudo", 26], ["no papel de Siri Cascudo", 18],
	["Calango", 26], ["no papel de Calango", 18], ["Calango Vermelho", 26], ["no papel de Calango Vermelho", 18],
	["Mandacaru Brabo", 26], ["no papel de Mandacaru Brabo", 18], ["Mandacaru Florido", 26], ["no papel de Mandacaru Florido", 18],
	["Morcego do Velho Chico", 26], ["no papel de Morcego do Velho Chico", 18],
	["Siri-Rei", 26], ["no papel de Siri-Rei", 18], ["Calango-Rei", 26], ["no papel de Calango-Rei", 18], ["", 24],
	["COM A PARTICIPAÇÃO DE", 34], ["", 6],
	["Chapéu de Guerreiro", 26], ["no papel do herói", 18], ["Boi do Reisado", 26], ["no papel do Boi fujão", 18],
	["A Mestra", 26], ["no papel da Mestra do Pastoril", 18], ["A Contramestra", 26], ["no papel da Contramestra", 18],
	["As pastorinhas e o povo da festa", 24], ["", 30],
	["FERRAMENTAS", 34], ["Godot 4, Blender e a IA Claude (Anthropic)", 24], ["", 30],
	["CORDÉIS DA LOJINHA", 34], ["José Pacheco (domínio público)", 26], ["A Chegada de Lampião no Inferno", 22],
	["O Grande Debate de Lampião com São Pedro", 22], ["A Intriga do Cachorro com o Gato", 22], ["Lampião e a Velha Feiticeira", 22], ["", 30],
	["MUGIDO DO BOI", 34], ["Gravação de Lucien Mahin (Lucyin)", 24], ["CC BY-SA 4.0, Wikimedia Commons", 20], ["", 30],
	["VOZES DA ABERTURA", 34], ["Narração e Mestra geradas por IA", 24], ["", 30],
	["LETRA DE CORDEL", 34], ["Fonte Xilosa, de Atila Milanio", 26], ["", 30],
	["INSPIRAÇÃO", 34], ["Guerreiro, Pastoril, Reisado, Coco de Roda", 24], ["e todos os brincantes de Alagoas", 24], ["", 50],
	["Obrigado por jogar, visse!", 40],
]
const PORTAS := [Vector3(-2.6, 2.6, 0), Vector3(0, 2.6, 0), Vector3(2.6, 2.6, 0),
	Vector3(-2.6, 0, 0), Vector3(0, 0, 0), Vector3(2.6, 0, 0)]  # casarão: 2 andares x 3 portas
const CASARAO := Vector3(204, 0, 0)

var t := 0.0
var cam := Camera3D.new()
var chapeu: Dictionary
var boi: Dictionary
var gente: Array[Node3D] = []  # pastorinhas
var _seg: Dictionary = {}      # holder de cada personagem: quem anda e pra onde olha
var _correndo := {}
var _tela := Control.new()
var _fala: Array = []
var _cartaz := ""
var _cartaz_sub := ""
var _escuro := 1.0
var _creditos := 720.0        # y do topo dos créditos


## Altura da lista inteira: os créditos só acabam depois da última linha subir e sumir.
static func _altura_creditos() -> float:
	var h := 0.0
	for linha in CREDITOS:
		h += linha[1] + 18
	return h + 60.0
var _rolando := false
var _confete: Array[Node3D] = []
var _festa: Array[Sprite3D] = []
var _folhas: Array[Node3D] = []  # folhas de porta do casarão
var _saindo := false
var bichos: Array[Node3D] = []  # os bichos da viagem, agora amigos, dançando na festa
var _voando: Array[Node3D] = []  # morcegos rodando em cima do arraial


func _ready() -> void:
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 6.5
	cam.position = Vector3(0, 2.6, 20)
	add_child(cam)
	var luz := DirectionalLight3D.new()  # o casarão é de caixa 3D: sem luz ficava escuro
	luz.rotation = Vector3(-0.6, 0.4, 0)
	add_child(luz)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	we.environment.ambient_light_energy = 0.8
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.98, 0.78, 0.55)
	add_child(we)
	_arraial()
	_casarao()
	var camada := CanvasLayer.new()
	add_child(camada)
	_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.draw.connect(_desenhar)
	camada.add_child(_tela)
	Musica.tocar(Musica.Estado.VITORIA)
	get_tree().create_timer(2.4).timeout.connect(func(): if not _saindo: Musica.tocar_faixa("musica_final"))
	_roteiro()
	var args := OS.get_cmdline_user_args()
	for a in args:  # print: --captura=arquivo --espera=segundos
		if a.begins_with("--captura="):
			var espera := 3.0
			for b in args:
				if b.begins_with("--espera="):
					espera = float(b.trim_prefix("--espera="))
			await get_tree().create_timer(espera).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(a.trim_prefix("--captura="))
			get_tree().quit()


func _personagem(d: Dictionary, x: float, escala: float, olha: float) -> Node3D:
	var h := Node3D.new()
	h.position = Vector3(x, 0, 0.3)
	h.scale.x = olha
	d.raiz.scale = Vector3.ONE * escala
	h.add_child(d.raiz)
	add_child(h)
	return h


func _arraial() -> void:
	var fundo := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(80, 30)
	fundo.mesh = q
	fundo.position = Vector3(0, 6, -3)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = preload("res://scripts/titulo.gd").FUNDO
	for p in ["ceu_a", "ceu_b"]:
		m.set_shader_parameter(p, Color(0.98, 0.78, 0.55))  # o sol raiando
	for p in ["baixo_a", "baixo_b"]:
		m.set_shader_parameter(p, Color(0.5, 0.34, 0.2))
	fundo.material_override = m
	add_child(fundo)
	for f in [["barraca", 0.016, Vector2(80, 150), -6.5], ["fogueira", 0.013, Vector2(50, 106), -2.0],
			["barraca", 0.016, Vector2(80, 150), 5.5], ["bandeirolas", 0.02, Vector2(150, 0), -4.5], ["bandeirolas", 0.02, Vector2(150, 0), 4.5]]:
		var s := Personagens.desenho(f[0], f[1], f[2], 0.0)
		s.position += Vector3(f[3], 4.6 if f[0] == "bandeirolas" else 0.0, -0.4)
		if f[0] == "barraca":  # começa caída do fuá; o povo levanta
			s.rotation.z = -1.35
			s.position.y = 0.55
			_festa.append(s)
		add_child(s)
		if f[0] == "bandeirolas":
			Personagens.postes_bandeirola(self, s, f[1], 0.0)
	# mais arraial: coqueiros e palafita no fundo, outra fileira de bandeirola, mais barraca e fogueira
	for f in [["coqueiro", 0.02, Vector2(70, 248), -10.5, -1.2], ["coqueiro", 0.018, Vector2(70, 248), 9.8, -1.2],
			["palafita", 0.018, Vector2(80, 178), 12.5, -1.4], ["palafita", 0.016, Vector2(80, 178), -13.0, -1.4],
			["barraca", 0.016, Vector2(80, 150), -10.0, -0.8], ["barraca", 0.016, Vector2(80, 150), 9.0, -0.8],
			["fogueira", 0.011, Vector2(50, 106), 7.6, -0.5], ["bandeirolas", 0.02, Vector2(150, 0), -12.0, -0.9],
			["bandeirolas", 0.02, Vector2(150, 0), 0.0, -0.9], ["bandeirolas", 0.02, Vector2(150, 0), 12.0, -0.9]]:
		var s := Personagens.desenho(f[0], f[1], f[2], 0.0)
		s.position += Vector3(f[3], 5.4 if f[0] == "bandeirolas" else 0.0, f[4])
		add_child(s)
		if f[0] == "bandeirolas":
			Personagens.postes_bandeirola(self, s, f[1], 0.0)
	# os bichos da viagem viraram amigos e vieram pra festa: [desenho, escala, âncora, x, cor]
	for b in [["siri", 0.0057, Vector2(70, 100), -2.6, Color(0.96, 0.5, 0.22)], ["siri", 0.0062, Vector2(70, 100), 2.9, Color(0.5, 0.42, 0.68)],
			["calango", 0.0065, Vector2(90, 66), -5.8, Color(0.55, 0.8, 0.35)], ["calango", 0.0068, Vector2(90, 66), 6.4, Color(0.92, 0.32, 0.22)],
			["mandacaru", 0.007, Vector2(60, 198), -8.2, Color(0.45, 0.75, 0.42)], ["siri", 0.011, Vector2(70, 100), -7.0, Color(0.88, 0.22, 0.2)],
			["calango", 0.012, Vector2(90, 66), 8.2, Color(0.95, 0.55, 0.1)]]:
		var h := Node3D.new()
		var s := Personagens.desenho(b[0], b[1], b[2], 0.0)
		s.modulate = b[4]
		h.add_child(s)
		h.position = Vector3(b[3], 0, 0.05)
		h.scale.x = 1.0 if b[3] < 0.0 else -1.0
		add_child(h)
		bichos.append(h)
	for k in 3:
		var mc := Personagens.desenho("morcego", 0.0055, Vector2(80, 44), 0.0)
		mc.modulate = Color(0.55, 0.45, 0.75)
		add_child(mc)
		_voando.append(mc)
	chapeu = Personagens.chapeu()
	for a in OS.get_cmdline_user_args():  # teste: --roupa=N
		if a.begins_with("--roupa="):
			Loja.vestida_no_fim = int(a.trim_prefix("--roupa="))
	Personagens.pintar(chapeu, Loja.ROUPAS[clampi(Loja.vestida_no_fim, 0, Loja.ROUPAS.size() - 1)][2])
	_seg["chapeu"] = _personagem(chapeu, -0.8, 1.3, 1.0)
	boi = Personagens.apontador()
	_seg["boi"] = _personagem(boi, 1.6, 1.4, -1.0)
	boi.rosto.padrao = "normal"
	boi.rosto.expressar("susto", 3.0)
	for i in 4:
		var p := Node3D.new()
		p.add_child(Personagens.desenho("pastorinha_mestra" if i % 2 == 0 else "pastorinha_contra", 0.011, Vector2(40, 114), 0.0))
		p.position = Vector3([-4.6, -3.4, 3.4, 4.6][i], 0, 0.1)
		p.scale.x = 1.0 if i < 2 else -1.0
		add_child(p)
		gente.append(p)


## Fachada de casarão com 6 portas, longe do arraial: é onde a câmera vai nos créditos.
func _casarao() -> void:
	var parede := Modelos.caixa(Vector3(9.0, 5.4, 0.4), Color(0.93, 0.8, 0.6))
	parede.position = CASARAO + Vector3(0, 2.3, -0.6)
	add_child(parede)
	var piso := Modelos.caixa(Vector3(9.4, 0.25, 0.6), Color(0.45, 0.28, 0.16))
	piso.position = CASARAO + Vector3(0, 2.48, -0.3)
	add_child(piso)
	var chao := Modelos.caixa(Vector3(40, 0.6, 2), Color(0.5, 0.34, 0.2))
	chao.position = CASARAO + Vector3(0, -0.3, -0.5)
	add_child(chao)
	var telhado := Modelos.caixa(Vector3(10, 0.5, 0.8), Color(0.62, 0.22, 0.14))
	telhado.position = CASARAO + Vector3(0, 5.2, -0.5)
	add_child(telhado)
	for p in PORTAS:
		var buraco := Modelos.caixa(Vector3(1.1, 1.9, 0.05), Color(0.08, 0.05, 0.04))
		buraco.position = CASARAO + p + Vector3(0, 0.95, -0.38)
		add_child(buraco)
		var dobradica := Node3D.new()  # a folha gira pela beirada
		dobradica.position = CASARAO + p + Vector3(-0.55, 0.95, -0.3)
		add_child(dobradica)
		var folha := Modelos.caixa(Vector3(1.1, 1.9, 0.06), [Color(0.2, 0.45, 0.7), Color(0.75, 0.2, 0.15), Color(0.2, 0.55, 0.3)][_folhas.size() % 3])
		folha.position.x = 0.55
		dobradica.add_child(folha)
		_folhas.append(dobradica)


# ---------------------------------------------------------------- roteiro

func _esperar(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _roteiro() -> void:
	create_tween().tween_property(self, "_escuro", 0.0, 1.0)
	_cartaz = "DE VOLTA AO ARRAIAL"
	await _esperar(2.0)
	_cartaz = ""
	for f in FALAS:
		_fala = f
		if f[0] == "BOI":
			boi.rosto.expressar("susto", 3.0)
		await _esperar(3.4)
	_fala = []
	for s in _festa:  # levantam a festa
		var tw := create_tween()
		tw.tween_property(s, "rotation:z", 0.0, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(s, "position:y", 0.0, 0.6)
	Musica.sfx("checkpoint", 0.0)
	boi.rosto.padrao = "risada"
	chapeu.rosto.padrao = "feliz"
	for k in 3:  # todo mundo pula comemorando
		for n in [_seg.chapeu, _seg.boi] + gente + bichos:
			var tw := create_tween()
			tw.tween_property(n, "position:y", 1.0, 0.22).set_ease(Tween.EASE_OUT)
			tw.tween_property(n, "position:y", 0.0, 0.22).set_ease(Tween.EASE_IN)
		Musica.sfx("pulo", 0.1)
		await _esperar(0.55)
	# desfile: todo mundo em fila, da esquerda pra direita, com confete
	_cartaz = "O DESFILE DO FOLGUEDO"
	var fila: Array = [_seg.boi, _seg.chapeu] + gente + bichos
	create_tween().tween_property(self, "_escuro", 1.0, 0.4)
	await _esperar(0.45)
	for i in fila.size():
		fila[i].position.x = -9.0 - i * 1.25
		fila[i].scale.x = absf(fila[i].scale.x)
		_correndo[fila[i]] = true
	create_tween().tween_property(self, "_escuro", 0.0, 0.4)
	_confetes()
	for n in fila:
		create_tween().tween_property(n, "position:x", n.position.x + 24.0, 9.2)
	await _esperar(5.0)
	_cartaz = ""
	await _esperar(4.2)
	for n in fila:
		_correndo[n] = false
	# zoom out: a festa inteira lá de cima
	var tw := create_tween().set_parallel()
	tw.tween_property(cam, "size", 16.0, 3.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(cam, "position", Vector3(2, 6, 20), 3.5).set_trans(Tween.TRANS_SINE)
	await _esperar(2.0)
	_cartaz = "FIM"
	_cartaz_sub = Tema.TEXTOS.fim_sub
	await _esperar(3.5)
	create_tween().tween_property(self, "_escuro", 1.0, 0.6)
	await _esperar(0.7)
	_cartaz = ""
	_cartaz_sub = ""
	# créditos: câmera no casarão; os créditos sobem do lado esquerdo
	cam.size = 7.5
	cam.position = Vector3(CASARAO.x - 4.2, 2.6, 20)
	for n in [_seg.chapeu, _seg.boi]:
		n.visible = false
		n.position = CASARAO + Vector3(0, 0, 0.3)
		n.scale = Vector3(absf(n.scale.x), 1, 1)
	create_tween().tween_property(self, "_escuro", 0.0, 0.6)
	_rolando = true
	_pega_pega()


func _confetes() -> void:
	for i in 70:
		var c := Modelos.caixa(Vector3(0.12, 0.08, 0.01), Tema.FITAS[i % Tema.FITAS.size()])
		c.position = Vector3(randf_range(-7, 7), randf_range(6, 14), 0.5)
		add_child(c)
		_confete.append(c)


# ---------------------------------------------------------------- pega-pega das portas

func _porta(i: int, abrir: bool) -> void:
	create_tween().tween_property(_folhas[i], "rotation:y", -1.4 if abrir else 0.0, 0.15)
	if abrir:
		Musica.sfx("clique", 0.1)


## Sai pela porta a, corre até a porta b e entra.
func _travessia(quem: String, a: int, b: int, dur: float) -> void:
	var n: Node3D = _seg[quem]
	_porta(a, true)
	await _esperar(0.15)
	n.position = CASARAO + PORTAS[a] + Vector3(0, 0, 0.3)
	n.visible = true
	n.scale.x = 1.0 if PORTAS[b].x >= PORTAS[a].x else -1.0
	_correndo[n] = true
	await _esperar(0.2)
	_porta(a, false)
	var alvo: Vector3 = CASARAO + PORTAS[b] + Vector3(0, 0, 0.3)
	if PORTAS[b].y != PORTAS[a].y:  # outro andar: sai pela beirada e reaparece na porta de lá
		alvo = CASARAO + PORTAS[a] + Vector3(6.0 * n.scale.x, 0, 0.3)
	var tw := create_tween()
	tw.tween_property(n, "position", alvo, dur)
	await tw.finished
	if PORTAS[b].y == PORTAS[a].y:
		_porta(b, true)
		await _esperar(0.15)
		_porta(b, false)
	n.visible = false
	_correndo[n] = false


## Espia pela porta: abre, olha pros dois lados, fecha.
func _espiar(quem: String, i: int, rosto: String) -> void:
	var n: Node3D = _seg[quem]
	var d: Dictionary = chapeu if quem == "chapeu" else boi
	_porta(i, true)
	n.position = CASARAO + PORTAS[i] + Vector3(0, 0, 0.3)
	n.visible = true
	for k in 2:
		n.scale.x = -1.0 if k == 0 else 1.0
		await _esperar(0.45)
	d.rosto.expressar(rosto, 1.0)
	await _esperar(0.5)


func _pega_pega() -> void:
	while not _saindo:
		await _espiar("chapeu", 0, "normal")  # o Chapéu procura o Boi lá em cima...
		_seg.chapeu.visible = false
		_porta(0, false)
		await _espiar("boi", 4, "risada")  # ...o Boi aparece embaixo e vê
		_seg.boi.visible = false
		_porta(4, false)
		_travessia("chapeu", 1, 2, 1.0)  # corre pra um lado
		await _esperar(0.5)
		await _travessia("boi", 3, 5, 1.6)  # e o Boi atrás, no andar de baixo
		_travessia("boi", 5, 3, 1.6)  # voltam de onde não se espera: agora é o Chapéu que corre atrás
		await _esperar(0.45)
		await _travessia("chapeu", 5, 3, 1.4)
		await _espiar("boi", 1, "susto")  # os dois na mesma porta!
		_seg.chapeu.position = _seg.boi.position + Vector3(0.6, 0, 0.1)
		_seg.chapeu.visible = true
		chapeu.rosto.expressar("susto", 1.0)
		await _esperar(0.6)
		_porta(1, false)
		_travessia("boi", 1, 0, 0.8)
		await _travessia("chapeu", 1, 2, 0.8)
		await _esperar(0.8)


# ---------------------------------------------------------------- laço e tela

func _process(delta: float) -> void:
	t += delta
	for d in [chapeu, boi]:
		var h: Node3D = _seg["chapeu" if d == chapeu else "boi"]
		var anda: bool = _correndo.get(h, false)
		Personagens.animar_pernas(d.pernas, anda, t, minf(1.0, 12.0 * delta))
		if not d.has("y0"):
			d.y0 = d.corpo.position.y  # altura do corpo em cima das pernas (zerar afundava o boneco no chão)
		d.corpo.position.y = d.y0 + (absf(sin(t * 16.0)) * 0.08 if anda else 0.0)
		if d == chapeu:  # braços como no jogo: soltos do lado, balançando ao correr (parados ficavam atravessados no corpo)
			var bal := sin(t * 16.0) * 0.5 if anda else sin(t * 3.0) * 0.08
			chapeu.bracos[0].rotation.z = 0.15 - bal
			chapeu.bracos[1].rotation.z = 0.1 + bal
	for i in gente.size():
		gente[i].position.y = absf(sin(t * 6.0 + i)) * 0.18 if not _correndo.get(gente[i], false) else absf(sin(t * 12.0 + i)) * 0.25
	for i in bichos.size():  # dança: siri de lado, calango aos pulinhos
		if not _correndo.get(bichos[i], false):
			bichos[i].position.y = absf(sin(t * 5.0 + i * 1.3)) * 0.22
			bichos[i].rotation.z = sin(t * 4.0 + i) * 0.12
		else:
			bichos[i].position.y = absf(sin(t * 12.0 + i)) * 0.25
	for i in _voando.size():
		_voando[i].position = Vector3(cos(t * 0.9 + i * 2.1) * 6.0, 6.2 + sin(t * 2.3 + i) * 0.6, -0.6)
	for c in _confete:
		c.position.y -= delta * 2.0
		c.rotation.z += delta * 4.0
		if c.position.y < -1.0:
			c.position.y = 9.0
	if _rolando:
		_creditos -= delta * 45.0
		if Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("pular") or _creditos < -_altura_creditos():
			_capa()
	_tela.queue_redraw()


func _capa() -> void:
	if _saindo:
		return
	_saindo = true
	var tw := create_tween()
	tw.tween_property(self, "_escuro", 1.0, 0.8)
	tw.tween_callback(func():
		Musica.sem_faixa(false)
		get_tree().change_scene_to_file("res://titulo.tscn"))


func _desenhar() -> void:
	var c := _tela
	var f := Cordel.texto_fonte
	var esc := Acess.escala()
	if _cartaz != "":
		var h := 150.0 if _cartaz_sub != "" else 110.0
		Cordel.papel(c, Rect2(300, 24, 680, h))
		Cordel.titulo(c, _cartaz, Vector2(640, 102), 60, Cordel.ENCARNADO)
		if _cartaz_sub != "":
			c.draw_string(f, Vector2(300, 150), _cartaz_sub, HORIZONTAL_ALIGNMENT_CENTER, 680, int(22 * esc), Cordel.TINTA)
	if not _fala.is_empty():
		var r := Rect2(190, 24, 900, 150)
		Cordel.papel(c, r)
		Cordel.titulo(c, _fala[0], Vector2(r.position.x + 110, r.position.y + 62), 36, Cordel.ENCARNADO)
		c.draw_multiline_string(f, r.position + Vector2(220, 66), _fala[1], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 260, int(28 * minf(esc, 1.25)), 3, Cordel.TINTA)
	if _rolando:
		c.draw_rect(Rect2(0, 0, 560, 720), Color(0.05, 0.03, 0.02, 0.85))
		var y := _creditos
		for linha in CREDITOS:
			y += linha[1] + 18
			if y < -80 or y > 800:
				continue
			if linha[1] >= 34:
				Cordel.titulo(c, linha[0], Vector2(280, y), linha[1], Color(1, 0.85, 0.3), Color(0, 0, 0, 0), 1.0, 500.0)
			else:
				c.draw_string(f, Vector2(20, y), linha[0], HORIZONTAL_ALIGNMENT_CENTER, 520, linha[1], Cordel.CLARO)
		c.draw_string(f, Vector2(0, 708), "%s voltar pra capa" % Cordel.botao("confirmar"), HORIZONTAL_ALIGNMENT_RIGHT, 1260, 20, Cordel.TINTA)
	if _escuro > 0.0:
		c.draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, _escuro))

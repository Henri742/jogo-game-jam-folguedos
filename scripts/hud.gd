class_name Hud
extends CanvasLayer
## Tela por cima do jogo: corações, espelhinhos, carretéis, a barra de fita do chapéu, as Pastorinhas-guia
## (a Mestra, do cordão encarnado, e a Contramestra, do azul) com o balão de dica, textos grandes,
## menu de pausa e escolha de ícones pro controle genérico.

const CONTADOR := Vector2(40, 76)  # onde fica a estrelinha do contador
const CONTADOR_TINTA := Vector2(40, 112)  # estrelas de tinta (pegas/total)
const CARTAZ := 9.0  # segundos do cartaz das estrelas de tinta no começo
const BARRA_FITA := Rect2(78, 140, 150, 16)  # quanta fita ainda tem no chapéu
const ITALICO := Transform2D(Vector2(1.0, 0.25), Vector2(0.0, 1.0), Vector2.ZERO)  # inclina a letra (espaço da fonte)

var _falando := 0.0  # segundos de boca mexendo no Doodle
var main
var tela := Control.new()
var fonte: Font
var t := 0.0
# dica de área (a fase define a cada frame)
var dica_txt := ""
var dica_acao := ""
# dica temporária (tem prioridade)
var temp_txt := ""
var temp_acao := ""
var temp_t := 0.0
# fala da abertura
var fala_txt := ""
var fala_fofoca := false
var centro := ""
var boi_fala := ""   # fala do Boi: balanço grande embaixo da tela (a de cima da cabeça dele ficava escondida no fundo)
var _boi_ate := 0.0
var centro_sub := ""
var rotulo := ""  # nome preso a um ponto do mundo (bicho apresentado, fitas do chapéu), com setinha pra baixo
var rotulo_sub := ""
var rotulo_pos := Vector3.ZERO
var rotulo_lado := false  # cartão do lado direito do ponto, setinha pra esquerda (não tampa o que aponta)
var _mostrando := ""
var _pulso_estrela := 0.0
var _pulso_tinta := 0.0
var _cartaz := 0.0
var _treme_estrela := 0.0
var _voando: Array = []  # estrelinhas perdidas saindo do contador: [posição, velocidade, giro]
var _revela := 0.0
var cortina := 0.0  # 0..1: tela preta da viagem entre mundos
var viagem := ""
var morte := 0.0  # 0..1: "SE LASCOU!" no meio da tela, em letra de cordel
var fonte_cordel: Font = load("res://arte/fontes/xilosa.ttf")
var iris := 1.0  # 1 = tela aberta; fecha (0) num círculo em volta do Chapéu quando ele perde
var _ditas := {}  # cada dica temporária aparece uma vez só
var guia_tela := Vector2(70, 250)  # onde está (na tela) a cabeça da Pastorinha que fala: o balão aponta pra ela
var menu := MenuCordel.new()
var config := MenuCordel.new()
var popup := PanelContainer.new()
static var despausou_em := -10  # frame em que algum menu/sala fechou: a mesma tecla não reabre a pausa


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	fonte = ThemeDB.fallback_font
	tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela.draw.connect(_desenhar)
	Musica.tocou.connect(_legenda_som)
	add_child(tela)
	_criar_menu()
	_criar_popup()
	Controles.generico_detectado.connect(_on_generico)


var dica_ancora := Vector3.INF  # ponto do caderno onde a placa é desenhada
var dica_forma := "nuvem"
var dica_cor := Tema.DOODLE


## Placa-rabisco desenhada no caderno, presa a um ponto do mundo.
func falar_boi(texto: String, segundos: float) -> void:
	boi_fala = texto
	_boi_ate = t + segundos


func definir_dica(texto_chave: String, acao: String, ancora := Vector3.INF, forma := "nuvem", cor := Tema.DOODLE) -> void:
	dica_txt = Tema.TEXTOS.get(texto_chave, "")
	dica_acao = acao
	dica_ancora = ancora
	dica_forma = forma
	dica_cor = cor


func dica_temporaria(texto_chave: String, acao: String, segundos := 4.0) -> void:
	if _ditas.has(texto_chave):
		return
	_ditas[texto_chave] = true
	temp_txt = Tema.TEXTOS.get(texto_chave, "")
	temp_acao = acao
	temp_t = segundos * (2.0 if Acess.dicas_longas else 1.0)


func ganhou_estrela() -> void:
	_pulso_estrela = 1.0


func ganhou_estrela_tinta() -> void:
	_pulso_tinta = 1.0


## Cartaz do começo: mostra como é a estrela de tinta e o que ela faz. Some sozinho ou num botão.
func cartaz_tinta() -> void:
	_cartaz = CARTAZ


## As estrelinhas pegas depois do checkpoint saem voando do contador e somem.
func perder_estrelas(n: int) -> void:
	_treme_estrela = 0.8
	for i in n:
		var a := -PI / 2.0 + randf_range(-1.1, 1.1)
		_voando.append([CONTADOR, Vector2(cos(a), sin(a)) * randf_range(260.0, 420.0), randf_range(-8.0, 8.0), 0.0])


func falar(texto: String, fofoca := false) -> void:
	fala_txt = texto
	fala_fofoca = fofoca


func _process(delta: float) -> void:
	t += delta
	temp_t -= delta
	var conteudo := _conteudo()
	if conteudo[0] != _mostrando:
		_mostrando = conteudo[0]
		_revela = 0.0
		_falando = minf(3.0, 0.4 + _mostrando.length() * 0.045)  # o Doodle "lê" o balão
	_falando -= delta
	_pulso_estrela = maxf(0.0, _pulso_estrela - delta * 3.0)
	_pulso_tinta = maxf(0.0, _pulso_tinta - delta * 2.0)
	_cartaz -= delta
	if _cartaz > 0.6 and _cartaz < CARTAZ - 1.5 and (Input.is_action_just_pressed("pular") 			or Input.is_action_just_pressed("atacar") or Input.is_action_just_pressed("desenhar")):
		_cartaz = 0.6
	_treme_estrela = maxf(0.0, _treme_estrela - delta)
	for v in _voando:
		v[1].y += 900.0 * delta
		v[0] += v[1] * delta
		v[3] += delta
	_voando = _voando.filter(func(v): return v[3] < 1.2)
	_revela = minf(1.0, _revela + delta * 2.2)
	if Input.is_action_just_pressed("pausa") and main.em_jogo and not popup.visible and not get_tree().paused and not main.loja.aberta 			and Engine.get_process_frames() - despausou_em > 1:
		pausar(true)
	tela.queue_redraw()


## [texto, ação, é_fofoca]
func _conteudo() -> Array:
	if fala_txt != "":
		return [fala_txt, "", fala_fofoca]
	if temp_t > 0.0:
		return [temp_txt, temp_acao, false]
	return [dica_txt, dica_acao, false]


var _legendas: Array = []  # [texto, segundos restantes], a mais nova no fim


func _legenda_som(nome: String) -> void:
	if not Acess.legendas or not Tema.LEGENDAS.has(nome):
		return
	var txt: String = Tema.LEGENDAS[nome]
	_legendas = _legendas.filter(func(l): return l[0] != txt)  # o mesmo som não empilha
	_legendas.append([txt, Acess.DURACAO_LEGENDA])
	if _legendas.size() > 4:
		_legendas.pop_front()


## Legendas dos sons: embaixo à esquerda, caixinha escura, somem sozinhas.
func _desenhar_legendas() -> void:
	var y := 500.0 if boi_fala != "" and t < _boi_ate else 690.0  # sobe quando o balão do Boi está embaixo
	for i in range(_legendas.size() - 1, -1, -1):
		var l: Array = _legendas[i]
		l[1] -= get_process_delta_time()
		var a := clampf(l[1] / 0.4, 0.0, 1.0)
		var tam := int(26 * Acess.escala())
		var w := fonte.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		Icones.caixa(tela, Rect2(24, y - tam - 8, w + 28, tam + 18), Color(0.05, 0.05, 0.08, 0.85 * a), Color(1, 0.85, 0.4, a), 10, 2.0)
		tela.draw_string(fonte, Vector2(38, y - 2), l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(1, 0.97, 0.88, a))
		y -= tam + 26.0
	_legendas = _legendas.filter(func(l): return l[1] > 0.0)


func _desenhar() -> void:
	var cam := get_viewport().get_camera_3d()
	for l in get_tree().get_nodes_in_group("aviso_botao"):  # "entrar" das portas: botão desenhado, não letra
		if l.is_visible_in_tree() and cam != null and not cam.is_position_behind(l.global_position):
			var p := cam.unproject_position(l.global_position)
			var w := fonte.get_string_size("entrar", HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
			Icones.botao(tela, fonte, Icones.alvos("cima", Controles.tipo)[0], p + Vector2(-w / 2.0 - 10.0, 0), 18.0,
				Controles.tipo, 1.0, 0.0, Vector2(0, -1))
	_desenhar_legendas()
	var tipo := Controles.tipo
	# corações
	for i in 3:
		_coracao(Vector2(40 + i * 44, 34), 1.15, i < main.vidas)
	# estrelinhas
	var treme := Vector2(sin(t * 60.0) * 4.0 * _treme_estrela, 0)
	var cor_n := Tema.VERMELHO if _treme_estrela > 0.0 else Tema.CONTORNO
	estrela(tela, CONTADOR + treme, 13.0 * (1.0 + 0.4 * _pulso_estrela), 0.0, 1.0)
	tela.draw_string(fonte, CONTADOR + treme + Vector2(20, 9), "x %d" % main.estrelas, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, cor_n)
	for v in _voando:
		estrela(tela, v[0], 13.0, v[2] * v[3], 1.0 - v[3] / 1.2)
	medalha(tela, CONTADOR_TINTA, 13.0 * (1.0 + 0.5 * _pulso_tinta))
	tela.draw_string(fonte, CONTADOR_TINTA + Vector2(20, 9), "x %d" % main.medalhas, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Tema.TINTA)
	_barra_fita()
	if main.mola > 0.0:  # pé-de-vento: ícone e o tempo que falta
		var p := CONTADOR_TINTA + Vector2(0, 72)
		var zig := PackedVector2Array()
		for i in 7:
			zig.append(p + Vector2(-8.0 if i % 2 == 0 else 8.0, 10.0 - i * 3.4))
		tela.draw_polyline(zig, Tema.VERMELHO, 3.0, true)
		var resta: float = main.mola / main.MOLA_DURACAO
		var barra := Rect2(p + Vector2(20, -6), Vector2(90, 12))
		var pisca: bool = main.mola < 3.0 and fmod(t, 0.4) < 0.2
		tela.draw_rect(Rect2(barra.position, Vector2(barra.size.x * resta, barra.size.y)), Tema.VERMELHO.lightened(0.4 if pisca else 0.0))
		tela.draw_rect(barra, Tema.CONTORNO, false, 2.0)
	if _cartaz > 0.0:
		_desenhar_cartaz(clampf(minf(_cartaz / 0.6, (CARTAZ - _cartaz) / 0.4), 0.0, 1.0))
	# fala/dica temporária: Doodle na margem + balão; dica de área: placa no caderno
	var c := _conteudo()
	var placa := fala_txt == "" and temp_t <= 0.0 and dica_ancora != Vector3.INF
	if _mostrando != "":
		if placa:
			var centro_placa: Vector2 = main.camera.unproject_position(dica_ancora)
			_forma(centro_placa, Vector2(440, 0), dica_forma, dica_cor, c[0], c[1], tipo)
		else:
			_forma(Vector2(360, 215), Vector2(420, 0), "balao", Tema.TINTA, c[0], c[1], tipo)
	if iris < 1.0:  # roda que fecha: anel preto enorme em volta de um buraco no Chapéu
		var cc: Vector2 = main.camera.unproject_position(main.borracha.global_position + Vector3(0, 0.6, 0))
		var r := 1500.0 * iris
		tela.draw_arc(cc, r + 1500.0, 0.0, TAU, 96, Color(0.07, 0.05, 0.08), 3000.0, true)
		if r > 4.0:
			tela.draw_arc(cc, r, 0.0, TAU, 96, Tema.VERMELHO, 8.0, true)
	if boi_fala != "" and t < _boi_ate:
		var r := Rect2(190, 530, 900, 165)
		Icones.caixa(tela, r, Color(1, 0.98, 0.93, 0.97), Color(0.55, 0.08, 0.1), 20, 5.0)
		Icones.caixa(tela, Rect2(r.position + Vector2(24, -22), Vector2(90, 44)), Color(0.55, 0.08, 0.1), Color(0.55, 0.08, 0.1), 12, 2.0)
		tela.draw_string(fonte, r.position + Vector2(40, 11), "BOI", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1, 0.95, 0.85))
		tela.draw_multiline_string(fonte, r.position + Vector2(30, 68), boi_fala, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 60, int(34 * minf(Acess.escala(), 1.25)), 3, Tema.CONTORNO)
	if cortina > 0.0:
		tela.draw_rect(Rect2(0, 0, 1280, 720), Color(0.05, 0.03, 0.02, cortina))
		if viagem != "":
			Cordel.titulo(tela, viagem, Vector2(640, 420), 54, Color(Cordel.CLARO, cortina), Color(0, 0, 0, cortina))
	# texto grande
	if centro != "" and rotulo == "":  # durante o zoom num bicho, só o nome dele
		# faixa de papel no alto, pra não tampar o Chapéu nem os bichos
		Cordel.papel(tela, Rect2(330, 14, 620, 150 if centro_sub != "" else 104))
		Cordel.titulo(tela, centro, Vector2(640, 92), 60, Cordel.ENCARNADO, Color(0, 0, 0, 0), 1.0, 570.0)
		if centro_sub != "":
			tela.draw_string(fonte, Vector2(330, 136), centro_sub, HORIZONTAL_ALIGNMENT_CENTER, 620, int(28 * Acess.escala()), Cordel.TINTA)
	if rotulo != "":
		_desenhar_rotulo()
	if morte > 0.0:  # por cima de tudo, no preto da roda fechada
		tela.draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, 0.75 * morte))
		var titulo := Tema.TEXTOS.morte_titulo
		var w := fonte_cordel.get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 130).x
		var p := Vector2(640 - w / 2.0, 360)
		tela.draw_string_outline(fonte_cordel, p, titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 130, 18, Color(0.1, 0.05, 0.02, morte))
		tela.draw_string(fonte_cordel, p, titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 130, Color(0.98, 0.78, 0.15, morte))
		var sub := Tema.TEXTOS.morte
		var ws := fonte_cordel.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x
		tela.draw_string(fonte_cordel, Vector2(640 - ws / 2.0, 440), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color(1, 0.96, 0.88, morte))


## Estrelinha amarela de 5 pontas com contorno.
func _desenhar_rotulo() -> void:
	var p: Vector2 = main.camera.unproject_position(rotulo_pos)
	var ts := int(24 * Acess.escala())
	var w := clampf(maxf(Cordel.titulo_fonte.get_string_size(rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x,
		fonte.get_string_size(rotulo_sub, HORIZONTAL_ALIGNMENT_LEFT, -1, ts).x) + 70.0, 300.0, 1200.0)
	var h := 120.0 if rotulo_sub != "" else 80.0
	var r := Rect2(clampf(p.x - w / 2.0, 10.0, 1270.0 - w), clampf(p.y - h - 40.0, 10.0, 600.0), w, h)
	if rotulo_lado:
		r.position = Vector2(minf(p.x + 70.0, 1270.0 - w), clampf(p.y - h / 2.0, 10.0, 600.0))
	Cordel.papel(tela, r)
	Cordel.titulo(tela, rotulo, Vector2(r.get_center().x, r.position.y + 60), 48, Cordel.ENCARNADO, Color(0, 0, 0, 0), 1.0, w - 40.0)
	if rotulo_sub != "":
		tela.draw_string(fonte, Vector2(r.position.x, r.position.y + 100), rotulo_sub, HORIZONTAL_ALIGNMENT_CENTER, w, ts, Cordel.TINTA)
	var pulo := absf(sin(Time.get_ticks_msec() / 160.0)) * 6.0  # setinha quicando
	if rotulo_lado:
		var ay := r.get_center().y
		tela.draw_colored_polygon(PackedVector2Array([Vector2(r.position.x - 6 - pulo, ay - 16), Vector2(r.position.x - 6 - pulo, ay + 16),
			Vector2(r.position.x - 32 - pulo, ay)]), Cordel.ENCARNADO)
		return
	var ax := clampf(p.x, r.position.x + 30, r.end.x - 30)
	tela.draw_colored_polygon(PackedVector2Array([Vector2(ax - 16, r.end.y + 6 + pulo), Vector2(ax + 16, r.end.y + 6 + pulo),
		Vector2(ax, r.end.y + 30 + pulo)]), Cordel.ENCARNADO)


func _desenhar_cartaz(a: float) -> void:
	var r := Rect2(340, 28 - 30.0 * (1.0 - a), 600, 150)
	Icones.caixa(tela, r, Color(1, 1, 1, 0.96 * a), Color(Tema.TINTA, a), 18, 4.0)
	estrela_tinta(tela, r.position + Vector2(78, 64), 42.0, t, a)
	var x := r.position.x + 150.0
	tela.draw_string(fonte, Vector2(x, r.position.y + 46), Tema.TEXTOS.cartaz_tinta, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(Tema.TINTA, a))
	tela.draw_multiline_string(fonte, Vector2(x, r.position.y + 80), Tema.TEXTOS.cartaz_tinta_1 + " " + Tema.TEXTOS.cartaz_tinta_2,
		HORIZONTAL_ALIGNMENT_LEFT, 430, 19, 3, Color(Tema.CONTORNO, a))


## Carretel de fitas (xilogravura, arte/2d/carretel.svg), balançando de leve.
static func estrela_tinta(ci: CanvasItem, c: Vector2, r: float, t: float, a: float) -> void:
	_icone(ci, "carretel", c, r * 1.15, sin(t * 2.0) * 0.12, a)


## Espelhinho do chapéu de Guerreiro (arte/2d/espelhinho.svg).
## Medalha dourada com fitinha vermelha (moeda rara dos quebra-cabeças).
static func medalha(ci: CanvasItem, c: Vector2, r: float) -> void:
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.6, -r * 1.9), c + Vector2(r * 0.6, -r * 1.9), c + Vector2(0, -r * 0.6)]), Tema.VERMELHO)
	ci.draw_circle(c, r, Color(0.96, 0.76, 0.1))
	ci.draw_arc(c, r, 0.0, TAU, 24, Tema.CONTORNO, 2.5, true)
	ci.draw_arc(c, r * 0.6, 0.0, TAU, 20, Color(0.69, 0.48, 0.04), 2.0, true)


static func estrela(ci: CanvasItem, c: Vector2, r: float, giro: float, a: float) -> void:
	_icone(ci, "espelhinho", c, r * 1.1, giro, a)


static func _icone(ci: CanvasItem, arquivo: String, c: Vector2, r: float, giro: float, a: float) -> void:
	var tex: Texture2D = load("res://arte/2d/%s.svg" % arquivo)
	var tam := tex.get_size() * (2.0 * r / tex.get_size().y)
	ci.draw_set_transform(c, giro)
	ci.draw_texture_rect(tex, Rect2(-tam / 2.0, tam), false, Color(1, 1, 1, a))
	ci.draw_set_transform(Vector2.ZERO)


## Fita do chapéu: listras coloridas até onde tem, marca branca até onde cabe e cinza o que os
## carretéis ainda vão liberar. Pisca vermelho quando está acabando.
func _barra_fita() -> void:
	var c: Caneta = main.caneta
	var r := BARRA_FITA
	_icone(tela, "novelo", r.position + Vector2(-22, r.size.y / 2.0), 13.0, sin(t * 2.0) * 0.1, 1.0)
	var tem := clampf(c.tinta / Caneta.TINTA_TETO, 0.0, 1.0) * r.size.x
	var cabe := clampf(c._max_visto / Caneta.TINTA_TETO, 0.0, 1.0) * r.size.x
	tela.draw_rect(Rect2(r.position + Vector2(cabe, 0), Vector2(r.size.x - cabe, r.size.y)), Color(0.55, 0.55, 0.58))
	tela.draw_rect(Rect2(r.position, Vector2(cabe, r.size.y)), Color(1, 1, 1, 0.85))
	var x := 0.0
	var i := 0
	while x < tem:  # listras de fita
		var w := minf(10.0, tem - x)
		tela.draw_rect(Rect2(r.position + Vector2(x, 0), Vector2(w, r.size.y)), Tema.FITAS[i % Tema.FITAS.size()])
		x += 10.0
		i += 1
	var pouca: bool = c.tinta < c.tinta_max * 0.15 and fmod(t, 0.5) < 0.25
	tela.draw_rect(r, Tema.VERMELHO if pouca else Tema.CONTORNO, false, 3.0 if pouca else 2.0)
	tela.draw_line(r.position + Vector2(cabe, -3), r.position + Vector2(cabe, r.size.y + 3), Tema.CONTORNO, 2.0)


func _coracao(c: Vector2, s: float, cheio: bool) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		var x := 16.0 * pow(sin(a), 3)
		var y := -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))
		pts.append(c + Vector2(x, y) * s)
	if cheio:
		tela.draw_colored_polygon(pts, Tema.VERMELHO)
	pts.append(pts[0])
	tela.draw_polyline(pts, Tema.CONTORNO, 2.0, true)


## Contorno de cada forma de rabisco (raio relativo em função do ângulo).
func _raio(forma: String, a: float) -> float:
	match forma:
		"nuvem":
			return 1.0 + 0.09 * absf(sin(a * 6.0))
		"estrela":
			return 1.0 + 0.1 * cos(a * 9.0)
		"flor":
			return 1.0 + 0.07 * absf(cos(a * 4.0))
		"onda":
			return 1.0 + 0.05 * sin(a * 14.0)
	return 1.0


## Rabisco colorido que "se desenha" na hora: contorno, depois texto e o controle.
## A altura sai do texto: o bloco (texto + seta + botão) fica no meio, onde a forma é larga.
func _forma(c: Vector2, tam: Vector2, forma: String, cor: Color, txt: String, acao: String, tipo: int) -> void:
	var larg_txt := tam.x * 0.66
	var tam_l := int(22 * Acess.escala())
	var h_txt := fonte.get_multiline_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, larg_txt, tam_l).y
	var h_bloco := h_txt + (100.0 if acao != "" else 0.0)  # seta (~60 acima do botão) + botão
	tam.y = maxf(110.0, h_bloco / 0.72)
	var pts := PackedVector2Array()
	var n := 72
	for i in n:
		var a := TAU * i / n
		var r := _raio(forma, a) + sin(a * 3.0 + t * 2.0) * 0.012  # tremidinho de mão
		pts.append(c + Vector2(cos(a) * tam.x / 2.0, sin(a) * tam.y / 2.0) * r)
	if forma == "balao" and guia_tela != Vector2.INF:  # rabicho apontando pra Pastorinha que está falando, lá no chão
		var dir := guia_tela - c
		var i := int(round(fposmod(dir.angle(), TAU) / TAU * n)) % n
		pts.insert(i, c + dir * 0.88)
	tela.draw_colored_polygon(pts, Color(1, 1, 1, 0.93 * _revela))
	var feita := PackedVector2Array()
	var ate := int(pts.size() * _revela)
	for i in ate + 1:
		feita.append(pts[i % pts.size()])
	if feita.size() >= 2:
		tela.draw_polyline(feita, cor, 4.0, true)
		# segunda passada torta, como caneta de verdade
		var torta := PackedVector2Array()
		for p in feita:
			torta.append(p + Vector2(1.5, -1.5))
		tela.draw_polyline(torta, Color(cor, 0.4), 2.0, true)
	var a := clampf((_revela - 0.35) / 0.4, 0.0, 1.0)
	var topo := c.y - h_bloco / 2.0
	tela.draw_multiline_string(fonte, Vector2(c.x - larg_txt / 2.0, topo + fonte.get_ascent(tam_l)), txt,
		HORIZONTAL_ALIGNMENT_CENTER, larg_txt, tam_l, -1, Color(Tema.CONTORNO, a))
	if acao != "":
		Icones.dica(tela, fonte, acao, Vector2(c.x, topo + h_txt + 68.0), tipo, t, a)


func pausar(p: bool) -> void:
	get_tree().paused = p
	config.visible = false
	if p:
		menu.abrir()
	else:
		menu.visible = false
		despausou_em = Engine.get_process_frames()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if p else Input.MOUSE_MODE_VISIBLE


func _estilo_painel() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Cordel.PAPEL
	sb.border_color = Tema.TINTA
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(24)
	return sb


func _painel(p: PanelContainer) -> VBoxContainer:
	p.visible = false
	p.add_theme_stylebox_override("panel", _estilo_painel())
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	return v


func _botao(v: Container, texto: String, acao: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.add_theme_font_size_override("font_size", 26)
	var foco := StyleBoxFlat.new()  # escolhido: encarnado com letra clara (antes ficava branco no branco)
	foco.bg_color = Cordel.ENCARNADO
	foco.set_content_margin_all(8)
	for estado in ["focus", "hover", "pressed"]:
		b.add_theme_stylebox_override(estado, foco)
	for cor in ["font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(cor, Cordel.CLARO)
	b.pressed.connect(acao)
	v.add_child(b)
	return b


func _rotulo(v: Container, texto: String, tam: int) -> void:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", Tema.CONTORNO)
	v.add_child(l)


func _criar_menu() -> void:
	Acess.carregar()
	menu.visible = false
	menu.titulo = "PAUSA"
	menu.largura = 600
	menu.itens = [
		{"texto": "Continuar", "tipo": "acao", "acao": func(): pausar(false)},
		{"texto": "Configurações", "tipo": "acao", "acao": func():
			menu.visible = false
			config.abrir()},
		{"texto": "Voltar ao checkpoint", "tipo": "acao", "acao": func():
			pausar(false)
			main.voltar_checkpoint()},
		{"texto": "Voltar pra capa", "tipo": "acao", "acao": func():
			pausar(false)
			get_tree().change_scene_to_file("res://titulo.tscn")},
		{"texto": "Sair do jogo", "tipo": "acao", "acao": func(): get_tree().quit()},
	]
	menu.voltou.connect(func(): pausar(false))
	add_child(menu)
	config.visible = false
	config.titulo = "CONFIGURAÇÕES"
	config.largura = 820
	var voltar := func():
		config.visible = false
		menu.abrir(1)
	config.itens = Config.itens(voltar)
	config.extra = Config.referencia_brilho
	config.voltou.connect(voltar)
	add_child(config)


func _criar_popup() -> void:
	var v := _painel(popup)
	_rotulo(v, Tema.TEXTOS.generico, 26)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 24)
	v.add_child(h)
	_botao(h, "Xbox", func(): _escolher(Controles.Tipo.XBOX))
	_botao(h, "PlayStation", func(): _escolher(Controles.Tipo.PS))


func _on_generico() -> void:
	popup.visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	popup.get_child(0).get_child(1).get_child(0).grab_focus.call_deferred()


func _escolher(tipo: int) -> void:
	Controles.escolher_generico(tipo)
	popup.visible = false
	if not menu.visible:
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

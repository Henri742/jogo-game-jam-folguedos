class_name Loja
extends CanvasLayer
## Dentro da casinha: lojinha de roupas (espelhinhos), banca de cordel (espelhinhos, mais barato) e o
## carretel de fita (1 medalha cada: só se ganha medalha nos quebra-cabeças escondidos).
## As casinhas do mapa (main.CASAS) são só a porta: ↑ na porta abre isto. Comprado fica pra sempre.
## ↑/↓ troca a banca, ←/→ escolhe, Espaço compra / veste / lê, ↓ na última banca ou X sai.

const ROUPAS := [  # [nome, preço, cores (copa, faixa); [] = a de sempre]
	["Guerreiro", 0, []],
	["Pastoril Azul", 5, [Color(0.11, 0.44, 0.85), Color(0.96, 0.96, 0.92)]],
	["Encarnado", 10, [Color(0.85, 0.1, 0.2), Color(0.96, 0.96, 0.92)]],
	["Reisado", 15, [Color(0.11, 0.6, 0.3), Color(0.97, 0.78, 0.12)]],
	["Ouro", 25, [Color(0.98, 0.76, 0.2), Color(0.85, 0.45, 0.12)]],
]
## [título, autor, preço, capa (arte/2d), texto (cordeis/*.txt; "" = ainda não chegou na banca)]
const CORDEIS := [
	["A Chegada de Lampião no Inferno", "José Pacheco", 4, "capa_lampiao_inferno", "lampiao_inferno"],
	["O Grande Debate de Lampião com São Pedro", "José Pacheco", 6, "capa_lampiao_sao_pedro", "debate_lampiao_sao_pedro"],
	["A Intriga do Cachorro com o Gato", "José Pacheco", 6, "capa_cachorro_gato", "intriga_cachorro_gato"],
	["Lampião e a Velha Feiticeira", "José Pacheco", 8, "capa_velha_feiticeira", "lampiao_velha_feiticeira"],
]
## Cada cordel lido dá um poder pra sempre (mesma ordem de CORDEIS); quem aplica é main.poder(i).
const PODERES := [
	["Brasa de Lampião", "o bastão pega fogo: alcança mais longe e bate dobrado"],
	["Chave de São Pedro", "pulo no ar sempre, sem precisar de pé-de-vento"],
	["Pulo do Gato", "o pulo fica bem mais alto"],
	["Mandinga", "a fita do chapéu gasta a metade"],
]
const CARRETEIS := 5  # quantos carretéis a banca tem (um por medalha escondida)
const BANCAS := ["ROUPAS", "CORDÉIS", "CARRETEL"]
const LINHAS_POR_PAGINA := 16  # cabem 2 sextilhas/septilhas; décima vai sozinha

var main
var aberta := false
var compradas := {0: true}
var vestida := 0
var cordeis := {}  # índice -> true
var carreteis := 0
var banca := 0
var item := 0
var lendo := -1  # cordel aberto no leitor
var pagina := 0
var _estrofes: PackedStringArray = []
var _fala := ""
var _t := 0.0
var _tela := Control.new()
var _capas: Array[Texture2D] = []
@onready var fonte: Font = ThemeDB.fallback_font


func _ready() -> void:
	layer = 50
	_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.draw.connect(_desenhar)
	_tela.visible = false
	add_child(_tela)
	for c in CORDEIS:
		var tex: Texture2D = load("res://arte/2d/%s.svg" % c[3])
		_capas.append(tex)
		var guarda := TextureRect.new()  # Godot 4.7: textura só usada em draw_* sai branca; um nó com ela resolve
		guarda.texture = tex
		guarda.modulate.a = 0.0
		guarda.size = Vector2(1, 1)
		_tela.add_child(guarda)


func abrir() -> void:
	aberta = true
	_tela.visible = true
	banca = 0
	item = vestida
	lendo = -1
	_fala = Tema.TEXTOS.loja_ola
	main.borracha.controlavel = false
	main.borracha.velocity = Vector3.ZERO
	main.hud.visible = false
	Musica.sfx("checkpoint", 0.0)


func fechar() -> void:
	aberta = false
	_tela.visible = false
	main.borracha.controlavel = true
	main.hud.visible = true
	Musica.sfx("clique", 0.0)


func _qtd() -> int:
	return [ROUPAS.size(), CORDEIS.size(), 1][banca]


func _process(delta: float) -> void:
	if not aberta:
		return
	_t += delta
	_tela.queue_redraw()
	var esq := Input.is_action_just_pressed("esquerda")
	var dir := Input.is_action_just_pressed("direita")
	var ok := Input.is_action_just_pressed("pular") or Input.is_action_just_pressed("ui_accept")
	var sair := Input.is_action_just_pressed("atacar") or Input.is_action_just_pressed("ui_cancel")
	if lendo >= 0:  # leitor: ←/→ vira a página, X fecha o folheto
		var paginas := _por_pagina().size() + 1  # +1: a capa
		if dir or ok:
			pagina = mini(pagina + 1, paginas - 1)
			Musica.sfx("clique", 0.1)
		elif esq:
			pagina = maxi(pagina - 1, 0)
			Musica.sfx("clique", 0.1)
		elif sair:
			lendo = -1
		return
	if sair:
		fechar()
		return
	if Input.is_action_just_pressed("cima"):
		banca = (banca + BANCAS.size() - 1) % BANCAS.size()
		item = 0
	elif Input.is_action_just_pressed("baixo"):
		banca = (banca + 1) % BANCAS.size()
		item = 0
	elif esq:
		item = (item + _qtd() - 1) % _qtd()
	elif dir:
		item = (item + 1) % _qtd()
	elif ok:
		match banca:
			0: comprar(item)
			1: comprar_cordel(item)
			2: comprar_carretel()


## Compra (se der) e veste a roupa i. Devolve se vestiu.
func comprar(i: int) -> bool:
	if not compradas.has(i):
		var preco: int = ROUPAS[i][1]
		if main.estrelas < preco:
			Musica.sfx("clique", 0.0)
			_fala = Tema.TEXTOS.loja_pobre
			return false
		main.gastar_estrelas(preco)
		compradas[i] = true
		_fala = Tema.TEXTOS.loja_obrigado
	vestida = i
	Personagens.pintar(main.borracha.m, ROUPAS[i][2])
	main.borracha.m.rosto.expressar("feliz", 1.0)
	Musica.sfx("checkpoint", 0.0)
	return true


## Compra o cordel i (se ainda não tem) e abre pra ler. Devolve se abriu.
func comprar_cordel(i: int) -> bool:
	var c: Array = CORDEIS[i]
	if c[4] == "":
		_fala = Tema.TEXTOS.cordel_falta
		Musica.sfx("clique", 0.0)
		return false
	if not cordeis.has(i):
		if main.estrelas < c[2]:
			_fala = Tema.TEXTOS.loja_pobre
			Musica.sfx("clique", 0.0)
			return false
		main.gastar_estrelas(c[2])
		cordeis[i] = true
		Musica.sfx("checkpoint", 0.0)
		_fala = Tema.TEXTOS.cordel_poder % PODERES[i][0]
	var f := FileAccess.open("res://cordeis/%s.txt" % c[4], FileAccess.READ)
	_estrofes = f.get_as_text().replace("\r", "").strip_edges().split("\n\n") if f else PackedStringArray()
	lendo = i
	pagina = 0
	return true


## Troca 1 medalha por 1 carretel: cabe mais fita no chapéu. Devolve se comprou.
func comprar_carretel() -> bool:
	if carreteis >= CARRETEIS:
		_fala = Tema.TEXTOS.carretel_acabou
		return false
	if main.medalhas < 1:
		_fala = Tema.TEXTOS.carretel_sem_medalha
		Musica.sfx("clique", 0.0)
		return false
	main.medalhas -= 1
	carreteis += 1
	main.caneta.aumentar_capacidade(main.capacidade())
	Musica.sfx("refil", 0.0)
	_fala = Tema.TEXTOS.carretel_comprou
	main.hud.dica_temporaria("dica_mais_tinta", "", 4.0)
	return true


# ---------------------------------------------------------------- desenho

func _desenhar() -> void:
	var t := _tela
	t.draw_rect(Rect2(0, 0, 1280, 720), Color(0.55, 0.32, 0.18))  # parede de taipa
	for i in 9:  # tábuas
		t.draw_line(Vector2(0, 80 * i + 20), Vector2(1280, 80 * i + 20), Color(0.45, 0.25, 0.13), 4.0)
	t.draw_rect(Rect2(0, 600, 1280, 120), Color(0.3, 0.18, 0.1))
	_bandeirinhas(t)
	if lendo >= 0:
		_leitor(t)
		return
	Icones.texto(t, fonte, Tema.TEXTOS.casa_nome, Vector2(640, 92), 44, Tema.CONTORNO)
	for b in BANCAS.size():  # abas das bancas
		var r := Rect2(300 + b * 240, 130, 200, 46)
		t.draw_rect(r, Color(0.98, 0.93, 0.8) if b == banca else Color(0.7, 0.6, 0.45))
		t.draw_rect(r, Tema.CONTORNO, false, 3.0)
		t.draw_string(fonte, r.position + Vector2(0, 32), BANCAS[b], HORIZONTAL_ALIGNMENT_CENTER, 200, 24, Tema.CONTORNO)
	var n := _qtd()
	var larg := 200.0
	var x0 := 640.0 - n * (larg + 20.0) / 2.0
	for i in n:
		var r := Rect2(x0 + i * (larg + 20.0), 210, larg, 280)
		t.draw_rect(r, Color(0.98, 0.95, 0.86))
		t.draw_rect(r, Tema.VERMELHO if i == item else Tema.CONTORNO, false, 8.0 if i == item else 3.0)
		match banca:
			0: _carta_roupa(t, r, i)
			1: _carta_cordel(t, r, i)
			2: _carta_carretel(t, r)
	# o que está escolhido e a fala da Mestra (dona da casinha)
	t.draw_string(fonte, Vector2(0, 540), _descricao(), HORIZONTAL_ALIGNMENT_CENTER, 1280, 26, Color(1, 0.97, 0.88))
	t.draw_string(fonte, Vector2(0, 585), "“" + _fala + "”", HORIZONTAL_ALIGNMENT_CENTER, 1280, 24, Color(1, 0.85, 0.5))
	_moedas(t, Vector2(40, 650))
	t.draw_string(fonte, Vector2(0, 700), Tema.TEXTOS.casa_controles, HORIZONTAL_ALIGNMENT_CENTER, 1280, 20, Color(1, 0.97, 0.88, 0.8))


func _bandeirinhas(t: Control) -> void:
	var cores := [Tema.VERMELHO, Color(0.97, 0.78, 0.12), Tema.AZUL, Color(0.11, 0.6, 0.3)]
	for i in 32:
		var x := i * 40.0 + 20.0
		var y := 18.0 + sin(i * 0.4) * 6.0 + sin(_t * 2.0 + i) * 2.0
		t.draw_colored_polygon(PackedVector2Array([Vector2(x - 15, y), Vector2(x + 15, y), Vector2(x, y + 30)]), cores[i % 4])


func _carta_roupa(t: Control, r: Rect2, i: int) -> void:
	var cores: Array = ROUPAS[i][2] if ROUPAS[i][2] != [] else [Personagens.COR_COPA, Personagens.COR_FAIXA]
	var c := r.get_center() + Vector2(0, -40)
	var copa := PackedVector2Array([c + Vector2(-60, 40), c + Vector2(-45, -50), c + Vector2(0, -75), c + Vector2(45, -50), c + Vector2(60, 40)])
	t.draw_colored_polygon(copa, cores[0])
	t.draw_rect(Rect2(c + Vector2(-70, 20), Vector2(140, 34)), cores[1])
	t.draw_polyline(copa + PackedVector2Array([copa[0]]), Tema.CONTORNO, 4.0)
	t.draw_rect(Rect2(c + Vector2(-70, 20), Vector2(140, 34)), Tema.CONTORNO, false, 4.0)
	t.draw_string(fonte, Vector2(r.position.x, r.end.y - 62), ROUPAS[i][0], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, Tema.CONTORNO)
	var preco := "vestindo" if i == vestida else ("já é sua" if compradas.has(i) else "%d espelhinhos" % ROUPAS[i][1])
	t.draw_string(fonte, Vector2(r.position.x, r.end.y - 26), preco, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 20, Tema.TINTA)


func _carta_cordel(t: Control, r: Rect2, i: int) -> void:
	var c: Array = CORDEIS[i]
	var capa := Rect2(r.position + Vector2(14, 14), Vector2(r.size.x - 28, 190))
	_capa(t, capa, i, 12)
	t.draw_string(fonte, Vector2(r.position.x, r.end.y - 58), PODERES[i][0], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 19, Tema.VERMELHO)
	var preco := "já é seu" if cordeis.has(i) else ("em breve" if c[4] == "" else "%d espelhinhos" % c[2])
	t.draw_string(fonte, Vector2(r.position.x, r.end.y - 30), preco, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 20, Tema.TINTA)


## Capa de folheto: papel, título em cima, xilogravura no meio, autor embaixo.
func _capa(t: Control, r: Rect2, i: int, tam: int) -> void:
	var c: Array = CORDEIS[i]
	t.draw_rect(r, Color(0.95, 0.9, 0.78))
	var h_titulo := r.size.y * 0.33
	t.draw_multiline_string(fonte, r.position + Vector2(6, tam + 4), (c[0] as String).to_upper(), HORIZONTAL_ALIGNMENT_CENTER,
		r.size.x - 12, tam, 3, Tema.CONTORNO)
	var img := Rect2(r.position + Vector2(r.size.x * 0.08, h_titulo), Vector2(r.size.x * 0.84, r.size.y * 0.52))
	t.draw_texture_rect(_capas[i], img, false)
	t.draw_rect(img, Tema.CONTORNO, false, 2.0)
	t.draw_string(fonte, Vector2(r.position.x, r.end.y - 6), c[1], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, tam, Tema.CONTORNO)
	t.draw_rect(r, Tema.CONTORNO, false, 3.0)


func _carta_carretel(t: Control, r: Rect2) -> void:
	var c := r.get_center() + Vector2(0, -40)
	t.draw_rect(Rect2(c + Vector2(-50, -70), Vector2(100, 16)), Color(0.66, 0.45, 0.24))
	t.draw_rect(Rect2(c + Vector2(-50, 54), Vector2(100, 16)), Color(0.66, 0.45, 0.24))
	for k in 6:
		t.draw_rect(Rect2(c + Vector2(-38 + k * 12.7, -54), Vector2(12.7, 108)), Tema.FITAS[k % Tema.FITAS.size()])
	t.draw_rect(Rect2(c + Vector2(-50, -70), Vector2(100, 140)), Tema.CONTORNO, false, 4.0)
	var resta := CARRETEIS - carreteis
	t.draw_string(fonte, Vector2(r.position.x, r.end.y - 62), "%d na banca" % resta, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, Tema.CONTORNO)
	t.draw_string(fonte, Vector2(r.position.x, r.end.y - 26), "1 medalha", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 20, Tema.TINTA)


func _descricao() -> String:
	match banca:
		0: return ROUPAS[item][0]
		1: return "PODER: %s — %s" % [PODERES[item][0], PODERES[item][1]]
	return Tema.TEXTOS.carretel_desc


func _moedas(t: Control, p: Vector2) -> void:
	Hud.estrela(t, p, 14.0, 0.0, 1.0)
	t.draw_string(fonte, p + Vector2(22, 9), "x %d" % main.estrelas, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 0.97, 0.88))
	Hud.medalha(t, p + Vector2(120, 0), 14.0)
	t.draw_string(fonte, p + Vector2(142, 9), "x %d" % main.medalhas, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 0.97, 0.88))


## Folheto aberto: página 0 é a capa; depois, duas estrofes por página.
func _leitor(t: Control) -> void:
	var folha := Rect2(290, 50, 700, 620)
	t.draw_rect(folha.grow(6), Tema.CONTORNO)
	t.draw_rect(folha, Color(0.97, 0.94, 0.84))
	var grupos := _por_pagina()
	var paginas := grupos.size() + 1
	if pagina == 0:
		_capa(t, Rect2(390, 80, 500, 540), lendo, 30)
	else:
		var y := 110.0
		for e: int in grupos[mini(pagina - 1, grupos.size() - 1)]:
			if e >= _estrofes.size():
				break
			for linha in _estrofes[e].split("\n"):
				t.draw_string(fonte, Vector2(380, y), linha, HORIZONTAL_ALIGNMENT_LEFT, 560, 24, Tema.CONTORNO)
				y += 32.0
			y += 30.0
	t.draw_string(fonte, Vector2(290, 655), "%d / %d" % [pagina + 1, paginas], HORIZONTAL_ALIGNMENT_CENTER, 700, 20, Tema.GRAFITE)
	t.draw_string(fonte, Vector2(0, 705), Tema.TEXTOS.cordel_controles, HORIZONTAL_ALIGNMENT_CENTER, 1280, 20, Color(1, 0.97, 0.88, 0.85))


## Estrofes de cada página do folheto: junta enquanto couber em LINHAS_POR_PAGINA.
func _por_pagina() -> Array:
	var grupos: Array = []
	var linhas := 0
	for i in _estrofes.size():
		var n := _estrofes[i].split("\n").size() + 1
		if grupos.is_empty() or linhas + n > LINHAS_POR_PAGINA:
			grupos.append([])
			linhas = 0
		grupos[-1].append(i)
		linhas += n
	return grupos

class_name Loja
extends CanvasLayer
## Dentro da casinha: lojinha de roupas (espelhinhos), banca de cordel (espelhinhos, mais barato) e o
## carretel de fita (1 medalha cada: só se ganha medalha nos quebra-cabeças escondidos).
## As casinhas do mapa (main.CASAS) são só a porta: ↑ na porta abre isto. Comprado fica pra sempre.
## Dentro: o salão com as três prateleiras (←/→ escolhe, confirmar chega perto); perto da prateleira abre o
## painel de compra (←/→ escolhe, confirmar compra / veste / lê, voltar volta pro salão).

const ROUPAS := [  # [nome, preço, cores (copa, faixa); [] = a de sempre]
	["Guerreiro", 0, []],
	["Pastoril Azul", 5, [Color(0.11, 0.44, 0.85), Color(0.96, 0.96, 0.92)]],
	["Encarnado", 10, [Color(0.85, 0.1, 0.2), Color(0.96, 0.96, 0.92)]],
	["Reisado", 15, [Color(0.11, 0.6, 0.3), Color(0.97, 0.78, 0.12)]],
	["Ouro", 25, [Color(0.98, 0.76, 0.2), Color(0.85, 0.45, 0.12)]],
]
## [título, autor, preço, capa (arte/2d), texto (cordeis/*.txt; "" = ainda não chegou na banca)]
const CORDEIS := [
	["A Chegada de Lampião no Inferno", "José Pacheco", 12, "capa_lampiao_inferno", "lampiao_inferno"],
	["O Grande Debate de Lampião com São Pedro", "José Pacheco", 16, "capa_lampiao_sao_pedro", "debate_lampiao_sao_pedro"],
	["A Intriga do Cachorro com o Gato", "José Pacheco", 20, "capa_cachorro_gato", "intriga_cachorro_gato"],
	["Lampião e a Velha Feiticeira", "José Pacheco", 26, "capa_velha_feiticeira", "lampiao_velha_feiticeira"],
]
## Cada cordel lido dá um poder pra sempre (mesma ordem de CORDEIS); quem aplica é main.poder(i).
const PODERES := [
	["Brasa de Lampião", "o bastão pega fogo e alcança mais longe"],
	["Chave de São Pedro", "segurando o pulo, o chapéu cai devagarinho"],
	["Pulo do Gato", "o pulo fica um pouco mais alto"],
	["Mandinga", "a fita do chapéu rende mais"],
]
const CARRETEIS := 5  # quantos carretéis a banca tem (um por medalha escondida)
const BANCAS := ["ROUPAS", "CORDÉIS", "CARRETEL"]
const LINHAS_POR_PAGINA := 16  # cabem 2 sextilhas/septilhas; décima vai sozinha

var main
var aberta := false
var compradas := {0: true}
var vestida := 0
static var vestida_no_fim := 0  # a cena final veste o Chapéu com a roupa que ele estava usando
var cordeis := {}  # índice -> true
var carreteis := 0
var banca := 0
var na_banca := false  # false = olhando o salão; true = painel de compra da prateleira
var item := 0
var lendo := -1  # cordel aberto no leitor
var pagina := 0
var _estrofes: PackedStringArray = []
var _fala := ""
var _tut: Array[String] = []  # 1ª visita: falas da Mestra explicando a loja, uma por confirmação
var _t := 0.0
var _tela := Control.new()
var _capas: Array[Texture2D] = []
var _espelho := SubViewport.new()  # o Chapéu de verdade, vestindo a roupa escolhida
var _manequim: Dictionary
var _vitrine := TextureRect.new()
@onready var fonte: Font = ThemeDB.fallback_font


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS  # a loja pausa o mundo lá fora e continua viva
	_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.draw.connect(_desenhar)
	_tela.visible = false
	add_child(_tela)
	for c in CORDEIS:
		var tex: Texture2D = load("res://arte/capas/%s.jpg" % c[3])  # capas de xilogravura (imagens do grupo)
		_capas.append(tex)
		var guarda := TextureRect.new()  # Godot 4.7: textura só usada em draw_* sai branca; um nó com ela resolve
		guarda.texture = tex
		guarda.modulate.a = 0.0
		guarda.size = Vector2(1, 1)
		_tela.add_child(guarda)
	for n in ["chapeu_aba", "chapeu_a", "chapeu_b", "chapeu_linhas", "carretel"]:  # o mesmo desenho do jogo
		var guarda := TextureRect.new()
		guarda.texture = load("res://arte/2d/%s.svg" % n)
		guarda.modulate.a = 0.0
		guarda.size = Vector2(1, 1)
		_tela.add_child(guarda)
	_espelho.size = Vector2i(340, 300)
	_espelho.transparent_bg = true
	_espelho.own_world_3d = true
	_espelho.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_espelho)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.0
	cam.position = Vector3(0, 0.45, 5)
	_espelho.add_child(cam)
	_manequim = Personagens.chapeu()
	_manequim.rosto.padrao = "feliz"
	_manequim.rosto.expressar("feliz")
	_espelho.add_child(_manequim.raiz)
	_vitrine.texture = _espelho.get_texture()
	_vitrine.position = Vector2(100, 240)
	_vitrine.size = Vector2(340, 300)
	_vitrine.visible = false
	_tela.add_child(_vitrine)


func abrir() -> void:
	aberta = true
	_tela.visible = true
	banca = 0
	na_banca = false
	item = vestida
	lendo = -1
	_fala = Tema.TEXTOS.loja_ola
	if not main._loja_vista:  # primeira vez: tutorial antes de comprar
		main._loja_vista = true
		_tut.clear()
		for k in 5:
			_tut.append(Tema.TEXTOS["loja_tut_%d" % (k + 1)])
		_fala = _tut[0]
	main.chapeu.controlavel = false
	main.chapeu.velocity = Vector3.ZERO
	main.hud.visible = false
	get_tree().paused = true  # lá fora para tudo: bicho nenhum morde o Chapéu enquanto ele compra
	Musica.sfx("checkpoint", 0.0)


func fechar() -> void:
	aberta = false
	_tela.visible = false
	get_tree().paused = false
	main.chapeu.controlavel = true
	main.hud.visible = true
	Hud.despausou_em = Engine.get_process_frames()
	Musica.sfx("clique", 0.0)


func _qtd() -> int:
	return [ROUPAS.size(), CORDEIS.size(), 1][banca]


func _process(delta: float) -> void:
	if not aberta:
		return
	_t += delta
	_tela.queue_redraw()
	var h := Controles.passo_eixo("loja", Input.get_axis("esquerda", "direita"))  # um passo por empurrada
	var esq := h < 0
	var dir := h > 0
	var ok := Input.is_action_just_pressed("pular") or Input.is_action_just_pressed("ui_accept")
	var sair := Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("empurrar")
	if not _tut.is_empty():  # tutorial: confirmar (ou voltar) passa pra próxima fala; a banca acompanha a explicação
		if ok or sair:
			_tut.pop_front()
			_fala = Tema.TEXTOS.loja_ola if _tut.is_empty() else _tut[0]
			Musica.sfx("clique", 0.05)
		banca = int(_t / 1.2) % BANCAS.size() if _tut.size() == 4 else banca  # mostrando as bancas uma por uma
		return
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
	_vitrine.visible = na_banca and banca == 0
	if _vitrine.visible:
		Personagens.pintar(_manequim, ROUPAS[item][2])
		_manequim.raiz.rotation.y = sin(_t * 1.5) * 0.5
	if not na_banca:  # salão: escolhe a prateleira
		if sair:
			fechar()
		elif esq or dir:
			banca = posmod(banca + (1 if dir else -1), BANCAS.size())
			Musica.sfx("clique", 0.05)
		elif ok:
			na_banca = true
			item = vestida if banca == 0 else 0
			Musica.sfx("clique", 0.0)
		return
	if sair:
		na_banca = false
		_vitrine.visible = false
		return
	if esq:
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
	Personagens.pintar(main.chapeu.m, ROUPAS[i][2])
	main.chapeu.m.rosto.expressar("feliz", 1.0)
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
	t.draw_rect(Rect2(0, 0, 1280, 720), Color(0.86, 0.68, 0.48))  # parede de taipa
	for k in 26:
		var y := 70.0 + k * 21.0
		t.draw_line(Vector2(fmod(k * 173.0, 1100.0), y), Vector2(fmod(k * 173.0, 1100.0) + 140, y), Color(0.72, 0.54, 0.36), 3.0)
	t.draw_rect(Rect2(0, 590, 1280, 130), Color(0.5, 0.32, 0.18))  # chão
	t.draw_line(Vector2(0, 590), Vector2(1280, 590), Cordel.TINTA, 5.0)
	_bandeirinhas(t)
	if lendo >= 0:
		_leitor(t)
		return
	Cordel.papel(t, Rect2(370, 44, 540, 90))
	Cordel.titulo(t, Tema.TEXTOS.casa_nome, Vector2(640, 106), 42, Cordel.ENCARNADO)
	for b in BANCAS.size():
		_prateleira(t, b)
	var dica: Array
	if na_banca:
		t.draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, 0.5))
		_painel(t)
		dica = [["esq_dir", "escolher"], ["confirmar", ["comprar / vestir", "comprar / ler", "comprar"][banca]], ["voltar", "voltar pro salão"]]
	else:
		dica = [["esq_dir", "escolher a prateleira"], ["confirmar", "chegar perto"], ["voltar", "sair"]]
	t.draw_rect(Rect2(0, 600, 1280, 120), Color(0, 0, 0, 0.35))
	t.draw_string(fonte, Vector2(0, 638), "“" + _fala + "”", HORIZONTAL_ALIGNMENT_CENTER, 1280, int(24 * Acess.escala()), Color(1, 0.88, 0.55))
	_moedas(t, Vector2(40, 672))
	if not _tut.is_empty():
		dica = [["confirmar", "continuar"]]
	t.draw_rect(Rect2(0, 688, 1280, 32), Cordel.PAPEL)  # faixa de papel: botão do controle aparece bem
	Icones.rodape(t, fonte, dica, 711, Controles.tipo, Cordel.TINTA, int(18 * Acess.escala()))


## Prateleira b no salão: cabideiro de chapéus, cordão de cordéis ou estante de carretéis.
func _prateleira(t: Control, b: int) -> void:
	var cx := 240.0 + b * 400.0
	var r := Rect2(cx - 160, 190, 320, 395)
	var escolhida := b == banca and not na_banca
	if escolhida:
		t.draw_rect(r.grow(10), Color(1, 0.85, 0.2, 0.55 + 0.25 * sin(_t * 5.0)))
	t.draw_rect(r, Color(0.62, 0.42, 0.24))
	t.draw_rect(r, Cordel.TINTA, false, 5.0)
	Cordel.titulo(t, BANCAS[b], Vector2(cx, 178), 34, Cordel.TINTA, Cordel.PAPEL)
	match b:
		0:  # cabideiro: chapéus de cada roupa
			t.draw_line(Vector2(r.position.x + 20, 250), Vector2(r.end.x - 20, 250), Color(0.3, 0.18, 0.08), 8.0)
			for i in ROUPAS.size():
				var c := Vector2(r.position.x + 45 + (i % 3) * 115, 300 + (i / 3) * 150)
				_chapeuzinho(t, c, 0.55, ROUPAS[i][2])
		1:  # cordão com os folhetos pendurados (como na feira)
			for fio in [235.0, 415.0]:
				t.draw_line(Vector2(r.position.x + 10, fio), Vector2(r.end.x - 10, fio + 6), Color(0.15, 0.1, 0.05), 3.0)
			for i in CORDEIS.size():
				var p := Vector2(r.position.x + 30 + (i % 2) * 145, 240 + (i / 2) * 180)
				_capa(t, Rect2(p, Vector2(115, 150)), i, 9)
				t.draw_rect(Rect2(p + Vector2(50, -10), Vector2(14, 20)), Color(0.85, 0.75, 0.5))  # pregador
		2:  # estante de carretéis
			for k in 3:
				t.draw_rect(Rect2(r.position.x + 10, 330 + k * 110, r.size.x - 20, 12), Color(0.35, 0.2, 0.1))
			for i in CARRETEIS - carreteis:
				_carretel(t, Vector2(r.position.x + 70 + (i % 3) * 90, 290 + (i / 3) * 110), 0.45)
	if escolhida:
		var y := r.end.y + 4 + sin(_t * 6.0) * 5
		t.draw_colored_polygon(PackedVector2Array([Vector2(cx - 20, y + 30), Vector2(cx + 20, y + 30), Vector2(cx, y)]), Cordel.ENCARNADO)


func _painel(t: Control) -> void:
	var r := Rect2(60, 150, 1160, 440)
	Cordel.papel(t, r)
	Cordel.titulo(t, BANCAS[banca], Vector2(640, 215), 48, Cordel.ENCARNADO)
	var n := _qtd()
	var area := Rect2(460, 240, 720, 300) if banca == 0 else Rect2(100, 240, 1080, 300)
	var larg := minf(200.0, (area.size.x - (n - 1) * 14.0) / n)
	var x0 := area.get_center().x - (n * larg + (n - 1) * 14.0) / 2.0
	for i in n:
		var c := Rect2(x0 + i * (larg + 14.0), area.position.y, larg, 260)
		t.draw_rect(c, Color(0.98, 0.95, 0.86))
		t.draw_rect(c, Cordel.ENCARNADO if i == item else Cordel.TINTA, false, 8.0 if i == item else 3.0)
		match banca:
			0: _carta_roupa(t, c, i)
			1: _carta_cordel(t, c, i)
			2: _carta_carretel(t, c)
	t.draw_string(fonte, Vector2(r.position.x, r.end.y - 40), _descricao(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(24 * Acess.escala()), Cordel.TINTA)
	if banca == 0:  # espelho: o Chapéu vestindo a roupa escolhida
		t.draw_rect(Rect2(100, 240, 340, 300), Color(0.75, 0.88, 0.95))
		t.draw_rect(Rect2(100, 240, 340, 300), Cordel.TINTA, false, 6.0)
		t.draw_string(fonte, Vector2(100, 232), "espelho", HORIZONTAL_ALIGNMENT_CENTER, 340, 20, Cordel.TINTA)


func _chapeuzinho(t: Control, c: Vector2, e: float, cores_roupa: Array) -> void:
	# o chapéu de verdade (mesmos desenhos do Chapéu no jogo), pintado com as cores da roupa
	var cores: Array = cores_roupa if cores_roupa != [] else [Personagens.COR_COPA, Personagens.COR_FAIXA]
	var tam := Vector2(200, 230) * e * 0.75
	var r := Rect2(c - tam / 2.0, tam)
	for p in [["chapeu_aba", Color.WHITE], ["chapeu_a", cores[0]], ["chapeu_b", cores[1]], ["chapeu_linhas", Color.WHITE]]:
		t.draw_texture_rect(load("res://arte/2d/%s.svg" % p[0]), r, false, p[1])


func _carretel(t: Control, c: Vector2, e: float) -> void:
	Hud._icone(t, "carretel", c, 75.0 * e, sin(_t * 2.0 + c.x) * 0.06, 1.0)  # o mesmo carretel do jogo, balançando


func _bandeirinhas(t: Control) -> void:
	var cores := [Tema.VERMELHO, Color(0.97, 0.78, 0.12), Tema.AZUL, Color(0.11, 0.6, 0.3)]
	for i in 32:
		var x := i * 40.0 + 20.0
		var y := 18.0 + sin(i * 0.4) * 6.0 + sin(_t * 2.0 + i) * 2.0
		t.draw_colored_polygon(PackedVector2Array([Vector2(x - 15, y), Vector2(x + 15, y), Vector2(x, y + 30)]), cores[i % 4])


func _carta_roupa(t: Control, r: Rect2, i: int) -> void:
	_chapeuzinho(t, r.get_center() + Vector2(0, -40), r.size.x / 200.0, ROUPAS[i][2])
	t.draw_string(fonte, Vector2(r.position.x, r.end.y - 62), ROUPAS[i][0], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, Tema.CONTORNO)
	var preco := "vestindo" if i == vestida else ("já é sua" if compradas.has(i) else "%d espelhinhos" % ROUPAS[i][1])
	t.draw_string(fonte, Vector2(r.position.x, r.end.y - 26), preco, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 17, Tema.TINTA)


func _carta_cordel(t: Control, r: Rect2, i: int) -> void:
	var c: Array = CORDEIS[i]
	var capa := Rect2(r.position + Vector2(14, 12), Vector2(r.size.x - 28, 168))
	_capa(t, capa, i, 12)
	t.draw_string(fonte, Vector2(r.position.x, r.end.y - 58), PODERES[i][0], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 19, Tema.VERMELHO)
	var preco := "já é seu" if cordeis.has(i) else ("em breve" if c[4] == "" else "%d espelhinhos" % c[2])
	t.draw_string(fonte, Vector2(r.position.x, r.end.y - 30), preco, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 20, Tema.TINTA)


## Capa de folheto: papel, título em cima, xilogravura no meio, autor embaixo.
func _capa(t: Control, r: Rect2, i: int, _tam: int) -> void:
	# a capa já traz título e autor: desenha inteira, sem esticar (3:4), centrada no espaço
	var tex: Texture2D = _capas[i]
	var k := minf(r.size.x / tex.get_width(), r.size.y / tex.get_height())
	var tam := tex.get_size() * k
	var img := Rect2(r.get_center() - tam / 2.0, tam)
	t.draw_rect(img.grow(3), Tema.CONTORNO)
	t.draw_texture_rect(tex, img, false)


func _carta_carretel(t: Control, r: Rect2) -> void:
	_carretel(t, r.get_center() + Vector2(0, -40), 1.0)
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
	t.draw_rect(Rect2(0, 688, 1280, 32), Cordel.PAPEL)
	Icones.rodape(t, fonte, [["esq_dir", "virar a página"], ["voltar", "fechar o folheto"]], 711, Controles.tipo, Cordel.TINTA, 18)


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

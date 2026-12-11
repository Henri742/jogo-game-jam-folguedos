extends Node
## Abertura: vídeo 3D renderizado no Blender (arte/gerar_abertura_festa.py → arte/abertura.ogv).
## Arraial de São João: o Boi dança com o Chapéu, um foguete estoura, o Boi se espanta e foge derrubando a barraca;
## a Mestra manda o Chapéu atrás dele → main.tscn.
## Legendas (Tema.TEXTOS) e sons (Musica.sfx) entram nos segundos de arte/abertura_tempos.json,
## que o mesmo script do Blender gera junto com o vídeo.

const VIDEO := "res://arte/abertura.ogv"
const TEMPOS := "res://arte/abertura_tempos.json"
const VARIACAO := {"traco": 0.3, "pulo": 0.08, "pouso": 0.08, "poof": 0.08}  # os outros sons tocam sem variar

var video := VideoStreamPlayer.new()
var legenda := Label.new()
var quem := Label.new()  # nome de quem fala, em cima da legenda
var voz := AudioStreamPlayer.new()  # narração gravada (opcional): res://audio/voz/<chave>.ogg
var veu := ColorRect.new()
var pular := Label.new()
var _legendas: Array = []  # [segundo, chave em Tema.TEXTOS, duração]
var _sons: Array = []      # [segundo, nome], em ordem
var _leg_atual := -1
var _pulando := false
var _args := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=")
		_args[p[0]] = p[1] if p.size() > 1 else ""
	# atalhos de teste continuam indo direto pro jogo
	if not _args.has("abertura") and (_args.has("x") or _args.has("pular-intro") or _args.has("captura")):
		get_tree().change_scene_to_file.call_deferred("res://main.tscn")
		return
	video.stream = load(VIDEO)
	var deixas = JSON.parse_string(FileAccess.get_file_as_string(TEMPOS))
	if video.stream == null or not deixas is Dictionary:
		push_warning("Abertura: falta arte/abertura.ogv ou arte/abertura_tempos.json; indo direto pro jogo")
		get_tree().change_scene_to_file.call_deferred("res://main.tscn")
		return
	_legendas = deixas.legendas
	_sons = deixas.sons
	_tela()
	video.finished.connect(_ir_pro_jogo.bind(0.05))  # o vídeo já termina no branco
	video.play()
	Musica.tocar(Musica.Estado.INTRO)
	if _args.has("captura"):
		_capturar(_args.captura, float(_args.get("espera", "2")))


func _process(_delta: float) -> void:
	if _pulando or not video.is_playing():
		return
	if Input.is_action_just_pressed("pular") or Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("pausa"):
		_ir_pro_jogo(0.4)
		return
	var t := video.stream_position
	# música abaixa enquanto alguém fala; a voz segue o volume de efeitos
	var base := linear_to_db(maxf(Musica.vol_musica, 0.0001)) - 14.0
	Musica.musica.volume_db = lerpf(Musica.musica.volume_db, base - (9.0 if voz.playing else 0.0), 0.15)
	voz.volume_db = linear_to_db(maxf(Musica.vol_efeitos, 0.0001)) + 2.0
	while not _sons.is_empty() and _sons[0][0] <= t:
		var nome: String = _sons.pop_front()[1]
		Musica.sfx(nome, 0.06 if nome.begins_with("fala_") else VARIACAO.get(nome, 0.0))
	var atual := -1
	for i in _legendas.size():
		if t >= _legendas[i][0] and t < _legendas[i][0] + _legendas[i][2]:
			atual = i
	if atual == -1 and voz.playing:  # a voz gravada ainda não acabou: a legenda espera
		atual = _leg_atual
	if atual != _leg_atual:
		_leg_atual = atual
		if atual >= 0:
			var chave: String = _legendas[atual][1]
			legenda.text = Tema.TEXTOS[chave]
			var nome: String = Tema.QUEM_FALA.get(chave, "")
			quem.text = nome
			quem.add_theme_color_override("font_color", Tema.COR_FALA.get(nome, Color.WHITE))
			var arquivo := "res://audio/voz/%s.ogg" % chave
			if ResourceLoader.exists(arquivo):
				voz.stream = load(arquivo)
				voz.play()
			legenda.modulate.a = 0.0
			create_tween().tween_property(legenda, "modulate:a", 1.0, 0.3)
		else:
			create_tween().tween_property(legenda, "modulate:a", 0.0, 0.25)


func _ir_pro_jogo(fade: float) -> void:
	if _pulando:
		return
	_pulando = true
	legenda.visible = false
	voz.stop()
	Musica.definir_volumes(Musica.vol_musica, Musica.vol_efeitos)  # desfaz o abaixar da música
	veu.color = Color(1, 1, 1, veu.color.a)
	var tw := create_tween()
	tw.tween_property(veu, "color:a", 1.0, fade)
	tw.tween_callback(func(): get_tree().change_scene_to_file("res://main.tscn"))


## Vídeo 1280x592 entre as faixas pretas de cinema, legenda por cima e o véu branco da saída.
func _tela() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	var fundo := ColorRect.new()
	fundo.color = Color.BLACK
	fundo.size = Vector2(1280, 720)
	cl.add_child(fundo)
	video.position = Vector2(0, 64)
	video.size = Vector2(1280, 592)
	video.expand = true
	cl.add_child(video)
	legenda.position = Vector2(140, 590)
	legenda.size = Vector2(1000, 60)
	legenda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	legenda.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	legenda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	legenda.add_theme_font_size_override("font_size", 30)
	legenda.add_theme_color_override("font_color", Color(1, 0.97, 0.88))
	legenda.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.1))
	legenda.add_theme_constant_override("outline_size", 10)
	legenda.modulate.a = 0.0
	cl.add_child(legenda)
	quem.position = Vector2(-1000, -34)  # filho da legenda: aparece e some junto
	quem.size = Vector2(3000, 30)
	quem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quem.add_theme_font_size_override("font_size", 22)
	quem.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.1))
	quem.add_theme_constant_override("outline_size", 8)
	legenda.add_child(quem)
	add_child(voz)
	pular.text = "%s ▸" % Tema.TEXTOS.pular_intro
	pular.position = Vector2(1150, 672)
	pular.add_theme_font_size_override("font_size", 20)
	pular.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	cl.add_child(pular)
	veu.size = Vector2(1280, 720)
	veu.color = Color(1, 1, 1, 0)
	veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(veu)


func _capturar(caminho: String, espera: float) -> void:
	await get_tree().create_timer(espera).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(caminho)
	get_tree().quit()

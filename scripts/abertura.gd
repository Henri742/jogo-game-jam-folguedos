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
var boca := Control.new()  # boca da Mestra mexendo enquanto ela fala (por cima do vídeo)
## Rosto da Mestra no vídeo, medido pelas bochechas a 8 quadros/s: (segundo, x, y da boca, distância entre bochechas)
const BOCA_TRILHA: Array[Vector4] = [Vector4(20.875, 297.5, 239.1, 71.4), Vector4(21.0, 339.5, 235.7, 69.4), Vector4(21.125, 319.7, 225.9, 64.6), Vector4(21.25, 309.3, 225.1, 66.7), Vector4(21.375, 301.5, 235.5, 71.1), Vector4(21.5, 290.0, 258.6, 72.4), Vector4(21.625, 278.8, 240.8, 69.4), Vector4(21.75, 270.1, 226.5, 67.8), Vector4(21.875, 263.6, 225.6, 61.6), Vector4(22.0, 273.0, 230.8, 69.4), Vector4(22.125, 285.0, 253.6, 69.9), Vector4(22.25, 296.2, 246.6, 70.8), Vector4(22.375, 302.8, 227.1, 69.8), Vector4(22.625, 301.5, 227.4, 69.7), Vector4(22.75, 293.2, 247.3, 72.0), Vector4(22.875, 281.5, 252.0, 70.2), Vector4(23.0, 269.4, 230.3, 68.3), Vector4(23.125, 258.0, 226.3, 60.0), Vector4(23.25, 263.8, 225.9, 68.5), Vector4(23.375, 273.4, 242.3, 70.7), Vector4(23.5, 283.1, 257.6, 73.7), Vector4(23.625, 292.4, 234.5, 70.7), Vector4(23.75, 299.2, 225.2, 66.3), Vector4(23.875, 296.6, 225.1, 67.4), Vector4(24.0, 286.6, 237.0, 70.5), Vector4(24.125, 274.0, 260.6, 73.6), Vector4(24.25, 260.6, 239.5, 70.7), Vector4(24.375, 249.4, 226.5, 67.4), Vector4(24.5, 242.2, 225.8, 63.8), Vector4(24.625, 249.4, 232.7, 70.1), Vector4(24.75, 257.9, 255.4, 72.3), Vector4(24.875, 267.7, 245.8, 72.5), Vector4(25.0, 271.8, 227.1, 70.3), Vector4(25.125, 276.0, 225.0, 61.0), Vector4(25.25, 264.5, 228.9, 71.0), Vector4(25.375, 252.8, 250.0, 71.5), Vector4(25.5, 236.9, 251.3, 72.6), Vector4(25.625, 221.7, 230.1, 70.7), Vector4(25.75, 208.8, 225.5, 65.5), Vector4(25.875, 204.5, 226.9, 70.2), Vector4(26.0, 192.4, 245.6, 71.8), Vector4(26.125, 173.6, 262.6, 68.7), Vector4(26.25, 137.4, 236.5, 73.6)]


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
	boca.queue_redraw()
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


func _desenhar_boca() -> void:
	var t := video.stream_position
	if _leg_atual < 0 or _legendas[_leg_atual][1] != "abertura_5" or not voz.playing:
		return
	if t < BOCA_TRILHA[0].x or t > BOCA_TRILHA[-1].x:
		return  # fora do trecho em que ela está em cena
	var k := 0
	while k < BOCA_TRILHA.size() - 2 and BOCA_TRILHA[k + 1].x < t:
		k += 1
	var a := BOCA_TRILHA[k]
	var b := BOCA_TRILHA[k + 1]
	var u := clampf((t - a.x) / maxf(b.x - a.x, 0.001), 0.0, 1.0)
	var p := Vector2(lerpf(a.y, b.y, u), lerpf(a.z, b.z, u))
	var d := lerpf(a.w, b.w, u)
	var abre := 0.35 + 0.65 * absf(sin(Time.get_ticks_msec() / 1000.0 * 9.0))  # abre e fecha falando
	var pontos := PackedVector2Array()
	for i in 16:
		var ang := TAU * i / 16.0
		pontos.append(p + Vector2(cos(ang) * d * 0.13, sin(ang) * d * 0.085 * abre))
	boca.draw_colored_polygon(pontos, Color(0.35, 0.08, 0.1))
	pontos.append(pontos[0])
	boca.draw_polyline(pontos, Color(0.08, 0.04, 0.04), 2.0)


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
	cl.add_child(boca)
	boca.position = video.position
	boca.draw.connect(_desenhar_boca)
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

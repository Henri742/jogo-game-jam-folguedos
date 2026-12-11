extends Node3D
## Tela de título: "O Fuá do Boi". O Chapéu e o Boi dançam no ritmo da zabumba na frente dos dois mundos
## (Lagoa de um lado, Sertão do outro). Menu de cordel: continuar, novo jogo, carregar, configurações.
## Antes de um jogo novo aparece a tela de acessibilidade.

const BPM := 112.0
const FUNDO := """
shader_type spatial;
render_mode unshaded;
uniform vec4 ceu_a : source_color;
uniform vec4 ceu_b : source_color;
uniform vec4 baixo_a : source_color;
uniform vec4 baixo_b : source_color;
float acaso(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	float lado = smoothstep(0.49, 0.51, UV.x + 0.03 * sin(UV.y * 18.0));  // Lagoa | Sertão
	float baixo = step(0.62, UV.y);
	vec3 c = mix(mix(ceu_a.rgb, ceu_b.rgb, lado), mix(baixo_a.rgb, baixo_b.rgb, lado), baixo);
	float fy = UV.y * 60.0;
	float risco = step(abs(fract(fy) - 0.5), 0.06) * step(0.6, acaso(vec2(floor(UV.x * 14.0 + acaso(vec2(floor(fy))) * 5.0), floor(fy))));
	c *= 1.0 - risco * 0.18;
	c = mix(c, vec3(0.07), step(abs(UV.y - 0.62), 0.004));
	ALBEDO = c;
}
"""

var t := 0.0
var chapeu: Dictionary
var boi: Dictionary
var titulo := Label.new()
var principal := MenuCordel.new()
var espacos := MenuCordel.new()
var config := MenuCordel.new()
var _novo := false  # espaços: escolhendo onde começar um jogo novo (senão, carregando)
var veu := ColorRect.new()
var musica := AudioStreamPlayer.new()
var _saindo := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:  # atalhos de teste vão direto pro jogo
		if a.begins_with("--x") or a.begins_with("--captura") and not args.has("--titulo") or a == "--pular-intro":
			get_tree().change_scene_to_file.call_deferred("res://main.tscn")
			return
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 8.5
	cam.position = Vector3(0, 3.0, 20)
	add_child(cam)
	var fundo := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(18.5, 8.6)
	fundo.mesh = q
	fundo.position = Vector3(0, 3.0, -2)
	var sh := Shader.new()
	sh.code = FUNDO
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("ceu_a", Tema.MUNDOS[0][2])
	m.set_shader_parameter("ceu_b", Tema.MUNDOS[1][2])
	m.set_shader_parameter("baixo_a", Tema.MUNDOS[0][3])
	m.set_shader_parameter("baixo_b", Tema.MUNDOS[1][3])
	fundo.material_override = m
	add_child(fundo)
	var chao := MeshInstance3D.new()  # chão preto de xilogravura
	var qc := QuadMesh.new()
	qc.size = Vector2(19, 1.4)
	chao.mesh = qc
	chao.material_override = Modelos.mat_linha(Color(0.16, 0.14, 0.13))
	chao.position = Vector3(0, -0.6, -1)
	add_child(chao)
	# cenário: coqueiro e jangada na Lagoa; pedra e sol no Sertão; bandeirolas por cima de tudo
	for c in [["coqueiro", 0.018, Vector2(75, 248), Vector3(-7.2, 0.1, -1.5)], ["jangada", 0.012, Vector2(80, 144), Vector3(-4.6, 0.7, -1.8)],
			["pedra", 0.022, Vector2(100, 198), Vector3(6.6, 0.1, -1.5)], ["sol", 0.014, Vector2(75, 75), Vector3(6.4, 5.6, -1.6)],
			["bandeirolas", 0.03, Vector2(150, 0), Vector3(-4.5, 7.3, -1.2)], ["bandeirolas", 0.03, Vector2(150, 0), Vector3(4.5, 7.3, -1.2)]]:
		var s := Personagens.desenho(c[0], c[1], c[2], 0.0)
		s.position += c[3]
		add_child(s)
		if c[0] == "bandeirolas":
			Personagens.postes_bandeirola(self, s, c[1], 0.1)
	chapeu = Personagens.borracha()
	chapeu.raiz.scale = Vector3.ONE * 1.7
	chapeu.raiz.position = Vector3(-3.5, 0.1, 0)
	add_child(chapeu.raiz)
	boi = Personagens.apontador()
	boi.raiz.scale = Vector3.ONE * 2.0
	boi.raiz.position = Vector3(2.6, 0.1, 0)
	var vira := Node3D.new()  # o Boi olha pro Chapéu
	vira.scale.x = -1.0
	vira.add_child(boi.raiz)
	add_child(vira)
	vira.position.x = 0.0
	boi.raiz.position.x = -3.7
	chapeu.rosto.padrao = "feliz"
	chapeu.rosto.expressar("feliz")
	boi.rosto.padrao = "risada"
	boi.rosto.expressar("risada")
	# textos
	var tela := CanvasLayer.new()
	add_child(tela)
	titulo.text = "O FUÁ DO BOI"
	titulo.add_theme_font_override("font", fonte_titulo())
	titulo.add_theme_font_size_override("font_size", 118)
	titulo.add_theme_color_override("font_color", Cordel.TINTA)  # tinta preta de xilogravura
	titulo.add_theme_color_override("font_outline_color", Cordel.PAPEL)
	titulo.add_theme_constant_override("outline_size", 34)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.set_anchors_preset(Control.PRESET_TOP_WIDE)
	titulo.position.y = 70
	titulo.pivot_offset = Vector2(640, 70)
	tela.add_child(titulo)
	var sub := Label.new()
	sub.text = "um dia de folguedo alagoano"
	sub.add_theme_font_size_override("font_size", 34)
	sub.add_theme_color_override("font_color", Color(0.07, 0.07, 0.07))
	sub.add_theme_color_override("font_outline_color", Color(1, 0.97, 0.88))
	sub.add_theme_constant_override("outline_size", 14)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.set_anchors_preset(Control.PRESET_TOP_WIDE)
	sub.position.y = 222
	tela.add_child(sub)
	_menus(tela)
	veu.color = Color(0, 0, 0, 0)
	veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela.add_child(veu)
	var s: AudioStreamWAV = load("res://audio/musica_titulo.wav")
	if s:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(round(s.get_length() * s.mix_rate))
		musica.stream = s
		musica.volume_db = linear_to_db(maxf(Musica.vol_musica, 0.0001)) - 4.0
		add_child(musica)
		musica.play()
	if args.has("--config"):  # print da tela de acessibilidade
		_abrir_config(true)
		config.sel = 3
	if args.has("--titulo"):  # print da tela: --titulo --captura=C:/x.png
		for a in args:
			if a.begins_with("--captura="):
				await get_tree().create_timer(1.2).timeout
				if args.has("--capa"):  # capa de apresentação: só a cena e o título, sem menu
					principal.visible = false
					chapeu.raiz.visible = false  # a capa põe os personagens grandes por cima
					boi.raiz.visible = false
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(a.trim_prefix("--captura="))
				get_tree().quit()


func _process(delta: float) -> void:
	t += delta
	if not _saindo:  # segue o volume de música do jogo (antes ficava fixo em -4 dB)
		musica.volume_db = linear_to_db(maxf(Musica.vol_musica, 0.0001)) - 4.0
	var batida := t * BPM / 60.0
	var pulo := absf(sin(batida * PI))  # um pulinho por batida
	chapeu.raiz.position.y = 0.1 + pulo * 0.6  # o boneco inteiro pula (braço e perna vão junto)
	chapeu.raiz.rotation.z = sin(batida * PI * 0.5) * 0.08
	chapeu.corpo.scale = Vector3(1.0 + (1.0 - pulo) * 0.08, 1.0 - (1.0 - pulo) * 0.08, 1.0)  # amassa ao pousar
	for i in chapeu.pernas.size():
		chapeu.pernas[i].rotation.z = sin(batida * PI + i * PI) * 0.4
	boi.raiz.rotation.z = sin(batida * PI) * 0.06  # o Boi balança inteiro e bate a pata
	for i in boi.pernas.size():
		boi.pernas[i].rotation.z = maxf(0.0, sin(batida * PI + i * PI)) * 0.5
	titulo.scale = Vector2.ONE * (1.0 + 0.03 * pulo)


func fonte_titulo() -> Font:
	return Cordel.titulo_fonte


func _menus(tela: CanvasLayer) -> void:
	Acess.carregar()
	for m in [principal, espacos, config]:
		m.escurecer = false
		m.visible = false
		tela.add_child(m)
	principal.titulo = "MENU"
	principal.largura = 440
	principal.centro_y = 480
	principal.itens = [
		{"texto": "Continuar", "tipo": "acao", "ativo": func(): return Save.ultimo() >= 0, "acao": func():
			Save.slot = Save.ultimo()
			Save.carregar_ao_entrar = true
			_comecar("res://main.tscn")},
		{"texto": "Novo jogo", "tipo": "acao", "acao": func(): _abrir_espacos(true)},
		{"texto": "Carregar jogo", "tipo": "acao", "ativo": func(): return Save.ultimo() >= 0, "acao": func(): _abrir_espacos(false)},
		{"texto": "Configurações", "tipo": "acao", "acao": func(): _abrir_config(false)},
		{"texto": "Sair", "tipo": "acao", "acao": func(): get_tree().quit()},
	]
	principal.abrir()
	espacos.largura = 760
	espacos.centro_y = 470
	espacos.voltou.connect(func():
		espacos.visible = false
		principal.abrir(1 if _novo else 2))
	config.largura = 820
	config.escurecer = true
	config.extra = Config.referencia_brilho
	config.voltou.connect(func(): _fechar_config())


func _abrir_espacos(novo: bool) -> void:
	_novo = novo
	principal.visible = false
	espacos.titulo = "NOVO JOGO" if novo else "CARREGAR"
	espacos.subtitulo = "Escolha onde guardar (o que tiver lá some)." if novo else "Escolha o jogo salvo."
	espacos.itens = []
	for s in Save.ESPACOS:
		espacos.itens.append({"texto": Save.resumo(s), "tipo": "acao", "ativo": func(): return novo or Save.existe(s),
			"acao": func(): _escolher_espaco(s)})
	espacos.itens.append({"texto": "Voltar", "tipo": "acao", "acao": func(): espacos.voltou.emit()})
	espacos.abrir()


func _escolher_espaco(s: int) -> void:
	Save.slot = s
	espacos.visible = false
	if _novo:
		Save.carregar_ao_entrar = false
		_abrir_config(true)  # jogo novo: acessibilidade antes de começar
	else:
		Save.carregar_ao_entrar = true
		_comecar("res://main.tscn")


func _abrir_config(antes_de_jogar: bool) -> void:
	principal.visible = false
	config.titulo = "ACESSIBILIDADE" if antes_de_jogar else "CONFIGURAÇÕES"
	config.subtitulo = "Ajuste do seu jeito. Dá pra mudar depois no menu de pausa." if antes_de_jogar else ""
	config.set_meta("antes", antes_de_jogar)
	config.itens = Config.itens(_fechar_config, "Começar o jogo!" if antes_de_jogar else "Voltar", not antes_de_jogar)
	config.abrir(config.itens.size() - 1 if antes_de_jogar else 0)


func _fechar_config() -> void:
	config.visible = false
	if config.get_meta("antes", false):
		_comecar("res://abertura.tscn")  # vídeo 3D da festa, pulável
	else:
		principal.abrir(3)


func _comecar(cena: String) -> void:
	if _saindo:
		return
	_saindo = true
	Musica.sfx("checkpoint", 0.0)
	var tw := create_tween()
	tw.tween_property(veu, "color:a", 1.0, 0.6)
	tw.parallel().tween_property(musica, "volume_db", -40.0, 0.6)
	tw.tween_callback(func(): get_tree().change_scene_to_file(cena))

extends Node3D
## Tela de título: "O Fuá do Boi". O Chapéu e o Boi dançam no ritmo da zabumba na frente dos dois mundos
## (Lagoa de um lado, Sertão do outro). Qualquer botão começa o jogo.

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
var aperte := Label.new()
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
	chapeu = Personagens.borracha()
	chapeu.raiz.scale = Vector3.ONE * 1.7
	chapeu.raiz.position = Vector3(-2.4, 0.1, 0)
	add_child(chapeu.raiz)
	boi = Personagens.apontador()
	boi.raiz.scale = Vector3.ONE * 2.0
	boi.raiz.position = Vector3(2.6, 0.1, 0)
	var vira := Node3D.new()  # o Boi olha pro Chapéu
	vira.scale.x = -1.0
	vira.add_child(boi.raiz)
	add_child(vira)
	vira.position.x = 0.0
	boi.raiz.position.x = -2.6
	chapeu.rosto.padrao = "feliz"
	chapeu.rosto.expressar("feliz")
	boi.rosto.padrao = "risada"
	boi.rosto.expressar("risada")
	# textos
	var tela := CanvasLayer.new()
	add_child(tela)
	titulo.text = "O FUÁ DO BOI"
	titulo.add_theme_font_size_override("font_size", 118)
	titulo.add_theme_color_override("font_color", Tema.VERMELHO)
	titulo.add_theme_color_override("font_outline_color", Color(0.07, 0.07, 0.07))
	titulo.add_theme_constant_override("outline_size", 34)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.set_anchors_preset(Control.PRESET_TOP_WIDE)
	titulo.position.y = 70
	titulo.pivot_offset = Vector2(640, 70)
	tela.add_child(titulo)
	var sub := Label.new()
	sub.text = "uma noite de folguedo alagoano"
	sub.add_theme_font_size_override("font_size", 34)
	sub.add_theme_color_override("font_color", Color(0.07, 0.07, 0.07))
	sub.add_theme_color_override("font_outline_color", Color(1, 0.97, 0.88))
	sub.add_theme_constant_override("outline_size", 14)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.set_anchors_preset(Control.PRESET_TOP_WIDE)
	sub.position.y = 222
	tela.add_child(sub)
	aperte.text = "Aperte Espaço, Enter ou A pra começar, visse?"
	aperte.add_theme_font_size_override("font_size", 30)
	aperte.add_theme_color_override("font_color", Color(1, 0.97, 0.88))
	aperte.add_theme_color_override("font_outline_color", Color(0.07, 0.07, 0.07))
	aperte.add_theme_constant_override("outline_size", 12)
	aperte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aperte.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	aperte.position.y = -70
	tela.add_child(aperte)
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
		musica.volume_db = -4.0
		add_child(musica)
		musica.play()
	if args.has("--titulo"):  # print da tela: --titulo --captura=C:/x.png
		for a in args:
			if a.begins_with("--captura="):
				await get_tree().create_timer(1.2).timeout
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(a.trim_prefix("--captura="))
				get_tree().quit()


func _process(delta: float) -> void:
	t += delta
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
	aperte.modulate.a = 0.55 + 0.45 * absf(sin(t * 2.5))
	if not _saindo and (Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("pular")
			or Input.is_action_just_pressed("atacar")):
		_comecar()


func _comecar() -> void:
	_saindo = true
	Musica.sfx("checkpoint", 0.0)
	var tw := create_tween()
	tw.tween_property(veu, "color:a", 1.0, 0.6)
	tw.parallel().tween_property(musica, "volume_db", -40.0, 0.6)
	tw.tween_callback(func(): get_tree().change_scene_to_file("res://abertura.tscn"))  # vídeo 3D da festa, pulável

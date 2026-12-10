class_name Caneta
extends Node3D
## A ponta da fita do Chapéu (um laço que voa): segue o mouse (ou o analógico direito) e, desenhando,
## estica fita colorida, que vira objeto. `tinta` = quanta fita ainda tem no chapéu (barra no HUD);
## carretéis aumentam o que cabe (tinta_max) até TINTA_TETO. Segurando "sugar" (E), a fita mais perto
## do laço volta enroladinha pro chapéu e a fita gasta nela volta inteira.

const TINTA_MAX := 100.0   # o que cabe no começo
const TINTA_TETO := 200.0  # o que cabe com todos os carretéis da casinha (Loja.CARRETEIS)
const CUSTO := 6.0        # tinta por metro desenhado
const PASSO := 0.18       # distância mínima entre pontos
const MAX_PONTOS := 80
# Rascunho: segura, o tempo quase para e a câmera afasta; rascunha a lápis de graça;
# ao soltar, a fita passa a limpo (com tinta) aos poucos, e só no fim vira objeto.
const LENTO := 0.08
const PASSO_RASCUNHO := 0.3
const MAX_RASCUNHO := 120
const VEL_LIMPO := 14.0   # metros por segundo passando a limpo
const CUSTO_LIMPO := 3.0  # traço planejado gasta metade da tinta
const ALCANCE_SUGAR := 2.6  # até onde a ponta da fita puxa um desenho

var main
var tinta := TINTA_MAX
var tinta_max := TINTA_MAX  # cresce com as estrelas de tinta (main._tinta_max)
var _max_visto := TINTA_MAX  # anel laranja (sobe devagar quando a capacidade aumenta)
var desenhando := false
var automatica := false   # a abertura controla o cursor
var pontos := PackedVector3Array()
var cursor := Vector3(4, 2, 0)
var modelo := Node3D.new()
var previa := MeshInstance3D.new()
var im := ImmediateMesh.new()
var mat_previa: Material = Modelos.mat_fita(Tema.proxima_fita())
var _controle_antes := false
var _t_som := 0.0
var _t_sem := 0.0
var rascunhando := false
var passando := false
var rascunho := PackedVector3Array()
var _feito := 0.0         # quanto do rascunho já foi passado a limpo
var _im_rascunho := ImmediateMesh.new()
var _mat_rascunho := Modelos.mat_linha(Color(0.33, 0.33, 0.37, 0.75))
var _tela_rascunho := CanvasLayer.new()
var _ja_explicou := false
var _im_fio := ImmediateMesh.new()  # fio de fita do chapéu até o laço: a fita sai do chapéu


func _ready() -> void:
	add_child(modelo)
	modelo.scale = Vector3.ONE
	_criar_halo()
	modelo.add_child(Personagens.desenho("laco", 0.008, Vector2(40, 40), 0.0))
	previa.mesh = im
	previa.top_level = true
	add_child(previa)
	var fio := MeshInstance3D.new()
	fio.mesh = _im_fio
	fio.top_level = true
	add_child(fio)
	var mr := MeshInstance3D.new()
	mr.mesh = _im_rascunho
	mr.top_level = true
	add_child(mr)
	_montar_tela_rascunho()


const HALO_SHADER := """
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
uniform vec4 cor : source_color;
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = cor.rgb;
	ALPHA = cor.a * pow(clamp(1.0 - d, 0.0, 1.0), 1.5);
}
"""

var halo := MeshInstance3D.new()
var _mouse_antes := Vector2.ZERO
var _t_ativa := 0.0  # >0: jogador está mexendo a caneta; senão ela segue a borracha
var _pos := Vector3.ZERO


func _criar_halo() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(1.1, 1.1)
	halo.mesh = q
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = HALO_SHADER
	sm.shader = sh
	sm.set_shader_parameter("cor", Color(0.3, 0.55, 1.0, 0.35))
	halo.material_override = sm
	halo.position.z = -0.3
	add_child(halo)


## Fio fininho e meio caído do topo do chapéu até o laço, na cor da próxima fita.
func _fio() -> void:
	var b = main.borracha if main else null
	if b == null or not is_instance_valid(b) or b.estado == "morto" or not is_visible_in_tree():
		_im_fio.clear_surfaces()
		return
	var a: Vector3 = b.global_position + Vector3(0, 1.0, 0.05)
	var c := global_position
	var cai := minf(0.6, a.distance_to(c) * 0.15)
	var pts := PackedVector3Array()
	for k in 9:
		var u := k / 8.0
		pts.append(a.lerp(c, u) - Vector3(0, sin(u * PI) * cai, 0))
	Modelos.fita_lisa(_im_fio, pts, 0.035, mat_previa)


func _process(delta_jogo: float) -> void:
	var delta := delta_jogo / maxf(Engine.time_scale, 0.001)  # tempo real (o rascunho deixa o jogo lento)
	_rascunho(delta)
	_fio()
	if rascunhando or passando:
		_fitinhas(delta)
	if not automatica:
		_atualizar_cursor(delta)
	# companheira: quando ninguém mexe nela, flutua do lado da borracha
	var alvo := cursor
	if not automatica and not desenhando and not rascunhando and not passando and _t_ativa <= 0.0 and main.borracha:
		var b: Borracha = main.borracha
		alvo = b.global_position + Vector3(-b.dir * 0.75, 1.75 + sin(Time.get_ticks_msec() * 0.003) * 0.12, 0)
		cursor = alvo
	if passando:
		_pos = _ponto_em(_feito)
	elif desenhando or automatica or rascunhando:
		_pos = alvo
	else:
		_pos = _pos.lerp(alvo, minf(1.0, (20.0 if _t_ativa > 0.0 else 6.0) * delta))
	global_position = _pos + Vector3(0, 0, 0.8)
	modelo.rotation.z = sin(Time.get_ticks_msec() * 0.004) * (0.05 if desenhando else 0.25)  # o laço balança no vento
	halo.scale = Vector3.ONE * (1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.006))
	modelo.scale = modelo.scale.lerp(Vector3.ONE, minf(1.0, 8.0 * delta))
	_max_visto = move_toward(_max_visto, tinta_max, 40.0 * delta)
	# pouca fita: o brilho em volta do laço pisca vermelho
	var pouca := tinta < tinta_max * 0.15
	var cor_halo := Color(1.0, 0.25, 0.2, 0.25 + 0.25 * sin(Time.get_ticks_msec() * 0.012)) if pouca else Color(0.3, 0.55, 1.0, 0.35)
	(halo.material_override as ShaderMaterial).set_shader_parameter("cor", cor_halo)
	visible = main.em_jogo


## Carretéis: cabe mais fita (o HUD mostra a marca subindo) e o chapéu enche.
func aumentar_capacidade(novo_max: float) -> void:
	tinta_max = novo_max
	create_tween().tween_property(self, "tinta", novo_max, 0.6)
	modelo.scale = Vector3.ONE * 1.6


func _atualizar_cursor(delta: float) -> void:
	var cam: Camera3D = main.camera
	_t_ativa -= delta
	if Controles.usando_controle:
		var v := Input.get_vector("caneta_esq", "caneta_dir", "caneta_baixo", "caneta_cima")
		if v.length() > 0.2 or Input.is_action_pressed("desenhar"):
			_t_ativa = 1.8
		cursor += Vector3(v.x, v.y, 0) * (4.0 + 10.0 * v.length()) * delta
	else:
		var mp := get_viewport().get_mouse_position()
		if mp.distance_to(_mouse_antes) > 2.0 or Input.is_action_pressed("desenhar"):
			_t_ativa = 1.8
			var o := cam.project_ray_origin(mp)
			cursor = Vector3(o.x, o.y, 0)
		_mouse_antes = mp
	_controle_antes = Controles.usando_controle
	var meia_a := cam.size / 2.0
	var meia_l := meia_a * 16.0 / 9.0
	cursor.x = clampf(cursor.x, cam.global_position.x - meia_l, cam.global_position.x + meia_l)
	cursor.y = clampf(cursor.y, cam.global_position.y - meia_a, cam.global_position.y + meia_a)


func _physics_process(delta: float) -> void:
	_t_som -= delta
	_t_sem -= delta
	if automatica or rascunhando or passando:
		return
	_sugar()
	var quer: bool = Input.is_action_pressed("desenhar") and main.pode_desenhar()
	if quer and not desenhando:
		_comecar()
	elif quer and desenhando:
		_continuar()
	elif not quer and desenhando:
		terminar()


func _comecar() -> void:
	if tinta < 0.5:
		_sem_tinta()
		return
	if not _ponto_livre(cursor):
		return
	pontos = PackedVector3Array([cursor])
	desenhando = true
	mat_previa = Modelos.mat_fita(Tema.proxima_fita())  # a prévia já sai da cor que a fita vai ter


func _continuar() -> void:
	while (cursor - pontos[pontos.size() - 1]).length() >= PASSO:
		var a := pontos[pontos.size() - 1]
		var d := cursor - a
		var b := a + d.normalized() * minf(d.length(), 0.6)
		var custo: float = (b - a).length() * main.custo_fita()
		if custo > tinta:
			_sem_tinta()
			terminar()
			return
		if not _segmento_livre(a, b):
			terminar()
			return
		tinta -= custo
		pontos.append(b)
		if _t_som <= 0.0:
			Musica.sfx("traco", 0.2)
			_t_som = 0.09
		if pontos.size() >= MAX_PONTOS:
			terminar()
			return
	Modelos.fita_lisa(im, PackedVector3Array(pontos), Traco.LARGURA_FITA, mat_previa)


func terminar() -> void:
	if rascunhando or passando:  # morreu/reiniciou no meio: joga o rascunho fora
		_fim_rascunho()
		rascunho = PackedVector3Array()
		_im_rascunho.clear_surfaces()
		passando = false
	desenhando = false
	im.clear_surfaces()
	if pontos.size() >= 2:
		main.criar_traco(pontos)
	pontos = PackedVector3Array()


func _sugar() -> void:
	if desenhando or not main.em_jogo or not Input.is_action_pressed("sugar"):
		return
	var alvo: Traco = null
	var menor := ALCANCE_SUGAR
	for t in get_tree().get_nodes_in_group("traco"):
		if t.sugado:
			continue
		var d: float = t.distancia(_pos)
		if d < menor:
			menor = d
			alvo = t
	if alvo:
		sugar_traco(alvo)


## A fita volta pro chapéu: encolhe pra dentro do laço e a fita gasta nela volta inteira.
func sugar_traco(t: Traco) -> void:
	t.sugado = true
	t.freeze = true
	t.collision_layer = 0
	t.collision_mask = 0
	Musica.sfx("traco", 0.3)
	_bolhas(t)
	var tw := create_tween()
	tw.tween_method(func(k: float):
		if is_instance_valid(t):
			t.global_position = t.global_position.lerp(_pos, k * 0.5)
			t.scale = Vector3.ONE * maxf(0.02, 1.0 - k), 0.0, 1.0, 0.35).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		if is_instance_valid(t):
			tinta = minf(tinta_max, tinta + t.tinta)
			t.queue_free()
		Musica.sfx("refil", 0.0)
		modelo.scale = Vector3(1.3, 0.8, 1.3))


## Confete e pedacinhos de fita saem do desenho e voam rodopiando pro laço.
func _bolhas(t: Traco) -> void:
	var pts: Array[Vector3] = []
	for i in range(t._locais.size() - 1):  # pontos ao longo do desenho, ~a cada 0,12
		var a := t.to_global(t._locais[i])
		var b := t.to_global(t._locais[i + 1])
		for k in maxi(2, int(a.distance_to(b) / 0.12)):
			pts.append(a.lerp(b, randf()))
	pts.shuffle()
	for p in pts.slice(0, 30):
		var fitinha := randf() < 0.4
		var tam := Vector3(0.05, randf_range(0.18, 0.26), 0.01) if fitinha else Vector3.ONE * randf_range(0.07, 0.11) * Vector3(1, 1, 0.15)
		var pedaco := Modelos.caixa(tam, Tema.FITAS.pick_random())
		pedaco.position = p
		pedaco.scale = Vector3.ONE * 0.01
		main.add_child(pedaco)
		var meio: Vector3 = p.lerp(_pos, 0.5) + Vector3(randf_range(-0.4, 0.4), randf_range(0.3, 0.9), 0)
		var giro := Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-12, 12))
		var tw := pedaco.create_tween()
		tw.tween_interval(randf() * 0.25)
		tw.tween_method(func(k: float):
			pedaco.position = p.lerp(meio, k).lerp(meio.lerp(_pos, k), k)  # curva: sobe e cai na ponta
			pedaco.rotation = giro * k
			pedaco.scale = Vector3.ONE * minf(1.0, k * 6.0) * (1.0 - k * k * 0.7), 0.0, 1.0, randf_range(0.45, 0.7))
		tw.tween_callback(pedaco.queue_free)


func _sem_tinta() -> void:
	if _t_sem <= 0.0:
		Musica.sfx("sem_tinta", 0.0)
		_t_sem = 0.6


const MASCARA_BLOQUEIO := 1 | 2 | 4 | 8  # mundo, borracha, desenhos, inimigos


func _ponto_livre(p: Vector3) -> bool:
	var q := PhysicsPointQueryParameters3D.new()
	q.position = p
	q.collision_mask = MASCARA_BLOQUEIO
	return get_world_3d().direct_space_state.intersect_point(q, 1).is_empty()


func _segmento_livre(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b, MASCARA_BLOQUEIO)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty() and _ponto_livre(b)


# ---------------------------------------------------------------- rascunho

func _rascunho(delta: float) -> void:
	if passando:
		_passar_a_limpo(delta)
		return
	var quer: bool = not automatica and Input.is_action_pressed("rascunho") and main.pode_desenhar() \
		and main.habilidades.has("rascunho")
	if quer and not rascunhando:
		_inicio_rascunho()
	elif not quer and rascunhando:
		_fim_rascunho()
		if rascunho.size() >= 2:
			passando = true
			_feito = 0.0
		else:
			rascunho = PackedVector3Array()
			_im_rascunho.clear_surfaces()
	if not rascunhando:
		return
	if Input.is_action_pressed("desenhar"):
		if rascunho.is_empty():
			if _ponto_livre(cursor):
				rascunho.append(cursor)
		else:
			while (cursor - rascunho[rascunho.size() - 1]).length() >= PASSO_RASCUNHO and rascunho.size() < MAX_RASCUNHO:
				var a := rascunho[rascunho.size() - 1]
				var d := cursor - a
				var b := a + d.normalized() * minf(d.length(), 0.6)
				if _comprimento(rascunho) + (b - a).length() > tinta / CUSTO_LIMPO:  # o rascunho já mostra até onde a tinta dá
					_sem_tinta()
					break
				if not _segmento_livre(a, b):
					break
				rascunho.append(b)
				if _t_som <= 0.0:
					Musica.sfx("traco", 0.4)
					_t_som = 0.12
	_desenhar_tracejado()


func _inicio_rascunho() -> void:
	if desenhando:
		terminar()
	rascunhando = true
	rascunho = PackedVector3Array()
	_tela_rascunho.visible = true
	Musica.sfx("clique")
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(Engine, "time_scale", LENTO, 0.2)
	if not _ja_explicou:
		_ja_explicou = true
		main.hud.dica_temporaria("dica_rascunho2", "", 4.0)


func _fim_rascunho() -> void:
	rascunhando = false
	_tela_rascunho.visible = false
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(Engine, "time_scale", 1.0, 0.25)


## A fita percorre o rascunho cobrindo de tinta; no fim o desenho vira objeto de verdade.
func _passar_a_limpo(delta: float) -> void:
	var total := _comprimento(rascunho)
	var antes := _feito
	_feito = minf(_feito + VEL_LIMPO * delta, total)
	tinta = maxf(0.0, tinta - (_feito - antes) * CUSTO_LIMPO)
	var parcial := PackedVector3Array()
	var andado := 0.0
	parcial.append(rascunho[0])
	for i in range(1, rascunho.size()):
		var l := (rascunho[i] - rascunho[i - 1]).length()
		if andado + l >= _feito:
			parcial.append(rascunho[i - 1].lerp(rascunho[i], (_feito - andado) / maxf(l, 0.0001)))
			break
		parcial.append(rascunho[i])
		andado += l
	Modelos.fita_lisa(im, PackedVector3Array(parcial), Traco.LARGURA_FITA, mat_previa)
	if _t_som <= 0.0:
		Musica.sfx("traco", 0.2)
		_t_som = 0.07
	if _feito >= total:
		passando = false
		im.clear_surfaces()
		_im_rascunho.clear_surfaces()
		main.criar_traco(rascunho, CUSTO_LIMPO)
		rascunho = PackedVector3Array()
		_t_ativa = 0.0


func _ponto_em(dist: float) -> Vector3:
	var andado := 0.0
	for i in range(1, rascunho.size()):
		var l := (rascunho[i] - rascunho[i - 1]).length()
		if andado + l >= dist:
			return rascunho[i - 1].lerp(rascunho[i], (dist - andado) / maxf(l, 0.0001))
		andado += l
	return rascunho[rascunho.size() - 1] if not rascunho.is_empty() else cursor


static func _comprimento(pts: PackedVector3Array) -> float:
	var l := 0.0
	for i in range(1, pts.size()):
		l += (pts[i] - pts[i - 1]).length()
	return l


## Linha tracejada de lápis (o rascunho).
func _desenhar_tracejado() -> void:
	var tracos := []
	var ligado := true
	var resto := 0.25
	var atual := []
	for i in range(1, rascunho.size()):
		var a := rascunho[i - 1]
		var b := rascunho[i]
		var l := (b - a).length()
		var pos := 0.0
		while pos < l:
			var passo := minf(resto, l - pos)
			var p0 := a.lerp(b, pos / l)
			var p1 := a.lerp(b, (pos + passo) / l)
			if ligado:
				if atual.is_empty():
					atual.append(p0)
				atual.append(p1)
			pos += passo
			resto -= passo
			if resto <= 0.0001:
				if ligado and atual.size() >= 2:
					tracos.append(atual)
				atual = []
				ligado = not ligado
				resto = 0.25 if ligado else 0.15
	if atual.size() >= 2:
		tracos.append(atual)
	if tracos.is_empty():
		_im_rascunho.clear_surfaces()
	else:
		Modelos.tiras(_im_rascunho, tracos, 0.07, _mat_rascunho, 0.05)


func _montar_tela_rascunho() -> void:
	_tela_rascunho.visible = false
	add_child(_tela_rascunho)
	var tinta_azul := ColorRect.new()
	tinta_azul.color = Color(0.35, 0.5, 0.95, 0.1)
	tinta_azul.size = Vector2(1280, 720)
	tinta_azul.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela_rascunho.add_child(tinta_azul)
	var titulo := Label.new()
	titulo.text = "✎ RASCUNHO"
	titulo.position = Vector2(540, 24)
	titulo.size = Vector2(200, 40)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 30)
	titulo.add_theme_color_override("font_color", Color(0.3, 0.3, 0.36))
	_tela_rascunho.add_child(titulo)


var _t_fitinha := 0.0


## Fita encantada (Q): fitinhas de todas as cores saem do laço, balançando no vento, e somem.
func _fitinhas(delta: float) -> void:
	_t_fitinha -= delta
	if _t_fitinha > 0.0:
		return
	_t_fitinha = 0.04
	var q := QuadMesh.new()
	q.size = Vector2(0.06, randf_range(0.3, 0.55))
	var f := MeshInstance3D.new()
	f.mesh = q
	f.material_override = Modelos.mat_linha(Tema.FITAS.pick_random())
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(f)
	f.global_position = _pos + Vector3(randf_range(-0.5, 0.5), randf_range(-0.4, 0.3), 0.1)
	var giro := randf_range(-0.6, 0.6)
	var vento := Vector3(randf_range(-0.8, 0.8), randf_range(0.6, 1.4), 0)
	var tw := f.create_tween().set_ignore_time_scale(true)
	tw.tween_method(func(k: float):
		if is_instance_valid(f):
			f.rotation.z = giro + sin(k * 14.0) * 0.6  # balança
			f.position += vento * 0.016
			f.scale = Vector3.ONE * (1.0 - k * k), 0.0, 1.0, 1.1)
	tw.tween_callback(f.queue_free)

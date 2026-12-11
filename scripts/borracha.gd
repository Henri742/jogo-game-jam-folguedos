class_name Borracha
extends CharacterBody3D
## A heroína: borracha em pé que não apaga nada direito (o azul só mancha).
## Por isso luta com a metade do lápis que tem a borrachinha na ponta, que leva nas costas
## como uma espada: saca pra bater e guarda de novo depois de SACADO segundos sem bater.

const VEL := 6.5
const ACEL_CHAO := 45.0
const ACEL_AR := 25.0
const GRAV := 30.0
const PULO := 11.5
const ALTURA := 0.95  # = topo do corpo desenhado (mais alta, o desenho apoiado na cabeça parecia flutuar)
const MEIA_LARG := 0.24
const MAO := 1.12  # altura das mãos levantadas, pra pendurar na beirada
const DEGRAU := 0.28  # sobe sozinha em desenhos e quinas até essa altura
const PESO := 12.0    # força com que ela pesa num desenho (a física não sente o corpo dela)

var main
var dir := 1
var estado := "normal"  # normal, pendurado, subindo, morto
var controlavel := true
var mover_auto := 0.0  # usado pela abertura
var visual := Node3D.new()
var m: Dictionary  # partes do modelo
var fala := Label3D.new()
var tempo := 0.0
var invul := 0.0
var coyote := 0.0
var buffer_pulo := 0.0
var sem_agarrar := 0.0
var pulo_ar := false  # já usou o pulo duplo (mola) neste pulo
var golpe := -1.0  # tempo desde o início do golpe; <0 = sem golpe
var _acertados: Array = []
var _topo := 0.0
var _parede := 0.0
var _fala_t := 0.0
var _parado := 0.0
var sacado := 0.0      # segundos que o lápis ainda fica na mão; <=0 = nas costas
var _guardando := -1.0 # tempo do braço indo às costas guardar o lápis; <0 = parado

const SACADO := 2.5
const GUARDAR := 0.22
const PUNHO := 0.33     # comprimento do braço até o punho (personagens.gd)
const GOLPE_DUR := 0.3
var _miolo := PhysicsShapeQueryParameters3D.new()
var _atravessando: Array[Object] = []
## Tampa invisível no topo da cabeça (camada 16, só os desenhos batem nela): desenho que cai em cima
## dela fica apoiado ali em vez de atravessar. É animável: anda junto e não arremessa o desenho de lado.
var cabeca := AnimatableBody3D.new()
var _empurrando := 0.0
const EMPURRA_VEL := 2.6  # velocidade com que ela empurra um desenho segurando "empurrar"
var _dica_empurrar_dada := false
var _frente := PhysicsShapeQueryParameters3D.new()
const GOLPE_ACERTO := Vector2(0.06, 0.2)  # janela em que o lápis acerta


var _planando := false
var _fogo: CPUParticles3D  # Brasa de Lampião: a estrela do bastão pega fogo
var _rastro: CPUParticles3D  # planando: fitinhas coloridas caindo do chapéu


## Faísca colorida simples: quadradinho sem luz, pintado pela rampa de cor.
static func _emissor(tam: Vector2, rampa: Gradient, redonda := true) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = tam
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var bola := Gradient.new()  # bolinha macia em vez de quadrado
	bola.set_color(0, Color.WHITE)
	bola.set_color(1, Color(1, 1, 1, 0))
	bola.add_point(0.6, Color.WHITE)
	var gt := GradientTexture2D.new()
	gt.gradient = bola
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	if redonda:
		m.albedo_texture = gt
	q.material = m
	p.mesh = q
	p.color_ramp = rampa
	p.emitting = false
	return p


func _particulas() -> void:
	if _fogo == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 0.75, 1.0])
		g.colors = PackedColorArray([Color(1, 0.95, 0.5), Color(1, 0.6, 0.1), Color(0.85, 0.15, 0.05), Color(0.3, 0.1, 0.05, 0.0)])
		_fogo = _emissor(Vector2(0.16, 0.16), g)
		_fogo.amount = 28
		_fogo.lifetime = 0.55
		_fogo.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		_fogo.emission_sphere_radius = 0.06
		_fogo.gravity = Vector3(0, 4.5, 0)  # chama sobe (velocidade inicial zero: o bastão espelhado virava a direção)
		_fogo.amount = 40
		_fogo.damping_min = 1.0
		_fogo.damping_max = 2.0
		_fogo.scale_amount_min = 0.6
		_fogo.scale_amount_max = 1.3
		add_child(_fogo)  # fora do bastão: girado/espelhado ele torcia a gravidade da chama
		_fogo.top_level = true
		var r := Gradient.new()
		r.offsets = PackedFloat32Array([0.0, 0.8, 1.0])
		r.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
		_rastro = _emissor(Vector2(0.05, 0.16), r, false)
		_rastro.amount = 18
		_rastro.lifetime = 0.9
		_rastro.color_initial_ramp = Gradient.new()  # cada fitinha de uma cor do chapéu
		_rastro.color_initial_ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
		_rastro.color_initial_ramp.colors = PackedColorArray(Tema.FITAS.slice(0, 5))
		_rastro.color_initial_ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		_rastro.direction = Vector3(0, -1, 0)
		_rastro.spread = 40.0
		_rastro.initial_velocity_min = 0.4
		_rastro.initial_velocity_max = 1.0
		_rastro.gravity = Vector3(0, -1.5, 0)
		_rastro.angular_velocity_min = -300.0
		_rastro.angular_velocity_max = 300.0
		_rastro.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_rastro.emission_box_extents = Vector3(0.35, 0.05, 0.0)
		m.raiz.add_child(_rastro)
		_rastro.position = Vector3(0, 0.3, 0.05)
	_fogo.emitting = main.poder(0)  # estrela sempre em brasa, na mão ou nas costas
	if _fogo.emitting:  # segue a estrela na ponta do bastão
		_fogo.global_position = m.arma.global_transform * Vector3(0, Personagens.PONTA_GRAFITE, 0) + Vector3(0, 0, 0.05)
	_rastro.emitting = _planando


func _ready() -> void:
	add_to_group("borracha")
	collision_layer = 2
	collision_mask = 1 | 4
	floor_snap_length = 0.15
	floor_max_angle = deg_to_rad(50)
	platform_floor_layers = 1  # desenho não é plataforma móvel: herdar a velocidade dele vira bola de neve
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(MEIA_LARG * 2.0, ALTURA, 0.3)
	cs.shape = bs
	cs.position.y = ALTURA / 2.0
	add_child(cs)
	# miolo dela (sem as bordas): só acusa desenho que está mesmo por dentro, não um em que ela pisa
	_miolo.shape = BoxShape3D.new()
	_miolo.shape.size = bs.size * Vector3(0.5, 0.8, 1.0)  # estreito: encostar de lado (empurrar) não conta
	_miolo.collision_mask = 4
	_frente.shape = BoxShape3D.new()
	_frente.shape.size = Vector3(MEIA_LARG * 2.0, ALTURA - 0.2, 0.3)  # sem os pés: não pega o que ela pisa
	_frente.collision_mask = 4
	cabeca.top_level = true
	cabeca.collision_layer = 16
	cabeca.collision_mask = 0
	var tampa := CollisionShape3D.new()
	tampa.shape = BoxShape3D.new()
	tampa.shape.size = Vector3(MEIA_LARG * 2.0, 0.06, 0.3)
	cabeca.add_child(tampa)
	add_child(cabeca)
	add_child(visual)
	m = Personagens.borracha()
	visual.add_child(m.raiz)
	fala.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	fala.font_size = 64
	fala.pixel_size = 0.006
	fala.outline_size = 16
	fala.modulate = Tema.CONTORNO
	fala.position.y = 1.6
	fala.visible = false
	add_child(fala)


func _physics_process(delta: float) -> void:
	tempo += delta
	invul -= delta
	sem_agarrar -= delta
	_fala_t -= delta
	fala.visible = _fala_t > 0.0
	var no_chao := is_on_floor()
	match estado:
		"pendurado":
			velocity = Vector3.ZERO
			if controlavel and (Input.is_action_just_pressed("cima") or Input.is_action_just_pressed("pular")):
				_subir()
			elif controlavel and (Input.is_action_just_pressed("baixo") or Input.get_axis("esquerda", "direita") * dir < -0.5):
				estado = "normal"
				sem_agarrar = 0.4
		"subindo", "morto":
			pass
		_:
			_mover(delta, no_chao)
	_desgrudar()
	if estado == "normal":
		var vy := velocity.y
		var vx := velocity.x
		move_and_slide()
		if no_chao:
			_degrau(vx, delta)
		_empurrar(vx)
		_pesar()
		if is_on_floor() and not no_chao and vy < -7.0:
			m.corpo.scale = Vector3(1.25, 0.75, 1.1)
			Musica.sfx("pouso")
			if main:
				main.pisao()
	position.z = 0.0
	velocity.z = 0.0
	# a tampa só existe com ela de pé e viva (pendurada/subindo/morta, o desenho cai normal)
	cabeca.global_position = global_position + Vector3(0, ALTURA - 0.02, 0) if estado == "normal" else Vector3(0, -100, 0)
	_golpe(delta)
	_bainha(delta)
	if estado != "morto" and global_position.y < -8.0:
		main.morrer()
	_animar(delta)


func _mover(delta: float, no_chao: bool) -> void:
	var x: float = Input.get_axis("esquerda", "direita") if controlavel else mover_auto
	velocity.x = move_toward(velocity.x, x * VEL, (ACEL_CHAO if no_chao else ACEL_AR) * delta)
	if controlavel and absf(x) > 0.2 and golpe < 0.0:
		dir = 1 if x > 0.0 else -1
	velocity.y -= GRAV * delta
	coyote = 0.1 if no_chao else coyote - delta
	if no_chao:
		pulo_ar = false
	buffer_pulo = 0.12 if (controlavel and Input.is_action_just_pressed("pular")) else buffer_pulo - delta
	if buffer_pulo > 0.0 and coyote > 0.0:
		velocity.y = PULO * (1.1 if main.poder(2) else 1.0)  # Pulo do Gato
		coyote = 0.0
		buffer_pulo = 0.0
		m.corpo.scale = Vector3(0.85, 1.2, 0.9)
		Musica.sfx("pulo")
	elif controlavel and Input.is_action_just_pressed("pular") and not no_chao and not pulo_ar and main.mola > 0.0:
		_pulo_duplo()
	_planando = main.poder(1) and controlavel and Input.is_action_pressed("pular") and velocity.y < -2.0 and not no_chao
	if _planando:  # Chave de São Pedro: o chapéu vira guarda-chuva
		velocity.y = -2.2
	_particulas()
	if controlavel and Input.is_action_just_released("pular") and velocity.y > 0.0:
		velocity.y *= 0.5
	if controlavel and Input.is_action_just_pressed("atacar") and golpe < 0.0:
		_sacar()
		golpe = 0.0
		_acertados.clear()
		m.rosto.expressar("esforco", 0.35)
		Musica.sfx("golpe")
	if not no_chao and sem_agarrar <= 0.0 and velocity.y < 6.0 and golpe < 0.0:
		_checar_beirada()


## Mola: segundo pulo no ar, com cambalhota pra frente (gira em volta do meio do corpo).
func _pulo_duplo() -> void:
	pulo_ar = true
	buffer_pulo = 0.0
	velocity.y = PULO * 0.85
	m.corpo.scale = Vector3(0.8, 1.25, 0.85)
	Musica.sfx("pulo", 0.0)
	Musica.sfx("clique", 0.1)
	m.rosto.expressar("feliz", 0.5)
	var meio := 0.55
	var tw := create_tween()
	tw.tween_method(func(a: float):
		m.raiz.rotation.z = a
		m.raiz.position = Vector3(meio * sin(a), meio - meio * cos(a), 0), 0.0, -TAU, 0.4)
	tw.tween_callback(_endireitar)


func _endireitar() -> void:
	m.raiz.rotation = Vector3.ZERO
	m.raiz.position = Vector3.ZERO


## Golpe com o lápis: levanta, desce e acerta quem estiver na frente.
func _golpe(delta: float) -> void:
	if golpe < 0.0:
		return
	golpe += delta
	if golpe >= GOLPE_ACERTO.x and golpe <= GOLPE_ACERTO.y:
		for r in get_tree().get_nodes_in_group("rabisco") + get_tree().get_nodes_in_group("chefe") + get_tree().get_nodes_in_group("alvo"):
			if r in _acertados or not r.vivo:
				continue
			var dx: float = (r.global_position.x - global_position.x) * dir
			var dy: float = r.global_position.y - global_position.y
			var brasa: bool = main.poder(0)  # Brasa de Lampião: só alcança mais longe (dano dobrado acabava a luta rápido)
			if dx > -0.2 and dx < (1.85 if brasa else 1.35) and dy > -0.6 and dy < (1.5 if brasa else 1.3):
				_acertados.append(r)
				r.levar_golpe(1, dir)
	if golpe >= GOLPE_DUR:
		golpe = -1.0


## Saca o lápis das costas pra mão (na hora: o golpe sai junto).
func _sacar() -> void:
	sacado = SACADO
	_guardando = -1.0
	if m.arma.get_parent() != m.bracos[1]:
		m.arma.reparent(m.bracos[1], false)
		Personagens.segurar_lapis(m.arma, PUNHO)
		Musica.sfx("clique", 0.15)


## Sem bater por SACADO segundos, leva o braço às costas e guarda o lápis.
func em_mao() -> bool:
	return m.arma.get_parent() == m.bracos[1]


func _bainha(delta: float) -> void:
	if not em_mao() or golpe >= 0.0:
		return
	if _guardando >= 0.0:
		_guardando += delta
		if _guardando >= GUARDAR:
			_guardando = -1.0
			m.arma.reparent(m.corpo, false)
			Personagens.nas_costas(m.arma)
			Musica.sfx("clique", 0.1)
		return
	sacado -= delta
	if sacado <= 0.0 and estado == "normal":
		_guardando = 0.0


func atacando() -> bool:
	return golpe >= 0.0


## Se a mão alcança a quina de uma parede (e não há parede acima), ela se pendura.
func _checar_beirada() -> void:
	var espaco := get_world_3d().direct_space_state
	var o := global_position
	var frente := Vector3(dir * 0.55, 0, 0)
	var baixo := PhysicsRayQueryParameters3D.create(o + Vector3(0, MAO - 0.2, 0), o + Vector3(0, MAO - 0.2, 0) + frente, 1)
	var batida := espaco.intersect_ray(baixo)
	if batida.is_empty():
		return
	var cima := PhysicsRayQueryParameters3D.create(o + Vector3(0, MAO + 0.2, 0), o + Vector3(0, MAO + 0.2, 0) + frente, 1)
	if not espaco.intersect_ray(cima).is_empty():
		return
	var px: float = batida.position.x + dir * 0.1
	var desce := PhysicsRayQueryParameters3D.create(Vector3(px, o.y + MAO + 0.5, 0), Vector3(px, o.y + 0.3, 0), 1)
	var topo := espaco.intersect_ray(desce)
	if topo.is_empty():
		return
	estado = "pendurado"
	velocity = Vector3.ZERO
	_parede = batida.position.x
	_topo = topo.position.y
	global_position = Vector3(_parede - dir * (MEIA_LARG + 0.015), _topo - MAO, 0)
	m.corpo.scale = Vector3(0.9, 1.12, 1.0)
	m.rosto.expressar("esforco", 0.6)
	Musica.sfx("clique")


## Sobe em três tempos: puxa com os braços, joga o joelho, pula pra cima da quina.
func _subir() -> void:
	estado = "subindo"
	var tw := create_tween()
	tw.tween_property(self, "global_position:y", _topo - 0.45, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(m.corpo, "scale", Vector3(0.9, 1.15, 1.0), 0.16)
	tw.tween_property(self, "global_position", Vector3(_parede + dir * 0.1, _topo + 0.12, 0), 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(m.corpo, "scale", Vector3(1.1, 0.85, 1.0), 0.14)
	tw.tween_property(self, "global_position", Vector3(_parede + dir * 0.4, _topo + 0.01, 0), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		estado = "normal"
		velocity = Vector3.ZERO
		m.corpo.scale = Vector3(1.2, 0.8, 1.0)
		Musica.sfx("pouso"))


## Andando contra um degrau baixo (um desenho deitado no chão, por exemplo), sobe nele.
func _degrau(vx: float, delta: float) -> void:
	if absf(vx) < 0.5 or not is_on_wall() or velocity.y > 0.5:
		return
	var passo := Vector3(signf(vx) * maxf(absf(vx) * delta, 0.06), 0, 0)
	var t := global_transform
	if test_move(t, Vector3(0, DEGRAU, 0)):
		return
	t.origin.y += DEGRAU
	if test_move(t, passo):
		return
	t.origin += passo
	var col := KinematicCollision3D.new()
	if not test_move(t, Vector3(0, -DEGRAU, 0), col):
		return  # não tem chão do outro lado: é parede, não degrau
	global_position = t.origin + col.get_travel()
	velocity.x = vx


## Desenho que caiu em cima dela (o desenho não colide com ela) para no chão por dentro dela, e aí
## a física empurrava ela pra baixo do chão. Enquanto estão sobrepostos, um atravessa o outro.
func _desgrudar() -> void:
	_miolo.transform = Transform3D(Basis(), global_position + Vector3(0, ALTURA / 2.0, 0))
	var dentro := get_world_3d().direct_space_state.intersect_shape(_miolo, 16).map(func(r): return r.collider)
	for t in dentro:
		if not t in _atravessando:
			add_collision_exception_with(t)
			_atravessando.append(t)
	_atravessando = _atravessando.filter(is_instance_valid)  # desenho sugado pela fita some daqui
	for t in _atravessando.duplicate():
		if not t in dentro:
			remove_collision_exception_with(t)
			_atravessando.erase(t)


## Pisando num desenho, o peso dela empurra ele pra baixo (balança o desenho solto).
func _pesar() -> void:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var o := c.get_collider()
		if o is RigidBody3D and c.get_normal().y > 0.5:
			(o as RigidBody3D).apply_force(Vector3(0, -PESO, 0), c.get_position() - o.global_position)
			return


## Segurando "empurrar" (Shift / B), empurra o desenho em que ela anda contra de lado. O desenho em que ela
## está pisando nunca é empurrado (senão ela "surfa" nele e o leva embora).
func _empurrar(vx: float) -> void:
	if absf(vx) < 0.3 or not is_on_wall() or get_wall_normal().x * vx >= 0.0:
		return
	var pisando := []
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y > 0.5:
			pisando.append(c.get_collider())
	# o Jolt nem sempre lista o desenho entre as colisões do deslize: procura o que está logo à frente
	_frente.transform = Transform3D(Basis(), global_position + Vector3(signf(vx) * 0.08, ALTURA / 2.0 + 0.05, 0))
	var r: RigidBody3D = null
	for h in get_world_3d().direct_space_state.intersect_shape(_frente, 8):
		if h.collider is RigidBody3D and not h.collider in pisando:
			r = h.collider
			break
	if r == null:
		return
	if not (controlavel and Input.is_action_pressed("empurrar")):
		if not _dica_empurrar_dada and absf(vx) > 3.0:
			_dica_empurrar_dada = true
			main.hud.dica_temporaria("dica_empurrar", "empurrar", 4.0)
		return
	var alvo := signf(vx) * EMPURRA_VEL
	if absf(r.linear_velocity.x) < EMPURRA_VEL:
		r.apply_central_impulse(Vector3((alvo - r.linear_velocity.x) * r.mass * 0.5, 0, 0))
	velocity.x = alvo * 0.9  # vai junto, devagar
	m.rosto.expressar("esforco", 0.2)
	_empurrando = 0.15


func quicar() -> void:
	velocity.y = 9.0


func dano(origem_x: float) -> void:
	if invul > 0.0 or estado == "morto":
		return
	invul = 1.3
	if estado != "normal":
		estado = "normal"
	golpe = -1.0
	velocity = Vector3(signf(global_position.x - origem_x) * 7.0, 7.0, 0)
	m.rosto.expressar("susto", 0.9)
	Musica.sfx("dano")
	main.perder_vida()


func morrer_anim() -> void:
	estado = "morto"
	golpe = -1.0
	velocity = Vector3.ZERO
	m.rosto.expressar("desmaio")
	# pulinho de susto, rodopia no ar e cai sentado, espalhando fitinha e com estrelinhas rodando na cabeça
	var tw := create_tween()
	tw.tween_property(visual, "position:y", 1.1, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(visual, "rotation:z", TAU, 0.7)
	tw.tween_property(visual, "position:y", 0.0, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(m.corpo, "scale", Vector3(1.25, 0.75, 1.0), 0.08)
	tw.tween_property(m.corpo, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	for i in 16:
		var f := Modelos.caixa(Vector3(0.05, 0.2, 0.01), Tema.FITAS[i % Tema.FITAS.size()])
		main.add_child(f)
		f.global_position = global_position + Vector3(0, 0.8, 0.3)
		var a := TAU * i / 16.0
		var tf := f.create_tween()
		tf.tween_property(f, "global_position", f.global_position + Vector3(cos(a), sin(a) + 0.6, 0) * 1.6, 0.6).set_ease(Tween.EASE_OUT)
		tf.parallel().tween_property(f, "rotation:z", randf_range(-8, 8), 1.2)
		tf.tween_property(f, "scale", Vector3.ZERO, 0.5)
		tf.tween_callback(f.queue_free)
	var roda := Node3D.new()  # estrelinhas tontas
	roda.position = Vector3(0, 1.25, 0.2)
	visual.add_child(roda)
	for i in 3:
		var e := Modelos.esfera(0.07, Color(1.0, 0.82, 0.15))
		e.position = Vector3(cos(TAU * i / 3.0) * 0.35, 0, sin(TAU * i / 3.0) * 0.35)
		roda.add_child(e)
	var tr := roda.create_tween().set_loops(8)
	tr.tween_property(roda, "rotation:y", TAU, 0.45).from(0.0)
	tr.finished.connect(roda.queue_free)
	get_tree().create_timer(3.0).timeout.connect(func(): if is_instance_valid(roda): roda.queue_free())


func reviver(pos: Vector3) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	estado = "normal"
	golpe = -1.0
	dir = 1
	visual.rotation = Vector3.ZERO
	visual.scale = Vector3.ONE
	_endireitar()
	sacado = 0.0
	_guardando = -1.0
	if em_mao():
		m.arma.reparent(m.corpo, false)
		Personagens.nas_costas(m.arma)
	m.corpo.scale = Vector3.ONE
	m.rosto.expressar(m.rosto.padrao)
	invul = 1.0


func falar(texto: String, segundos := 1.5) -> void:
	fala.text = texto
	_fala_t = segundos
	m.rosto.expressar("susto" if texto.begins_with("!") else "feliz", segundos)
	m.rosto.falar(minf(segundos, 0.3 + texto.length() * 0.06))


func _animar(delta: float) -> void:
	var k := minf(1.0, 14.0 * delta)
	if estado != "morto":
		# de lado, sempre com a mesma face; vira girando (passa de frente pra câmera).
		# Pendurada, o rosto sai da parede e olha mais pra fora.
		var na_parede := estado == "pendurado" or estado == "subindo"
		Personagens.virar(visual, dir, minf(1.0, 12.0 * delta), 0.55 if na_parede else 0.0)
		m.corpo.scale = m.corpo.scale.lerp(Vector3.ONE, minf(1.0, 10.0 * delta))
		_reagir(delta)
	visual.visible = invul <= 0.0 or fmod(invul, 0.16) > 0.06
	var no_chao := is_on_floor()
	var andando := no_chao and absf(velocity.x) > 0.6 and estado == "normal"
	Personagens.animar_pernas(m.pernas, andando, tempo, k)
	if not no_chao and estado == "normal":
		m.pernas[0].rotation.z = lerp(m.pernas[0].rotation.z, 0.5, k)
		m.pernas[1].rotation.z = lerp(m.pernas[1].rotation.z, -0.3, k)
	if estado == "subindo":
		m.pernas[0].rotation.z = lerp(m.pernas[0].rotation.z, 1.2, k)  # joelho pra cima
	var tras := 0.15
	var frente := 0.1  # com o lápis na mão: ponta pra frente, abaixo do rosto
	match estado:
		"pendurado":
			tras = PI * 0.95
			frente = PI * 0.95
		"subindo":
			tras = PI * 0.6
			frente = PI * 0.6
		_:
			if andando:
				tras = -sin(tempo * 16.0) * 0.5
				frente += sin(tempo * 16.0) * (0.15 if em_mao() else 0.5)
			elif not no_chao:
				tras = 2.2 if velocity.y > 0.0 else 1.2
	if _planando and golpe < 0.0:  # planando: braços pra cima segurando o chapéu como guarda-chuva, balançando
		tras = 2.7 + sin(tempo * 10.0) * 0.15
		frente = 2.7 - sin(tempo * 10.0) * 0.15
	if _guardando >= 0.0:  # mão por cima do ombro, encaixando o lápis nas costas
		frente = lerpf(0.1, -2.6, minf(1.0, _guardando / (GUARDAR * 0.7)))
	if golpe >= 0.0:
		# levanta (0-0.06), desce com força (0.06-0.16), volta: o lápis sai de trás da cabeça,
		# passa por cima e termina reto pra frente.
		if golpe < GOLPE_ACERTO.x:
			frente = lerpf(0.1, PI * 0.95, golpe / GOLPE_ACERTO.x)
		elif golpe < 0.16:
			frente = lerpf(PI * 0.95, 0.05, (golpe - GOLPE_ACERTO.x) / (0.16 - GOLPE_ACERTO.x))
		else:
			frente = lerpf(0.05, 0.1, (golpe - 0.16) / (GOLPE_DUR - 0.16))
		m.bracos[1].rotation.z = frente  # golpe é instantâneo, sem suavizar
		m.corpo.rotation.z = -0.15 if golpe > GOLPE_ACERTO.x else 0.1
	else:
		m.bracos[1].rotation.z = lerp_angle(m.bracos[1].rotation.z, frente, k)
		m.corpo.rotation.z = lerp_angle(m.corpo.rotation.z, sin(tempo * 5.0) * 0.12 if _planando else 0.0, k)  # planando: vai e vem no vento
	_empurrando -= delta
	if _empurrando > 0.0 and estado == "normal" and golpe < 0.0:
		# empurrando: os dois braços esticados no desenho, tremendo de força, corpo inclinado pra frente
		var treme := sin(tempo * 38.0) * 0.04
		m.bracos[1].rotation.z = lerp_angle(m.bracos[1].rotation.z, 1.5 + treme, k)
		tras = 1.45 - treme
		m.corpo.rotation.z = lerp_angle(m.corpo.rotation.z, -0.22, k)
	m.bracos[0].rotation.z = lerp_angle(m.bracos[0].rotation.z, tras, k)
	if not andando and estado == "normal":
		m.corpo.position.y = Personagens.CORPO_Y + sin(tempo * 3.0) * 0.008


## Reações: encara inimigo por perto (cara brava), se assusta caindo rápido e,
## parada um tempo, olha em volta. Nunca fica encarando a tela.
func _reagir(delta: float) -> void:
	var ro: Rosto = m.rosto
	var olhar := Vector2(0.0, clampf(velocity.y * 0.06, -0.7, 0.5))
	_parado = _parado + delta if estado == "normal" and velocity.length() < 0.3 else 0.0
	var alvo := _inimigo_perto()
	if alvo:
		olhar.y = clampf((alvo.global_position.y - global_position.y - 0.4) / 2.0, -0.8, 0.8)
		if ro.expressao == ro.padrao:
			ro.expressar("bravo", 0.5)
	elif velocity.y < -11.0 and ro.expressao == ro.padrao:
		ro.expressar("susto", 0.4)
	elif _parado > 2.5:
		olhar = Vector2(sin(_parado * 1.3) * 0.6, 0.25 + sin(_parado * 0.7) * 0.4)
	ro.olhar = olhar


func _inimigo_perto() -> Node3D:
	for r in get_tree().get_nodes_in_group("rabisco"):
		if r.vivo:
			var d: Vector3 = r.global_position - global_position
			if d.x * dir > -0.3 and absf(d.x) < 3.0 and absf(d.y) < 2.0:
				return r
	return null


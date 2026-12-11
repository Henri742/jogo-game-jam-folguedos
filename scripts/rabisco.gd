class_name Rabisco
extends CharacterBody3D
## Inimigo: um bicho que o fuá do Boi deixou arengueiro. Cada `tipo` tem uma variação mais forte:
##   siri / siri_duro            (Lagoa)  anda de lado e belisca; o de casco duro aguenta mais e corre mais
##   calango / calango_vermelho  (Sertão) corre e dá pulinhos; o vermelho pula alto e persegue de longe
##   mandacaru / mandacaru_florido (Sertão) parado, cospe espinho; o florido cospe 3 em leque
## Desenho chapado de arte/2d, claro, tingido pela cor do tipo. Apanha da espada (bastão) e de fita caindo.

## tipo: [vida, velocidade, perseguindo, distância que persegue, pulo, cor, svg, u, âncora, caixa (largura, altura)]
const TIPOS := {
	"siri": [2, 1.6, 2.6, 2.8, 0.0, Color(0.96, 0.5, 0.22), "siri", 0.0057, Vector2(70, 100), Vector2(0.8, 0.55)],
	"siri_duro": [4, 2.2, 3.4, 3.4, 0.0, Color(0.5, 0.42, 0.68), "siri", 0.0062, Vector2(70, 100), Vector2(0.85, 0.6)],
	"calango": [3, 2.4, 4.0, 3.2, 6.0, Color(0.55, 0.8, 0.35), "calango", 0.0065, Vector2(90, 66), Vector2(1.0, 0.45)],
	"calango_vermelho": [3, 2.8, 4.6, 4.5, 9.5, Color(0.92, 0.32, 0.22), "calango", 0.0068, Vector2(90, 66), Vector2(1.0, 0.45)],
	"mandacaru": [3, 0.0, 0.0, 8.0, 0.0, Color(0.45, 0.75, 0.42), "mandacaru", 0.007, Vector2(60, 198), Vector2(0.55, 1.35)],
	"mandacaru_florido": [4, 0.0, 0.0, 9.0, 0.0, Color(0.38, 0.7, 0.4), "mandacaru", 0.0075, Vector2(60, 198), Vector2(0.6, 1.45)],
	# Velho Chico: voa em onda e dá rasante no Chapéu
	"morcego": [2, 1.4, 4.5, 6.0, 0.0, Color(0.55, 0.45, 0.75), "morcego", 0.0055, Vector2(80, 44), Vector2(0.8, 0.45)],
	# subchefes: grandes, aguentam muito, pulam e correm atrás de longe
	"siri_rei": [12, 2.0, 3.4, 11.0, 9.0, Color(0.88, 0.22, 0.2), "siri", 0.0135, Vector2(70, 100), Vector2(1.9, 1.3)],
	"calango_rei": [14, 2.6, 4.4, 14.0, 12.0, Color(0.95, 0.55, 0.1), "calango", 0.0155, Vector2(90, 66), Vector2(2.3, 1.05)],
}
const VIDA_MAX := 3

var main
const CHANCE_CORACAO := 0.2  # de vez em quando o bicho apagado deixa um coração
var tipo := "calango"
var dir := -1.0
var vivo := true
var vida := VIDA_MAX
var t := 0.0
var atordoado := 0.0
var visual := Node3D.new()
var _desenho: Sprite3D
var _dado: Array
var _t_tiro := 1.5
var _t_pulo := 1.0
var _alto := 0.0  # morcego: altura onde ele paira
var _x0 := 0.0


func _ready() -> void:
	add_to_group("rabisco")
	acordado = not tipo.ends_with("_rei")  # subchefe dorme até o Chapéu entrar na arena dele
	collision_layer = 8
	collision_mask = 1 | 4
	_dado = TIPOS[tipo]
	vida = _dado[0]
	var caixa: Vector2 = _dado[9]
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(caixa.x, caixa.y, 0.4)
	cs.shape = bs
	cs.position.y = caixa.y / 2.0
	add_child(cs)
	add_child(visual)
	_desenho = Personagens.desenho(_dado[6], _dado[7], _dado[8], 0.0)
	_desenho.modulate = _dado[5]
	visual.add_child(_desenho)
	if tipo.ends_with("_rei"):  # coroinha de papel em cima do subchefe
		# coroa de pontas na cabeça (a cabeça do calango fica na frente do corpo)
		var onde := Vector2(0.62, 0.62) if tipo == "calango_rei" else Vector2(0.0, 1.26)
		var coroa := Personagens.desenho("coroa", 0.011, Vector2(32, 42), 0.02)
		coroa.position += Vector3(onde.x, onde.y, 0)
		coroa.rotation.z = -0.12 if tipo == "calango_rei" else 0.0
		visual.add_child(coroa)
	_alto = position.y
	_x0 = position.x
	if tipo == "siri_duro":
		visual.add_child(Personagens.desenho("siri_casco", _dado[7], _dado[8], 0.01))
	if tipo == "mandacaru_florido":
		for x in [-0.25, 0.0, 0.25]:  # flores brancas no topo e nos braços
			var f := Personagens.desenho("flor_mandacaru", 0.005, Vector2(30, 46), 0.01)
			f.position = Vector3(x, 1.4 if x == 0.0 else 0.95, 0.01)
			visual.add_child(f)


var acordado := true


func _physics_process(delta: float) -> void:
	if not vivo:
		return
	t += delta
	atordoado -= delta
	var b: Chapeu = main.chapeu
	var dx := b.global_position.x - global_position.x
	if tipo == "morcego":
		_voar(delta, b, dx)
		return
	if not acordado:
		velocity = Vector3(0, velocity.y - 30.0 * delta, 0)
		move_and_slide()
		return
	velocity.y -= 30.0 * delta
	var perto: bool = absf(dx) < _dado[3] and absf(b.global_position.y - global_position.y) < 2.5 and b.estado != "morto"
	if atordoado > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
	elif _dado[1] == 0.0:  # mandacaru: fica plantado e cospe espinho
		velocity.x = 0.0
		_t_tiro -= delta
		if perto and _t_tiro <= 0.0:
			_t_tiro = 2.4
			_cuspir(signf(dx))
	else:
		var vel: float = _dado[1]
		if perto:
			dir = signf(dx) if absf(dx) > 0.1 else dir
			vel = _dado[2]
		elif is_on_wall() or not _chao_a_frente():
			dir = -dir
		velocity.x = dir * vel
		if perto and not _chao_a_frente():
			velocity.x = 0.0
		_t_pulo -= delta
		if _dado[4] > 0.0 and is_on_floor() and _t_pulo <= 0.0:  # calango dá pulinhos
			_t_pulo = randf_range(0.8, 1.6)
			velocity.y = _dado[4] if perto else _dado[4] * 0.6
	move_and_slide()
	position.z = 0.0
	_atropelado()
	if global_position.y < -8.0:
		vivo = false
		queue_free()
		return
	_animar()
	if atordoado <= 0.0:
		_contato(b)


## Morcego: paira em onda; com o Chapéu perto, dá rasante na direção dele e volta pro alto.
func _voar(delta: float, b: Chapeu, dx: float) -> void:
	var perto: bool = absf(dx) < _dado[3] and b.estado != "morto"
	var alvo_y := _alto + sin(t * 2.5) * 0.4
	if atordoado > 0.0:
		velocity = velocity.move_toward(Vector3.ZERO, 12.0 * delta)
	elif perto:
		dir = signf(dx) if absf(dx) > 0.1 else dir
		alvo_y = b.global_position.y + 0.4 if fmod(t, 3.0) < 1.4 else _alto  # rasante e sobe de novo
		velocity.x = dir * _dado[2]
		velocity.y = (alvo_y - global_position.y) * 3.0
	else:
		velocity.x = dir * _dado[1]
		velocity.y = (alvo_y - global_position.y) * 3.0
		if is_on_wall() or absf(global_position.x - _x0) > 3.0:
			dir = signf(_x0 - global_position.x) if absf(global_position.x - _x0) > 3.0 else -dir
	move_and_slide()
	position.z = 0.0
	visual.scale.x = -1.0 if dir < 0.0 else 1.0
	visual.scale.y = 1.0 + sin(t * 18.0) * 0.18  # bate asa
	if atordoado <= 0.0:
		_contato(b)


func _animar() -> void:
	match _dado[6]:
		"calango":  # de lado: espelha pra onde corre, corpo ondula
			visual.scale.x = lerpf(visual.scale.x, -1.0 if dir < 0.0 else 1.0, 0.3)
			visual.rotation.z = sin(t * 18.0) * 0.06
		"siri":  # de frente: anda de lado bamboleando, abrindo e fechando as garras
			visual.rotation.z = sin(t * 14.0) * 0.12
			visual.position.y = absf(sin(t * 14.0)) * 0.05
		_:  # mandacaru respira devagar; antes de cuspir, incha
			var incha := 0.12 if _t_tiro < 0.35 else 0.0
			visual.scale = visual.scale.lerp(Vector3(1.0 + incha, 1.0 + sin(t * 2.0) * 0.03 - incha * 0.5, 1.0), 0.2)


func _cuspir(lado: float) -> void:
	var angulos := [0.0] if tipo == "mandacaru" else [-0.35, 0.0, 0.35]
	for a in angulos:
		var e := Espinho.new()
		e.main = main
		e.velocidade = Vector3(cos(a) * lado, sin(a) + 0.15, 0) * 7.0
		main.add_child(e)
		e.global_position = global_position + Vector3(lado * 0.35, 0.9, 0.05)
	Musica.sfx("traco", 0.2)


func _chao_a_frente() -> bool:
	var o := global_position + Vector3(dir * 0.5, 0.2, 0)
	var q := PhysicsRayQueryParameters3D.create(o, o + Vector3(0, -0.6, 0), 1 | 4)
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Fita caindo em cima machuca.
func _atropelado() -> void:
	for i in get_slide_collision_count():
		var o := get_slide_collision(i).get_collider()
		if o is RigidBody3D and o.linear_velocity.length() > 4.0:
			levar_golpe(1, signf(o.linear_velocity.x) if absf(o.linear_velocity.x) > 0.1 else -dir)
			return


func _contato(b: Chapeu) -> void:
	var caixa: Vector2 = _dado[9]
	var dx := b.global_position.x - global_position.x
	var dy := b.global_position.y - global_position.y
	if absf(dx) > caixa.x / 2.0 + 0.25 or dy > caixa.y + 0.2 or dy < -1.0 or b.estado == "morto":
		return
	if b.velocity.y < -1.0 and dy > caixa.y * 0.6 and _dado[1] > 0.0:  # caiu em cima (no mandacaru, espeta)
		b.quicar()
		levar_golpe(1, signf(dx) * -1.0)
	else:
		b.dano(global_position.x)


func levar_golpe(dano: int, de_lado: float) -> void:
	if not vivo or atordoado > 0.25:
		return
	vida -= dano
	atordoado = 0.5
	velocity = Vector3(de_lado * (0.0 if _dado[1] == 0.0 else 6.0), 0.0 if _dado[1] == 0.0 else 5.0, 0)
	_farelos(10)
	if vida <= 0:
		if randf() < CHANCE_CORACAO and not tipo.ends_with("_rei"):
			main.soltar_coracao(global_position + Vector3(0, 0.6, 0))
		apagar()
		return
	Musica.sfx("acerto")
	_desenho.modulate = Color.WHITE  # pisca branco e volta pra cor
	create_tween().tween_property(_desenho, "modulate", _dado[5], 0.3)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3(1.3, 0.75, 1.0), 0.06)
	tw.tween_property(self, "scale", Vector3.ONE, 0.15)


func _farelos(quantos: int) -> void:
	var farelos := CPUParticles3D.new()
	var cubinho := BoxMesh.new()
	cubinho.size = Vector3(0.1, 0.04, 0.01)
	cubinho.material = Modelos.mat(Tema.FITAS.pick_random())
	farelos.mesh = cubinho
	farelos.amount = quantos
	farelos.lifetime = 0.8
	farelos.one_shot = true
	farelos.explosiveness = 1.0
	farelos.direction = Vector3.UP
	farelos.spread = 75.0
	farelos.initial_velocity_min = 2.0
	farelos.initial_velocity_max = 5.0
	farelos.gravity = Vector3(0, -14, 0)
	main.add_child(farelos)
	farelos.global_position = global_position + Vector3(0, 0.5, 0)
	farelos.emitting = true
	get_tree().create_timer(1.5).timeout.connect(farelos.queue_free)


func apagar() -> void:
	vivo = false
	collision_layer = 0
	Musica.sfx("poof")
	_farelos(24)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3(1.4, 0.05, 1.0), 0.25)
	tw.tween_callback(queue_free)

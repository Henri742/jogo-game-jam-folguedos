class_name Espinho
extends Node3D
## Espinho cuspido pelo mandacaru: voa reto (com um tiquinho de gravidade), espeta o Chapéu e some
## ao bater no chão, numa parede ou depois de uns segundos.

var main
var velocidade := Vector3.ZERO
var _vida := 3.0


func _ready() -> void:
	add_child(Personagens.desenho("espinho", 0.008, Vector2(20, 6), 0.0))


func _physics_process(delta: float) -> void:
	_vida -= delta
	velocidade.y -= 4.0 * delta
	global_position += velocidade * delta
	rotation.z = atan2(velocidade.y, velocidade.x) + PI  # a ponta (lado esquerdo do desenho) vai na frente
	var b: Borracha = main.borracha
	var d := b.global_position + Vector3(0, 0.5, 0) - global_position
	if absf(d.x) < 0.3 and absf(d.y) < 0.5 and b.estado != "morto":
		b.dano(global_position.x)
		queue_free()
		return
	var q := PhysicsPointQueryParameters3D.new()
	q.position = global_position
	q.collision_mask = 1 | 4
	if _vida <= 0.0 or not get_world_3d().direct_space_state.intersect_point(q, 1).is_empty():
		queue_free()

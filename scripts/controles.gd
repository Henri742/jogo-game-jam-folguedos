extends Node
## Autoload "Controles": cria as ações de entrada e descobre qual ícone mostrar
## (teclado, Xbox ou PS) pelo último dispositivo usado.

signal mudou
signal generico_detectado

enum Tipo { TECLADO, XBOX, PS }

var tipo: int = Tipo.TECLADO
var usando_controle := false
var preferencia_generico: int = -1  # -1 = jogador ainda não escolheu
var ultimo_dispositivo := 0
var _empurrado := {}  # [aparelho, eixo] -> o analógico já está empurrado (só conta de novo depois de voltar ao meio)
var _eixo_antes := {}


## Analógico nos menus: um passo por empurrada. Só a primeira vez que passa de 0.6 conta; precisa voltar
## pra perto do meio (< 0.3) pra contar de novo (senão cada tremidinha do eixo andava um item).
func empurrou(e: InputEventJoypadMotion) -> bool:
	var k := Vector2i(e.device, e.axis)
	if absf(e.axis_value) < 0.3:
		_empurrado.erase(k)
		return false
	if absf(e.axis_value) > 0.6 and not _empurrado.has(k):
		_empurrado[k] = true
		return true
	return false


## O mesmo para quem lê o eixo em _process: devolve -1/0/1 só no instante da empurrada.
func passo_eixo(chave: String, v: float) -> int:
	var antes: int = _eixo_antes.get(chave, 0)
	var agora := antes
	if absf(v) < 0.3:
		agora = 0
	elif absf(v) > 0.6:
		agora = int(signf(v))
	_eixo_antes[chave] = agora
	return agora if agora != antes else 0


func _ready() -> void:
	Input.set_custom_mouse_cursor(load("res://arte/2d/cursor.svg"), Input.CURSOR_ARROW, Vector2(3, 3))  # setinha de xilogravura
	process_mode = Node.PROCESS_MODE_ALWAYS
	_acao("esquerda", [KEY_A, KEY_LEFT], [], [[JOY_AXIS_LEFT_X, -1.0]], [JOY_BUTTON_DPAD_LEFT])
	_acao("direita", [KEY_D, KEY_RIGHT], [], [[JOY_AXIS_LEFT_X, 1.0]], [JOY_BUTTON_DPAD_RIGHT])
	_acao("cima", [KEY_W, KEY_UP], [], [[JOY_AXIS_LEFT_Y, -1.0]], [JOY_BUTTON_DPAD_UP])
	_acao("baixo", [KEY_S, KEY_DOWN], [], [[JOY_AXIS_LEFT_Y, 1.0]], [JOY_BUTTON_DPAD_DOWN])
	_acao("pular", [KEY_SPACE], [], [], [JOY_BUTTON_A])
	_acao("atacar", [], [MOUSE_BUTTON_LEFT], [], [JOY_BUTTON_X])
	_acao("desenhar", [], [MOUSE_BUTTON_RIGHT], [[JOY_AXIS_TRIGGER_RIGHT, 1.0]], [])
	_acao("rascunho", [KEY_Q], [], [[JOY_AXIS_TRIGGER_LEFT, 1.0]], [])
	_acao("caneta_esq", [], [], [[JOY_AXIS_RIGHT_X, -1.0]], [])
	_acao("caneta_dir", [], [], [[JOY_AXIS_RIGHT_X, 1.0]], [])
	_acao("caneta_cima", [], [], [[JOY_AXIS_RIGHT_Y, -1.0]], [])
	_acao("caneta_baixo", [], [], [[JOY_AXIS_RIGHT_Y, 1.0]], [])
	_acao("sugar", [KEY_E], [MOUSE_BUTTON_MIDDLE], [], [JOY_BUTTON_LEFT_SHOULDER])
	_acao("empurrar", [KEY_SHIFT], [], [], [JOY_BUTTON_B])
	_acao("pausa", [KEY_ESCAPE], [], [], [JOY_BUTTON_START])
	# o Godot 4.7 não liga botão de controle em confirmar/voltar dos menus: A confirma, B volta
	for par in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var e := InputEventJoypadButton.new()
		e.button_index = par[1]
		InputMap.action_add_event(par[0], e)
	Input.joy_connection_changed.connect(_on_conexao)


func _acao(nome: String, teclas: Array, mouse: Array, eixos: Array, botoes: Array) -> void:
	if not InputMap.has_action(nome):
		InputMap.add_action(nome, 0.25)
	for k in teclas:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(nome, e)
	for m in mouse:
		var e := InputEventMouseButton.new()
		e.button_index = m
		InputMap.action_add_event(nome, e)
	for a in eixos:
		var e := InputEventJoypadMotion.new()
		e.axis = a[0]
		e.axis_value = a[1]
		InputMap.action_add_event(nome, e)
	for b in botoes:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		InputMap.action_add_event(nome, e)


func _input(e: InputEvent) -> void:
	if e is InputEventKey or e is InputEventMouseButton or (e is InputEventMouseMotion and e.relative.length() > 3.0):
		_definir(Tipo.TECLADO, false)
	elif e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.5):
		ultimo_dispositivo = e.device
		_definir(tipo_do_controle(e.device), true)


func _on_conexao(dispositivo: int, conectado: bool) -> void:
	if conectado:
		ultimo_dispositivo = dispositivo
		_definir(tipo_do_controle(dispositivo), true)


func _definir(t: int, controle: bool) -> void:
	if t == tipo and controle == usando_controle:
		return
	tipo = t
	usando_controle = controle
	mudou.emit()


func tipo_do_controle(dispositivo: int) -> int:
	var info := Input.get_joy_info(dispositivo)
	var r := tipo_por_nome(Input.get_joy_name(dispositivo), int(info.get("vendor_id", 0)))
	if r != -1:
		return r
	if preferencia_generico == -1:
		preferencia_generico = Tipo.XBOX
		generico_detectado.emit()
	return preferencia_generico


## -1 = genérico (não deu pra saber pelo nome nem pelo fabricante).
static func tipo_por_nome(nome: String, fabricante := 0) -> int:
	if fabricante == 0x045E:
		return Tipo.XBOX
	if fabricante == 0x054C:
		return Tipo.PS
	var n := nome.to_lower()
	for k in ["xbox", "xinput", "x-box", "microsoft"]:
		if k in n:
			return Tipo.XBOX
	for k in ["playstation", "ps3", "ps4", "ps5", "dualshock", "dualsense", "sony", "wireless controller"]:
		if k in n:
			return Tipo.PS
	return -1


func escolher_generico(t: int) -> void:
	preferencia_generico = t
	if usando_controle:
		var info := Input.get_joy_info(ultimo_dispositivo)
		if tipo_por_nome(Input.get_joy_name(ultimo_dispositivo), int(info.get("vendor_id", 0))) == -1:
			tipo = t
	mudou.emit()

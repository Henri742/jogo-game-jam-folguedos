class_name Acess
## Opções de acessibilidade (todas desligadas por padrão), no menu de pausa. Ficam salvas em user://.

const ARQUIVO := "user://acessibilidade.cfg"
const OPCOES := [
	["tremor", "Tela tremendo nos pisões"],
	["sem_dano", "Modo ajuda: bicho não tira coração"],
	["lento", "Jogo mais devagar (75%)"],
	["dicas_longas", "Dicas ficam mais tempo na tela"],
	["simbolos", "Símbolos nas cores do quebra-cabeça"],
]
const DALTONISMO := ["Daltonismo: desligado", "Protanopia (vermelho)", "Deuteranopia (verde)", "Tritanopia (azul)"]
const SIMBOLOS := ["●", "▲", "■", "★"]  # um por cor do Cordao (vermelho, azul, amarelo, verde)

static var tremor := true
static var sem_dano := false
static var lento := false
static var dicas_longas := false
static var simbolos := false
static var daltonismo := 0  # índice em DALTONISMO; o filtro de tela fica em main (_filtro_cor)
static var _carregado := false


static func carregar() -> void:
	if _carregado:
		return
	_carregado = true
	var cf := ConfigFile.new()
	if cf.load(ARQUIVO) != OK:
		return
	daltonismo = cf.get_value("acess", "daltonismo", 0)
	for o in OPCOES:
		definir(o[0], cf.get_value("acess", o[0], obter(o[0])), false)


static func obter(nome: String) -> bool:
	match nome:
		"tremor": return tremor
		"sem_dano": return sem_dano
		"lento": return lento
		"dicas_longas": return dicas_longas
		_: return simbolos


static func definir(nome: String, valor: bool, gravar := true) -> void:
	match nome:
		"tremor": tremor = valor
		"sem_dano": sem_dano = valor
		"lento": lento = valor
		"dicas_longas": dicas_longas = valor
		_: simbolos = valor
	Engine.time_scale = velocidade()
	if gravar:
		var cf := ConfigFile.new()
		for o in OPCOES:
			cf.set_value("acess", o[0], obter(o[0]))
		cf.set_value("acess", "daltonismo", daltonismo)
		cf.save(ARQUIVO)


static func velocidade() -> float:
	return 0.75 if lento else 1.0

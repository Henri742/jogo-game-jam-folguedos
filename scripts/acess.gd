class_name Acess
## Opções de acessibilidade, na capa (antes de começar) e no menu de pausa. Ficam salvas em user://.
## O filtro de tela (brilho e daltonismo) é o autoload Tela.

const ARQUIVO := "user://acessibilidade.cfg"
const FONTES := ["Normal", "Grande", "Enorme"]
const ESCALAS := [1.0, 1.25, 1.5]
const DALTONISMO := ["Desligado", "Protanopia (vermelho)", "Deuteranopia (verde)", "Tritanopia (azul)"]
const DURACAO_LEGENDA := 4.0  # segundos que a legenda de som fica na tela

static var fonte := 0           # índice em FONTES
static var brilho := 1.0        # 0.6 .. 1.4
static var legendas := false
static var daltonismo := 0      # índice em DALTONISMO
static var tremor := true
static var sem_dano := false    # modo ajuda: bicho não tira coração
static var dicas_longas := false
static var camera_suave := true  # câmera com arrasto (desligado = presa no Chapéu, sem rastro na tela)
static var gravura := true       # contorno de tinta de xilogravura na tela toda
static var _carregado := false

const NOMES := ["fonte", "brilho", "legendas", "daltonismo", "tremor", "sem_dano", "dicas_longas", "camera_suave", "gravura"]


static func existe() -> bool:
	return FileAccess.file_exists(ARQUIVO)


static func carregar() -> void:
	if _carregado:
		return
	_carregado = true
	var cf := ConfigFile.new()
	if cf.load(ARQUIVO) != OK:
		return
	for n in NOMES:
		definir(n, cf.get_value("acess", n, obter(n)), false)


static func obter(nome: String) -> Variant:
	match nome:
		"fonte": return fonte
		"brilho": return brilho
		"legendas": return legendas
		"daltonismo": return daltonismo
		"tremor": return tremor
		"sem_dano": return sem_dano
		"camera_suave": return camera_suave
		"gravura": return gravura
		_: return dicas_longas


static func definir(nome: String, valor: Variant, gravar := true) -> void:
	match nome:
		"fonte": fonte = clampi(int(valor), 0, FONTES.size() - 1)
		"brilho": brilho = clampf(float(valor), 0.6, 1.4)
		"legendas": legendas = bool(valor)
		"daltonismo": daltonismo = clampi(int(valor), 0, DALTONISMO.size() - 1)
		"tremor": tremor = bool(valor)
		"sem_dano": sem_dano = bool(valor)
		"camera_suave": camera_suave = bool(valor)
		"gravura": gravura = bool(valor)
		_: dicas_longas = bool(valor)
	if gravar:
		var cf := ConfigFile.new()
		for n in NOMES:
			cf.set_value("acess", n, obter(n))
		cf.save(ARQUIVO)


## Multiplica o tamanho dos textos do jogo (Tamanho da letra).
static func escala() -> float:
	return ESCALAS[fonte]

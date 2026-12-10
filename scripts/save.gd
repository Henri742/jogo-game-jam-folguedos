class_name Save
## Jogo salvo em disco (user://save.json), gravado a cada checkpoint.
## A capa escolhe: Novo jogo apaga, Continuar carrega. Guarda só o que vale a pena guardar entre sessões:
## checkpoint, moedas, habilidades, compras da lojinha, colecionáveis pegos, subchefes e desafios vencidos.

const VERSAO := 1
const ESPACOS := 3

static var slot := 0
static var carregar_ao_entrar := false  # a capa liga isso em "Continuar" / "Carregar"


static func arquivo(s := -1) -> String:
	return "user://save_%d.json" % (slot if s < 0 else s)


static func existe(s := -1) -> bool:
	return FileAccess.file_exists(arquivo(s))


## Espaço jogado por último (pra "Continuar"); -1 se não tem nenhum.
static func ultimo() -> int:
	var melhor := -1
	var t := 0
	for s in ESPACOS:
		if existe(s) and FileAccess.get_modified_time(arquivo(s)) >= t:
			t = FileAccess.get_modified_time(arquivo(s))
			melhor = s
	return melhor


static func ler(s := -1) -> Dictionary:
	var f := FileAccess.open(arquivo(s), FileAccess.READ)
	if f == null:
		return {}
	var d: Variant = JSON.parse_string(f.get_as_text())
	if not d is Dictionary or int(d.get("versao", 0)) != VERSAO:
		return {}  # save de versão antiga: começa do zero em vez de quebrar
	return d


static func gravar(main) -> void:
	var pegos := []
	for i in main.coletaveis.size():
		if not main.coletaveis[i].ativo and not main.coletaveis[i].tipo in ["mola", "tubo"]:
			pegos.append(i)
	var d := {"versao": VERSAO, "checkpoint": main.checkpoint_i, "estrelas": main.estrelas, "medalhas": main.medalhas,
		"habilidades": main.habilidades.keys(), "pegos": pegos, "subchefes": main._sub_estado.map(func(e): return 2 if e == 2 else 0),
		"enigmas": main.enigmas_feitos.keys(), "loja": {"compradas": main.loja.compradas.keys(), "vestida": main.loja.vestida,
		"cordeis": main.loja.cordeis.keys(), "carreteis": main.loja.carreteis}, "loja_vista": main._loja_vista,
		"mundo": main._mundo_visto}
	var f := FileAccess.open(arquivo(), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))


static func resumo(s: int) -> String:
	var d := ler(s)
	if d.is_empty():
		return "Jogo %d: vazio" % (s + 1)
	var m: int = clampi(int(d.mundo), 0, NOMES_MUNDO.size() - 1)
	return "Jogo %d: %s, %d espelhinhos, %d medalhas" % [s + 1, NOMES_MUNDO[m], int(d.estrelas), int(d.medalhas)]


const NOMES_MUNDO := ["Lagoa Mundaú", "Sertão", "Velho Chico"]

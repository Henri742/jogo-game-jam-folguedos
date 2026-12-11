class_name Config
## Itens do menu de Configurações (capa e pausa) e a referência de brilho.

static func _acess(texto: String, nome: String, tipo: String, extra := {}) -> Dictionary:
	var it := {"texto": texto, "tipo": tipo, "obter": func(): return Acess.obter(nome),
		"definir": func(v): Acess.definir(nome, v)}
	it.merge(extra)
	return it


## `com_som`: a pausa e a capa mostram música/efeitos; a tela de antes de começar não precisa.
static func itens(fechar: Callable, texto_fechar := "Voltar", com_som := true) -> Array:
	var l: Array = []
	if com_som:
		l.append({"texto": "Música", "tipo": "faixa", "min": 0.0, "max": 1.0, "passo": 0.1,
			"obter": func(): return Musica.vol_musica, "definir": func(v): Musica.definir_volumes(v, Musica.vol_efeitos)})
		l.append({"texto": "Efeitos", "tipo": "faixa", "min": 0.0, "max": 1.0, "passo": 0.1,
			"obter": func(): return Musica.vol_efeitos, "definir": func(v): Musica.definir_volumes(Musica.vol_musica, v)})
	l.append(_acess("Tamanho da letra", "fonte", "lista", {"opcoes": Acess.FONTES}))
	l.append(_acess("Brilho", "brilho", "faixa", {"min": 0.6, "max": 1.4, "passo": 0.05, "brilho": true}))
	l.append(_acess("Legendas dos sons", "legendas", "liga"))
	l.append(_acess("Daltonismo", "daltonismo", "lista", {"opcoes": Acess.DALTONISMO}))
	l.append(_acess("Tela tremendo", "tremor", "liga"))
	l.append(_acess("Câmera com arrasto (movimento)", "camera_suave", "liga"))
	l.append(_acess("Traço de xilogravura", "gravura", "liga"))
	l.append(_acess("Modo ajuda (sem dano)", "sem_dano", "liga"))
	l.append(_acess("Dicas ficam mais tempo", "dicas_longas", "liga"))
	l.append({"texto": "Ícones do controle genérico", "tipo": "lista", "opcoes": ["Xbox", "PlayStation"],
		"obter": func(): return 1 if Controles.preferencia_generico == Controles.Tipo.PS else 0,
		"definir": func(v): Controles.escolher_generico(Controles.Tipo.PS if v == 1 else Controles.Tipo.XBOX)})
	l.append({"texto": texto_fechar, "tipo": "acao", "acao": fechar})
	return l


## Do lado do menu, quando "Brilho" está escolhido: um sol quase preto num quadrado preto.
## Brilho certo = o sol aparece só de leve.
static func referencia_brilho(ci: CanvasItem, it: Dictionary, painel: Rect2) -> void:
	if not it.get("brilho", false):
		return
	var r := Rect2(painel.end.x + 20, 230, 230, 260)
	Cordel.papel(ci, r)
	var q := Rect2(r.position + Vector2(35, 35), Vector2(160, 140))
	ci.draw_rect(q, Color.BLACK)
	var c := q.get_center()
	var cor := Color(0.07, 0.07, 0.07)  # quase preto: some se o brilho está baixo demais
	ci.draw_circle(c, 26, cor)
	for k in 8:
		var a := k * TAU / 8.0
		ci.draw_line(c + Vector2.from_angle(a) * 34, c + Vector2.from_angle(a) * 52, cor, 6.0)
	ci.draw_multiline_string(Cordel.texto_fonte, r.position + Vector2(20, 200), "Ajuste até o sol aparecer só de leve.",
		HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 40, 18, -1, Cordel.TINTA)

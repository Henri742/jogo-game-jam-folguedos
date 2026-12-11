extends SceneTree
## Gera os recortes (PNG com fundo transparente) que a abertura 3D do Blender usa (arte/gerar_abertura_festa.py).
## Rodar com janela (precisa renderizar):  godot --path . --script res://tools/recortes.gd

const PASTA := "res://arte/abertura_recortes/"
const SVGS := ["barraca", "fogueira", "coqueiro", "pastorinha_mestra", "pastorinha_contra", "palafita", "jangada"]


func _init() -> void:
	for n in SVGS:
		var img := Image.new()
		img.load_svg_from_string(FileAccess.get_file_as_string("res://arte/2d/%s.svg" % n), 4.0)
		img.save_png(PASTA + n + ".png")
	_personagens.call_deferred()


func _personagens() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(2000, 2000)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.position = Vector3(0, 1.1, 10)
	vp.add_child(cam)
	var luz := DirectionalLight3D.new()
	vp.add_child(luz)
	for p in [["chapeu", "feliz", 1.9], ["chapeu_susto", "susto", 1.9], ["chapeu_parado", "", 1.9], ["boi", "risada", 1.6],
			["boi_feliz", "feliz", 1.6], ["boi_susto", "susto", 1.6]]:
		var d: Dictionary
		if p[0] == "chapeu_parado":  # só o chapéu, sem vida: o que fica na cabeça do Boi
			d = Personagens.borracha(false)
		else:
			d = Personagens.borracha() if p[0].begins_with("chapeu") else Personagens.apontador()
		cam.size = p[2]
		cam.position.y = p[2] * 0.5 - 0.1
		vp.add_child(d.raiz)
		for k in 8:
			if d.rosto:
				d.rosto.expressar(p[1], 99.0)
			await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img = img.get_region(img.get_used_rect())  # só a figura, sem sobra
		if p[0] == "chapeu_parado":  # só a copa vermelha: corta onde começa a faixa amarela (a "encarnação")
			for y in img.get_height():
				var amarelos := 0
				for x in range(0, img.get_width(), 3):
					var c := img.get_pixel(x, y)
					if c.a > 0.5 and c.r > 0.8 and c.g > 0.6 and c.b < 0.35:
						amarelos += 1
				if amarelos * 3 > img.get_width() * 0.5:
					img = img.get_region(Rect2i(0, 0, img.get_width(), maxi(1, y - 3)))
					break
		img.save_png(PASTA + p[0] + ".png")
		d.raiz.queue_free()
		await process_frame
	print("recortes ok")
	quit()

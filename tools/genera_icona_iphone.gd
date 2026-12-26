extends SceneTree

## Disegna l'icona dell'app vera per iPhone (tappa 22) da `icon.svg`: 1024 pixel, **piena fino all'angolo**. Gli angoli li
## taglia iOS, e un'icona trasparente li farebbe riempire a chi esporta; e Godot, senza questa, ingrandirebbe quella da 128.
## Sta in `tools/`, che non entra né nella pagina né nell'app: la legge solo l'esportazione. Si rilancia se cambia `icon.svg`.
##
## Uso:  godot --headless --path . -s tools/genera_icona_iphone.gd

func _initialize() -> void:
	var svg := FileAccess.get_file_as_string("res://icon.svg").replace(" rx=\"28\"", "")
	var immagine := Image.new()
	if svg.is_empty() or immagine.load_svg_from_string(svg, 8.0) != OK:
		push_error("icon.svg non si disegna")
		quit(1)
		return
	immagine.convert(Image.FORMAT_RGB8)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/iphone"))
	immagine.save_png("res://tools/iphone/icona_1024.png")
	print("icona ", immagine.get_size())
	quit()

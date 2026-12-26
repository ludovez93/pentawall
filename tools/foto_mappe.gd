extends SceneTree

## Attrezzo di lavorazione: **scatta le foto delle mappe per la Home** (tappa 18, passo 6), dentro l'arena
## vera: il fondo dietro al personaggio e la carta della scelta. Si rilancia ogni volta che una mappa cambia
## vestito, poi si importa.
##
## Vuole la finestra:
##   godot --path . --resolution 640x360 -s tools/foto_mappe.gd -- mappa=piana
##   godot --headless --path . --import
## Con `cartella=<dove>` scrive lì, in PNG, senza toccare il gioco.

## `pedana`: dove sta il personaggio, sul pavimento, e `giro` da che parte lo guarda la camera (gradi).
## `da`, `a`, `campo`: la camera della carta.
const VISTE := {
	"palestra": {"pedana": Vector3(-28.0, 3.5, 27.5), "giro": 295.0,
			"da": Vector3(24, 15, -22), "a": Vector3(-3, 1, 2), "campo": 46.0},
	"piana": {"pedana": Vector3(-35.5, 0.0, 21.0), "giro": 305.0,
			"da": Vector3(26, 18, 30), "a": Vector3(-4, 3, 0), "campo": 46.0},
	"alta": {"pedana": Vector3(49.5, 4.0, 26.5), "giro": 70.0,
			"da": Vector3(24, 18, 18), "a": Vector3(-20, 8, 8), "campo": 42.0},
	"paese": {"pedana": Vector3(3.4, 0.0, 12.4), "giro": 6.0,
			"da": Vector3(11.5, 8.6, 14.6), "a": Vector3(-1.5, 3.4, -6), "campo": 50.0},
}
const MISURA_CARTA := Vector2i(768, 512)
const QUALITA := 0.86

var _sala: SubViewport
var _camera: Camera3D
var _cartella := ""


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Arena.mappa = Mappe.da_riga()
	for a in Mappe.argomenti():
		if a.begins_with("cartella="):
			_cartella = a.trim_prefix("cartella=")
	if not VISTE.has(Arena.mappa):
		printerr("«%s» non ha le sue viste: vanno aggiunte a VISTE" % Arena.mappa)
		quit(1)
		return
	Arena.modo_partita = false
	Modalita._scelta = Modalita.SCONTRO
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	await _riposa(60)
	# Si fotografa da fuori dalle celle di chi gioca: tutto acceso, dischi compresi, nessuno in campo e
	# niente sfere, che da vicino portano la loro scritta.
	var vista := arena.get_node_or_null("vista") as Vista
	if vista != null:
		vista.process_mode = Node.PROCESS_MODE_DISABLED
		vista.mostra(vista.tutti())
	for disco in arena.bersagli_bonus():
		disco.riparti()
	arena.giocatore().visible = false
	(arena.get("_potenziamenti") as Node3D).visible = false

	_sala = SubViewport.new()
	_sala.world_3d = root.world_3d
	_sala.msaa_3d = Viewport.MSAA_8X
	_sala.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_sala)
	_camera = Camera3D.new()
	_sala.add_child(_camera)
	_camera.current = true

	var v: Dictionary = VISTE[Arena.mappa]
	var pedana := Transform3D(Basis(Vector3.UP, deg_to_rad(v["giro"])), v["pedana"])
	await _scatta(Fondale.foto(Arena.mappa), Fondale.MISURA_FOTO, pedana * Fondale.OCCHIO,
			pedana * Fondale.GUARDA, Fondale.CAMPO_FOTO)
	await _scatta(Fondale.carta(Arena.mappa), MISURA_CARTA, v["da"], v["a"], v["campo"])
	quit()


## Si disegna al doppio e si riduce: i bordi vengono puliti anche dove l'antialias non arriva.
func _scatta(file: String, misura: Vector2i, da: Vector3, a: Vector3, campo: float) -> void:
	_sala.size = misura * 2
	_camera.fov = campo
	_camera.look_at_from_position(da, a)
	await _riposa(10)
	await RenderingServer.frame_post_draw
	var immagine := _sala.get_texture().get_image()
	immagine.convert(Image.FORMAT_RGB8)
	immagine.resize(misura.x, misura.y, Image.INTERPOLATE_LANCZOS)
	if _cartella != "":
		file = "%s/%s.png" % [_cartella, file.get_file().get_basename()]
		immagine.save_png(file)
	else:
		DirAccess.make_dir_recursive_absolute(Fondale.CARTELLA)
		immagine.save_webp(file, true, QUALITA)
	print("%s: %d KB" % [file, FileAccess.get_file_as_bytes(file).size() / 1024])


func _riposa(fotogrammi: int) -> void:
	for i in fotogrammi:
		await process_frame

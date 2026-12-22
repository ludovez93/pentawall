extends SceneTree

## Attrezzo di lavorazione: **schivata, tacche e pillola** (tappa 15, blocchi B e C) nel
## PARCO GONFIABILE, a misura di telefono. La partita è vera, gli avversari sono messi a mano.
##   godot --path . --resolution 1280x585 --fixed-fps 30 -s tools/scatti_duello.gd
## Escono `scatti/D15-<n>-<cosa>.png`.

const POSTO := Vector3(-18.5, 0.05, -11.0)
const GIRO := 50.0

var _arena: Arena
var _tu: Giocatore


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Aspetto._scelta = Aspetto.GONFIABILE
	Arena.modo_partita = true
	_arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(_arena)
	root.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	root.scaling_3d_scale = 0.65
	while _arena.giocatore() == null or _arena.avversari().size() < 5 or _arena.conto_alla_rovescia() > 0.0:
		await process_frame
	_tu = _arena.giocatore()
	var comandi: Comandi = _tu.comandi
	var bot := _arena.avversari()
	for uno in bot:
		uno.set_physics_process(false)
		uno.global_position = Vector3(0, -60, 0)
	_arena.set("_prossima_riscelta", INF)
	_metti(_tu, 0.0, 0.0)
	_tu.punta(GIRO, -9.0)
	_metti(bot[0], 7.0, -2.2)
	_metti(bot[1], 9.0, 2.0)
	_metti(bot[2], 15.0, -5.0)
	await _riposa(75)

	# Il duello: chi è intero, chi ha perso una tacca, chi ne ha una sola.
	_colpo(bot[1], bot[2])
	_colpo(bot[2], bot[0])
	_colpo(bot[2], bot[0])
	await _riposa(50)
	await _scatta("1-tacche")

	# Il colpo a segno: il lampo della tacca, i punti.
	bot[0].set("_immunita", 0.0)
	_tu.call("_su_colpo", bot[0], bot[0].global_position + Vector3(0, 1.0, 0), Vector3.BACK, 0)
	await _riposa(2)
	await _scatta("2-lampo")
	await _riposa(8)
	await _scatta("3-punti")

	# La schivata a metà balzo, con l'ultima tacca.
	await _riposa(40)
	_colpo(_tu, bot[1])
	_colpo(_tu, bot[1])
	_metti(_tu, 0.0, 0.0)
	_tu.schiva()
	await _riposa(5)
	await _scatta("4-schivata")
	await _riposa(12)
	await _scatta("5-ricarica")

	# Le pillole, da vicino e a quindici metri.
	comandi.annuncia("")
	_metti(_tu, 0.0, 0.0)
	_arena.pillole().lascia(_dove(4.5, 1.6), 100)
	_arena.pillole().lascia(_dove(8.5, -0.8), 50)
	_arena.pillole().lascia(_dove(15.0, 3.0), 75)
	await _riposa(30)
	await _scatta("6-pillole")
	_metti(_tu, 4.5, 1.6)
	await _riposa(6)
	await _scatta("7-presa")
	quit()


func _dove(avanti: float, destra: float) -> Vector3:
	var a := deg_to_rad(GIRO)
	return POSTO + Vector3(-sin(a), 0, -cos(a)) * avanti + Vector3(cos(a), 0, -sin(a)) * destra


func _metti(chi: Node3D, avanti: float, destra: float) -> void:
	chi.global_position = _dove(avanti, destra)
	chi.set("velocity", Vector3.ZERO)


func _colpo(chi: Node3D, da: Node3D) -> void:
	chi.set("_immunita", 0.0)
	chi.call("incassa", 0, da)


func _riposa(quanti: int) -> void:
	for i in quanti:
		await process_frame


func _scatta(nome: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://scatti/D15-%s.png" % nome)

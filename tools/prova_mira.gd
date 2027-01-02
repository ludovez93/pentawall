extends SceneTree

## Collaudo dell'**aiuto alla mira** (tappa 15, blocco A).
##
## Il giocatore vero, in una stanza vuota, con un avversario «facile» che gli gira intorno.
## Il pollice è finto ma onesto: sa solo quello che si vede sullo schermo. Con l'aiuto acceso
## trascina verso il segno, spento verso il corpo dell'avversario; in tutti e due i casi
## trema, e corregge al più quanto un pollice vero in un fotogramma.
##
## Uso:  godot --headless --fixed-fps 60 --path . -s tools/prova_mira.gd

const SECONDI := 75.0
const TREMITO := 5.0            ## punti della tela, a ogni correzione
const PASSO := 28.0             ## punti della tela per fotogramma, come `prova_pilotato`
const ZONA := 0.045             ## radianti dal punto voluto sotto cui si preme FUOCO

class Pollice extends Node:
	var mira := Vector2.ZERO
	var fuoco := false
	func mira_consumata() -> Vector2:
		var m := mira
		mira = Vector2.ZERO
		return m
	func fuoco_richiesto() -> bool:
		var f := fuoco
		fuoco = false
		return f
	func salto_richiesto() -> bool:
		return false
	func movimento() -> Vector2:
		return Vector2.ZERO

var _errori := 0
var _tu: Giocatore
var _lui: Avversario
var _pollice := Pollice.new()
var _tiri := 0
var _segno := 0


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	seed(15)
	# L'aiuto si misura col colpo preciso, uno alla volta: dall'anca, a raffica, il dardo scarta apposta (`prova_sparo`).
	Preferenze.usa("user://prova_mira_%d.cfg" % OS.get_process_id())
	Preferenze.scrivi("sparo", "uno")
	await process_frame
	var piano := StaticBody3D.new()
	piano.collision_layer = Strati.OSTACOLO
	var forma := CollisionShape3D.new()
	var scatola := BoxShape3D.new()
	scatola.size = Vector3(160, 1, 160)
	forma.shape = scatola
	forma.position.y = -0.5
	piano.add_child(forma)
	root.add_child(piano)
	_tu = Giocatore.new()
	_tu.comandi = _pollice
	root.add_child(_tu)
	root.add_child(_pollice)
	_lui = Avversario.crea(root, Vector3(0, 0.1, -12), 0, "BRACE")
	_lui.bersaglio = _tu
	_tu.sparato.connect(func(_m: int) -> void: _tiri += 1)
	_lui.preso_da.connect(func(_chi: Object, _p: int, _m: int) -> void: _segno += 1)
	for i in 20:
		await physics_frame

	await _a_pollice_fermo()
	await _quanto_aiuta()
	var con: float = await _tira(true)
	var senza: float = await _tira(false)
	_conta("con l'aiuto va a segno almeno un tiro su tre", con >= 0.33, "%.0f%%" % (con * 100.0))
	_conta("controprova: senza aiuto, dritto addosso, meno di uno su dieci", senza < 0.1,
			"%.0f%%" % (senza * 100.0))
	print("ROSSO: %d errori" % _errori if _errori > 0 else "VERDE: l'aiuto alla mira")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://prova_mira_%d.cfg" % OS.get_process_id()))
	quit(1 if _errori > 0 else 0)


## La visuale non si muove da sola: è la riga che divide un aiuto da un gioco che si gioca da
## solo.
func _a_pollice_fermo() -> void:
	_guarda_lui()
	await physics_frame
	var giro := _tu.rotation.y
	var visto := false
	for i in 90:
		await physics_frame
		visto = visto or _tu.segno() != Vector3.INF
	_conta("il segno si accende", visto)
	_conta("a pollice fermo la visuale non si muove", is_equal_approx(giro, _tu.rotation.y))


## **Spento, leggero, normale** (2/01/2027). «Normale» è quello di serie, e dà gli stessi numeri di quando non si sceglieva.
func _quanto_aiuta() -> void:
	_conta("chi non ha mai scelto ha l'aiuto normale", Preferenze.leggi("aiuto") == "normale" and Preferenze.aiuto() == 1.0)
	Preferenze.prova("aiuto", "boh")
	_conta("e anche chi ha salvato una parola che non c'è", Preferenze.aiuto() == 1.0)
	Preferenze.prova("aiuto", "normale")
	_guarda_lui()
	for i in 3:
		await physics_frame
	# Il mirino a tre gradi dal cerchio, e il pollice che ci va sopra piano.
	var qui := {}
	for quale: String in ["normale", "leggero", "spento"]:
		Preferenze.prova("aiuto", quale)
		_tu._segui_la_scelta()
		_tu._segno = _tu.camera().global_position - _tu.camera().global_transform.basis.z.rotated(Vector3.UP, 0.05) * 12.0
		var manca: Vector2 = _tu._manca_al_segno()
		var giro := manca.normalized() * 0.004 + Vector2(0.0, 0.001)
		qui[quale] = [_tu._accompagna(giro), giro, manca]
	var intero: Vector2 = qui["normale"][0]
	var giro_: Vector2 = qui["normale"][1]
	var manca_: Vector2 = qui["normale"][2]
	var com_era := giro_ * lerpf(1.0, Giocatore.FRENO, 1.0 - manca_.length() / Giocatore.CONO_DEL_FRENO) + manca_.limit_length(giro_.length() * Giocatore.TIRATA)
	_conta("normale: il mirino frena e segue come prima, allo stesso numero", intero == com_era and intero != giro_, "%s, %s" % [intero, com_era])
	_conta("leggero: a metà strada", (qui["leggero"][0] as Vector2).is_equal_approx((giro_ + com_era) * 0.5), str(qui["leggero"][0]))
	_conta("spento: il pollice e basta", qui["spento"][0] == giro_, str(qui["spento"][0]))
	var visto := false
	for i in 30:
		await physics_frame
		visto = visto or _tu.segno() != Vector3.INF
	_conta("e spento non c'è nemmeno il cerchio bianco", not visto)
	Preferenze.prova("aiuto", "normale")


func _tira(con_aiuto: bool) -> float:
	Preferenze.prova("aiuto", "normale" if con_aiuto else "spento")
	_tiri = 0
	_segno = 0
	_guarda_lui()
	for i in int(SECONDI * 60.0):
		await physics_frame
		var petto := _lui.global_position + Vector3(0, 0.95, 0)
		var voluto := _tu.segno() if con_aiuto and _tu.segno() != Vector3.INF else petto
		var camera := _tu.camera()
		var avanti := -camera.global_transform.basis.z
		var la := (voluto - camera.global_position).normalized()
		var manca := Vector2(wrapf(atan2(-la.x, -la.z) - atan2(-avanti.x, -avanti.z), -PI, PI),
				asin(la.y) - asin(avanti.y))
		var tremito := Vector2(randf_range(-TREMITO, TREMITO), randf_range(-TREMITO, TREMITO))
		# `mira_consumata` rende già radianti (`Comandi`): i punti del pollice si convertono, alla velocità di serie.
		var gira := Comandi.SENSIBILITA * Preferenze.MIRA_DI_SERIE
		_pollice.mira = (-manca * 0.5 + tremito * gira).limit_length(PASSO * gira)
		# Con l'aiuto si preme quando l'anello si accende, come farebbe chi gioca.
		_pollice.fuoco = _tu.sul_segno() if con_aiuto else manca.length() < ZONA
	Preferenze.prova("aiuto", "normale")
	var quota := float(_segno) / float(maxi(_tiri, 1))
	print("  aiuto %s: %d a segno su %d tiri" % ["acceso" if con_aiuto else "spento", _segno, _tiri])
	return quota


func _guarda_lui() -> void:
	var la := _lui.global_position - _tu.global_position
	_tu.punta(rad_to_deg(atan2(-la.x, -la.z)), -3.0)


func _conta(cosa: String, vero: bool, dettaglio := "") -> void:
	print("  %s %s%s" % ["ok " if vero else "NO ", cosa, " · " + dettaglio if dettaglio != "" else ""])
	if not vero:
		_errori += 1

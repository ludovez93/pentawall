extends SceneTree

## Collaudo del **duello** (tappa 15, blocchi B e C).
##
## La schivata, nella stanza vuota di `prova_mira`: un dardo tirato al petto da 12 metri che
## a stare fermi prende, a metà volo si schiva; e tutto quello che un balzo non deve fare
## (partire due volte di fila, finire dall'altra parte dell'arena dopo una ricomparsa).
##
## Uso:  godot --headless --fixed-fps 60 --path . -s tools/prova_duello.gd

class Pollice extends Node:
	var leva := Vector2.ZERO
	var balzo := false
	func mira_consumata() -> Vector2:
		return Vector2.ZERO
	func fuoco_richiesto() -> bool:
		return false
	func salto_richiesto() -> bool:
		return false
	func schivata_richiesta() -> bool:
		var b := balzo
		balzo = false
		return b
	func movimento() -> Vector2:
		return leva

const DA := 12.0                ## metri: da quanto lontano arriva il dardo
const CASA := Vector3(0, 0.05, 0)

var _errori := 0
var _prove := 0
var _tu: Giocatore
var _pollice := Pollice.new()
var _stanza: Node3D


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	seed(15)
	await process_frame
	await _la_schivata()
	print("\n%d prove, %d errori" % [_prove, _errori])
	quit(1 if _errori > 0 else 0)


# ------------------------------------------------------------------ la schivata

func _la_schivata() -> void:
	_stanza = Node3D.new()
	root.add_child(_stanza)
	_scatola(Vector3(160, 1, 160), Vector3(0, -0.5, 0))
	_tu = Giocatore.new()
	_tu.comandi = _pollice
	_stanza.add_child(_tu)
	_stanza.add_child(_pollice)
	for i in 20:
		await physics_frame

	# Il dardo: dritto al petto, alla velocità di quelli degli avversari.
	_conta("controprova: a stare fermi il dardo da %d metri prende" % int(DA),
			await _un_dardo(Vector2.ZERO, false))
	for caso: Array in [["a leva ferma", Vector2.ZERO], ["a sinistra", Vector2(-1, 0)],
			["a destra", Vector2(1, 0)], ["in diagonale", Vector2(0.7, -0.7)]]:
		_conta("schivando %s a metà volo va a vuoto" % caso[0], not await _un_dardo(caso[1], true))

	# Quanto e dove porta.
	for caso: Array in [["avanti", Vector2(0, -1), Vector3(0, 0, -1)],
			["indietro", Vector2(0, 1), Vector3(0, 0, 1)], ["a destra", Vector2(1, 0), Vector3(1, 0, 0)]]:
		await _a_casa()
		_pollice.leva = caso[1]
		var fatti := await _un_balzo()
		var verso: Vector3 = caso[2]
		_conta("il balzo %s porta fra 3,4 e 4,4 metri da quella parte" % caso[0],
				fatti.dot(verso) > 3.4 and fatti.dot(verso) < 4.4
				and (fatti - verso * fatti.dot(verso)).length() < 0.3, str(fatti))
		_conta("  e finito il balzo si corre, non si vola", _piano(_tu.velocity) <= Giocatore.VELOCITA + 0.1,
				"%.1f m/s" % _piano(_tu.velocity))
	_pollice.leva = Vector2.ZERO

	# Chi correva dall'altra parte cambia verso subito.
	await _a_casa()
	_pollice.leva = Vector2(1, 0)
	for i in 40:
		await physics_frame
	_pollice.leva = Vector2(-1, 0)
	var indietro := await _un_balzo()
	_conta("anche correndo dall'altra parte il balzo è intero", indietro.x < -3.4, str(indietro))
	_pollice.leva = Vector2.ZERO

	# La ricarica: un secondo balzo prima del tempo non parte, dopo sì.
	await _a_casa()
	var primo := _tu.schiva()
	for i in 60:
		await physics_frame
	var presto := _tu.schiva()
	for i in 40:
		await physics_frame
	_conta("un secondo balzo dopo un secondo non parte, dopo uno e sette sì",
			primo and not presto and _tu.schiva())

	# In aria vale, e non fa salire: il balzetto è solo da terra.
	await _a_casa()
	_tu.salta()
	for i in 8:
		await physics_frame
	var su := _tu.velocity.y
	_pollice.leva = Vector2(1, 0)
	_pollice.balzo = true
	await physics_frame
	await physics_frame
	_conta("in aria il balzo parte e non fa risalire", _tu.in_schivata() and _tu.velocity.y < su,
			"da %.1f a %.1f m/s" % [su, _tu.velocity.y])
	_pollice.leva = Vector2.ZERO

	# Spostato di colpo (la ricomparsa), il balzo non continua di là.
	await _a_casa()
	_tu.schiva()
	for i in 4:
		await physics_frame
	_tu.global_position = Vector3(30, 0.05, 30)
	_tu.ferma()
	for i in 30:
		await physics_frame
	_conta("chi ricompare a metà balzo resta dove ricompare",
			Vector2(_tu.global_position.x - 30.0, _tu.global_position.z - 30.0).length() < 0.05,
			str(_tu.global_position))

	# A leva ferma, col muro da una parte, si balza dall'altra. Tutte e due le parti: con una
	# sola passerebbe anche un balzo che va sempre di là.
	for lato in [1.0, -1.0]:
		var muro := _scatola(Vector3(1, 3, 8), Vector3(lato * 1.4, 1.5, 0))
		await _a_casa()
		var via := await _un_balzo()
		_conta("a leva ferma si balza lontano dal muro a %s" % ("destra" if lato > 0.0 else "sinistra"),
				via.x * lato < -3.4, str(via))
		muro.queue_free()
		await physics_frame

	# Il FULMINE di un altro la accorcia, il TURBO non la allunga.
	_tu.spinta = Potenziamenti.FRENO_FULMINE
	await _a_casa()
	_pollice.leva = Vector2(1, 0)
	var corto := await _un_balzo()
	_tu.spinta = Potenziamenti.SPINTA_TURBO
	await _a_casa()
	_pollice.leva = Vector2(1, 0)
	var turbo := await _un_balzo()
	_tu.spinta = 1.0
	_pollice.leva = Vector2.ZERO
	_conta("col FULMINE addosso è la metà, col TURBO è quello di sempre",
			corto.x < 2.3 and turbo.x > 3.4 and turbo.x < 4.4, "%.1f e %.1f m" % [corto.x, turbo.x])
	_stanza.queue_free()
	await process_frame


## Un dardo dritto al petto da `DA` metri; a metà volo, se `schiva`, il pollice preme. Rende
## vero se ha preso.
func _un_dardo(leva: Vector2, schiva: bool) -> bool:
	await _a_casa()
	var petto := _tu.global_position + Vector3(0, Giocatore.ALTEZZA_DEL_PETTO, 0)
	var da := petto + Vector3(0, 0, -DA)
	var preso := [false]
	var dardo := Proiettile.lancia(_stanza, da, petto - da)
	dardo.colpito.connect(func(corpo: Object, _p: Vector3, _n: Vector3, _m: int) -> void:
		preso[0] = preso[0] or corpo == _tu)
	var volo := DA / dardo.corsa()
	var passato := 0.0
	var fatto := false
	while passato < volo * 2.0:
		await physics_frame
		passato += 1.0 / 60.0
		if schiva and not fatto and passato >= volo * 0.5:
			fatto = true
			_pollice.leva = leva
			_pollice.balzo = true
	_pollice.leva = Vector2.ZERO
	if is_instance_valid(dardo):
		dardo.queue_free()
	return preso[0]


## Un balzo col pollice, dall'inizio alla fine: di quanto ci si è spostati.
func _un_balzo() -> Vector3:
	var prima := _tu.global_position
	_pollice.balzo = true
	await physics_frame
	await physics_frame
	while _tu.in_schivata():
		await physics_frame
	var fatti := _tu.global_position - prima
	fatti.y = 0.0
	return fatti


## Fermo al centro della stanza, girato verso −Z, con la schivata carica.
func _a_casa() -> void:
	_pollice.leva = Vector2.ZERO
	_tu.global_position = CASA
	_tu.punta(0.0, 0.0)
	_tu.ferma()
	_tu.set("_ricarica_schivata", 0.0)
	for i in 6:
		await physics_frame


func _piano(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()


func _scatola(misura: Vector3, dove: Vector3) -> StaticBody3D:
	var corpo := StaticBody3D.new()
	corpo.collision_layer = Strati.OSTACOLO
	var forma := CollisionShape3D.new()
	var scatola := BoxShape3D.new()
	scatola.size = misura
	forma.shape = scatola
	corpo.add_child(forma)
	corpo.position = dove
	_stanza.add_child(corpo)
	return corpo


func _conta(cosa: String, esito: bool, dettaglio := "") -> void:
	_prove += 1
	if esito:
		print("  ok   ", cosa)
	else:
		_errori += 1
		print("  NO   ", cosa, ("   (%s)" % dettaglio) if dettaglio != "" else "")

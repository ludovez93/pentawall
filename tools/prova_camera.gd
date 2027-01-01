extends SceneTree

## Collaudo della **camera in terza persona** (tappa 18, passo 8), sui guasti trovati dalla revisione del 25/12/2026:
## - **sotto una rampa** la camera ci passava attraverso, e lo schermo era pieno di rampa senza personaggio. Si cammina
##   sotto ogni rampa finché ferma, e lì ci si gira tutt'intorno;
## - **accanto a uno stipite** saltava da una spalla all'altra fino a sedici volte in quattro secondi, e il mirino con
##   lei. Si va avanti e indietro di lato in sessanta punti della mappa;
## - **alla rinascita** per un fotogramma stava dentro un muro. Si rinasce come fa rinascere un dardo, cioè dopo che il
##   passo di chi gioca è già fatto;
## - **gli avversari** fra la camera e chi gioca coprivano mezzo schermo. Si diradano, e quelli davanti no;
## - **nel castello** (27/12/2026) la visuale finiva dentro tende, travi e bracieri, che non sono solidi: quello che le sta
##   addosso si salta, ma un muro mai. Quanto resta coperto lo conta `tools/camera_dentro.gd`, che è lungo.
## - **correndo accanto a un palo** la camera saltava avanti di due metri in un fotogramma, e accanto a uno stipite anche di tre (1/01/2027). Pali, aste e ringhiere non la spostano, e un
##   muro la sposta piano (`tools/salti_camera.gd`).
## - **con le spalle a un muro, sparando**, il casco usciva dal basso dello schermo (1/01/2027): a mezzo metro dal muro deve restarci.
##
## La partita sta in un `SubViewport` della forma del telefono: senza schermo la finestra di Godot è quadrata, e la
## camera sceglie la spalla dalla forma dell'inquadratura.
##
## Uso:  godot --headless --path . --fixed-fps 60 -s tools/prova_camera.gd [-- mappa=paese]

const InVista := preload("res://tools/personaggio_in_vista.gd")
const Salti := preload("res://tools/salti_camera.gd")
const SCHERMO := Vector2i(1280, 585)
const PUNTI := 60
const SEME := 7
## Quattro secondi avanti e indietro, venticinque passi per verso.
const PASSI := 240
const CAMBI_AL_MASSIMO := 2
## Per quanta parte di quel tempo il personaggio può non vedersi. Prima della tappa 18 era il 12 %.
const NASCOSTO_AL_MASSIMO := 0.08
## Di lato di quanto dev'essere la camera per dire da che spalla sta.
const DI_LATO := 0.15
## Con le spalle al muro, in quanti casi il casco può mancare: dove anche di fianco c'è un muro.
const SENZA_CASCO := 0.1

var _prove := 0
var _errori := 0
var _arena: Arena
var _tu: Giocatore
var _dita := Dita.new()
var _salti: Salti


## I comandi del telefono, senza telefono: solo la leva.
class Dita extends Node:
	var leva := Vector2.ZERO
	var fuoco := false

	func fuoco_tenuto() -> bool:
		return fuoco

	func movimento() -> Vector2:
		return leva


## Chi arriva dopo tutti gli altri, nella fisica e nel disegno.
class Ultimo extends Node:
	var nella_fisica := Callable()
	var nel_disegno := Callable()

	func _init() -> void:
		process_priority = 1000
		process_physics_priority = 1000

	func _physics_process(_delta: float) -> void:
		if nella_fisica.is_valid():
			nella_fisica.call()
			nella_fisica = Callable()

	func _process(_delta: float) -> void:
		if nel_disegno.is_valid():
			nel_disegno.call()


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Arena.mappa = Mappe.da_riga()
	if Arena.mappa == "":
		quit(1)
		return
	Arena.modo_partita = true
	Modalita._scelta = Modalita.SCONTRO
	var schermo := SubViewport.new()
	schermo.size = SCHERMO
	root.add_child(schermo)
	_arena = load("res://scenes/arena.tscn").instantiate()
	schermo.add_child(_arena)
	while _arena.conto_alla_rovescia() > 0.0 or _arena.avversari().size() < Arena.NOMI.size():
		await process_frame
	_arena.set("_tempo", 100000.0)
	_tu = _arena.giocatore()
	_tu.comandi = _dita
	_conta("(la premessa: l'inquadratura ha la forma del telefono)",
			_tu.get_viewport().get_visible_rect().size == Vector2(SCHERMO))
	await _chi_copre_si_dirada()
	for bot in _arena.avversari():
		_via(bot)
	_salti = Salti.new(_arena, _dita)
	await _non_salta()
	await _sotto_le_rampe()
	seed(SEME)
	var punti: Array[Vector3] = []
	for i in PUNTI:
		punti.append(NavigationServer3D.map_get_random_point(_arena.get_world_3d().navigation_map, 1, true) + Vector3(0, 0.2, 0))
	await _di_lato(punti)
	await _spalle_al_muro(punti)
	await _alla_rinascita(punti)
	await _quello_addosso_si_salta(punti)
	print("%d prove, %d errori" % [_prove, _errori])
	quit(0 if _errori == 0 else 1)


# ------------------------------------------------------------------ i salti

## Il salto più grande in un fotogramma, e quanti fotogrammi su mille ne hanno uno oltre i 35 centimetri. Col codice di prima erano da un metro e mezzo a tre metri, e da 6 a 30 su mille.
const SALTO_PIU_GRANDE := 1.2
const SALTI_SU_MILLE := 7.0

func _non_salta() -> void:
	await _salti.pali(10)
	await _salti.ringhiere(6)
	await _salti.porte(8)
	await _salti.strade(10)
	var per_niente := 0
	var accanto := 0
	for famiglia in ["pali", "ringhiere", "porte", "strade"]:
		var c := _salti.conti(famiglia)
		if int(c["corse"]) == 0:
			continue
		var su_mille := 1000.0 * int(c["oltre"]) / int(c["fotogrammi"])
		_conta("%s: %d corse, e la camera non salta (%.2f m al massimo, %.1f fotogrammi su mille oltre i 35 cm)" % [famiglia, c["corse"], c["uno"], su_mille],
				float(c["uno"]) < SALTO_PIU_GRANDE and su_mille < SALTI_SU_MILLE, c["dove"])
		_conta("  e non sta mai in un muro, né dietro", int(c["dentro"]) + int(c["dietro"]) == 0, "%d e %d" % [c["dentro"], c["dietro"]])
		if famiglia in ["pali", "ringhiere"]:
			per_niente += int(c["per_niente"])
			accanto += int(c["fotogrammi"])
	if accanto > 0:
		_conta("un palo o una ringhiera non la portano avanti: %d fotogrammi su %d" % [per_niente, accanto], per_niente < accanto * 0.02)
	var mira := await _salti.mira_oltre_i_pali()
	if int(mira["quanti"]) > 0:
		_conta("con un palo fra la camera e chi gioca, sul mirino, il dardo va dove si guarda: %d volte, al peggio storto di %.1f gradi" % [mira["quanti"], mira["peggio"]],
				float(mira["peggio"]) < 0.5, mira["dove"])


# ------------------------------------------------------------------ sotto le rampe

func _sotto_le_rampe() -> void:
	var infilate := 0
	var fermate := 0
	var versi := 0
	var passata := PackedStringArray()
	for rampa: Dictionary in _arena.pianta()["rampe"]:
		for posto in _dove_ci_si_infila(rampa):
			infilate += 1
			_mettiti(posto["dove"], posto["giro"])
			_dita.leva = Vector2(0, -1)
			for i in 60:
				await physics_frame
			_dita.leva = Vector2.ZERO
			for i in 5:
				await physics_frame
			# Ci ha fermato la rampa se gli occhi le sono più vicini della sfera della spalla.
			if not _solido(_occhi(), Giocatore.RAGGIO_CAMERA + Giocatore.MARGINE_SPALLA):
				continue
			fermate += 1
			var qui := _tu.global_position
			for k in 8:
				_mettiti(qui, k * 45.0)
				for i in 20:
					await physics_frame
					await process_frame
				versi += 1
				if _tagliata() or _solido(_tu.camera().global_position, 0.05):
					passata.append("%s verso %d, camera %s" % [qui.snappedf(0.01), k * 45, _dove_sta().snappedf(0.01)])
	# Sulle mappe a posti nessuna rampa passa sopra un pavimento.
	_conta("(la premessa: sotto le rampe ci si infila, e ci si ferma)", fermate >= 8 or fermate == infilate, "%d su %d" % [fermate, infilate])
	_conta("sotto le rampe la camera resta sotto: %d fermate, %d versi" % [fermate, versi], passata.is_empty(),
			"%d: %s" % [passata.size(), ", ".join(passata.slice(0, 4))])


## I posti da cui, andando verso la parte bassa, una rampa si abbassa sulla testa: sotto c'è un pavimento, e fra i due
## un metro in più di chi gioca. Uno in mezzo e uno verso ognuno dei bordi.
func _dove_ci_si_infila(rampa: Dictionary) -> Array[Dictionary]:
	var fuori: Array[Dictionary] = []
	var basso := Vector3(rampa["da"][0], rampa["quota_da"], rampa["da"][1])
	var alto := Vector3(rampa["a"][0], rampa["quota_a"], rampa["a"][1])
	if basso.y > alto.y:
		var scambio := basso
		basso = alto
		alto = scambio
	var lungo := alto - basso
	var piano := Vector3(lungo.x, 0, lungo.z).normalized()
	for lato: float in [0.0, 0.35, -0.35]:
		for k in range(1, 40):
			var sopra := basso + lungo * (k / 40.0) + piano.cross(Vector3.UP) * lato * float(rampa["larghezza"])
			var giu := PhysicsRayQueryParameters3D.create(sopra + Vector3.UP * 0.2, sopra + Vector3.DOWN * 8.0, Strati.SOLIDO)
			var primo := _spazio().intersect_ray(giu)
			if primo.is_empty() or (primo["position"] as Vector3).y < sopra.y - 0.2:
				continue
			# La rampa è il primo solido; sotto di lei, il pavimento.
			giu.exclude = [primo["rid"]]
			var terra := _spazio().intersect_ray(giu)
			if terra.is_empty() or sopra.y - (terra["position"] as Vector3).y < Giocatore.ALTEZZA_CORPO + 1.0:
				continue
			# Una scala che comincia già sopra la testa non ferma nessuno: sotto ci si passa e basta.
			if basso.y - (terra["position"] as Vector3).y > Giocatore.ALTEZZA_CORPO:
				break
			var dove: Vector3 = terra["position"] + Vector3(0, 0.05, 0)
			var corpo := PhysicsShapeQueryParameters3D.new()
			var capsula := CapsuleShape3D.new()
			capsula.radius = Giocatore.RAGGIO_CORPO
			capsula.height = Giocatore.ALTEZZA_CORPO
			corpo.shape = capsula
			corpo.transform.origin = dove + Vector3(0, Giocatore.ALTEZZA_CORPO * 0.5 + 0.05, 0)
			corpo.collision_mask = Strati.SOLIDO
			if _spazio().intersect_shape(corpo, 1).is_empty():
				fuori.append({"dove": dove, "giro": rad_to_deg(atan2(piano.x, piano.z))})
			break
	return fuori


# ------------------------------------------------------------------ di lato

func _di_lato(punti: Array[Vector3]) -> void:
	var troppi := PackedStringArray()
	var in_tutto := 0
	var nascosto := 0
	for dove in punti:
		_mettiti(dove, randf() * 360.0)
		for i in 30:
			await physics_frame
			await process_frame
		# Chi comincia con la camera sopra la testa non ha una spalla: la prima che prende non è un cambio.
		var lato := signf(_dove_sta().x) if absf(_dove_sta().x) > DI_LATO else 0.0
		var cambi := 0
		for i in PASSI:
			_dita.leva = Vector2(1.0 if i / 25 % 2 == 0 else -1.0, 0.0)
			await physics_frame
			await process_frame
			if not ["", InVista.INGOMBRA[0], InVista.INGOMBRA[1]].has(InVista.perche_no(_tu)):
				nascosto += 1
			var x := _dove_sta().x
			if absf(x) > DI_LATO and signf(x) != lato:
				cambi += 1 if lato != 0.0 else 0
				lato = signf(x)
		_dita.leva = Vector2.ZERO
		in_tutto += cambi
		if cambi > CAMBI_AL_MASSIMO:
			troppi.append("%d in %s" % [cambi, dove.snappedf(0.1)])
	_conta("di lato, avanti e indietro per 4 s in %d punti, la camera cambia spalla al più %d volte (%d in tutto)" % [
			punti.size(), CAMBI_AL_MASSIMO, in_tutto], troppi.is_empty(), "%d: %s" % [troppi.size(), ", ".join(troppi.slice(0, 4))])
	_conta("(la premessa: qualche volta la cambia)", in_tutto > 0)
	var parte := nascosto / float(punti.size() * PASSI)
	_conta("e intanto il personaggio si vede: nascosto per il %.1f %% del tempo" % (parte * 100.0), parte < NASCOSTO_AL_MASSIMO)


## Dove sta la camera rispetto agli occhi: a destra, in su, indietro.
func _dove_sta() -> Vector3:
	return (_tu.get("_testa") as Node3D).global_transform.affine_inverse() * _tu.camera().global_position


# ------------------------------------------------------------------ con le spalle al muro

## Quanto resta fra la schiena e il muro, in metri: più vicino di venti centimetri non c'è un posto da cui si veda, e il corpo si dirada.
const DAL_MURO: Array[float] = [0.3, 0.45, 0.6]

## Fermi con un muro dietro, dritti e di sbieco, prima larghi e poi in mira: il casco sta nello schermo. Col codice di prima ne mancava uno su quattro (90 su 346 nelle tre mappe senza case).
func _spalle_al_muro(punti: Array[Vector3]) -> void:
	var guardati := 0
	var guai := PackedStringArray()
	for dove in punti:
		var su := dove + Vector3.UP * 1.0
		for k in 4:
			var verso := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 4.0)
			var muro := _spazio().intersect_ray(PhysicsRayQueryParameters3D.create(su, su + verso * 6.0, Strati.SOLIDO, _salti.sottili))
			if muro.is_empty() or absf((muro["normal"] as Vector3).y) > 0.3:
				continue
			var via := ((muro["normal"] as Vector3) * Vector3(1, 0, 1)).normalized()
			var qui: Vector3 = muro["position"] + via * (Giocatore.RAGGIO_CORPO + DAL_MURO[(guardati + k) % 3])
			var giu := _spazio().intersect_ray(PhysicsRayQueryParameters3D.create(qui, qui + Vector3.DOWN * 2.0, Strati.SOLIDO))
			if giu.is_empty() or (giu["normal"] as Vector3).y < 0.7 or _solido((giu["position"] as Vector3) + Vector3.UP * 1.0, 0.45):
				continue
			_mettiti((giu["position"] as Vector3) + Vector3.UP * 0.05, rad_to_deg(atan2(-via.x, -via.z)) + [0.0, 25.0, -25.0][guardati % 3])
			_tu.set("_camera_nuova", 0.0)
			for passo in 70:
				_dita.fuoco = passo > 30
				await physics_frame
				await process_frame
				if passo == 30 or passo == 69:
					var no: String = InVista.perche_no(_tu)
					if no != "" and not InVista.INGOMBRA.has(no):
						guai.append("%s %s in %s" % [no, "in mira" if passo > 30 else "larghi", _tu.global_position.snappedf(0.1)])
			_dita.fuoco = false
			guardati += 1
			if guardati % 3 == 0:
				break
	_conta("(la premessa: un muro dietro si trova)", guardati >= PUNTI * 0.5, str(guardati))
	_conta("con le spalle a un muro, fermi e in mira, il casco resta nello schermo: %d volte no su %d" % [guai.size(), guardati * 2],
			guai.size() <= guardati * 2 * SENZA_CASCO, ", ".join(guai.slice(0, 5)))


# ------------------------------------------------------------------ alla rinascita

func _alla_rinascita(punti: Array[Vector3]) -> void:
	var ultimo := Ultimo.new()
	_arena.add_child(ultimo)
	var guai := PackedStringArray()
	var rinati := [0]
	for dove in punti:
		_mettiti(dove, randf() * 360.0)
		for i in 30:
			await physics_frame
			await process_frame
		var prima := _tu.global_position
		ultimo.nella_fisica = func() -> void:
			# Il momento in cui si ricompare: da `_ricompari` ci si arriva dopo il secondo fuori (tappa 20).
			_arena.call("_rientra", _tu)
			ultimo.nel_disegno = func() -> void:
				ultimo.nel_disegno = Callable()
				rinati[0] += 1 if _tu.global_position.distance_to(prima) > 1.0 else 0
				if _tagliata() or _solido(_tu.camera().global_position, 0.05):
					guai.append(str(_tu.global_position.snappedf(0.1)))
		for i in 3:
			await physics_frame
			await process_frame
	_conta("(la premessa: si rinasce altrove)", rinati[0] >= PUNTI * 0.9, str(rinati[0]))
	_conta("rinascendo, già dal primo fotogramma la camera non sta in un muro", guai.is_empty(),
			"%d su %d: %s" % [guai.size(), PUNTI, ", ".join(guai.slice(0, 4))])
	ultimo.queue_free()


# ------------------------------------------------------------------ quello che sta addosso

func _quello_addosso_si_salta(punti: Array[Vector3]) -> void:
	var castello := AltoLivello.acceso() >= 0
	var libere := 0
	var salta := 0
	var corte := 0
	var fino_al_casco := 0
	var mancate := PackedStringArray()
	var tagliati := PackedStringArray()
	var addosso_a_me := 0
	for dove in punti:
		for k in 4:
			_mettiti(dove, k * 90.0)
			# Ci si allarga scorrendo: mezzo secondo basta ad arrivare in fondo.
			for i in 34:
				await physics_frame
				await process_frame
			var camera := _tu.camera()
			var alto := tan(deg_to_rad(camera.fov) * 0.5)
			var largo := alto * float(SCHERMO.x) / float(SCHERMO.y)
			var da_solo := true
			for x in 9:
				for y in 5:
					var verso := camera.global_basis * Vector3((x - 4) / 4.0 * largo, (y - 2) / 2.0 * alto, -1.0)
					var occhio := camera.global_position
					var fino_a := Giocatore.PIANO_VICINO + Arena.SFUMA_DA + 0.4
					var urto := _spazio().intersect_ray(PhysicsRayQueryParameters3D.create(occhio, occhio + verso * fino_a, Strati.SOLIDO, _salti.sottili))
					if not urto.is_empty():
						da_solo = false
						if camera.near - 0.001 > Giocatore.PIANO_VICINO and (urto["position"] as Vector3).distance_to(occhio) / verso.length() < camera.near:
							tagliati.append("%s verso %d" % [_tu.global_position.snappedf(0.1), k * 90])
			var dal_casco := (camera.global_position - Vector3(_tu.call("_casco"))).dot(camera.global_basis.z) - Giocatore.CASCO_ADDOSSO
			# Nel paese la camera entra nelle case, e anche lì comincia a disegnare dal muro: è un'altra cosa.
			var saltato := da_solo and camera.near > 1.0 and Arena.camera_dentro <= 0.05
			salta += 1 if saltato else 0
			# Con un muro alle spalle il braccio è corto e il casco sta a un passo: più in là di lui non si può saltare, e un metro non c'è.
			# La domanda lì è un'altra: se si salta tutto quello che c'è prima del casco.
			if da_solo and not saltato and dal_casco - 0.1 <= 1.0:
				corte += 1
				fino_al_casco += 1 if camera.near > dal_casco - 0.11 else 0
			elif da_solo:
				libere += 1
				if not saltato:
					mancate.append("%s verso %d" % [_tu.global_position.snappedf(0.1), k * 90])
			addosso_a_me += 1 if camera.near - 0.001 > maxf(dal_casco, Giocatore.PIANO_VICINO) else 0
	if not castello:
		_conta("dove le cose si sanno diradare non si salta niente", salta == 0, str(salta))
		return
	_conta("(la premessa: spesso davanti alla camera non c'è un muro)", libere > punti.size(), "%d su %d" % [libere, punti.size() * 4])
	# La piramide è un poco più larga dell'inquadratura, e conta anche i bersagli: qualcuna di quelle libere non lo è. Fino al 29/12/2026 fra le libere
	# c'erano anche quelle col braccio corto, che un metro non lo possono saltare: la soglia era l'80 % e misurava quante stanze ha la mappa.
	_conta("nel castello quello che sta addosso alla camera si salta", salta >= libere * 0.95, "%d su %d; no da %s" % [salta, libere, ", ".join(mancate)])
	_conta("col braccio corto si salta tutto fino al casco", fino_al_casco >= corte * 0.95, "%d su %d" % [fino_al_casco, corte])
	print("         saltano %d su %d, e %d su %d col braccio corto" % [salta, libere, fino_al_casco, corte])
	_conta("ma un muro che si vede mai", tagliati.is_empty(), "%d: %s" % [tagliati.size(), ", ".join(tagliati.slice(0, 4))])
	_conta("e nemmeno chi gioca", addosso_a_me == 0, str(addosso_a_me))
	await _dietro_un_braciere()


## Col braciere fra le spalle e la camera, la camera gli resta davanti: la conca è più alta del suo solido.
func _dietro_un_braciere() -> void:
	if _arena.mappa_aperta() == AltoLivello.GRANDE: # lì i fuochi stanno nei muri, e di bracieri in mezzo non ce n'è
		return
	var dentro := PackedStringArray()
	var quanti := 0
	for o: Dictionary in _arena.pianta()["ripari"]:
		if String(o["tipo"]) != "braciere":
			continue
		var centro := Vector3(o["dove"][0], float(o["quota"]), o["dove"][1])
		for k in 16:
			var giro := k * 22.5
			var via := Vector3(0, 0, -1).rotated(Vector3.UP, deg_to_rad(giro))
			for lontano: float in [1.3, 2.0]:
				_mettiti(centro + via * lontano + Vector3(0, 0.1, 0), giro)
				for i in 8:
					await physics_frame
					await process_frame
				quanti += 1
				var da_li := _tu.camera().global_position - centro
				if Vector2(da_li.x, da_li.z).length() < 0.75 and da_li.y < 2.8:
					dentro.append("%s da %s" % [_tu.camera().global_position.snappedf(0.1), _tu.global_position.snappedf(0.1)])
	_conta("dietro un braciere la visuale non gli finisce dentro (%d prove)" % quanti, quanti > 0 and dentro.is_empty(),
			"%d: %s" % [dentro.size(), ", ".join(dentro.slice(0, 4))])


# ------------------------------------------------------------------ chi copre

func _chi_copre_si_dirada() -> void:
	var bot := _arena.avversari()[0]
	for altro in _arena.avversari():
		_via(altro)
	_tu.set("_immunita", 0.0)
	# Dove chi gioca ha tutto il braccio, e davanti niente.
	var posto: Dictionary = {}
	for r: Dictionary in _arena.get("_rinascite"):
		_mettiti(r["dove"], _arena.call("_verso_libero", r["dove"]))
		for i in 40:
			await physics_frame
			await process_frame
		if (_tu.get("_braccio") as SpringArm3D).get_hit_length() > Giocatore.BRACCIO_TERZA - 0.05:
			posto = r
			break
	_conta("(la premessa: c'è un posto col braccio intero)", not posto.is_empty())
	var tu_giu := _tu.global_position
	var indietro := _tu.global_transform.basis.z
	# La sua pelle è una passata in più dei suoi materiali: si guarda se c'è.
	await _guarda_il_bot(bot, tu_giu + indietro * 1.6)
	var dietro := [bot.diradato(), _col_contorno(bot), _a_puntini(bot)]
	_conta("un avversario fra la camera e chi gioca si dirada", dietro == [true, false, true], str(dietro))
	# Sotto un annuncio grande il nome tace, ed è giusto così (`Comandi`): su una mappa piccola uno passa spesso proprio
	# adesso. Si aspetta che finisca, tre secondi al massimo: un nome spento per sempre resta rosso.
	for i in 180:
		if (bot.get("_targhetta") as Label3D).visible:
			break
		await process_frame
	_conta("e il suo nome resta", (bot.get("_targhetta") as Label3D).visible, "fantasma %s, zitto %.1f, spento %s" % [
			bot.get("_fantasma"), bot.get("_nome_zitto"), bot.get("_festa_senza_nome")])
	bot.corpo().radar(true, Color.GREEN)
	await _guarda_il_bot(bot, tu_giu - indietro * 1.2)
	var davanti := [bot.diradato(), _col_contorno(bot), _a_puntini(bot)]
	_conta("lo stesso, un passo davanti a chi gioca, è pieno e col suo contorno", davanti == [false, true, false], str(davanti))
	_conta("e il radar acceso mentre era diradato sta sulla sua pelle vera", (bot.corpo().get("_passate") as Dictionary).keys().all(
			func(m: Material) -> bool: return (m as ShaderMaterial).shader == Umano.pelle_di("TU").shader))
	bot.corpo().radar(false, Color.GREEN)
	# Spalle al muro: il braccio è corto, e uno davanti può stare a due metri dalla camera.
	_tu.set_physics_process(false)
	(_tu.get("_braccio") as SpringArm3D).spring_length = 1.0
	await _guarda_il_bot(bot, tu_giu - indietro * 1.2)
	var vicino := _tu.camera().global_position.distance_to(bot.global_position + Vector3(0, 0.9, 0))
	_conta("anche a camera vicina uno davanti resta pieno (%.1f m)" % vicino, not bot.diradato() and _col_contorno(bot)
			and vicino < Giocatore.COPRE_FINO_A)
	_tu.set_physics_process(true)
	# A partita finita la camera è un'altra: nessuno resta a puntini.
	await _guarda_il_bot(bot, tu_giu + indietro * 1.6)
	_conta("(la premessa: è di nuovo diradato)", bot.diradato())
	_tu.in_festa(true)
	_conta("con la festa tornano tutti pieni", not bot.diradato() and _col_contorno(bot))
	_tu.in_festa(false)
	# Niente da compilare in partita: la copia a puntini di ogni avversario ha lo shader di quella di chi gioca o della
	# comparsa dell'ingresso, che l'ingresso ha già scaldato (dal 26/12/2026 chi gioca ha una pelle diversa dai pupazzi).
	var miei := _shader_radi(_tu.corpo())
	var comparsa := Ingresso._la_comparsa()
	miei.append_array(_shader_radi(comparsa))
	comparsa.free()
	var nuovi := PackedStringArray()
	for altro in _arena.avversari():
		for chiave: String in _shader_radi(altro.corpo()):
			if not miei.has(chiave):
				nuovi.append(altro.personaggio)
	_conta("a puntini nessuno porta uno shader nuovo", nuovi.is_empty() and not miei.is_empty(), ", ".join(nuovi))
	_via(bot)


func _guarda_il_bot(bot: Avversario, dove: Vector3) -> void:
	bot.global_position = dove
	bot.process_mode = Node.PROCESS_MODE_INHERIT
	bot.set_physics_process(false)
	bot.set("_immunita", 0.0)
	# Su una mappa piccola prima della prova succedono già delle cose: chi è stato appena colpito tace il nome, e chi ha
	# preso il FANTASMA lo nasconde. Qui si guarda solo che cosa fa il diradato.
	for i in 20:
		bot.set("_nome_zitto", 0.0)
		bot.set("_fantasma", false)
		await process_frame


func _col_contorno(bot: Avversario) -> bool:
	return bot.corpo().contorni_accesi() and _pelli(bot).all(func(m: Material) -> bool: return m.next_pass != null)


func _a_puntini(bot: Avversario) -> bool:
	return _pelli(bot).all(func(m: Material) -> bool:
		return (m as ShaderMaterial).shader == Umano.pelle_di("TU", true).shader)


## I materiali che si vedono addosso, blaster a parte: il contorno non ce l'ha.
func _pelli(bot: Avversario) -> Array:
	return bot.corpo().call("_pezzi_di_pelle").map(func(p: MeshInstance3D) -> Material: return p.material_override)


func _shader_radi(corpo: Corpo) -> Array:
	return (corpo.get("_radi") as Dictionary).values().map(func(m: Material) -> String: return Scorta.chiave_di(m))


# ------------------------------------------------------------------ gli arnesi

func _via(bot: Avversario) -> void:
	bot.process_mode = Node.PROCESS_MODE_DISABLED
	bot.global_position = Vector3(0, -80, 0)


func _mettiti(dove: Vector3, giro: float) -> void:
	_dita.leva = Vector2.ZERO
	_tu.global_position = dove
	_tu.ferma()
	_tu.punta(giro, Arena.PENDENZA_RICOMPARSA)


func _occhi() -> Vector3:
	return (_tu.get("_testa") as Node3D).global_position


func _spazio() -> PhysicsDirectSpaceState3D:
	return _arena.get_world_3d().direct_space_state


## Fra gli occhi e la camera c'è un solido.
func _tagliata() -> bool:
	return not _spazio().intersect_ray(PhysicsRayQueryParameters3D.create(_occhi(), _tu.camera().global_position,
			Strati.SOLIDO, _salti.sottili)).is_empty()


func _solido(dove: Vector3, raggio: float) -> bool:
	var sfera := SphereShape3D.new()
	sfera.radius = raggio
	var domanda := PhysicsShapeQueryParameters3D.new()
	domanda.shape = sfera
	domanda.transform.origin = dove
	domanda.collision_mask = Strati.SOLIDO
	domanda.exclude = _salti.sottili
	return not _spazio().intersect_shape(domanda, 1).is_empty()


func _conta(cosa: String, va: bool, dettaglio := "") -> void:
	_prove += 1
	if not va:
		_errori += 1
	print("  %s  %s%s" % ["ok" if va else "NO", cosa, "" if va or dettaglio == "" else " (%s)" % dettaglio])

extends SceneTree

## Collaudo della **visuale in prima persona** (tappa 25): la scelta e la memoria, quello che si vede, la mira che resta la stessa, il segno di chi
## colpisce, la palla in mano, e gli occhi mai dentro a un muro, porta per porta, nel castello grande.
##
## Uso:  godot --headless --fixed-fps 60 --path . -s tools/prova_prima.gd [-- solo=porte] [-- mappa=paese]
## Con `mappa` si guardano solo le porte e le scale di quella: gli occhi mai in un muro, e la vista che sale e scende senza scatti.

const SCHERMO := Vector2i(1748, 804)
const VIA_DI_QUI := Vector3(0, -80, 0)

var _prove := 0
var _errori := 0
var _in_fondo := 0
var _arena: Arena
var _tu: Giocatore
var _comandi: Comandi
var _schermo: SubViewport
var _dita := Dita.new()


## Le dita: la leva, e quanto si trascina la mira. Il resto lo fa `Comandi`, quello vero.
class Dita extends Node:
	var leva := Vector2.ZERO
	var mira := Vector2.ZERO
	var vero: Comandi
	func movimento() -> Vector2: return leva
	func mira_consumata() -> Vector2:
		var m := mira
		mira = Vector2.ZERO
		return m
	func fuoco_richiesto() -> bool: return false
	func salto_richiesto() -> bool: return false
	func colpo_incassato_da(v: Vector2) -> void: vero.colpo_incassato_da(v)
	func segna_chi_colpisce(p: Vector3) -> void: vero.segna_chi_colpisce(p)


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Preferenze.usa("user://preferenze_prima_%d.cfg" % OS.get_process_id())
	Mappe.file = "user://mappa_prima_%d.cfg" % OS.get_process_id()
	await process_frame
	root.size = SCHERMO
	var solo := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("solo="):
			solo = a.trim_prefix("solo=")
	var mappa := Mappe.da_riga() if " ".join(OS.get_cmdline_user_args()).contains("mappa=") else ""
	if solo != "porte" and mappa == "":
		_conta("di serie si guarda da dietro", String(Preferenze.leggi("visuale")) == "dietro" and not Preferenze.in_prima_persona())
		await _apri("paese", Modalita.SCONTRO)
		_conta("e chi non sceglie niente parte da dietro", not _tu.in_prima_persona() and not _tu.dagli_occhi() and _tu.corpo().is_visible_in_tree()
				and _lontano_dagli_occhi() > 2.0, "%.2f m" % _lontano_dagli_occhi())
		await _la_scelta()
		await _alla_partenza()
		await _le_braccia()
		await _la_mira()
		await _lo_stesso_bersaglio()
		await _il_segno()
		await _i_corpi_addosso()
		await _fuori_e_dentro()
		await _la_palla()
	await _le_porte(mappa if mappa != "" else "castellone")
	if mappa != "":
		await _le_scale()
	for f in [Mappe.file, Preferenze.file]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	_conta("le prove sono arrivate in fondo", _in_fondo == (2 if mappa != "" else 10 if solo == "" else 1), str(_in_fondo))
	print("\nPRIMA PERSONA: %d prove, %s" % [_prove, "tutte passate." if _errori == 0 else "%d ERRORI." % _errori])
	quit(1 if _errori > 0 else 0)


# ------------------------------------------------------------------ gli attrezzi

func _apri(mappa: String, modo: int, fino_al_via := true) -> void:
	if _schermo != null:
		_schermo.queue_free()
		await process_frame
		await process_frame
	Arena.mappa = mappa
	Arena.modo_partita = true
	Modalita._scelta = modo
	_schermo = SubViewport.new()
	_schermo.size = SCHERMO
	root.add_child(_schermo)
	_arena = load("res://scenes/arena.tscn").instantiate()
	_schermo.add_child(_arena)
	while not bool(_arena.get("_sfida")):
		await process_frame
	_tu = _arena.giocatore()
	_comandi = _arena.comandi()
	_dita.vero = _comandi
	if not fino_al_via:
		return
	while _arena.conto_alla_rovescia() > 0.0:
		await process_frame
	_arena.set("_tempo", 100000.0)
	_tu.comandi = _dita
	for b in _arena.avversari():
		_via(b)
	_tu.set("_immunita", 0.0)


func _via(b: Avversario) -> void:
	b.process_mode = Node.PROCESS_MODE_DISABLED
	b.global_position = VIA_DI_QUI


func _giri(quanti: int) -> void:
	for i in quanti:
		await process_frame


func _occhi() -> Vector3:
	return (_tu.get("_testa") as Node3D).global_position


func _lontano_dagli_occhi() -> float:
	return _tu.camera().global_position.distance_to(_occhi())


func _guarda(da_dove: String) -> void:
	Preferenze.scrivi("visuale", da_dove)
	await _giri(30)


func _braccia() -> Braccia:
	return _tu.get("_braccia")


func _sullo_schermo(punto: Vector3) -> Vector2:
	return _tu.camera().unproject_position(punto) / Vector2(SCHERMO)


## Uno fermo, a tanti gradi da dove si guarda (a destra positivi) e a tanti metri.
func _uno(gradi: float, metri: float) -> Avversario:
	var b := _arena.avversari()[0]
	b.global_position = _tu.global_position + _tu.global_basis * Vector3(sin(deg_to_rad(gradi)), 0.0, -cos(deg_to_rad(gradi))) * metri
	return b


## Vita piena e nessuna protezione: il colpo che arriva si conta, e non è quello che manda fuori.
func _piene() -> void:
	_tu.set("_immunita", 0.0)
	for c: Dictionary in _arena.get("_concorrenti"):
		c["vita"] = float(Arena.COLPI_PER_USCIRE)


func _conta(cosa: String, esito: bool, dettaglio := "") -> void:
	_prove += 1
	if esito:
		print("  ok   ", cosa)
	else:
		_errori += 1
		print("  NO   ", cosa, ("   (%s)" % dettaglio) if dettaglio != "" else "")


# ------------------------------------------------------------------ la scelta

func _la_scelta() -> void:
	_comandi.metti_in_pausa()
	var pausa: VisieraPausa = _comandi.get("_pausa")
	var voce := pausa.bottone("Visuale") as BottoneVisiera
	_conta("nella pausa c'è la voce, e dice quella di adesso", voce != null and voce.scritta == "Visuale: da dietro", voce.scritta if voce != null else "manca")
	voce.pressed.emit()
	_conta("toccata, vale subito anche a gioco fermo", paused and _tu.dagli_occhi() and _lontano_dagli_occhi() < 0.05 and voce.scritta == "Visuale: in prima persona",
			"%.2f m, «%s»" % [_lontano_dagli_occhi(), voce.scritta])
	Preferenze.usa(Preferenze.file)
	_conta("e si ritrova riaprendo il gioco", Preferenze.in_prima_persona())
	_comandi.riprendi()
	await _giri(20)
	_conta("ripresa la partita si guarda ancora dagli occhi", _tu.dagli_occhi() and _lontano_dagli_occhi() < 0.05)
	_comandi.metti_in_pausa()
	voce.pressed.emit()
	_conta("e dalla stessa voce si torna da dietro", _lontano_dagli_occhi() > 2.0 and not _tu.dagli_occhi() and _tu.corpo().is_visible_in_tree()
			and not Preferenze.in_prima_persona(), "%.2f m" % _lontano_dagli_occhi())
	_comandi.riprendi()
	# Il tasto del PC cambia la visuale di adesso, non la scelta.
	_tu.cambia_camera()
	await _giri(20)
	_conta("il tasto V non tocca la scelta", _tu.dagli_occhi() and not Preferenze.in_prima_persona())
	_tu.cambia_camera()
	await _giri(20)
	_in_fondo += 1


## Chi l'ha scelta la trova dal primo fotogramma, prima del VIA, e nella partita dopo.
func _alla_partenza() -> void:
	Preferenze.scrivi("visuale", "occhi")
	await _apri("paese", Modalita.SCONTRO, false)
	await process_frame
	_conta("scelta la prima persona, la partita comincia così, prima del VIA", _arena.conto_alla_rovescia() > 0.0 and _tu.dagli_occhi() and _lontano_dagli_occhi() < 0.05)
	_arena.queue_free()
	await _apri("paese", Modalita.SCONTRO)
	_conta("e dopo il VIA pure", _tu.dagli_occhi() and _lontano_dagli_occhi() < 0.05)
	_in_fondo += 1


# ------------------------------------------------------------------ le braccia

func _le_braccia() -> void:
	var b := _braccia()
	var suoi := _tu.corpo().find_children("*", "MeshInstance3D", true, false)
	_conta("si vedono le braccia, e il corpo no", b.is_visible_in_tree() and b.triangoli() > 3000 and b.triangoli() < 8000
			and suoi.all(func(m: MeshInstance3D) -> bool: return not m.is_visible_in_tree() or (m.layers & _tu.camera().cull_mask) == 0),
			"%d triangoli" % b.triangoli())
	for nome: String in Corpo.PERSONAGGI:
		if Corpo.FATTI_SU.has(nome):
			continue
		var forma: Array = Braccia.forma_di(nome)
		var punti: PackedVector3Array = (forma[0] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var destra := Array(punti).filter(func(p: Vector3) -> bool: return p.x < 0.0).size()
		_conta("%s ha le sue, due e uguali" % nome, punti.size() > 1500 and absi(destra * 2 - punti.size()) < punti.size() / 10
				and Array(punti).all(func(p: Vector3) -> bool: return absf(p.x) > 0.06), "%d punti, %d a destra, il più in mezzo a %.3f" % [punti.size(), destra,
				Array(punti).map(func(p: Vector3) -> float: return absf(p.x)).min()])
	# In tutte le mosse: la bocca resta in basso a destra, il mirino è libero, niente arriva a un muro.
	var peggio := 0.0
	var male := PackedStringArray()
	for mossa in ["ferme", "in corsa", "allo sparo", "in salto", "girandosi", "nella schivata", "colpite"]:
		_tu.punta(_arena._versi_di_partenza[0] if mossa != "girandosi" else 0.0, 0.0)
		_dita.leva = Vector2(0, -1) if mossa in ["in corsa", "in salto"] else Vector2.ZERO
		await _giri(40)
		match mossa:
			"allo sparo": _tu.spara()
			"in salto": _tu.salta()
			"nella schivata": _tu.schiva()
			"colpite":
				_piene()
				_tu.incassa(0, _uno(90.0, 5.0))
		for i in 45:
			if mossa == "girandosi":
				_tu.gira(deg_to_rad(6.0), 0.0)
			await process_frame
			var bocca := _sullo_schermo(b.bocca())
			if bocca.x < 0.51 or bocca.x > 0.66 or bocca.y < 0.53 or bocca.y > 0.80:
				male.append("%s %s" % [mossa, bocca.snappedf(0.01)])
			for angolo in 8:
				var q := (b.get("_lancia") as MeshInstance3D).global_transform * (b.get("_lancia") as MeshInstance3D).mesh.get_aabb().get_endpoint(angolo)
				peggio = maxf(peggio, q.distance_to(_tu.camera().global_position))
		_via(_arena.avversari()[0])
	_dita.leva = Vector2.ZERO
	_conta("in ogni mossa la bocca sta in basso a destra del mirino, che resta libero", male.is_empty(), "%d: %s" % [male.size(), ", ".join(male.slice(0, 4))])
	# Agli occhi il corpo è largo trentaquattro centimetri: chi sta più vicino di così non può essere in un muro.
	_conta("e il lanciadardi non arriva mai dove può esserci un muro", peggio < 0.345, "%.3f m" % peggio)
	await _giri(40)
	# Chi spara con la sinistra le ha a sinistra: le stesse, allo specchio.
	_tu.get("_braccia").call("ricomincia", false)
	await _giri(2)
	var a_destra := _sullo_schermo(b.bocca())
	Preferenze.scrivi("mano", "sinistra")
	_tu.get("_braccia").call("ricomincia", false)
	await _giri(2)
	var a_sinistra := _sullo_schermo(b.bocca())
	Preferenze.scrivi("mano", "destra")
	await _giri(40)
	_conta("chi spara con la sinistra ha braccia e lanciadardi a sinistra", a_destra.x > 0.52 and Vector2(1.0 - a_sinistra.x, a_sinistra.y).distance_to(a_destra) < 0.01,
			"%s e %s" % [a_destra, a_sinistra])
	# Protetti: si schiariscono, come il corpo; da fantasma sono un velo.
	_tu.proteggi(2.0)
	await _giri(3)
	var chiare := float((b.get("_materiali")[0] as ShaderMaterial).get_shader_parameter(&"chiaro"))
	_tu.set("_immunita", 0.0)
	await _giri(3)
	_conta("la protezione si vede anche sulle mani, e finisce", chiare > 0.3 and float((b.get("_materiali")[0] as ShaderMaterial).get_shader_parameter(&"chiaro")) == 0.0,
			"%.2f" % chiare)
	_tu.fantasma(true)
	var velo: bool = (b.get("_pezzo") as MeshInstance3D).material_override == Corpo.velo()
	_tu.fantasma(false)
	_conta("da fantasma sono un velo, e poi tornano", velo and (b.get("_pezzo") as MeshInstance3D).material_override == null)
	_in_fondo += 1


# ------------------------------------------------------------------ la mira

## Lo stesso trascinamento gira degli stessi gradi, da fermi e in corsa; e niente di quello che si muove sposta il mirino.
func _la_mira() -> void:
	var gradi := {}
	for da_dove in ["dietro", "occhi"]:
		await _guarda(da_dove)
		for corre: bool in [false, true]:
			_mettiti_in_partenza()
			_dita.leva = Vector2(0, -1) if corre else Vector2.ZERO
			await _giri(40)
			_tu.set("_corsa", 1.0 if corre else 0.0)
			await process_frame
			var prima := _tu.rotation.y
			for i in 10:
				_dita.mira = Vector2(0.02, 0.0)
				await physics_frame
				await process_frame
			gradi["%s %s" % [da_dove, corre]] = rad_to_deg(absf(angle_difference(prima, _tu.rotation.y)))
			_dita.leva = Vector2.ZERO
	_conta("da fermi lo stesso gesto gira degli stessi gradi nelle due visuali", absf(gradi["dietro false"] - gradi["occhi false"]) < 0.05 and gradi["occhi false"] > 5.0, str(gradi))
	_conta("e in corsa pure", absf(gradi["dietro true"] - gradi["occhi true"]) < 0.25, str(gradi))
	# Si corre uguale.
	var strada := {}
	for da_dove in ["dietro", "occhi"]:
		await _guarda(da_dove)
		_mettiti_in_partenza()
		await _giri(10)
		var qui := _tu.global_position
		_dita.leva = Vector2(0, -1)
		for i in 40:
			await physics_frame
		strada[da_dove] = qui.distance_to(_tu.global_position)
		_dita.leva = Vector2.ZERO
	_conta("la velocità è la stessa", absf(strada["dietro"] - strada["occhi"]) < 0.15 and strada["occhi"] > 3.0, str(strada))
	# Il mirino: dov'è la testa guarda la camera, qualunque cosa facciano le braccia.
	await _guarda("occhi")
	_mettiti_in_partenza()
	_dita.leva = Vector2(0, -1)
	var storto := 0.0
	for i in 90:
		if i == 20: _tu.spara()
		if i == 45: _tu.salta()
		if i == 60:
			_piene()
			_tu.incassa(0, _uno(120.0, 5.0))
		await process_frame
		storto = maxf(storto, _tu.camera().global_basis.z.angle_to((_tu.get("_testa") as Node3D).global_basis.z))
	_dita.leva = Vector2.ZERO
	_via(_arena.avversari()[0])
	_conta("correndo, sparando, saltando e colpiti, la mira non si sposta", rad_to_deg(storto) < 0.02, "%.3f gradi" % rad_to_deg(storto))
	_in_fondo += 1


func _mettiti_in_partenza() -> void:
	_tu.global_position = _arena._dove_partenza(0)
	_tu.ferma()
	_tu.punta(_arena._versi_di_partenza[0], 0.0)


## Il mirino sul petto di uno a cinque metri, e si spara: lo si prende da tutte e due le visuali. Con dieci gradi di scarto, da nessuna.
func _lo_stesso_bersaglio() -> void:
	for da_dove in ["dietro", "occhi"]:
		await _guarda(da_dove)
		for scarto: float in [0.0, 10.0]:
			_mettiti_in_partenza()
			await _giri(30)
			var bot := _uno(0.0, 5.0)
			bot.process_mode = Node.PROCESS_MODE_INHERIT
			bot.set_physics_process(false)
			bot.set_process(false)
			bot.set("_immunita", 0.0)
			await _giri(4)
			var petto := bot.global_position + Vector3(0, Giocatore.ALTEZZA_DEL_PETTO, 0)
			for i in 12:
				# Chi guarda da dietro gira attorno alla testa: ci si avvicina a passi.
				var verso := petto - _tu.camera().global_position
				var avanti := -_tu.camera().global_basis.z
				_tu.gira(wrapf(atan2(-verso.x, -verso.z) - atan2(-avanti.x, -avanti.z), -PI, PI), asin(verso.normalized().y) - asin(avanti.y))
				await process_frame
			_tu.gira(deg_to_rad(scarto), 0.0)
			await _giri(2)
			var presi := [0]
			var conta := func(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void: presi[0] += 1
			bot.preso_da.connect(conta)
			_tu.set("_ricarica", 0.0)
			_tu.spara()
			await _giri(60)
			bot.preso_da.disconnect(conta)
			_conta("%s, %s" % ["da dietro" if da_dove == "dietro" else "dagli occhi", "col mirino addosso si prende" if scarto == 0.0 else "con dieci gradi di scarto no"],
					presi[0] == (1 if scarto == 0.0 else 0), "%d colpi; davanti al mirino c'è %s" % [presi[0], _chi_c_e_davanti()])
			bot.set_physics_process(true)
			bot.set_process(true)
			_via(bot)
	_in_fondo += 1


func _chi_c_e_davanti() -> String:
	var occhio := _tu.camera().global_position
	var q := PhysicsRayQueryParameters3D.create(occhio, occhio - _tu.camera().global_basis.z * 40.0, 0xFFFFFFFF, [_tu.get_rid()])
	var urto := _tu.get_world_3d().direct_space_state.intersect_ray(q)
	return "niente" if urto.is_empty() else "%s a %.1f m" % [(urto["collider"] as Node).name, occhio.distance_to(urto["position"])]


# ------------------------------------------------------------------ il segno

## **Un corpo addosso agli occhi non riempie mai lo schermo** (tappa 26, la critica: schegge blu in un compagno, nero dentro a Corvo). Uno si avvicina di dieci centimetri a
## fotogramma, di fronte e di traverso, e si chiede alla sua pelle da quanti metri in poi si disegna: subito, nel fotogramma in cui ci arriva.
func _i_corpi_addosso() -> void:
	await _guarda("occhi")
	var bot := _uno(0.0, 4.0)
	await _giri(3)
	_conta("a quattro metri è pieno, col suo contorno", _si_disegna_da(bot) == 0.0)
	for gradi: float in [0.0, 50.0]:
		var vicini := PackedStringArray()
		var restano := PackedStringArray()
		var guardati := 0
		for k in 41:
			var metri := 2.0 - 0.05 * k
			_uno(gradi, metri)
			await process_frame
			await process_frame
			var da := _si_disegna_da(bot)
			guardati += 1
			if metri > 1.04 and da != 0.0:
				vicini.append("%.2f m: %.2f" % [metri, da])
			# Oltre il suo mezzo un corpo arriva a quarantacinque centimetri: più in là restano i piedi, sotto lo schermo.
			if metri <= 0.8 and da < metri + 0.45:
				restano.append("%.2f m: %.2f" % [metri, da])
		_conta("un corpo che arriva a %.0f gradi è intero fino a un passo" % gradi, vicini.is_empty() and guardati == 41, ", ".join(vicini.slice(0, 4)))
		_conta("e a ottanta centimetri dagli occhi non ne resta niente", restano.is_empty(), ", ".join(restano.slice(0, 4)))
	_uno(0.0, 2.6)
	await _giri(20)
	_conta("un avversario davanti alla canna resta pieno", _si_disegna_da(bot) == 0.0)
	bot.con_te = true
	await _giri(20)
	_conta("un compagno lì è trasparente: si vede chi c'è dietro", absf(_si_disegna_da(bot) - 2.5) < 0.1, "%.2f" % _si_disegna_da(bot))
	_uno(35.0, 2.6)
	await _giri(20)
	_conta("e di lato è pieno", _si_disegna_da(bot) == 0.0, "%.2f" % _si_disegna_da(bot))
	bot.con_te = false
	_uno(0.0, 0.5)
	await _giri(2)
	Preferenze.scrivi("visuale", "dietro")
	await _giri(30)
	_conta("tornati da dietro, chi era addosso è di nuovo intero", _si_disegna_da(bot) == 0.0, "%.2f" % _si_disegna_da(bot))
	_via(bot)
	_in_fondo += 1


## Da quanti metri dagli occhi in poi si disegna un corpo; zero, è tutto lì con la sua pelle.
func _si_disegna_da(b: Avversario) -> float:
	if (b.corpo().get("_pieni") as Dictionary).is_empty():
		return 0.0
	var meno := INF
	for m: ShaderMaterial in (b.corpo().get("_radi") as Dictionary).values():
		meno = minf(meno, float(m.get_shader_parameter(&"sparisce")))
	return meno


func _il_segno() -> void:
	await _guarda("occhi")
	for prova: Array in [["da sinistra", -80.0], ["da destra", 95.0], ["da dietro", 175.0]]:
		_mettiti_in_partenza()
		await _giri(80)
		_piene()
		_tu.incassa(0, _uno(prova[1], 6.0))
		await _giri(6)
		var archi := _comandi.archi_dei_colpi()
		var a := archi[-1] if not archi.is_empty() else Vector3.ZERO
		var giusto := archi.size() == 1 and a.z > 0.5
		match prova[0]:
			"da sinistra": giusto = giusto and a.x < -0.8
			"da destra": giusto = giusto and a.x > 0.8
			"da dietro": giusto = giusto and a.y > 0.8
		_conta("colpiti %s, il segno sta da quella parte" % prova[0], giusto, str(archi))
	# Ci si volta verso di lui: il segno sale, e quando lo si vede se ne va.
	_mettiti_in_partenza()
	await _giri(90)
	_piene()
	_tu.incassa(0, _uno(95.0, 6.0))
	await _giri(4)
	var prima := _comandi.archi_dei_colpi()[-1]
	_tu.gira(deg_to_rad(-30.0), 0.0)
	await _giri(3)
	var dopo := _comandi.archi_dei_colpi()[-1]
	_conta("girandosi verso di lui il segno va verso l'alto", prima.y > 0.0 and dopo.y < prima.y - 0.3 and dopo.z > 0.5, "%s poi %s" % [prima, dopo])
	_tu.gira(deg_to_rad(-60.0), 0.0)
	await _giri(12)
	_conta("e quando è nell'inquadratura non c'è più", _comandi.archi_dei_colpi().all(func(a: Vector3) -> bool: return a.z <= 0.0), str(_comandi.archi_dei_colpi()))
	await _giri(80)
	_conta("dopo un secondo e un quinto non ne resta niente", _comandi.archi_dei_colpi().is_empty())
	# Le controprove: chi si vede non ha il segno, e da dietro non c'è mai.
	_mettiti_in_partenza()
	await _giri(20)
	_piene()
	_tu.incassa(0, _uno(5.0, 8.0))
	await _giri(6)
	_conta("chi ti colpisce da davanti non ha il segno", _comandi.archi_dei_colpi().all(func(a: Vector3) -> bool: return a.z <= 0.0), str(_comandi.archi_dei_colpi()))
	await _giri(80)
	await _guarda("dietro")
	_piene()
	_tu.incassa(0, _uno(175.0, 6.0))
	await _giri(6)
	_conta("da dietro il segno non c'è", _comandi.archi_dei_colpi().is_empty(), str(_comandi.archi_dei_colpi()))
	_via(_arena.avversari()[0])
	await _guarda("occhi")
	_in_fondo += 1


# ------------------------------------------------------------------ fuori, e di nuovo dentro

func _fuori_e_dentro() -> void:
	await _guarda("occhi")
	_mettiti_in_partenza()
	await _giri(20)
	_arena.call("_ricompari", _tu, _arena.avversari()[1])
	_conta("fuori si guarda da dietro, col corpo intero", _comandi.si_vede_fuori() and _lontano_dagli_occhi() > 1.0 and not _tu.dagli_occhi()
			and not bool(_tu.get("_solo_ombra")), "%.2f m" % _lontano_dagli_occhi())
	var giri := 0
	while _comandi.si_vede_fuori() and giri < 600:
		await process_frame
		giri += 1
	await _giri(3)
	_conta("e al rientro di nuovo dagli occhi, protetti", _tu.dagli_occhi() and _lontano_dagli_occhi() < 0.05 and _tu.immune())
	var b := _braccia()
	var sotto := _sullo_schermo(b.bocca()).y
	await _giri(30)
	_conta("con le mani che salgono da sotto", sotto > _sullo_schermo(b.bocca()).y + 0.05, "%.2f poi %.2f" % [sotto, _sullo_schermo(b.bocca()).y])
	# La fine: dove si guarda il personaggio, si guarda da dietro.
	_arena.call("_ferma_chi_gioca", true)
	_conta("a partita finita si torna da dietro", not _tu.dagli_occhi() and _tu.corpo().is_visible_in_tree() and _lontano_dagli_occhi() > 1.0)
	_arena.call("_ferma_chi_gioca", false)
	await _giri(3)
	_conta("e la partita dopo comincia dagli occhi", _tu.dagli_occhi() and _lontano_dagli_occhi() < 0.05)
	_in_fondo += 1


# ------------------------------------------------------------------ la palla

func _la_palla() -> void:
	await _apri("palestra", Modalita.PALLA)
	await _giri(30)
	var b := _braccia()
	var in_mano := b.get("_palla") as MeshInstance3D
	_conta("nella PALLA, senza palla la sinistra sta sul lanciadardi", not in_mano.visible and float(b.get("_in_mano")) == 0.0)
	var palla := _arena.palle().palle()[2]
	palla.in_campo_da(_tu.global_position + Vector3.UP, Vector3.ZERO)
	palla.prendi(_tu)
	await _giri(30)
	var dove := _sullo_schermo(in_mano.global_position)
	_conta("presa una palla la si vede in mano, a sinistra del mirino e in basso, del suo colore", in_mano.is_visible_in_tree()
			and in_mano.mesh == (palla.get("_globo") as MeshInstance3D).mesh and dove.x > 0.15 and dove.x < 0.45 and dove.y > 0.65 and dove.y < 0.98, str(dove))
	_arena.call("_lancia_la_tua")
	await _giri(3)
	_conta("lanciata, non c'è più", not in_mano.visible)
	await _giri(60)
	_conta("e la mano torna sul lanciadardi", float(b.get("_in_mano")) == 0.0)
	_in_fondo += 1


# ------------------------------------------------------------------ le porte del castello grande

## In ogni porta, addosso ai due stipiti e in mezzo, guardando da otto parti: gli occhi non stanno mai in un solido, e nemmeno gli angoli da cui si comincia
## a disegnare. Ci si va camminando contro lo stipite, come fa chi passa.
func _le_porte(mappa: String) -> void:
	Preferenze.scrivi("visuale", "occhi")
	await _apri(mappa, (Mappe.dati(mappa)["modi"] as Array)[0])
	var porte: Array = _arena.pianta().get("aperture", [])
	var dentro := PackedStringArray()
	var guardate := 0
	for porta: Dictionary in porte:
		var da := Vector2(porta["da"][0], porta["da"][1])
		var a := Vector2(porta["a"][0], porta["a"][1])
		var giro := rad_to_deg(atan2(-(a - da).orthogonal().x, -(a - da).orthogonal().y))
		for lato: float in [-1.0, 0.0, 1.0]:
			var mezzo := (da + a) * 0.5
			_tu.global_position = Vector3(mezzo.x, float(porta["quota"]) + 0.1, mezzo.y)
			_tu.ferma()
			_tu.punta(giro, 0.0)
			_dita.leva = Vector2(lato, 0.0)
			for i in 26 if lato != 0.0 else 4:
				await physics_frame
			_dita.leva = Vector2.ZERO
			for k in 8:
				_tu.gira(PI / 4.0, 0.0)
				await process_frame
				guardate += 1
				if _nel_solido():
					dentro.append("%s lato %d verso %d" % [porta["nome"], int(lato), k * 45])
	_conta("nelle %d porte gli occhi non sono mai in un muro (%s, %d sguardi)" % [porte.size(), mappa, guardate], dentro.is_empty() and guardate >= porte.size() * 24,
			"%d: %s" % [dentro.size(), ", ".join(dentro.slice(0, 4))])
	# La controprova: spinti a mano dentro a uno stipite, la stessa domanda se ne accorge.
	var trovato := false
	for muro: Dictionary in (_arena.pianta()["muri"] as Array).slice(0, 40):
		_tu.set_physics_process(false)
		var p: Array = muro.get("da", muro.get("centro", [0, 0]))
		_tu.global_position = Vector3(p[0], float(muro.get("quota", 0.0)), p[1])
		await physics_frame
		await process_frame
		trovato = trovato or _nel_solido()
	_tu.set_physics_process(true)
	_conta("(la controprova: dentro a un muro la domanda lo dice)", trovato)
	_in_fondo += 1


## **Su e giù per ogni scala**, di corsa, nel mezzo e strisciando sui due fianchi: gli occhi mai in un muro o in un soffitto, e la vista che
## accompagna i gradini. `scatto`: di quanto gli occhi salgono o scendono in un fotogramma più di quello che chiede la pendenza, a quella velocità.
const SCATTO_MASSIMO := 0.07

func _le_scale() -> void:
	var dentro := PackedStringArray()
	var scatti := []
	var guardate := 0
	for r: Dictionary in _arena.pianta().get("rampe", []) + _arena.pianta().get("scivoli", []):
		var da := Vector2(r["da"][0], r["da"][1])
		var a := Vector2(r["a"][0], r["a"][1])
		for su: bool in [true, false]:
			var via := da if su else a
			var verso := (a - da).normalized() * (1.0 if su else -1.0)
			var quota := float(r["quota_da"] if su else r["quota_a"])
			for lato: float in [0.0, -0.45, 0.45]:
				var p := via - verso * 0.4 + verso.orthogonal() * lato * (float(r["larghezza"]) - 0.7)
				_tu.global_position = Vector3(p.x, quota + 0.1, p.y)
				_tu.ferma()
				_tu.punta(rad_to_deg(atan2(-verso.x, -verso.y)), 0.0)
				for i in 6:
					await physics_frame
				if _nel_solido():          # la riga comincia in un muro: di lì non si passa
					continue
				_dita.leva = Vector2(signf(lato) * 0.25, -1.0)
				var prima := _tu.camera().global_position.y
				var a_terra := 0
				var pende := absf(float(r["quota_a"]) - float(r["quota_da"])) / da.distance_to(a) * Giocatore.VELOCITA / 60.0
				for i in int(60.0 * (da.distance_to(a) + 2.0) / Giocatore.VELOCITA):
					await physics_frame
					await process_frame
					guardate += 1
					var ora := _tu.camera().global_position.y
					# Chi vola giù dal colmo di un tetto cade, e non è uno scatto: si guarda chi ha i piedi a terra da un po'.
					a_terra = a_terra + 1 if _tu.is_on_floor() else 0
					if i > 8 and a_terra > 3:
						scatti.append([absf(ora - prima) - pende, "%s, %s, lato %.1f, fotogramma %d" % [r["nome"], "su" if su else "giù", lato, i]])
					prima = ora
					if _nel_solido():
						dentro.append("%s %s lato %.1f" % [r["nome"], "su" if su else "giù", lato])
				_dita.leva = Vector2.ZERO
	_conta("per le scale gli occhi non sono mai in un muro (%d sguardi)" % guardate, dentro.is_empty() and guardate > 100, "%d: %s" % [dentro.size(), ", ".join(dentro.slice(0, 4))])
	scatti.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	_conta("e la vista non scatta sui gradini (in un fotogramma, mai %.0f centimetri più della pendenza)" % (SCATTO_MASSIMO * 100.0), not scatti.is_empty() and scatti[0][0] < SCATTO_MASSIMO, "" if scatti.is_empty() else str(scatti.slice(0, 5)))
	print("     il più grosso %.3f m, uno su mille sopra %.3f m" % [scatti[0][0], scatti[scatti.size() / 1000][0]])
	_in_fondo += 1


## Se la camera, o uno degli angoli del piano da cui comincia a disegnare, sta in un solido.
func _nel_solido() -> bool:
	var c := _tu.camera()
	var alto := tan(deg_to_rad(c.fov) * 0.5) * c.near
	var largo := alto * SCHERMO.x / SCHERMO.y
	var domanda := PhysicsPointQueryParameters3D.new()
	domanda.collision_mask = Strati.SOLIDO
	domanda.exclude = [_tu.get_rid()]
	for q: Vector3 in [Vector3.ZERO, Vector3(largo, alto, -c.near), Vector3(-largo, alto, -c.near), Vector3(largo, -alto, -c.near), Vector3(-largo, -alto, -c.near)]:
		domanda.position = c.global_transform * q
		if not c.get_world_3d().direct_space_state.intersect_point(domanda, 1).is_empty():
			return true
	return false

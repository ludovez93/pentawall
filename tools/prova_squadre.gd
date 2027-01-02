extends SceneTree

## Collaudo della modalità **A SQUADRE** (tappa 26, pezzo 4, 30/12/2026): si sceglie e si ricorda, sei blu contro sei arancio, i dardi passano fra compagni, contano
## gli eliminati e basta, si rientra dalla propria parte e mai in due nello stesso posto, i segni dicono chi è chi anche dietro ai muri, i compagni si spargono,
## aiutano e si riparano, e la fine dice chi ha vinto.
##
## Uso:  godot --headless --fixed-fps 60 --path . -s tools/prova_squadre.gd [-- seme=26]

const ALTROVE := Vector3(0, -60, 0)
const MAPPA := "castellone"

var _errori := 0
var _prove := 0
## Quante parti sono arrivate in fondo: uno script che inciampa salta il resto e prosegue lo stesso (22/12/2026).
var _finite := 0
var _parti := 0
var _arena: Arena
var _comandi: Comandi
var _tu: Giocatore


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	var seme := 26
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seme="):
			seme = int(a.trim_prefix("seme="))
	seed(seme)
	await process_frame
	await _parte(_si_sceglie)
	Arena.mappa = MAPPA
	Arena.modo_partita = true
	Modalita._scelta = Modalita.SQUADRE
	_arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(_arena)
	while _arena.giocatore() == null or _arena.giocatore().comandi == null:
		await process_frame
	_tu = _arena.giocatore()
	_comandi = _tu.comandi
	await _al_via()
	for come: Callable in [_la_regola, _chi_c_e, _da_dove_si_parte, _i_dardi_fra_compagni, _il_compagno_si_scosta, _una_raffica_alla_volta, _gli_eliminati, _le_cose_in_campo, _i_segni, _le_punte_non_mentono, _un_nome_solo, _il_mirino, _i_consigli_arrivano, _il_primo_minuto, _il_centro_libero, _dove_si_va, _il_segno_non_saltella, _il_rientro, _la_sonda, _i_compagni_giocano,
			_chi_ha_poca_vita, _la_fine, _il_pareggio, _si_torna_allo_scontro]:
		await _parte(come)
	_conta("le prove sono arrivate in fondo", _finite == _parti and _parti == 25, "%d parti su %d" % [_finite, _parti])
	print("\n%d prove, %d errori" % [_prove, _errori])
	quit(1 if _errori > 0 else 0)


func _parte(come: Callable) -> void:
	_parti += 1
	if await come.call():
		_finite += 1
	# Chi è stato eliminato per ultimo rientra al giro dopo: si aspetta, o ricompare in mezzo alla prova seguente.
	await process_frame
	await process_frame


# ------------------------------------------------------------------ la scelta

func _si_sceglie() -> bool:
	var quale := Mappe.scelta()
	var modo := Modalita.scelta()
	_conta("le modalità di prima hanno il loro numero, e quella nuova viene dopo", Modalita.NOMI.slice(0, 3) == ["SCONTRO", "GARA", "PALLA"] and Modalita.SQUADRE == 3
			and Modalita.NOMI.size() == 4 and Modalita.RIGHE.size() == 4 and Modalita.CHIAVI.size() == 4)
	Mappe._scelta = "palestra"
	Mappe._per_modo = {Modalita.SCONTRO: "palestra"}
	_conta("scelta A squadre la Home propone il castello grande, e lo Scontro ritrova la sua mappa", Mappe.per(Modalita.SQUADRE) == MAPPA and Mappe.per(Modalita.SCONTRO) == "palestra")
	_conta("  e solo lì ci si gioca", Mappe.pronte().filter(func(m: String) -> bool: return Mappe.ci_si_gioca(m, Modalita.SQUADRE)) == [MAPPA] and not Mappe.da_scegliere(Modalita.SQUADRE))
	Modalita.scegli(Modalita.SQUADRE)
	Modalita._scelta = -1
	_conta("la scelta resta sul telefono", Modalita.scelta() == Modalita.SQUADRE and Modalita.a_squadre() and Mappe.a_squadre(MAPPA) and not Mappe.a_squadre("palestra"))
	_conta("sono sei per squadra, chi gioca compreso", Arena.nomi_per(MAPPA).size() == Modalita.PER_SQUADRA * 2 - 1
			and Arena.nomi_per(MAPPA).filter(func(n: String) -> bool: return Corpo.squadra_di(n) == 0).size() == Modalita.PER_SQUADRA - 1)
	_conta("la riga della Home dice i dieci minuti e il traguardo, e quella della mappa sei contro sei", Modalita.RIGHE[3].contains(str(Modalita.TRAGUARDO)) and Modalita.RIGHE[3].begins_with("Dieci minuti") and is_equal_approx(Squadre.DURATA, 600.0) and Mappe.riga(MAPPA, 3).contains("sei contro sei")
			and Mappe.riga(MAPPA, 0).contains("in dieci"))
	Modalita.scegli(modo)
	Mappe._scelta = quale
	Mappe._per_modo = {}
	Mappe._scelta = ""
	return true


# ------------------------------------------------------------------ in campo

## Chi sei e che cosa fai si legge mentre il conto scende, in ogni partita, anche in quelle dopo; al VIA se ne va e cominciano i consigli.
func _la_regola() -> bool:
	var di_prima := root.size
	var letto := []
	for schermo: Vector2i in [Vector2i(854, 390), Vector2i(667, 375)]:
		root.size = schermo
		_arena.rigioca()
		await _passano(1.0)
		var quadro: QuadroVisiera = _comandi.get("_quadro")
		Penna.registro.clear()
		Penna.registra = true
		for tela in quadro.get_children():
			(tela as CanvasItem).queue_redraw()
		await _passano(0.05)
		Penna.registra = false
		var frase := ""
		var dove := Rect2()
		for s: Dictionary in Penna.registro:
			if String(s["testo"]) in ["Sei dei ", "BLU", ": elimina gli ", "ARANCIO", ", avete 10 minuti"]:
				frase += s["testo"]
				dove = s["riquadro"] if not dove.has_area() else dove.merge(s["riquadro"])
		var u := Visiera.unita(root.get_visible_rect().size)
		# Sotto all'orologio e sopra al numero del conto; mentre scende niente consigli.
		var libero := dove.position.y > 57.0 * u and dove.end.y < 125.0 * u and root.get_visible_rect().encloses(dove)
		letto.append([frase, libero, _arena.conto_alla_rovescia() > 0.0, _comandi.testo_del_consiglio()])
	Penna.registro.clear()
	_conta("durante il 3-2-1 si legge «Sei dei BLU: elimina gli ARANCIO, avete 10 minuti», in ogni partita, e nessun consiglio", letto.all(func(q: Array) -> bool:
		return q == ["Sei dei BLU: elimina gli ARANCIO, avete 10 minuti", true, true, ""]), str(letto))
	root.size = di_prima
	while _arena.conto_alla_rovescia() > 0.0 or _arena.avversari().size() < Arena.nomi_per(Arena.mappa).size():
		await process_frame
	await _passano(0.5)
	_conta("  al VIA se ne va", (_comandi.call("testo_della_regola") if _comandi.has_method("testo_della_regola") else "manca") == "" and not (_comandi.get("_quadro").get("_regola") as Control).visible)
	_ferma_tutti()
	return true


func _chi_c_e() -> bool:
	var tutti := _arena.avversari()
	var miei := _blu()
	var loro := _arancio()
	_conta("in campo cinque compagni e sei arancio", miei.size() == Modalita.PER_SQUADRA - 1 and loro.size() == Modalita.PER_SQUADRA and tutti.size() == miei.size() + loro.size())
	_conta("la divisa è della squadra, anche per i pezzi che volano", tutti.all(_in_divisa))
	_conta("contorno e anello sono del colore della squadra, mai lime", tutti.all(_coi_suoi_segni))
	_conta("  e l'anello degli arancio è a pezzi: si distingue anche senza colore", loro.all(func(b: Avversario) -> bool: return b._anello.mesh is ArrayMesh)
			and miei.all(func(b: Avversario) -> bool: return b._anello.mesh is TorusMesh))
	_conta("gli arancio hanno la barra arancio, i compagni nessuna", loro.all(func(b: Avversario) -> bool: return b._barra != null and b._barra.texture == Avversario.disegno_della_barra(1.0, false, true))
			and miei.all(func(b: Avversario) -> bool: return b._barra == null))
	await _passano(0.2)
	_conta("  e il nome nel mondo solo gli arancio", miei.all(func(b: Avversario) -> bool: return not b._targhetta.visible))
	_conta("si gioca dieci minuti, a %d eliminati" % Modalita.TRAGUARDO, is_equal_approx(float(_arena.get("_durata")), 600.0) and _arena.squadre() != null and _arena.squadre().punti == [0, 0])
	return true


func _coi_suoi_segni(b: Avversario) -> bool:
	var contorno: Color = (b._contorni[1]["materiale"] as StandardMaterial3D).albedo_color
	return _vicini(Color(contorno, 1.0), Corpo.SEGNI[b.squadra]) and b._tinta_dei_segni() == Corpo.SEGNI[b.squadra]


func _in_divisa(b: Avversario) -> bool:
	var sua := Corpo.SQUADRE[b.squadra]
	return Corpo.squadra_di(b.personaggio) == b.squadra and Corpo.colore_di(b.personaggio) == sua and Scintille._colori_della_divisa(b.personaggio)[0] == sua \
			and Scintille._scoppio_di(b.personaggio) == (Scintille.SCOPPI["TU"] if b.con_te else Scintille.SCOPPIO_DEL_DARDO)


func _senza_squadra(b: Avversario) -> bool:
	return b.squadra == -1 and not b.con_te and b.amici.is_empty() and b._tinta_dei_segni() == Corpo.SEGNI[1] and b._anello.mesh is TorusMesh


func _da_dove_si_parte() -> bool:
	var posti: Array = _arena.pianta()["partenze"]
	var vicini := INF
	var male := PackedStringArray()
	for i in posti.size():
		var qui := _arena._dove_partenza(i)
		if Vector2(qui.x, 0).x * (-1.0 if i < Modalita.PER_SQUADRA else 1.0) < 20.0:
			male.append("%d è a metà campo" % i)
		if not _arena._si_corre(qui, float(posti[i]["giro"])):
			male.append("%d non corre" % i)
		for k in i:
			vicini = minf(vicini, qui.distance_to(_arena._dove_partenza(k)))
	_conta("si parte ognuno coi suoi, blu a ponente e arancio a levante, e da ogni posto si corre dritto", male.is_empty() and posti.size() == Modalita.PER_SQUADRA * 2, " ".join(male))
	_conta("  mai due nello stesso posto", vicini > 2.5, "%.1f m" % vicini)
	return true


# ------------------------------------------------------------------ i dardi

func _i_dardi_fra_compagni() -> bool:
	var amico := _blu()[0]
	var lui := _arancio()[0]
	var qui := _in_mezzo()
	_metti(_tu, qui)
	_tu.global_position = qui
	amico.global_position = qui + Vector3(0, 0, -3.0)
	lui.global_position = qui + Vector3(0, 0, -7.0)
	await _passano(0.1)
	_senza_pace()
	_dardo(_tu, lui, _tu._non_prende())
	await _passano(0.5)
	_conta("il dardo di chi gioca passa attraverso al compagno e prende l'arancio dietro", _vita(amico) == 5.0 and _vita(lui) == 4.0, "%.0f e %.0f" % [_vita(amico), _vita(lui)])
	_senza_pace()
	_dardo(amico, lui, amico._non_prende())
	await _passano(0.5)
	_conta("  e quello di un compagno passa attraverso agli altri", _vita(lui) == 3.0)
	_tu.global_position = qui + Vector3(0, 0, -3.0)
	amico.global_position = qui
	await _passano(0.1)
	_senza_pace()
	_dardo(amico, lui, amico._non_prende())
	await _passano(0.5)
	_conta("  chi gioca compreso", _vita(_tu) == 5.0 and _vita(lui) == 2.0)
	_dardo(lui, _tu, lui._non_prende())
	await _passano(0.5)
	_conta("quello di un arancio invece colpisce", _vita(_tu) == 4.0)
	_arena._su_colpo_valido(amico, 10, 0, _tu)
	_conta("e se un colpo fra compagni arrivasse lo stesso, non toglie e non conta", _vita(_tu) == 4.0 and _arena.squadre().punti == [0, 0])
	# Davanti a lui c'è chi gioca, e dietro l'arancio: lo vede lo stesso.
	amico.bersaglio = lui
	amico._posizione_vista = lui.global_position
	_conta("un compagno in mezzo non copre la vista", amico._guarda_se_lo_vede())
	amico.bersaglio = null
	_tutti_a_posto()
	return true


func _gli_eliminati() -> bool:
	var lui := _arancio()[0]
	var amico := _blu()[0]
	lui.global_position = _in_mezzo()
	_senza_pace()
	for i in 5:
		_colpo(lui, 0)
	_conta("al quinto colpo è fuori: un eliminato alla squadra e a chi l'ha preso, un'uscita a lui", _arena.squadre().punti == [1, 0] and int(_riga(_tu)["eliminazioni"]) == 1
			and int(_riga(lui)["uscite"]) == 1)
	_conta("  nessun punto a nessuno, e nessun bottino a terra", _arena.classifica().all(func(r: Dictionary) -> bool: return int(r["punti"]) == 0) and Pillole.a_terra.is_empty())
	_conta("  e la scritta dice «%s», non i punti" % Comandi.UNO_IN_PIU, _scritte() == [Comandi.UNO_IN_PIU], str(_scritte()))
	await _passano(0.3)
	_conta("chi rientra ha due secondi e mezzo di protezione, anche se non è chi gioca", float(lui.get("_immunita")) > 2.0 and _vita(lui) == 5.0, "%.1f" % float(lui.get("_immunita")))
	_senza_pace()
	for i in 5:
		lui._su_colpo(amico, amico.global_position, Vector3.UP, 0)
	_conta("un arancio che elimina un blu porta un punto agli arancio", _arena.squadre().punti == [1, 1] and int(_riga(lui)["eliminazioni"]) == 1 and int(_riga(amico)["uscite"]) == 1)
	await process_frame
	await process_frame
	var quadro: QuadroVisiera = _comandi.get("_quadro")
	_conta("in alto le due squadre al posto dei primi tre, e a destra «Tu» coi tuoi eliminati", quadro.squadre == [1, 1] and quadro.righe.is_empty() and quadro.posto == 1 and quadro.sotto == "Tu"
			and quadro.vita == 1.0, quadro.sotto)
	await _i_tuoi_staccati(quadro)
	_conta("chi elimina chi non si dice, se non c'entri", _comandi.testo_della_notizia() == "" and _comandi.testo_annunciato() == "", _comandi.testo_della_notizia() + _comandi.testo_annunciato())
	# Un arancio che ho appena colpito io, finito da un compagno.
	_senza_pace()
	_colpo(lui, 0)
	for i in 4:
		amico._su_colpo(lui, lui.global_position, Vector3.UP, 0)
	_conta("  se l'avevi colpito tu sì", _comandi.testo_della_notizia().begins_with("Tu e "), _comandi.testo_della_notizia())
	_tutti_a_posto()
	return true


## I tuoi eliminati non sembrano il punteggio degli arancio: «Tu» accanto al numero, e in mezzo almeno sessanta punti vuoti. Sul telefono e a 667 × 375.
func _i_tuoi_staccati(quadro: QuadroVisiera) -> void:
	var di_prima := root.size
	var male := PackedStringArray()
	for schermo: Vector2i in [Vector2i(854, 390), Vector2i(667, 375)]:
		root.size = schermo
		await _passano(0.1)
		var u := Visiera.unita(root.get_visible_rect().size)
		_arena._righe_di(_tu)["eliminazioni"] = 28
		_arena.squadre().punti = [30, 33]
		Penna.registro.clear()
		Penna.registra = true
		quadro.queue_redraw()
		await _passano(0.1)
		Penna.registra = false
		var posti := {}
		for s: Dictionary in Penna.registro:
			posti[s["testo"]] = s["riquadro"]
		if not posti.has("Tu") or not posti.has("28") or not posti.has("ARANCIO"):
			male.append("%s: si legge %s" % [schermo, posti.keys()])
			continue
		var tu: Rect2 = posti["Tu"]
		var numero: Rect2 = posti["28"]
		var loro: float = maxf((posti["ARANCIO"] as Rect2).end.x, (posti["33"] as Rect2).end.x)
		if numero.position.x - tu.end.x > 14.0 * u or numero.position.x < tu.end.x or tu.position.x - loro < 60.0 * u:
			male.append("%s: arancio fino a %.0f, Tu %.0f-%.0f, numero da %.0f" % [schermo, loro / u, tu.position.x / u, tu.end.x / u, numero.position.x / u])
	Penna.registro.clear()
	_conta("  «Tu 28» sta staccato dagli arancio, anche a 667 × 375", male.is_empty(), "; ".join(male))
	root.size = di_prima
	_arena.squadre().punti = [1, 1]
	_arena._righe_di(_tu)["eliminazioni"] = 1
	await _passano(0.1)


func _le_cose_in_campo() -> bool:
	var sfere: Potenziamenti = _arena.get("_potenziamenti")
	var tipi := {}
	for s: Dictionary in sfere._sfere:
		if float(s["attesa"]) <= 0.0:
			tipi[s["tipo"]] = true
	_conta("in campo solo le sfere che servono a una squadra", tipi.has("turbo") and tipi.has("radar") and not tipi.has("doppio") and not tipi.has("ladro"), str(tipi.keys()))
	_conta("  e nessun bersaglio bonus acceso", _arena.bersagli_bonus().all(func(b: BersaglioBonus) -> bool: return not b.acceso()))
	var lui := _arancio()[0]
	var amico := _blu()[0]
	sfere._effetti[_tu.get_instance_id()] = {"fulmine": 3.0}
	sfere._aggiorna_le_spinte()
	_conta("il FULMINE frena gli arancio e non i compagni", lui.spinta < 1.0 and amico.spinta == 1.0 and sfere.rallentato(lui) > 0.0 and sfere.rallentato(amico) == 0.0)
	sfere._effetti[_arancio()[1].get_instance_id()] = {"fulmine": 3.0}
	sfere._aggiorna_le_spinte()
	_conta("  in due insieme, uno per squadra, frenano tutte e due le squadre", lui.spinta < 1.0 and amico.spinta < 1.0 and _tu.spinta < 1.0, "%.2f, %.2f, %.2f" % [lui.spinta, amico.spinta, _tu.spinta])
	sfere.riparti()
	return true


# ------------------------------------------------------------------ chi è chi

func _i_segni() -> bool:
	var segni := _comandi.compagni()
	var amico := _blu()[0]
	var lui := _arancio()[0]
	var qui := _in_mezzo()
	_metti(_tu, qui)
	_tu.punta(0.0, 0.0)
	amico.global_position = qui + Vector3(1.0, 0, -14.0)
	lui.global_position = qui + Vector3(-1.5, 0, -14.0)
	await _passano(0.4)
	var visti := segni.in_mostra()
	_conta("un compagno in vista ha il suo segno, col nome", visti.any(func(s: Dictionary) -> bool: return s["chi"] == amico and s["col_nome"] and not s["coperto"]), str(visti.size()))
	_conta("  e gli arancio no", not visti.any(func(s: Dictionary) -> bool: return not (s["chi"] as Avversario).con_te))
	amico.global_position = qui + Vector3(1.0, 0, -4.0)
	await _passano(0.3)
	_conta("da vicino resta solo la punta", segni.in_mostra().any(func(s: Dictionary) -> bool: return s["chi"] == amico and not s["col_nome"]))
	# Dietro a un muro: sotto ai piedi, un piano sotto.
	amico.global_position = qui + Vector3(0.5, -4.0, -14.0)
	await _passano(0.3)
	amico.visible = false       # come fa `VistaCorpi` con chi non si può vedere
	await process_frame
	_conta("dietro a un muro si vede lo stesso", segni.in_mostra().any(func(s: Dictionary) -> bool: return s["chi"] == amico and s["coperto"] and s["col_nome"]))
	_conta("  il nome di un arancio nel mondo invece lo coprono i muri", not lui._targhetta.no_depth_test and not lui._barra.no_depth_test)
	# Il suo nome e quello di un arancio nello stesso punto, lui davanti: tace il suo, la punta resta.
	amico.visible = true
	lui.visible = true
	lui.global_position = qui + Vector3(-1.5, 0, -14.0)
	amico.global_position = qui + Vector3(-1.4, 0, -13.0)
	await _passano(0.3)
	_conta("dove c'è il nome di un arancio quello di un compagno tace", lui.nome_acceso() and segni.in_mostra().any(func(s: Dictionary) -> bool: return s["chi"] == amico and not s["col_nome"]), "%s" % lui.nome_acceso())
	_senza_pace()
	amico.visible = true
	lui.visible = true
	_conta("il segno d'anticipo non si mette mai su un compagno", not amico.si_anticipa() and lui.si_anticipa(), "%s %s %s %s" % [lui.visible, lui._fantasma, lui._festa, lui.immune()])
	_tutti_a_posto()
	return true


func _ha_la_punta(chi: Avversario) -> bool:
	return _comandi.compagni().in_mostra().any(func(s: Dictionary) -> bool: return s["chi"] == chi)


## La punta di un compagno non sta mai sulla testa di un arancio che gli è davanti: «Nebbia» sopra a Duna.
func _le_punte_non_mentono() -> bool:
	var amico := _blu()[0]
	var lui := _arancio()[0]
	var qui := _in_mezzo()
	_metti(_tu, qui)
	_tu.punta(0.0, 0.0)
	var camera := _tu.camera()
	await _passano(0.3)
	# Sulla stessa riga dello sguardo, ognuno alla sua distanza dalla camera.
	var occhio := camera.global_position
	var verso := (qui + Vector3(2.0, 0, -9.0) - Vector3(occhio.x, qui.y, occhio.z)).normalized()
	var a := func(metri: float) -> Vector3: return Vector3(occhio.x, qui.y, occhio.z) + verso * metri
	lui.global_position = a.call(10.0)
	amico.global_position = a.call(13.0)
	await _passano(0.5)
	_conta("la punta di un compagno dietro a un arancio in vista si spegne", lui.visible and not _ha_la_punta(amico))
	lui.global_position = a.call(16.0)
	await _passano(0.5)
	_conta("  se è il compagno quello davanti resta", _ha_la_punta(amico))
	lui.global_position = a.call(10.0) + Vector3(-4.0, 0, 0)
	await _passano(0.5)
	_conta("  e anche se l'arancio è di fianco", _ha_la_punta(amico))
	# L'arancio sotto al pavimento: non si vede, e non c'è niente da smentire.
	lui.global_position = a.call(10.0) + Vector3(0, -3.2, 0)
	amico.global_position = a.call(13.0) + Vector3(0, -3.0, 0)
	await _passano(0.5)
	_conta("  o se l'arancio non si vede", _ha_la_punta(amico))
	_tutti_a_posto()
	return true


## Dei nomi degli arancio se ne legge uno, il più vicino al mirino, e la barra resta a tutti; sotto alla riga degli eliminati nessun nome.
func _un_nome_solo() -> bool:
	var tre: Array[Avversario] = _arancio().slice(0, 3)
	var qui := _in_mezzo()
	_metti(_tu, qui)
	_tu.punta(0.0, 0.0)
	for i in 3:
		tre[i].global_position = qui + Vector3([-2.4, 0.6, 3.6][i], 0, -12.0)
	await _passano(0.6)
	var accesi := tre.filter(func(b: Avversario) -> bool: return b.nome_acceso())
	_conta("con tre arancio in vista si legge un nome solo, quello più vicino al mirino", accesi == [tre[1]], str(accesi.map(func(b: Avversario) -> String: return b.personaggio)))
	_conta("  e la barra ce l'hanno tutti", tre.all(func(b: Avversario) -> bool: return b._barra.visible))
	_tu.punta(-18.0, 0.0)
	await _passano(0.6)
	accesi = tre.filter(func(b: Avversario) -> bool: return b.nome_acceso())
	_conta("  girandosi verso un altro il nome passa a lui", accesi == [tre[2]], str(accesi.map(func(b: Avversario) -> String: return b.personaggio)))
	# Fra due alla stessa distanza dal mirino il nome non balla.
	_tu.punta(0.0, 0.0)
	tre[2].global_position = ALTROVE
	await _passano(0.4)
	var prima: Avversario = null
	var cambi := 0
	for k in 40:
		for i in 2:
			tre[i].global_position = qui + Vector3([-1.0, 1.0][i] + (0.12 if k % 2 == 0 else -0.12), 0, -12.0)
		await _passano(0.05)
		for b: Avversario in tre:
			if b.nome_acceso() and b != prima:
				cambi += int(prima != null)
				prima = b
	_conta("  e fra due pari non balla", cambi <= 1, "%d cambi" % cambi)
	# La riga degli eliminati, sopra a un nome.
	tre[1].global_position = ALTROVE
	_comandi.notizia("Tu e Corvo avete eliminato Mosto")
	var quadro: QuadroVisiera = _comandi.get("_quadro")
	var riga: Rect2 = quadro.call("ingombro_della_notizia") if quadro.has_method("ingombro_della_notizia") else Rect2()
	var camera := _tu.camera()
	tre[0].global_position = camera.project_position(riga.get_center(), 12.0) - Vector3(0, 2.6, 0)
	await _passano(0.4)
	var sotto := tre[0].rettangolo_del_nome(camera)
	_conta("  la riga degli eliminati non passa sopra a un nome", riga.has_area() and sotto.intersects(riga) and not tre[0].nome_acceso(), "riga %s, nome %s" % [riga, sotto])
	_comandi.notizia("")
	await _passano(0.4)
	_conta("  finita la riga il nome torna", tre[0].nome_acceso())
	_tutti_a_posto()
	return true


func _il_mirino() -> bool:
	var amico := _blu()[0]
	var lui := _arancio()[0]
	var qui := _in_mezzo()
	_metti(_tu, qui)
	_tu.punta(0.0, 0.0)
	await _passano(0.5)
	var camera := _tu.camera()
	var avanti := -camera.global_transform.basis.z
	var punto := camera.global_position + avanti * 11.0
	amico.global_position = Vector3(punto.x, punto.y - 1.1, punto.z)
	await _passano(0.2)
	_conta("col mirino su un compagno lo dice, col suo nome", _comandi.sotto_al_mirino() == Esito.nome(amico.personaggio), _comandi.sotto_al_mirino())
	amico.global_position = ALTROVE
	lui.global_position = Vector3(punto.x, punto.y - 1.1, punto.z)
	await _passano(0.2)
	_conta("  su un arancio no", _comandi.sotto_al_mirino() == "")
	_tutti_a_posto()
	return true


## Ogni consiglio delle squadre arriva, se quelli prima sono già stati fatti.
func _i_consigli_arrivano() -> bool:
	var di_prima := Preferenze.file
	Preferenze.usa("user://prova_squadre_consigli.cfg")
	Preferenze.ricomincia()
	for uno: Array in Consigli.A_OCCASIONE:
		Preferenze.segna_visto(Consigli.chiave(Modalita.SQUADRE, uno[0]))
	var arrivati := []
	var quali := (Consigli.TESTI[Modalita.SQUADRE] as Array).map(func(uno: Array) -> String: return uno[0])
	for quale: String in quali:
		var giro := Consigli.new()
		giro.riparti(Modalita.SQUADRE)
		giro.passa(0.1, func(_q: String) -> bool: return false, _arena._e_il_momento)
		arrivati.append(giro.in_mostra())
		Preferenze.segna_visto(Consigli.chiave(Modalita.SQUADRE, quale))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Preferenze.file))
	Preferenze.usa(di_prima)
	_conta("i quattro consigli delle squadre arrivano tutti, uno dopo l'altro", arrivati == quali, str(arrivati))
	return true


## La prima partita: finché si leggono i primi consigli e non si è sparato, gli arancio non prendono di mira chi gioca e non gli vanno incontro.
func _il_primo_minuto() -> bool:
	_tutti_a_posto()
	var lui := _arancio()[0]
	_metti(_tu, _in_mezzo())
	_metti(lui, _in_mezzo() + Vector3(0, 0, -7.0))
	_senza_pace()
	_arena.set("_quiete", false)
	await physics_frame
	var squadre := _arena.squadre()
	_conta("(la premessa: in una partita qualunque l'arancio sceglie chi gioca)", squadre.chi_attaccare(lui) == _tu)
	_arena.set("_quiete", true)
	_conta("nella prima, finché si leggono i consigli, non lo sceglie", squadre.chi_attaccare(lui) != _tu)
	_arena.set("_quiete", false)
	return true


## Un compagno fermo davanti alla canna si leva di lì; uno di fianco resta dov'è.
func _il_compagno_si_scosta() -> bool:
	_tutti_a_posto()
	_metti(_tu, _in_mezzo())
	_tu.punta(0.0, 0.0)
	var suo := _blu()[0]
	var fianco := _blu()[1]
	_metti(suo, _in_mezzo() + Vector3(0.1, 0, -3.0))
	_metti(fianco, _in_mezzo() + Vector3(-2.6, 0, -3.0))
	for uno in [suo, fianco]:
		uno.punta_a(_arancio()[0])
		# Chi sta al riparo non ha altro da fare che stare fermo, finché la vita non è tornata.
		_riga(uno)["vita"] = 3.0
		_arena._mostra_la_vita(_arena._riga_di(uno))
		uno.riparati(uno.global_position, uno.global_position)
		uno.set_physics_process(true)
	await _passano(0.8)
	_conta("un compagno fermo davanti alla canna si scosta di un metro", absf(suo.global_position.x - _tu.global_position.x) > 0.9, "%.2f m" % (suo.global_position.x - _tu.global_position.x))
	_conta("e uno di fianco resta dov'è", absf(fianco.global_position.x - _tu.global_position.x + 2.6) < 0.4, "%.2f m" % (fianco.global_position.x - _tu.global_position.x))
	await _passano(0.6)
	_conta("e lì si ferma, non scappa via", absf(suo.global_position.x - _tu.global_position.x) < 2.2, "%.2f m" % (suo.global_position.x - _tu.global_position.x))
	_tutti_a_posto()
	return true


## **In due contro chi gioca non ci si somma** (la critica: da piena a un colpo dalla fine in 0,8 secondi). Due arancio che non sbagliano mai, a cinque e a nove metri, per venti
## secondi: dal primo al quarto colpo passa sempre almeno un secondo e mezzo (cinque centesimi li può mangiare chi si avvicina), e tirano tutti e due.
func _una_raffica_alla_volta() -> bool:
	_tutti_a_posto()
	_metti(_tu, _in_mezzo())
	_tu.punta(0.0, 0.0)
	_arena.set("_quiete", false)
	var due := [_arancio()[0], _arancio()[1]]
	var mira: Variant = Squadre.taratura.get("su_di_te")
	Squadre.taratura["su_di_te"] = 0.0
	var colpi: Array[Array] = []
	var segna := func(chi: Object, _punti: int, _muri: int) -> void: colpi.append([Engine.get_physics_frames() / 60.0, chi])
	_tu.preso_da.connect(segna)
	for i in 2:
		_metti(due[i], _in_mezzo() + Vector3([1.5, -2.0][i], 0, [-5.0, -9.0][i]))
		due[i].set_physics_process(true)
	for f in 1200:
		for uno: Avversario in due:
			uno.punta_a(_tu)
		_riga(_tu)["vita"] = 5.0
		_metti(_tu, _in_mezzo())
		await physics_frame
	_tu.preso_da.disconnect(segna)
	if mira != null:
		Squadre.taratura["su_di_te"] = mira
	var meno := INF
	for i in colpi.size() - 3:
		meno = minf(meno, colpi[i + 3][0] - colpi[i][0])
	var suoi := colpi.filter(func(c: Array) -> bool: return c[1] == due[0]).size()
	_conta("(la premessa: in due lo colpiscono di continuo)", colpi.size() > 24 and suoi > 6 and colpi.size() - suoi > 6, "%d e %d" % [suoi, colpi.size() - suoi])
	_conta("in due contro chi gioca, dal primo al quarto colpo passa almeno un secondo e mezzo", meno >= 1.45, "%.2f s" % meno)
	_tutti_a_posto()
	return true


## Mentre si spara, nel terzo di mezzo dello schermo non si scrive niente: né i nomi dei compagni, né «è dei tuoi», né un avviso, né un consiglio. Le punte restano.
func _il_centro_libero() -> bool:
	var di_prima := root.size
	root.size = Vector2i(854, 390)
	var qui := _in_mezzo()
	_metti(_tu, qui)
	_tu.punta(0.0, 0.0)
	await _passano(2.6)
	var camera := _tu.camera()
	var punto := camera.global_position - camera.global_transform.basis.z * 11.0
	_blu()[0].global_position = Vector3(punto.x, punto.y - 1.1, punto.z)
	_blu()[1].global_position = qui + Vector3(3.4, 0, -14.0)
	_blu()[2].global_position = qui + Vector3(-3.0, 0, -16.0)
	_comandi.consiglia("Prova", "Un consiglio qualunque.")
	var letti := []
	for sparando: bool in [false, true]:
		var qui_dentro := {}
		if sparando:
			_tu.call("_tira", 0.2, 0.0)
		# I disegni chiesti prima si fanno al fotogramma dopo, con quello che c'era.
		await _passano(0.05)
		Penna.registro.clear()
		Penna.registra = true
		for k in 8:
			if sparando:
				_tu.call("_tira", 0.2, 0.0)
			if k == 2:
				_comandi.annuncia("BLU IN TESTA")
			await _passano(0.1)
			for nodo in [_comandi.get("_mirino"), _comandi.get("_disegno")] + _comandi.get("_quadro").get_children() + _comandi.compagni().get_children():
				(nodo as CanvasItem).queue_redraw()
			_blu()[0].global_position = Vector3(punto.x, punto.y - 1.1, punto.z)
		Penna.registra = false
		var terzo := Rect2(root.get_visible_rect().size / 3.0, root.get_visible_rect().size / 3.0)
		for s: Dictionary in Penna.registro:
			if (s["riquadro"] as Rect2).intersects(terzo) and float((s["colore"] as Color).a) > 0.0:
				qui_dentro[s["testo"]] = (s["riquadro"] as Rect2)
		letti.append(qui_dentro)
		_comandi.annuncia("")
	Penna.registro.clear()
	_conta("(da fermi in mezzo si leggono i nomi dei compagni)", letti[0].size() >= 2, str(letti[0]))
	_conta("mentre si spara in mezzo non si scrive niente", letti[1].is_empty(), str(letti[1]))
	_conta("  le punte dei compagni restano", _comandi.compagni().in_mostra().size() >= 2)
	_comandi.consiglia("")
	root.size = di_prima
	_tutti_a_posto()
	await _passano(2.2)
	return true


# ------------------------------------------------------------------ dove si va

func _mostrato() -> String:
	return _comandi.call("punto_caldo_mostrato") if _comandi.has_method("punto_caldo_mostrato") else "non c'è"


## Si combatte là: i colpi sono di adesso, e restano finché la prova dura.
func _si_combatte_in(posti: Array[Vector3]) -> void:
	var squadre := _arena.squadre()
	squadre._mischie.clear()
	for p in posti:
		for k in 3:
			squadre._mischie.append([p + Vector3(k * 0.5, 0, 0), squadre._orologio + 60.0])
	squadre.set("_punto_da", -100.0)


## Il segno di dove si combatte: quando compare, i suoi tre casi, e quando se ne va.
func _dove_si_va() -> bool:
	var di_prima := root.size
	root.size = Vector2i(854, 390)
	var lui := _arancio()[0]
	var qui := _in_mezzo()
	_metti(_tu, qui)
	_tu.punta(0.0, 0.0)
	_arena.squadre()._giri.clear()
	# Se ne vede uno: niente segno, per quanto si combatta altrove.
	lui.global_position = qui + Vector3(1.0, 0, -12.0)
	_si_combatte_in([qui + Vector3(0, 0, -17.0)])
	await _passano(5.0)
	_conta("finché si vede un arancio il segno di dove si combatte non c'è", _mostrato() == "", _mostrato())
	lui.global_position = ALTROVE
	await _passano(3.0)
	var presto := _mostrato()
	await _passano(1.5)
	_conta("  da quattro secondi senza vederne c'è, sul posto in vista, coi metri", presto == "" and _mostrato() == "in vista" and _comandi._freccia_testo == "17 m",
			"a 3 s «%s», poi «%s», %s" % [presto, _mostrato(), _comandi._freccia_testo])
	_conta("  e sta sopra al posto, non sul mirino", _comandi.dove_il_segnalino().y < root.get_visible_rect().size.y * 0.5, str(_comandi.dove_il_segnalino()))
	# Dietro ai muri: il chiostro, dall'altra parte del castello, ma davanti.
	var lontano := qui + Vector3(3.0, 0, -60.0)
	_si_combatte_in([lontano])
	await _passano(0.5)
	_conta("  coperto dai muri si vede lo stesso", _mostrato() == "coperto", _mostrato())
	# Un compagno proprio lì: la sua punta copriva i metri.
	var amico := _blu()[0]
	amico.global_position = qui + (lontano - qui) * 0.22
	await _passano(0.5)
	var sopra := _ha_la_punta(amico)
	amico.global_position += Vector3(4.0, 0, 0)
	await _passano(0.5)
	_conta("  e nessuna punta si mette sopra ai suoi metri", not sopra and _ha_la_punta(amico), "sopra %s, di fianco %s" % [sopra, _ha_la_punta(amico)])
	amico.global_position = ALTROVE
	_tu.punta(180.0, 0.0)
	await _passano(0.3)
	var dietro: Vector2 = _comandi.dove_la_freccia()
	var schermo := root.get_visible_rect().size
	_conta("  alle spalle c'è la freccia, in basso", _mostrato() == "fuori" and dietro.y > schermo.y * 0.6, "%s %s" % [_mostrato(), dietro])
	var tocca := PackedStringArray()
	for giro in range(0, 360, 5):
		_tu.punta(float(giro), 0.0)
		await _passano(0.04)
		var dove: Vector2 = _comandi.dove_la_freccia()
		if _mostrato() != "fuori":
			continue
		var u := Visiera.unita(schermo)
		for nome: String in ["FUOCO", "SALTA", "SCHIVATA"]:
			if dove.distance_to(TastiVisiera.centro(nome, Visiera.largo(schermo)) * u) < (TastiVisiera.raggio(nome) + 22.0) * u:
				tocca.append("%s a %d°" % [nome, giro])
		if dove.distance_to(TastiVisiera.leva(Visiera.largo(schermo)) * u) < 72.0 * u or dove.y > 306.0 * u:
			tocca.append("leva o consiglio a %d°" % giro)
	_conta("  e girandosi non finisce mai sotto ai pollici né sul consiglio", tocca.is_empty(), " ".join(tocca))
	# Un colpo preso: se ne va subito, e per quattro secondi non torna.
	_tu.punta(0.0, 0.0)
	await _passano(0.2)
	var prima := _mostrato()
	_senza_pace()
	lui._su_colpo(_tu, _tu.global_position, Vector3.UP, 0)
	await _passano(0.1)
	_conta("  colpiti, se ne va subito", prima == "coperto" and _mostrato() == "", "prima «%s», dopo «%s»" % [prima, _mostrato()])
	await _passano(4.3)
	var torna := _mostrato()
	lui.global_position = qui + Vector3(1.0, 0, -12.0)
	await _passano(0.2)
	_conta("  e anche appena se ne vede uno", torna == "coperto" and _mostrato() == "", "prima «%s», dopo «%s»" % [torna, _mostrato()])
	root.size = di_prima
	_arena.squadre().schiera()
	_tutti_a_posto()
	return true


## Il più vicino, a mucchi; fermo per tre secondi; e se nessuno combatte, dove vanno i compagni.
func _il_segno_non_saltella() -> bool:
	var squadre := _arena.squadre()
	if not squadre.has_method("dove_si_combatte"):
		_conta("c'è un posto dove si combatte", false)
		return true
	var qui := _in_mezzo()
	_metti(_tu, qui)
	var a := qui + Vector3(20.0, 0, 0)
	var b := qui + Vector3(-60.0, 0, 0)
	_si_combatte_in([b, a])
	await _passano(0.1)
	_conta("si va dallo scontro più vicino", _posto_indicato().distance_to(a) < 2.0, str(_posto_indicato()))
	# Un colpo solo, più vicino, non è uno scontro.
	squadre._mischie.append([qui + Vector3(0, 0, 14.0), squadre._orologio + 60.0])
	squadre.set("_punto_da", -100.0)
	_conta("  un colpo isolato più vicino non lo sposta", _posto_indicato().distance_to(a) < 2.0)
	var cambi: Array[float] = []
	var ultimo := _posto_indicato()
	for k in 40:
		_si_combatte_in_senza_azzerare([[a], [b], [qui + Vector3(0, 0, 25.0)]][k % 3])
		await _passano(0.35)
		var adesso := _posto_indicato()
		if adesso.distance_to(ultimo) > 0.01:
			cambi.append(squadre._orologio)
			ultimo = adesso
	var stretti := 0
	for i in range(1, cambi.size()):
		stretti += int(cambi[i] - cambi[i - 1] < 2.95)
	_conta("  e anche se si combatte ogni volta altrove il segno cambia posto al massimo ogni tre secondi", cambi.size() >= 2 and cambi.size() <= 4 and stretti == 0, str(cambi))
	squadre._mischie.clear()
	squadre._giri.clear()
	squadre.set("_punto_da", -100.0)
	_conta("  se nessuno combatte e nessuno va da nessuna parte, niente", _posto_indicato() == Vector3.INF)
	await _dove_ci_si_incontra(squadre)
	squadre.schiera()
	squadre.set("_punto_da", -100.0)
	_tutti_a_posto()
	return true


## **Se nessuno combatte, dove sta andando un arancio** (1/01/2027): prima era la meta del compagno più vicino, che cambia di continuo, e chi seguiva il segno girava a vuoto fino a un minuto e
## mezzo. Dei posti di rientro il più vicino, e si tiene finché non è smentito.
func _dove_ci_si_incontra(squadre: Squadre) -> void:
	var posti: Array = _arena._rinascite.map(func(r: Dictionary) -> Vector3: return r["dove"])
	posti.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_to(_tu.global_position) < b.distance_to(_tu.global_position))
	# Tre posti lontani fra loro: uno vicino, dove vanno solo i suoi, e due dove vanno gli arancio.
	var tre: Array[Vector3] = []
	for dove: Vector3 in posti:
		if dove.distance_to(_tu.global_position) > 15.0 and tre.all(func(q: Vector3) -> bool: return Squadre._lontani(q, dove) > 40.0):
			tre.append(dove)
	var blu := {"squadra": 0, "chi": null, "meta": tre[0]}
	var arancio := {"squadra": 1, "chi": null, "meta": tre[1] + Vector3(4.0, 0, 3.0)}
	var altro := {"squadra": 1, "chi": null, "meta": tre[2]}
	squadre._giri.assign([blu, arancio, altro])
	squadre.set("_punto_da", -100.0)
	var la := _posto_indicato()
	_conta("  se nessuno combatte si va dove sta andando un arancio, non dove va un compagno da solo", Squadre._lontani(la, arancio["meta"]) < Squadre.UN_POSTO, "%s, e l'arancio va in %s" % [la, arancio["meta"]])
	_conta("  indica un posto della mappa, sempre quelli, non dove sta l'arancio", posti.has(la) and la.distance_to(arancio["meta"]) > 1.0, str(la))
	# I compagni cambiano strada ogni due secondi, per venti: il segno no.
	var cambi := 0
	for k in 10:
		blu["meta"] = tre[0] if k % 2 == 0 else tre[2]
		squadre._orologio += 2.0
		var adesso := _posto_indicato()
		cambi += int(adesso.distance_to(la) > 0.01)
		la = adesso
	_conta("  i compagni cambiano idea ogni due secondi e il segno resta dov'è", cambi == 0, "%d cambi in venti secondi" % cambi)
	# L'arancio che ci andava cambia strada: lì non c'è più niente.
	arancio["meta"] = tre[2]
	squadre._orologio += Squadre.CAMBIA_POSTO + 0.1
	la = _posto_indicato()
	_conta("  se l'arancio cambia strada il segno va dall'altro", Squadre._lontani(la, tre[2]) < Squadre.UN_POSTO, str(la))
	# Uno che ci va da molto più lontano di chi gioca: ci si arriverebbe per primi, e non c'è nessuno.
	var lontano := _arancio()[0]
	var stava := lontano.global_position
	lontano.global_position = _tu.global_position + Vector3(400.0, 0, 0)
	arancio["chi"] = lontano
	arancio["meta"] = tre[1]
	squadre.set("_punto_da", -100.0)
	_conta("  non dove si arriverebbe per primi, ad aspettare", Squadre._lontani(_posto_indicato(), tre[2]) < Squadre.UN_POSTO, str(_posto_indicato()))
	lontano.global_position = stava
	arancio["chi"] = null
	# Uno scontro vicino vale di più, uno dall'altra parte della mappa no.
	arancio["meta"] = tre[1]
	altro["meta"] = tre[1]
	_si_combatte_in([_tu.global_position + Vector3(0, 0, 20.0)])
	_conta("  uno scontro vicino vale più di un incontro", _posto_indicato().distance_to(_tu.global_position + Vector3(0, 0, 20.0)) < 2.0, str(_posto_indicato()))
	_si_combatte_in([_tu.global_position + Vector3(300.0, 0, 0)])
	_conta("  uno dall'altra parte della mappa no", Squadre._lontani(_posto_indicato(), tre[1]) < Squadre.UN_POSTO, str(_posto_indicato()))
	squadre._mischie.clear()
	squadre._giri.clear()
	squadre.set("_punto", Vector3.INF)
	squadre.set("_punto_da", -100.0)
	await process_frame


func _posto_indicato() -> Vector3:
	return _arena.squadre().call("dove_si_combatte")


func _si_combatte_in_senza_azzerare(posti: Array) -> void:
	var da: float = _arena.squadre().get("_punto_da")
	var tipati: Array[Vector3] = []
	tipati.assign(posti)
	_si_combatte_in(tipati)
	_arena.squadre().set("_punto_da", da)


# ------------------------------------------------------------------ il rientro

func _il_rientro() -> bool:
	var squadre := _arena.squadre()
	var posti: Array[Dictionary] = _arena._rinascite
	var a_ponente := posti.filter(func(r: Dictionary) -> bool: return squadre.parte_di(r["dove"]) == 0).size()
	_conta("i posti di rientro sono metà per parte", a_ponente == posti.size() - a_ponente and a_ponente >= 12, "%d e %d" % [a_ponente, posti.size() - a_ponente])
	var fuori_posto := 0
	var in_vista := 0
	var insieme := 0
	var vicino := INF
	for giro in 40:
		var i := 0
		for b in _arena.avversari():
			# Ognuno da qualche parte nella sua metà, o poco oltre.
			var suoi := posti.filter(func(r: Dictionary) -> bool: return ((r["dove"] as Vector3).x) * (1.0 if b.con_te else -1.0) < 12.0)
			b.global_position = suoi[randi() % suoi.size()]["dove"]
			i += 1
		squadre._orologio += 20.0
		var presi := []
		for chi: Node3D in [_tu, _blu()[0], _arancio()[0], _blu()[1], _arancio()[1]]:
			var quale := 0 if chi == _tu else (chi as Avversario).squadra
			var posto := _arena._dove_ricomparire(chi)
			var dove: Vector3 = posto["dove"]
			insieme += int(presi.has(dove))
			presi.append(dove)
			fuori_posto += int(squadre.parte_di(dove) != quale)
			for nemico in squadre.contro(quale):
				in_vista += int(_arena._in_vista(dove, nemico))
				vicino = minf(vicino, dove.distance_to(nemico.global_position))
			await process_frame
	_conta("duecento rientri: quasi sempre dalla propria parte", fuori_posto <= 20, "%d dall'altra" % fuori_posto)
	_conta("  mai in vista di un avversario", in_vista <= 2, "%d" % in_vista)
	_conta("  mai due nello stesso posto, uno dopo l'altro", insieme == 0, "%d" % insieme)
	_conta("  mai addosso a un avversario", vicino > 8.0, "il più vicino a %.1f m" % vicino)
	# Gli arancio hanno invaso ponente, sparsi più che possono: ognuno nel posto più lontano da quelli già presi.
	var spostati := 0
	for giro in 12:
		var ponente := posti.filter(func(r: Dictionary) -> bool: return squadre.parte_di(r["dove"]) == 0)
		var presi: Array[Vector3] = [ponente[randi() % ponente.size()]["dove"]]
		while presi.size() < Modalita.PER_SQUADRA:
			var lontano := 0.0
			var qui := Vector3.ZERO
			for r: Dictionary in ponente:
				var quanto := INF
				for p in presi:
					quanto = minf(quanto, p.distance_to(r["dove"]))
				if quanto > lontano:
					lontano = quanto
					qui = r["dove"]
			presi.append(qui)
		for k in presi.size():
			_arancio()[k].global_position = presi[k] + Vector3(1, 0, 0)
		for b in _blu():
			b.global_position = ALTROVE
		squadre._orologio += 20.0
		spostati += int(squadre.parte_di(_arena._dove_ricomparire(_blu()[0])["dove"]) == 1)
		await process_frame
	_conta("se gli arancio hanno invaso la tua parte si rientra altrove", spostati >= 9, "%d su 12" % spostati)
	_tutti_a_posto()
	return true


func _la_sonda() -> bool:
	var sonda := Sonda.new()
	sonda.arena = _arena
	root.add_child(sonda)
	var riga := sonda.riga()
	var ci_sono := ["modo=squadre", "avv=%d&" % (Modalita.PER_SQUADRA * 2 - 1), "perlato=%d" % Modalita.PER_SQUADRA, "blu=%d" % _arena.squadre().punti[0], "arancio=%d" % _arena.squadre().punti[1]]
	_conta("la sonda dice modo, quanti sono e il punteggio", ci_sono.all(func(q: String) -> bool: return riga.contains(q)), riga.right(260))
	sonda.queue_free()
	return true


# ------------------------------------------------------------------ i compagni giocano

## Per quanti secondi si guardano giocare. Erano 45, e con altri numeri a caso (`seme=`) tre volte su otto diventava rosso da solo: 0 a 6, o un gruppo e mezzo.
const QUANTO_GIOCANO := 120


func _i_compagni_giocano() -> bool:
	_libera_tutti()
	var prima := [_a_segno(_blu()), _a_segno(_arancio())]
	var gruppi := [0.0, 0.0]
	var volte := 0
	var fermo := {}
	var dove := {}
	var peggio := 0.0
	var chi_peggio := ""
	var fra_loro := 0
	var aiutano := 0
	var riparati := 0
	var in_dieci := 0
	var strada := {}
	for f in 60 * QUANTO_GIOCANO:
		await physics_frame
		_tu.global_position = _dove_sto
		_tu.set("_immunita", 1.0)
		for b in _arena.avversari():
			fra_loro += int(b.bersaglio != null and b.compagni.has(b.bersaglio))
			aiutano += int(b.aiuta() != null)
			riparati += int(b.al_riparo())
			strada[b] = float(strada.get(b, 0.0)) + Vector2(b.velocity.x, b.velocity.z).length() / 60.0
			if b.al_riparo() or b.appostato() or b.global_position.distance_to(dove.get(b, Vector3.INF)) > 0.6:
				dove[b] = b.global_position
				fermo[b] = 0.0
			fermo[b] = float(fermo.get(b, 0.0)) + 1.0 / 60.0
			if fermo[b] > peggio:
				peggio = fermo[b]
				chi_peggio = "%s in %s" % [b.personaggio, b.global_position.snapped(Vector3.ONE * 0.1)]
		if f % 60 == 0:
			volte += 1
			for quale in 2:
				gruppi[quale] += _mucchi(_blu() if quale == 0 else _arancio())
			var addosso := _arancio().filter(func(b: Avversario) -> bool: return b.bersaglio == _tu).size()
			in_dieci = maxi(in_dieci, addosso)
	# Sparsi per tutta la mappa (tappa 26, pezzo 5) in due minuti di eliminati ce ne sono pochi, due o dieci secondo il caso: si contano i colpi a segno.
	var fatti := [_a_segno(_blu()) - prima[0], _a_segno(_arancio()) - prima[1]]
	_conta("in due minuti senza di te si combatte, da tutte e due le parti", fatti[0] >= 10 and fatti[1] >= 10, "%d e %d colpi a segno" % fatti)
	_conta("  nessuno prende di mira un compagno", fra_loro == 0, "%d fotogrammi" % fra_loro)
	_conta("  si spargono: in media almeno due gruppi per squadra", gruppi[0] / volte >= 1.8 and gruppi[1] / volte >= 1.8, "%.1f e %.1f" % [gruppi[0] / volte, gruppi[1] / volte])
	_conta("  nessuno resta piantato, se non è al riparo o alla sua posta", peggio < 6.0, "al massimo %.1f s, %s" % [peggio, chi_peggio])
	_conta("  e nessuno gira al largo: tutti corrono", strada.values().all(func(m: float) -> bool: return m > 45.0), str(strada.values().map(func(m: float) -> int: return int(m))))
	_conta("  chi è sotto tiro è aiutato, e chi ha poca vita si ripara", aiutano > 60 and riparati > 60, "%d e %d fotogrammi" % [aiutano, riparati])
	_conta("  non sono mai tutti addosso a chi gioca", in_dieci <= 3, "al massimo %d" % in_dieci)
	_tutti_a_posto()
	return true


func _a_segno(chi: Array[Avversario]) -> int:
	return chi.reduce(func(quanti: int, b: Avversario) -> int: return quanti + int(_riga(b)["a_segno"]), 0)


## In quanti gruppi stanno: chi è entro quindici metri da un altro è con lui.
func _mucchi(chi: Array[Avversario]) -> int:
	var restano := chi.duplicate()
	var quanti := 0
	while not restano.is_empty():
		quanti += 1
		var coda := [restano.pop_back()]
		while not coda.is_empty():
			var uno: Avversario = coda.pop_back()
			for altro: Avversario in restano.duplicate():
				if altro.global_position.distance_to(uno.global_position) < 15.0:
					restano.erase(altro)
					coda.append(altro)
	return quanti


func _chi_ha_poca_vita() -> bool:
	var amico := _blu()[0]
	var lui := _arancio()[0]
	var qui := _in_mezzo()
	var riparato := 0
	var al_coperto := 0
	var posti: Array[Dictionary] = _arena._rinascite
	for giro in 24:
		amico.dimentica_gli_ordini()
		amico.global_position = posti[giro]["dove"]
		lui.global_position = amico.global_position + Vector3(0, 0, 10.0).rotated(Vector3.UP, giro)
		await _passano(0.05)
		_riga(amico)["vita"] = 2.0
		_arena.squadre().colpo(_arena._riga_di(lui), _arena._riga_di(amico), false)
		if amico.al_riparo():
			riparato += 1
			var domanda := PhysicsRayQueryParameters3D.create(lui.global_position + Vector3(0, 1.5, 0), amico._riparo + Vector3(0, 1.0, 0), Strati.SOLIDO)
			al_coperto += int(not _arena.get_world_3d().direct_space_state.intersect_ray(domanda).is_empty())
	_conta("con due colpi di vita quasi sempre ci si ripara, e dove chi spara non vede", riparato >= 11 and al_coperto == riparato, "%d su 24, al coperto %d" % [riparato, al_coperto])
	amico.riparati(qui + Vector3(3, 0, 0), lui.global_position)
	amico._vita = 1.0
	amico.bersaglio = lui
	amico._gira_per_l_arena(0.02)
	_conta("  con la vita piena si torna a combattere", not amico.al_riparo())
	_tutti_a_posto()
	return true


# ------------------------------------------------------------------ la fine

func _la_fine() -> bool:
	_ricomincia()
	await _al_via()
	var squadre := _arena.squadre()
	_conta("un'altra partita riparte da zero", squadre.punti == [0, 0] and _arena.avversari().size() == Modalita.PER_SQUADRA * 2 - 1 and _arena.classifica().all(func(r: Dictionary) -> bool: return r["eliminazioni"] == 0))
	# Il trentacinquesimo eliminato degli arancio sei tu: «ANCORA» lo dice quello dopo, coi numeri giusti.
	squadre.punti[1] = Modalita.TRAGUARDO - Squadre.QUASI
	squadre._detto_quasi = [false, false]
	squadre._racconta(_arena._riga_di(_arancio()[1]), 0)
	var taciuto: bool = squadre._detto_quasi[1]
	squadre.punti[1] += 1
	squadre._racconta(_arena._riga_di(_arancio()[1]), _arena._riga_di(_blu()[1]))
	_conta("«ANCORA» non si perde se il trentacinquesimo eliminato sei tu", not taciuto and _comandi.testo_annunciato() == "ARANCIO: ANCORA %d" % (Squadre.QUASI - 1), _comandi.testo_annunciato())
	# Due con lo stesso corpo che escono insieme cadono tutti e due.
	var coppia := _arena.avversari().filter(func(b: Avversario) -> bool: return b.personaggio in ["QUARZO", "ONDA"])
	for b: Avversario in coppia:
		Scintille.uscita(b.corpo(), b.personaggio)
	_conta("Quarzo e Onda, stesso corpo, cadono ognuno col suo", coppia.size() == 2 and Scintille.attivo._caduti["QUARZO"].visible and Scintille.attivo._caduti["ONDA"].visible
			and Scintille.attivo._caduti["QUARZO"].global_position.distance_to(coppia[0 if coppia[0].personaggio == "QUARZO" else 1].corpo().global_position) < 1.5)
	squadre.punti[0] = Modalita.TRAGUARDO - 1
	squadre.punti[1] = 31
	var lui := _arancio()[0]
	_senza_pace()
	for i in 4:
		_colpo(lui, 0)
	_conta("a %d si gioca ancora" % (Modalita.TRAGUARDO - 1), not bool(_arena.get("_finita")))
	_colpo(lui, 0)
	_conta("al traguardo la partita è finita, e lo dice", bool(_arena.get("_finita")) and _comandi.testo_parola() == "%d ELIMINATI" % Modalita.TRAGUARDO, _comandi.testo_parola())
	await _passano(Arena.MOMENTO + 0.4)
	var dati := _comandi.dati_della_fine()
	_conta("poi le due colonne: ha vinto la tua, e tu sei il primo dei tuoi", dati.get("titolo") == "AVETE VINTO!" and dati["squadre"][0]["punti"] == Modalita.TRAGUARDO and dati["squadre"][1]["punti"] == 31
			and dati["squadre"][0]["righe"].size() == Modalita.PER_SQUADRA and dati["squadre"][1]["righe"].size() == Modalita.PER_SQUADRA and dati["squadre"][0]["righe"][0]["tu"]
			and dati["squadre"][0]["righe"][0]["eliminati"] == 1 and dati["vince"] == 0 and dati["vinta"] and dati["profilo"]["dopo"] >= dati["profilo"]["prima"] + Preferenze.A_PARTITA + Preferenze.A_VITTORIA, str(dati.get("titolo")))
	_conta("  e nel motivo nessuna parola di morte", String(dati["motivo"]) == "I blu sono arrivati per primi a %d eliminati." % Modalita.TRAGUARDO, dati["motivo"])
	return true


func _il_pareggio() -> bool:
	_ricomincia()
	await _al_via()
	_arena.squadre().punti = [12, 12]
	_arena.set("_tempo", 0.05)
	await _passano(0.2)
	_conta("scaduto il tempo alla pari non vince nessuno", bool(_arena.get("_finita")) and _comandi.testo_parola() == "TEMPO SCADUTO" and _arena.squadre().davanti() == -1)
	await _passano(Arena.MOMENTO + 0.4)
	_conta("  e la fine lo dice", _comandi.dati_della_fine().get("titolo") == "PAREGGIO" and _comandi.dati_della_fine()["motivo"] == "Tempo scaduto: 12 a 12, non ha vinto nessuno.",
			str(_comandi.dati_della_fine().get("motivo")))
	_conta("  chi è avanti allo scadere invece vince", Esito.motivo_a_squadre([20, 23], true) == "Tempo scaduto: gli arancio sono davanti, 23 a 20." and Esito.titolo_a_squadre(1) == "VINCONO GLI ARANCIO")
	return true


func _si_torna_allo_scontro() -> bool:
	_arena.chiudi_sfida()
	await process_frame
	Modalita._scelta = Modalita.SCONTRO
	_arena.imposta_modalita(Modalita.SCONTRO)
	_arena.avvia_sfida()
	while not (_arena.get("_in_arrivo") as Array).is_empty() or _arena.conto_alla_rovescia() > 0.0:
		await process_frame
	var tutti := _arena.avversari()
	_conta("tornati allo Scontro non resta niente delle squadre", _arena.squadre() == null and _tu.amici.is_empty() and tutti.size() == 9 and tutti.all(_senza_squadra)
			and _comandi.compagni().in_mostra().is_empty())
	await process_frame
	# Due uno davanti all'altro: i nomi si montavano addosso anche qui.
	for b in tutti:
		b.punta_a(null)
		b.set_physics_process(false)
		b.global_position = ALTROVE + Vector3(3.0 * _arena._riga_di(b), 0, 0)
	_arena.set("_prossima_riscelta", INF)
	_tu.global_position = _in_mezzo()
	_tu.punta(0.0, 0.0)
	tutti[0].global_position = _in_mezzo() + Vector3(0.6, 0, -11.0)
	tutti[1].global_position = _in_mezzo() + Vector3(0.9, 0, -13.0)
	tutti[2].global_position = _in_mezzo() + Vector3(-6.0, 0, -13.0)
	await _passano(0.4)
	var nomi := tutti.slice(0, 3).map(func(b: Avversario) -> bool: return b.nome_acceso())
	_conta("  nello Scontro di due nomi nello stesso posto resta il più vicino, e chi sta altrove tiene il suo", nomi == [true, false, true]
			and tutti[0].rettangolo_del_nome(_tu.camera()).intersects(tutti[1].rettangolo_del_nome(_tu.camera())), str(nomi))
	_conta("  e in alto tornano i primi tre", (_comandi.get("_quadro") as QuadroVisiera).squadre.is_empty() and (_comandi.get("_quadro") as QuadroVisiera).righe.size() == 3)
	return true


# ------------------------------------------------------------------ gli aiuti

var _dove_sto := Vector3.ZERO


func _al_via() -> void:
	_arena.imposta_modalita(Modalita.SQUADRE)
	if not _arena.in_sfida() or _arena.avversari().is_empty():
		_arena.avvia_sfida()
	while _arena.avversari().size() < Arena.nomi_per(Arena.mappa).size() or _arena.conto_alla_rovescia() > 0.0:
		await process_frame
	_dove_sto = _tu.global_position
	_ferma_tutti()


func _ricomincia() -> void:
	_arena.rigioca()


func _ferma_tutti() -> void:
	for uno in _arena.avversari():
		uno.punta_a(null)
		uno.set_physics_process(false)
		uno.set("_immunita", 0.0)
	_arena.set("_prossima_riscelta", INF)
	_tutti_a_posto()


func _libera_tutti() -> void:
	var i := 0
	for uno in _arena.avversari():
		uno.dimentica_gli_ordini()
		uno.global_position = _arena._dove_partenza((1 + _blu().find(uno)) if uno.con_te else Modalita.PER_SQUADRA + _arancio().find(uno))
		uno.velocity = Vector3.ZERO
		uno.set_physics_process(true)
		i += 1
	_arena.set("_prossima_riscelta", 0.0)


## Fermi e lontani da tutto, con la vita piena.
func _tutti_a_posto() -> void:
	_arena.set("_prossima_riscelta", INF)
	for uno in _arena.avversari():
		uno.set_physics_process(false)
		uno.punta_a(null)
		uno.dimentica_gli_ordini()
		# Con la fisica ferma chi lampeggiava resterebbe spento.
		uno.corpo().lampeggia(false)
		uno.global_position = ALTROVE + Vector3(3.0 * _arena._riga_di(uno), 0, 0)
		uno.velocity = Vector3.ZERO
		_riga(uno)["vita"] = 5.0
		_arena._mostra_la_vita(_arena._riga_di(uno))
	_riga(_tu)["vita"] = 5.0
	_arena._mostra_la_vita(0)
	_arena.squadre()._mischie.clear()
	_metti(_tu, _dove_sto)
	_comandi.notizia("")
	_comandi.annuncia("")
	# Lo scontro è finito: i due secondi di centro libero non passano alla prova dopo.
	_comandi.set("_mischia", 0.0)


func _blu() -> Array[Avversario]:
	return _arena.avversari().filter(func(b: Avversario) -> bool: return b.con_te)


func _arancio() -> Array[Avversario]:
	return _arena.avversari().filter(func(b: Avversario) -> bool: return not b.con_te)


func _riga(chi: Object) -> Dictionary:
	return _arena._righe_di(chi)


func _vita(chi: Object) -> float:
	return _arena.vita_di(chi)


func _senza_pace() -> void:
	for uno: Node3D in [_tu] + _arena.avversari():
		uno.set("_immunita", 0.0)


## Un posto aperto con venti metri liberi davanti, a nord: in mezzo alla LIZZA.
func _in_mezzo() -> Vector3:
	return Vector3(-39.75, 0.3, 45.25)


func _metti(chi: Node3D, dove: Vector3) -> void:
	chi.global_position = dove
	chi.set("velocity", Vector3.ZERO)


func _dardo(da: Node3D, a: Node3D, attraversa: Array[RID]) -> void:
	var bocca := da.global_position + Vector3(0, 1.15, 0)
	var petto := a.global_position + Vector3(0, 1.15, 0)
	var d := Proiettile.lancia(_arena, bocca, (petto - bocca).normalized(), attraversa, da)
	d.colpito.connect(Callable(da, "_su_colpo"))


func _colpo(chi: Avversario, muri: int) -> void:
	_tu._su_colpo(chi, chi.global_position + Vector3(0, 1.1, 0), Vector3.UP, muri)


func _scritte() -> Array:
	var accese := []
	for voce: Dictionary in _comandi.get("_etichette_volanti"):
		if float(voce["vita"]) > 0.0:
			accese.append((voce["etichetta"] as Label).text)
	return accese


func _vicini(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.02


func _passano(secondi: float) -> void:
	for i in roundi(secondi * 60.0):
		await process_frame


func _conta(cosa: String, vero: bool, dettaglio := "") -> void:
	_prove += 1
	if not vero:
		_errori += 1
	print("  %s  %s%s" % ["ok" if vero else "NO", cosa, "" if dettaglio == "" else "  (%s)" % dettaglio])

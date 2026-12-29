extends SceneTree

## Collaudo della **freccia che dice la strada** (tappa 20, passo D). Un giocatore pilotato che va **solo** dove dice la
## freccia: si gira di quanto è storta, come fa un pollice, e spinge la leva in avanti. Non salta, non schiva, non sa dove
## sono i muri. Quando la freccia non c'è, la meta è davanti e si vede: le va addosso.
## - in GARA, da solo: sette bandiere su sette;
## - nella PALLA, con una palla in mano: alla porta, da ogni ricomparsa;
## - nella PALLA, **fermi alla partenza con gli altri che giocano** (27/12/2026): in dieci secondi la palla indicata cambia in
##   media una volta sola, perché l'ha presa un altro, e mai per una poco più comoda;
## - sulle mappe dove GARA e PALLA non si giocano: da ogni ricomparsa a un'altra, con la stessa freccia.
## E mai fermo contro un muro per più di mezzo secondo. In fondo: quanto costa il calcolo, e quanto gira la freccia.
##
## Uso:  godot --headless --fixed-fps 60 --path . -s tools/prova_freccia.gd [-- mappa=paese] [racconta] [in_linea_d_aria]
## `in_linea_d_aria` è la controprova: si va dove puntava la freccia di prima, e deve dare rosso.

const FERMO := 0.5
## Quanto gira la visuale al secondo un pollice svelto, in radianti: come il pilota.
const POLLICE := 3.0

var _errori := 0
var _prove := 0
var _arena: Arena
var _tu: Giocatore
var _comandi: Comandi
var _racconta := false
var _in_linea_d_aria := false
## I muri: `"dove, quanto"` di ogni volta che si è rimasti fermi spingendo.
var _muri := PackedStringArray()
var _fermo := 0.0
## Il costo di `Strada.segui`, misurato rifacendo la stessa domanda.
var _spesi := 0
var _fotogrammi := 0
var _massimo := 0
var _mia := Strada.new()
## Quanto gira la freccia rispetto al mondo, in gradi al secondo, e quante volte cambia svolta da lontano.
var _giro_di_prima := NAN
var _svolta_di_prima := Vector3.INF
var _meta_di_prima := Vector3.INF
var _svolte := 0
var _da_lontano := 0


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Arena.mappa = Mappe.da_riga()
	if Arena.mappa == "":
		quit(1)
		return
	_racconta = Mappe.argomenti().has("racconta")
	_in_linea_d_aria = Mappe.argomenti().has("in_linea_d_aria")
	Preferenze.usa("user://prova_freccia.cfg")
	await process_frame
	root.size = Vector2i(874, 402)
	Arena.modo_partita = true
	_arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(_arena)
	while not bool(_arena.get("_sfida")):
		await process_frame
	_tu = _arena.giocatore()
	_comandi = _arena.comandi()
	if Mappe.ci_si_gioca(Arena.mappa, Modalita.GARA):
		await _la_gara()
	if Mappe.ci_si_gioca(Arena.mappa, Modalita.PALLA):
		await _la_palla()
		await _fermi_alla_partenza()
		await _fuori_dalla_porta()
	else:
		await _da_un_posto_all_altro()
	_conta("mai fermo contro un muro per più di mezzo secondo", _muri.is_empty(), "%d volte: %s" % [_muri.size(), "; ".join(_muri)])
	var media := float(_spesi) / maxf(_fotogrammi, 1.0) / 1000.0
	_conta("il calcolo costa meno di 0,2 ms a fotogramma (%.3f in media, %.2f al massimo)" % [media, _massimo / 1000.0], media < 0.2)
	_conta("la freccia non balla: la svolta cambia quando ci si è vicini (%d volte su %d no)" % [_da_lontano, _svolte],
			_da_lontano <= _svolte * 0.15)
	_conta("le prove sono arrivate in fondo", _fotogrammi > 300)
	print("\nFRECCIA %s: %d prove, %s" % [Arena.mappa, _prove, "tutte passate." if _errori == 0 else "%d ERRORI." % _errori])
	quit(1 if _errori > 0 else 0)


# ------------------------------------------------------------------ le prove

func _la_gara() -> void:
	await _parti(Modalita.GARA)
	for i in 10:
		await process_frame
	var in_griglia := rad_to_deg(absf(angle_difference(_tu.rotation.y, deg_to_rad((_arena.get("_strada") as Strada).giro))))
	_conta("GARA: in griglia si guarda da dove si passa", in_griglia < 25.0, "storti di %.0f°" % in_griglia)
	var tempo := 0.0
	var presa := 0.0
	while tempo < 110.0 and _arena.bandiere_di(_tu) < _arena.bandiere().quante():
		var prima := _arena.bandiere_di(_tu)
		tempo += await _un_passo(_arena.bandiere().dove(prima), _arena.get("_strada"))
		if _arena.bandiere_di(_tu) > prima:
			_dici("bandiera %d dopo %.1f s" % [prima + 1, tempo - presa])
			presa = tempo
	_conta("GARA: seguendo solo la freccia si prendono sette bandiere su sette", _arena.bandiere_di(_tu) == _arena.bandiere().quante(),
			"%d in %.0f s, fermo in %s" % [_arena.bandiere_di(_tu), tempo, _tu.global_position.snappedf(0.1)])
	print("       in %.1f secondi" % tempo)
	# Da ogni ripartenza, dopo un colpo preso, si guarda già dalla parte giusta. Chi è arrivato si scosta in mezzo secondo, e quel
	# mezzo secondo si aspetta davvero: quaranta fotogrammi su un PC veloce sono meno, e il corpo tornava da dove si scostava.
	await create_timer(0.8).timeout
	await _parti(Modalita.GARA)
	var storte := PackedStringArray()
	for fatte in _arena.bandiere().quante():
		_arena._righe_di(_tu)["bandiere"] = fatte
		_arena._rientra(_tu)
		await physics_frame
		await process_frame
		var strada: Strada = _arena.get("_strada")
		var storta := rad_to_deg(absf(angle_difference(_tu.rotation.y, deg_to_rad(strada.giro))))
		_dici("riparte dopo %d bandiere in %s: guarda a %.0f°, la freccia a %.0f°, dritto %s" % [fatte, _tu.global_position.snappedf(0.1), rad_to_deg(_tu.rotation.y), strada.giro, strada.dritto])
		if storta > 25.0:
			storte.append("dopo %d bandiere: %.0f°" % [fatte, storta])
	_conta("GARA: chi riparte guarda da dove si passa", storte.is_empty(), "; ".join(storte))


func _la_palla() -> void:
	await _parti(Modalita.PALLA)
	var palla := _arena.palle().palle()[0]
	var posti: Array = _arena.get("_rinascite")
	var perse := PackedStringArray()
	for i in posti.size():
		_metti(posti[i])
		_arena.palle().lascia_tutte(_tu)
		palla.prendi(_tu)
		var tempo := 0.0
		while tempo < 40.0:
			var guida := _arena.guida()
			tempo += await _un_passo(guida.meta, guida.strada)
			if guida.cosa == "porta" and _tu.global_position.distance_to(guida.meta) < 3.5:
				break
		if tempo >= 40.0:
			perse.append("%d da %s, fermo in %s" % [i, (posti[i]["dove"] as Vector3).snappedf(0.1), _tu.global_position.snappedf(0.1)])
		_dici("ricomparsa %d: alla porta in %.1f s" % [i, tempo])
	_conta("PALLA: da ognuna delle %d ricomparse la freccia porta alla porta" % posti.size(), perse.is_empty(), "; ".join(perse))


func _fermi_alla_partenza() -> void:
	const GIRI := 12
	var cambi := 0
	var peggio := 0
	var per_poco := PackedStringArray()
	var senza := 0.0
	for g in GIRI:
		seed(1000 + g)
		# Il conto alla rovescia intero: le palle escono dai cannoni e gli altri entrano mentre passa.
		await _parti(Modalita.PALLA, false, Arena.CONTO_INIZIALE)
		var suoi := 0
		var prima: Palla = null
		# Quando la freccia la lascia, se è ancora lì: presa da un altro, poi può anche tornare libera.
		var c_era := false
		var persa := false
		var passati := 0.0
		while passati < 10.0:
			passati += root.get_process_delta_time()
			await process_frame
			if float(_arena.get("_fuori")) > 0.0:
				prima = null
				continue
			var ora := _arena.guida().palla
			senza += root.get_process_delta_time() if ora == null and _arena.guida().cosa == "" else 0.0
			if ora == prima and prima != null:
				persa = false
				continue
			if not persa:
				persa = true
				c_era = prima != null and prima.libera() and prima.lanciata_da == null
			if ora == null:
				continue
			if prima != null:
				suoi += 1
				_dici("giro %d, %.1f s: dalla %d alla %d%s" % [g, passati, prima.indice, ora.indice, "" if c_era else ", presa"])
				# Lasciata lì, libera e ferma: solo per una molto più comoda, o se non ci si arriva.
				if c_era:
					if _metri_fino_a(prima) - _metri_fino_a(ora) < 24.0:
						per_poco.append("giro %d a %.1f s: dalla %d in %s (%.0f m) alla %d in %s (%.0f m)" % [g, passati, prima.indice,
								prima.global_position.snappedf(0.1), _metri_fino_a(prima), ora.indice, ora.global_position.snappedf(0.1), _metri_fino_a(ora)])
			prima = ora
			persa = false
		cambi += suoi
		peggio = maxi(peggio, suoi)
	_conta("PALLA: fermi alla partenza, in dieci secondi la freccia cambia palla in media una volta (%.1f, al massimo %d)" % [
			float(cambi) / GIRI, peggio], float(cambi) / GIRI <= 2.0 and peggio <= 4)
	_conta("e mai per una poco più comoda", per_poco.is_empty(), "; ".join(per_poco))
	_conta("e intanto resta senza freccia per poco (%.1f s ogni dieci)" % (senza / GIRI), senza / GIRI < 2.0)
	_arena.comandi().set("_movimento", Vector2.ZERO)


## La strada fino a una palla, camminando; quella a cui non si arriva è lontanissima.
func _metri_fino_a(p: Palla) -> float:
	var punti := Strada.da_a(_arena, _tu.global_position, p.global_position)
	var metri := 0.0
	for i in range(1, punti.size()):
		metri += punti[i - 1].distance_to(punti[i])
	if punti.size() < 2:
		return 100.0
	var li := p.global_position - punti[punti.size() - 1]
	return metri + (0.0 if Vector2(li.x, li.z).length() < Palle.RAGGIO_PRESA and li.y < Palle.ALTEZZA_PRESA else 100.0)


## **Dopo il gol si esce dalla porta** (26/12/2026): la rete di cammino è cotta senza le porte, che ci sono solo nella PALLA, e la
## freccia mandava contro il fianco chi ci era appena entrato (pilota, partita filmata). Da dentro la porta e da davanti ai
## pali, verso otto punti intorno, dietro alla porta compresi.
func _fuori_dalla_porta() -> void:
	await _parti(Modalita.PALLA)
	_arena.set_process(false)
	var palle := _arena.palle()
	var mappa := _tu.get_world_3d().navigation_map
	var perse := PackedStringArray()
	var muri_di_prima := _muri.size()
	var quante := 0
	var strada := Strada.new()
	for i in palle.porte().size():
		var base: Transform3D = palle.porte()[i]["base"]
		for dove: Vector2 in [Vector2(0, -0.9), Vector2(1.45, -0.9), Vector2(-1.45, -0.9), Vector2(1.45, 0.5), Vector2(-1.45, 0.5)]:
			for k in 8:
				var meta := NavigationServer3D.map_get_closest_point(mappa, base * (Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 8.0) * 8.0))
				# Solo dove si arriva davvero: dietro alla porta c'è anche il muro dell'arena.
				var tutta := Strada.da_a(_arena, base * Vector3(0, 0.3, 1.5), meta)
				if absf(meta.y - base.origin.y) > 0.8 or tutta.is_empty() or tutta[tutta.size() - 1].distance_to(meta) > 0.5:
					continue
				_metti({"dove": base * Vector3(dove.x, 0.3, dove.y), "giro": NAN, "verso": rad_to_deg(base.basis.get_euler().y) + 90.0 * (k % 4)})
				strada.spegni()
				quante += 1
				var tempo := 0.0
				while tempo < 20.0 and _tu.global_position.distance_to(meta) > 1.5:
					strada.segui(_arena, _tu.global_position, meta, root.get_process_delta_time())
					_comandi.freccia(meta + Vector3(0, 1.4, 0), Color.WHITE, "", false, NAN if strada.dritto else strada.giro)
					tempo += await _un_passo(meta, strada)
				if tempo >= 20.0:
					perse.append("porta %d, %s, verso %s, fermo in %s, svolta %s, intorno %s, dritto %s" % [i, dove, meta.snappedf(0.1),
							_tu.global_position.snappedf(0.1), strada.svolta.snappedf(0.1), strada.intorno, strada.dritto])
	_conta("PALLA: dalla porta, dopo un gol, la freccia porta via (%d strade)" % quante, perse.is_empty(), "%d no: %s" % [perse.size(), "; ".join(perse.slice(0, 6))])
	_conta("e senza fermarsi contro la rete", _muri.size() == muri_di_prima, "%d volte: %s" % [_muri.size() - muri_di_prima,
			"; ".join(_muri.slice(muri_di_prima, muri_di_prima + 5))])
	_muri = _muri.slice(0, muri_di_prima)
	_arena.set_process(true)


## Dove GARA e PALLA non ci sono la freccia la comanda il collaudo: la meta è la ricomparsa di mezzo giro più in là.
func _da_un_posto_all_altro() -> void:
	await _parti(Modalita.SCONTRO)
	_arena.set_process(false)
	var posti: Array = _arena.get("_rinascite")
	var perse := PackedStringArray()
	var strada := Strada.new()
	for i in posti.size():
		_metti(posti[i])
		strada.spegni()
		var meta: Vector3 = posti[(i + posti.size() / 2) % posti.size()]["dove"] - Vector3(0, 0.4, 0)
		var tempo := 0.0
		while tempo < 60.0 and _tu.global_position.distance_to(meta) > 2.0:
			strada.segui(_arena, _tu.global_position, meta, root.get_process_delta_time())
			_comandi.freccia(meta + Vector3(0, 1.4, 0), Color.WHITE, "", false, NAN if strada.dritto else strada.giro)
			tempo += await _un_passo(meta, strada)
		if tempo >= 60.0:
			perse.append("%d da %s a %s, fermo in %s" % [i, (posti[i]["dove"] as Vector3).snappedf(0.1), meta.snappedf(0.1), _tu.global_position.snappedf(0.1)])
		_dici("da %d: arrivato in %.1f s" % [i, tempo])
	_conta("%s: da ognuna delle %d ricomparse la freccia porta dall'altra parte" % [Arena.mappa, posti.size()], perse.is_empty(), "; ".join(perse))


# ------------------------------------------------------------------ chi segue la freccia

func _parti(modo: int, da_solo := true, conto := 0.05) -> void:
	_arena.imposta_modalita(modo)
	_arena.rigioca()
	_arena.set("_conto", conto)
	while _arena.avversari().size() < 5 or _arena.conto_alla_rovescia() > 0.0:
		await process_frame
	if da_solo:
		for chi in _arena.avversari():
			chi.process_mode = Node.PROCESS_MODE_DISABLED
			chi.global_position = Vector3(0, -80, 0)
	await process_frame


func _metti(posto: Dictionary) -> void:
	_tu.global_position = posto["dove"]
	_tu.ferma()
	_tu.punta(_arena._verso_alla_ricomparsa(posto), Arena.PENDENZA_RICOMPARSA)
	_fermo = 0.0


## Un fotogramma: si guarda lo schermo, si gira e si spinge. Rende quanto è durato.
func _un_passo(meta: Vector3, strada: Strada) -> float:
	var passo := root.get_process_delta_time()
	var mezzo := _comandi._disegno.size * 0.5
	var freccia := _comandi.dove_la_freccia()
	var storto := 0.0
	if freccia != Vector2.INF and not _in_linea_d_aria:
		storto = atan2(freccia.x - mezzo.x, mezzo.y - freccia.y)
	else:
		storto = -angle_difference(_tu.rotation.y, deg_to_rad(Strada.giro_verso(_tu.global_position, meta)))
	_tu.gira(-clampf(storto * 0.35, -POLLICE * passo, POLLICE * passo), 0.0)
	var spinta := 1.0 if absf(storto) < 0.5 else 0.55 if absf(storto) < 1.2 else 0.35
	_comandi.set("_movimento", Vector2(0, -spinta))
	var qui := _tu.global_position
	await process_frame
	if spinta >= 0.5 and Vector2(_tu.velocity.x, _tu.velocity.z).length() < 1.0:
		_fermo += passo
		if _racconta and _fermo > FERMO and _fermo - passo <= FERMO:
			_dici("fermo in %s: storto di %.0f°, svolta %s, dritto %s, meta %s" % [qui.snappedf(0.1), rad_to_deg(storto),
					strada.svolta.snappedf(0.1), strada.dritto, meta.snappedf(0.1)])
	else:
		if _fermo > FERMO:
			_muri.append("%.1f s in %s" % [_fermo, qui.snappedf(0.1)])
		_fermo = 0.0
	if _fermo > 3.0:
		# Bloccato davvero: si segna, e un salto toglie dai guai la prova che resta.
		_muri.append("%.1f s in %s" % [_fermo, qui.snappedf(0.1)])
		_fermo = 0.0
		_comandi.set("_salto", true)
	_misura(meta, strada, passo)
	return passo


## Quanto costa: la stessa domanda, rifatta a parte con una freccia sua. E se la svolta cambia da lontano.
func _misura(meta: Vector3, strada: Strada, passo: float) -> void:
	var da := Time.get_ticks_usec()
	_mia.segui(_arena, _tu.global_position, meta, passo)
	var speso := Time.get_ticks_usec() - da
	_spesi += speso
	_massimo = maxi(_massimo, speso)
	_fotogrammi += 1
	if strada.svolta != _svolta_di_prima and not strada.dritto:
		if _svolta_di_prima != Vector3.INF and meta.distance_to(_meta_di_prima) < Strada.SALTO:
			_svolte += 1
			_da_lontano += 1 if Vector2(_tu.global_position.x - _svolta_di_prima.x,
					_tu.global_position.z - _svolta_di_prima.z).length() > Strada.VICINO + 0.6 else 0
	_svolta_di_prima = Vector3.INF if strada.dritto else strada.svolta
	_meta_di_prima = meta


func _dici(cosa: String) -> void:
	if _racconta:
		print("       ", cosa)


func _conta(cosa: String, esito: bool, dettaglio := "") -> void:
	_prove += 1
	if esito:
		print("  ok   ", cosa)
	else:
		_errori += 1
		print("  NO   ", cosa, ("   (%s)" % dettaglio) if dettaglio != "" else "")

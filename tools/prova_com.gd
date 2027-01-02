extends SceneTree

## Collaudo di **come si muovono i COM, a squadre** (tappa 26, pezzo 5, 31/12/2026): ognuno per sé su tutta la mappa, senza sapere dove sono gli avversari; dopo uno scontro
## altrove; e i tre modi di fare: chi corre, chi si apposta, chi segue.
##
## Uso:  godot --headless --fixed-fps 60 --path . -s tools/prova_com.gd [-- seme=26]
## Col codice di prima (`6266b66`: si va dall'avversario più vicino, tutti insieme) deve diventare rosso.

const ALTROVE := Vector3(0, -60, 0)
const MAPPA := "castellone"
const PARTI := 8
const APPOSTATI := ["NEBBIA", "GELO", "DUNA", "MOSTO"]

var _errori := 0
var _prove := 0
var _finite := 0
var _arena: Arena
var _tu: Giocatore
var _tuo := Vector3.ZERO


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	var seme := 26
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seme="):
			seme = int(a.trim_prefix("seme="))
	seed(seme)
	await process_frame
	Arena.mappa = MAPPA
	Arena.modo_partita = true
	Modalita._scelta = Modalita.SQUADRE
	_arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(_arena)
	while _arena.giocatore() == null or _arena.giocatore().comandi == null:
		await process_frame
	_tu = _arena.giocatore()
	if not _arena.in_sfida():
		_arena.avvia_sfida()
	while _arena.avversari().size() < Arena.nomi_per(MAPPA).size() or _arena.conto_alla_rovescia() > 0.0:
		await process_frame
	_tuo = _tu.global_position
	for come: Callable in [_chi_e_chi, _nessuno_sa_dove_sono, _lo_rivede_dove_sbuca, _chi_sente_sparare, _chi_si_apposta, _da_lontano_tira_largo, _chi_segue, _giocano]:
		_tutti_a_posto()
		if await come.call():
			_finite += 1
		await process_frame
	_conta("le prove sono arrivate in fondo", _finite == PARTI, "%d parti su %d" % [_finite, PARTI])
	print("\n%d prove, %d errori" % [_prove, _errori])
	quit(1 if _errori > 0 else 0)


# ------------------------------------------------------------------ chi è chi

## Due persone per modo e per squadra, contando chi gioca fra quelli che corrono; e chi segue segue uno dei suoi, che corre.
func _chi_e_chi() -> bool:
	if not _nuovi():
		return false
	var regola := (load("res://scripts/squadre.gd") as Script).get_script_constant_map()
	var modi: Dictionary = regola["MODI"]
	var con_chi: Dictionary = regola["CON_CHI"]
	var quanti := {}
	var male := PackedStringArray()
	for nome: String in ["TU"] + Arena.nomi_per(MAPPA):
		var modo: int = regola["CORRE"] if nome == "TU" else modi.get(nome, -1)
		var chiave := "%d-%d" % [Corpo.squadra_di(nome), modo]
		quanti[chiave] = int(quanti.get(chiave, 0)) + 1
		if modo == regola["SEGUE"]:
			var suo: String = con_chi.get(nome, "")
			if suo == "" or Corpo.squadra_di(suo) != Corpo.squadra_di(nome) or (suo != "TU" and modi[suo] != regola["CORRE"]):
				male.append("%s segue «%s»" % [nome, suo])
	_conta("due per modo e per squadra: corrono, si appostano, seguono", quanti.size() == 6 and quanti.values().all(func(n: int) -> bool: return n == 2), str(quanti))
	_conta("  chi segue sta con uno dei suoi che corre, e fra i blu uno sta con chi gioca", male.is_empty() and con_chi.values().has("TU"), " ".join(male))
	return true


# ------------------------------------------------------------------ nessuno sa dove sono

## Gli arancio stanno zitti e fermi in un angolo dell'ARMERIA; i blu, sparsi, scelgono dove andare per dieci volte. Prima andavano tutti lì.
func _nessuno_sa_dove_sono() -> bool:
	var loro := _di(1)
	for i in loro.size():
		loro[i].global_position = Vector3(57.0 + i % 3, 0.2, 44.0 + i / 3)
	var qui := Vector3(58.0, 0.0, 44.5)
	var mete := 0
	var da_loro := 0
	var posti := {}
	var insieme := 0
	var ripetuti := 0
	var prima := {}
	var volte := 0
	for giro in 10:
		var suoi := {}
		var partenze: Array = _arena._rinascite.filter(func(r: Dictionary) -> bool: return (r["dove"] as Vector3).distance_to(qui) > 45.0)
		partenze.shuffle()
		for i in _di(0).size():
			var b := _di(0)[i]
			b.dimentica_gli_ordini()
			b.global_position = partenze[i]["dove"]
			_arena.squadre().rientrato(b)
		await _passano(1.6)
		for b in _di(0):
			var va: Vector3 = _dove_va(b)
			if va == Vector3.INF:
				continue
			mete += 1
			da_loro += int(va.distance_to(qui) < 18.0)
			var posto := Posti.posto_di(_arena.pianta(), va)
			posti[posto] = int(posti.get(posto, 0)) + 1
			suoi[posto] = int(suoi.get(posto, 0)) + 1
			# Chi si apposta cambia posta, anche nello stesso posto; chi segue va dove va l'altro.
			if b.personaggio == "ONDA":
				ripetuti += int(prima.get(b, "") == posto)
				prima[b] = posto
				volte += 1
		insieme = maxi(insieme, int(suoi.values().max()) if not suoi.is_empty() else 5)
	_conta("(la premessa: cinque blu che scelgono dieci volte)", mete >= 40, "%d" % mete)
	_conta("nessuno sa dove sono gli arancio: verso il loro angolo ci va uno ogni tanto", da_loro <= mete * 0.2, "%d su %d" % [da_loro, mete])
	_conta("  si va in tutta la mappa: almeno sette posti su undici", posti.size() >= 7, str(posti))
	_conta("  e mai in quattro nello stesso", insieme <= 3, "al massimo %d" % insieme)
	_conta("  da dove si viene non si ripete subito", ripetuti == 0, "%d su %d" % [ripetuti, volte])
	return true


## Dove sta andando: il posto scelto, non da dove passa per arrivarci. Col codice di prima, il posto a cui l'hanno mandato.
func _dove_va(b: Avversario) -> Vector3:
	var giri: Variant = _arena.squadre().get("_giri")
	if giri != null:
		for g: Dictionary in giri:
			if g["chi"] == b and g["meta"] != Vector3.INF:
				return g["meta"]
	return b._mandato


## Uno sparito dietro un muro che sbuca da un'altra parte si vede; finché sta dietro a un muro no, dovunque sia. Col codice del 1/01/2027 si guardava dov'era sparito, e non lo si vedeva.
func _lo_rivede_dove_sbuca() -> bool:
	var b := _uno("QUARZO")
	var lui := _di(1)[0]
	var visto := 0
	var sbucato := 0
	var volte := 0
	for gradi: float in [-50.0, -30.0, 30.0, 50.0]:
		var qui := _in_mezzo()
		b.dimentica_gli_ordini()
		b.global_position = qui
		b.velocity = Vector3.ZERO
		lui.global_position = qui + Vector3(0, 0, -9.0).rotated(Vector3.UP, deg_to_rad(gradi))
		if not _arena._si_vedono(b, lui):
			continue
		lui.global_position = qui + Vector3(0, 0, -9.0)
		b.punta_a(lui)
		b.set_physics_process(true)
		await _passano(0.1)
		visto += int(b._vede)
		lui.global_position = ALTROVE
		await _passano(0.3)
		lui.global_position = b.global_position + Vector3(0, 0, -9.0).rotated(Vector3.UP, deg_to_rad(gradi))
		await _passano(0.1)
		sbucato += int(b._vede)
		volte += 1
		b.set_physics_process(false)
	_conta("(la premessa: uno a nove metri, allo scoperto, si vede)", volte >= 2 and visto == volte, "%d su %d" % [visto, volte])
	_conta("sparito, e sbucato da un'altra parte, lo rivede", sbucato == volte, "%d su %d" % [sbucato, volte])
	var coperti := 0
	var attraverso := 0
	for r: Dictionary in _arena._rinascite:
		b.global_position = _in_mezzo()
		lui.global_position = r["dove"]
		if _arena._si_vedono(b, lui):
			continue
		b.set_physics_process(true)
		await _passano(0.05)
		attraverso += int(b._vede and not _arena._si_vedono(b, lui))
		coperti += 1
		b.set_physics_process(false)
	_conta("  dietro un muro non lo vede, dovunque sia", coperti >= 20 and attraverso == 0, "%d volte su %d" % [attraverso, coperti])
	return true


# ------------------------------------------------------------------ chi sente

## Uno sparo degli altri qui vicino è una notizia, anche se non è di quello che si stava cercando; quello di un compagno no, e quello lontano nemmeno.
func _chi_sente_sparare() -> bool:
	var b := _uno("QUARZO")
	var loro := _di(1)
	b.global_position = _in_mezzo()
	b.bersaglio = loro[0]
	var sente := func(chi: Object, metri: float) -> bool:
		b.set("_eta_notizia", -1.0)
		b.set("_vede", false)
		b.senti_sparo(b.global_position + Vector3(metri, 0, 0), chi)
		return b.ha_notizia()
	_conta("chi sente sparare un arancio qui vicino va a vedere, chiunque sia", sente.call(loro[3], 20.0) and sente.call(loro[0], 20.0))
	_conta("  se spara un compagno no", not sente.call(_uno("GELO"), 10.0) and not sente.call(_tu, 10.0))
	_conta("  se è lontano no", not sente.call(loro[3], 60.0))
	return true


# ------------------------------------------------------------------ chi si apposta

## Da solo in campo: va in un posto buono, ci sta fermo fra dieci e venti secondi, e poi cambia.
func _chi_si_apposta() -> bool:
	if not _nuovi():
		return false
	var poste: Array = Mappe.dati(MAPPA)["squadre"]["poste"]
	var rete := _arena.get_world_3d().navigation_map
	var male := PackedStringArray()
	var in_alto := 0
	for p: Array in poste:
		var dove := Vector3(p[0], p[1], p[2])
		in_alto += int(dove.y > 2.5)
		var strada := NavigationServer3D.map_get_path(rete, _tuo, dove, true)
		if strada.is_empty() or strada[-1].distance_to(dove) > 0.8:
			male.append("%s non ci si arriva" % dove)
	_conta("alle %d poste ci si arriva a piedi, e almeno otto sono in alto" % poste.size(), male.is_empty() and poste.size() >= 24 and in_alto >= 8, "%d in alto %s" % [in_alto, " ".join(male)])
	var b := _uno("NEBBIA")
	b.global_position = _arena._rinascite[0]["dove"]
	_libera(b)
	_arena.squadre().rientrato(b)
	var tenute: Array[float] = []
	var dove: Array[Vector3] = []
	var da := -1.0
	var mosso := 0.0
	var fermo := Vector3.ZERO
	for f in 60 * 100:
		await physics_frame
		_arena.set("_tempo", 200.0)
		if b.call("appostato") and Vector2(b.velocity.x, b.velocity.z).length() < 0.3 and b.global_position.distance_to(b.get("_posta")) < 0.8 and da < 0.0:
			da = f / 60.0
			dove.append(b.global_position)
		elif b.call("appostato") and da >= 0.0:
			# Il primo secondo si sistema.
			if f / 60.0 - da < 1.0:
				fermo = b.global_position
			mosso = maxf(mosso, b.global_position.distance_to(fermo))
		elif not b.call("appostato") and da >= 0.0:
			tenute.append(f / 60.0 - da)
			da = -1.0
	_conta("chi si apposta tiene il posto fra dieci e venti secondi, poi cambia", tenute.size() >= 2 and tenute.all(func(t: float) -> bool: return t > 8.5 and t < 20.5), str(tenute.map(func(t: float) -> int: return roundi(t))))
	_conta("  fermo", mosso < 0.9, "%.2f m" % mosso)
	_conta("  in uno dei posti buoni", dove.all(func(q: Vector3) -> bool: return poste.any(func(p: Array) -> bool: return Vector3(p[0], p[1], p[2]).distance_to(q) < 2.0)))
	var stessi := 0
	for i in range(1, dove.size()):
		stessi += int(dove[i].distance_to(dove[i - 1]) < 6.0)
	_conta("  ogni volta un altro", stessi == 0)
	return true


## Dalla posta, a chi è lontano si tira molto più largo che a chi è vicino: chi si apposta non è un cecchino.
func _da_lontano_tira_largo() -> bool:
	if not _nuovi():
		return false
	var b := _uno("DUNA")
	b.global_position = _in_mezzo()
	b.call("apposta", _in_mezzo(), Vector3.FORWARD, 20.0)
	var medie := []
	for metri: float in [10.0, 34.0]:
		_tu.global_position = _in_mezzo() + Vector3(0, 0, -metri)
		b.bersaglio = _tu
		var somma := 0.0
		for k in 600:
			somma += rad_to_deg(b._sbaglia(Vector3.FORWARD).angle_to(Vector3.FORWARD)) / 600.0
		medie.append(somma)
	b.call("lascia_la_posta")
	var in_giro := 0.0
	for k in 600:
		in_giro += rad_to_deg(b._sbaglia(Vector3.FORWARD).angle_to(Vector3.FORWARD)) / 600.0
	_conta("da lontano chi è appostato tira più di una volta e mezza più largo", medie[1] > medie[0] * 1.6 and medie[1] > in_giro * 1.6, "a 10 m %.1f gradi, a 34 m %.1f; non appostato %.1f" % [medie[0], medie[1], in_giro])
	_tu.global_position = _tuo
	return true


# ------------------------------------------------------------------ chi segue

## Chi gioca corre per la mappa e QUARZO gli sta dietro; gli altri no. Se chi gioca si ferma, dopo un po' QUARZO va per conto suo.
func _chi_segue() -> bool:
	var rete := _arena.get_world_3d().navigation_map
	var strada := NavigationServer3D.map_get_path(rete, _tuo, _arena._rinascite[12]["dove"], true)
	strada.append_array(NavigationServer3D.map_get_path(rete, _arena._rinascite[12]["dove"], _arena._rinascite[20]["dove"], true))
	for b in _di(0):
		b.global_position = _tuo + Vector3(randf() * 2.0, 0, randf() * 2.0)
		_libera(b)
	var passo := 0
	var suo := _uno("QUARZO")
	var lontani: Array[float] = []
	var altri: Array[float] = []
	_tu.set_physics_process(false)
	for f in 60 * 16:
		await physics_frame
		_arena.set("_tempo", 200.0)
		while passo < strada.size() and _tu.global_position.distance_to(strada[passo]) < 0.6:
			passo += 1
		if passo < strada.size():
			var verso := (strada[passo] - _tu.global_position).normalized()
			_tu.velocity = verso * 6.0
			_tu.global_position += verso * 0.1
		else:
			_tu.velocity = Vector3.ZERO
		if f > 240:
			lontani.append(suo.global_position.distance_to(_tu.global_position))
		if f > 480:
			altri.append_array(_di(0).filter(func(b: Avversario) -> bool: return b != suo).map(func(b: Avversario) -> float: return b.global_position.distance_to(_tu.global_position)))
	lontani.sort()
	altri.sort()
	_conta("QUARZO sta con chi gioca mentre corre", lontani[int(lontani.size() * 0.8)] < 12.0, "quattro volte su cinque entro %.0f m" % lontani[int(lontani.size() * 0.8)])
	_conta("  e gli altri vanno per conto loro", altri[altri.size() / 2] > 20.0, "a metà del tempo oltre %.0f m" % altri[altri.size() / 2])
	_tu.velocity = Vector3.ZERO
	var va_via := 0.0
	for f in 60 * 24:
		await physics_frame
		_arena.set("_tempo", 200.0)
		va_via = maxf(va_via, suo.global_position.distance_to(_tu.global_position))
	_conta("  se chi gioca sta fermo, dopo un po' va anche lui", va_via > 25.0, "arriva a %.0f m" % va_via)
	_tu.set_physics_process(true)
	return true


# ------------------------------------------------------------------ giocano

## Cinque minuti fra loro, chi gioca in disparte: si combatte in tanti posti, nessuno resta piantato senza motivo, e chi si apposta tiene davvero il suo posto.
func _giocano() -> bool:
	for uno in _arena.avversari():
		uno.global_position = _arena._dove_partenza((1 + _di(0).find(uno)) if uno.con_te else Modalita.PER_SQUADRA + _di(1).find(uno))
		_libera(uno)
	_tu.global_position = _tuo
	_arena.set("_prossima_riscelta", 0.0)
	var scontri := {}
	var stato := {}
	var tutti := 0
	var fermi := 0
	var in_campo := 0
	var piantato := 0.0
	var chi_piantato := ""
	var fermo := {}
	var dove := {}
	for f in 60 * 300:
		await physics_frame
		_arena.set("_tempo", 200.0)
		_tu.global_position = _tuo
		_tu.set("_immunita", 1.0)
		if maxi(_arena.squadre().punti[0], _arena.squadre().punti[1]) > 30:
			_arena.squadre().punti = [5, 5]
		for b in _arena.avversari():
			var tiene: bool = b.al_riparo() or (b.has_method("appostato") and b.call("appostato"))
			if tiene or b.global_position.distance_to(dove.get(b, Vector3.INF)) > 0.6:
				dove[b] = b.global_position
				fermo[b] = 0.0
			fermo[b] = float(fermo.get(b, 0.0)) + 1.0 / 60.0
			if fermo[b] > piantato:
				piantato = fermo[b]
				chi_piantato = "%s in %s" % [b.personaggio, b.global_position.snapped(Vector3.ONE * 0.1)]
		if f % 60 != 0:
			continue
		for b in _arena.avversari():
			stato[Posti.posto_di(_arena.pianta(), b.global_position)] = true
			if b.personaggio in APPOSTATI:
				in_campo += 1
				fermi += int(b.has_method("appostato") and b.call("appostato") and b.velocity.length() < 1.0)
		for b in _di(0):
			for a in _di(1):
				if a.global_position.distance_to(b.global_position) < 18.0:
					var posto := Posti.posto_di(_arena.pianta(), (a.global_position + b.global_position) * 0.5)
					scontri[posto] = int(scontri.get(posto, 0)) + 1
					tutti += 1
	var quote := scontri.values()
	quote.sort()
	quote.reverse()
	var tanti := quote.filter(func(n: int) -> bool: return n >= tutti * 0.05).size()
	_conta("(la premessa: in cinque minuti si incontrano)", tutti > 150, "%d" % tutti)
	# Il numero che separa le due regole è quello dei due posti più battuti.
	_conta("in cinque minuti si combatte in almeno quattro posti", tanti >= 4, "%d: %s" % [tanti, scontri])
	_conta("  e i due più battuti non fanno sei scontri su dieci", quote.size() > 1 and quote[0] + quote[1] < tutti * 0.6, "%.0f %%" % (100.0 * (quote[0] + quote[1]) / maxf(tutti, 1)) if quote.size() > 1 else "")
	_conta("  si passa in almeno dieci posti su undici", stato.size() >= 10, "%d" % stato.size())
	_conta("  nessuno resta piantato, se non tiene un posto", piantato < 6.0, "al massimo %.1f s, %s" % [piantato, chi_piantato])
	# Il numero vero è quello delle ventiquattro partite; qui sono cinque minuti di quattro persone.
	_conta("  chi si apposta sta fermo al suo posto un bel pezzo", fermi >= in_campo * 0.2, "%.0f %%" % (100.0 * fermi / maxf(in_campo, 1)))
	return true


# ------------------------------------------------------------------ gli aiuti

## I tre modi di fare ci sono: senza, le prove che li guardano sono rosse e si va avanti.
func _nuovi() -> bool:
	var ci_sono := (load("res://scripts/squadre.gd") as Script).get_script_constant_map().has("MODI")
	if not ci_sono:
		_conta("ci sono i tre modi di fare", false)
	return ci_sono


func _tutti_a_posto() -> void:
	_arena.set("_prossima_riscelta", INF)
	_arena.set("_quiete", false)
	for uno in _arena.avversari():
		uno.set_physics_process(false)
		uno.punta_a(null)
		uno.dimentica_gli_ordini()
		uno.global_position = ALTROVE + Vector3(3.0 * _arena._riga_di(uno), 0, 0)
		uno.velocity = Vector3.ZERO
		_arena._righe_di(uno)["vita"] = 5.0
		_arena._mostra_la_vita(_arena._riga_di(uno))
	_arena.squadre()._mischie.clear()
	_tu.global_position = _tuo
	_tu.velocity = Vector3.ZERO


## Si muove, e ha qualcuno da cercare: uno che non può vedere.
func _libera(b: Avversario) -> void:
	b.dimentica_gli_ordini()
	b.velocity = Vector3.ZERO
	b.punta_a(_di(1 - b.squadra)[0])
	b.set_physics_process(true)


func _di(squadra: int) -> Array[Avversario]:
	return _arena.avversari().filter(func(b: Avversario) -> bool: return b.squadra == squadra)


func _uno(nome: String) -> Avversario:
	for b in _arena.avversari():
		if b.personaggio == nome:
			return b
	return null


## Un posto aperto con venti metri liberi davanti, a nord: in mezzo alla LIZZA.
func _in_mezzo() -> Vector3:
	return Vector3(-39.75, 0.3, 45.25)


func _passano(secondi: float) -> void:
	for i in roundi(secondi * 60.0):
		_arena.set("_tempo", 200.0)
		await physics_frame


func _conta(cosa: String, vero: bool, dettaglio := "") -> void:
	_prove += 1
	if not vero:
		_errori += 1
	print("  %s  %s%s" % ["ok" if vero else "NO", cosa, "" if dettaglio == "" else "  (%s)" % dettaglio])

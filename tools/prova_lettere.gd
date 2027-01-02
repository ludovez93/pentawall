extends SceneTree

## Collaudo delle **lettere preparate nella Home** (`LettereVisiera`): dopo il VIA non ne deve nascere quasi nessuna, fino
## alla classifica compresa. Si entra dalla porta vera (Home, arena pronta, GIOCA, VIA), poi una regia fa succedere tutto
## quello che in partita scrive qualcosa, con le funzioni vere dell'arena, e a ogni fotogramma si chiede al motore quante
## lettere ha fatto in più (`conta_lettere.gd`).
##
## **Una scritta nuova** la trova da sé: ogni frase scritta in `arena.gd` per il centro dello schermo, e ogni frase di
## `Esito` e di `Consigli`, si deve essere vista durante la regia. Se manca, il collaudo dice quale: si aggiunge alla regia,
## e lei dice se le sue lettere sono pronte.
##
## Uso:  godot --headless --fixed-fps 60 --path . -s tools/prova_lettere.gd [-- modo=gara] [misura=874x402] [elenco]

const ContaLettere := preload("res://tools/conta_lettere.gd")
## Quante se ne tollerano in una partita intera, regia compresa.
const AL_MASSIMO := 4
## Quello che si scrive solo fuori dalla partita, coi pulsanti di prova.
const DI_PROVA := ["SOLO LE SPONDE", "RIMBALZA TUTTO", "DARDO %d m/s", "ARENA", "GARA", "PARTITA"]
## Gli ultimi due sono la modalità e la mappa con cui si era aperta la Home prima di cambiare idea: le lettere comuni non devono restare indietro.
const CASI := [[Modalita.SCONTRO, "paese"], [Modalita.SCONTRO, "palestra"], [Modalita.GARA, "palestra"], [Modalita.PALLA, "palestra"], [Modalita.SQUADRE, "castellone"],
		[Modalita.SCONTRO, "palestra", Modalita.SQUADRE, "castellone"], [Modalita.SCONTRO, "palestra", Modalita.SCONTRO, "castellone"],
		[Modalita.SCONTRO, "palestra", Modalita.SCONTRO, "palestra", "TORO"]] # la stessa mappa, ma si è scelto Toro: entra Stella

var _errori := 0
var _prove := 0
var _in_fondo := 0
var _arena: Arena
var _comandi: Comandi
var _conta_lettere := ContaLettere.new()
var _caso := RandomNumberGenerator.new()
## Tutto quello che si è letto, per ritrovarci le frasi del codice.
var _letto := {}


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	_caso.seed = 2026
	Mappe.file = "user://mappa_lettere_%d.cfg" % OS.get_process_id()
	Preferenze.usa("user://preferenze_lettere_%d.cfg" % OS.get_process_id())
	# Un giorno con due sfide che vanno avanti a pezzi («7 di 12») e una che si supera.
	Sfide.data_finta = "2027-01-01"
	while Sfide.del_giorno(Sfide.data_finta).map(func(s: Dictionary) -> String: return s["voce"]) != ["colpi", "eliminazioni", "diversi"]:
		Sfide.data_finta = Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(Sfide.data_finta + "T00:00:00") + 86400)
	var modalita_di_prima := Modalita.scelta()
	var misura := Vector2i(2622, 1206)
	var solo := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("misura="):
			misura = Vector2i(int(a.trim_prefix("misura=").get_slice("x", 0)), int(a.get_slice("x", 1)))
		elif a.begins_with("modo="):
			solo = a.trim_prefix("modo=")
	await process_frame
	root.size = misura
	for caso: Array in CASI:
		if solo == "" or solo == Modalita.CHIAVI[caso[0]]:
			await _una_partita(caso[0], caso[1], caso[2] if caso.size() > 2 else -1, caso[3] if caso.size() > 3 else "", caso[4] if caso.size() > 4 else "TU")
	if solo == "":
		_le_frasi_del_codice()
	for f in [Mappe.file, Preferenze.file]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	Modalita.scegli(modalita_di_prima)
	_conta("le prove sono arrivate in fondo", _in_fondo == (CASI.size() if solo == "" else _in_fondo), "%d" % _in_fondo)
	print("\nLETTERE: %d prove, %s" % [_prove, "tutte passate." if _errori == 0 else "%d ERRORI." % _errori])
	quit(1 if _errori > 0 else 0)


func _una_partita(modo: int, mappa: String, venendo_da := -1, dalla_mappa := "", con_chi := "TU") -> void:
	var nome := "%s, %s%s%s" % [Modalita.NOMI[modo], mappa, "" if con_chi == "TU" else ", con " + con_chi, "" if venendo_da < 0 else ", venendo da %s, %s" % [Modalita.NOMI[venendo_da], dalla_mappa]]
	if is_instance_valid(current_scene):
		current_scene.queue_free()
		await _passano(4)
	_si_ricomincia_da_zero()
	if venendo_da >= 0:
		Modalita.scegli(venendo_da)
		Arena.mappa = dalla_mappa
		LettereVisiera.prepara(root)
		await _finche(func() -> bool: return not root.has_node("lettere"), 120.0)
	Modalita.scegli(modo)
	Mappe._scelta = mappa
	Preferenze.ricomincia()
	Preferenze.scegli_personaggio(con_chi)
	Preferenze.segna_visto("benvenuto")
	change_scene_to_file("res://scenes/ingresso.tscn")
	await _finche(func() -> bool: return current_scene is Ingresso and current_scene.get("_arena_pronta") != null and not root.has_node("lettere"), 120.0)
	_conta_lettere.quali = OS.get_cmdline_user_args().has("elenco") and venendo_da == Modalita.SQUADRE
	_conta_lettere.ricomincia()
	current_scene.call("_comincia")
	await _finche(_in_campo, 60.0)
	_arena = current_scene
	_comandi = _arena.comandi()
	_conta("(%s: si è in campo, sulla mappa giusta)" % nome, _arena.mappa_aperta() == mappa and _arena.modalita() == modo)
	if modo != Modalita.GARA:
		# L'altra cosa che si paga una volta sola: cercata sotto al primo «FUORI!» erano venti fotogrammi lunghi di fila.
		var tu := _arena.giocatore()
		var posti: Array = _arena.get("_rinascite")
		var pronti := posti.filter(func(r: Dictionary) -> bool: return r.has("verso") and Strada.quanto_si_corre(tu, r["dove"],
				Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(r["verso"])), 8.0) >= 7.9)
		_conta("%s: al VIA ogni ricomparsa sa già da che parte si corre" % nome, posti.size() > 20 and pronti.size() == posti.size(),
				"%d su %d" % [pronti.size(), posti.size()])
	await _passano(2)
	print("  %s: fra GIOCA e il VIA nate %d lettere" % [nome, _conta_lettere.quante()])
	if OS.get_cmdline_user_args().has("elenco"):
		_stampa()
	_conta_lettere.quali = OS.get_cmdline_user_args().has("elenco") and venendo_da == Modalita.SQUADRE
	_conta_lettere.ricomincia()
	if modo == Modalita.SQUADRE:
		await _la_partita_a_squadre()
	else:
		await _la_partita(modo)
	var in_partita := _conta_lettere.quante()
	await _le_fini(modo)
	_conta("%s: dopo il VIA non nasce quasi nessuna lettera" % nome, in_partita <= AL_MASSIMO, "%d" % in_partita)
	_conta("%s: e nemmeno alla fine, fino alla classifica" % nome, _conta_lettere.quante() - in_partita <= AL_MASSIMO,
			"%d" % (_conta_lettere.quante() - in_partita))
	if _conta_lettere.quante() > AL_MASSIMO or OS.get_cmdline_user_args().has("elenco"):
		_stampa()
	_in_fondo += 1


func _in_campo() -> bool:
	return current_scene is Arena and (current_scene as Arena).in_sfida() and (current_scene as Arena).conto_alla_rovescia() <= 0.0


## Le lettere già fatte si buttano: ogni modalità parte come su un telefono appena acceso.
func _si_ricomincia_da_zero() -> void:
	var ts := TextServerManager.get_primary_interface()
	for f: Font in Visiera._caratteri.values() + [Vestizione.carattere_insegne()]:
		for rid in f.get_rids():
			ts.font_clear_size_cache(rid)
	LettereVisiera._pronte_per = Vector2.ZERO


# ------------------------------------------------------------------ la regia

## Tutto quello che si può leggere giocando.
func _la_partita(modo: int) -> void:
	var tu := _arena.giocatore()
	var bot := _arena.avversari()
	var righe: Array = _arena.get("_concorrenti")
	_arena.set("_prossima_riscelta", 1.0e9)
	for b in bot:
		b.punta_a(null)
		b.process_mode = Node.PROCESS_MODE_DISABLED
	# I consigli, con l'arena ferma: a ogni fotogramma ci rimette il suo.
	_arena.process_mode = Node.PROCESS_MODE_DISABLED
	_comandi.process_mode = Node.PROCESS_MODE_ALWAYS
	for quale in Consigli.di(modo):
		var detto := Consigli.testo(modo, quale)
		_comandi.consiglia(detto[0], detto[1], detto[2])
		await _passano(2)
		_comandi.consiglia("")
	_arena.process_mode = Node.PROCESS_MODE_INHERIT
	_comandi.process_mode = Node.PROCESS_MODE_INHERIT
	await _gli_annunci_in_piccolo(modo)
	# L'orologio, secondo per secondo, coi suoi avvisi.
	_arena.set("_avvisi_dati", 0)
	var durata := int(float(_arena.get("_durata")))
	for s in range(durata, 5, -1 if durata <= 180 else -3):
		_arena.set("_tempo", float(s) - 0.5)
		await _passano(2 if s in [60, 30] else 1)
	_arena.set("_tempo", float(durata))
	# I punti (le bandiere) di tutti, a caso ma veri; e chi passa in testa.
	for giro in 60:
		for r: Dictionary in righe:
			r["punti"] = 25 * _caso.randi_range(0, 10 + giro)
			r["bandiere"] = _caso.randi_range(0, 6) if modo == Modalita.GARA else 0
		_arena.call("_aggiorna_la_classifica")
		_arena.set("_attesa_annuncio", 0.0)
		await _passano(3)
	# I colpi: presi da ognuno, coi punti rubati, fino a FUORI!; dati a ognuno, fino a buttarlo fuori.
	for b in bot:
		for colpo in 3:
			for volte in [1, 2]:
				if modo != Modalita.GARA:
					_dai("ladro", b)
					righe[0]["punti"] = [75, 25, 500][colpo]
				tu.set("_immunita", 0.0)
				_arena.call("_su_colpo_valido", b, 25 * volte, volte - 1, tu)
				await _si_rientra()
			tu.set("_immunita", 0.0)
			_arena.get("_potenziamenti").call("riparti")
			_arena.call("_su_colpo_valido", b, 25, 0, tu)
			await _si_rientra()
		for muri in 3:
			b.set("_immunita", 0.0)
			tu.call("_su_colpo", b, b.global_position, Vector3.UP, muri)
			await _passano(3)
	_arena.call("_su_colpo_valido", null, 25, 0, tu)
	await _passano(3)
	for punti: int in [100, 200, 400]:
		for volte in [1, 2]:
			_comandi.punti_dal_mondo(tu.global_position + Vector3(0, 1, -4), punti * volte, 0, true)
			await _passano(3)
	for b: BersaglioBonus in _arena.bersagli_bonus():
		for chi in bot:
			_arena.call("_su_bonus_preso", chi, b.valore, b)
			await _passano(2)
	if modo == Modalita.SCONTRO:
		for quanto: int in Pillole.VALORI:
			_arena.pillole().lascia(tu.global_position, quanto)
			await _passano(30)
	# Le sfere: le tue una alla volta, con tutti i loro secondi, poi tutte insieme; quelle degli altri.
	for tipo: String in Potenziamenti.TIPI:
		if modo == Modalita.GARA and tipo in Arena.FUORI_GARA:
			continue
		_dai(tipo, tu)
		for resto in range(int(Potenziamenti.TIPI[tipo]["durata"]), 0, -1):
			_restano(tu, tipo, resto)
			await _passano(2)
		_arena.set("_cartello_del_colpo", 0.0)
		_dai(tipo, bot[_caso.randi() % bot.size()])
		await _passano(5)
		_arena.get("_potenziamenti").call("riparti")
	for giro in 24:
		for tipo: String in Potenziamenti.TIPI:
			if _caso.randf() < 0.5 and not (modo == Modalita.GARA and tipo in Arena.FUORI_GARA):
				_dai(tipo, tu)
				_restano(tu, tipo, _caso.randi_range(1, int(Potenziamenti.TIPI[tipo]["durata"])))
		if giro % 3 == 0:
			_dai("fulmine", bot[giro % bot.size()])
		await _passano(3)
		_arena.get("_potenziamenti").call("riparti")
	for b in bot:
		_arena.set("_cartello_del_colpo", 0.0)
		for tipo in ["fulmine", "doppio", "ladro"]:
			if modo != Modalita.GARA or tipo == "fulmine":
				_dai(tipo, b)
				await _passano(3)
	_arena.get("_potenziamenti").call("riparti")
	if modo == Modalita.GARA:
		await _le_bandiere(righe)
	elif modo == Modalita.PALLA:
		await _le_palle(tu, bot, righe)


## Gli annunci di una modalità detti mentre si combatte: in piccolo, sotto all'orologio, ai nomi o alle sfere.
func _gli_annunci_in_piccolo(modo: int) -> void:
	var detti := LettereVisiera.cartelli(modo)
	for testo: String in detti:
		# PUNTI DOPPI è nell'elenco di tutte, ma in GARA e a squadre non c'è in campo.
		if testo in Comandi.PAROLE and modo in [Modalita.GARA, Modalita.SQUADRE]:
			continue
		_comandi.call("si_combatte")
		_comandi.annuncia(testo, detti[testo])
		await _passano(2)
	_conta("(detti in piccolo)", _comandi.get("_quadro").call("in_piccolo"))
	_comandi.annuncia("")
	_comandi.set("_mischia", 0.0)


## A SQUADRE (tappa 26, pezzo 4): i due punteggi, i compagni e il mirino su di loro, le notizie, i sorpassi, chi ti prende.
func _la_partita_a_squadre() -> void:
	var tu := _arena.giocatore()
	var bot := _arena.avversari()
	var righe: Array = _arena.get("_concorrenti")
	var squadre := _arena.squadre()
	_arena.set("_prossima_riscelta", 1.0e9)
	for b in bot:
		b.punta_a(null)
		b.process_mode = Node.PROCESS_MODE_DISABLED
	_arena.process_mode = Node.PROCESS_MODE_DISABLED
	_comandi.process_mode = Node.PROCESS_MODE_ALWAYS
	for quale in Consigli.di(Modalita.SQUADRE):
		var detto := Consigli.testo(Modalita.SQUADRE, quale)
		_comandi.consiglia(detto[0], detto[1], detto[2])
		await _passano(2)
		_comandi.consiglia("")
	for b in bot:
		if b.con_te:
			_comandi.mirino_su(Esito.nome(b.personaggio))
			await _passano(2)
	_comandi.mirino_su("")
	_arena.process_mode = Node.PROCESS_MODE_INHERIT
	_comandi.process_mode = Node.PROCESS_MODE_INHERIT
	await _gli_annunci_in_piccolo(Modalita.SQUADRE)
	_arena.set("_avvisi_dati", 0)
	for s in range(299, 5, -3):
		_arena.set("_tempo", float(s) - 0.5)
		await _passano(2 if s % 30 < 3 else 1)
	_arena.set("_tempo", 200.0)
	# I compagni attorno, da vicino e da lontano, dietro ai muri e no, mentre la visuale gira.
	var i := 0
	for b in bot:
		b.global_position = tu.global_position + Vector3(sin(i * 1.3), 0, cos(i * 1.3)) * (4.0 + 5.0 * i)
		i += 1
	for k in 48:
		tu.rotation.y = TAU * k / 16.0
		await _passano(2)
	# E il posto dove si combatte, vicino e lontano, coi metri che cambiano.
	for k in 60:
		tu.rotation.y = TAU * k / 20.0
		_arena.set("_senza_arancio", 10.0)
		squadre._mischie = [[tu.global_position + Vector3(sin(k * 0.7), 0, cos(k * 0.7)) * (11.0 + 2.3 * k), squadre._orologio + 60.0]] as Array[Array]
		squadre._punto_da = -100.0
		await _passano(2)
	squadre._mischie.clear()
	# I punteggi, e chi passa in testa.
	for giro in 90:
		squadre.punti.assign([_caso.randi_range(0, 39), _caso.randi_range(0, 39)])
		righe[0]["eliminazioni"] = _caso.randi_range(0, 24)
		await _passano(2)
	for quale in 2:
		for quanti: Array in [[20, 19], [Modalita.TRAGUARDO - 6, 3]]:
			squadre.punti.assign([quanti[1], quanti[1]])
			squadre.punti[quale] = quanti[0]
			squadre._in_testa = 1 - quale
			squadre._detto_in_testa = -100.0
			squadre._detto_quasi = [false, false]
			var autore: int = 2 if quale == 0 else 1
			_comandi.annuncia("")
			squadre.colpo(autore, 1 if quale == 0 else 2, true)
			await _passano(4)
	# Chi elimina chi: ognuno con ognuno, quando sta per finire e quando c'entra chi gioca.
	for a in righe.size():
		for v in righe.size():
			if int(righe[a]["squadra"]) != int(righe[v]["squadra"]) and v != 0:
				for in_due: bool in [false, true]:
					squadre.punti.assign([Modalita.TRAGUARDO - 3, 5] if not in_due else [5, 5])
					squadre._colpiti_da_te = {v: squadre._orologio} if in_due else {}
					squadre.colpo(a, v, true)
					await _passano(1)
	squadre.punti.assign([3, 3])
	for b in bot:
		if not b.con_te:
			for colpo in 5:
				tu.set("_immunita", 0.0)
				_arena.call("_su_colpo_valido", b, 10, 0, tu)
			await _si_rientra()
			for colpo in 5:
				b.set("_immunita", 0.0)
				tu.call("_su_colpo", b, b.global_position, Vector3.UP, 0)
				await _passano(2)
			squadre.punti.assign([3, 3])
	for tipo: String in Potenziamenti.TIPI:
		if tipo in Squadre.FUORI_DI_QUI:
			continue
		_dai(tipo, tu)
		for resto in range(int(Potenziamenti.TIPI[tipo]["durata"]), 0, -1):
			_restano(tu, tipo, resto)
			await _passano(2)
		_arena.get("_potenziamenti").call("riparti")
	for b in bot:
		_arena.set("_cartello_del_colpo", 0.0)
		_dai("fulmine", b)
		await _passano(3)
	_arena.get("_potenziamenti").call("riparti")


## La fine a squadre: chi vince, a tempo e al traguardo, coi conti più vari.
func _le_fini_a_squadre() -> void:
	for giro in 6:
		_arena.rigioca()
		await _dopo_il_via()
		var squadre := _arena.squadre()
		if giro < 3:
			squadre.punti.assign([[21, 18], [18, 21], [20, 20]][giro])
			_arena.set("_tempo", 0.01)
		else:
			var quale := giro % 2
			squadre.punti.assign([12, 12])
			squadre.punti[quale] = Modalita.TRAGUARDO
			_arena.call("_finisci_la_partita", true, "%d ELIMINATI" % Modalita.TRAGUARDO)
		await _la_fine_e_la_classifica()
	var fine: VisieraFine = _comandi.get("_fine")
	for giro in 120:
		if giro % 40 == 0:
			Preferenze.ricomincia()
		_conti_a_caso(Modalita.SQUADRE, giro)
		if giro % 40 == 0:
			_arena.get("_concorrenti")[0]["eliminazioni"] = 1
		_arena.squadre().punti.assign([_caso.randi_range(0, 40), _caso.randi_range(0, 40)])
		fine.racconta(_arena.call("_racconta_le_squadre", giro % 2 == 0))
		await _passano(2)


func _le_bandiere(righe: Array) -> void:
	for i in 6:
		_arena.call("_bandiera_toccata", 0, i)
		await _passano(4)
		_arena.set("_attesa_fuori_ordine", 0.0)
		_arena.set("_fuori_ordine", -1)
		if i < 5:
			_arena.giocatore().global_position = _arena.bandiere().dove(6) + Vector3(0, 0.4, 0)
			_arena.call("_guarda_fuori_ordine", i + 1)
			await _passano(4)
		_arena.giocatore().set("_immunita", 0.0)
		_arena.call("_su_colpo_valido", _arena.avversari()[i % 5], 25, 0, _arena.giocatore())
		await _si_rientra()
		await _la_freccia_gira()
	# Tutti gli arrivi: chi arriva per primo, e tu dal secondo posto al sesto.
	for posto in 6:
		_arena.rigioca()
		await _dopo_il_via()
		righe = _arena.get("_concorrenti")
		for k in posto:
			righe[1 + (posto + k) % 5]["bandiere"] = 7
			_arena.call("_arriva", 1 + (posto + k) % 5)
			await _passano(4)
			_arena.call("_bandiera_toccata", 0, k)
			await _passano(4)
		righe[0]["bandiere"] = 7
		_arena.call("_arriva", 0)
		await _passano(10)
		if not bool(_arena.get("_finita")):
			for k in range(1, 6):
				if int(righe[k]["arrivo"]) == 0:
					righe[k]["bandiere"] = 7
					_arena.set("_orologio", 40.0 + 7.3 * k)
					_arena.call("_arriva", k)
					await _passano(4)
		await _la_fine_e_la_classifica()


func _le_palle(tu: Giocatore, bot: Array, righe: Array) -> void:
	# Una presa davvero, passandoci sopra: con lei in mano compare LANCIA.
	await _finche(func() -> bool: return _arena.palle().palle().any(func(p: Palla) -> bool: return p.libera()), 20.0)
	for palla: Palla in _arena.palle().palle():
		if palla.libera() and not _comandi.lancia_visibile():
			tu.global_position = palla.global_position
			await _passano(8)
	_conta("(con una palla in mano c'è LANCIA)", _comandi.lancia_visibile())
	for palla: Palla in _arena.palle().palle():
		_arena.call("_su_palla_presa", tu, palla)
		await _passano(3)
		await _la_freccia_gira()
		for doppio in [false, true]:
			_arena.get("_potenziamenti").call("riparti")
			if doppio:
				_dai("doppio", tu)
			_comandi.annuncia("")
			_arena.call("_su_palla_in_porta", palla, tu)
			await _passano(3)
			righe[0]["segnate"] = []
	for r in range(1, righe.size()):
		righe[r]["segnate"] = [0, 1]
		_arena.call("_su_palla_in_porta", _arena.palle().dorata(), righe[r]["corpo"])
		righe[r]["segnate"] = [0, 1, 2, 3, 4]
		_arena.call("_su_palla_in_porta", _arena.palle().palle()[5], righe[r]["corpo"])
		await _i_detti()
	righe[0]["segnate"] = [0, 1, 2, 3, 4]
	_arena.call("_su_palla_in_porta", _arena.palle().palle()[5], tu)
	await _i_detti()


## Quello che aspetta il suo turno (`Arena._dillo`), finché è stato detto tutto.
func _i_detti() -> void:
	while not (_arena.get("_da_dire") as Array).is_empty():
		_comandi.annuncia("")
		_arena.set("_cartello_del_colpo", 0.0)
		await _passano(3)
	_comandi.annuncia("")


## La freccia col suo disco, da tutte le parti: il numero sta ogni volta in un altro punto.
func _la_freccia_gira() -> void:
	for k in 16:
		_arena.giocatore().rotation.y = TAU * k / 16.0
		await _passano(1)


## La fine, tante volte: prima quelle vere, dal tempo che scade alla classifica; poi la classifica coi conti più vari.
func _le_fini(modo: int) -> void:
	if modo == Modalita.SQUADRE:
		await _le_fini_a_squadre()
		return
	for giro in 8:
		_arena.rigioca()
		await _dopo_il_via()
		_conti_a_caso(modo, giro)
		if modo == Modalita.PALLA and giro % 2 == 0:
			var r := giro / 2 % 6
			_arena.get("_concorrenti")[r]["segnate"] = [0, 1, 2, 3, 4, 5]
			_arena.call("_su_palla_in_porta", _arena.palle().dorata(), _arena.get("_concorrenti")[r]["corpo"])
		else:
			_arena.set("_tempo", 0.01)
		await _la_fine_e_la_classifica()
	var fine: VisieraFine = _comandi.get("_fine")
	for giro in 160:
		if giro % 40 == 0:
			Preferenze.ricomincia()
		_conti_a_caso(modo, giro)
		_arena.set("_dorata_di", _arena.get("_concorrenti")[_caso.randi() % 6]["nome"] if modo == Modalita.PALLA and giro % 3 == 0 else "")
		_arena.set("_arrivati", (_arena.get("_concorrenti") as Array).filter(func(r: Dictionary) -> bool: return int(r["arrivo"]) > 0).size())
		var righe := _arena.classifica()
		fine.racconta(_arena.call("_racconta_la_fine", righe, _arena.posizione_mia()))
		await _passano(2)


## Dal fischio alla classifica, senza aspettare tutti i secondi.
func _la_fine_e_la_classifica() -> void:
	await _passano(8)
	for quanto in ["_momento", "_festa"]:
		if float(_arena.get(quanto)) > 0.0:
			_arena.set(quanto, 0.05)
	await _finche(func() -> bool: return _comandi.fine_aperta(), 8.0)
	await _passano(8)


## «FUORI!» si legge, e si torna in campo subito.
func _si_rientra() -> void:
	await _passano(3)
	if _arena.fuori():
		_arena.set("_fuori", 0.02)
		await _finche(func() -> bool: return not _arena.fuori(), 5.0)


func _conti_a_caso(modo: int, giro: int) -> void:
	var righe: Array = _arena.get("_concorrenti")
	var arrivati := 0 if giro % 4 == 1 else _caso.randi_range(0, 6)
	var quanti := 6 if modo != Modalita.SQUADRE else righe.size()
	var ordine := range(quanti)
	for i in quanti:
		var j := _caso.randi_range(i, quanti - 1)
		var t: int = ordine[i]
		ordine[i] = ordine[j]
		ordine[j] = t
	for i in quanti:
		var r: Dictionary = righe[ordine[i]]
		if modo == Modalita.SQUADRE:
			r["uscite"] = _caso.randi_range(0, 24)
		# Ogni tanto a pari punti, e ogni tanto tutti a zero.
		r["punti"] = 0 if giro % 16 == 5 else 25 * _caso.randi_range(0, 4 if giro % 5 == 2 else 60)
		if giro % 7 == 3 and i < 3:
			r["punti"] = 1600
		elif giro % 7 == 4 and i < 2:
			r["punti"] = 1600
		r["eliminazioni"] = _caso.randi_range(0, 24)
		r["tiri"] = _caso.randi_range(0, 140)
		r["a_segno"] = 0 if giro % 9 == 0 else _caso.randi_range(0, int(r["tiri"]))
		if modo == Modalita.PALLA:
			r["gol"] = _caso.randi_range(0, 12)
		if modo == Modalita.GARA:
			r["arrivo"] = i + 1 if i < arrivati else 0
			r["tempo"] = 38.0 + 5.0 * i + _caso.randf() * 4.9 if i < arrivati else 0.0
			r["bandiere"] = 7 if i < arrivati else _caso.randi_range(0, 6)


func _dai(tipo: String, a_chi: Node3D) -> void:
	var p: Node = _arena.get("_potenziamenti")
	for sfera: Dictionary in p.get("_sfere"):
		if sfera["tipo"] == tipo:
			p.call("_prendi", a_chi, sfera)
			return


func _restano(a_chi: Node3D, tipo: String, secondi: int) -> void:
	var effetti: Dictionary = _arena.get("_potenziamenti").get("_effetti")
	if effetti.has(a_chi.get_instance_id()):
		effetti[a_chi.get_instance_id()][tipo] = secondi - 0.4


# ------------------------------------------------------------------ le frasi del codice

func _le_frasi_del_codice() -> void:
	var cartelli := []
	var chiama := RegEx.create_from_string("comandi\\.(annuncia|notizia|parola)\\(|_dillo\\(|_finisci_la_partita\\(")
	for file in ["res://scripts/arena.gd", "res://scripts/squadre.gd"]:
		var testo := FileAccess.get_file_as_string(file)
		for trovato in chiama.search_all(testo):
			cartelli.append_array(_fra_virgolette(_fino_alla_chiusa(testo, trovato.get_end())))
	for voce: Dictionary in Arena.AVVISI_TEMPO:
		cartelli.append(voce["cosa"])
	cartelli.append_array(Arena.ANNUNCI_ALTRUI.values())
	_si_sono_viste("i cartelli scritti nell'arena", cartelli)
	_si_sono_viste("le frasi della fine (Esito)", _fra_virgolette(FileAccess.get_file_as_string("res://scripts/esito.gd")).filter(
			func(f: String) -> bool: return f.contains(" ")))
	var consigli := []
	for modo in Modalita.NOMI.size():
		for quale in Consigli.di(modo):
			consigli.append_array(Consigli.testo(modo, quale).slice(0, 2))
	_si_sono_viste("i consigli", consigli)


func _si_sono_viste(quali: String, frasi: Array) -> void:
	var tutto := "\n".join(PackedStringArray(_letto.keys()))
	var mancano := {}
	var guardate := 0
	for f: String in frasi:
		if f in DI_PROVA or RegEx.create_from_string("\\p{L}{3}").search(f.replace("%s", "").replace("%d", "")) == null:
			continue
		guardate += 1
		var come := RegEx.create_from_string("([.!?()|+*\\[\\]^$\\\\])").sub(f, "\\$1", true).replace("%s", ".*").replace("%02d", "\\d+").replace("%d", "\\d+").replace("%%", "%")
		if RegEx.create_from_string("(?m)" + come).search(tutto) == null:
			mancano[f] = true
	_conta("%s: la regia li fa vedere tutti" % quali, guardate > 5 and mancano.is_empty(), "%d frasi, mancano %s" % [guardate, mancano.keys()])


## Dalla parentesi aperta alla sua chiusa.
static func _fino_alla_chiusa(testo: String, da: int) -> String:
	var aperte := 1
	var i := da
	while i < testo.length() and aperte > 0:
		aperte += 1 if testo[i] == "(" else -1 if testo[i] == ")" else 0
		i += 1
	return testo.substr(da, i - da)


static func _fra_virgolette(testo: String) -> Array:
	var senza_commenti := "\n".join(PackedStringArray(Array(testo.split("\n")).filter(func(r: String) -> bool: return not r.strip_edges().begins_with("#"))))
	# Quelle fra quadre sono nomi di campi.
	return RegEx.create_from_string("(\\[?)\"([^\"\\n]*)\"").search_all(senza_commenti).filter(
			func(t: RegExMatch) -> bool: return t.get_string(1) == "").map(func(t: RegExMatch) -> String: return t.get_string(2))


# ------------------------------------------------------------------ gli attrezzi

func _dopo_il_via() -> void:
	_arena.set("_conto", 0.05)
	await _finche(func() -> bool: return (_arena.get("_in_arrivo") as Array).is_empty() and _arena.conto_alla_rovescia() <= 0.0, 10.0)
	_arena.set("_prossima_riscelta", 1.0e9)
	for b in _arena.avversari():
		b.punta_a(null)
		b.process_mode = Node.PROCESS_MODE_DISABLED


func _passano(fotogrammi: int) -> void:
	for f in fotogrammi:
		await process_frame
		for s in Penna.registro:
			_letto[s["testo"]] = true
		_conta_lettere.guarda(root)


func _finche(che: Callable, secondi: float) -> void:
	var scadenza := Time.get_ticks_msec() + int(secondi * 1000.0)
	while Time.get_ticks_msec() < scadenza and not che.call():
		await _passano(1)
	if not che.call():
		_conta("(l'attesa è finita prima)", false, "%.0f s" % secondi)


## Le lettere nate, dalle scritte che ne hanno fatte di più.
func _stampa() -> void:
	var per_scritta := {}
	for n in _conta_lettere.nate:
		per_scritta[n[1]] = int(per_scritta.get(n[1], 0)) + int(n[0])
	var chiavi := per_scritta.keys()
	chiavi.sort_custom(func(a: String, b: String) -> bool: return per_scritta[a] > per_scritta[b])
	for k: String in chiavi.slice(0, 40):
		print("      %3d  %s" % [per_scritta[k], k.left(200)])


func _conta(cosa: String, passata: bool, dettaglio := "") -> void:
	_prove += 1
	_errori += 0 if passata else 1
	print("  %s  %s%s" % ["ok  " if passata else "NO  ", cosa, "" if dettaglio == "" else " (%s)" % dettaglio])

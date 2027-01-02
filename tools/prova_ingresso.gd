extends SceneTree

## Collaudo della porta del gioco: la Home, la scelta della mappa, il caricamento, e la partita che si prepara dietro.
##
## È **la scena principale**: se si rompe, il gioco non si apre e non lo dice nessuno finché non si tocca il link dal
## telefono. Il dito è un `InputEventScreenTouch` sullo schermo, non una chiamata al bottone. Le impostazioni hanno il
## loro collaudo, `prova_impostazioni`.
##
## Uso:  godot --headless --path . -s tools/prova_ingresso.gd

## Lo schermo dell'iPhone, e i due estremi: uno più grande e quello da 16:9, che è il più stretto.
const SCHERMO := Vector2i(874, 402)
const SCHERMI: Array[Vector2i] = [Vector2i(874, 402), Vector2i(956, 440), Vector2i(667, 375)]
## La fascia sicura dell'iPhone, in punti del disegno: 62 ai lati. Il telefono da 16:9 non ne ha.
const FASCIA := 62.0
const SCRITTA_MINIMA := 12.0
const AREA_MINIMA := 44.0

var _errori := 0
var _prove := 0
var _in_fondo := 0


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	_conta("la scena principale del progetto è l'ingresso",
			String(ProjectSettings.get_setting("application/run/main_scene")) == "res://scenes/ingresso.tscn")
	# Un telefono dove nessuno ha mai scelto niente: file suoi, che non ci sono.
	Mappe.file = "user://mappa_ingresso_%d.cfg" % OS.get_process_id()
	Mappe._scelta = ""
	Preferenze.usa("user://preferenze_ingresso_%d.cfg" % OS.get_process_id())
	var modalita_di_prima := Modalita.scelta()
	Modalita._scelta = Modalita.SCONTRO
	# Al primo fotogramma la finestra senza schermo si rimette alla sua misura: la nostra si dà dopo.
	await process_frame
	root.size = SCHERMO
	await _il_benvenuto()
	await _la_prima_apertura()
	await _gioca_prima_del_tempo()
	await _la_scelta_della_mappa()
	await _i_quattro_menu()
	await _la_prima_partita()
	await _la_freccia_indietro()
	await _a_tutte_le_misure()
	await _fino_a_sei_mappe()
	await _le_mappe_lasciate_a_meta()
	await _le_lettere()
	for f in [Mappe.file, Preferenze.file]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	Modalita.scegli(modalita_di_prima)
	_conta("le prove sono arrivate in fondo", _in_fondo == 11, "%d su 11" % _in_fondo)
	print("\nINGRESSO: %d prove, %s" % [_prove, "tutte passate." if _errori == 0 else "%d ERRORI." % _errori])
	quit(1 if _errori > 0 else 0)


## **Le lettere della partita nascono nella Home** (`LettereVisiera`), alla misura con cui si gioca. Che ci siano tutte lo
## dice `prova_lettere`.
func _le_lettere() -> void:
	LettereVisiera._pronte_per = Vector2.ZERO
	var porta := await _apri()
	await _pronta(porta)
	var scadenza := Time.get_ticks_msec() + 60000
	while root.has_node("lettere") and Time.get_ticks_msec() < scadenza:
		await process_frame
	var misura := root.get_visible_rect().size
	_conta("le lettere della partita si preparano dalla Home, e poi il nodo se ne va",
			LettereVisiera._pronte_per == misura and not root.has_node("lettere"))
	_in_fondo += 1


## **La prima volta** c'è il benvenuto, una volta sola: di lì si gioca, o si va al menù.
func _il_benvenuto() -> void:
	var porta := await _apri()
	var b := porta.benvenuto()
	_conta("la prima volta si apre il benvenuto, non la Home", b != null and b.visible and not porta.home().visible)
	_conta("che dice dove vanno i pollici", (await _testi(b)).has("Corri.") and (await _testi(b)).has("Bottone d’oro"))
	await _tocca(b, "GIOCA")
	await _aspetta(0.1)
	_conta("GIOCA porta in partita, o al caricamento finché non è pronta", current_scene is Arena
			or (porta.get("_caricamento") != null and (porta.get("_caricamento") as VisieraCaricamento).visible))
	var scadenza := Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < scadenza and not (current_scene is Arena):
		await process_frame
	Preferenze.usa(Preferenze.file)
	porta = await _apri()
	_conta("la seconda volta c'è la Home", porta.benvenuto() == null and porta.home().visible)
	_in_fondo += 1


## I quattro menù della Home: ognuno si apre, dice le cose sue e torna indietro.
func _i_quattro_menu() -> void:
	Mappe.scegli("palestra")
	Modalita.scegli(Modalita.GARA)
	var porta := await _apri()
	var casa := porta.home()
	for quale in VisieraHome.MENU:
		if quale == "Novità":
			_conta("sulle Novità c'è il segno finché non si leggono", VisieraNovita.da_leggere())
		await _tocca(casa, quale)
		await _aspetta(0.6)
		if quale == "Novità":
			Preferenze.usa(Preferenze.file)
			_conta("lette una volta il segno se ne va, e non torna alla riapertura", not VisieraNovita.da_leggere())
		var m := porta.menu(quale)
		_conta("%s si apre, e la Home se ne va" % quale, m != null and m.visible and not casa.visible)
		var testi := await _testi(m)
		_conta("col suo titolo", testi.has(quale.to_upper()), str(testi.slice(0, 3)))
		match quale:
			"Classifica":
				_conta("senza partite giocate dice che cosa fare, e niente zeri", not testi.has("0")
						and testi.any(func(t: String) -> bool: return t.begins_with("Gioca uno Scontro")), str(testi))
			"Sfide":
				var oggi := Sfide.del_giorno(Sfide.oggi())
				_conta("e sono le tre di oggi coi premi, non più in arrivo", not testi.has("In arrivo") and testi.has("+50") and testi.has("+100")
						and testi.has("+150") and oggi.all(func(s: Dictionary) -> bool: return testi.has(s["nome"])), str(testi))
				# Fatte in parte e superate, e la mezzanotte che passa con la schermata aperta.
				Sfide.data_finta = "2027-01-09"
				var tre := Sfide.del_giorno(Sfide.data_finta)
				Sfide.segna(Sfide.data_finta, {tre[0]["voce"]: 1, tre[2]["voce"]: 1})
				await _aspetta(1.2)
				# Prima di leggere le scritte, che la fanno ridisegnare.
				var da_sola := String(m.get("_giorno")) == Sfide.data_finta
				testi = await _testi(m)
				_conta("a mezzanotte cambiano da sole, e si vede a che punto sono", da_sola and tre[0]["voce"] == "potenziamenti" and testi.has("1 di 3") and testi.has("Da fare")
						and testi.has("Superata") and tre.all(func(s: Dictionary) -> bool: return testi.has(s["nome"])), str(testi))
				Sfide.data_finta = ""
				var p := Penna.new(m.get("_davanti"), Visiera.unita(m.size))
				var larghe := ""
				for s: Dictionary in Sfide.FACILI + Sfide.MEDIE + Sfide.DIFFICILI:
					if p.larga(s["nome"], 17, Visiera.S_TITOLETTO) > VisieraSotto.PASSO - 12.0 or p.spezza(s["testo"], VisieraSotto.COLONNA, 13.5, Visiera.S_DESCRIZIONE).size() > 3:
						larghe += " " + s["nome"]
				_conta("ogni sfida sta nella sua colonna, in tre righe", larghe == "", larghe)
			"Personaggi":
				_conta("chi non ha mai scelto è la Stella", testi.has("Sei tu") and not testi.has("La stella."))
				await _tocca(m, "Brace")
				await _aspetta(0.5)
				testi.append_array(await _testi(porta.persona()))
				_conta("toccato un casco si apre la sua figura, col bottone per sceglierlo", porta.persona().visible and not m.visible and testi.has("BRACE")
						and porta.persona().bottone("SCEGLI") != null)
				await _tocca(porta.persona(), "Indietro")
				await _aspetta(0.5)
				_conta("e indietro si torna alla fila", m.visible and not porta.persona().visible)
				_conta("ci sono tutti e sei, nessuno in arrivo", not testi.has("In arrivo") and VisieraPersonaggi.SCHIERA.all(
						func(chi: Array) -> bool: return testi.has(chi[1]) and Visiera.immagine("schiera_" + chi[0]) != null), str(testi))
				await _tocca(m, "Gli altri sei")
				testi.append_array(await _testi(m))
				_conta("con «Gli altri sei» ci sono tutti quelli che si incontrano in campo", (Arena.NOMI + Arena.NOMI_IN_PIU + Arena.NOMI_DEI_DODICI).all(
						func(chi: String) -> bool: return testi.has(Esito.nome(chi)) and Visiera.immagine("schiera_" + chi.to_lower()) != null), str(testi))
				await _tocca(m, "Corvo")
				await _aspetta(0.5)
				_conta("e si guardano come gli altri", porta.persona().visible and porta.persona().chi() == "CORVO")
				await _tocca(porta.persona(), "Indietro")
				await _aspetta(0.5)
				await _tocca(m, "I primi sei")
				_conta("e si torna ai primi", m.bottone("Brace") != null and m.bottone("Onda") == null)
				_conta("e ogni avversario ha il casco grande per FUORI!", (Arena.NOMI + Arena.NOMI_IN_PIU).all(func(chi: String) -> bool:
					return CascoVisiera.GRANDI.has(chi) and Visiera.immagine(CascoVisiera.GRANDI[chi]["immagine"]) != null))
		await _tocca(m, "Indietro")
		await _aspetta(0.6)
		_conta("indietro si torna alla Home, col casco al suo posto", casa.visible and not m.visible and absf(casa.casco.spostato) < 1.0,
				"%.0f" % casa.casco.spostato)
	_conta("il primo giorno la Home dice livello 1", (await _testi(casa)).has("Livello 1"))
	Preferenze.segna_la_partita(Modalita.SCONTRO, {"punti": 525, "colpi": 31, "eliminazioni": 0, "vinta": true})
	Preferenze.segna_la_partita(Modalita.SCONTRO, {"punti": 525, "colpi": 18, "eliminazioni": 0, "vinta": false})
	Preferenze.segna_la_partita(Modalita.GARA, {"tempo": 65.23, "colpi": 9, "eliminazioni": 2})
	await _tocca(casa, "Classifica")
	await _aspetta(0.6)
	var scritte := await _testi(porta.menu("Classifica"))
	_conta("e ci sono livello e partite", scritte.has("Livello 2") and scritte.has("2 partite, 1 vinta"), str(scritte))
	_conta("coi record veri ci sono i numeri: 525, 1:05,2, e la Palla dice ancora che cosa fare", scritte.has("525") and scritte.has("1:05,2")
			and scritte.has("31") and scritte.has("0") and scritte.any(func(t: String) -> bool: return t.begins_with("Segna un gol")), str(scritte))
	_conta("sotto al minuto il tempo è in secondi", VisieraClassifica.numero(Modalita.GARA, 42.34) == "42,3"
			and VisieraClassifica.numero(Modalita.GARA, 59.96) == "1:00,0")
	await _tocca(porta.menu("Classifica"), "Indietro")
	await _aspetta(0.6)
	await _tocca(casa, "Novità")
	await _aspetta(0.6)
	await _tocca(porta.menu("Novità"), "Il castello grande")
	await _aspetta(0.6)
	_conta("dalle novità si va alla Home con quella mappa, in una modalità dove ci si gioca", casa.visible
			and casa.mappa_mostrata() == "castellone" and Mappe.scelta() == "castellone" and Modalita.scelta() == Modalita.SCONTRO
			and Arena.mappa == "castellone")
	_in_fondo += 1


## La Home com'è appena aperta, e **l'arena che si prepara dietro** (tappa 9): dal telefono, premuto GIOCA, un
## fotogramma durava 15,5 secondi; adesso l'arena deve essere già lì, costruita, scaldata, ferma.
func _la_prima_apertura() -> void:
	Visiera._immagini.clear()
	var porta := await _apri()
	var casa := porta.home()
	_conta("c'è GIOCA, e il gioco non parte in partita finché non lo si tocca", casa.bottone("GIOCA") != null
			and not Arena.modo_partita)
	_conta("senza niente di salvato si va sulla mappa di serie", casa.mappa_mostrata() == "palestra" and Arena.mappa == "palestra")
	var caricate := Visiera._immagini.keys().filter(func(n: String) -> bool: return n != "maschera")
	_conta("aprire la Home carica le immagini di una mappa sola", caricate.size() == 3
			and caricate.all(func(n: String) -> bool: return n.ends_with("_palestra")), str(caricate))
	_conta("e non c'è scritta la versione", not (await _scritte(casa)).any(func(s: Dictionary) -> bool:
		return String(s["testo"]).contains(String(ProjectSettings.get_setting("application/config/version")))))
	_conta("il nome del gioco è quello del progetto", (await _testi(casa)).slice(0, 2) == ["PENTA", "WALL"]
			and Visiera.nome() == "PENTAWALL", str((await _testi(casa)).slice(0, 2)))
	_conta("suona la musica dell'ingresso", Suoni.brano() == "musica_ingresso", Suoni.brano())
	_conta("il dardo parte a 24 m/s", is_equal_approx(Proiettile.velocita, Proiettile.VELOCITA_VELOCE))

	var inizio := Time.get_ticks_msec()
	# Il gemello diradato di un vestito cotto deve disegnarsi almeno una volta mentre si scalda, o il suo shader si compila
	# in partita, nel momento in cui la camera sfiora il primo muro.
	var gemello_visto := false
	var corpo_visto := false
	var nome_visto := false
	while Time.get_ticks_msec() - inizio < 60000 and porta.get("_arena_pronta") == null:
		await process_frame
		if porta.get("_vetrina") == null:
			continue
		var pezzi := (porta.get("_vetrina") as Node).find_children("*", "MeshInstance3D", true, false)
		if not gemello_visto:
			gemello_visto = pezzi.any(func(m: MeshInstance3D) -> bool:
				return m.material_override == Vestito.materiale_rado() and m.is_visible_in_tree())
		# Il nome di un potenziamento, che in partita si legge solo da vicino: se non si disegna adesso, il suo shader si compila la prima volta che ci si passa accanto.
		if not nome_visto:
			nome_visto = (porta.get("_vetrina") as Node).find_children("*", "Label3D", true, false).any(func(l: Label3D) -> bool:
				return l.get_parent().name.begins_with("potenziamento_") and l.is_visible_in_tree() and l.visibility_range_end == 0.0)
		# E la copia a puntini del tuo corpo (`Corpo.dirada`): serve la prima volta che si finisce in un angolo.
		if not corpo_visto:
			corpo_visto = pezzi.any(_e_il_corpo_a_puntini)
	var pronta: Node = porta.get("_arena_pronta")
	_conta("l'arena si prepara dietro l'ingresso", pronta != null,
			"dopo %.1f s non è pronta" % ((Time.get_ticks_msec() - inizio) / 1000.0))
	if pronta == null:
		return
	print("       (pronta in %.1f s, senza schermo)" % ((Time.get_ticks_msec() - inizio) / 1000.0))
	_conta("ferma finché non si entra", pronta.process_mode == Node.PROCESS_MODE_DISABLED)
	_conta("la vetrina, finito il riscaldamento, non disegna più",
			(porta.get("_vetrina") as SubViewport).render_target_update_mode == SubViewport.UPDATE_DISABLED)
	# Il riscaldamento spegne tutto e riaccende un gruppo alla volta: alla fine
	# ogni cosa deve tornare com'era. Un muro rimasto spento sarebbe un buco.
	var spenti := 0
	var vestiti := 0
	for nodo in pronta.find_children("*", "MeshInstance3D", true, false):
		if nodo.is_in_group(Giocattolo.GRUPPO):
			vestiti += 1
			spenti += 0 if (nodo as MeshInstance3D).visible else 1
	_conta("dopo il riscaldamento i pezzi dell'arena sono tutti accesi", vestiti > 15 and spenti == 0,
			"%d spenti su %d" % [spenti, vestiti])
	_conta("e il gemello diradato dei muri si è scaldato anche lui", gemello_visto)
	_conta("e la copia a puntini del tuo corpo", corpo_visto)
	_conta("e il nome dei potenziamenti, che poi si legge di nuovo solo da vicino", nome_visto
			and pronta.find_children("*", "Label3D", true, false).filter(func(l: Label3D) -> bool: return l.get_parent().name.begins_with("potenziamento_"))
			.all(func(l: Label3D) -> bool: return l.visibility_range_end == Potenziamenti.SI_LEGGE))
	var giocatore := pronta.call("giocatore") as Giocatore
	_conta("e anche il tuo corpo", giocatore.corpo().is_visible_in_tree())
	_conta("la scorta tiene in vita gli shader", Scorta.quanti() >= 10, str(Scorta.quanti()))

	var scaldata_a := (porta.get("_vetrina") as SubViewport).msaa_3d
	await _tocca(casa, "GIOCA")
	_conta("premuto GIOCA, si entra nell'arena già pronta", current_scene == pronta, str(current_scene))
	_conta("e gli shader si sono scaldati coi campioni della partita", scaldata_a == root.msaa_3d and scaldata_a != Viewport.MSAA_DISABLED,
			"vetrina %d, partita %d" % [scaldata_a, root.msaa_3d])
	_conta("che è sullo schermo, non più nella vetrina", pronta.get_parent() == root)
	_conta("e la partita parte col fischio", float(pronta.call("conto_alla_rovescia")) > 0.0)
	_conta("con la musica della partita", Suoni.brano() == "musica_partita", Suoni.brano())
	_conta("la camera è quella di chi gioca", root.get_camera_3d() == giocatore.camera())
	_conta("e i colpi si vedono: le scintille sono entrate con l'arena", Scintille.attivo != null
			and pronta.is_ancestor_of(Scintille.attivo))
	_conta("e l'ingresso se n'è andato", not is_instance_valid(porta))
	_in_fondo += 1


func _e_il_corpo_a_puntini(m: MeshInstance3D) -> bool:
	var pelle := m.material_override as ShaderMaterial
	return m.is_visible_in_tree() and m.get_parent() is Corpo and pelle != null \
			and pelle.shader == Umano.pelle_di("TU", true).shader


## Premuto GIOCA **prima** che l'arena sia pronta: si vede il caricamento, che avanza, e si entra appena lo è.
func _gioca_prima_del_tempo() -> void:
	LettereVisiera._pronte_per = Vector2.ZERO
	var porta := await _apri()
	await _tocca(porta.home(), "GIOCA")
	await _aspetta(0.05)
	var lettere_intanto := false
	var carica: VisieraCaricamento = porta.get("_caricamento")
	_conta("premuto GIOCA prima del tempo, si vede il caricamento", carica != null and carica.visible
			and not (current_scene is Arena))
	var visti: Array[int] = []
	var giusti := true
	var inizio := Time.get_ticks_msec()
	while Time.get_ticks_msec() - inizio < 60000 and not (current_scene is Arena):
		if is_instance_valid(carica):
			if visti.is_empty() or visti[-1] != carica.percento():
				visti.append(carica.percento())
			lettere_intanto = lettere_intanto or (LettereVisiera._al_lavoro != null and LettereVisiera._al_lavoro.is_processing())
			giusti = giusti and is_equal_approx(float(carica.casco.materiale().get_shader_parameter("scoperto")), float(porta.get("_quota")))
		await process_frame
	var ordinati := visti.duplicate()
	ordinati.sort()
	_conta("la percentuale sale e non torna mai indietro", visti.size() > 10 and visti == ordinati, str(visti))
	_conta("e il riflesso si scopre con lei", giusti)
	_conta("e si entra appena l'arena è pronta", current_scene is Arena)
	await process_frame
	_conta("chi aspetta l'arena non aspetta le lettere: si fanno sotto al conto alla rovescia", not lettere_intanto
			and LettereVisiera._al_lavoro != null and LettereVisiera._al_lavoro.is_processing() and LettereVisiera._al_lavoro._fretta > 0.0)
	_in_fondo += 1


# ------------------------------------------------------------------ la mappa

func _la_scelta_della_mappa() -> void:
	var porta := await _apri()
	var casa := porta.home()
	await _tocca(casa, "Mappa")
	var scelta: VisieraMappa = porta.get("_scelta")
	_conta("un tocco sulla mappa apre la scelta", scelta != null and scelta.visible)
	if scelta == null:
		return
	await _aspetta(1.2)
	_conta("e la Home si è fatta da parte", not casa.visible)
	var testi := await _testi(scelta)
	_conta("con tutte le mappe insieme, ognuna con la sua riga", Mappe.pronte().all(func(m: String) -> bool:
		return testi.has(String(Mappe.dati(m)["nome"])) and testi.has(String(Mappe.dati(m)["riga"])
				if Mappe.ci_si_gioca(m, Modalita.SCONTRO) else Mappe.perche_no(m))), str(testi))
	_conta("e la sua immagine", Mappe.pronte().all(func(m: String) -> bool: return Visiera._immagini.get("riflesso_" + m) != null)
			and (scelta.get("_entrate") as Dictionary).values().all(func(q: float) -> bool: return q >= 1.0))
	await _tocca(scelta, "Indietro")
	await _aspetta(0.6)
	_conta("indietro torna alla Home e non cambia niente", casa.visible and not scelta.visible and Mappe.scelta() == "palestra"
			and Arena.mappa == "palestra")

	# Anche la visiera apre la mappa: il dito va in mezzo al riflesso, senza passare dal bottone.
	await _tocca_qui(Vector2(210, 215))
	_conta("toccare la visiera apre la mappa", scelta.visible)
	await _aspetta(0.6)
	var arena_di_prima: Node = porta.get("_arena_pronta")
	for mappa: String in ["castellone", "paese"]:
		await _tocca(scelta, String(Mappe.dati(mappa)["nome"]))
		await _aspetta(0.5)
		_conta("toccata %s, il riflesso e il muro sono i suoi" % Mappe.dati(mappa)["nome"], scelta.casco.mappa_mostrata() == mappa
				and scelta.muro == Visiera.immagine("stanza_" + mappa) and Mappe.scelta() == mappa)
	_conta("guardandole non se ne prepara nessuna: si aspetta indietro", porta.get("_arena_pronta") == arena_di_prima
			and Arena.mappa == "palestra", Arena.mappa)
	await _tocca(scelta, "Il castello grande")
	await _tocca(scelta, "Indietro")
	_conta("indietro conferma: la Home ha quella nel riflesso, e si prepara lei", casa.mappa_mostrata() == "castellone"
			and casa.casco.mappa_mostrata() == "castellone" and Arena.mappa == "castellone" and (await _testi(casa)).has("Il castello grande"))
	# Un altro cambio a preparazione appena partita: ne resta una sola, l'ultima.
	await _aspetta(0.5)
	await _tocca(casa, "Mappa")
	await _aspetta(0.5)
	await _tocca(scelta, "Il paese")
	await _tocca(scelta, "Indietro")
	await _pronta(porta)
	var arene := root.find_children("*", "Arena", true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	_conta("cambiando mappa di fretta resta un'arena sola, quella dell'ultima", arene.size() == 1
			and (arene[0] as Arena).mappa_aperta() == "paese", str(arene.size()))
	_conta("la Home è sempre la stessa, non si è ricaricata", current_scene == porta)

	# In GARA e nella PALLA si parte dalla mappa di serie. Per la GARA c'è solo lei: la Home la mostra, e «Cambia» non c'è (tappa 20,
	# passo D: apriva un elenco con le altre mappe spente). Per la PALLA c'è anche il castello (tappa 23).
	for modo: String in ["Palla", "Gara"]:
		await _tocca(casa, modo)
		await _aspetta(0.6)
		_conta("con la %s si va su L’arena, e si vede" % modo, casa.casco.mappa_mostrata() == "palestra" and Arena.mappa == "palestra"
				and (await _testi(casa)).has(Modalita.RIGHE[Modalita.scelta()]) and Modalita.nome() == modo.to_upper())
		testi = await _testi(casa)
		if modo == "Palla":
			_conta("e si può cambiare", casa.bottone("Mappa") != null and testi.has("Cambia"), str(testi))
			continue
		_conta("la mappa è una sola, e «Cambia» non c'è", casa.bottone("Mappa") == null and not testi.has("Cambia") and testi.has("L’arena"), str(testi))
		await _tocca_qui(Vector2(700, 200))
		await _tocca_qui(Vector2(210, 215))
		await _aspetta(0.4)
		_conta("e toccando lì, o la visiera, non si apre niente", casa.visible and not scelta.visible)
	# Se un giorno la GARA si giocasse su due mappe su quattro, la scelta tornerebbe, con le altre spente e il loro perché.
	scelta.prepara("palestra", Modalita.GARA)
	scelta.apri()
	await _aspetta(1.0)
	testi = await _testi(scelta)
	_conta("nella scelta, dove non si gioca c'è scritto perché", testi.has("Per ora qui si gioca solo lo Scontro.")
			and testi.has("Per ora solo lo Scontro e A squadre.") and testi.has("Per ora qui si gioca solo la Palla."), str(testi))
	await _tocca(scelta, "Il castello grande")
	_conta("e toccate non rispondono", scelta.mappa_scelta() == "palestra" and Mappe.scelta() == "paese", Mappe.scelta())
	scelta.chiudi()
	_conta("la mappa scelta per lo Scontro resta salvata", Mappe.scelta() == "paese")
	await _tocca(casa, "Scontro")
	await _aspetta(0.6)
	_conta("e tornando allo Scontro si ritrova", casa.mappa_mostrata() == "paese" and Arena.mappa == "paese")
	# A SQUADRE (tappa 26): solo nel castello grande, che la Home propone da sé. E lo stesso castello, nello Scontro, è un'altra arena: si riprepara.
	await _tocca(casa, "A squadre")
	await _aspetta(0.6)
	testi = await _testi(casa)
	_conta("con A squadre si va nel castello grande, e si vede", casa.mappa_mostrata() == "castellone" and Arena.mappa == "castellone" and casa.bottone("Mappa") == null
			and testi.has(Modalita.RIGHE[Modalita.SQUADRE]) and testi.has("Stanze, vicoli e mura, sei contro sei."), str(testi))
	await _pronta(porta)
	_conta("  e l'arena che si prepara è quella a squadre", (porta.get("_arena_pronta") as Arena).pianta()["partenze"].size() == Modalita.PER_SQUADRA * 2 and Mappe.in_divisa("castellone"))
	Mappe.scegli("castellone")
	await _tocca(casa, "Scontro")
	await _aspetta(0.6)
	await _pronta(porta)
	_conta("  tornando allo Scontro nello stesso castello, è di nuovo quella di tutti contro tutti", Arena.mappa == "castellone" and not Mappe.in_divisa("castellone")
			and (porta.get("_arena_pronta") as Arena).pianta()["partenze"].size() == 10)
	Mappe.scegli("paese")
	porta.call("_apri_la_mappa")
	await _aspetta(0.6)

	# Il castello per la PALLA non porta via il paese allo SCONTRO, e viceversa: ogni modalità ricorda la sua.
	await _tocca(casa, "Palla")
	await _aspetta(0.6)
	await _tocca(casa, "Mappa")
	await _aspetta(0.6)
	await _tocca(scelta, "Il castello")
	await _tocca(scelta, "Indietro")
	_conta("la PALLA si gioca anche al castello", casa.mappa_mostrata() == "castello" and Arena.mappa == "castello", Arena.mappa)
	await _aspetta(0.6)
	await _tocca(casa, "Scontro")
	await _aspetta(0.6)
	_conta("lo SCONTRO ha ancora Il paese", casa.mappa_mostrata() == "paese" and Arena.mappa == "paese", Arena.mappa)
	Mappe._scelta = ""
	_conta("e tutte e due restano sul telefono", Mappe.per(Modalita.PALLA) == "castello" and Mappe.per(Modalita.SCONTRO) == "paese"
			and Mappe.per(Modalita.GARA) == "palestra")
	Mappe.scegli("paese")

	# Si gioca, si esce, si ritrova.
	await _pronta(porta)
	await _tocca(casa, "GIOCA")
	_conta("GIOCA entra sulla mappa scelta", current_scene is Arena and (current_scene as Arena).mappa_aperta() == "paese",
			str(current_scene))
	_conta("e in partita non si tengono in memoria le immagini delle altre", not Visiera._immagini.keys().any(func(n: String) -> bool:
		return n.ends_with("_palestra") or n.ends_with("_castellone")), str(Visiera._immagini.keys()))
	if not (current_scene is Arena):
		return
	(current_scene as Arena).torna_all_ingresso()
	Mappe._scelta = ""
	porta = await _la_porta()
	_conta("usciti dalla partita la Home ha ancora Il paese, riletta dal telefono", porta.home().mappa_mostrata() == "paese"
			and Mappe.scelta() == "paese")
	await _pronta(porta)
	_in_fondo += 1


## Entrando dalla Home, com'è sul telefono, chi comincia guarda una strada vera. L'arena si prepara dietro alla Home, dove il
## mondo non c'è ancora: il verso trovato là non vale.
func _la_prima_partita() -> void:
	Mappe.scegli("palestra")
	Modalita.scegli(Modalita.SCONTRO)
	var porta := await _apri()
	await _pronta(porta)
	# Si resta un poco sulla Home, come chi legge.
	await _aspetta(3.0)
	await _tocca(porta.home(), "GIOCA")
	_conta("(la premessa: si gioca)", current_scene is Arena)
	if not (current_scene is Arena):
		return
	await _aspetta(1.5)
	var tu := (current_scene as Arena).giocatore()
	var corsa := Strada.quanto_si_corre(tu, tu.global_position, -tu.global_transform.basis.z, 8.0)
	_conta("entrando dalla Home si guarda una strada vera, non il varco finto", corsa >= 7.9,
			"%.1f m a %.0f°" % [corsa, rad_to_deg(tu.rotation.y)])
	(current_scene as Arena).torna_all_ingresso()
	await _la_porta()
	_in_fondo += 1


## «Indietro» è sempre nello stesso punto dello schermo, qualunque sia la schermata.
func _la_freccia_indietro() -> void:
	var porta := await _apri()
	var casa := porta.home()
	var posti := {}
	await _tocca(casa, "Mappa")
	await _aspetta(0.6)
	posti["la mappa"] = porta.get("_scelta").bottone("Indietro").get_global_rect()
	await _tocca(porta.get("_scelta"), "Indietro")
	await _aspetta(0.6)
	for quale in VisieraHome.MENU:
		await _tocca(casa, quale)
		await _aspetta(0.6)
		posti[quale] = porta.menu(quale).bottone("Indietro").get_global_rect()
		await _tocca(porta.menu(quale), "Indietro")
		await _aspetta(0.6)
	await _tocca(casa, "Impostazioni")
	await _aspetta(0.6)
	var i: VisieraImpostazioni = porta.get("_impostazioni")
	posti["le impostazioni"] = i.bottone("Indietro").get_global_rect()
	await _tocca(i, "Informazioni")
	await _tocca(i, "Leggi")
	await _aspetta(0.6)
	posti["le licenze"] = i.licenze().bottone("Indietro").get_global_rect()
	var diversi := {}
	for r: Rect2 in posti.values():
		diversi[r.position.snappedf(0.1)] = true
	_conta("la freccia «indietro» sta nello stesso punto in tutte e %d le schermate" % posti.size(), posti.size() == 7 and diversi.size() == 1, str(posti))
	_in_fondo += 1


## Ogni schermata, ai tre schermi: le scritte si leggono, niente esce, le aree sono grandi quanto un dito e non si
## coprono. Il telefono da 16:9 è più stretto: la colonna resta intera e il casco si fa da parte.
func _a_tutte_le_misure() -> void:
	for schermo in SCHERMI:
		root.size = schermo
		Mappe.scegli("paese")
		var porta := await _apri()
		await _aspetta(0.5)
		await _guarda(porta.home(), schermo, "la Home")
		await _tocca(porta.home(), "Mappa")
		await _aspetta(1.2)
		await _guarda(porta.get("_scelta"), schermo, "la scelta della mappa")
		await _tocca(porta.get("_scelta"), "Indietro")
		await _aspetta(0.6)
		await _tocca(porta.home(), "Impostazioni")
		await _aspetta(0.6)
		for sezione in VisieraImpostazioni.SEZIONI:
			await _tocca(porta.get("_impostazioni"), sezione)
			await _aspetta(0.4)
			await _guarda(porta.get("_impostazioni"), schermo, "impostazioni, %s" % sezione)
		var i: VisieraImpostazioni = porta.get("_impostazioni")
		await _tocca(i, "Leggi")
		await _aspetta(0.6)
		await _tocca(i.licenze(), "Indietro")
		await _aspetta(0.6)
		await _tocca(i, "Cancella")
		await _aspetta(0.6)
		await _guarda(i.conferma(), schermo, "la conferma")
		await _tocca(i.conferma(), "TIENI TUTTO")
		await _aspetta(0.6)
		await _tocca(i, "Indietro")
		await _aspetta(0.6)
		for quale in VisieraHome.MENU:
			await _tocca(porta.home(), quale)
			await _aspetta(0.6)
			await _guarda(porta.menu(quale), schermo, quale)
			if quale == "Personaggi":
				for chi in ["Nebbia", "Stella"]:
					await _tocca(porta.menu(quale), chi)
					await _aspetta(0.5)
					await _guarda(porta.persona(), schermo, "la figura intera, %s" % chi)
					await _tocca(porta.persona(), "Indietro")
					await _aspetta(0.5)
			await _tocca(porta.menu(quale), "Indietro")
			await _aspetta(0.6)
		var b := VisieraBenvenuto.new()
		porta.add_child(b)
		b.della_mappa("paese")
		b.apri()
		await _aspetta(0.5)
		await _guarda(b, schermo, "il benvenuto")
		b.queue_free()
		await process_frame
		await _pronta(porta)
		(porta.get("_arena_pronta") as Node).get_parent()
		porta.set("_arena_pronta", null)
		await _tocca(porta.home(), "GIOCA")
		await _aspetta(0.5)
		await _guarda(porta.get("_caricamento"), schermo, "il caricamento")
	root.size = SCHERMO
	_in_fondo += 1


func _guarda(schermata: SchermataVisiera, schermo: Vector2i, chi: String) -> void:
	var u := Visiera.unita(schermata.size)
	var largo := Visiera.largo(schermata.size)
	var fascia := FASCIA if largo > 800.0 else 0.0
	var sicuro := Rect2(fascia, 0, largo - 2.0 * fascia, 386)
	var guai := PackedStringArray()
	var scritte := await _scritte(schermata)
	for s in scritte:
		var r: Rect2 = s["riquadro"]
		r = Rect2(r.position / u, r.size / u)
		if float(s["corpo"]) < SCRITTA_MINIMA - 0.3:
			guai.append("«%s» è alta %.1f" % [s["testo"], s["corpo"]])
		if not sicuro.grow(1.5).encloses(r):
			guai.append("«%s» esce: %s" % [s["testo"], r])
	var aree: Array[Control] = []
	for b in schermata.get_children():
		if (b is BottoneVisiera or b is CursoreVisiera) and (b as Control).visible:
			aree.append(b)
	for i in aree.size():
		var r: Rect2 = aree[i].get_global_rect()
		r = Rect2(r.position / u, r.size / u)
		if minf(r.size.x, r.size.y) < AREA_MINIMA - 0.1:
			guai.append("l'area di %s è %s" % [aree[i].get_meta("nome"), r.size])
		if not (aree[i] is BottoneVisiera and (aree[i] as BottoneVisiera).sul_casco) \
				and not Rect2(0, 0, largo, 402).grow(0.5).encloses(r):
			guai.append("%s esce dallo schermo: %s" % [aree[i].get_meta("nome"), r])
		for j in i:
			if r.intersects(Rect2(aree[j].get_global_rect().position / u, aree[j].get_global_rect().size / u).grow(-1.0)):
				guai.append("%s sopra %s" % [aree[i].get_meta("nome"), aree[j].get_meta("nome")])
	_conta("%d × %d, %s: si legge tutto, niente esce, le aree bastano a un dito" % [schermo.x, schermo.y, chi],
			guai.is_empty() and scritte.size() >= 4 and (aree.size() > 0 or schermata is VisieraCaricamento), "; ".join(guai))


## **Fino a sei mappe**: ne stanno per arrivare altre, coi nomi più lunghi. Le finte sono quella di serie sotto altre
## chiavi: `./palestra` per i file è la stessa, per l'elenco no.
func _fino_a_sei_mappe() -> void:
	var vere := Mappe.elenco.duplicate()
	var finte := [["Il bosco", "Sette bandiere fra gli alberi giganti."], ["La miniera", "Carrelli, gallerie e un ascensore."]]
	var tela := Control.new()
	tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(tela)
	var finta := "palestra"
	for quante in [5, 6]:
		finta = "./" + finta
		var dati: Dictionary = (vere[0] as Dictionary).duplicate()
		dati.merge({"chiave": finta, "nome": finte[quante - 5][0], "riga": finte[quante - 5][1]}, true)
		Mappe.elenco.append(dati)
		var scelta := VisieraMappa.new()
		tela.add_child(scelta)
		scelta.prepara("castellone", Modalita.SCONTRO)
		scelta.apri()
		await _aspetta(0.6)
		_conta("con %d mappe ci sono tutte" % quante, (await _testi(scelta)).has(finte[quante - 5][0]))
		await _guarda(scelta, SCHERMO, "la scelta con %d mappe" % quante)
		scelta.queue_free()
		await process_frame
	tela.queue_free()
	Mappe.elenco.assign(vere)
	await process_frame
	_in_fondo += 1


## **Chi cambia mappa mentre una si prepara** non lascia nodi fuori dalla scena: fino al passo 8 della tappa 18 i pezzi
## del vestito già fatti e non ancora al loro posto non li liberava nessuno.
func _le_mappe_lasciate_a_meta() -> void:
	Mappe.scegli("castellone")
	var porta := await _apri()
	await _pronta(porta)
	var prima := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var a_meta := 0
	# Lasciata a metà in momenti diversi: due, quattro, sei... fotogrammi dentro il vestito di ARENA.
	for quanto in range(4, 40, 4):
		for mappa: String in ["palestra", "castellone"]:
			Arena.mappa = mappa
			porta.call("_prepara_l_arena")
			for i in quanto:
				await process_frame
			a_meta += 1 if porta.get("_arena_pronta") == null else 0
	await _pronta(porta)
	for i in 3:
		await process_frame
	var dopo := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_conta("cambiando mappa a metà preparazione non resta nessun nodo fuori dalla scena", dopo <= prima and a_meta > 10,
			"%d orfani, prima %d; %d lasciate a metà" % [dopo, prima, a_meta])
	current_scene.queue_free()
	await process_frame
	_in_fondo += 1


# ------------------------------------------------------------------ gli attrezzi del collaudo

## Si apre il gioco: la Home, coi primi istanti da sorda già passati.
func _apri() -> Ingresso:
	if is_instance_valid(current_scene):
		current_scene.queue_free()
	change_scene_to_file("res://scenes/ingresso.tscn")
	return await _la_porta()


func _la_porta() -> Ingresso:
	var scadenza := Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < scadenza and not (current_scene is Ingresso and (current_scene as Ingresso).home() != null):
		await process_frame
	await _aspetta(SchermataVisiera.SORDA + 0.05)
	return current_scene


func _pronta(porta: Node) -> void:
	var scadenza := Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < scadenza and porta.get("_arena_pronta") == null:
		await process_frame


func _aspetta(secondi: float) -> void:
	await create_timer(secondi).timeout


## Il dito in mezzo a un bottone, quando la schermata ha finito di essere sorda.
func _tocca(schermata: SchermataVisiera, nome: String) -> void:
	while schermata.eta < SchermataVisiera.SORDA + 0.02:
		await process_frame
	var b := schermata.bottone(nome)
	if b == null:
		_conta("(la premessa: c'è un bottone %s)" % nome, false)
		return
	await _dito(root.get_final_transform() * b.get_global_rect().get_center())


## Il dito in un punto dello schermo, in punti del disegno.
func _tocca_qui(dove: Vector2) -> void:
	await _dito(root.get_final_transform() * (dove * Visiera.unita(root.get_visible_rect().size)))


func _dito(dove: Vector2) -> void:
	for giu in [true, false]:
		var evento := InputEventScreenTouch.new()
		evento.position = dove
		evento.pressed = giu
		Input.parse_input_event(evento)
		Input.flush_buffered_events()
		await process_frame
	await process_frame


## Quello che si legge su una schermata, ridisegnata apposta: testo, corpo, riquadro.
func _scritte(schermata: SchermataVisiera) -> Array[Dictionary]:
	Penna.registro.clear()
	Penna.registra = true
	schermata.ridisegna()
	for b in schermata.get_children():
		if b is BottoneVisiera:
			(b as BottoneVisiera).queue_redraw()
	await process_frame
	await process_frame
	Penna.registra = false
	return Penna.registro.duplicate()


func _testi(schermata: SchermataVisiera) -> Array:
	return (await _scritte(schermata)).map(func(s: Dictionary) -> String: return s["testo"])


func _conta(cosa: String, esito: bool, dettaglio := "") -> void:
	_prove += 1
	if esito:
		print("  ok   ", cosa)
	else:
		_errori += 1
		print("  NO   ", cosa, ("   (%s)" % dettaglio) if dettaglio != "" else "")

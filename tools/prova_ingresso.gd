extends SceneTree

## Collaudo della schermata d'ingresso (tappa 7, blocco C).
##
## È **la scena principale**: se si rompe, il gioco non si apre e non lo dice
## nessuno finché non si tocca il link dal telefono. I controlli sono pochi e
## grossi: che si apra, che ci sia GIOCA, che il gesto nascosto apra il banco di
## prova, che sul palco ci sia il personaggio e che suoni la musica. E, dalla tappa 18, che si veda su
## quale mappa si va e la si cambi coi tocchi: qui il dito è un `InputEventScreenTouch` sullo schermo, non una
## chiamata al pulsante.
##
## Uso:  godot --headless --path . -s tools/prova_ingresso.gd

var _errori := 0
var _prove := 0


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	_conta("la scena principale del progetto è l'ingresso",
			String(ProjectSettings.get_setting("application/run/main_scene"))
			== "res://scenes/ingresso.tscn",
			String(ProjectSettings.get_setting("application/run/main_scene")))

	var ingresso: Node = load("res://scenes/ingresso.tscn").instantiate()
	root.add_child(ingresso)
	await process_frame
	await process_frame

	var tasti := _pulsanti(ingresso)
	_conta("c'è un pulsante GIOCA", tasti.has("GIOCA"), str(tasti.keys()))
	_conta("e il gioco non parte in partita finché non lo si tocca",
			not Arena.modo_partita)

	# **Il gesto nascosto**: cinque tocchi sulla riga della versione. Prima non si
	# vede niente — i banchi di prova servono a noi, non a chi gioca.
	_conta("il banco di prova è chiuso", not bool(ingresso.call("banco_aperto")))
	for i in Ingresso.TOCCHI_PER_APRIRE - 1:
		ingresso.call("_tocco")
	_conta("quattro tocchi non bastano", not bool(ingresso.call("banco_aperto")))
	ingresso.call("_tocco")
	_conta("al quinto si apre", bool(ingresso.call("banco_aperto")))
	await process_frame
	tasti = _pulsanti(ingresso)
	for dove in ["ARENA LIBERA", "POLIGONO", "ANGOLO"]:
		_conta("e porta a «%s»" % dove, tasti.has(dove))

	# Il personaggio sul palco (tappa 8, blocco I): il tuo corpo vero, col blaster.
	var corpo: Variant = ingresso.call("personaggio")
	_conta("sul palco c'è il tuo personaggio", corpo is Corpo and (corpo as Corpo).chi == "TU")
	_conta("e c'è la musica d'ingresso", Suoni.brano() == "musica_ingresso", Suoni.brano())
	_conta("il dardo parte a 24 m/s", is_equal_approx(Proiettile.velocita, Proiettile.VELOCITA_VELOCE),
			"%.0f m/s" % Proiettile.velocita)

	await _l_arena_pronta(ingresso)
	await _gioca_prima_del_tempo()
	await _la_scelta_della_mappa()
	await _fino_a_sei_mappe()
	await _le_mappe_lasciate_a_meta()

	print("\nINGRESSO: %d prove, %s" %
			[_prove, "tutte passate." if _errori == 0 else "%d ERRORI." % _errori])
	quit(1 if _errori > 0 else 0)


## **L'arena che si prepara dietro l'ingresso** (tappa 9). Dal telefono, premuto
## GIOCA, un fotogramma durava 15,5 secondi; adesso l'arena deve essere già lì —
## costruita, scaldata, ferma — e GIOCA la porta sullo schermo e basta.
func _l_arena_pronta(ingresso: Node) -> void:
	var inizio := Time.get_ticks_msec()
	# Il gemello diradato di un vestito cotto deve disegnarsi almeno una volta mentre si scalda, o il suo shader si compila
	# in partita, nel momento in cui la camera sfiora il primo muro.
	var gemello_visto := false
	var corpo_visto := false
	while Time.get_ticks_msec() - inizio < 60000 and ingresso.get("_arena_pronta") == null:
		await process_frame
		if not gemello_visto and ingresso.get("_vetrina") != null:
			gemello_visto = (ingresso.get("_vetrina") as Node).find_children("*", "MeshInstance3D", true, false).any(
					func(m: MeshInstance3D) -> bool: return m.material_override == Vestito.materiale_rado() and m.is_visible_in_tree())
		# E la copia a puntini del tuo corpo (`Corpo.dirada`): serve la prima volta che si finisce in un angolo.
		if not corpo_visto and ingresso.get("_vetrina") != null:
			corpo_visto = (ingresso.get("_vetrina") as Node).find_children("*", "MeshInstance3D", true, false).any(_e_il_corpo_a_puntini)
	var pronta: Node = ingresso.get("_arena_pronta")
	_conta("l'arena si prepara dietro l'ingresso", pronta != null,
			"dopo %.1f s non è pronta" % ((Time.get_ticks_msec() - inizio) / 1000.0))
	if pronta == null:
		return
	print("       (pronta in %.1f s, senza schermo)" % ((Time.get_ticks_msec() - inizio) / 1000.0))
	_conta("ferma finché non si entra", pronta.process_mode == Node.PROCESS_MODE_DISABLED)
	_conta("la vetrina, finito il riscaldamento, non disegna più",
			(ingresso.get("_vetrina") as SubViewport).render_target_update_mode
			== SubViewport.UPDATE_DISABLED)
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
	var giocatore := pronta.call("giocatore") as Giocatore
	_conta("e anche il tuo corpo", giocatore.corpo().is_visible_in_tree())
	_conta("la scorta tiene in vita gli shader", Scorta.quanti() >= 10, str(Scorta.quanti()))

	ingresso.call("_comincia")
	await process_frame
	await process_frame
	_conta("premuto GIOCA, si entra nell'arena già pronta", current_scene == pronta,
			str(current_scene))
	_conta("che è sullo schermo, non più nella vetrina", pronta.get_parent() == root)
	_conta("e la partita parte col fischio", float(pronta.call("conto_alla_rovescia")) > 0.0)
	_conta("con la musica della partita", Suoni.brano() == "musica_partita", Suoni.brano())
	_conta("la camera è quella di chi gioca", root.get_camera_3d() == giocatore.camera())
	_conta("e i colpi si vedono: le scintille sono entrate con l'arena", Scintille.attivo != null
			and pronta.is_ancestor_of(Scintille.attivo))
	_conta("e l'ingresso se n'è andato", not is_instance_valid(ingresso))
	pronta.queue_free()
	await process_frame


func _e_il_corpo_a_puntini(m: MeshInstance3D) -> bool:
	var pelle := m.material_override as BaseMaterial3D
	return m.is_visible_in_tree() and m.get_parent() is Corpo and pelle != null \
			and pelle.distance_fade_mode == BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER


## Premuto GIOCA **prima** che l'arena sia pronta: si aspetta, e si entra appena lo è.
func _gioca_prima_del_tempo() -> void:
	var ingresso: Node = load("res://scenes/ingresso.tscn").instantiate()
	root.add_child(ingresso)
	await process_frame
	ingresso.call("_comincia")
	await process_frame
	_conta("premuto GIOCA prima del tempo, si resta all'ingresso ad aspettare",
			is_instance_valid(ingresso) and not (current_scene is Arena))
	var inizio := Time.get_ticks_msec()
	while Time.get_ticks_msec() - inizio < 60000 and not (current_scene is Arena):
		await process_frame
	_conta("e si entra appena l'arena è pronta", current_scene is Arena)
	if current_scene is Arena:
		current_scene.queue_free()
	await process_frame


# ------------------------------------------------------------------ la mappa

## Lo schermo dell'iPhone, e la sua fascia sicura: 62 punti ai lati e 20 sotto.
const SCHERMO := Vector2i(874, 402)
const SICURO := Rect2(62, 0, 750, 382)
const SCRITTA_MINIMA := 12.0


func _la_scelta_della_mappa() -> void:
	# Un telefono dove nessuno ha mai scelto niente: un file suo, che non c'è.
	Mappe.file = "user://mappa_ingresso_%d.cfg" % OS.get_process_id()
	Mappe._scelta = ""
	var modalita_di_prima := Modalita.scelta()
	Modalita._scelta = Modalita.SCONTRO
	root.size = SCHERMO
	change_scene_to_file("res://scenes/ingresso.tscn")
	var home := await _la_home()
	var carta: CartaMappa = home.get("_carta")
	_conta("senza niente di salvato si va sulla mappa di oggi, che si chiama ARENA",
			carta.nome_mostrato() == "ARENA" and Arena.mappa == "palestra", "%s, %s" % [carta.nome_mostrato(), Arena.mappa])
	_conta("la carta sta accanto a GIOCA, alla sua altezza", _sullo_schermo(carta).intersects(
			_sullo_schermo(home.get("_gioca")).grow(24.0)) and not _sullo_schermo(carta).intersects(_sullo_schermo(home.get("_gioca"))))
	_scritte_e_fascia(home, "sulla Home")

	await _tocca(_sullo_schermo(carta).get_center())
	var scelta: SceltaMappa = home.get("_scelta")
	_conta("un tocco sulla carta apre la scelta", is_instance_valid(scelta))
	if not is_instance_valid(scelta):
		return
	await _aspetta(0.4)
	var nomi := scelta.carte().map(func(c: CartaMappa) -> String: return c.nome_mostrato())
	_conta("con tutte le mappe insieme", nomi == Mappe.pronte().map(func(m: String) -> String: return Mappe.dati(m)["nome"]), str(nomi))
	_conta("ognuna con le sue foto", Mappe.pronte().all(func(m: String) -> bool:
		return Fondale.leggi(Fondale.carta(m)) != null and Fondale.leggi(Fondale.foto(m)) != null))
	_scritte_e_fascia(scelta, "nella scelta")
	var chiudi: Button = _pulsanti(scelta)["CHIUDI"]
	await _tocca(_sullo_schermo(chiudi).get_center())
	await _aspetta(0.4)
	_conta("CHIUDI la chiude e non cambia niente", not is_instance_valid(home.get("_scelta")) and Mappe.scelta() == "palestra"
			and Arena.mappa == "palestra" and (home.get("_comandi") as Control).modulate.a > 0.99)

	# Il vuoto sotto le carte chiude, e la Home che sta dietro non lo sente.
	await _tocca(_sullo_schermo(carta).get_center())
	await _aspetta(0.3)
	_conta("(la premessa: la scelta si è riaperta)", is_instance_valid(home.get("_scelta")))
	await _tocca(Vector2(SCHERMO.x * 0.2, SCHERMO.y - 25.0))
	await _aspetta(0.4)
	_conta("anche un tocco fuori dalle carte", not is_instance_valid(home.get("_scelta")) and Mappe.scelta() == "palestra")
	await _tocca(Vector2(SCHERMO.x * 0.2, SCHERMO.y - 25.0))
	_conta("controprova: lo stesso tocco a scelta chiusa non apre niente", not is_instance_valid(home.get("_scelta")))

	for mappa: String in ["piana", "alta", "paese"]:
		await _scegli_col_dito(home, mappa)
		_conta("scelta %s, la Home lo dice subito" % mappa.to_upper(), carta.nome_mostrato() == Mappe.dati(mappa)["nome"]
				and Arena.mappa == mappa, "%s, %s" % [carta.nome_mostrato(), Arena.mappa])
	# Due cambi di fila, il secondo a preparazione appena partita: ne resta una sola, l'ultima.
	await _scegli_col_dito(home, "piana")
	await _pronta(home)
	var arene := root.find_children("*", "Arena", true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	_conta("cambiando mappa di fretta resta un'arena sola, quella dell'ultima", arene.size() == 1
			and (arene[0] as Arena).mappa_aperta() == "piana", str(arene.size()))
	_conta("la Home è sempre la stessa, non si è ricaricata", current_scene == home)
	_conta("dietro al personaggio c'è la foto di quella mappa", ((home.get("_fondale") as MeshInstance3D).material_override
			as StandardMaterial3D).albedo_texture == Fondale.leggi(Fondale.foto("piana")))

	# In GARA e nella PALLA si gioca sulla mappa di oggi, e la Home lo dice.
	for modo in [Modalita.GARA, Modalita.PALLA]:
		await _tocca(_sullo_schermo((home.get("_modalita") as Array)[modo]).get_center())
		var nota: String = (home.get("_nota") as Label).text
		_conta("con la %s la Home dice che si gioca su ARENA, e dove si gioca sulle altre" % Modalita.NOMI[modo],
				carta.nome_mostrato() == "ARENA" and Arena.mappa == "palestra"
				and carta.riga_mostrata() == "LA %s SI GIOCA SOLO QUI" % Modalita.NOMI[modo]
				and nota == "LE ALTRE 3 MAPPE: SOLO NELLO SCONTRO", "%s, %s" % [carta.riga_mostrata(), nota])
		_scritte_e_fascia(home, "con la %s" % Modalita.NOMI[modo])
		await _tocca(_sullo_schermo(carta).get_center())
		_conta("e la carta non apre una scelta che non c'è", not is_instance_valid(home.get("_scelta"))
				and carta.linguetta_mostrata() == "")
	_conta("la mappa scelta per lo SCONTRO resta salvata", Mappe.scelta() == "piana")
	await _tocca(_sullo_schermo((home.get("_modalita") as Array)[Modalita.SCONTRO]).get_center())
	_conta("e tornando allo SCONTRO si ritrova", carta.nome_mostrato() == "PIANA" and Arena.mappa == "piana")

	# Si gioca, si esce, si ritrova.
	await _pronta(home)
	await _tocca(_sullo_schermo(home.get("_gioca")).get_center())
	await process_frame
	_conta("GIOCA entra sulla mappa scelta", current_scene is Arena and (current_scene as Arena).mappa_aperta() == "piana",
			str(current_scene))
	if not (current_scene is Arena):
		return
	(current_scene as Arena).torna_all_ingresso()
	home = await _la_home()
	Mappe._scelta = ""
	_conta("usciti dalla partita la Home dice ancora PIANA, riletta dal telefono",
			(home.get("_carta") as CartaMappa).nome_mostrato() == "PIANA" and Mappe.scelta() == "piana")
	await _pronta(home)
	home.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Mappe.file))
	Mappe.file = "user://mappa.cfg"
	Mappe._scelta = ""
	Modalita.scegli(modalita_di_prima)
	await process_frame
	await process_frame


## **Fino a sei mappe** (tappa 18, passo 8): stanno per arrivarne tre, coi nomi più lunghi. Le finte sono quella di oggi
## sotto altre chiavi: `./palestra` per i file è la stessa, per l'elenco no.
func _fino_a_sei_mappe() -> void:
	var vere := Mappe.elenco.duplicate()
	# Si parte dalle prime tre, e le altre entrano una alla volta: quelle che ci sono già e quelle che verranno.
	Mappe.elenco.assign(vere.slice(0, 3))
	var finte := [["IL PAESE", "CASE, VICOLI E UNA FONTANA"], ["IL BOSCO", "TRONCHI, PONTI E CASE SUGLI ALBERI"],
			["IL CASTELLO", "MURA, TORRI E UN CORTILE IN SALITA"]]
	root.size = SCHERMO
	var tela := Control.new()
	tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(tela)
	var finta := "palestra"
	for quante in range(3, 7):
		if quante > 3:
			finta = "./" + finta
			var dati: Dictionary = (vere[0] as Dictionary).duplicate()
			dati.merge({"chiave": finta, "nome": finte[quante - 4][0], "riga": finte[quante - 4][1]}, true)
			Mappe.elenco.append(dati)
		var scelta := SceltaMappa.new()
		tela.add_child(scelta)
		scelta.apri(Ingresso.FASCIA)
		await process_frame
		var carte := scelta.carte()
		var guai := PackedStringArray()
		for i in carte.size():
			var qui := _sullo_schermo(carte[i])
			if qui.size.y < 44.0 or qui.end.y > SCHERMO.y - 20.0:
				guai.append("%s: %s" % [carte[i].nome_mostrato(), qui])
			for j in i:
				# Pendono tutte allo stesso modo: basta che non si tocchino i rettangoli.
				if qui.intersects(_sullo_schermo(carte[j])):
					guai.append("%s sopra %s" % [carte[i].nome_mostrato(), carte[j].nome_mostrato()])
			var largo := Comandi.carattere_titolo().get_string_size(carte[i].nome_mostrato(), HORIZONTAL_ALIGNMENT_LEFT, -1,
					carte[i].alto_il_nome()).x
			if largo > carte[i].size.x - 30.0:
				guai.append("%s esce dalla carta" % carte[i].nome_mostrato())
		_conta("con %d mappe le carte stanno sullo schermo, una accanto all'altra, coi nomi dentro" % quante,
				carte.size() == quante and guai.is_empty(), "%d carte; %s" % [carte.size(), "; ".join(guai)])
		_scritte_e_fascia(scelta, "nella scelta con %d mappe" % quante)
		scelta.queue_free()
		await process_frame
	var stretta := CartaMappa.new(Vector2(314, 264))
	stretta.mostra(finta)
	stretta.set("_nome", "IL CASTELLO DEGLI SPECCHI")
	_conta("un nome troppo lungo si rimpicciolisce invece di uscire dalla carta della Home", stretta.alto_il_nome() < 76
			and Comandi.carattere_titolo().get_string_size("IL CASTELLO DEGLI SPECCHI", HORIZONTAL_ALIGNMENT_LEFT, -1,
			stretta.alto_il_nome()).x < 314.0 - 30.0, str(stretta.alto_il_nome()))
	stretta.free()
	tela.queue_free()
	Mappe.elenco.assign(vere)
	await process_frame


## **Chi cambia mappa mentre una si prepara** non lascia nodi fuori dalla scena: fino al passo 8 della tappa 18 i pezzi
## del vestito già fatti e non ancora al loro posto non li liberava nessuno.
func _le_mappe_lasciate_a_meta() -> void:
	Mappe.file = "user://mappa_ingresso_%d.cfg" % OS.get_process_id()
	Mappe._scelta = "piana"
	var modalita_di_prima := Modalita.scelta()
	Modalita._scelta = Modalita.SCONTRO
	change_scene_to_file("res://scenes/ingresso.tscn")
	var home := await _la_home()
	await _pronta(home)
	var prima := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var a_meta := 0
	# Lasciata a metà in momenti diversi: due, quattro, sei... fotogrammi dentro il vestito di ARENA.
	for quanto in range(4, 40, 4):
		for mappa: String in ["palestra", "piana"]:
			Mappe.scegli(mappa)
			home.call("_apri_la_mappa")
			for i in quanto:
				await process_frame
			a_meta += 1 if home.get("_arena_pronta") == null else 0
	await _pronta(home)
	for i in 3:
		await process_frame
	var dopo := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_conta("cambiando mappa a metà preparazione non resta nessun nodo fuori dalla scena", dopo <= prima and a_meta > 10,
			"%d orfani, prima %d; %d lasciate a metà" % [dopo, prima, a_meta])
	home.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Mappe.file))
	Mappe.file = "user://mappa.cfg"
	Mappe._scelta = ""
	Modalita.scegli(modalita_di_prima)
	await process_frame


## Il dito: carta, mappa.
func _scegli_col_dito(home: Node, mappa: String) -> void:
	await _tocca(_sullo_schermo(home.get("_carta")).get_center())
	await _aspetta(0.3)
	var scelta: SceltaMappa = home.get("_scelta")
	if is_instance_valid(scelta):
		await _tocca(_sullo_schermo(scelta.carte()[Mappe.pronte().find(mappa)]).get_center())
		await _aspetta(0.3)


## Un dito vero, in punti dello schermo: giù, un fotogramma, su.
func _tocca(dove: Vector2) -> void:
	for giu in [true, false]:
		var evento := InputEventScreenTouch.new()
		evento.position = dove
		evento.pressed = giu
		Input.parse_input_event(evento)
		Input.flush_buffered_events()
		await process_frame
	await process_frame


## Il rettangolo di un comando in punti dello schermo.
func _sullo_schermo(chi: Control) -> Rect2:
	return root.get_final_transform() * chi.get_global_rect()


## Ogni scritta che si vede è alta almeno 12 punti sullo schermo del telefono, tranne la versione, e sta nella
## fascia sicura come ogni cosa che si tocca.
func _scritte_e_fascia(radice: Node, dove: String) -> void:
	var scala := root.get_final_transform().get_scale().x
	var piccole := PackedStringArray()
	var fuori := PackedStringArray()
	var quante := 0
	for nodo in radice.find_children("*", "Control", true, false):
		if not (nodo is Label or nodo is Button) or not (nodo as Control).is_visible_in_tree():
			continue
		var testo := String(nodo.get("text"))
		var corpo := float((nodo as Control).get_theme_font_size("font_size"))
		var riquadro := _sullo_schermo(nodo)
		if nodo is CartaMappa:
			testo = (nodo as CartaMappa).nome_mostrato()
			corpo = float((nodo as CartaMappa).alta_la_riga())
			riquadro = riquadro.grow_side(SIDE_LEFT, (nodo as CartaMappa).sporge() * scala)
			riquadro = riquadro.grow_side(SIDE_RIGHT, (nodo as CartaMappa).sporge() * scala)
		elif nodo is Button and nodo.get_theme_stylebox("normal") is StyleBoxFlat:
			# Una lamella pende: sopra e sotto esce dal suo rettangolo.
			var pende: float = (nodo.get_theme_stylebox("normal") as StyleBoxFlat).skew.x * riquadro.size.y * 0.5
			riquadro = riquadro.grow_individual(pende, 0.0, pende, 0.0)
		if testo == "":
			continue
		quante += 1
		if corpo * scala < SCRITTA_MINIMA and nodo != radice.get("_riga_versione"):
			piccole.append("%s %.1f" % [testo, corpo * scala])
		if not SICURO.grow(0.5).encloses(riquadro):
			fuori.append("%s %s" % [testo, riquadro])
	_conta("%s ogni scritta è almeno di %.0f punti" % [dove, SCRITTA_MINIMA], piccole.is_empty() and quante >= 4, ", ".join(piccole))
	_conta("%s niente esce dalla fascia sicura dell'iPhone" % dove, fuori.is_empty(), ", ".join(fuori))


func _la_home() -> Node:
	var scadenza := Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < scadenza and not (current_scene is Ingresso and current_scene.get("_carta") != null):
		await process_frame
	await process_frame
	await process_frame
	return current_scene


func _pronta(home: Node) -> void:
	var scadenza := Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < scadenza and home.get("_arena_pronta") == null:
		await process_frame


func _aspetta(secondi: float) -> void:
	await create_timer(secondi).timeout


## I pulsanti della scena, per testo: è così che si chiamano da fuori senza
## dipendere da come sono impilati dentro.
func _pulsanti(nodo: Node) -> Dictionary:
	var trovati := {}
	for figlio in nodo.get_children():
		if figlio is Button:
			trovati[(figlio as Button).text] = figlio
		if figlio.get_child_count() > 0:
			trovati.merge(_pulsanti(figlio))
	return trovati


func _conta(cosa: String, esito: bool, dettaglio := "") -> void:
	_prove += 1
	if esito:
		print("  ok   ", cosa)
	else:
		_errori += 1
		print("  NO   ", cosa, ("   (%s)" % dettaglio) if dettaglio != "" else "")

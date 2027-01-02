extends SceneTree

## Collaudo del **personaggio scelto** (2/01/2027, tappa 29, lavoro 8): la scelta che resta, chi lascia il posto a STELLA, le stesse regole per tutti,
## e la schermata a figura intera, che in memoria non lascia niente.
##
## Uso:  godot --headless --fixed-fps 60 --path . -s tools/prova_personaggio.gd

const SCHERMO := Vector2i(874, 402)
## Le mappe e le modalità in cui si gioca.
const CASI := [["palestra", Modalita.SCONTRO], ["palestra", Modalita.GARA], ["palestra", Modalita.PALLA], ["paese", Modalita.SCONTRO],
		["castello", Modalita.PALLA], ["castellone", Modalita.SCONTRO], ["castellone", Modalita.SQUADRE]]

var _errori := 0
var _prove := 0


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Mappe.file = "user://mappa_personaggio_%d.cfg" % OS.get_process_id()
	Mappe._scelta = ""
	Preferenze.usa("user://preferenze_personaggio_%d.cfg" % OS.get_process_id())
	Preferenze.ricomincia()
	var modalita_di_prima := Modalita.scelta()
	Modalita._scelta = Modalita.SCONTRO
	await process_frame
	root.size = SCHERMO
	_la_scelta()
	_chi_c_e_in_campo()
	await _stesse_regole()
	await _a_squadre()
	await _la_figura_intera()
	for f in [Mappe.file, Preferenze.file]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	Modalita.scegli(modalita_di_prima)
	_conta("le prove sono arrivate in fondo", true)
	print("\nPERSONAGGIO: %d prove, %s" % [_prove, "tutte passate." if _errori == 0 else "%d ERRORI." % _errori])
	quit(1 if _errori > 0 else 0)


func _la_scelta() -> void:
	_conta("chi non ha mai scelto è quello di sempre", Preferenze.personaggio() == "TU" and Corpo.corpo_di("TU") == "TU")
	Preferenze.segna_la_partita(Modalita.SCONTRO, {"colpi": 3, "vinta": true})
	Preferenze.scegli_personaggio("GELO")
	Preferenze.usa(Preferenze.file)
	_conta("la scelta resta, chiuso e riaperto il gioco, e il profilo è quello", Preferenze.personaggio() == "GELO" and Corpo.corpo_di("TU") == "GELO" and Preferenze.profilo("vinte") == 1)
	var male := ""
	for brutto: Variant in ["BOH", "ONDA", "", 7, null, [], {"a": 1}]:
		Preferenze._dati().set_value(Preferenze.PROFILO, "personaggio", brutto)
		if Preferenze.personaggio() != "TU":
			male += " %s" % [brutto]
	_conta("con un nome che non c'è si torna a quello di sempre", male == "", male)
	Preferenze.ricomincia()


## Per ogni mappa e per ogni scelta: mai due corpi uguali, tanti avversari quanti prima, e STELLA solo dove serve.
func _chi_c_e_in_campo() -> void:
	for caso: Array in CASI:
		var mappa: String = caso[0]
		Modalita._scelta = caso[1]
		Arena.mappa = mappa
		Preferenze.scegli_personaggio("TU")
		var di_prima := Arena.nomi_per(mappa)
		var di_sempre: Array = (Arena.NOMI + Arena.NOMI_IN_PIU).slice(0, Mappe.in_campo(mappa) - 1)
		var male := "" if caso[1] == Modalita.SQUADRE or di_prima == di_sempre else " senza scelta: %s" % [di_prima]
		for chi: String in Corpo.PERSONAGGI:
			Preferenze.scegli_personaggio(chi)
			var nomi := Arena.nomi_per(mappa)
			var corpi := nomi.map(Corpo.corpo_di)
			if caso[1] == Modalita.SQUADRE:
				if nomi != di_prima or Corpo.corpo_di("TU") != "TU" or Corpo.squadra_di("TU") != 0:
					male += " %s: %s" % [chi, nomi]
				continue
			var attesi := di_prima.map(func(n: String) -> String: return Corpo.STELLA if n == chi else n)
			if Corpo.corpo_di("TU") != chi or nomi != attesi or corpi.has(chi) or corpi.any(func(c: String) -> bool: return corpi.count(c) > 1):
				male += " %s: %s" % [chi, nomi]
		_conta("%s, %s: %s" % [mappa, Modalita.CHIAVI[caso[1]], "con le divise di squadra resti blu, e gli altri sono quelli di sempre" if caso[1] == Modalita.SQUADRE
				else "il tuo personaggio non c'è due volte, e al suo posto entra Stella"], male == "", male)
	Modalita._scelta = Modalita.SCONTRO
	Preferenze.scegli_personaggio("TU")


## Tutto quello che conta per il gioco: la capsula, gli occhi, la canna, la camera, e le stesse cose di chi ti sta contro.
func _numeri(arena: Arena) -> Dictionary:
	var io := arena.giocatore()
	var capsula := (io.find_children("*", "CollisionShape3D", false, false)[0] as CollisionShape3D)
	var fuori := {"raggio": (capsula.shape as CapsuleShape3D).radius, "alto": (capsula.shape as CapsuleShape3D).height, "dove": capsula.position, "scala": io.scale,
			"testa": (io.get("_testa") as Node3D).position, "canna": (io.get("_canna") as Node3D).transform, "braccio": (io.get("_braccio") as SpringArm3D).position,
			"lungo": (io.get("_braccio") as SpringArm3D).spring_length, "campo": io.camera().fov, "strato": io.collision_layer, "maschera": io.collision_mask,
			"anello": ((io.get("_anello_a_terra") as MeshInstance3D).material_override as StandardMaterial3D).albedo_color}
	fuori["loro"] = arena.avversari().map(func(b: Avversario) -> Array:
		var sua := b.find_children("*", "CollisionShape3D", false, false)[0] as CollisionShape3D
		return [(sua.shape as CapsuleShape3D).radius, (sua.shape as CapsuleShape3D).height, sua.position, b.scale, b.livello(), b.call("_tinta_dei_segni"), b.corpo().contorni_accesi()])
	return fuori


func _stesse_regole() -> void:
	Arena.modo_partita = true
	Arena.mappa = "palestra"
	var di_sempre := {}
	var corsa := 0.0
	for chi: String in Corpo.PERSONAGGI:
		Preferenze.scegli_personaggio(chi)
		var arena := await _un_arena()
		var io := arena.giocatore()
		var numeri := _numeri(arena)
		if chi == "TU":
			di_sempre = numeri
			_conta("nello Scontro il segno degli altri è arancio", numeri["loro"].all(func(l: Array) -> bool: return l[5] == Corpo.SEGNI[1]))
		var corpi := arena.avversari().map(func(b: Avversario) -> String: return b.corpo().chi)
		_conta("%s: è il tuo corpo, le tue mani e chi cade al tuo posto; fra gli altri non c'è" % chi, io.corpo().chi == chi and (io.get("_braccia") as Braccia).chi == chi
				and (Scintille.attivo.get("_caduti")["TU"].get("_corpo") as Corpo).chi == chi and not corpi.has(chi) and corpi.size() == 5, str(corpi))
		_conta("%s: la canna in su ce l'hai tu e nessun altro" % chi, io.corpo().tiene_la_canna_in_su() and not arena.avversari().any(func(b: Avversario) -> bool: return b.corpo().tiene_la_canna_in_su()))
		_conta("%s: capsula, occhi, canna, camera, anello e avversari sono gli stessi" % chi, numeri == di_sempre, str(numeri) if numeri != di_sempre else "")
		# Si corre: stessa strada nello stesso tempo.
		var da := io.global_position
		io.velocity = Vector3.ZERO
		var verso := -io.global_transform.basis.z
		for i in 20:
			io.velocity = Vector3(verso.x, 0, verso.z) * Giocatore.VELOCITA
			io.move_and_slide()
		var fatta := io.global_position.distance_to(da)
		if chi == "TU":
			corsa = fatta
		_conta("%s: e si fa la stessa strada" % chi, fatta > 1.0 and absf(fatta - corsa) < 0.01, "%.3f contro %.3f" % [fatta, corsa])
		# I colori di quello che schizza: i tuoi, e quelli di Stella se c'è lei.
		_conta("%s: schizzi e scoppi sono del suo colore" % chi, Scintille._nome_di(io) == "TU" and Scintille._colori_della_divisa("TU") == Scintille._colori_della_divisa(chi if chi != "TU" else "STELLA")
				and Scintille._scoppio_di("TU") == Scintille.SCOPPI[chi])
		if chi == "TORO":
			_conta("TORO: in campo c'è Stella, col casco di sempre su FUORI!", arena.avversari().any(func(b: Avversario) -> bool: return b.personaggio == "STELLA" and b.corpo().chi == "TU")
					and arena.classifica().any(func(r: Dictionary) -> bool: return r["nome"] == "STELLA") and CascoVisiera.new().mostra_di("STELLA", "palestra"))
		arena.queue_free()
		await process_frame
		await process_frame
	Preferenze.scegli_personaggio("TU")


func _a_squadre() -> void:
	Modalita._scelta = Modalita.SQUADRE
	Arena.mappa = "castellone"
	Preferenze.scegli_personaggio("TORO")
	var arena := await _un_arena()
	_conta("a squadre, scelto Toro, il tuo corpo è quello blu e Toro è fra gli arancio", arena.giocatore().corpo().chi == "TU" and arena.avversari().any(func(b: Avversario) -> bool:
		return b.personaggio == "TORO" and b.corpo().chi == "TORO" and not b.con_te) and not arena.avversari().any(func(b: Avversario) -> bool: return b.personaggio == "STELLA"))
	arena.queue_free()
	await process_frame
	Arena.modo_partita = false
	Modalita._scelta = Modalita.SCONTRO
	Preferenze.scegli_personaggio("TU")


func _un_arena() -> Arena:
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(arena)
	await _finche(func() -> bool: return arena.in_sfida() and (arena.get("_in_arrivo") as Array).is_empty() and not arena.avversari().is_empty(), 60.0)
	return arena


# ------------------------------------------------------------------ dal menù

func _la_figura_intera() -> void:
	Mappe.scegli("palestra")
	Preferenze.segna_visto("benvenuto")
	change_scene_to_file("res://scenes/ingresso.tscn")
	await _finche(func() -> bool: return current_scene is Ingresso and (current_scene as Ingresso).home() != null, 20.0)
	var porta: Ingresso = current_scene
	await _finche(func() -> bool: return porta.get("_arena_pronta") != null, 90.0)
	var giri := int(porta.get("_giro"))
	await _tocca(porta.home(), "Personaggi")
	var fila: VisieraPersonaggi = porta.menu("Personaggi")
	# Si guardano tutti.
	var male := ""
	var letti := {}
	for chi: String in Corpo.PERSONAGGI:
		if fila.bottone(_nome_di(chi)) == null:
			await _tocca(fila, "Gli altri sei" if fila.bottone("Gli altri sei") != null else "I primi sei")
		await _tocca(fila, _nome_di(chi))
		var p := porta.persona()
		var corpo: Corpo = p.get("_corpo")
		if p.chi() != chi or corpo == null or corpo.chi != chi or not p.visible or p.bottone("SCEGLI").visible == (chi == "TU") if p.bottone("SCEGLI") != null else chi != "TU":
			male += " " + chi
		letti[chi] = Umano._fotografia(chi)
		await _tocca(p, "Indietro")
		await _aspetta(0.5)
	_conta("toccato un casco si vede il corpo intero, e si può scegliere chi non si è già", male == "", male)
	_conta("Onda e Rame, che un corpo loro non ce l'hanno, non si toccano", fila.bottone("Onda") == null and fila.bottone("Rame") == null)
	_conta("chiusa la schermata il corpo non c'è più", porta.persona().get("_vista") == null and porta.persona().get("_corpo") == null)
	var in_campo := Arena.corpi_in_campo(Arena.mappa)
	var rimasti := letti.keys().filter(func(chi: String) -> bool: return not in_campo.has(chi) and (ResourceLoader.has_cached(letti[chi]) or Umano._pelli.has(chi)))
	_conta("e in memoria non resta nessuno di quelli che in campo non ci sono", in_campo.size() == 7 and rimasti.is_empty(), str(rimasti))
	await _tocca(fila, "Indietro")
	await _aspetta(0.5)
	_conta("guardarli e basta non fa ripreparare la partita", int(porta.get("_giro")) == giri and Preferenze.personaggio() == "TU")
	# Si gira col dito, e si sceglie.
	await _tocca(porta.home(), "Personaggi")
	await _tocca(fila, "Toro")
	var p := porta.persona()
	# Quella di prima se ne sta ancora andando, e sta sopra.
	await _aspetta(0.4)
	var prima := p.girato()
	await _striscia(p.get("_dito"), 120.0)
	_conta("col dito si gira: un terzo del suo posto è un terzo di giro", absf(p.girato() - prima + TAU * 120.0 / 360.0) < 0.15, "%.2f" % (p.girato() - prima))
	await _tocca(p, "SCEGLI")
	_conta("SCEGLI lo sceglie, e il bottone se ne va", Preferenze.personaggio() == "TORO" and p.bottone("SCEGLI") == null)
	await _tocca(p, "Indietro")
	await _aspetta(0.5)
	await _tocca(fila, "Indietro")
	await _aspetta(0.5)
	_conta("tornando alla Home la partita si riprepara", int(porta.get("_giro")) == giri + 1)
	await _finche(func() -> bool: return porta.get("_arena_pronta") != null, 90.0)
	var pronta: Arena = porta.get("_arena_pronta")
	_conta("e dentro ci sei tu, vestito da Toro", pronta.giocatore().corpo().chi == "TORO" and not Umano._pelli.has("CORVO"))
	await _tocca(porta.home(), "GIOCA")
	await _finche(func() -> bool: return current_scene is Arena and (current_scene as Arena).avversari().size() == 5, 30.0)
	_conta("in partita non c'è nessuna vetrina, e i corpi letti sono quelli in campo", root.find_children("*", "SubViewport", true, false).all(func(v: Node) -> bool: return not v.get_parent() is VisieraPersona)
			and Umano.CHI.keys().all(func(chi: String) -> bool: return Umano._pelli.has(chi) == Arena.corpi_in_campo(Arena.mappa).has(chi)), str(Umano._pelli.keys()))
	# Di nuovo al menù: la scelta c'è ancora, e si vede.
	(current_scene as Arena).torna_all_ingresso()
	await _finche(func() -> bool: return current_scene is Ingresso and (current_scene as Ingresso).home() != null, 20.0)
	porta = current_scene
	await _tocca(porta.home(), "Personaggi")
	fila = porta.menu("Personaggi")
	Preferenze.scegli_personaggio("MOSTO")
	fila.prepara("palestra")
	_conta("si apre sulla fila di chi si è scelto", fila.bottone("Mosto") != null and fila.bottone("Toro") == null)


static func _nome_di(chi: String) -> String:
	return "Stella" if chi == "TU" else Esito.nome(chi)


func _tocca(schermata: SchermataVisiera, nome: String) -> void:
	while schermata.eta < SchermataVisiera.SORDA + 0.3 or not schermata.visible:
		await process_frame
	var b := schermata.bottone(nome)
	if b == null:
		_conta("(la premessa: c'è un bottone %s)" % nome, false)
		return
	var dove := root.get_final_transform() * b.get_global_rect().get_center()
	for giu in [true, false]:
		_dito(dove, giu)
		await process_frame
	await process_frame


func _dito(dove: Vector2, giu: bool) -> void:
	var evento := InputEventScreenTouch.new()
	evento.position = dove
	evento.pressed = giu
	Input.parse_input_event(evento)
	Input.flush_buffered_events()


## Il dito scivola verso destra, di tanti punti del disegno, a passi.
func _striscia(su: Control, punti: float) -> void:
	var u := Visiera.unita(root.get_visible_rect().size)
	var da := su.get_global_rect().get_center()
	var t := root.get_final_transform()
	_dito(t * da, true)
	await process_frame
	for i in 10:
		var passo := InputEventScreenDrag.new()
		passo.position = t * (da + Vector2(punti * u * (i + 1) / 10.0, 0.0))
		passo.relative = t.basis_xform(Vector2(punti * u / 10.0, 0.0))
		Input.parse_input_event(passo)
		Input.flush_buffered_events()
		await process_frame
	_dito(t * (da + Vector2(punti * u, 0.0)), false)
	await process_frame


func _aspetta(secondi: float) -> void:
	await create_timer(secondi).timeout


func _finche(che: Callable, secondi: float) -> bool:
	var scadenza := Time.get_ticks_msec() + int(secondi * 1000.0)
	while Time.get_ticks_msec() < scadenza and not bool(che.call()):
		await process_frame
	return bool(che.call())


func _conta(cosa: String, esito: bool, dettaglio := "") -> void:
	_prove += 1
	if not esito:
		_errori += 1
	print("  %s  %s%s" % ["ok" if esito else "NO", cosa, "" if esito or dettaglio == "" else "  (%s)" % dettaglio.left(400)])

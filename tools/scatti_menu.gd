extends SceneTree

## Attrezzo di lavorazione: **i menù alle misure del telefono** (tappa 20, passo C2), per metterli accanto ai disegni.
## Apre la Home vera e tocca i bottoni come li tocca chi gioca; ogni scatto si chiama come il suo disegno.
##
## Vuole la finestra, e si ferma se la scheda è la NVIDIA:
##   godot --path . --resolution 874x402 -s tools/scatti_menu.gd -- cartella=<dove> [mappa=paese] [cosa=home,mappa,...]
## `cosa`: home, home-gara, mappa, mappa-gara, personaggi, sfide, classifica, classifica-vuota, novita, impostazioni, audio,
## sfide-a-meta, sfide-fatte, personaggi-altri, persona, persona-scelta, fine-vinta, fine-nona, fine-squadre, fine-squadre-persa, grafica, lingua, informazioni, attrezzi, licenze, licenze-fondo, conferma, caricamento, benvenuto, avvio, e i passaggi fotogramma per fotogramma: moto-mappa, moto-modo, moto-impostazioni, moto-indietro.

var _o := {}
var _casa: VisieraHome
var _porta: Ingresso
## Con `tela=2622x1206` si disegna su una tela di quella misura, che una finestra non può avere: è il telefono vero, tre pixel
## per punto.
var _tela: SubViewport = null


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		_o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	if "NVIDIA" in RenderingServer.get_video_adapter_name().to_upper():
		printerr("scheda NVIDIA: non scatto")
		quit(2)
		return
	print("SCHEDA ", RenderingServer.get_video_adapter_name())
	DirAccess.make_dir_recursive_absolute(_o.get("cartella", "res://scatti"))
	# Le scelte del telefono non si toccano.
	Mappe.file = "user://mappa_scatti.cfg"
	Preferenze.usa("user://preferenze_scatti.cfg")
	Preferenze.ricomincia()
	Preferenze.segna_visto("benvenuto")
	_lavora()


func _lavora() -> void:
	if _o.has("tela"):
		_tela = SubViewport.new()
		_tela.size = Vector2i(int(_o["tela"].get_slice("x", 0)), int(_o["tela"].get_slice("x", 1)))
		# Come la finestra del gioco: la tela è alta 720 e si stira ai pixel veri.
		_tela.size_2d_override = Vector2i(roundi(720.0 * _tela.size.x / _tela.size.y), 720)
		_tela.size_2d_override_stretch = true
		_tela.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(_tela)
	for cosa: String in String(_o.get("cosa", "home,home-gara,mappa,mappa-gara,impostazioni,audio")).split(","):
		Modalita._scelta = Modalita.SCONTRO
		Mappe.scegli(_o.get("mappa", "paese"))
		await _apri()
		await call("_" + cosa.replace("-", "_"), cosa)
	quit()


func _apri() -> void:
	if is_instance_valid(current_scene):
		current_scene.queue_free()
		await process_frame
	_porta = load("res://scenes/ingresso.tscn").instantiate()
	if _tela == null:
		root.add_child(_porta)
		current_scene = _porta
	else:
		for vecchia in _tela.get_children():
			vecchia.free()
		_tela.add_child(_porta)
	await _riposa(0.5)
	_casa = _porta.home()


func _tocca(schermata: Node, nome: String) -> void:
	for b in schermata.get_children():
		if b is Button and String(b.get_meta("nome", "")) == nome:
			(b as Button).pressed.emit()


func _riposa(secondi: float) -> void:
	await create_timer(secondi).timeout


func _scatta(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var dove := "%s/%s%s.png" % [_o.get("cartella", "res://scatti"), nome, _o.get("coda", "")]
	(_tela if _tela != null else root).get_texture().get_image().save_png(dove)
	print("SCATTO ", dove)


func _moto(nome: String, quanti := 8) -> void:
	for i in quanti:
		await process_frame
		await process_frame
		await _scatta("%s-%02d" % [nome, i])


func _cambia(modo: int) -> void:
	_tocca(_casa, Modalita.parole()[modo])
	await _riposa(0.6)


func _la_mappa() -> VisieraMappa:
	_tocca(_casa, "Mappa")
	await _riposa(1.2)
	return _porta.get("_scelta")


func _le_impostazioni() -> VisieraImpostazioni:
	_tocca(_casa, "Impostazioni")
	await _riposa(0.6)
	return _porta.get("_impostazioni")


func _home(nome: String) -> void:
	await _scatta(nome)


func _home_gara(nome: String) -> void:
	await _cambia(Modalita.GARA)
	await _scatta(nome)


func _mappa(nome: String) -> void:
	await _la_mappa()
	await _scatta(nome)


func _mappa_gara(nome: String) -> void:
	await _cambia(Modalita.GARA)
	await _la_mappa()
	await _scatta(nome)


func _impostazioni(nome: String) -> void:
	var s := await _le_impostazioni()
	(s.get("_mira") as CursoreVisiera).valore = 0.65
	await _scatta(nome)


func _audio(nome: String) -> void:
	var s := await _le_impostazioni()
	_tocca(s, "Audio")
	for i in 3:
		((s.get("_volumi") as Array)[i] as CursoreVisiera).valore = [0.55, 0.80, 0.70][i]
	await _riposa(0.4)
	await _scatta(nome)


func _informazioni(nome: String) -> void:
	var s := await _le_impostazioni()
	_tocca(s, "Informazioni")
	await _riposa(0.4)
	await _scatta(nome)


func _sezione(quale: String, nome: String) -> void:
	_tocca(await _le_impostazioni(), quale)
	await _riposa(0.4)
	await _scatta(nome)


func _grafica(nome: String) -> void:
	await _sezione("Grafica", nome)


func _lingua(nome: String) -> void:
	await _sezione("Lingua", nome)


func _licenze(nome: String) -> void:
	var s := await _le_impostazioni()
	_tocca(s, "Informazioni")
	_tocca(s, "Leggi")
	await _riposa(0.5)
	await _scatta(nome)


func _licenze_fondo(nome: String) -> void:
	await _licenze(nome + "-cima")
	var l := (_porta.get("_impostazioni") as VisieraImpostazioni).licenze()
	l.set("_dove", 1.0e6)
	l.call("_metti")
	await _scatta(nome)


func _conferma(nome: String) -> void:
	var s := await _le_impostazioni()
	_tocca(s, "Informazioni")
	_tocca(s, "Cancella")
	await _riposa(0.5)
	await _scatta(nome)


func _menu(quale: String, nome: String) -> void:
	_tocca(_casa, quale)
	await _riposa(0.6)
	await _scatta(nome)


func _personaggi(nome: String) -> void:
	await _menu("Personaggi", nome)


func _personaggi_altri(nome: String) -> void:
	_tocca(_casa, "Personaggi")
	await _riposa(0.6)
	_tocca(_porta.menu("Personaggi"), "Gli altri sei")
	await _riposa(0.2)
	await _scatta(nome)


## Un personaggio a figura intera, uno scatto per ognuno: di tre quarti, e l'ultimo girato di spalle. `persona`, `persona-scelta`, `personaggi-scelto`.
func _persona(nome: String) -> void:
	for chi: Array in VisieraPersonaggi.SCHIERA + VisieraPersonaggi.ALTRI.slice(0, 4):
		await _apri()
		await _vai_a(chi[1])
		await _scatta("%s-%s" % [nome, chi[0]])
	_porta.persona().get("_giostra").rotation.y += PI
	await _riposa(0.3)
	await _scatta(nome + "-spalle")


func _vai_a(chi: String) -> void:
	_tocca(_casa, "Personaggi")
	await _riposa(0.6)
	if VisieraPersonaggi.ALTRI.any(func(c: Array) -> bool: return c[1] == chi):
		_tocca(_porta.menu("Personaggi"), "Gli altri sei")
		await _riposa(0.1)
	_tocca(_porta.menu("Personaggi"), chi)
	await _riposa(0.9)


func _persona_scelta(nome: String) -> void:
	await _vai_a("Toro")
	_tocca(_porta.persona(), "SCEGLI")
	await _riposa(0.3)
	await _scatta(nome)
	_tocca(_porta.persona(), "Indietro")
	await _riposa(0.6)
	await _scatta("personaggi-scelto")
	Preferenze.scegli_personaggio("TU")


## La schermata finale coi numeri di una partita vera: vinta, nona su dieci salendo di livello, e A SQUADRE.
func _la_fine(nome: String, modo: int, posto: int, quanti: int, numeri: Dictionary, da: int) -> void:
	Preferenze.ricomincia()
	Preferenze._dati().set_value(Preferenze.PROFILO, "esperienza", da)
	numeri["vinta"] = posto == 1
	# Tre sfide superate a chi vince, una superata e una andata avanti a chi arriva nono.
	numeri["giorno"] = "2027-01-22"
	numeri["sfide"] = Sfide.new().numeri(numeri["colpi"], 100, numeri["eliminazioni"], posto == 1, posto <= 3)
	numeri["sfide"]["diversi"] = int(posto == 1)
	var prima := Preferenze.segna_la_partita(modo, numeri)
	var nomi := (Arena.NOMI + Arena.NOMI_IN_PIU).map(Esito.nome)
	nomi.insert(posto - 1, "Tu")
	var righe := []
	for i in quanti:
		righe.append({"posizione": i + 1, "nome": nomi[i], "tu": i == posto - 1, "valore": str(900 - 80 * i), "gol": 0,
				"eliminazioni": 9 - i, "colpi": 40 - 3 * i, "tiri": 120 - 7 * i})
	var dati := {"titolo": Esito.titolo(posto), "posto": posto, "vinta": posto == 1, "profilo": prima["profilo"], "sfide": prima["sfide"], "misura": "Punti", "coi_gol": false,
			"motivo": "Tempo scaduto: hai più punti di tutti." if posto == 1 else "Tempo scaduto: Brace ha più punti di tutti.", "righe": righe,
			"su_di_te": Esito.su_di_te(modo, numeri, prima), "mappa": "castellone" if quanti > 6 else "paese"}
	if modo == Modalita.SQUADRE:
		var fila := func(chi: Array) -> Array: return chi.map(func(n: String) -> Dictionary: return {"nome": n, "tu": n == "Tu", "eliminati": 7, "uscite": 5})
		var punti: Array[int] = [40, 36]
		if posto > 1:
			punti = [31, 40]
		dati.merge({"titolo": Esito.titolo_a_squadre(0 if posto == 1 else 1), "vince": 0 if posto == 1 else 1, "motivo": Esito.motivo_a_squadre(punti, false),
				"squadre": [{"nome": Squadre.NOMI[0], "punti": punti[0], "righe": fila.call(["Tu", "Quarzo", "Nebbia", "Corvo", "Gelo", "Onda"])},
				{"nome": Squadre.NOMI[1], "punti": punti[1], "righe": fila.call(["Brace", "Lampo", "Toro", "Duna", "Mosto", "Rame"])}]}, true)
	var f := VisieraFine.new()
	_casa.get_parent().add_child(f)
	_casa.chiudi()
	f.racconta(dati)
	await _riposa(2.2)
	await _scatta(nome)


func _fine_vinta(nome: String) -> void:
	await _la_fine(nome, Modalita.SCONTRO, 1, 6, {"punti": 900, "colpi": 40, "eliminazioni": 9}, 380)


func _fine_nona(nome: String) -> void:
	await _la_fine(nome, Modalita.SCONTRO, 9, 10, {"punti": 260, "colpi": 16, "eliminazioni": 1}, 600)


func _fine_squadre(nome: String) -> void:
	await _la_fine(nome, Modalita.SQUADRE, 1, 6, {"colpi": 28, "eliminazioni": 7}, 5300)


func _fine_squadre_persa(nome: String) -> void:
	await _la_fine(nome, Modalita.SQUADRE, 2, 6, {"colpi": 28, "eliminazioni": 7}, 5300)


func _sfide(nome: String) -> void:
	await _menu("Sfide", nome)


## Una a metà, una da cominciare e una superata; e quelle coi testi più lunghi, tutte superate.
func _sfide_a_meta(nome: String) -> void:
	Sfide.data_finta = "2027-01-22"
	Sfide.segna(Sfide.data_finta, {"colpi": 7, "diversi": 1})
	await _menu("Sfide", nome)
	Sfide.data_finta = ""


func _sfide_fatte(nome: String) -> void:
	Sfide.data_finta = "2027-02-06"
	Sfide.segna(Sfide.data_finta, {"colpi": 12, "pulito": 1, "preciso": 1})
	await _menu("Sfide", nome)
	Sfide.data_finta = ""


func _novita(nome: String) -> void:
	await _menu("Novità", nome)


func _classifica_vuota(nome: String) -> void:
	Preferenze.ricomincia()
	Preferenze.segna_visto("benvenuto")
	await _menu("Classifica", nome)


## Coi numeri del disegno.
func _classifica(nome: String) -> void:
	for i in 12:
		Preferenze.segna_la_partita(Modalita.SCONTRO, {"punti": 525, "colpi": 18, "eliminazioni": 6, "vinta": i < 4})
	Preferenze.segna_la_partita(Modalita.GARA, {"tempo": 42.3, "colpi": 9, "eliminazioni": 2})
	Preferenze.segna_la_partita(Modalita.PALLA, {"punti": 150, "gol": 3, "colpi": 11, "eliminazioni": 3})
	await _menu("Classifica", nome)


func _benvenuto(nome: String) -> void:
	Preferenze.ricomincia()
	await _apri()
	await _scatta(nome)
	Preferenze.segna_visto("benvenuto")


func _gira(nome: String) -> void:
	await _riposa(0.3)
	await _scatta(nome)


## L'immagine che il motore mostra mentre si accende (`boot_splash`): il muro, il casco con la visiera spenta e il nome.
func _avvio(nome: String) -> void:
	var s := VisieraAvvio.new()
	_porta.add_child(s)
	s.della_mappa(_o.get("mappa", "palestra"))
	s.apri()
	await _riposa(0.3)
	await _scatta(nome)


func _moto_personaggi(nome: String) -> void:
	_tocca(_casa, "Personaggi")
	await _moto(nome)


func _moto_dai_personaggi(nome: String) -> void:
	_tocca(_casa, "Personaggi")
	await _riposa(0.6)
	_tocca(_porta.menu("Personaggi"), "Indietro")
	await _moto(nome)


class VisieraAvvio extends SchermataVisiera:
	func _disegna(p: Penna) -> void:
		casco.materiale().set_shader_parameter("scoperto", 0.0)
		SegniVisiera.marchio(p, 440, 218, 49.5)


func _attrezzi(nome: String) -> void:
	var s := await _le_impostazioni()
	_tocca(s, "Informazioni")
	for i in VisieraImpostazioni.TOCCHI_PER_APRIRE:
		_tocca(s, "Versione")
	await _riposa(0.4)
	await _scatta(nome)


func _caricamento(nome: String) -> void:
	_tocca(_casa, "GIOCA")
	await _riposa(0.4)
	(_porta.get("_caricamento") as VisieraCaricamento).avanti(0.64)
	await _scatta(nome)


func _moto_modo(nome: String) -> void:
	_tocca(_casa, "Gara")
	await _moto(nome)


func _moto_mappa(nome: String) -> void:
	var s := await _la_mappa()
	_tocca(s, "L’arena")
	await _moto(nome, 11)


func _moto_impostazioni(nome: String) -> void:
	_tocca(_casa, "Impostazioni")
	await _moto(nome)


func _moto_indietro(nome: String) -> void:
	var s := await _le_impostazioni()
	_tocca(s, "Indietro")
	await _moto(nome)

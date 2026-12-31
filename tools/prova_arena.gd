extends SceneTree

## Collaudo dell'arena intera (tappa 5).
##
## Metà di questi controlli non guardano il codice: guardano **la pianta**, che è
## un file di testo (`arene/palestra.json`) e si può correggere senza che nessuno
## se ne accorga. Un'arena sbagliata sulla carta si costruisce benissimo.
##
## Uso:  godot --path . -s tools/prova_arena.gd [-- mappa=paese]
##
## Senza argomento prova la mappa di oggi. Le prove che parlano della **palestra** — la sua
## misura, le quattro ali, le gradinate col pubblico, le tribune — si fanno solo su di lei
## (`_di_oggi`); tutte le altre valgono per ogni mappa.

## Quanto può mancare all'arrivo perché un percorso valga «ci si arriva». Il motore
## di navigazione, quando la meta è irraggiungibile, **non risponde vuoto**: dà la
## strada fino al punto più vicino che ha trovato. Senza questo controllo la prova
## direbbe sempre di sì (LEARNED.md § 19).
const ARRIVO := 2.5

## Quanto si aspetta un avversario che deve attraversare l'arena. La diagonale è 113
## metri (80 × 80 dal 06/10/2026) e si percorre in 14,8 secondi in linea retta: a
## piedi, fra rampe e giri, il doppio abbondante. Si aspetta **un esito**, non un
## numero di fotogrammi (LEARNED.md § 17), e il tetto serve solo a non restare appesi.
const PAZIENZA_MS := 40000

var _errori := 0
var _prove := 0
var _arena: Node
var _di_oggi := true


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	Arena.mappa = Mappe.da_riga()
	if Arena.mappa == "":
		quit(1)
		return
	_di_oggi = Arena.mappa == Mappe.DI_SERIE
	var pianta: Dictionary = Arena.carica_pianta(Mappe.pianta(Arena.mappa))
	_la_pianta_ha_senso(pianta)

	_arena = load("res://scenes/arena.tscn").instantiate()
	root.add_child(_arena)
	await process_frame
	await process_frame
	_la_scena_dice_la_stessa_cosa(pianta)
	_il_disegno_paga_il_rimbalzo(pianta)
	if _di_oggi:
		_la_tribuna_ha_il_pubblico(pianta)
	await _chi_gioca_si_vede()
	await _la_rete_di_cammino(pianta)
	await _lavversario_ti_raggiunge(pianta)
	await _la_partita()
	await _la_partita_a_sei()
	await _la_rinascita_sicura()
	await _il_cronometro_chiude()
	await _la_caccia()
	await _la_sonda_parla()
	await _il_colpo_si_sente()
	await _i_bersagli_bonus(pianta)
	await _gli_annunci_di_classifica()

	_chiudi()


# ------------------------------------------------------------------ la pianta

func _la_pianta_ha_senso(pianta: Dictionary) -> void:
	var mis: Dictionary = pianta["misura"]
	var diagonale := Vector2(float(mis["larghezza"]), float(mis["profondita"])).length()
	if _di_oggi:
		# La misura di Amateur del 1999 (tappa 11, blocco E): la decisione 12 l'aveva
		# stretta a 93 metri, dal telefono «arena piccola».
		_conta("la diagonale sta fra 108 e 118 metri (Amateur, 80 × 80)",
				diagonale > 108.0 and diagonale < 118.0, "%.1f m" % diagonale)
		_conta("la traversata dura fra 14 e 15,5 secondi a 7,62 m/s",
				diagonale / 7.62 > 14.0 and diagonale / 7.62 < 15.5, "%.1f s" % (diagonale / 7.62))
	_conta("ci sono almeno sei partenze", pianta["partenze"].size() >= 6,
			"%d" % pianta["partenze"].size())
	_sponde_dappertutto(pianta)
	_nessuno_nasce_addosso_a_un_bersaglio(pianta)
	_le_quote_hanno_un_nome(pianta)


## Le sponde stanno dappertutto: è la decisione del committente del 26/08/2026 —
## ci si spara addosso ovunque, e il rimbalzo è un'opzione che paga, mai un
## obbligo. Se una zona resta senza, quella zona è un corridoio con un neon.
func _sponde_dappertutto(pianta: Dictionary) -> void:
	if not _di_oggi:
		var senza := PackedStringArray()
		for p: Dictionary in pianta["posti"]:
			var sue := (pianta["sponde"] as Array).filter(func(s: Dictionary) -> bool:
					return Posti.posto_di(pianta, _dove(s["centro"], s["quota"])) == p["nome"])
			if sue.size() < 2:
				senza.append("%s ne ha %d" % [p["nome"], sue.size()])
		_conta("ci sono sponde in tutti i posti, almeno due", senza.is_empty(), ", ".join(senza))
		return
	var conti := {"nord": 0, "sud": 0, "est": 0, "ovest": 0, "cuore": 0}
	for s in pianta["sponde"]:
		var x := float(s["centro"][0])
		var z := float(s["centro"][1])
		if absf(x) <= 15.75 and absf(z) <= 15.75:
			conti["cuore"] += 1
		elif absf(z) > absf(x):
			conti["nord" if z < 0.0 else "sud"] += 1
		else:
			conti["est" if x > 0.0 else "ovest"] += 1
	var magra := ""
	for dove in conti:
		if int(conti[dove]) < 3:
			magra = "%s ne ha %d" % [dove, conti[dove]]
	_conta("ci sono sponde in tutte e quattro le ali e nel cuore", magra == "", magra)


## **Chi compare vede il suo personaggio** (tappa 18, passo 7): in tutte le partenze e in tutti i posti
## di rinascita, fermo dove lo mette il gioco. Lo STADIO della PIANA cominciava con la gradinata alle
## spalle, e chi apriva la mappa vedeva solo il campo. La domanda è quella di `tools/misura_braccio.gd`,
## che la fa per due secondi e anche nella GARA e nella PALLA.
func _chi_gioca_si_vede() -> void:
	const InVista := preload("res://tools/personaggio_in_vista.gd")
	var arena := _arena as Arena
	for i in 3:
		await physics_frame
	var posti := InVista.posti(arena, Modalita.SCONTRO)
	var no := PackedStringArray()
	for posto in posti:
		var esito: Dictionary = await InVista.fermo_li(arena, posto, 12)
		if int(esito["persi"]) > 0:
			no.append("%s: %s" % [posto["nome"], esito["motivo"]])
	_conta("in tutte le %d partenze e rinascite chi gioca vede il suo personaggio" % posti.size(),
			posti.size() >= 30 and no.is_empty(), ", ".join(no))
	# La premessa: nei posti ci si sta davvero, e la domanda sa dire di no.
	var tu := arena.giocatore()
	(tu.get("_corpo_visibile") as Node3D).visible = false
	_conta("controprova: col corpo spento la domanda dice di no", InVista.perche_no(tu) == "spento")
	(tu.get("_corpo_visibile") as Node3D).visible = true
	arena.call("_mettiti_alla_partenza", 0)


## Nascere addosso a un bersaglio vuol dire venticinque punti gratis a
## ripetizione. Trovato da Fable **sulla pianta**, il 26/08/2026, prima che
## l'arena esistesse: la partenza della tribuna stava a tre metri dal suo
## bersaglio. La distanza si misura nello spazio e non in pianta, o un bersaglio
## sette metri sotto un pavimento risulta addosso a chi ci cammina sopra.
func _nessuno_nasce_addosso_a_un_bersaglio(pianta: Dictionary) -> void:
	var vicino := ""
	for p in pianta["partenze"]:
		for b in pianta["bersagli"]:
			var d := _dove(p["dove"], p["quota"]).distance_to(_dove(b["dove"], b["quota"]))
			if d < 6.0:
				vicino = "%s è a %.1f m da «%s»" % [p["nome"], d, b["nome"]]
	_conta("nessuno nasce a meno di sei metri da un bersaglio", vicino == "", vicino)


## Quattro quote, e ognuna con un nome: è il modo in cui ci si orienta in
## un'arena grande senza mappa (catino, campo, terrazze, ballatoio).
func _le_quote_hanno_un_nome(pianta: Dictionary) -> void:
	var quote := {}
	for zona in pianta["zone"]:
		quote[float(zona["quota"])] = true
	_conta("l'arena ha almeno tre quote diverse", quote.size() >= 3,
			"%d quote" % quote.size())
	var dislivello := float(pianta["misura"]["quote"][-1]) - float(pianta["misura"]["quote"][0])
	if _di_oggi:
		_conta("il dislivello sta fra 6 e 12 metri", dislivello >= 6.0 and dislivello <= 12.0,
				"%.1f m" % dislivello)


func _dove(p: Array, quota: Variant) -> Vector3:
	return Vector3(float(p[0]), float(quota), float(p[1]))


# ------------------------------------------------------------------ la scena

func _la_scena_dice_la_stessa_cosa(pianta: Dictionary) -> void:
	var muri := get_nodes_in_group(Muratura.GRUPPO_MURI)
	var sponde := get_nodes_in_group(Muratura.GRUPPO_SPONDE)
	_conta("la scena costruisce tutte le sponde della pianta, e solo quelle",
			sponde.size() == pianta["sponde"].size(),
			"%d costruite su %d" % [sponde.size(), pianta["sponde"].size()])
	_conta("costruisce piani, rampe e muri",
			muri.size() >= pianta["muri"].size() + pianta["zone"].size() + pianta["rampe"].size(),
			"%d corpi solidi" % muri.size())
	_conta("nessuna superficie è muro e sponda insieme",
			_nessuna_in_comune(muri, sponde), "qualcuna sta in tutti e due i gruppi")

	for sponda in sponde:
		if (sponda as CollisionObject3D).collision_layer != Strati.MONDO:
			_conta("le sponde stanno sullo strato che riflette", false, "una sta sull'altro")
			return
	_conta("le sponde stanno sullo strato che riflette", true)

	var giocatore: Giocatore = _arena.call("giocatore")
	_conta("il giocatore parte dentro l'arena",
			absf(giocatore.global_position.x) < float(pianta["misura"]["larghezza"]) * 0.5
			and absf(giocatore.global_position.z) < float(pianta["misura"]["profondita"]) * 0.5,
			str(giocatore.global_position))
	_conta("si comincia con la regola nuova", bool(_arena.call("solo_sponde")),
			"si comincia da «rimbalza tutto»")


# ------------------------------------------------------------------ il cammino

## La rete di cammino non è codice e non è la pianta: è una **terza cosa**, cotta
## da un attrezzo e salvata nel repository. Per questo ha il difetto delle cose
## cotte — invecchia da sola. Il giorno che si sposta un muro nel `.json` e nessuno
## ricuoce, il bot cammina dentro il muro e non se ne accorge nessuno: è il motivo
## per cui accanto alla rete c'è l'impronta della pianta da cui è nata.
func _la_rete_di_cammino(pianta: Dictionary) -> void:
	var rete := Mappe.rete(Arena.mappa)
	var impronta := Mappe.impronta(Arena.mappa)
	_conta("la rete di cammino esiste", ResourceLoader.exists(rete), rete)

	var scheda := {}
	if FileAccess.file_exists(impronta):
		var letto: Variant = JSON.parse_string(FileAccess.get_file_as_string(impronta))
		if letto is Dictionary:
			scheda = letto as Dictionary
	_conta("la rete è cotta dalla pianta di oggi",
			String(scheda.get("impronta", "")) == FileAccess.get_sha256(Mappe.pianta(Arena.mappa)),
			"la pianta è cambiata dopo la cottura: rilancia tools/cuoci_percorsi.gd")

	var mappa: RID = _arena.get_world_3d().navigation_map
	await physics_frame
	NavigationServer3D.map_force_update(mappa)
	_conta("l'arena carica la rete davvero",
			not NavigationServer3D.map_get_regions(mappa).is_empty(),
			"nessuna regione di navigazione nella scena")

	# Da ogni partenza si arriva a tutte le altre. Se una coppia non si parla,
	# quella è la partenza da cui il bot non ti raggiungerà mai — e in partita si
	# vedrebbe come un avversario che non arriva, non come un errore.
	var rotte_rotte: Array[String] = []
	var partenze: Array = pianta["partenze"]
	for i in partenze.size():
		for j in partenze.size():
			if i == j:
				continue
			var da := _dove(partenze[i]["dove"], float(partenze[i]["quota"]) + 0.4)
			var a := _dove(partenze[j]["dove"], float(partenze[j]["quota"]) + 0.4)
			if not _ci_si_arriva(mappa, da, a):
				rotte_rotte.append("«%s» → «%s»" % [partenze[i]["nome"], partenze[j]["nome"]])
	_conta("da ogni partenza si arriva a tutte le altre", rotte_rotte.is_empty(),
			"%d rotte rotte: %s" % [rotte_rotte.size(), ", ".join(rotte_rotte)])

	# Le zone che hanno un nome sono i posti di cui si dice «sono nell'ocra»: se una
	# non si raggiunge a piedi, è una stanza che esiste solo per il giocatore.
	# **Si elencano tutte**, non la prima: aggiustarne una alla volta vuol dire
	# rifare il giro una volta per ognuna.
	var isolate: Array[String] = []
	var casa := _dove(partenze[0]["dove"], float(partenze[0]["quota"]) + 0.4)
	for zona in pianta["zone"]:
		if not zona.has("etichetta"):
			continue
		if not _ci_si_arriva(mappa, casa, _dove(zona["etichetta"], float(zona["quota"]) + 0.4)):
			isolate.append(String(zona["nome"]))
	# Una mappa a posti ha i suoi punti di ricomparsa in ognuno: valgono loro.
	for r: Dictionary in pianta.get("ricomparse", []):
		if not _ci_si_arriva(mappa, casa, _dove(r["dove"], float(r["quota"]) + 0.4)):
			isolate.append(String(r["nome"]))
	_conta("tutte le zone con un nome si raggiungono a piedi", isolate.is_empty(),
			", ".join(isolate))

	# La controprova, che è quella che rende vere le due prove qui sopra: un punto
	# fuori dall'arena **non** deve risultare raggiungibile. Se lo risultasse,
	# vorrebbe dire che questa misura dice sempre di sì (LEARNED.md § 19).
	_conta("fuori dall'arena non ci si arriva",
			not _ci_si_arriva(mappa, casa, Vector3(0, 0.4, 58.0)),
			"la prova del percorso passa anche dove non c'è pavimento")


# ------------------------------------------------------------------ il disegno

## **Da ogni partenza esiste un colpo a uno o due muri che arriva dove non vedi.**
##
## È l'unico controllo che misura il **disegno** invece del codice, ed è la
## promessa della tappa: se da una partenza non esiste nessun tiro di sponda che
## porti il dardo in un punto fuori vista, quella zona non è un campo da gioco per
## questo gioco — è un corridoio con un neon addosso, e il rimbalzo lì non serve a
## niente.
##
## Si cerca come cerca un giocatore: ventaglio di direzioni attorno a sé, qualche
## alzo, e il **risolutore vero** — la stessa funzione che gli disegna la linea di
## mira. Non una geometria scritta apposta per la prova.
func _il_disegno_paga_il_rimbalzo(pianta: Dictionary) -> void:
	var spazio: PhysicsDirectSpaceState3D = _arena.get_world_3d().direct_space_state
	var giocatore: Giocatore = _arena.call("giocatore")
	var esclusi: Array[RID] = [giocatore.get_rid()]
	var senza: Array[String] = []
	for p in pianta["partenze"]:
		var occhi := _dove(p["dove"], float(p["quota"]) + Giocatore.ALTEZZA_OCCHI)
		if _colpo_di_sponda_al_coperto(spazio, occhi, esclusi) == Vector3.ZERO:
			senza.append(String(p["nome"]))
	_conta("da ogni partenza esiste il colpo di sponda verso un punto non in vista",
			senza.is_empty(), ", ".join(senza))

	# **La controprova** (LEARNED.md § 19), e va fatta o questa misura non vale
	# niente: si spengono le sponde — le stesse superfici, sullo strato che assorbe
	# invece di riflettere — e da quella stessa partenza il colpo non deve più
	# esistere. Se esistesse lo stesso, a trovarlo non erano le sponde ma un
	# artefatto del conto.
	var sponde := get_nodes_in_group(Muratura.GRUPPO_SPONDE)
	for sponda in sponde:
		(sponda as CollisionObject3D).collision_layer = Strati.OSTACOLO
	var casa := _dove(pianta["partenze"][0]["dove"],
			float(pianta["partenze"][0]["quota"]) + Giocatore.ALTEZZA_OCCHI)
	var senza_sponde := _colpo_di_sponda_al_coperto(spazio, casa, esclusi)
	for sponda in sponde:
		(sponda as CollisionObject3D).collision_layer = Strati.MONDO
	_conta("e spente le sponde non esiste più", senza_sponde == Vector3.ZERO,
			"lo trova lo stesso: non erano le sponde a farlo")


## Cerca un colpo che, dopo uno o due muri, finisca in un punto che da lì non si
## vede. Restituisce il punto trovato, o zero se non esiste.
func _colpo_di_sponda_al_coperto(spazio: PhysicsDirectSpaceState3D, occhi: Vector3,
		esclusi: Array[RID], lontananza := 8.0) -> Vector3:
	for giro in 144:
		for alzo in [-16.0, -10.0, -5.0, 0.0, 6.0, 14.0]:
			var verso := Vector3.FORWARD.rotated(Vector3.RIGHT, deg_to_rad(alzo)) \
					.rotated(Vector3.UP, deg_to_rad(giro * 2.5))
			var tratti := Balistica.traiettoria(spazio, occhi, verso,
					Balistica.PORTATA_MIRA, 2, esclusi)
			# Meno di due tratti vuol dire nessun rimbalzo: quello è un tiro
			# diretto, e i tiri diretti li sa fare anche un corridoio.
			if tratti.size() < 2:
				continue
			var ultimo: Balistica.Tratto = tratti[-1]
			# Il dardo deve finire **su qualcosa**: un tratto che si perde nel
			# vuoto arriva a centoquaranta metri, cioè fuori dall'arena.
			if ultimo.corpo == null:
				continue
			# Staccato dalla parete, o il raggio di controllo ricolpisce lei.
			var arrivo: Vector3 = ultimo.a + (ultimo.da - ultimo.a).normalized() * 0.4
			if occhi.distance_to(arrivo) < lontananza:
				continue
			var domanda := PhysicsRayQueryParameters3D.create(occhi, arrivo,
					Strati.TIRO, esclusi)
			if not spazio.intersect_ray(domanda).is_empty():
				return arrivo
	return Vector3.ZERO


## Ci si arriva a piedi? Non basta che il motore risponda: la risposta va guardata
## in fondo, perché una strada verso un posto irraggiungibile finisce dove capita.
func _ci_si_arriva(mappa: RID, da: Vector3, a: Vector3, tolleranza := ARRIVO) -> bool:
	var strada := NavigationServer3D.map_get_path(mappa, da, a, true)
	if strada.is_empty():
		return false
	return strada[-1].distance_to(a) <= tolleranza


## La prova che il piano chiede per davvero: **l'avversario ti raggiunge da
## qualunque angolo**. Le altre guardano la rete; questa guarda un corpo che
## cammina, con la fisica accesa e i secondi veri.
##
## La sfida resta spenta apposta: acceso il duello, un colpo preso teletrasporta
## chi lo prende, e la misura finirebbe per misurare la ricomparsa.
func _lavversario_ti_raggiunge(pianta: Dictionary) -> void:
	var giocatore: Giocatore = _arena.call("giocatore")
	var partenze: Array = pianta["partenze"]
	# Tre traversate, scelte sulla palestra per essere le più scomode: la diagonale
	# intera, il ballatoio (sette metri più in alto, e ci si sale solo dalle terrazze) e
	# il fondo del corridoio del mattone. Sulle altre mappe sono tre coppie di posti.
	for coppia in [[0, 3], [4, 5], [2, 0]]:
		var casa: int = coppia[0]
		var lontano: int = coppia[1]
		giocatore.global_position = _dove(partenze[casa]["dove"],
				float(partenze[casa]["quota"]) + 0.4)
		giocatore.velocity = Vector3.ZERO
		var bot := Avversario.crea(_arena, _dove(partenze[lontano]["dove"],
				float(partenze[lontano]["quota"]) + 0.4), 1)
		bot.bersaglio = giocatore

		var partito := Time.get_ticks_msec()
		var arrivato := false
		var lontananza := bot.global_position.distance_to(giocatore.global_position)
		while Time.get_ticks_msec() - partito < PAZIENZA_MS:
			await physics_frame
			if bot.global_position.distance_to(giocatore.global_position) <= Avversario.DISTANZA_MASSIMA:
				arrivato = true
				break
		var quanto := (Time.get_ticks_msec() - partito) / 1000.0
		_conta("da «%s» ti raggiunge a «%s»" % [partenze[lontano]["nome"], partenze[casa]["nome"]],
				arrivato, "partito da %.0f m, dopo %.0f s è ancora a %.0f m" % [lontananza,
				quanto, bot.global_position.distance_to(giocatore.global_position)])
		if arrivato:
			print("       (%.0f m in %.1f s)" % [lontananza, quanto])
		bot.bersaglio = null
		bot.queue_free()
		await process_frame


## **Il pubblico** (tappa 6). Le figure nascono dai muri che si chiamano
## «gradinata»: se un giorno quel nome cambia nella pianta, la tribuna si svuota
## in silenzio e nessun errore lo dice.
func _la_tribuna_ha_il_pubblico(pianta: Dictionary) -> void:
	var gradinate := 0
	var posti := 0.0
	for muro in pianta["muri"]:
		if not String(muro.get("nome", "")).contains("gradinata"):
			continue
		gradinate += 1
		posti += float(muro["misura"][1]) / 0.7 * 4.0
	_conta("la pianta ha le gradinate", gradinate >= 2, "%d gradinate" % gradinate)

	var quante := int(_arena.call("quanto_pubblico"))
	# Un posto su otto resta vuoto apposta, quindi il conto non torna al pezzo: si
	# controlla che la tribuna sia **piena a metà almeno**, non che sia esatta.
	_conta("il pubblico riempie le gradinate", quante > int(posti * 0.5),
			"%d figure per %d posti" % [quante, int(posti)])


# ------------------------------------------------------------------ la partita

## Il duello a 500 dentro l'arena: chi entra, dove nasce, e cosa succede a chi
## viene colpito.
func _la_partita() -> void:
	var giocatore: Giocatore = _arena.call("giocatore")
	_arena.call("avvia_sfida")
	await _entrano_tutti(1)
	var bot: Avversario = _arena.call("avversario")
	_conta("la sfida fa entrare l'avversario", bot != null)
	if bot == null:
		return

	# **Il fischio d'inizio** (blocco C): prima del via nessuno ha un bersaglio e
	# nessun colpo fa punti. È la cosa che fa cominciare la partita per tutti nello
	# stesso istante, e senza questa prova si potrebbe fare punti sul tre.
	_conta("prima del via l'avversario non attacca nessuno", bot.bersaglio == null,
			"ha gia' un bersaglio")
	giocatore.incassa(0, bot)
	await process_frame
	var anticipo: Array = _arena.call("punteggi")
	_conta("prima del via un colpo non fa punti", int(anticipo[1]) == 0,
			"gli hanno gia' dato %d punti" % int(anticipo[1]))
	await _il_via()
	_conta("dopo il via tutti hanno qualcuno da attaccare",
			bot.bersaglio != null, "l'avversario non attacca nessuno")

	_conta("chi comincia non nasce in faccia all'altro",
			not _si_vedono(giocatore, bot),
			"le due partenze si guardano: %.0f m" %
			giocatore.global_position.distance_to(bot.global_position))

	# Da qui in avanti il campo si ferma. In una partita a sei un colpo può
	# arrivare da chiunque, e queste prove devono poter dire **da chi**: senza
	# fermarli, la ricomparsa qui sotto potrebbe misurare il colpo di un altro
	# (LEARNED.md § 19).
	for altro in _arena.call("avversari"):
		(altro as Avversario).bersaglio = null

	# La ricomparsa: chi viene centrato ricompare da un'altra parte, e mai in vista
	# di chi l'ha appena preso. È la regola del 1999 (§ 2 della ricerca), ed è il
	# motivo per cui in un'arena da sessantasei metri le partenze sono sei.
	# L'immunità dura otto decimi di secondo dopo un colpo incassato, e nella
	# misura di prima il bot gli ha sparato addosso: senza aspettare che scada,
	# questo colpo non vale, la ricomparsa non parte e la prova fallisce **per il
	# motivo sbagliato** (LEARNED.md § 16).
	# E dal 29/12/2026 al VIA chi gioca è protetto per due secondi e mezzo (`Arena.PROTEZIONE_TUA`).
	var attesa := Time.get_ticks_msec()
	while giocatore.immune() and Time.get_ticks_msec() - attesa < 5000:
		await physics_frame
	# Nello scontro si esce al quinto colpo: gli altri quattro li prova
	# `prova_duello`, qui si parte dall'ultimo.
	_ultimo_colpo(giocatore)
	var prima := giocatore.global_position
	_conta("il colpo di prova conta davvero", giocatore.incassa(0, bot),
			"il giocatore era ancora immune")
	await _rientrato()
	var spostato := giocatore.global_position.distance_to(prima)
	_conta("chi viene colpito ricompare da un'altra parte", spostato > 8.0,
			"si è spostato di %.1f m" % spostato)
	_conta("e non ricompare in faccia a chi l'ha preso", not _si_vedono(giocatore, bot))

	# Un colpo a cinque muri vale 20, come uno a un muro (DECISIONI.md § 20), e non
	# chiude la partita. Gli si ridà un bersaglio: su un avversario già fermo la prova
	# qui sotto passerebbe senza dimostrare niente.
	bot.punta_a(giocatore)
	# Rientrando ci si può cadere sopra i PUNTI DOPPI: qui si guarda quanto vale il colpo da solo.
	((_arena.get_node("potenziamenti") as Potenziamenti).get("_effetti") as Dictionary).erase(giocatore.get_instance_id())
	# Mentre chi gioca era fuori gli altri si sono sparati: se uno ha appena preso proprio lui, ha ancora la sua pace e questo colpo non vale. Succedeva
	# una volta su cento (29/12/2026, 125 giri con la spia), di più col PC carico. Si aspetta che finisca, come per chi gioca qui sopra.
	attesa = Time.get_ticks_msec()
	while bot.immune() and Time.get_ticks_msec() - attesa < 8000:
		await physics_frame
	var preso := bot.incassa(5, giocatore)
	await process_frame
	await process_frame
	var punti: Array = _arena.call("punteggi")
	_conta("un colpo a cinque muri vale 20 punti", int(punti[0]) == 20, "%s, preso: %s" % [punti, preso])
	_conta("ma non finisce la partita: si gioca a tempo (decisione 19)",
			bot.bersaglio != null, "l'avversario ha gia' smesso")

	_arena.call("chiudi_sfida")
	await process_frame
	_conta("chiusa la sfida, l'arena torna quella di prima",
			not bool(_arena.call("in_sfida")) and _arena.call("avversario") == null)


## **La partita a sei** (tappa 6): che ci siano tutti, che ognuno abbia qualcuno
## da attaccare, e soprattutto che i punti finiscano a chi ha sparato.
##
## L'ultimo è il controllo che tiene in piedi la modalità: se un colpo fra due
## avversari finisse nel punteggio del giocatore, la classifica salirebbe da sola
## e nessuno se ne accorgerebbe guardando lo schermo.
func _la_partita_a_sei() -> void:
	var giocatore: Giocatore = _arena.call("giocatore")
	_arena.call("avvia_sfida")
	# Cinque, e nel castello grande nove: lo dice la mappa.
	var quanti := Arena.nomi_per(Arena.mappa).size()
	await _entrano_tutti(quanti)

	await _il_via()

	var bot: Array = _arena.call("avversari")
	_conta("entrano tutti gli avversari della mappa", bot.size() == quanti, "ne sono entrati %d" % bot.size())
	if bot.size() < 2:
		_arena.call("chiudi_sfida")
		return

	# Uno per partenza: nessuno nasce addosso a un altro, che con sei corpi e sei
	# partenze è una cosa che va verificata, non data per fatta.
	var corpi: Array[Node3D] = [giocatore]
	for uno in bot:
		corpi.append(uno as Node3D)
	var troppo_vicini := ""
	for i in corpi.size():
		for j in range(i + 1, corpi.size()):
			var quanto := corpi[i].global_position.distance_to(corpi[j].global_position)
			if quanto < 5.0:
				troppo_vicini = "%d e %d a %.1f m" % [i, j, quanto]
	_conta("nessuno nasce addosso a un altro", troppo_vicini == "", troppo_vicini)

	var senza_bersaglio := 0
	for uno in bot:
		var chi := (uno as Avversario).bersaglio
		if chi == null or not is_instance_valid(chi) or chi == uno:
			senza_bersaglio += 1
	_conta("ognuno ha qualcuno da attaccare", senza_bersaglio == 0,
			"%d senza bersaglio" % senza_bersaglio)

	# Gli altri si fermano: da qui in avanti i colpi devono essere solo quelli
	# della prova, o non si può dire da chi è arrivato niente (LEARNED.md § 19).
	for uno in bot:
		(uno as Avversario).bersaglio = null

	# **Il colpo fra due avversari.** BRACE centra QUARZO: i venticinque punti sono
	# di BRACE, e il giocatore resta a zero.
	var primo := bot[0] as Avversario
	var secondo := bot[1] as Avversario
	# Dove sta **prima** del colpo: la ricomparsa parte differita e si è già
	# consumata al primo fotogramma buono, quindi misurarla dopo direbbe sempre
	# zero (costato un giro il 27/08/2026).
	_ultimo_colpo(secondo)
	var prima := secondo.global_position
	var attesa := Time.get_ticks_msec()
	while secondo.call("incassa", 0, primo) == false and Time.get_ticks_msec() - attesa < 2000:
		await physics_frame
	await process_frame
	var punti: Array = _arena.call("punteggi")
	_conta("un colpo fra avversari non fa punti a te", int(punti[0]) == 0,
			"il giocatore ha %d punti" % int(punti[0]))
	_conta("li fa a chi ha sparato: i 10 del colpo e i 50 dell'eliminazione", int(punti[1]) == 60, "il migliore ne ha %d" % int(punti[1]))

	var classifica: Array = _arena.call("classifica")
	_conta("la classifica ha una riga per concorrente", classifica.size() == quanti + 1,
			"%d righe" % classifica.size())
	_conta("in testa c'è chi ha fatto punti", String(classifica[0]["nome"]) == "BRACE"
			and int(classifica[0]["punti"]) == 60, str(classifica[0]))
	var mia := int(_arena.call("posizione_mia"))
	_conta("la classifica ti trova", mia >= 1 and mia <= 6, "posizione %d" % mia)

	# **La ricomparsa vale anche per loro.** Nel duello si spostava solo il
	# giocatore, perché l'altro era uno solo e la sua partenza era sempre la stessa.
	var spostato := secondo.global_position.distance_to(prima)
	_conta("anche l'avversario colpito ricompare da un'altra parte", spostato > 8.0,
			"si è spostato di %.1f m" % spostato)
	_conta("e non in faccia a chi l'ha preso", not _si_vedono(secondo, primo))

	_arena.call("chiudi_sfida")
	await process_frame
	_conta("chiusa la partita non resta nessuno in campo",
			(_arena.call("avversari") as Array).is_empty())


## **I bersagli bonus** (tappa 11, blocco F). Il valore scritto, dritto o di sponda;
## doppio con i PUNTI DOPPI; spento non dà niente e si riaccende al suo tempo; prima del
## via non conta. E un avversario ci tira solo se non ha un concorrente davanti: la
## controprova è lo stesso avversario, nello stesso posto, con qualcuno in vista.
## Dalla tappa 12: al via sono spenti e si accendono dopo un terzo del loro tempo da spento
## (A1), e a «facile» l'arena non li dà a nessun avversario (A2). I colpi della prova si
## danno a dischi accesi a mano.
func _i_bersagli_bonus(pianta: Dictionary) -> void:
	var bonus: Array = _arena.call("bersagli_bonus")
	_conta("ci sono i bersagli bonus della pianta", bonus.size() >= 3
			and bonus.size() == (pianta.get("bonus", []) as Array).size(), "%d" % bonus.size())
	var da_100: BersaglioBonus = null
	var da_200: BersaglioBonus = null
	for b in bonus:
		if (b as BersaglioBonus).valore == 100 and da_100 == null:
			da_100 = b
		elif (b as BersaglioBonus).valore == 200 and da_200 == null:
			da_200 = b
	if da_100 == null or da_200 == null:
		_conta("ci sono un bersaglio da 100 e uno da 200", false)
		return
	var giocatore: Giocatore = _arena.call("giocatore")
	_arena.call("avvia_sfida")
	await _entrano_tutti(5)
	# A1: spenti, e ognuno col suo tempo contato dal VIA.
	var spenti := 0
	var al_tempo := 0
	for b in bonus:
		var disco := b as BersaglioBonus
		if not disco.acceso():
			spenti += 1
		var atteso: float = float(_arena.call("conto_alla_rovescia")) + disco.spento_per / 3.0
		if absf(float(disco.get("_spento")) - atteso) < 0.3:
			al_tempo += 1
	_conta("al via i bersagli bonus sono spenti, e si accendono dopo un terzo del loro tempo da spento (A1)",
			spenti == bonus.size() and al_tempo == bonus.size(),
			"%d spenti e %d al tempo giusto su %d" % [spenti, al_tempo, bonus.size()])
	# Acceso a mano: spento, il colpo non conterebbe comunque, e la prova passerebbe per il
	# motivo sbagliato (LEARNED.md § 19).
	da_100.riparti()
	_conta("prima del via un colpo al bersaglio non conta, e resta acceso",
			da_100.incassa(0, giocatore) == false and da_100.acceso())
	await _il_via()
	da_200.riparti()
	# Fermi tutti: da qui i colpi sono solo quelli della prova (LEARNED.md § 19).
	var bot: Array = _arena.call("avversari")
	for uno in bot:
		(uno as Avversario).bersaglio = null
		(uno as Avversario).bonus = null
		(uno as Node).process_mode = Node.PROCESS_MODE_DISABLED
	_arena.set("_prossima_riscelta", 9999.0)

	var prima := int((_arena.call("punteggi") as Array)[0])
	var valido := da_100.incassa(0, giocatore)
	var dopo := int((_arena.call("punteggi") as Array)[0])
	_conta("un colpo dritto vale il numero scritto (100)", valido and dopo - prima == 100,
			"%d punti" % (dopo - prima))
	_conta("preso si spegne, e spento non dà niente", not da_100.acceso()
			and da_100.incassa(0, giocatore) == false
			and int((_arena.call("punteggi") as Array)[0]) == dopo)
	prima = dopo
	valido = da_200.incassa(3, giocatore)
	dopo = int((_arena.call("punteggi") as Array)[0])
	_conta("di sponda vale lo stesso numero, non il doppio (200)", valido and dopo - prima == 200,
			"%d punti" % (dopo - prima))

	# Il tempo da spento: lo si accorcia per non aspettare un minuto.
	da_100.spento_per = 0.4
	da_100.riparti()
	da_100.incassa(0, giocatore)
	var spento_subito := not da_100.acceso()
	var attesa := Time.get_ticks_msec()
	while not da_100.acceso() and Time.get_ticks_msec() - attesa < 2000:
		await process_frame
	_conta("si riaccende da solo al suo tempo", spento_subito and da_100.acceso(),
			"%d ms" % (Time.get_ticks_msec() - attesa))

	# I PUNTI DOPPI: si va sulla loro palla, e lo stesso bersaglio vale il doppio.
	var potenziamenti: Node = _arena.get_node("potenziamenti")
	for p in potenziamenti.call("posti"):
		if p["tipo"] == "doppio":
			giocatore.global_position = (p["dove"] as Vector3) + Vector3(0, 0.3, 0)
			giocatore.velocity = Vector3.ZERO
	attesa = Time.get_ticks_msec()
	while not potenziamenti.call("ha", giocatore, "doppio") and Time.get_ticks_msec() - attesa < 1000:
		await physics_frame
	prima = int((_arena.call("punteggi") as Array)[0])
	da_100.riparti()
	valido = da_100.incassa(0, giocatore)
	dopo = int((_arena.call("punteggi") as Array)[0])
	_conta("con i PUNTI DOPPI vale il doppio (200)", valido and dopo - prima == 200,
			"%d punti, doppi: %s" % [dopo - prima, potenziamenti.call("ha", giocatore, "doppio")])
	da_100.spento_per = 60.0
	da_100.riparti()

	# **Gli avversari.** Uno solo torna a muoversi, su un punto di rinascita da cui
	# l'arena gli darebbe il bersaglio da 100.
	var tiratore := bot[0] as Avversario
	var posto := Vector3.INF
	for r in _arena.get("_rinascite"):
		tiratore.global_position = r["dove"]
		await physics_frame
		if _arena.call("_bonus_a_tiro", tiratore) == da_100:
			posto = r["dove"]
			break
	_conta("da qualche punto di rinascita l'arena dà il bersaglio da 100 a un avversario",
			posto != Vector3.INF)
	if posto == Vector3.INF:
		_arena.call("chiudi_sfida")
		return
	# A2: nello stesso posto, a «facile» il turno dell'arena non glielo dà; a «medio» sì.
	var livello_di_prima := tiratore.livello()
	tiratore.imposta_livello(0)
	var a_facile: BersaglioBonus = _arena.call("_bonus_per", tiratore)
	tiratore.imposta_livello(1)
	var a_medio: BersaglioBonus = _arena.call("_bonus_per", tiratore)
	tiratore.imposta_livello(livello_di_prima)
	_conta("a «facile» l'arena non dà il bersaglio a un avversario, a «medio» sì (A2)",
			a_facile == null and a_medio == da_100,
			"facile: %s, medio: %s" % [a_facile != null, a_medio != null])
	# Il giocatore lontano e fuori vista, fermo a quaranta metri sotto il pavimento.
	giocatore.process_mode = Node.PROCESS_MODE_DISABLED
	giocatore.global_position = Vector3(0, -40, 0)
	tiratore.process_mode = Node.PROCESS_MODE_INHERIT
	tiratore.global_position = posto
	tiratore.velocity = Vector3.ZERO
	tiratore.bersaglio = null
	tiratore.bonus = da_100
	await physics_frame
	await physics_frame
	var mira_al_bonus: Vector3 = tiratore.call("punto_di_mira")
	_conta("senza nessuno davanti mira al bersaglio", mira_al_bonus.distance_to(da_100.centro()) < 0.01)
	# La controprova, nello stesso posto: un concorrente in vista, davanti a lui.
	var altro := bot[1] as Avversario
	# Fermo, ma dentro la fisica: un corpo con l'elaborazione spenta esce dallo spazio
	# (`disable_mode` predefinito), e il raggio di chi guarda lo attraverserebbe.
	altro.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
	altro.global_position = posto + (da_100.centro() - posto).normalized() * Vector3(1, 0, 1) * 4.0
	# Con `punta_a`, come fa l'arena: aggiorna anche dove l'ha visto l'ultima volta.
	tiratore.punta_a(altro)
	await physics_frame
	await physics_frame
	var vede: bool = tiratore.get("_vede")
	var mira_all_altro: Vector3 = tiratore.call("punto_di_mira")
	_conta("con un concorrente in vista non mira al bersaglio (controprova)",
			vede and mira_all_altro.distance_to(da_100.centro()) > 1.0,
			"lo vede: %s" % vede)
	altro.global_position = Vector3(0, -60, 0)
	tiratore.punta_a(null)
	var punti_prima := _punti_di(tiratore)
	# Col livello più preciso: qui si prova che tira e che i punti sono suoi, non se ha fortuna. In paese il disco è a
	# ventisei metri, e a «facile» in dieci secondi lo prendeva due volte su tre (misurato il 26/12/2026, anche sul
	# codice di prima).
	tiratore.imposta_livello(Avversario.TARATURE.size() - 1)
	attesa = Time.get_ticks_msec()
	while da_100.acceso() and Time.get_ticks_msec() - attesa < 10000:
		await physics_frame
	var punti_dopo := _punti_di(tiratore)
	_conta("senza nessuno davanti, l'avversario prende il bersaglio e i 100 sono suoi",
			not da_100.acceso() and punti_dopo - punti_prima == 100,
			"in %d ms, %d punti" % [Time.get_ticks_msec() - attesa, punti_dopo - punti_prima])
	giocatore.process_mode = Node.PROCESS_MODE_INHERIT
	_arena.call("chiudi_sfida")
	await process_frame
	for b in bonus:
		(b as BersaglioBonus).riparti()


## **Gli annunci di classifica** (tappa 12, F1). «NON SEI PIÙ PRIMO» solo quando si perde il
## primo posto, mai da zero punti; e dopo un colpo preso «TI HA COLPITO …» non lo copre la
## classifica. I punti si scrivono a mano e la classifica si guarda a mano, tutto nello stesso
## fotogramma: l'arena non fa in tempo a metterci le sue.
func _gli_annunci_di_classifica() -> void:
	var giocatore: Giocatore = _arena.call("giocatore")
	var comandi: Comandi = giocatore.comandi
	_arena.call("avvia_sfida")
	await _entrano_tutti(5)
	await _il_via()
	var bot: Array = _arena.call("avversari")
	for uno in bot:
		(uno as Avversario).bersaglio = null
		(uno as Avversario).bonus = null
		(uno as Node).process_mode = Node.PROCESS_MODE_DISABLED
	_arena.set("_prossima_riscelta", 9999.0)
	var righe: Array = _arena.get("_concorrenti")
	# Punti a tutti (la prima riga sei tu), cartello pulito, attesa passata: cosa si annuncia?
	var guarda := func(punti: Array) -> String:
		for i in punti.size():
			righe[i]["punti"] = punti[i]
		comandi.annuncia("")
		_arena.call("_guarda_la_classifica", Arena.ATTESA_ANNUNCIO + 0.1)
		return comandi.testo_annunciato()
	guarda.call([0, 0, 0, 0, 0, 0])
	var da_zero: String = guarda.call([0, 25, 0, 0, 0, 0])
	_conta("primo solo per l'ordine, a zero punti: superato, non si annuncia", da_zero == "", da_zero)
	var primo: String = guarda.call([50, 25, 0, 0, 0, 0])
	var perso: String = guarda.call([50, 75, 0, 0, 0, 0])
	_conta("perso il primo posto con dei punti: «NON SEI PIÙ PRIMO»",
			primo == "SEI PRIMO!" and perso == "NON SEI PIÙ PRIMO", "%s, poi %s" % [primo, perso])
	var terzo: String = guarda.call([50, 75, 60, 0, 0, 0])
	_conta("da secondo a terzo: niente, la posizione è nel riquadro", terzo == "", terzo)
	# Un colpo preso da primo, poi uno ti passa: per tre secondi il cartello resta il colpo.
	guarda.call([100, 75, 60, 0, 0, 0])
	# «SEI PRIMO!» ha appena fatto partire l'attesa: si azzera, o la prova passerebbe anche
	# senza la regola nuova (LEARNED.md § 19).
	_arena.set("_attesa_annuncio", 0.0)
	giocatore.set("_immunita", 0.0)
	var preso := giocatore.incassa(0, bot[0])
	righe[1]["punti"] = 200
	_arena.call("_guarda_la_classifica", 0.5)
	var subito := comandi.testo_annunciato()
	_conta("dopo un colpo preso «TI HA COLPITO …» non lo copre la classifica",
			preso and subito == "TI HA COLPITO %s" % (bot[0] as Avversario).personaggio, subito)
	# Né lo copre la notizia di un potenziamento preso da un altro (12/11/2026: «TORO HA IL
	# LADRO» copriva «COLPITO DA NEBBIA» dopo 1,4 s).
	_arena.call("_su_potenziamento_preso", bot[1], "ladro")
	var notizia := comandi.testo_annunciato()
	_conta("né lo copre il potenziamento preso da un altro",
			notizia == "TI HA COLPITO %s" % (bot[0] as Avversario).personaggio, notizia)
	_arena.call("_guarda_la_classifica", Arena.ATTESA_ANNUNCIO)
	_conta("controprova: passati i tre secondi, «NON SEI PIÙ PRIMO»",
			comandi.testo_annunciato() == "NON SEI PIÙ PRIMO", comandi.testo_annunciato())
	_arena.call("_su_potenziamento_preso", bot[1], "ladro")
	# Le cose degli altri stanno di lato, piccole: al centro resta quello che riguarda te (tappa 20, C1).
	_conta("la notizia di un altro sta di lato, e al centro resta quello che riguarda te",
			comandi.testo_della_notizia() == "%s ruba i punti" % Esito.nome((bot[1] as Avversario).personaggio)
			and comandi.testo_annunciato() == "NON SEI PIÙ PRIMO",
			"di lato «%s», al centro «%s»" % [comandi.testo_della_notizia(), comandi.testo_annunciato()])
	_arena.call("_su_potenziamento_preso", bot[1], "fulmine")
	_conta("controprova: il fulmine di un altro rallenta te, e sta al centro",
			comandi.testo_annunciato() == "%s TI HA RALLENTATO" % (bot[1] as Avversario).personaggio,
			comandi.testo_annunciato())
	_arena.call("chiudi_sfida")
	await process_frame


## Chi gioca, quando esce, resta fuori un secondo (`Arena.STACCO`): si aspetta che rientri.
func _rientrato() -> void:
	await process_frame
	await process_frame
	var scadenza := Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < scadenza and bool(_arena.call("fuori")):
		await process_frame


func _punti_di(corpo: Node3D) -> int:
	for riga in _arena.get("_concorrenti"):
		if riga["corpo"] == corpo:
			return int(riga["punti"])
	return -1


## La sonda dei fotogrammi (tappa 7, blocco 0): la riga che manda al Server 2 deve
## avere dentro i numeri che servono a leggere il telefono da qui. Si guarda la
## riga, non la spedizione: la pagina web non c'è, in questo collaudo.
func _la_sonda_parla() -> void:
	var sonda := Sonda.new()
	sonda.arena = _arena
	_arena.add_child(sonda)
	sonda.parti()
	for i in 12:
		await process_frame
	var riga: String = sonda.riga("prova")
	sonda.fermati("prova")
	sonda.queue_free()
	for pezzo in ["scena=arena", "fps=", "peggiore=", "lenti=", "avv=", "dardi=", "schermo=", "tiri=", "segno=", "presi=", "punti=", "posto=", "mappa=%s" % Arena.mappa, "fine=prova"]:
		_conta("la riga della sonda dice «%s»" % pezzo, riga.contains(pezzo), riga)
	var fps := float(riga.get_slice("fps=", 1).get_slice("&", 0))
	_conta("i fotogrammi al secondo della sonda sono un numero vero", fps > 0.0, riga)


## Il colpo che si sente (tappa 7, blocco B): i sei suoni ci sono e si caricano,
## il testo dei punti dice quello che deve, il dardo cambia velocità per tutti, e
## l'etichetta dei punti finisce **sullo schermo** nel posto del colpo — è l'unico
## pezzo che passa da coordinate di finestra a coordinate di tela, e quel passaggio
## si sbaglia in silenzio.
func _il_colpo_si_sente() -> void:
	_conta("la scena ha i suoni", Suoni.attivo != null)
	if Suoni.attivo != null:
		for nome in Suoni.NOMI:
			_conta("il suono «%s» si carica" % nome, Suoni.attivo._flussi.get(nome) != null)

	_conta("il testo del colpo diretto", Comandi.testo_del_colpo(25, 0) == "+25",
			Comandi.testo_del_colpo(25, 0))
	_conta("il testo del colpo a una sponda", Comandi.testo_del_colpo(50, 1) == "+50 DI SPONDA",
			Comandi.testo_del_colpo(50, 1))
	_conta("il testo del colpo a cinque sponde", Comandi.testo_del_colpo(50, 5) == "+50 DI SPONDA",
			Comandi.testo_del_colpo(50, 5))
	_conta("l'annuncio del colpo diretto", Comandi.annuncio_del_colpo(25, 0) == "+25 PUNTI",
			Comandi.annuncio_del_colpo(25, 0))
	_conta("l'annuncio del colpo di sponda", Comandi.annuncio_del_colpo(50, 3) == "+50 DI SPONDA",
			Comandi.annuncio_del_colpo(50, 3))

	_conta("il dardo parte a 24 m/s", is_equal_approx(Proiettile.velocita, 24.0))
	_arena.call("commuta_dardo")
	_conta("il pulsante lo porta a 19 m/s", is_equal_approx(Proiettile.velocita, 19.0))
	_arena.call("commuta_dardo")
	_conta("e lo riporta a 24", is_equal_approx(Proiettile.velocita, 24.0))

	var giocatore: Giocatore = _arena.call("giocatore")
	var comandi: Comandi = giocatore.comandi
	var camera := giocatore.camera()
	var davanti := camera.global_position - camera.global_transform.basis.z * 6.0
	comandi.punti_dal_mondo(davanti, 50, 2)
	await process_frame
	await process_frame
	var etichetta: Label = comandi._etichette_volanti[0]["etichetta"]
	var tela: Vector2 = comandi._disegno.size
	var centro := etichetta.position + etichetta.size * 0.5
	_conta("l'etichetta dei punti si vede", etichetta.visible and etichetta.text == "+50 DI SPONDA",
			etichetta.text)
	_conta("l'etichetta sta dentro lo schermo, vicino al centro",
			centro.x > tela.x * 0.3 and centro.x < tela.x * 0.7
			and centro.y > 0.0 and centro.y < tela.y * 0.7,
			"centro %s su tela %s" % [centro, tela])


## Gli avversari entrano **uno per fotogramma**, per non far inciampare
## l'apertura della partita. Qui si aspetta l'esito — che ci siano tutti — non un
## numero di fotogrammi deciso a tavolino (LEARNED.md § 17).
## **Il cronometro chiude la partita** (blocco C, decisione 19). Non si aspettano
## tre minuti veri: la durata è una manopola, e quello che si deve dimostrare è
## che a zero il campo si ferma, la classifica si apre tutta e RIGIOCA riazzera.
func _il_cronometro_chiude() -> void:
	# Senza le tribune: la festa del podio (tappa 14) si fa davanti a loro, e un'arena che non
	# le ha finisce come GARA e PALLA, con due secondi di campo e la parola grande (26/12/2026).
	# È la controprova di `prova_aspetto`, che con le tribune la festa la vuole. Si tolgono dalla
	# scena e si rimettono alla fine.
	var tribune := _arena.get_node_or_null("tribune")
	if _di_oggi:
		_conta("l'arena ha le tribune (la premessa della controprova qui sotto)", tribune != null)
	if tribune != null:
		_arena.remove_child(tribune)
	_arena.call("imposta_durata", 3.0)
	_arena.call("avvia_sfida")
	await _entrano_tutti(5)
	await _il_via()
	var acceso: float = _arena.call("tempo_rimasto")
	_conta("il cronometro parte dalla durata della partita", acceso > 2.0 and acceso <= 3.0,
			"%.1f s" % acceso)
	var scritto: String = _arena.call("tempo_scritto")
	_conta("il cronometro si legge in minuti e secondi", ":" in scritto, scritto)

	# Un colpo, per avere una classifica che non sia tutta a zero.
	var bot: Array = _arena.call("avversari")
	(bot[0] as Avversario).call("incassa", 0, _arena.call("giocatore"))

	var scadenza := Time.get_ticks_msec() + 8000
	while Time.get_ticks_msec() < scadenza and float(_arena.call("tempo_rimasto")) > 0.0:
		await process_frame
	_conta("scaduto il tempo la partita finisce",
			float(_arena.call("tempo_rimasto")) <= 0.0, "il cronometro non e' arrivato a zero")
	var fermi := 0
	for uno in _arena.call("avversari"):
		if (uno as Avversario).bersaglio == null:
			fermi += 1
	_conta("e nessuno gioca più", fermi == (_arena.call("avversari") as Array).size(),
			"%d ancora in gioco" % ((_arena.call("avversari") as Array).size() - fermi))
	var comandi: Comandi = (_arena.call("giocatore") as Giocatore).comandi
	_conta("senza tribune niente festa: il campo, con «TEMPO SCADUTO»", not bool(_arena.call("in_festa"))
			and comandi.testo_parola() == "TEMPO SCADUTO" and not comandi.fine_aperta(), comandi.testo_parola())
	scadenza = Time.get_ticks_msec() + 8000
	while Time.get_ticks_msec() < scadenza and not comandi.fine_aperta():
		await process_frame
	_conta("poi la classifica finale", comandi.fine_aperta() and comandi.testo_parola() == "", "")
	var dati := comandi.dati_della_fine()
	_conta("dice perché è finita, e i punti, le eliminazioni e i colpi di tutti",
			# In una partita di pochi secondi capita di finire in due in testa: allora si legge la regola dei pari punti.
			(String(dati.get("motivo", "")).begins_with("Tempo scaduto") or String(dati.get("motivo", "")).to_lower().contains("a pari punti"))
			and dati["righe"].size() == Arena.nomi_per(Arena.mappa).size() + 1
			and dati["misura"] == "Punti" and dati["righe"].any(func(r: Dictionary) -> bool: return int(r["colpi"]) > 0),
			str(dati))
	_conta("sotto, chi gioca è fermo e i tasti sono spenti",
			not (_arena.call("giocatore") as Node).is_physics_processing()
			and not comandi.tasti_accesi())

	# In partita la classifica ne mostra quattro su sei, per non finire in mezzo al
	# pollice sul telefono. Alla fine si aprono tutte: l'ordine d'arrivo è la cosa
	# per cui si è giocato.
	var arrivo: Array = _arena.call("classifica_da_mostrare")
	_conta("a partita finita si vede l'ordine d'arrivo di tutti",
			arrivo.size() == Arena.nomi_per(Arena.mappa).size() + 1, "%d righe" % arrivo.size())
	var in_ordine := true
	for i in range(1, arrivo.size()):
		if int(arrivo[i - 1]["punti"]) < int(arrivo[i]["punti"]):
			in_ordine = false
	_conta("il podio è in ordine di punti", in_ordine, str(arrivo))

	# **RIGIOCA a un tocco**: la domanda della tappa 7 si fa qui, e se ricominciare
	# lasciasse i punti di prima non si potrebbe nemmeno fare.
	_arena.call("rigioca")
	await process_frame
	var dopo: Array = _arena.call("punteggi")
	_conta("RIGIOCA riparte da zero punti", int(dopo[0]) == 0 and int(dopo[1]) == 0, str(dopo))
	_conta("e col cronometro pieno", float(_arena.call("tempo_rimasto")) > 2.0,
			"%.1f s" % float(_arena.call("tempo_rimasto")))
	_conta("il livello di partenza è il facile",
			String(Avversario.TARATURE[(_arena.call("avversario") as Avversario).livello()]["nome"])
			== "facile" if _arena.call("avversario") != null else false)
	_arena.call("chiudi_sfida")
	_arena.call("imposta_durata", Arena.DURATA_PARTITA)
	if tribune != null:
		_arena.add_child(tribune)
	await process_frame


## **Cerca, non sa** (blocco C). Il difetto misurato il 12/09/2026: gli avversari
## inseguivano il giocatore senza vederlo l'84% del tempo. Qui si verifica che la
## caccia cambi davvero quello che sanno, e che spenta non cambi niente — perché
## il poligono e l'angolo continuano a volere lo sparring partner di prima.
func _la_caccia() -> void:
	var giocatore: Giocatore = _arena.call("giocatore")
	var partenze: Array = (Arena.carica_pianta(Mappe.pianta(Arena.mappa)))["partenze"]
	if _dove(partenze[0]["dove"], 0.0).distance_to(_dove(partenze[3]["dove"], 0.0)) < 45.0:
		print("  --   la caccia vuole due partenze lontane: su questa mappa non si prova")
		return
	giocatore.global_position = _dove(partenze[0]["dove"], float(partenze[0]["quota"]) + 0.4)
	var bot := Avversario.crea(_arena, _dove(partenze[3]["dove"],
			float(partenze[3]["quota"]) + 0.4), 0)
	await process_frame
	await physics_frame

	bot.caccia = false
	bot.bersaglio = giocatore
	await physics_frame
	_conta("con la caccia spenta va dritto dove sei (sparring partner)",
			bot.dove_cerca().distance_to(giocatore.global_position) < 1.0,
			"cerca a %.0f m da te" % bot.dove_cerca().distance_to(giocatore.global_position))

	bot.caccia = true
	bot.punta_a(null)
	bot.punta_a(giocatore)
	await physics_frame
	await physics_frame
	_conta("accesa, e senza averti visto, non sa dove sei", not bot.ha_notizia(),
			"ha gia' una notizia")
	_conta("e non ti spara addosso attraverso mezza arena",
			bot.global_position.distance_to(giocatore.global_position) > 20.0)
	_conta("ma non resta fermo: fa la ronda",
			bot.dove_cerca().distance_to(bot.global_position) > Avversario.RONDA_ARRIVATO,
			"cerca a %.1f m da se'" % bot.dove_cerca().distance_to(bot.global_position))

	# **L'orecchio**: uno sparo del proprio bersaglio, entro ventotto metri, è una
	# notizia. Da sessanta non lo è: mezza palestra, non tutta.
	var lontano := bot.global_position + Vector3(0, 0, Avversario.ORECCHIO + 20.0)
	bot.senti_sparo(lontano, giocatore)
	_conta("uno sparo troppo lontano non dice niente", not bot.ha_notizia())
	var vicino := bot.global_position + Vector3(4.0, 0, 0)
	bot.senti_sparo(vicino, giocatore)
	_conta("uno sparo vicino è una notizia", bot.ha_notizia())
	_conta("e si va a vedere lì", bot.dove_cerca().distance_to(vicino) < 0.1,
			"cerca a %.1f m dallo sparo" % bot.dove_cerca().distance_to(vicino))
	bot.senti_sparo(vicino, bot)
	_conta("lo sparo di un altro non sposta la ricerca",
			bot.dove_cerca().distance_to(vicino) < 0.1)

	# **La memoria scade.** Sei secondi dopo, chi si cercava può essere ovunque: si
	# smette di cercare lì e si ricomincia il giro.
	var scadenza := Time.get_ticks_msec() + int((Avversario.MEMORIA + 1.5) * 1000.0)
	while Time.get_ticks_msec() < scadenza and bot.ha_notizia():
		await physics_frame
	_conta("dopo sei secondi la notizia scade", not bot.ha_notizia())

	# **Il colpo incassato è la notizia più cara**: chi ti prende, sai da dove.
	bot.call("incassa", 0, giocatore)
	_conta("chi ti colpisce ti dice dov'è", bot.ha_notizia())
	bot.bersaglio = null
	bot.queue_free()
	await process_frame


## **La rinascita sicura** (tappa 11, blocco A). Dal telefono, il 05/10/2026: *«quando
## muori non devi rinascere vicino ad altri avversari, ti uccidono subito»*. I posti
## stanno su più quote, ci sta un corpo e la rete di cammino ci arriva. Con i sei
## concorrenti sparsi a caso, il posto scelto non è mai in vista di nessuno quando un
## posto libero c'è. La controprova rifà le stesse prove con la regola di prima (le
## sei partenze, guardando solo chi ha sparato), che deve sbagliare almeno una volta;
## e chi rinasce resta intoccabile per `Arena.PROTEZIONE` secondi, poi no.
func _la_rinascita_sicura() -> void:
	var posti: Array = _arena.get("_rinascite")
	var spazio: PhysicsDirectSpaceState3D = _arena.get_world_3d().direct_space_state
	var mappa: RID = _arena.get_world_3d().navigation_map
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.42
	capsula.height = 1.8
	var quote := {}
	var stretti := 0
	var fuori_rete := 0
	for p in posti:
		var dove: Vector3 = p["dove"]
		quote[snappedf(dove.y, 0.5)] = true
		# Il corpo in piedi, cinque centimetri sopra il pavimento: `dove` è il piede più
		# quaranta centimetri, come le partenze.
		var domanda := PhysicsShapeQueryParameters3D.new()
		domanda.shape = capsula
		domanda.transform = Transform3D(Basis(), dove + Vector3(0, 0.55, 0))
		domanda.collision_mask = Strati.SOLIDO
		if not spazio.intersect_shape(domanda, 1).is_empty():
			stretti += 1
		if NavigationServer3D.map_get_closest_point(mappa, dove).distance_to(dove) > 1.0:
			fuori_rete += 1
	if _di_oggi:
		_conta("i posti per rinascere sono almeno diciotto, su almeno tre quote",
				posti.size() >= 18 and quote.size() >= 3,
				"%d posti, %d quote" % [posti.size(), quote.size()])
	else:
		var scritti: Array = (_arena.call("pianta") as Dictionary)["ricomparse"] + Mappe.dati(Arena.mappa).get("ricomparse_in_piu", [])
		_conta("si rinasce nei punti scritti nella pianta, su più quote",
				posti.size() == scritti.size() and quote.size() >= 2,
				"%d posti su %d, %d quote" % [posti.size(), scritti.size(), quote.size()])
	_conta("in ogni posto per rinascere ci sta un corpo", stretti == 0, "%d posti stretti" % stretti)
	_conta("la rete di cammino arriva a ogni posto", fuori_rete == 0,
			"%d posti fuori rete" % fuori_rete)

	var giocatore: Giocatore = _arena.call("giocatore")
	_arena.call("avvia_sfida")
	await _entrano_tutti(5)
	await _il_via()
	# Fermi tutti: i corpi si mettono a mano, e nessuno deve spostarsi o sparare
	# mentre si sceglie (LEARNED.md § 19).
	var corpi: Array[Node3D] = [giocatore]
	for uno in _arena.call("avversari"):
		(uno as Avversario).bersaglio = null
		(uno as Node3D).process_mode = Node.PROCESS_MODE_DISABLED
		corpi.append(uno as Node3D)
	giocatore.process_mode = Node.PROCESS_MODE_DISABLED
	var caso := RandomNumberGenerator.new()
	caso.seed = 2026
	var prove := 40
	var in_vista := 0
	var vicino := 0
	var in_vista_prima := 0
	for t in prove:
		for corpo in corpi:
			var p: Dictionary = posti[caso.randi_range(0, posti.size() - 1)]
			corpo.global_position = (p["dove"] as Vector3) \
					+ Vector3(caso.randf_range(-1.0, 1.0), 0.0, caso.randf_range(-1.0, 1.0))
		var chi := corpi[caso.randi_range(0, corpi.size() - 1)]
		var altri: Array[Node3D] = []
		for corpo in corpi:
			if corpo != chi:
				altri.append(corpo)
		var scelto: Dictionary = _arena.call("_dove_ricomparire", chi)
		var dove: Vector3 = scelto["dove"]
		if dove.distance_to(chi.global_position) < Arena.SCARTO_MINIMO:
			vicino += 1
		if _visto_da(dove, altri) and _c_e_un_posto_libero(posti, chi, altri, Arena.SCARTO_MINIMO):
			in_vista += 1
		var tiratore := altri[caso.randi_range(0, altri.size() - 1)]
		var prima := _rinascita_come_prima(posti, chi, tiratore, altri)
		if _visto_da(prima, altri) and _c_e_un_posto_libero(posti.slice(0, 6), chi, altri, 3.0):
			in_vista_prima += 1
	_conta("chi rinasce non è in vista di nessuno, se un posto libero c'è (%d prove)" % prove,
			in_vista == 0, "%d volte in vista" % in_vista)
	_conta("e rinasce da un'altra parte, ad almeno %d metri" % int(Arena.SCARTO_MINIMO),
			vicino == 0, "%d volte più vicino" % vicino)
	# In una mappa di stanze non ci si vede mai per caso, nemmeno con la regola di prima: la controprova vale dove si è in sei.
	if not Mappe.dati(Arena.mappa).has("in_campo"):
		_conta("controprova: la regola di prima rinasceva in vista di qualcuno",
				in_vista_prima > 0, "mai, in %d prove" % prove)
	print("         regola di prima: in vista %d volte su %d" % [in_vista_prima, prove])

	# La protezione: un colpo vero fa rinascere, e per due secondi i colpi non valgono.
	giocatore.process_mode = Node.PROCESS_MODE_INHERIT
	var bot := corpi[1]
	var attesa := Time.get_ticks_msec()
	while giocatore.immune() and Time.get_ticks_msec() - attesa < 3000:
		await physics_frame
	_ultimo_colpo(giocatore)
	var colpito := giocatore.incassa(0, bot)
	await _rientrato()
	var un_secondo := Time.get_ticks_msec() + 1000
	while Time.get_ticks_msec() < un_secondo:
		await physics_frame
	var protetto := giocatore.immune() and not giocatore.incassa(0, bot)
	var scade := Time.get_ticks_msec() + int((Arena.PROTEZIONE - 1.0) * 1000.0) + 500
	while Time.get_ticks_msec() < scade:
		await physics_frame
	_conta("chi rinasce è intoccabile per %d secondi, poi no" % int(Arena.PROTEZIONE),
			colpito and protetto and not giocatore.immune(),
			"colpito %s, protetto dopo un secondo %s, immune dopo due e mezzo %s"
			% [colpito, protetto, giocatore.immune()])
	_arena.call("chiudi_sfida")
	await process_frame


## Il prossimo colpo lo fa uscire.
func _ultimo_colpo(chi: Node3D) -> void:
	(_arena.call("_righe_di", chi) as Dictionary)["vita"] = 1.0


func _visto_da(dove: Vector3, altri: Array[Node3D]) -> bool:
	for altro in altri:
		if _arena.call("_in_vista", dove, altro):
			return true
	return false


func _c_e_un_posto_libero(posti: Array, chi: Node3D, altri: Array[Node3D], scarto: float) -> bool:
	for p in posti:
		var dove: Vector3 = p["dove"]
		if dove.distance_to(chi.global_position) >= scarto and not _visto_da(dove, altri):
			return true
	return false


## La regola di prima (fino al 05/10/2026), per la controprova: le sei partenze (i
## primi sei posti), lontano da chi ha sparato e fuori dalla **sua** vista; gli altri
## pesavano solo a meno di sei metri.
func _rinascita_come_prima(posti: Array, chi: Node3D, tiratore: Node3D,
		altri: Array[Node3D]) -> Vector3:
	var migliore := Vector3.ZERO
	var punteggio := -INF
	for i in 6:
		var dove: Vector3 = posti[i]["dove"]
		if dove.distance_to(chi.global_position) < 3.0:
			continue
		var quanto := dove.distance_to(tiratore.global_position)
		if _arena.call("_in_vista", dove, tiratore):
			quanto -= 60.0
		for altro in altri:
			if dove.distance_to(altro.global_position) < 6.0:
				quanto -= 30.0
		if quanto > punteggio:
			punteggio = quanto
			migliore = dove
	return migliore


## Aspetta il fischio d'inizio: 3 · 2 · 1 · VIA sono tre secondi veri, e la
## partita comincia solo dopo.
func _il_via() -> void:
	var scadenza := Time.get_ticks_msec() + 6000
	while Time.get_ticks_msec() < scadenza:
		await process_frame
		if float(_arena.call("conto_alla_rovescia")) <= 0.0:
			return


func _entrano_tutti(quanti: int) -> void:
	var scadenza := Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < scadenza:
		await process_frame
		if (_arena.call("avversari") as Array).size() >= quanti:
			return


## Si vedono? Lo stesso raggio con cui l'avversario decide se ha la linea libera.
func _si_vedono(uno: Node3D, altro: Node3D) -> bool:
	var da := uno.global_position + Vector3(0, Avversario.ALTEZZA_PETTO, 0)
	var a := altro.global_position + Vector3(0, Avversario.ALTEZZA_PETTO, 0)
	var domanda := PhysicsRayQueryParameters3D.create(da, a, Strati.SOLIDO)
	return _arena.get_world_3d().direct_space_state.intersect_ray(domanda).is_empty()


func _nessuna_in_comune(a: Array, b: Array) -> bool:
	for uno in a:
		if b.has(uno):
			return false
	return true


# ------------------------------------------------------------------ esito

func _conta(cosa: String, esito: bool, dettaglio := "") -> void:
	_prove += 1
	if esito:
		print("  ok   ", cosa)
	else:
		_errori += 1
		print("  NO   ", cosa, ("   (%s)" % dettaglio) if dettaglio != "" else "")


func _chiudi() -> void:
	print("\n%d prove, %d errori" % [_prove, _errori])
	quit(1 if _errori > 0 else 0)

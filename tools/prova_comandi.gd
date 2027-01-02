extends SceneTree

## Collaudo dei comandi per il pollice: muovere e mirare **insieme**.
##
## Perché esiste. Alla prima prova col dito vero, il 26/08/2026, la visuale
## saltava di colpo appena i due pollici lavoravano insieme; con un dito solo
## non succedeva mai. La causa non è nel gioco, è nel ponte dei tocchi della
## piattaforma web di Godot 4.7.2, letto riga per riga:
##
##   platform/web/js/libs/library_godot_input.js  →  passa `evt.changedTouches`,
##   cioè i soli tocchi cambiati in quell'evento, con identificativo e posizione
##   presi dallo stesso posto `i` dell'elenco.
##
##   platform/web/display_server_web.cpp, `_touch_callback` →
##       ev->set_index(touch_event.identifier[i]);   // l'indice è il DITO
##       Point2 &prev = ds->touches[i];              // la memoria è il POSTO
##       ev->set_relative(ev->get_position() - prev);
##
## L'indice dell'evento è l'identificativo del dito, ma la posizione precedente
## è tenuta per posto nell'elenco. Con un dito solo i due coincidono sempre.
## Con due dita si incrociano: il pollice destro riceve uno scarto misurato
## contro l'ultima posizione del **sinistro**, cioè mezzo schermo in un
## fotogramma solo. Da qui il salto della visuale — e anche il colpo che non
## parte più, perché mezzo schermo di scarto conta come trascinamento.
##
## Il rimedio non tocca il motore: `comandi.gd` non si fida più di
## `evento.relative` e lo scarto se lo calcola da sé, tenendo l'ultima
## posizione **per dito** — che l'indice, quello, è giusto.
##
## Questo collaudo riproduce il ponte web difetto compreso (`MotoreWeb`), così
## la prova gira sul PC senza telefono e senza browser.
##
## In coda **la parola grande** (tappa 14, blocco F): quali annunci lo diventano, e che sta nel suo posto —
## sotto l'orologio, sopra il mirino, mai su un tasto. E la Visiera (tappa 20, C1): il fuoco che si riempie, la
## pausa che ferma tutto e chiede prima di uscire, mano sinistra e bottoni grandi, record e parole della fine.
##
## E **si mira anche trascinando dai bottoni** (tappa 20): coi tocchi veri del motore, quindi col finto mouse che il telefono
## ci mette davanti, e con lo scarto sbagliato del browser. Ogni gesto si conta dopo ogni evento: una volta, non due.
##
## Uso:  godot --headless --path . -s tools/prova_comandi.gd


## Il ponte tocchi della piattaforma web di Godot 4.7.2, riprodotto fedelmente:
## la memoria della posizione precedente sta nel POSTO dell'evento, mentre
## l'indice dell'evento è l'identificativo del DITO.
class MotoreWeb:
	const GIU := 0
	const SU := 1
	const MUOVE := 2

	var _posto: Array[Vector2] = []

	func _init() -> void:
		_posto.resize(32)
		_posto.fill(Vector2.ZERO)

	## `cambiati` è [[identificativo, posizione], ...]: i soli tocchi cambiati
	## in questo evento, come `evt.changedTouches` del browser.
	func eventi(tipo: int, cambiati: Array) -> Array:
		var fuori := []
		for i in cambiati.size():
			var dito: int = cambiati[i][0]
			var punto: Vector2 = cambiati[i][1]
			if tipo == MUOVE:
				var mossa := InputEventScreenDrag.new()
				mossa.index = dito
				mossa.position = punto
				mossa.relative = punto - _posto[i]
				_posto[i] = punto
				fuori.append(mossa)
			else:
				var tocco := InputEventScreenTouch.new()
				tocco.index = dito
				tocco.position = punto
				tocco.pressed = tipo == GIU
				_posto[i] = punto
				fuori.append(tocco)
		return fuori


const SINISTRO := 4      ## identificativi come li dà Safari: numeri qualunque
const DESTRO := 17

var _errori := 0
var _prove := 0
var _comandi: Comandi
var _web: MotoreWeb
var _scarto_visto := Vector2.ZERO   ## l'ultimo scarto che il motore ha dato al destro


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	# **Queste prove parlano di «Un colpo alla volta»** (tappa 26): il colpo che parte quando il dito si alza. La raffica, che parte quando
	# scende, ha le sue: `prova_sparo`. Con un file suo: la scelta del PC non si tocca.
	Preferenze.usa("user://prova_comandi_%d.cfg" % OS.get_process_id())
	Preferenze.ricomincia()
	Preferenze.scrivi("sparo", "uno")
	_comandi = Comandi.new()
	root.add_child(_comandi)
	await process_frame
	await process_frame

	var schermo := root.get_visible_rect().size
	_conta("lo schermo ha una larghezza", schermo.x > 0.0, str(schermo))
	if schermo.x <= 0.0:
		_chiudi()
		return

	var sx := Vector2(schermo.x * 0.16, schermo.y * 0.70)   # metà sinistra: la leva
	var dx := Vector2(schermo.x * 0.78, schermo.y * 0.50)   # metà destra: la mira
	var lontananza := dx.x - sx.x

	_premessa_i_due_lati(sx, dx)
	_due_pollici_insieme(sx, dx, lontananza)
	_stesso_evento_ordine_invertito(sx, dx, lontananza)
	_sinistro_che_si_stacca(sx, dx, lontananza)
	_un_dito_solo(dx)
	_il_colpo_mentre_ci_si_muove(sx, dx)
	_destro_che_sconfina(sx, dx, schermo)
	await _la_parola_grande()
	await _il_tasto_della_schivata()
	await _il_fuoco_si_riempie()
	await _si_mira_dai_bottoni()
	await _il_finto_mouse_non_gioca()
	await _fuori_per_un_secondo()
	await _la_pausa()
	await _le_preferenze()
	_le_parole_della_fine()
	_le_righe_ci_stanno()
	await _la_schermata_della_fine()

	_chiudi()


## Premessa di tutto il resto: i due lati dello schermo fanno cose diverse.
## Se cadesse questa, ogni prova qui sotto passerebbe per il motivo sbagliato.
func _premessa_i_due_lati(sx: Vector2, dx: Vector2) -> void:
	_apri()
	_manda(MotoreWeb.GIU, [[SINISTRO, sx]])
	_manda(MotoreWeb.MUOVE, [[SINISTRO, sx + Vector2(50, 0)]])
	_conta("il pollice sinistro muove la leva", _comandi.movimento().length() > 0.1,
			str(_comandi.movimento()))
	_conta("il pollice sinistro non mira", _comandi.mira_consumata() == Vector2.ZERO)
	_chiudi_dita(sx, dx)

	_apri()
	_manda(MotoreWeb.GIU, [[DESTRO, dx]])
	_manda(MotoreWeb.MUOVE, [[DESTRO, dx + Vector2(40, 0)]])
	_conta("il pollice destro mira", _comandi.mira_consumata().length() > 0.0)
	_conta("il pollice destro non muove la leva", _comandi.movimento() == Vector2.ZERO,
			str(_comandi.movimento()))
	_chiudi_dita(sx, dx)


## Il caso vero: si tiene la leva col sinistro e si mira col destro, a turno.
func _due_pollici_insieme(sx: Vector2, dx: Vector2, lontananza: float) -> void:
	_apri()
	_manda(MotoreWeb.GIU, [[SINISTRO, sx]])
	_manda(MotoreWeb.GIU, [[DESTRO, dx]])
	_comandi.mira_consumata()

	# Dieci giri alternati: il sinistro spinge la leva, il destro mira piano.
	var mirato := Vector2.ZERO
	var punta_sx := sx
	var punta_dx := dx
	for giro in 10:
		punta_sx += Vector2(3, -2)
		_manda(MotoreWeb.MUOVE, [[SINISTRO, punta_sx]])
		var passo := Vector2(8, -4)
		punta_dx += passo
		mirato += passo
		_manda(MotoreWeb.MUOVE, [[DESTRO, punta_dx]])

	# Controprova della premessa (lezione 19): il difetto del motore si è
	# davvero realizzato, cioè l'ultimo scarto ricevuto è mezzo schermo invece
	# dei nove pixel che il dito ha percorso. Se questo non succedesse, la
	# prova qui sotto non starebbe misurando niente.
	_conta("il motore web dà davvero lo scarto dell'altro dito",
			_scarto_visto.length() > lontananza * 0.5,
			"scarto ricevuto: %.1f px, dito mosso: 8,9 px" % _scarto_visto.length())

	var atteso := mirato * Comandi.SENSIBILITA
	var letto := _comandi.mira_consumata()
	_conta("la mira segue solo il pollice destro",
			letto.distance_to(atteso) < 0.0005,
			"letto %s, atteso %s" % [letto, atteso])
	_chiudi_dita(sx, dx)


## Tutti e due i pollici nello stesso evento, e l'ordine dell'elenco che cambia
## fra un evento e l'altro: il browser non garantisce nessun ordine.
func _stesso_evento_ordine_invertito(sx: Vector2, dx: Vector2, lontananza: float) -> void:
	_apri()
	_manda(MotoreWeb.GIU, [[SINISTRO, sx]])
	_manda(MotoreWeb.GIU, [[DESTRO, dx]])
	_comandi.mira_consumata()

	var mirato := Vector2.ZERO
	var punta_sx := sx
	var punta_dx := dx
	for giro in 8:
		punta_sx += Vector2(2, 1)
		var passo := Vector2(-6, 3)
		punta_dx += passo
		mirato += passo
		if giro % 2 == 0:
			_manda(MotoreWeb.MUOVE, [[SINISTRO, punta_sx], [DESTRO, punta_dx]])
		else:
			_manda(MotoreWeb.MUOVE, [[DESTRO, punta_dx], [SINISTRO, punta_sx]])

	_conta("con l'ordine invertito il motore sbanda davvero",
			_scarto_visto.length() > lontananza * 0.5,
			"scarto ricevuto: %.1f px" % _scarto_visto.length())
	var atteso := mirato * Comandi.SENSIBILITA
	var letto := _comandi.mira_consumata()
	_conta("la mira regge anche quando i due arrivano insieme",
			letto.distance_to(atteso) < 0.0005,
			"letto %s, atteso %s" % [letto, atteso])
	_chiudi_dita(sx, dx)


## Si molla la leva e si continua a mirare: il dito che si stacca lascia la sua
## posizione nel posto che poi toccherà al destro.
func _sinistro_che_si_stacca(sx: Vector2, dx: Vector2, lontananza: float) -> void:
	_apri()
	_manda(MotoreWeb.GIU, [[SINISTRO, sx]])
	_manda(MotoreWeb.GIU, [[DESTRO, dx]])
	_manda(MotoreWeb.SU, [[SINISTRO, sx]])
	_comandi.mira_consumata()

	var passo := Vector2(12, 6)
	_manda(MotoreWeb.MUOVE, [[DESTRO, dx + passo]])
	_conta("dopo il distacco il motore sbanda davvero",
			_scarto_visto.length() > lontananza * 0.5,
			"scarto ricevuto: %.1f px" % _scarto_visto.length())
	var atteso := passo * Comandi.SENSIBILITA
	var letto := _comandi.mira_consumata()
	_conta("la mira regge subito dopo aver mollato la leva",
			letto.distance_to(atteso) < 0.0005,
			"letto %s, atteso %s" % [letto, atteso])
	_chiudi_dita(sx, dx)


## Quello che già funzionava deve continuare a funzionare identico.
func _un_dito_solo(dx: Vector2) -> void:
	_apri()
	_manda(MotoreWeb.GIU, [[DESTRO, dx]])
	_comandi.mira_consumata()
	var mirato := Vector2.ZERO
	var punta := dx
	for giro in 6:
		var passo := Vector2(7, -3)
		punta += passo
		mirato += passo
		_manda(MotoreWeb.MUOVE, [[DESTRO, punta]])
	var atteso := mirato * Comandi.SENSIBILITA
	var letto := _comandi.mira_consumata()
	_conta("con un dito solo la mira è quella di sempre",
			letto.distance_to(atteso) < 0.0005,
			"letto %s, atteso %s" % [letto, atteso])
	_manda(MotoreWeb.SU, [[DESTRO, punta]])
	_comandi.fuoco_richiesto()


## L'altra faccia dello stesso difetto: mezzo schermo di scarto conta come
## trascinamento, e il tocco breve smette di sparare mentre ci si muove.
func _il_colpo_mentre_ci_si_muove(sx: Vector2, dx: Vector2) -> void:
	_apri()
	_manda(MotoreWeb.GIU, [[SINISTRO, sx]])
	_manda(MotoreWeb.GIU, [[DESTRO, dx]])
	_comandi.fuoco_richiesto()
	# La leva spinge, e intanto il pollice destro tocca e stacca quasi fermo:
	# due pixel di tremolio, ben sotto la soglia del trascinamento.
	_manda(MotoreWeb.MUOVE, [[SINISTRO, sx + Vector2(6, -4)]])
	_manda(MotoreWeb.MUOVE, [[DESTRO, dx + Vector2(2, 0)]])
	_manda(MotoreWeb.SU, [[DESTRO, dx + Vector2(2, 0)]])
	_conta("il colpo parte anche mentre ci si muove", _comandi.fuoco_richiesto())
	_chiudi_dita(sx, dx)


## Un pollice partito a destra che sconfina nella metà sinistra resta la mira:
## il canale segue il dito, non la metà dello schermo.
func _destro_che_sconfina(sx: Vector2, dx: Vector2, schermo: Vector2) -> void:
	_apri()
	_manda(MotoreWeb.GIU, [[DESTRO, dx]])
	_comandi.mira_consumata()
	var oltre := Vector2(schermo.x * 0.30, dx.y)
	_manda(MotoreWeb.MUOVE, [[DESTRO, oltre]])
	var atteso := (oltre - dx) * Comandi.SENSIBILITA
	var letto := _comandi.mira_consumata()
	_conta("il pollice destro che sconfina continua a mirare",
			letto.distance_to(atteso) < 0.0005,
			"letto %s, atteso %s" % [letto, atteso])
	_conta("e non muove la leva", _comandi.movimento() == Vector2.ZERO,
			str(_comandi.movimento()))
	_chiudi_dita(sx, dx)


## **La parola grande** (tappa 14, blocco F; nella Visiera dalla tappa 20). Il sorpasso, i punti doppi presi da
## te e il traguardo sono una parola sola, enorme; tutto il resto è un annuncio. Sta fra l'orologio e il mirino,
## non tocca i tre in testa, il tuo posto e i tasti, e un'etichetta dei punti le passa sotto.
func _la_parola_grande() -> void:
	# Lo schermo del telefono in orizzontale: 854 × 390 punti, che la tela stira a 1576 × 720.
	# Senza schermo la finestra di prova è un quadrato, e il mirino starebbe a metà di 1280.
	root.size = Vector2i(854, 390)
	await process_frame
	await process_frame
	var schermo := root.get_visible_rect().size
	_conta("la tela del telefono è alta 720", is_equal_approx(schermo.y, 720.0), str(schermo))
	# Come in partita: orologio, posto, classifica, e una camera che guarda avanti.
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.make_current()
	_comandi.modalita_partita("2:59", 1, 0)
	_comandi.classifica([{"posizione": 1, "nome": "TU", "punti": 25, "tu": true},
			{"posizione": 2, "nome": "BRACE", "punti": 0}, {"posizione": 3, "nome": "QUARZO", "punti": 0}])
	await process_frame
	await process_frame

	_comandi.annuncia("TI HA COLPITO BRACE")
	_conta("un annuncio qualunque resta un annuncio, senza parola grande", _comandi.testo_parola() == ""
			and _comandi.testo_annunciato() == "TI HA COLPITO BRACE", _comandi.testo_parola())
	_comandi.annuncia("SEI PRIMO!", "75 PUNTI")
	_conta("«SEI PRIMO!» è una parola grande, e il testo annunciato lo dice: lo leggono i collaudi e il pilota",
			_comandi.testo_parola() == "SEI PRIMO!" and _comandi.testo_annunciato() == "SEI PRIMO!", _comandi.testo_parola())
	_comandi.annuncia("NON SEI PIÙ PRIMO")
	_conta("un annuncio nuovo spegne la parola: due scritte non si coprono",
			_comandi.testo_parola() == "" and _comandi.testo_annunciato() == "NON SEI PIÙ PRIMO", _comandi.testo_parola())
	_comandi.potenziamenti([{"testo": "Punti doppi 15", "colore": Color(1.0, 0.80, 0.26)}])
	_comandi.annuncia("PUNTI DOPPI!", "Ogni colpo vale il doppio")
	_conta("i punti doppi presi da te sono una parola grande", _comandi.testo_parola() == "PUNTI DOPPI!",
			_comandi.testo_parola())
	# La parola è entrata: tre decimi dopo.
	await create_timer(0.3).timeout
	await process_frame

	var ingombro := _comandi.ingombro_della_parola()
	# L'orologio con la sua doppia riga finisce a 57 punti su 402, i potenziamenti a 78; il tuo posto comincia a 640,
	# i tre in testa finiscono a 226 e a 82 (`misure-A.md`).
	var u := schermo.y / Visiera.ALTO
	# Il mirino con le tacche del colpo a segno aperte: quarantadue punti dal centro.
	var mirino := Rect2(schermo * 0.5 - Vector2(42, 42), Vector2(84, 84))
	_conta("la parola e la sua riga stanno sotto l'orologio e i potenziamenti, e sopra il mirino",
			ingombro.position.y >= 78.0 * u and ingombro.end.y <= mirino.position.y
			and ingombro.position.x >= 0.0 and ingombro.end.x <= schermo.x,
			"ingombro %s, potenziamenti fino a %.0f, mirino da %.0f" % [ingombro, 78.0 * u, mirino.position.y])
	var toccati := ""
	if ingombro.intersects(Rect2(62.0 * u, 0, 164.0 * u, 82.0 * u)) \
			or ingombro.intersects(Rect2(schermo.x - 234.0 * u, 0, 172.0 * u, 50.0 * u)):
		toccati += " la fascia alta"
	for figlio in _comandi.get_children():
		if figlio is Button and (figlio as Button).visible \
				and (figlio as Button).get_global_rect().intersects(ingombro):
			toccati += " tasto %s" % String(figlio.get_meta("nome", (figlio as Button).text))
	_conta("non toccano i tre in testa, il tuo posto e i tasti", toccati == "", toccati)

	# Un colpo a segno nello stesso istante: l'etichetta dei punti nascerebbe dove sta la
	# parola. Il punto del mondo è scelto perché cada lì, novanta punti sopra il centro.
	var punto := camera.project_position(schermo * 0.5 - Vector2(0, 90), 10.0)
	_comandi.punti_dal_mondo(punto, 25, 0)
	# Un quarto di secondo: l'etichetta nasce grande una volta e mezza, e si misura
	# quando è tornata alla sua misura.
	await create_timer(0.25).timeout
	await process_frame
	var etichetta: Label = ((_comandi.get("_etichette_volanti") as Array)[0] as Dictionary)["etichetta"]
	# Le lettere, senza l'aria che il carattere ha sopra e sotto.
	var sotto := etichetta.get_global_rect().grow_individual(0,
			-Comandi.ARIA_SOPRA * etichetta.get_theme_font_size("font_size"), 0,
			-Comandi.ARIA_SOPRA * etichetta.get_theme_font_size("font_size"))
	_conta("l'etichetta dei punti passa sotto la parola, e resta sopra il mirino",
			etichetta.visible and sotto.position.y >= ingombro.end.y - 0.5
			and sotto.end.y <= schermo.y * 0.5 - 20.0,
			"etichetta da %.0f a %.0f, striscia fino a %.0f" % [sotto.position.y, sotto.end.y, ingombro.end.y])
	# Controprova: senza la parola la stessa etichetta sta dove cade il colpo, cioè lì sopra.
	_comandi.annuncia("")
	_comandi.punti_dal_mondo(punto, 25, 0)
	var appena_nata: Label = ((_comandi.get("_etichette_volanti") as Array)[1] as Dictionary)["etichetta"]
	_conta("l'etichetta dei punti nasce già al suo posto, non nell'angolo dello schermo",
			appena_nata.get_global_rect().get_center().distance_to(schermo * 0.5 - Vector2(0, 90)) < 160.0,
			"centro %s" % appena_nata.get_global_rect().get_center())
	await create_timer(0.25).timeout
	await process_frame
	etichetta = ((_comandi.get("_etichette_volanti") as Array)[1] as Dictionary)["etichetta"]
	_conta("controprova: senza la parola la stessa etichetta sta nel suo posto, più in alto",
			etichetta.visible and etichetta.get_global_rect().position.y < ingombro.end.y - 20.0,
			"etichetta da %.0f" % etichetta.get_global_rect().position.y)

	# La parola finisce da sola, e con lei quello che l'annuncio dice.
	_comandi.annuncia("SEI PRIMO!")
	await create_timer(Comandi.DURATA_PAROLA + 0.2).timeout
	await process_frame
	_conta("dopo un secondo e mezzo la parola è finita, e l'annuncio con lei",
			_comandi.testo_parola() == "" and _comandi.testo_annunciato() == "",
			"parola «%s», annunciato «%s»" % [_comandi.testo_parola(), _comandi.testo_annunciato()])

	# La parola del podio è più grande, e sta ancora nello schermo e sotto l'orologio.
	_comandi.parola("HAI VINTO!", "325 punti", 3.6, true)
	await process_frame
	await process_frame
	var del_podio := _comandi.ingombro_della_parola()
	_conta("la parola del podio è più grande, sta nello schermo e sotto l'orologio",
			del_podio.size.y > ingombro.size.y and del_podio.position.y >= 57.0 * u
			and del_podio.position.x >= 0.0 and del_podio.end.x <= schermo.x,
			"ingombro %s" % del_podio)

	# La festa spegne mirino e tasti, e riaccende solo quelli che aveva spento lei.
	var fuoco: Button = null
	var visuale: Button = null
	for figlio in _comandi.get_children():
		if figlio is Button and String(figlio.get_meta("nome", "")) == "FUOCO":
			fuoco = figlio
		elif figlio is Button and (figlio as Button).text == "VISUALE":
			visuale = figlio
	var disegno := _comandi.get("_disegno") as Control
	_comandi.festa(true)
	_conta("alla festa del podio mirino e tasti si spengono, la parola resta",
			not fuoco.visible and not disegno.visible and _comandi.testo_parola() == "HAI VINTO!",
			"fuoco %s, mirino %s, parola «%s»" % [fuoco.visible, disegno.visible, _comandi.testo_parola()])
	_comandi.festa(false)
	_conta("finita, tornano; e un tasto che era spento prima resta spento (controprova)",
			fuoco.visible and disegno.visible and not visuale.visible,
			"fuoco %s, mirino %s, visuale %s" % [fuoco.visible, disegno.visible, visuale.visible])
	_comandi.parola("")

	# I nomi sopra le teste: un'etichetta dei punti che ci passerebbe sopra li fa tacere,
	# anche quando non sono di chi è stato colpito (QUARZO accanto a BRACE, fogli e3 ed f1
	# della tappa 14). Un avversario fermo dodici metri avanti, col nome vicino al centro.
	_comandi.annuncia("")
	var vicino := Avversario.crea(root, camera.project_position(schermo * 0.5, 12.0) - Vector3(0, 1.0, 0),
			1, "QUARZO")
	vicino.set_physics_process(false)
	await process_frame
	await process_frame
	var nome := vicino.rettangolo_del_nome(camera)
	_conta("il nome sopra la testa ha il suo posto sullo schermo, vicino al centro",
			nome.has_area() and nome.get_center().distance_to(schermo * 0.5) < 200.0
			and nome.size.x < 300.0, str(nome))
	_conta("senza scritte attorno il nome non tace", float(vicino.get("_nome_zitto")) <= 0.0,
			"tace ancora per %.2f s" % float(vicino.get("_nome_zitto")))
	var targhetta := vicino.get("_targhetta") as Label3D
	_comandi.punti_dal_mondo(targhetta.global_position, 25, 0)
	await process_frame
	await process_frame
	_conta("un'etichetta dei punti che gli passa sopra lo fa tacere",
			float(vicino.get("_nome_zitto")) > 0.0 and not targhetta.visible,
			"tace per %.2f s, visibile %s" % [float(vicino.get("_nome_zitto")), targhetta.visible])
	await create_timer(Comandi.VITA_ETICHETTA + 0.25).timeout
	await process_frame
	_conta("finita l'etichetta, il nome torna", float(vicino.get("_nome_zitto")) <= 0.0,
			"tace ancora per %.2f s" % float(vicino.get("_nome_zitto")))
	# Controprova: un'etichetta dall'altra parte dello schermo non lo tocca.
	_comandi.punti_dal_mondo(camera.project_position(Vector2(schermo.x * 0.12, schermo.y * 0.3), 12.0), 25, 0)
	await process_frame
	await process_frame
	_conta("controprova: un'etichetta lontana non zittisce il nome",
			float(vicino.get("_nome_zitto")) <= 0.0,
			"tace per %.2f s" % float(vicino.get("_nome_zitto")))
	vicino.queue_free()
	camera.queue_free()


## **Il tasto della schivata** (tappa 15, blocco B), a misura di telefono: tondo come gli
## altri, non ne tocca nessuno, scatta quando il dito scende, e quando torna pronto fa un guizzo.
func _il_tasto_della_schivata() -> void:
	_comandi.lancia(true, Color.RED)
	await process_frame
	await process_frame
	var schermo := root.get_visible_rect().size
	var tondi := {}
	for figlio in _comandi.get_children():
		if figlio is Button and (figlio as Button).visible:
			var nome := "LANCIA" if figlio.has_meta("lancia") else String(figlio.get_meta("nome", ""))
			if nome in ["FUOCO", "SALTA", "LANCIA", "SCHIVATA"]:
				tondi[nome] = figlio
	_conta("in partita ci sono i quattro tasti tondi", tondi.size() == 4, str(tondi.keys()))
	# Il pollice destro gira la visuale: più in dentro di così i tasti si premono senza volere (26/12/2026, detto da Ludovico).
	var in_dentro := PackedStringArray()
	var limiti := {"FUOCO": Vector2(70, 70), "SALTA": Vector2(170, 60), "SCHIVATA": Vector2(145, 125), "LANCIA": Vector2(70, 160)}
	for voce: String in limiti:
		var limite: Vector2 = limiti[voce]
		var posto: Vector2 = TastiVisiera.POSTI[voce][0]
		if posto.x > limite.x or posto.y > limite.y:
			in_dentro.append("%s %s" % [voce, posto])
	_conta("i tasti stanno nell'angolo del pollice, non dove gira la visuale", in_dentro.is_empty(), ", ".join(in_dentro))
	if tondi.size() < 4:
		return
	var suo := (tondi["SCHIVATA"] as Button).get_global_rect()
	var stretto := ""
	for nome: String in ["FUOCO", "SALTA", "LANCIA"]:
		var altro := (tondi[nome] as Button).get_global_rect()
		var raggio := altro.size.x * 0.5
		var aria := suo.get_center().distance_to(altro.get_center()) - suo.size.x * 0.5 - raggio
		if aria < 6.0:
			stretto += " %s a %.0f" % [nome, aria]
	_conta("il tasto della schivata non tocca FUOCO, SALTA e LANCIA", stretto == "", stretto)
	_conta("e sta tutto nella metà destra dello schermo",
			suo.position.x > schermo.x * 0.5 and Rect2(Vector2.ZERO, schermo).encloses(suo), str(suo))

	_comandi.schivata_richiesta()
	var giu := InputEventScreenTouch.new()
	giu.index = 5
	giu.position = suo.get_center() * Vector2(root.size) / schermo
	giu.pressed = true
	Input.parse_input_event(giu)
	await process_frame
	await process_frame
	_conta("scatta quando il dito scende", _comandi.schivata_richiesta())
	_conta("una volta sola", not _comandi.schivata_richiesta())
	var su := giu.duplicate() as InputEventScreenTouch
	su.pressed = false
	Input.parse_input_event(su)
	await process_frame
	await process_frame
	_conta("e non un'altra volta quando si alza", not _comandi.schivata_richiesta())
	# Fra lo sparo e la schivata, fuori dal tondo che si vede: lì il dito che spara non deve farla scattare. E in mezzo al tondo sì.
	var fuoco := (tondi["FUOCO"] as Button).get_global_rect()
	var angolo := Vector2(suo.position.x if fuoco.get_center().x < suo.get_center().x else suo.end.x, suo.end.y)
	var verso := (angolo - suo.get_center()) * 0.94
	var bordo := (fuoco.get_center() - suo.get_center()).normalized() * suo.size.x * 0.46
	for prova: Array in [["nell'angolo verso lo sparo, fuori dal tondo, non scatta", verso, false], ["sul bordo del tondo scatta", bordo, true]]:
		_comandi.schivata_richiesta()
		var tocco := giu.duplicate() as InputEventScreenTouch
		tocco.position = (suo.get_center() + (prova[1] as Vector2)) * Vector2(root.size) / schermo
		Input.parse_input_event(tocco)
		await process_frame
		await process_frame
		_conta(prova[0], _comandi.schivata_richiesta() == prova[2], str(prova[1]))
		var alzato := tocco.duplicate() as InputEventScreenTouch
		alzato.pressed = false
		Input.parse_input_event(alzato)
		await process_frame
		await process_frame
	_comandi.fuoco_richiesto()

	var tasto: Button = tondi["SCHIVATA"]
	_comandi.ricarica_schivata(0.9)
	var in_ricarica := float(_comandi.get("_guizzo_schivata"))
	_comandi.ricarica_schivata(0.0)
	var guizzo := float(_comandi.get("_guizzo_schivata"))
	_conta("tornato pronto fa un guizzo, in ricarica no", in_ricarica <= 0.0 and guizzo > 0.0,
			"in ricarica %.2f, pronto %.2f" % [in_ricarica, guizzo])
	await create_timer(0.3).timeout
	await process_frame
	_conta("finito il guizzo torna alla sua misura", tasto.scale.is_equal_approx(Vector2.ONE), str(tasto.scale))
	_comandi.lancia(false)


## **Il fuoco tenuto premuto dà un segnale subito** (tappa 20, C1), e lo sparo resta al rilascio.
func _il_fuoco_si_riempie() -> void:
	var fuoco := _comandi.get("_tasto_fuoco") as Button
	_comandi.fuoco_richiesto()
	var tocco := InputEventScreenTouch.new()
	tocco.index = 6
	tocco.position = fuoco.get_global_rect().get_center() * Vector2(root.size) / root.get_visible_rect().size
	tocco.pressed = true
	Input.parse_input_event(tocco)
	await create_timer(0.12).timeout
	await process_frame
	var a_meta := _comandi.carica_del_fuoco()
	_conta("tenendo premuto il fuoco si riempie subito, e il colpo non è ancora partito",
			a_meta > 0.0 and not _comandi.fuoco_richiesto(), "pieno a %.2f" % a_meta)
	var via := tocco.duplicate() as InputEventScreenTouch
	via.pressed = false
	Input.parse_input_event(via)
	await process_frame
	await process_frame
	await process_frame
	_conta("lasciandolo parte il colpo, e il bottone si svuota", _comandi.fuoco_richiesto()
			and _comandi.carica_del_fuoco() == 0.0, "pieno a %.2f" % _comandi.carica_del_fuoco())


## Quello che i comandi hanno chiesto al gioco finora, contato dopo ogni evento come farebbe chi gioca.
var _chiesto := {}


func _azzera_il_chiesto() -> void:
	_apri()
	_leggi_il_chiesto()
	_chiesto = {"mira": Vector2.ZERO, "colpi": 0, "salti": 0, "schivate": 0, "lanci": 0}


func _leggi_il_chiesto() -> void:
	_chiesto["mira"] = Vector2(_chiesto.get("mira", Vector2.ZERO)) + _comandi.mira_consumata()
	for voce: Array in [["colpi", _comandi.fuoco_richiesto()], ["salti", _comandi.salto_richiesto()],
			["schivate", _comandi.schivata_richiesta()]]:
		_chiesto[voce[0]] = int(_chiesto.get(voce[0], 0)) + int(voce[1])


## Un tocco vero: passa dal motore, col finto mouse, i bottoni e lo scarto sbagliato del browser. `punto` è sulla tela.
func _dal_motore(tipo: int, dito: int, punto: Vector2, annullato := false) -> void:
	for evento: InputEvent in _web.eventi(tipo, [[dito, punto * Vector2(root.size) / root.get_visible_rect().size]]):
		if annullato:
			(evento as InputEventScreenTouch).canceled = true
		Input.parse_input_event(evento)
	for i in 2:
		await process_frame
		if not paused:
			_leggi_il_chiesto()


func _ha_girato(quanto: Vector2) -> bool:
	return Vector2(_chiesto["mira"]).distance_to(quanto * float(_comandi.get("_sensibilita"))) < 0.002


## **Si mira anche trascinando dai bottoni** (tappa 20). Ludovico, 26/12/2026: «Premevo sia per girare che per mirare»: se
## il dito partiva sopra un bottone la visuale restava ferma.
func _si_mira_dai_bottoni() -> void:
	var lanci := [0]
	_comandi.lancio_richiesto.connect(func() -> void: lanci[0] += 1)
	_comandi.lancia(true, Color.RED)
	await process_frame
	await process_frame
	var schermo := root.get_visible_rect().size
	var libero := Vector2(schermo.x * 0.62, schermo.y * 0.4)
	var leva := Vector2(schermo.x * 0.15, schermo.y * 0.72)
	var passo := Vector2(-90, -40)
	var centro := {}
	for figlio in _comandi.get_children():
		if figlio is Button and (figlio as Button).visible:
			centro[String(figlio.get_meta("nome", ""))] = (figlio as Button).get_global_rect().get_center()
	var fuoco: Vector2 = centro["FUOCO"]

	# Quanto gira la stessa strisciata sullo schermo libero: è il metro di tutte le altre.
	_azzera_il_chiesto()
	await _dal_motore(MotoreWeb.GIU, DESTRO, libero)
	for i in 4:
		await _dal_motore(MotoreWeb.MUOVE, DESTRO, libero + passo * (i + 1))
	await _dal_motore(MotoreWeb.SU, DESTRO, libero + passo * 4)
	var metro: Vector2 = _chiesto["mira"]
	_conta("premessa: sullo schermo libero la strisciata gira la visuale, e non è un colpo", metro.length() > 0.5
			and _ha_girato(passo * 4) and _chiesto["colpi"] == 0, str(_chiesto))

	# Il fuoco: prima da solo, poi con l'altro pollice sulla leva (allora il finto mouse è della leva).
	for con_la_leva: bool in [false, true]:
		var come := "correndo" if con_la_leva else "da fermi"
		_azzera_il_chiesto()
		if con_la_leva:
			await _dal_motore(MotoreWeb.GIU, SINISTRO, leva)
			await _dal_motore(MotoreWeb.MUOVE, SINISTRO, leva + Vector2(0, -90))
		await _dal_motore(MotoreWeb.GIU, DESTRO, fuoco)
		await _dal_motore(MotoreWeb.MUOVE, DESTRO, fuoco + passo)
		if con_la_leva:
			await _dal_motore(MotoreWeb.MUOVE, SINISTRO, leva + Vector2(30, -90))
		for i in 3:
			await _dal_motore(MotoreWeb.MUOVE, DESTRO, fuoco + passo * (i + 2))
		await create_timer(0.1).timeout
		await process_frame
		_conta("trascinando dal fuoco, %s, la visuale gira come sullo schermo libero" % come,
				Vector2(_chiesto["mira"]).distance_to(metro) < 0.002, "%s contro %s" % [_chiesto["mira"], metro])
		_conta("fuori dal bottone il colpo resta in canna: pieno, e non è ancora partito", _comandi.carica_del_fuoco() > 0.2
				and _chiesto["colpi"] == 0, "pieno a %.2f, colpi %d" % [_comandi.carica_del_fuoco(), _chiesto["colpi"]])
		await _dal_motore(MotoreWeb.SU, DESTRO, fuoco + passo * 4)
		await process_frame
		_conta("alzando il dito, %s, parte un colpo solo, anche se è uscito dal bottone" % come, _chiesto["colpi"] == 1
				and _comandi.carica_del_fuoco() == 0.0 and _chiesto["salti"] + _chiesto["schivate"] == 0, str(_chiesto))
		if con_la_leva:
			_conta("e la leva non se n'è accorta", _comandi.movimento().y < -0.8, str(_comandi.movimento()))
			await _dal_motore(MotoreWeb.SU, SINISTRO, leva)
		await _dal_motore(MotoreWeb.GIU, DESTRO, fuoco)
		await _dal_motore(MotoreWeb.SU, DESTRO, fuoco)
		_conta("e un tocco fermo ne fa partire un altro, uno solo", _chiesto["colpi"] == 2, str(_chiesto["colpi"]))

	# L'ultima strisciata e il dito che si alza, tutto fra due letture del gioco: la mira c'è già quando parte il colpo.
	_azzera_il_chiesto()
	await _dal_motore(MotoreWeb.GIU, DESTRO, fuoco)
	var k := Vector2(root.size) / schermo
	for evento: InputEvent in _web.eventi(MotoreWeb.MUOVE, [[DESTRO, (fuoco + passo) * k]]) + _web.eventi(MotoreWeb.SU, [[DESTRO, (fuoco + passo) * k]]):
		Input.parse_input_event(evento)
	Input.flush_buffered_events()
	_conta("il colpo parte dove si sta mirando alzando il dito", _comandi.get("_mira") != Vector2.ZERO and bool(_comandi.get("_fuoco")))
	await process_frame

	# Gli altri tre: fanno la loro cosa una volta, e trascinando girano la visuale.
	for prova: Array in [["SALTA", "salti"], ["SCHIVATA", "schivate"], ["LANCIA", "lanci"]]:
		var da: Vector2 = centro[prova[0]]
		_azzera_il_chiesto()
		lanci[0] = 0
		await _dal_motore(MotoreWeb.GIU, DESTRO, da)
		await _dal_motore(MotoreWeb.SU, DESTRO, da)
		_chiesto["lanci"] = lanci[0]
		var toccato := int(_chiesto[prova[1]])
		await _dal_motore(MotoreWeb.GIU, DESTRO, da)
		for i in 4:
			await _dal_motore(MotoreWeb.MUOVE, DESTRO, da + passo * (i + 1))
		await _dal_motore(MotoreWeb.SU, DESTRO, da + passo * 4)
		_chiesto["lanci"] = lanci[0]
		_conta("%s: toccato fa la sua cosa una volta, trascinando la rifà una volta e la visuale gira, e non è mai un colpo" % prova[0],
				toccato == 1 and _ha_girato(passo * 4) and _chiesto["colpi"] == 0 and int(_chiesto[prova[1]]) == 2, str(_chiesto))

	# La palla si lancia alzando il dito, dopo aver mirato: non prima, e non se il telefono si riprende il tocco o si è fuori.
	lanci[0] = 0
	await _dal_motore(MotoreWeb.GIU, DESTRO, centro["LANCIA"])
	await _dal_motore(MotoreWeb.MUOVE, DESTRO, centro["LANCIA"] + passo * 3)
	var mentre: int = lanci[0]
	await _dal_motore(MotoreWeb.SU, DESTRO, centro["LANCIA"] + passo * 3)
	var alzato: int = lanci[0]
	await _dal_motore(MotoreWeb.GIU, DESTRO, centro["LANCIA"])
	await _dal_motore(MotoreWeb.SU, DESTRO, centro["LANCIA"], true)
	_conta("LANCIA: la palla parte alzando il dito, una volta sola, e un tocco annullato non la lancia", mentre == 0 and alzato == 1
			and lanci[0] == 1, "%d, %d, %d" % [mentre, alzato, lanci[0]])

	# Correndo il dito sul bottone è il secondo, e il motore gliela racconta in un altro ordine: prima il dito, poi «giù», senza finto mouse. Fino al
	# 30/12/2026 lì «LANCIA» partiva due volte, e chi ne portava due le buttava tutte e due (trovato con la raffica: un tocco, due dardi).
	lanci[0] = 0
	await _dal_motore(MotoreWeb.GIU, SINISTRO, leva)
	await _dal_motore(MotoreWeb.GIU, DESTRO, centro["LANCIA"])
	await _dal_motore(MotoreWeb.SU, DESTRO, centro["LANCIA"])
	await _dal_motore(MotoreWeb.SU, SINISTRO, leva)
	_conta("LANCIA, con l'altro pollice sulla leva: una palla sola", lanci[0] == 1, "%d" % lanci[0])

	# Un dito alla volta comanda la mira.
	_azzera_il_chiesto()
	await _dal_motore(MotoreWeb.GIU, DESTRO, libero)
	await _dal_motore(MotoreWeb.MUOVE, DESTRO, libero + passo)
	await _dal_motore(MotoreWeb.GIU, SINISTRO, fuoco)
	await _dal_motore(MotoreWeb.MUOVE, SINISTRO, fuoco + passo * 3)
	await _dal_motore(MotoreWeb.MUOVE, DESTRO, libero + passo * 2)
	await _dal_motore(MotoreWeb.SU, SINISTRO, fuoco + passo * 3)
	await _dal_motore(MotoreWeb.MUOVE, DESTRO, libero + passo * 3)
	_conta("un dito mira già: il secondo sul fuoco spara, e la mira resta al primo", _ha_girato(passo * 3)
			and _chiesto["colpi"] == 1, str(_chiesto))
	await _dal_motore(MotoreWeb.SU, DESTRO, libero + passo * 3)
	_azzera_il_chiesto()
	await _dal_motore(MotoreWeb.GIU, DESTRO, fuoco)
	await _dal_motore(MotoreWeb.GIU, SINISTRO, libero)
	await _dal_motore(MotoreWeb.MUOVE, SINISTRO, libero + passo * 2)
	await _dal_motore(MotoreWeb.MUOVE, DESTRO, fuoco + passo)
	await _dal_motore(MotoreWeb.SU, SINISTRO, libero + passo * 2)
	await _dal_motore(MotoreWeb.SU, DESTRO, fuoco + passo)
	_conta("e se il primo è quello sul fuoco, la mira è la sua", _ha_girato(passo) and _chiesto["colpi"] == 1, str(_chiesto))

	# Un tocco che il telefono si riprende (una notifica, una chiamata) non è un colpo; il mouse del PC sì, uno.
	for con_la_leva: bool in [false, true]:
		_azzera_il_chiesto()
		if con_la_leva:
			await _dal_motore(MotoreWeb.GIU, SINISTRO, leva)
		await _dal_motore(MotoreWeb.GIU, DESTRO, fuoco)
		await _dal_motore(MotoreWeb.MUOVE, DESTRO, fuoco + Vector2(-10, 0))
		await _dal_motore(MotoreWeb.SU, DESTRO, fuoco + Vector2(-10, 0), true)
		if con_la_leva:
			await _dal_motore(MotoreWeb.SU, SINISTRO, leva)
		_conta("un tocco annullato dal telefono non spara%s" % (" (correndo)" if con_la_leva else ""),
				_chiesto["colpi"] == 0 and _ha_girato(Vector2(-10, 0)), str(_chiesto))
	_azzera_il_chiesto()
	for giu: bool in [true, false]:
		var clic := InputEventMouseButton.new()
		clic.button_index = MOUSE_BUTTON_LEFT
		clic.position = fuoco * k
		clic.global_position = clic.position
		clic.pressed = giu
		Input.parse_input_event(clic)
		await process_frame
		_leggi_il_chiesto()
	_conta("col mouse vero, sul PC, il fuoco spara ancora, una volta", _chiesto["colpi"] == 1, str(_chiesto))

	_azzera_il_chiesto()
	await _dal_motore(MotoreWeb.GIU, 91, fuoco)
	await _dal_motore(MotoreWeb.GIU, 92, fuoco)
	await _dal_motore(MotoreWeb.SU, 92, fuoco)
	_conta("se il telefono si perde l'alzata di un dito, il fuoco spara ancora col prossimo", _chiesto["colpi"] == 1, str(_chiesto))
	await _dal_motore(MotoreWeb.SU, 91, fuoco)

	await _il_colpo_in_canna_si_perde(fuoco, passo)
	await _dai_bottoni_in_ogni_mano(passo)
	_le_parole_del_gesto()
	await _le_scritte_fanno_posto()
	await _il_centro_libero()
	_comandi.lancia(false)


## Chi gioca col mouse già preso dal primo clic, come nel browser di un PC (senza schermo il motore non lo prende mai): segna quanto gira e
## quanto spara, e non fa altro.
class ColMousePreso extends Giocatore:
	var girato := Vector2.ZERO
	var colpi := 0

	func _col_mouse_preso() -> bool:
		return true

	func gira(orizzontale: float, verticale: float) -> void:
		girato += Vector2(orizzontale, verticale)

	func spara() -> bool:
		colpi += 1
		return true


## **Il finto mouse che accompagna ogni tocco non gioca** (27/12/2026), neanche dove il gioco non sa di essere su un telefono: un iPad si
## presenta come un Mac, un portatile può avere lo schermo che si tocca, e così era il telefono finto di un critico. Il pollice della leva
## girava la visuale di 115 gradi, e senza toccare il fuoco la partita finiva «0 su 59».
func _il_finto_mouse_non_gioca() -> void:
	var tu := ColMousePreso.new()
	root.add_child(tu)
	tu.set_process(false)
	tu.set_physics_process(false)
	var schermo := root.get_visible_rect().size
	var leva := Vector2(schermo.x * 0.15, schermo.y * 0.72)
	var libero := Vector2(schermo.x * 0.62, schermo.y * 0.4)
	await process_frame
	_conta("(la premessa: questo non si crede un telefono)", not Giocatore.a_pollice())
	# Prima il mouse vero: deve girare e sparare, o la prova di sotto non direbbe niente.
	var k := Vector2(root.size) / schermo
	var mossa := InputEventMouseMotion.new()
	mossa.position = libero * k
	mossa.relative = Vector2(12, 5)
	Input.parse_input_event(mossa)
	var clic := InputEventMouseButton.new()
	clic.button_index = MOUSE_BUTTON_LEFT
	clic.position = libero * k
	clic.pressed = true
	Input.parse_input_event(clic)
	await process_frame
	await process_frame
	_conta("il mouse vero gira la visuale e spara", tu.girato.length() > 0.01 and tu.colpi == 1, "%s, %d colpi" % [tu.girato, tu.colpi])
	clic = clic.duplicate()
	clic.pressed = false
	Input.parse_input_event(clic)
	await process_frame
	tu.girato = Vector2.ZERO
	tu.colpi = 0

	_azzera_il_chiesto()
	await _dal_motore(MotoreWeb.GIU, SINISTRO, leva)
	await _dal_motore(MotoreWeb.MUOVE, SINISTRO, leva + Vector2(0, -60))
	await _dal_motore(MotoreWeb.GIU, DESTRO, libero)
	await _dal_motore(MotoreWeb.MUOVE, DESTRO, libero + Vector2(60, 0))
	await _dal_motore(MotoreWeb.MUOVE, SINISTRO, leva + Vector2(60, 0))
	await _dal_motore(MotoreWeb.SU, DESTRO, libero + Vector2(60, 0))
	await _dal_motore(MotoreWeb.MUOVE, SINISTRO, leva + Vector2(0, -60))
	_conta("(la premessa: i pollici guidano ancora la leva e la mira)", _ha_girato(Vector2(60, 0)) and _comandi.movimento().y < -0.5,
			"%s, leva %s" % [_chiesto, _comandi.movimento()])
	await _dal_motore(MotoreWeb.SU, SINISTRO, leva)
	_conta("il finto mouse dei due pollici non gira la visuale", tu.girato == Vector2.ZERO, "%.0f gradi" % rad_to_deg(tu.girato.length()))
	_conta("e non spara: nessun colpo che nessuno ha tirato", tu.colpi == 0 and _chiesto["colpi"] == 0, "%d colpi" % tu.colpi)
	tu.queue_free()
	await process_frame


## Pausa, «FUORI!» e fine col dito giù sul fuoco: il colpo in canna si perde, e la mira non resta in coda. Il dito si alza
## prima di tornare in gioco, o dopo: in tutti e due i casi niente.
func _il_colpo_in_canna_si_perde(fuoco: Vector2, passo: Vector2) -> void:
	var casi := {
		"la pausa": [func() -> void: _comandi.metti_in_pausa(), func() -> void: _comandi.riprendi()],
		"FUORI!": [func() -> void: _comandi.fuori({"chi": "TORO", "come": "Rientri.", "vita": true, "per": 1.0}),
				func() -> void: _comandi.fuori({})],
		"la fine della partita": [func() -> void: _comandi.festa(true), func() -> void: _comandi.festa(false)],
	}
	for nome: String in casi:
		for alzato_prima: bool in [true, false]:
			_azzera_il_chiesto()
			await _dal_motore(MotoreWeb.GIU, DESTRO, fuoco)
			await _dal_motore(MotoreWeb.MUOVE, DESTRO, fuoco + passo)
			var girava := _ha_girato(passo)
			(casi[nome][0] as Callable).call()
			await _dal_motore(MotoreWeb.MUOVE, DESTRO, fuoco + passo * 2)
			if alzato_prima:
				await _dal_motore(MotoreWeb.SU, DESTRO, fuoco + passo * 2)
			(casi[nome][1] as Callable).call()
			await process_frame
			_leggi_il_chiesto()
			if not alzato_prima:
				await _dal_motore(MotoreWeb.SU, DESTRO, fuoco + passo * 2)
			_conta("%s col dito giù sul fuoco, alzato %s: niente colpo e niente mira in coda" % [nome,
					"intanto" if alzato_prima else "al ritorno"], girava and _ha_girato(passo) and _chiesto["colpi"] == 0
					and _comandi.carica_del_fuoco() == 0.0 and _comandi.get("_dito_destro") == -1,
					"%s, atteso %s, dito %d" % [_chiesto, passo * float(_comandi.get("_sensibilita")), _comandi.get("_dito_destro")])
	# Al rientro il pollice rimasto giù riprende a girare da dov'è: senza salto, e senza sparare.
	_azzera_il_chiesto()
	await _dal_motore(MotoreWeb.GIU, DESTRO, fuoco)
	_comandi.fuori({"chi": "TORO", "come": "Rientri.", "vita": true, "per": 1.0})
	await _dal_motore(MotoreWeb.MUOVE, DESTRO, fuoco + passo * 2)
	_comandi.fuori({})
	await _dal_motore(MotoreWeb.MUOVE, DESTRO, fuoco + passo * 3)
	await _dal_motore(MotoreWeb.SU, DESTRO, fuoco + passo * 3)
	_conta("e rientrati, il pollice rimasto giù gira ancora la visuale, senza sparare", _ha_girato(passo)
			and _chiesto["colpi"] == 0, str(_chiesto))
	# Quando un bottone sparisce sotto il dito il motore a volte lo dà per premuto (una volta su cinque, qui): non è un colpo.
	var lanci := [0]
	var conta_i_lanci := func() -> void: lanci[0] += 1
	_comandi.lancio_richiesto.connect(conta_i_lanci)
	for nome: String in ["_tasto_fuoco", "_lancia"]:
		var tasto: Button = _comandi.get(nome)
		_azzera_il_chiesto()
		lanci[0] = 0
		await _dal_motore(MotoreWeb.GIU, DESTRO, tasto.get_global_rect().get_center())
		_comandi.fuori({"chi": "TORO", "come": "Rientri.", "vita": true, "per": 1.0})
		tasto.pressed.emit()
		_leggi_il_chiesto()
		_comandi.fuori({})
		await _dal_motore(MotoreWeb.SU, DESTRO, tasto.get_global_rect().get_center())
		_leggi_il_chiesto()
		_conta("%s che sparisce sotto il dito non lascia niente in coda" % nome, _chiesto["colpi"] == 0 and lanci[0] == 0,
				"%s, lanci %d" % [_chiesto, lanci[0]])
	_comandi.lancio_richiesto.disconnect(conta_i_lanci)


## Con le due mani e le tre grandezze dei bottoni: si trascina dal fuoco verso il centro mentre l'altro pollice corre.
func _dai_bottoni_in_ogni_mano(passo: Vector2) -> void:
	var di_prima := Preferenze.file
	Preferenze.usa("user://prova_trascina.cfg")
	Preferenze.ricomincia()
	Preferenze.scrivi("sparo", "uno")
	var schermo := root.get_visible_rect().size
	var storti := PackedStringArray()
	for mano: String in ["destra", "sinistra"]:
		for grandi: String in ["piccoli", "normali", "grandi"]:
			Preferenze.scrivi("mano", mano)
			Preferenze.scrivi("bottoni", grandi)
			await process_frame
			await process_frame
			var verso := passo if mano == "destra" else Vector2(-passo.x, passo.y)
			var leva := Vector2(schermo.x * (0.15 if mano == "destra" else 0.85), schermo.y * 0.72)
			for nome: String in ["_tasto_fuoco", "_tasto_salta", "_tasto_schivata", "_lancia"]:
				var da := (_comandi.get(nome) as Button).get_global_rect().get_center()
				_azzera_il_chiesto()
				await _dal_motore(MotoreWeb.GIU, SINISTRO, leva)
				await _dal_motore(MotoreWeb.MUOVE, SINISTRO, leva + Vector2(0, -90))
				await _dal_motore(MotoreWeb.GIU, DESTRO, da)
				await _dal_motore(MotoreWeb.MUOVE, DESTRO, da + verso)
				await _dal_motore(MotoreWeb.MUOVE, DESTRO, da + verso * 2)
				var corre := _comandi.movimento().y < -0.8
				await _dal_motore(MotoreWeb.SU, DESTRO, da + verso * 2)
				await _dal_motore(MotoreWeb.SU, SINISTRO, leva)
				if not corre or not _ha_girato(verso * 2) or _chiesto["colpi"] != (1 if nome == "_tasto_fuoco" else 0):
					storti.append("%s, %s, %s: %s" % [mano, grandi, nome, _chiesto])
	_conta("vale con la destra e con la sinistra, coi bottoni piccoli, normali e grandi", storti.is_empty(), "\n        ".join(storti))
	Preferenze.ricomincia()
	Preferenze.usa(di_prima)
	Preferenze.applica()
	await process_frame
	await process_frame


## Una scritta grande non copre quello che si sta seguendo: si sposta sotto al mirino, una volta sola, e solo se lì è libero.
func _le_scritte_fanno_posto() -> void:
	var quadro: QuadroVisiera = _comandi.get("_quadro")
	# Fuori da uno scontro: le prove di prima hanno appena toccato il fuoco.
	await create_timer(2.2).timeout
	_comandi.annuncia("BANDIERA 3 PRESA!")
	var in_alto := quadro.ingombro()
	var numero := Rect2(in_alto.get_center(), Vector2.ZERO).grow(30.0)
	quadro.fai_posto([Rect2(in_alto.end + Vector2(200, 0), Vector2(20, 20))] as Array[Rect2])
	_conta("(controprova: se non copre niente resta dov'è)", quadro.ingombro() == in_alto)
	quadro.fai_posto([numero] as Array[Rect2])
	var in_basso := quadro.ingombro()
	var mirino := root.get_visible_rect().size * 0.5
	_conta("una scritta grande sopra a un numero o al cerchio scende sotto al mirino", not in_basso.intersects(numero)
			and in_basso.position.y > mirino.y and in_basso.size == in_alto.size, "%s da %s" % [in_basso, in_alto])
	quadro.fai_posto([Rect2(in_basso.get_center(), Vector2.ZERO).grow(30.0)] as Array[Rect2])
	_conta("e poi sta ferma", quadro.ingombro() == in_basso)
	# Le più lunghe, quelle della fine e quelle della dorata, stanno nello schermo anche a 667 × 375.
	var di_prima := root.size
	var fuori := PackedStringArray()
	for schermo: Vector2i in [Vector2i(874, 402), Vector2i(667, 375)]:
		root.size = schermo
		await process_frame
		var tutto := root.get_visible_rect().grow(-4.0)
		for parola in ["GOL DORATO", "TEMPO SCADUTO", "TUTTI AL TRAGUARDO"]:
			_comandi.parola(parola, "Quarzo chiude la partita.", 2.0, true)
			if not tutto.encloses(quadro.ingombro()):
				fuori.append("%s a %s: %s" % [parola, schermo, quadro.ingombro()])
		_comandi.parola("")
		for detto: Array in [["QUARZO HA TUTTI I COLORI", "Se segna la dorata, è finita."], ["QUARZO SEGNA LA DORATA", "Ma gli mancano dei colori: si continua."]]:
			_comandi.annuncia(detto[0], detto[1])
			if not tutto.encloses(quadro.ingombro()):
				fuori.append("%s a %s: %s" % [detto[0], schermo, quadro.ingombro()])
	root.size = di_prima
	await process_frame
	_conta("le scritte più lunghe stanno nello schermo, anche a 667 × 375", fuori.is_empty(), "; ".join(fuori))
	_comandi.annuncia("BANDIERA 4 PRESA!")
	_conta("quella dopo ricomincia dal suo posto", absf(quadro.ingombro().position.y - in_alto.position.y) < 1.0)
	_comandi.annuncia("")


## Mentre si spara o si è colpiti, e per due secondi dopo, nel terzo di mezzo dello schermo non si scrive niente (30/12/2026): gli annunci in alto e piccoli, la parola
## grande senza spiegazione, i consigli aspettano.
func _il_centro_libero() -> void:
	var quadro: QuadroVisiera = _comandi.get("_quadro")
	var di_prima := root.size
	var schermi: Array[Vector2i] = [Vector2i(854, 390), Vector2i(667, 375)]
	var dentro := PackedStringArray()
	var alti := PackedFloat32Array()
	var consiglio: Control = quadro.get("_consiglio")
	for schermo in schermi:
		root.size = schermo
		await process_frame
		await process_frame
		var tutto := root.get_visible_rect().size
		var u := tutto.y / Visiera.ALTO
		var mezzo := Rect2(tutto / 3.0, tutto / 3.0)
		for sfere: Array in [[], [{"testo": "Turbo 7", "colore": Color.WHITE}]]:
			_comandi.potenziamenti(sfere)
			for detto: Array in [["TI HA COLPITO QUARZO", ""], ["QUARZO TI RUBA 100 PUNTI", ""], ["QUARZO SEGNA LA DORATA", "Ma gli mancano dei colori: si continua."], ["SEI PRIMO!", "150 PUNTI"]]:
				_comandi.annuncia("")
				_comandi.annuncia(detto[0], detto[1])
				_comandi.colpo_incassato_da(Vector2(0, -1))
				await process_frame
				# Quello che la mandava sotto al mirino: un cerchio dell'anticipo lì dove sta.
				quadro.fai_posto([Rect2(quadro.ingombro().get_center(), Vector2.ZERO).grow(20.0)] as Array[Rect2])
				await process_frame
				var suo := quadro.ingombro()
				if suo.intersects(mezzo) or suo.position.y < 57.0 * u or not suo.has_area():
					dentro.append("%s a %s: %s" % [detto[0], schermo, suo])
				if detto[1] == "":
					alti.append(suo.size.y / u)
	_conta("in mezzo a uno scontro gli annunci stanno sotto all'orologio, e il terzo di mezzo è libero", dentro.is_empty(), "; ".join(dentro))
	_conta("  e sono piccoli", Array(alti).max() <= 24.0, str(Array(alti).max()))
	_comandi.potenziamenti([])
	_comandi.annuncia("")
	_comandi.consiglia("Prova", "Un consiglio qualunque.")
	await create_timer(0.3).timeout
	var subito := consiglio.visible
	await create_timer(1.0).timeout
	var a_meta := consiglio.visible
	await create_timer(1.2).timeout
	_conta("  il consiglio aspetta due secondi dall'ultimo colpo", not subito and not a_meta and consiglio.visible, "%s %s %s" % [subito, a_meta, consiglio.visible])
	# E col dito sul fuoco, da quando si appoggia.
	var fuoco := (_comandi.get("_tasto_fuoco") as Button).get_global_rect().get_center()
	await _dal_motore(MotoreWeb.GIU, DESTRO, fuoco)
	await process_frame
	await process_frame
	var tenendo := consiglio.visible
	await _dal_motore(MotoreWeb.SU, DESTRO, fuoco)
	_conta("  e si nasconde appena si appoggia il dito sul fuoco", not tenendo)
	await create_timer(2.3).timeout
	_comandi.consiglia("")
	_comandi.annuncia("BANDIERA 3 PRESA!")
	await process_frame
	_conta("  finito lo scontro un annuncio torna grande", quadro.ingombro().size.y > 40.0 * root.get_visible_rect().size.y / Visiera.ALTO, str(quadro.ingombro().size))
	_comandi.annuncia("")
	root.size = di_prima
	await process_frame


## Il gesto si dice in una riga, e ci sta: nel benvenuto larga quanto GIOCA, nel consiglio fra i due pollici, anche coi bottoni
## grandi (SALTA è quello che arriva più in mezzo) sull'iPhone 17 Pro, largo 874 punti.
func _le_parole_del_gesto() -> void:
	var p := Penna.new(_comandi.get("_disegno"), root.get_visible_rect().size.y / Visiera.ALTO)
	var benvenuto := FileAccess.get_file_as_string("res://scripts/visiera/benvenuto.gd")
	for modo: Array in [["uno", "Tieni premuto, trascina per mirare, lascia.", "trascina per mirare"],
			["raffica", "Un tocco spara. Tieni premuto: miri e spari a raffica.", "miri e spari a raffica"]]:
		Preferenze.prova("sparo", modo[0])
		var riga := p.larga(modo[1], 13.5, Visiera.S_DESCRIZIONE)
		_conta("%s: il benvenuto lo dice in una riga, e ci sta" % modo[0], benvenuto.contains(modo[1]) and riga <= 372.0, "%.0f punti su 372" % riga)
		_conta("e il consiglio della prima volta pure", String(Consigli.testo(Modalita.SCONTRO, "spara")[0]).contains(modo[2]))
	# Tutti i consigli stanno fra i pollici, e si leggono: sull'iPhone coi bottoni grandi, e a 667 × 375 con quelli normali.
	var strette := PackedStringArray()
	var di_prima := String(Preferenze.leggi("bottoni"))
	for schermo: Array in [[874.0, "normali"], [874.0, "grandi"], [715.0, "normali"]]:
		Preferenze.prova("bottoni", schermo[1])
		for sparo: String in ["raffica", "uno"]:
			Preferenze.prova("sparo", sparo)
			for modo in Modalita.NOMI.size():
				for quale in Consigli.di(modo):
					var posto := QuadroVisiera.posto_del_consiglio(p, Consigli.testo(modo, quale), schermo[0])
					if posto.z < 0.9:
						strette.append("%s (%s) a %.0f, %s: %.2f" % [quale, sparo, schermo[0], schermo[1], posto.z])
	Preferenze.prova("bottoni", di_prima)
	_conta("e tutti i consigli stanno fra i due pollici, anche a 667 × 375, senza farsi piccoli", strette.is_empty(), "; ".join(strette))
	var lunghe := PackedStringArray()
	for frase in VisieraCaricamento.LO_SAI:
		if p.larga(frase, 15, Visiera.S_DESCRIZIONE) > VisieraCaricamento.X1 - VisieraCaricamento.X:
			lunghe.append(frase)
	_conta("e i «Lo sai?» stanno in una riga", lunghe.is_empty(), "; ".join(lunghe))


## **FUORI!** (tappa 20, C1): i tasti spariscono per un secondo, ma il pollice che spingeva la leva è ancora lì, e al
## rientro spinge ancora; se si alza mentre si è fuori, la leva torna a zero.
func _fuori_per_un_secondo() -> void:
	var dati := {"chi": "TORO", "come": Arena.COME_RIENTRI, "vita": true, "per": 1.0}
	_apri()
	_manda(MotoreWeb.GIU, [[SINISTRO, Vector2(200, 500)]])
	_manda(MotoreWeb.MUOVE, [[SINISTRO, Vector2(280, 500)]])
	_comandi.fuori(dati)
	await process_frame
	_conta("fuori: si legge chi ti ha preso, e di tasti non ce n'è", _comandi.testo_di_fuori() == "Ti ha preso Toro"
			and not _comandi.tasti_accesi(), _comandi.testo_di_fuori())
	_comandi.fuori({})
	_conta("al rientro il pollice che teneva la leva la tiene ancora", _comandi.movimento().x > 0.5
			and _comandi.tasti_accesi(), str(_comandi.movimento()))
	_comandi.fuori(dati)
	_manda(MotoreWeb.SU, [[SINISTRO, Vector2(280, 500)]])
	_comandi.fuori({})
	_conta("controprova: alzato mentre si è fuori, al rientro la leva è a zero", _comandi.movimento() == Vector2.ZERO)


## **La pausa** (tappa 20, C1): ferma tutto, e per uscire si chiede. Fino a qui un tocco per sbaglio sull'icona in
## alto a sinistra buttava via la partita.
func _la_pausa() -> void:
	var uscite := [0]
	var sonda := Sonda.new()
	root.add_child(sonda)
	sonda.parti()
	_comandi.uscita_richiesta.connect(func() -> void: uscite[0] += 1)
	_comandi.modalita_partita("2:49", 3, 100)
	_manda(MotoreWeb.GIU, [[SINISTRO, Vector2(200, 500)]])
	_manda(MotoreWeb.MUOVE, [[SINISTRO, Vector2(280, 500)]])
	(_comandi.get("_bottone_pausa") as Button).pressed.emit()
	await process_frame
	_conta("la pausa ferma tutto il gioco, e la leva che si teneva torna a zero",
			paused and _comandi.in_pausa() and _comandi.movimento() == Vector2.ZERO)
	var pausa := _comandi.get("_pausa") as VisieraPausa
	await create_timer(SchermataVisiera.SORDA + 0.1).timeout
	_bottone(pausa, "Esci").pressed.emit()
	_conta("ESCI non esce: chiede prima", uscite[0] == 0 and pausa.chiede_conferma() and paused)
	_bottone(pausa, "RESTA").pressed.emit()
	_bottone(pausa, "RIPRENDI").pressed.emit()
	_conta("e il tempo passato fermi non è un fotogramma lento per la sonda",
			Time.get_ticks_usec() - int(sonda.get("_ultimo_usec")) < 100000)
	sonda.queue_free()
	_conta("RESTA e RIPRENDI rimettono in gioco, coi tasti di prima", uscite[0] == 0 and not paused
			and not _comandi.in_pausa() and (_comandi.get("_tasto_fuoco") as Control).visible)
	_comandi.metti_in_pausa()
	_bottone(pausa, "Esci").pressed.emit()
	_bottone(pausa, "Esci dalla partita").pressed.emit()
	_conta("confermato, si esce, e il gioco non resta fermo", uscite[0] == 1 and not paused)


func _bottone(schermata: Node, nome: String) -> Button:
	for figlio in schermata.get_children():
		if figlio is Button and String(figlio.get_meta("nome", "")) == nome:
			return figlio
	return null


## **Le preferenze** (tappa 20, C1): si salvano, si rileggono, e il quadro in partita le rispetta. In un file suo.
func _le_preferenze() -> void:
	var di_prima := Preferenze.file
	Preferenze.usa("user://prova_preferenze.cfg")
	Preferenze.ricomincia()
	Preferenze.scrivi("sparo", "uno")
	await process_frame
	await process_frame
	var schermo := root.get_visible_rect().size
	var fuoco := _comandi.get("_tasto_fuoco") as Button
	var largo_prima := fuoco.size.x
	_conta("di serie si spara con la destra", fuoco.get_global_rect().get_center().x > schermo.x * 0.5)
	Preferenze.scrivi("mano", "sinistra")
	Preferenze.scrivi("bottoni", "grandi")
	Preferenze.scrivi("mira", 1.5)
	await process_frame
	await process_frame
	var tasti: Array[Control] = [fuoco, _comandi.get("_tasto_salta"), _comandi.get("_tasto_schivata")]
	var di_la := true
	for tasto in tasti:
		if tasto.get_global_rect().end.x > schermo.x * 0.5 or not Rect2(Vector2.ZERO, schermo).encloses(tasto.get_global_rect()):
			di_la = false
	_conta("con la sinistra i tasti passano tutti di là, e grandi stanno ancora nello schermo e non si toccano",
			di_la and not tasti[0].get_global_rect().intersects(tasti[1].get_global_rect().grow(-10.0))
			and not tasti[1].get_global_rect().intersects(tasti[2].get_global_rect()))
	_conta("e sono più grandi", fuoco.size.x > largo_prima * 1.15, "%.0f contro %.0f" % [fuoco.size.x, largo_prima])
	_apri()
	_manda(MotoreWeb.GIU, [[DESTRO, Vector2(schermo.x * 0.8, 500)]])
	_manda(MotoreWeb.MUOVE, [[DESTRO, Vector2(schermo.x * 0.8 + 60, 500)]])
	_conta("e la leva passa a destra", _comandi.movimento().x > 0.4 and _comandi.mira_consumata() == Vector2.ZERO)
	_manda(MotoreWeb.SU, [[DESTRO, Vector2(schermo.x * 0.8 + 60, 500)]])
	_manda(MotoreWeb.GIU, [[SINISTRO, Vector2(schermo.x * 0.3, 300)]])
	_manda(MotoreWeb.MUOVE, [[SINISTRO, Vector2(schermo.x * 0.3 + 40, 300)]])
	var mirato := _comandi.mira_consumata().x
	_conta("la velocità della mira è quella scelta", absf(mirato - 40.0 * Comandi.SENSIBILITA * 1.5) < 0.0001, "%.4f" % mirato)
	_manda(MotoreWeb.SU, [[SINISTRO, Vector2(schermo.x * 0.3 + 40, 300)]])
	Preferenze.usa(Preferenze.file)
	_conta("rilette dal telefono sono quelle", Preferenze.mancino() and String(Preferenze.leggi("bottoni")) == "grandi")

	# I record: salvati se migliori, e il tempo migliora scendendo.
	Preferenze.ricomincia()
	Preferenze.segna_la_partita(Modalita.GARA, {"tempo": 72.8, "colpi": 9, "eliminazioni": 1})
	var peggio := Preferenze.segna_la_partita(Modalita.GARA, {"tempo": 80.0, "colpi": 4, "eliminazioni": 1})
	var senza := Preferenze.segna_la_partita(Modalita.GARA, {"tempo": 0.0, "colpi": 9, "eliminazioni": 0})
	var meglio := Preferenze.segna_la_partita(Modalita.GARA, {"tempo": 68.1, "colpi": 12, "eliminazioni": 0})
	# L'ultima è peggiore in tutto: se si salvasse sempre, il record sarebbe il suo.
	Preferenze.segna_la_partita(Modalita.GARA, {"tempo": 90.0, "colpi": 2, "eliminazioni": 0})
	Preferenze.usa(Preferenze.file)
	_conta("i record restano sul telefono, e si battono solo facendo meglio",
			not bool(peggio["tempo"]["nuovo"]) and not bool(senza["tempo"]["nuovo"]) and bool(meglio["tempo"]["nuovo"])
			and Preferenze.record(Modalita.GARA, "tempo") == 68.1 and Preferenze.record(Modalita.GARA, "colpi") == 12.0
			and Preferenze.record(Modalita.SCONTRO, "colpi") == 0.0,
			"%.1f, %.0f" % [Preferenze.record(Modalita.GARA, "tempo"), Preferenze.record(Modalita.GARA, "colpi")])
	_il_profilo()
	Preferenze.ricomincia()
	Preferenze.usa(di_prima)
	Preferenze.applica()


## **Che cosa si dice alla fine**, in tutte e tre le modalità: sempre un motivo, e una riga su chi ha giocato.
func _le_parole_della_fine() -> void:
	var tu := {"nome": "TU", "punti": 525}
	var toro := {"nome": "TORO", "punti": 600}
	_conta("SCONTRO: perché è finita, e chi ha vinto",
			Esito.motivo(Modalita.SCONTRO, [tu, toro], 1) == "Tempo scaduto: hai più punti di tutti."
			and Esito.motivo(Modalita.SCONTRO, [toro, tu], 2) == "Tempo scaduto: Toro ha più punti di tutti.")
	# A pari punti non si dice che uno ne ha di più: si dice la regola, che è quella di `Arena.classifica`.
	var pari := func(chi: Array) -> Array: return chi.map(func(n: String) -> Dictionary: return {"nome": n, "punti": 625, "tu": n == "TU"})
	_conta("a pari punti dice chi vince e perché",
			Esito.motivo(Modalita.SCONTRO, pari.call(["QUARZO", "BRACE"]), 3) == "Quarzo e Brace a pari punti: vince chi è entrato prima in campo."
			and Esito.motivo(Modalita.SCONTRO, pari.call(["TU", "TORO"]), 1) == "A pari punti con Toro: vinci tu, sei entrato prima in campo."
			and Esito.motivo(Modalita.SCONTRO, pari.call(["BRACE", "LAMPO", "TORO"]), 4) == "Brace e altri 2 a pari punti: vince chi è entrato prima in campo."
			and Esito.motivo(Modalita.PALLA, pari.call(["QUARZO", "BRACE"]), 3, "LAMPO") == "Gol dorato di Lampo: a pari punti vince chi è entrato prima in campo.",
			Esito.motivo(Modalita.SCONTRO, pari.call(["QUARZO", "BRACE"]), 3))
	# Con gli eliminati diversi decidono quelli (2/01/2027).
	var con := func(chi: Array) -> Array:
		var righe: Array = pari.call(chi)
		for i in righe.size():
			righe[i]["eliminazioni"] = 5 - i
		return righe
	_conta("  e quando decidono gli eliminati, dice quelli",
			Esito.motivo(Modalita.SCONTRO, con.call(["QUARZO", "BRACE"]), 3) == "Quarzo e Brace a pari punti: vince chi ne ha eliminati di più."
			and Esito.motivo(Modalita.SCONTRO, con.call(["TU", "TORO"]), 1) == "A pari punti con Toro: vinci tu, ne hai eliminati di più."
			and Esito.motivo(Modalita.PALLA, con.call(["QUARZO", "BRACE"]), 3, "LAMPO") == "Gol dorato di Lampo: a pari punti vince chi ne ha eliminati di più.",
			Esito.motivo(Modalita.SCONTRO, con.call(["QUARZO", "BRACE"]), 3))
	var motivi := Penna.new(_comandi.get("_disegno"), root.get_visible_rect().size.y / Visiera.ALTO)
	var piu_larga := motivi.larga("Nebbia e Quarzo a pari punti: vince chi è entrato prima in campo.", 15, Visiera.S_DESCRIZIONE)
	_conta("e ci sta nella schermata finale", piu_larga <= VisieraFine.C_COLPI - VisieraFine.X, "%.0f" % piu_larga)
	_conta("PALLA: il gol dorato chiude, e se chi l'ha segnato non è primo si dice anche chi lo è",
			Esito.motivo(Modalita.PALLA, [toro, tu], 2, "TORO") == "Gol dorato di Toro: partita finita."
			and Esito.motivo(Modalita.PALLA, [tu, toro], 1, "TORO") == "Gol dorato di Toro: partita finita. Hai più punti di tutti.")
	_conta("GARA: i venti secondi, o il tempo scaduto senza arrivi",
			Esito.motivo(Modalita.GARA, [tu, toro], 1, "", 3).begins_with("Sei arrivato per primo.")
			and Esito.motivo(Modalita.GARA, [toro, tu], 2).begins_with("Tempo scaduto: nessuno è arrivato"))
	var prima := {"colpi": {"prima": 14.0, "nuovo": true}, "punti": {"prima": 610.0, "nuovo": false}}
	_conta("la riga su di te: il record battuto, e quello che resta",
			Esito.su_di_te(Modalita.SCONTRO, {"colpi": 18, "punti": 525}, prima)
			== (["18 colpi a segno: nuovo record!", "Prima era 14.", "Il record di punti resta 610."] as Array[String]))
	prima = {"colpi": {"prima": 9.0, "nuovo": false}, "punti": {"prima": 610.0, "nuovo": false}}
	_conta("e quando non lo batti, quanto ti manca", Esito.su_di_te(Modalita.SCONTRO, {"colpi": 7, "punti": 0}, prima)[0]
			== "7 colpi a segno: il tuo record è 9.")
	_conta("un tempo di gara si legge a minuti, secondi e decimi", Esito.tempo(65.24) == "1:05,2" and Esito.tempo(48.0) == "0:48,0",
			"%s, %s" % [Esito.tempo(65.24), Esito.tempo(48.0)])


## Le tre righe su di te non finiscono sotto a Home, nemmeno coi numeri più lunghi: visto nella gara del pilota.
func _le_righe_ci_stanno() -> void:
	var p := Penna.new(_comandi.get("_disegno"), root.get_visible_rect().size.y / Visiera.ALTO)
	var fuori := ""
	for modo in [Modalita.SCONTRO, Modalita.GARA, Modalita.PALLA]:
		for era: float in [0.0, 88.0]:
			for nuovo: bool in [false, true]:
				for colpi: int in [0, 88]:
					var voce := {"prima": era, "nuovo": nuovo}
					var punti := {"prima": era * 100.0, "nuovo": nuovo}
					for tempo: float in [0.0, 118.8]:
						var righe := Esito.su_di_te(modo, {"colpi": colpi, "punti": 8888, "gol": 18, "tempo": tempo},
								{"colpi": voce, "punti": punti, "gol": voce, "tempo": voce})
						for i in righe.size():
							var larga := p.larga(righe[i], 13.5, Visiera.S_DESCRIZIONE) if i > 0 \
									else minf(p.larga(righe[0], 14, VisieraFine.S_PRIMA), p.larga(righe[0], 13, VisieraFine.S_PRIMA_STRETTA))
							if larga > VisieraFine.POSTO_SU_DI_TE + 1.0:
								fuori += "\n        %.0f «%s»" % [larga, righe[i]]
	_conta("le righe su di te stanno tutte a sinistra di Home", fuori == "", fuori)
	for i in Sfide.ELENCHI.size():
		for s: Dictionary in Sfide.ELENCHI[i]:
			var larga := maxf(p.larga("Superata: %s" % s["nome"], 13, VisieraFine.S_LIVELLO) + p.larga("+%d" % Sfide.PREMI[i], 13, VisieraFine.S_LIVELLO),
					p.larga("Sfida: %s" % s["nome"], 13, Visiera.S_DESCRIZIONE) + p.larga("88 di 88", 13, Visiera.S_DESCRIZIONE))
			if larga > VisieraFine.POSTO_SU_DI_TE - 6.0:
				fuori += "\n        %.0f «%s»" % [larga, s["nome"]]
	_conta("e anche le sfide, superate o andate avanti", fuori == "", fuori)


## **Il profilo** (2/01/2027): partite, vittorie, esperienza e livello. Si arriva qui coi record di una GARA già salvati.
func _il_profilo() -> void:
	_conta("chi aveva già dei record parte dal livello 1 e non perde niente", Preferenze.profilo("giocate") == 0
			and Preferenze.livello(Preferenze.profilo("esperienza")) == {"livello": 1, "quota": 0.0} and Preferenze.record(Modalita.GARA, "tempo") == 68.1)
	Preferenze.scrivi("musica", 0.3)
	var persa: Dictionary = Preferenze.segna_la_partita(Modalita.SCONTRO, {"punti": 0, "colpi": 0, "eliminazioni": 0, "vinta": false})["profilo"]
	var vinta: Dictionary = Preferenze.segna_la_partita(Modalita.SCONTRO, {"punti": 300, "colpi": 20, "eliminazioni": 4, "vinta": true})["profilo"]
	Preferenze.usa(Preferenze.file)
	_conta("una partita persa senza un colpo dà cento punti, una vinta con venti colpi duecentocinquanta", persa == {"prima": 0, "dopo": 100}
			and vinta == {"prima": 100, "dopo": 350}, "%s %s" % [persa, vinta])
	_conta("chiuso e riaperto il gioco ci sono ancora: due partite, una vinta, livello 2", Preferenze.profilo("giocate") == 2
			and Preferenze.profilo("vinte") == 1 and Preferenze.profilo("esperienza") == 350 and Preferenze.livello(350)["livello"] == 2)
	_conta("e record e impostazioni sono quelli", Preferenze.record(Modalita.GARA, "tempo") == 68.1 and is_equal_approx(float(Preferenze.leggi("musica")), 0.3))
	# La barra si muove a ogni partita, anche la peggiore, e il livello non torna mai indietro.
	var male := ""
	var prima := Preferenze.livello(0)
	for i in range(1, 400):
		var dopo := Preferenze.livello(i * Preferenze.A_PARTITA)
		var mosso := float(dopo["livello"] - prima["livello"]) + float(dopo["quota"]) - float(prima["quota"])
		if mosso < 0.099:
			male += " %d" % i
		prima = dopo
	_conta("anche a perdere sempre, la barra si muove di almeno un decimo a partita", male == "", male)
	_conta("i livelli vogliono 300, 400, 500… e poi mille l'uno", [299, 300, 699, 700, 5199, 5200, 6200].map(func(e: int) -> int:
			return Preferenze.livello(e)["livello"]) == [1, 2, 2, 3, 8, 9, 10], str([299, 300, 699, 700, 5199, 5200, 6200].map(func(e: int) -> int: return Preferenze.livello(e)["livello"])))
	# I numeri rovinati, uno per uno, e poi il file intero.
	for brutto: Variant in ["boh", -50, NAN, INF, 1.0e30, [1, 2], null, true]:
		for voce in ["giocate", "vinte", "esperienza"]:
			Preferenze._dati().set_value(Preferenze.PROFILO, voce, brutto)
		Preferenze._dati().set_value("record_%d" % Modalita.PALLA, "gol", brutto)
		Preferenze._dati().save(Preferenze.file)
		Preferenze.usa(Preferenze.file)
		if Preferenze.profilo("giocate") + Preferenze.profilo("vinte") + Preferenze.profilo("esperienza") != 0 or Preferenze.record(Modalita.PALLA, "gol") != 0.0:
			male += " %s" % brutto
	_conta("coi numeri rovinati si riparte da zero, e il resto si salva", male == "" and Preferenze.record(Modalita.GARA, "tempo") == 68.1, male)
	var file := FileAccess.open(Preferenze.file, FileAccess.WRITE)
	file.store_string("[profilo\ngiocate=§§")
	file.close()
	Preferenze.usa(Preferenze.file)
	var pulito: bool = Preferenze.profilo("giocate") == 0 and Preferenze.leggi("aiuto") == "normale"
	Preferenze.segna_la_partita(Modalita.PALLA, {"punti": 25, "gol": 1, "colpi": 1, "eliminazioni": 1, "vinta": false})
	Preferenze.usa(Preferenze.file)
	_conta("e con tutto il file rovinato si riparte puliti, e si salva di nuovo", pulito and Preferenze.profilo("giocate") == 1
			and Preferenze.profilo("esperienza") == 105 and Preferenze.record(Modalita.PALLA, "gol") == 1.0)


## La schermata finale copre tutto: la scena sotto non si disegna, e torna appena si riparte o si va alla Home. Il
## dito che stava giocando non preme RIGIOCA, che gli compare sotto.
func _la_schermata_della_fine() -> void:
	var righe := []
	for i in 6:
		righe.append({"posizione": i + 1, "nome": "Toro", "tu": i == 2, "valore": "100", "gol": 0, "eliminazioni": 1, "colpi": 4})
	var dati := {"titolo": "3° POSTO", "posto": 3, "motivo": "Tempo scaduto: Toro ha più punti di tutti.", "misura": "Punti",
			"coi_gol": false, "righe": righe, "su_di_te": ["4 colpi a segno: il tuo record."], "mappa": "palestra"}
	_comandi.fine(dati)
	var rigioca := _bottone(_comandi.get("_fine"), "RIGIOCA")
	_conta("sotto la schermata finale la scena non si disegna, e RIGIOCA nei primi istanti è sordo",
			_comandi.fine_aperta() and root.disable_3d and rigioca.disabled and not _comandi.tasti_accesi())
	_conta("senza il profilo la riga del livello non c'è", (_comandi.get("_fine") as VisieraFine).livello().is_empty())
	await create_timer(Sordina.SORDA + 0.1).timeout
	await process_frame
	_conta("poi si preme", not rigioca.disabled)
	_comandi.chiudi_la_fine()
	_conta("ripartendo la scena torna, coi suoi tasti", not root.disable_3d and _comandi.tasti_accesi())
	_comandi.fine(dati)
	root.remove_child(_comandi)
	_conta("e andando alla Home torna anche lei", not root.disable_3d)
	root.add_child(_comandi)


func _apri() -> void:
	_web = MotoreWeb.new()
	_scarto_visto = Vector2.ZERO


func _manda(tipo: int, cambiati: Array) -> void:
	for evento in _web.eventi(tipo, cambiati):
		if evento is InputEventScreenDrag and evento.index == DESTRO:
			_scarto_visto = evento.relative
		_comandi._unhandled_input(evento)


func _chiudi_dita(sx: Vector2, dx: Vector2) -> void:
	_manda(MotoreWeb.SU, [[SINISTRO, sx]])
	_manda(MotoreWeb.SU, [[DESTRO, dx]])
	_comandi.mira_consumata()
	_comandi.fuoco_richiesto()


func _conta(nome: String, esito: bool, dettaglio: String = "") -> bool:
	_prove += 1
	if esito:
		print("  OK   ", nome, "  ·  " + dettaglio if dettaglio.contains(" punti su ") else "")
	else:
		_errori += 1
		print("  NO   ", nome, "  →  ", dettaglio)
	return esito


func _chiudi() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://prova_comandi_%d.cfg" % OS.get_process_id()))
	print("")
	if _errori == 0:
		print("COMANDI: %d prove, tutte passate." % _prove)
		quit(0)
	else:
		print("COMANDI: %d prove, %d FALLITE." % [_prove, _errori])
		quit(1)

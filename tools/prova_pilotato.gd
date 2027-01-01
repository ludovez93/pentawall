extends SceneTree

## Collaudo del **giocatore pilotato** (tappa 11, blocco G; `LEARNED.md` § 72).
##
## Dal telefono, il 24/10/2026: *«Quando testi, non muovi mai il personaggio perché?»*.
## Fino a qui i collaudi spostavano il personaggio a mano o lo parcheggiavano sotto
## l'arena, e le partite intere le giocavano solo gli avversari. Qui il personaggio si
## muove **solo con i tocchi del telefono**: la leva sulla metà sinistra, il pollice
## destro che trascina per girare e mirare, i tocchi su FUOCO, SALTA e LANCIA. Si entra
## dalla Home toccando la modalità e GIOCA.
##
## Il pilota sa dove andare (la meta la legge dal gioco, come chi gioca legge la freccia)
## e si fa la strada sulla rete degli avversari; poi ci va come un giocatore: gira la
## visuale verso il prossimo punto della strada e spinge la leva in avanti. Salta solo se
## resta fermo spingendo, e ogni salto si conta: gli avversari non saltano mai, quindi la
## strada non lo chiede.
##
## I finti eventi del mouse sono spenti: sul telefono il personaggio li scarta, sul PC
## sparerebbero e girerebbero la visuale. I pulsanti prendono il tocco anche col secondo
## dito (provato il 24/10/2026).
##
## Uso (con `video` vuole la finestra; senza, va anche con `--headless`):
##   godot --path . --resolution 1280x585 --fixed-fps 30
##       -s tools/prova_pilotato.gd -- <gara|palla|scontro> [senza_leva] [video] [avversari]
##       [mappa=paese] [secondi=180] [fino_in_fondo] [pausa] [solo_freccia] [prima_volta]
## Le mappe nuove si giocano solo nello SCONTRO. Su di loro il pilota dice anche **in che posti è
## passato**, e per quanto; e, su tutte, **il tempo più lungo senza un avversario in vista o a
## portata** (entro 15 m). `secondi` allunga la partita, che di suo è di un minuto.
## Esce con 0 se verde, con 1 se rosso; rosso anche se il personaggio resta nascosto troppo (`NASCOSTO_AL_MASSIMO`). `senza_leva` è la controprova: deve dare rosso.
## `avversari` vale per la GARA: senza, gli avversari si tolgono al VIA e la prova dice solo
## se la strada si corre col pollice; con, restano in pista ed è la gara com'è nel gioco.
## **Lì non si chiede di vincere** (corretto il 25/12/2026): il pilota non spara e non schiva, da solo ci
## mette 44,4 s, e il primo degli avversari ne chiude una in 42, dalla tappa 12 a oggi (dieci gare di
## `misura_gara` e tre del pilota per salvataggio: uguali prima e dopo la tappa 17). Alla tappa 12 ne
## aveva vinta una su sei. Si chiede che la gara sia **combattuta**, con le misure di allora: `_combattuta`.
##
## Le misure della tappa 12 (blocco 0), stampate nel diario e in fondo:
## - **ogni colpo preso**: chi ha tirato e da quanti metri; in GARA anche le bandiere dei
##   due. In fondo, in GARA: quando si tocca la prima bandiera, quanti colpi si sono presi
##   prima, e la serie più fitta dallo stesso avversario in sei secondi;
## - **ogni bersaglio bonus preso**: chi, quanto, a che secondo; in fondo i punti dai dischi;
## - **ogni cartello al centro** (l'annuncio grande), e in fondo quanti «TI HA COLPITO …» sono
##   stati coperti da un altro prima dei loro 1,6 s e quanti «NON SEI PIÙ PRIMO» sono
##   usciti nel primo mezzo minuto: i due numeri del blocco F;
## - nello SCONTRO, **i secondi con almeno un avversario sullo schermo** (dentro
##   l'inquadratura e senza muri in mezzo) entro 15 m — dove si spegne il contorno — ed
##   entro 40 m, dove si spegne il nome nell'arena aperta. La distanza è quella della
##   camera dal mezzo del corpo, la stessa con cui l'avversario spegne contorno e nome.
## `fino_in_fondo` non si ferma quando il pilota ha finito il suo: aspetta la schermata finale (in GARA i venti
## secondi degli altri) e la guarda per qualche secondo.
## `dal_fuoco` (SCONTRO, tappa 20): il pollice destro sta **solo sul bottone del fuoco**: lo tiene giù, trascina per girare e
## mirare, e alzarlo è sparare. Se il dito finisce lo schermo si alza e si riappoggia sul bottone, e quello è un colpo
## buttato, come per chi gioca.
## **Si spara a raffica** (tappa 26), come di serie nel gioco: quando il mirino gli è quasi addosso il pollice destro va sul bottone d'oro, lo tiene giù e
## segue l'avversario trascinando; si alza quando quello sparisce o gli scappa. `uno` gioca con «Un colpo alla volta», com'era: i due modi si
## confrontano dalla stessa versione. In fondo dice quanto dura un avversario.
## `come_lui` (tappa 26, la vita) gioca come Ludovico: ci mette mezzo secondo ad accorgersi di qualcuno, gira la visuale più piano, la mira gli balla
## attorno al bersaglio, e schiva una volta su cinque, e mentre spara si sposta di lato solo a tratti. I numeri sono presi dalla sua partita del 29/12/2026 (88 dardi, 17 a segno, 18 presi, fuori 6 volte).
## `segue_il_segno` (A SQUADRE, tappa 28) **non sa dove sono gli arancio**: tira a chi vede, si volta verso chi lo colpisce, va dove ne ha visto uno un attimo prima, e se no
## dove dice il segno coi metri, come chi gioca. Senza, il pilota va dritto dall'arancio più vicino anche attraverso la mappa, e la gente la trova in altri posti.
## `mai_fuori`: l'ultimo colpo non lo prende. Ludovico il 1/01/2027 in cinque minuti non è mai uscito (29 colpi presi, 11 eliminati), e la gente gli si radunava attorno; il pilota,
## che esce ogni minuto, ricomincia ogni volta da un posto vuoto.
## `calca=<file>`: chi ha attorno, ogni mezzo secondo, e perché (`diario_calca.gd`).
## `dagli_occhi` gioca in prima persona (tappa 25), con una scelta sua: quella del PC non si tocca.
## `squadre` al posto di `scontro` gioca A SQUADRE nel castello grande (tappa 26, pezzo 4), dieci minuti o fino al traguardo; `fermo`: non tocca niente.
## `prima_volta` gioca come su un telefono nuovo: coi consigli, e senza record. `solo_freccia` vale per la PALLA e per la GARA:
## si va dove dice la freccia, e nient'altro.
## Con `video` salva un fotogramma per giro in `scatti/pilotato-<modo>-5/`, da
## montare con ffmpeg a 30 al secondo. Il registratore di Godot (`--write-movie`) non va:
## scrive alla misura base del progetto, 1280 × 720, e taglia i lati dello schermo del
## telefono (provato il 24/10/2026). Con `--fixed-fps` il salvataggio non tocca il tempo
## del gioco.

const DITO_LEVA := 0
const DITO_MIRA := 1
const DITO_TASTO := 2

## Dove si appoggiano i pollici, in frazioni dello schermo. Il destro scivola dentro il
## suo riquadro; quando ne esce si alza e si riappoggia, come fa un pollice vero.
const LEVA := Vector2(0.15, 0.74)
const MIRA := Vector2(0.66, 0.42)
const RIQUADRO_MIRA := Rect2(0.54, 0.24, 0.26, 0.40)
## Quanto trascina al massimo un pollice in un fotogramma, in punti della tela: a 30
## fotogrammi al secondo sono circa tre radianti al secondo di giro.
const PASSO_MASSIMO := 28.0

const VICINO := 0.9           ## metri: un punto della strada è raggiunto
const RICALCOLO := 0.5        ## secondi fra due strade
const FERMO_SALTA := 0.6      ## secondi fermo spingendo, poi salta
const FERMO_ROSSO := 2.0      ## secondi fermo spingendo: rosso
const PENDENZA_IN_CORSA := -6.0
const SOTTO_L_ARENA := -8.0   ## il pavimento più basso è il catino, a −2

## La PALLA si gioca intera (dalla tappa 13): finisce quando qualcuno segna la dorata con
## le sei colorate, o allo scadere dei cinque minuti di sicurezza.
const TEMPI := {"gara": 120.0, "palla": Arena.DURATA_PALLA + 5.0, "scontro": 60.0}

## La PALLA: da quanto lontano dalla bocca si tira, e quanto si prova a mirare prima di
## avvicinarsi.
const DISTANZE_DI_TIRO := [10.0, 7.0, 5.0]
const PAZIENZA_DI_MIRA := 5.0
## Lo SCONTRO: da quanto si spara, e quanto deve stare vicino al mirino il petto.
const PORTATA := 16.0
const CENTRATO := 14.0

var _modo := "gara"
var _senza_leva := false
## A SQUADRE; e `fermo`: il pilota non tocca niente, per sapere quanto valgono le due squadre senza di lui.
var _a_squadre := false
var _fermo_sempre := false
var _arena: Arena
var _tu: Giocatore
var _comandi: Comandi
var _vista := Vector2.ZERO
var _fattore := Vector2.ONE

var _leva_giu := false
var _mira_giu := false
var _mira_punto := Vector2.ZERO
var _mira_percorso := 0.0
## Il pollice destro solo sul fuoco: fra quanti fotogrammi ci si riappoggia, e quante volte ha finito lo schermo.
var _dal_fuoco := false
var _riappoggia_fra := 0
## A raffica: il pollice destro sta tenendo giù il fuoco; da quanto il mirino è lontano; se in questo fotogramma si sta tirando a qualcuno.
const COMINCIA_DA := 34.0        ## punti dal mirino: chi gioca comincia a sparare un attimo prima di averlo centrato
const SCAPPATO := 90.0
var _a_raffica := true
var _sul_fuoco := false
var _scappa := 0.0
var _tira := false
## `come_lui`: quanto ci mette ad accorgersi di chi gli compare davanti, quanto trascina al massimo in un fotogramma, di quanti metri sbaglia (la
## deviazione), ogni quanto si corregge, e quante volte schiva.
const SE_NE_ACCORGE := 0.55
const PASSO_LENTO := 15.0
const SBAGLIA := 1.35
const SI_CORREGGE := 0.45
const SCHIVA_UNA_SU := 5
var _come_lui := false
var _sbaglia_di := SBAGLIA
var _lo_guarda_da := 0.0
var _guardato: Avversario = null
var _sbaglio := Vector3.ZERO
var _sbaglio_nuovo := Vector3.ZERO
var _prossimo_sbaglio := 0.0
## Per avversario, da quando chi gioca lo colpisce; e quanto ci ha messo a farlo uscire.
var _primo_colpo := {}
var _abbattuti: Array[float] = []
var _mie_eliminazioni := 0
var _finito_lo_schermo := 0
## I dardi partiti davvero, e quelli andati a segno: contano anche i colpi buttati.
var _dardi := 0
var _tasto_su_fra := 0
var _tasto_punto := Vector2.ZERO

var _strada := PackedVector3Array()
var _passo := 0
var _ricalcolo := 0.0
var _meta := Vector3.INF

var _tempo := 0.0
var _fermo := 0.0
var _prossimo_salto := 0.0
var _salti: Array[String] = []
var _rosso := ""
var _verde := false
var _video := ""
var _finito := false

# La PALLA.
var _distanza_di_tiro := 0
var _mirando := 0.0
var _lanci := 0
## Dopo un LANCIA si guarda la palla partire: il pulsante scatta al rilascio, e senza
## questa pausa la prima prova lo toccava due volte di fila.
var _dopo_il_lancio := 0.0
var _gol := 0
# Lo SCONTRO.
var _ricarica := 0.0
var _colpi := 0
var _a_segno := 0
var _marcatore_prima := 0.0
# La GARA con gli avversari in pista.
var _con_avversari := false
var _colpito := 0
# Le misure della tappa 12: i colpi presi (`{"t", "chi"}`), la prima bandiera, i punti dai
# dischi per nome, i secondi con un avversario in vista entro 15 e 40 m.
var _presi: Array[Dictionary] = []
## Nello SCONTRO e a squadre (tappa 26, la critica): i colpi presi di fila da quando la vita era piena, `[secondo, chi, metri]`; e quanto è passato dal primo al quarto.
var _di_fila: Array[Array] = []
var _al_quarto: Array[float] = []
var _prima_bandiera := -1.0
var _dai_dischi := {}
var _in_vista_15 := 0.0
var _in_vista_40 := 0.0
var _limite := 0.0
# Tappa 17: chi è stato in che posto (`diario_posti.gd`), e i secondi di fila di chi gioca senza
# nessuno in vista o vicino.
const DiarioPosti := preload("res://tools/diario_posti.gd")
var _posti: DiarioPosti
const DiarioCalca := preload("res://tools/diario_calca.gd")
var _calca: DiarioCalca
## Le lettere nate dopo il VIA (`LettereVisiera`): in partita non ne deve nascere quasi nessuna.
const ContaLettere := preload("res://tools/conta_lettere.gd")
var _lettere := ContaLettere.new()
var _da_solo := 0.0
var _da_solo_massimo := 0.0
var _da_solo_dove := ""
# I cartelli al centro: `{"t", "testo"}`. Uno nuovo si riconosce dal suo tempo che risale.
var _annunci: Array[Dictionary] = []
var _resta_annuncio := 0.0
var _consiglio := ""


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	var argomenti := Mappe.argomenti()
	_modo = argomenti[0] if argomenti.size() > 0 else "gara"
	# A SQUADRE si gioca come nello SCONTRO, ma si tira solo agli arancio (tappa 26, pezzo 4).
	_a_squadre = _modo == "squadre"
	if _a_squadre:
		_modo = "scontro"
	var modi := {"gara": Modalita.GARA, "palla": Modalita.PALLA, "scontro": Modalita.SQUADRE if _a_squadre else Modalita.SCONTRO}
	var mappa := Mappe.da_riga()
	if _a_squadre and mappa == Mappe.DI_SERIE:
		mappa = "castellone"
	if mappa == "" or not (Mappe.dati(mappa)["modi"] as Array).has(modi[_modo]):
		printerr("mappa e modalità non vanno insieme: %s, %s" % [mappa, _modo])
		quit(1)
		return
	# La scelta vale per questa partita e basta: il file del telefono non si tocca.
	if not Mappe.pronte().has(mappa):
		Mappe.elenco.append(Mappe.dati(mappa))
	Mappe._scelta = mappa
	for a in argomenti:
		if a.begins_with("secondi="):
			_limite = float(a.trim_prefix("secondi="))
	_senza_leva = argomenti.has("senza_leva")
	_prova_la_pausa = argomenti.has("pausa")
	_solo_freccia = argomenti.has("solo_freccia")
	if argomenti.has("prima_volta"):
		Preferenze.usa("user://pilota_prima_volta.cfg")
		Preferenze.ricomincia()
	_a_raffica = not argomenti.has("uno") and not argomenti.has("dal_fuoco")
	if not argomenti.has("prima_volta"):
		# Le sue scelte, non quelle del PC: e non è la prima volta che gioca.
		Preferenze.usa("user://pilota_scelte_%d.cfg" % OS.get_process_id())
		Preferenze.segna_visto("benvenuto")
		for m: int in Consigli.TESTI:
			for quale: String in Consigli.di(m):
				Preferenze.segna_visto(Consigli.chiave(m, quale))
	if argomenti.has("dagli_occhi"):
		Preferenze.scrivi("visuale", "occhi")
	Preferenze.scrivi("sparo", "raffica" if _a_raffica else "uno")
	_dal_fuoco = argomenti.has("dal_fuoco")
	_come_lui = argomenti.has("come_lui")
	_segue_il_segno = argomenti.has("segue_il_segno")
	_mai_fuori = argomenti.has("mai_fuori")
	for a in argomenti:
		if a.begins_with("sbaglia="):
			_sbaglia_di = float(a.trim_prefix("sbaglia="))
	_non_spara = argomenti.has("non_spara")
	_non_schiva = argomenti.has("non_schiva")
	_con_avversari = _modo == "gara" and argomenti.has("avversari")
	var modalita_di_prima := Modalita.scelta()
	var quale: int = modi[_modo]
	_fermo_sempre = argomenti.has("fermo")
	for a in argomenti:
		if Squadre.taratura.has(a.get_slice("=", 0)):
			Squadre.taratura[a.get_slice("=", 0)] = float(a.get_slice("=", 1))
	Input.emulate_mouse_from_touch = false
	# Senza finestra il gioco è lo stesso e la vista è un quadrato: le si dà la forma dell'iPhone 17 Pro. Dopo un fotogramma:
	# prima, il motore la rimette com'era, e i tasti finiscono in un angolo che sul telefono non c'è (26/12/2026).
	if DisplayServer.get_name() == "headless":
		await process_frame
		root.size = Vector2i(874, 402)
	root.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	root.scaling_3d_scale = 0.75
	print("pilotato: %s sulla mappa %s%s" % [_modo, Mappe.dati(mappa)["nome"], " (senza leva)" if _senza_leva else ""])
	if argomenti.has("video"):
		_video = "res://scatti/pilotato-%s-%d" % [_modo, Aspetto.NUMERO]
		_registra()

	if not argomenti.has("prima_volta"):
		Preferenze.segna_visto("benvenuto")
	# La Home: si tocca la modalità, poi GIOCA quando l'arena è pronta. La prima volta c'è il benvenuto, e di lì si va al menù.
	Modalita.scegli(Modalita.SCONTRO)
	var ingresso: Ingresso = load("res://scenes/ingresso.tscn").instantiate()
	root.add_child(ingresso)
	current_scene = ingresso
	await _riposa(8)
	if ingresso.benvenuto() != null and ingresso.benvenuto().visible:
		while ingresso.benvenuto().eta < SchermataVisiera.SORDA:
			await process_frame
		_vista = root.get_visible_rect().size
		_fattore = Vector2(root.size) / _vista
		await _tocca(ingresso.benvenuto().bottone("Vai al menù"))
		await _riposa(20)
	while ingresso.home().eta < SchermataVisiera.SORDA:
		await process_frame
	_vista = root.get_visible_rect().size
	_fattore = Vector2(root.size) / _vista
	await _tocca(ingresso.home().bottone(Modalita.parole()[quale]))
	var scadenza := Time.get_ticks_msec() + 120000
	while Time.get_ticks_msec() < scadenza and ingresso.get("_arena_pronta") == null:
		await process_frame
	await _riposa(4)
	await _tocca(ingresso.home().bottone("GIOCA"))
	scadenza = Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < scadenza and not (current_scene is Arena):
		await process_frame
	if not (current_scene is Arena):
		_fine("GIOCA non ha aperto l'arena", modalita_di_prima)
		return
	_arena = current_scene as Arena
	_tu = _arena.giocatore()
	_comandi = _arena.get("_comandi")
	_tu.preso_da.connect(_su_colpo_preso)
	_tu.sparato.connect(func(_muri: int) -> void: _dardi += 1)
	for b in _arena.avversari():
		b.preso_da.connect(_su_colpo_dato.bind(b))
	for bonus in _arena.bersagli_bonus():
		bonus.preso.connect(_su_disco.bind(bonus))
	if _modo == "palla":
		_arena.palle().in_porta.connect(_su_gol)
		_arena.palle().presa.connect(_su_presa)
	scadenza = Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < scadenza and _arena.conto_alla_rovescia() > 0.0:
		await process_frame
	if _modo == "gara" and not _con_avversari:
		# Gli avversari fuori: la GARA dice se la strada si corre col pollice. Dopo il
		# VIA, perché il VIA li accende (la prima prova li aveva fermati prima, e uno ha
		# vinto la gara).
		for chi: Avversario in _arena.avversari():
			chi.process_mode = Node.PROCESS_MODE_DISABLED
			chi.global_position = Vector3(0, -80, 0)
	for a in argomenti:
		if a.begins_with("livello="):       # 0 facile, che è quello di serie; 1 medio, 2 duro
			_arena.set("_livello", int(a.trim_prefix("livello=")))
			for b in _arena.avversari():
				b.imposta_livello(int(a.trim_prefix("livello=")))
	_diario("VIA, sullo schermo %d × %d" % [root.size.x, root.size.y])
	_lettere.ricomincia()
	process_frame.connect(func() -> void: _lettere.guarda(root))
	if Posti.e_a_posti(_arena.pianta()):
		_posti = DiarioPosti.new(_arena)
	for a in argomenti:
		if a.begins_with("calca="):
			_calca = DiarioCalca.new(_arena, a.trim_prefix("calca="))

	# I due pollici giù, come chi comincia a giocare.
	_appoggia_la_mira()
	if not _senza_leva and not _fermo_sempre:
		_tocco(DITO_LEVA, _punto(LEVA), true)
		_leva_giu = true

	var limite: float = _limite if _limite > 0.0 else Squadre.DURATA + 5.0 if _a_squadre else float(TEMPI[_modo])
	while _rosso == "" and not _verde and _tempo < limite:
		var passo := root.get_process_delta_time()
		_tempo += passo
		_un_fotogramma(passo)
		await process_frame
		if _prova_la_pausa and _tempo > 20.0 and not _arena.fuori():
			_prova_la_pausa = false
			await _fai_la_pausa()
		if bool(_arena.get("_finita")) and not _verde and _rosso == "":
			break
	# La settima bandiera chiude la partita nello stesso fotogramma in cui si tocca.
	if _modo == "gara" and _arena.bandiere_di(_tu) >= _arena.bandiere().quante() and _rosso == "":
		_verde = true
		_diario("settima bandiera: %.1f s, %d salti" % [_tempo, _salti.size()])
	# PALLA e SCONTRO si giocano per tutto il loro tempo: il verde si decide alla fine.
	if _rosso == "" and _modo == "palla":
		_verde = _gol > 0
		if not _verde:
			_rosso = "nessun gol in %.0f s (%d lanci)" % [_tempo, _lanci]
	if _rosso == "" and _modo == "scontro":
		_verde = _a_segno > 0 or _fermo_sempre
		if not _verde:
			_rosso = "nessun colpo a segno in %.0f s (%d colpi)" % [_tempo, _colpi]
	if _rosso == "" and _con_avversari and not _verde and bool(_arena.get("_finita")):
		_rosso = _combattuta()
		_verde = _rosso == ""
	if _rosso == "" and not _verde and bool(_arena.get("_finita")):
		var righe: Array = _arena.get("_concorrenti")
		var bandiere := []
		for riga: Dictionary in righe:
			bandiere.append("%s %d" % [riga["nome"], int(riga.get("bandiere", 0))])
		_rosso = "la partita l'ha chiusa l'arena (tempo dell'arena %.1f; bandiere: %s)" % [
				float(_arena.get("_tempo")), ", ".join(PackedStringArray(bandiere))]
	if _rosso == "" and not _verde:
		_rosso = "non finita in %d secondi" % int(limite)
	# Quanto può restare nascosto è tarato su chi mira giusto: `come_lui`, che da vicino gira piano e sbaglia, si inquadra male da solo.
	if _rosso == "" and not _come_lui and _senza_corpo > NASCOSTO_AL_MASSIMO * _tempo / 60.0:
		_verde = false
		_rosso = "il personaggio nascosto per %.1f s su %.0f (al massimo %.1f)" % [_senza_corpo, _tempo,
				NASCOSTO_AL_MASSIMO * _tempo / 60.0]
	_alza_tutto()
	if argomenti.has("fino_in_fondo"):
		var attesa := 0.0
		while attesa < 30.0 and not _comandi.fine_aperta():
			attesa += root.get_process_delta_time()
			await process_frame
		_diario("schermata finale: %s" % str(_comandi.dati_della_fine().get("motivo", "non c'è")))
		await _riposa(75)
	await _riposa(20)
	_diario("lettere nate dopo il VIA: %d%s" % [_lettere.quante(), "".join(PackedStringArray(_lettere.nate.slice(0, 20).map(
			func(n: Array) -> String: return "\n    %d  %s" % [n[0], String(n[1]).left(160)])))])
	_fine("", modalita_di_prima)


## **La pausa coi tocchi** (tappa 20, C1): PAUSA, Esci, RESTA, RIPRENDI. Il tempo della partita non deve scorrere,
## nessuno deve muoversi, e dopo si gioca come prima.
var _prova_la_pausa := false


func _fai_la_pausa() -> void:
	_lascia_il_tasto()
	_lascia_il_tasto()
	var tempo := _arena.tempo_rimasto()
	var dove := _tu.global_position
	await _tocca(_comandi.get("_bottone_pausa"))
	await _riposa(45)
	var schermata := _comandi.get("_pausa") as Node
	for nome in ["Esci", "RESTA", "RIPRENDI"]:
		for figlio in schermata.get_children():
			if figlio is Button and String(figlio.get_meta("nome", "")) == nome:
				await _tocca(figlio)
				break
		await _riposa(45 if nome != "RIPRENDI" else 0)
	_diario("pausa, Esci, RESTA, RIPRENDI: passati %.2f s di partita, spostato di %.2f m, %s" % [tempo - _arena.tempo_rimasto(),
			_tu.global_position.distance_to(dove), "in gioco" if not paused else "ancora fermo"])
	if paused or tempo - _arena.tempo_rimasto() > 0.5:
		_rosso = "la pausa non ferma, o non riparte"
	# I pollici si riappoggiano, come chi torna a giocare.
	_alza_tutto()
	await _riposa(2)
	_appoggia_la_mira()
	if not _senza_leva:
		_tocco(DITO_LEVA, _punto(LEVA), true)
		_leva_giu = true


## Per quanti secondi ognuno degli altri ha avuto davanti quello a cui mira.
var _visti := {}
## Quanti dardi in volo insieme, al massimo: ne devono bastare `Proiettile.PRONTI`.
var _in_volo := 0


func _un_fotogramma(passo: float) -> void:
	_in_volo = maxi(_in_volo, Proiettile._voli.size())
	for b in _arena.avversari():
		if b._vede:
			_visti[b.personaggio] = float(_visti.get(b.personaggio, 0.0)) + passo
	_lascia_il_tasto()
	if _riappoggia_fra > 0:
		_riappoggia_fra -= 1
		if _riappoggia_fra == 0:
			_appoggia_la_mira()
	if _tu.global_position.y < SOTTO_L_ARENA:
		_rosso = "caduto sotto l'arena in %s" % _dove(_tu.global_position)
		return
	_guarda_il_cartello()
	_conta_i_muri(passo)
	# Ogni cinque secondi, dove sta e dove va: il diario dice cosa faceva fra un fatto e
	# l'altro.
	if int(_tempo / 5.0) != int((_tempo - passo) / 5.0):
		_diario("in %s, verso %s, a %.1f m/s" % [_dove(_tu.global_position),
				_dove(_meta) if _meta != Vector3.INF else "niente",
				Vector2(_tu.velocity.x, _tu.velocity.z).length()])
	_tira = false
	match _modo:
		"gara":
			_gara(passo)
		"palla" when _solo_freccia:
			_segue_la_freccia(passo)
		"palla":
			_palla(passo)
		"scontro" when _fermo_sempre:
			_conta_chi_si_vede(passo)
		"scontro":
			_scontro(passo)
	if _sul_fuoco and not _tira:
		_pollice_sul_fuoco(false)
	_conta_le_uscite()


# ------------------------------------------------------------------ le tre partite

func _gara(passo: float) -> void:
	var b := _arena.bandiere()
	var toccate := _arena.bandiere_di(_tu)
	# Un colpo preso riporta all'ultima bandiera: il conto è quello dell'arena.
	if _arena.colpi_incassati(_tu) > _colpito:
		_colpito = _arena.colpi_incassati(_tu)
		_diario("riparte da %s (colpo %d)" % [_dove(_tu.global_position), _colpito])
	if toccate >= 1 and _prima_bandiera < 0.0:
		_prima_bandiera = _tempo
	if toccate >= b.quante():
		_verde = true
		_diario("settima bandiera: %.1f s, %d salti" % [_tempo, _salti.size()])
		return
	var meta := b.dove(toccate)
	if not meta.is_equal_approx(_meta):
		if _meta != Vector3.INF:
			_diario("bandiera %d" % toccate)
		_meta = meta
		_ricalcolo = 0.0
	if _solo_freccia:
		_segue_la_freccia(passo)
	else:
		_cammina()


func _palla(passo: float) -> void:
	var palle := _arena.palle()
	var portate := palle.portate_da(_tu)
	_ricarica = maxf(_ricarica - passo, 0.0)
	_conta_i_colpi_a_segno()
	_conta_i_lanci(palle)
	if not _non_spara and portate.is_empty():
		var bersaglio := _chi_colpire_in_palla(passo)
		if bersaglio != null:
			_tira_a(bersaglio)
			return
	if portate.is_empty():
		_mirando = 0.0
		_distanza_di_tiro = 0
		var segnate := _arena.segnate_da(_tu)
		var vicina: Palla = null
		for palla in palle.palle():
			# Una palla caduta sotto l'arena non la vede nessuno: la riporta il cannone.
			if not palla.libera() or segnate.has(palla.indice) or palla.global_position.y < -4.0:
				continue
			if vicina == null or palla.global_position.distance_to(_tu.global_position) \
					< vicina.global_position.distance_to(_tu.global_position):
				vicina = palla
		if vicina == null:
			_leva(0.0)
			return
		_vai_a(vicina.global_position)
		return
	# Con la palla: la porta più vicina, e davanti a lei a qualche metro.
	var porta := 0
	if palle.centro_della_porta(1).distance_to(_tu.global_position) \
			< palle.centro_della_porta(0).distance_to(_tu.global_position):
		porta = 1
	var quanto: float = DISTANZE_DI_TIRO[mini(_distanza_di_tiro, DISTANZE_DI_TIRO.size() - 1)]
	var davanti := palle.davanti_alla_porta(porta, quanto)
	var piano := Vector2(davanti.x - _tu.global_position.x, davanti.z - _tu.global_position.z)
	if piano.length() > 1.5 and _mirando <= 0.0:
		_vai_a(davanti)
		return
	_tira_in_porta(porta, passo)


## **Chi non sa le regole** (`solo_freccia`, tappa 20): non sa dove sono palle e porte. Guarda lo schermo e fa quello che
## dice: gira verso la freccia sul bordo, corre verso il segnalino o la colonna di luce, e quando ha LANCIA e una porta
## grande davanti agli occhi mira con l'arco e la tocca. Non spara mai. Se così arriva a segnare, la PALLA si spiega da
## sola.
var _solo_freccia := false
const PORTA_GRANDE := 230.0     ## punti della tela: la bocca vista da una dozzina di metri


func _segue_la_freccia(passo: float) -> void:
	var palle := _arena.palle()
	_conta_i_lanci(palle)
	var lancia: Button = _comandi.get("_lancia")
	if lancia != null and lancia.visible:
		var porta := _porta_davanti()
		if porta >= 0 or _mirando > 0.0:
			_tira_in_porta(porta if porta >= 0 else _ultima_porta, passo)
			_ultima_porta = porta if porta >= 0 else _ultima_porta
			return
	else:
		_mirando = 0.0
	var mezzo := _vista * 0.5
	var freccia := _comandi.dove_la_freccia()
	if freccia != Vector2.INF:
		# In su è davanti, di lato è di lato, in giù è dietro: ci si gira di quanto dice, e si corre quando è davanti.
		var storta := atan2(freccia.x - mezzo.x, mezzo.y - freccia.y)
		var testa := rad_to_deg(float(_tu.get("_pendenza")))
		_trascina_la_mira(Vector2(storta * 0.5 / (_sensibilita() * _scala()), clampf((testa - PENDENZA_IN_CORSA) * 1.5, -8.0, 8.0)))
		var quanta := 1.0 if absf(storta) < 0.5 else 0.55 if absf(storta) < 1.2 else 0.35
		_leva(quanta)
		_controlla_se_fermo(quanta)
		return
	var dove := _comandi.dove_il_segnalino()
	if dove == Vector2.INF and (palle.colonna_accesa() or _modo == "gara"):
		var camera := _tu.camera()
		var piede := _meta if _modo == "gara" else _arena.guida().meta
		if not camera.is_position_behind(piede):
			dove = camera.unproject_position(piede + Vector3(0, 1.0, 0))
	if dove == Vector2.INF:
		_leva(0.0)
		return
	var focale := mezzo.y / tan(deg_to_rad(_tu.camera().fov) * 0.5)
	var storto := (dove.x - mezzo.x) / focale
	var pendenza := rad_to_deg(float(_tu.get("_pendenza")))
	_trascina_la_mira(Vector2(storto * 0.5 / (_sensibilita() * _scala()), clampf((pendenza - PENDENZA_IN_CORSA) * 1.5, -8.0, 8.0)))
	var spinta := 1.0 if absf(storto) < 0.35 else 0.55
	# Contro uno spigolo ci si scansa dalla parte libera, come fa chiunque lo abbia davanti agli occhi.
	if _fermo > 0.25:
		_scansa = 0.5
		var lato := _tu.global_transform.basis.x
		var avanti := -_tu.global_transform.basis.z
		_scansa_verso = 1.0 if _libero(avanti * 0.8 + lato * 1.2) >= _libero(avanti * 0.8 - lato * 1.2) else -1.0
	if _scansa > 0.0 and _leva_giu:
		_scansa -= passo
		_trascina(DITO_LEVA, _punto(LEVA) + Vector2(_scansa_verso * 0.85, -0.5) * Comandi.RAGGIO_LEVA)
	else:
		_leva(spinta)
	_controlla_se_fermo(spinta)


var _scansa := 0.0
var _scansa_verso := 1.0


## Quanti metri ci sono liberi in una direzione, all'altezza delle ginocchia (fino a tre).
func _libero(verso: Vector3) -> float:
	var da := _tu.global_position + Vector3(0, 0.6, 0)
	var urto := _arena.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(da, da + verso.normalized() * 3.0, Strati.SOLIDO))
	return 3.0 if urto.is_empty() else da.distance_to(urto["position"])


var _ultima_porta := 0


## La porta che si vede intera davanti, e grande abbastanza da provarci; -1 se non ce n'è.
func _porta_davanti() -> int:
	var palle := _arena.palle()
	var camera := _tu.camera()
	for i in palle.porte().size():
		var base: Transform3D = palle.porte()[i]["base"]
		var a := base * Vector3(-Palle.LARGA * 0.5, 1.2, 0)
		var b := base * Vector3(Palle.LARGA * 0.5, 1.2, 0)
		if camera.is_position_behind(a) or camera.is_position_behind(b):
			continue
		var qui := camera.unproject_position(a)
		var li := camera.unproject_position(b)
		var schermo := Rect2(Vector2.ZERO, _vista).grow(-20.0)
		if schermo.has_point(qui) and schermo.has_point(li) and absf(qui.x - li.x) > PORTA_GRANDE \
				and _si_vede(palle.centro_della_porta(i), null):
			return i
	return -1


func _tira_in_porta(porta: int, passo: float) -> void:
	var palle := _arena.palle()
	# Fermo davanti alla porta: si gira verso la bocca e si alza o abbassa la mira
	# finché l'anello dell'arco cade dentro. È l'arco che vede chi gioca.
	_leva(0.0)
	_mirando += passo
	var bocca := palle.centro_della_porta(porta)
	_metti_nel_mirino(bocca, false)
	var velocita := Palle.velocita_del_lancio(-_tu.camera().global_transform.basis.z)
	var strada := palle.traiettoria(palle.da_dove_si_lancia(_tu, velocita), velocita)
	var batte := strada[strada.size() - 1]
	var lancia: Button = _comandi.get("_lancia")
	_dopo_il_lancio = maxf(_dopo_il_lancio - passo, 0.0)
	if palle.porta_di(batte) == porta and lancia != null and lancia.visible and _tasto_su_fra == 0 \
			and _dopo_il_lancio <= 0.0:
		_dopo_il_lancio = 0.8
		_lanci += 1
		_diario("LANCIA da %.1f m" % Vector2(bocca.x - _tu.global_position.x,
				bocca.z - _tu.global_position.z).length())
		_premi(lancia)
		_mirando = 0.0
		return
	# Corto: si alza la mira; lungo, o sopra la porta: si abbassa. Di poco quando si è vicini:
	# a scatti fissi di un grado la mira scavalcava la bocca avanti e indietro, e nella prova
	# registrata del 24/10 non ha mai lanciato.
	var scarto := Vector2(batte.x - _tu.global_position.x, batte.z - _tu.global_position.z).length() \
			- Vector2(bocca.x - _tu.global_position.x, bocca.z - _tu.global_position.z).length()
	if batte.y > bocca.y + 1.2:
		scarto = maxf(scarto, 1.0)
	var dy := clampf(scarto * 1.2, -6.0, 6.0)
	if absf(dy) < 0.6:
		dy = signf(scarto) * 0.6
	_trascina_la_mira(Vector2(0, dy))
	if _mirando > PAZIENZA_DI_MIRA:
		_distanza_di_tiro += 1
		_mirando = 0.0
		_diario("nessun arco dentro la porta: ci si avvicina")


## **Nella PALLA il pilota spara** (tappa 13, blocco B). Fino alla tappa 12 non sparava
## mai, e un giocatore vero sì: un colpo fa cadere la palla che l'altro ha in mano. Con una
## palla in mano va in porta; senza, spara a chi porta palle entro `PORTATA_PALLA` e a
## chiunque gli arrivi entro `ADDOSSO`, se si vede; dopo `PAZIENZA_DI_TIRO` secondi sullo
## stesso bersaglio lo lascia stare per tre secondi, come chi capisce che non lo prende. Il
## primo giro (13/11/2026, fino a 4 s su chiunque entro 8 m e anche con la palla in mano)
## sparava 32 colpi a partita e segnava 2 gol invece di 6. Con `non_spara` gioca come prima.
const PORTATA_PALLA := 12.0
const ADDOSSO := 6.0
const PAZIENZA_DI_TIRO := 2.5
var _non_spara := false
var _non_schiva := false
var _su_chi := ""
var _da_quanto := 0.0
var _lasciati := {}


func _chi_colpire_in_palla(passo: float) -> Avversario:
	var palle := _arena.palle()
	for nome: String in _lasciati.keys():
		_lasciati[nome] = float(_lasciati[nome]) - passo
		if float(_lasciati[nome]) <= 0.0:
			_lasciati.erase(nome)
	var scelto: Avversario = null
	var meglio := INF
	for chi in _arena.avversari():
		if chi.global_position.y < SOTTO_L_ARENA or _lasciati.has(String(chi.name)):
			continue
		var petto := chi.global_position + Vector3(0, 1.1, 0)
		var lontano := petto.distance_to(_tu.global_position)
		var porta := not palle.portate_da(chi).is_empty()
		if lontano > (PORTATA_PALLA if porta else ADDOSSO) or not _si_vede(petto, chi):
			continue
		# Chi porta palle conta come se fosse a metà strada.
		var peso := lontano * (0.5 if porta else 1.0)
		if peso < meglio:
			meglio = peso
			scelto = chi
	if scelto == null:
		_su_chi = ""
		_da_quanto = 0.0
		return null
	if String(scelto.name) != _su_chi:
		_su_chi = String(scelto.name)
		_da_quanto = 0.0
	_da_quanto += passo
	if _da_quanto > PAZIENZA_DI_TIRO:
		_lasciati[_su_chi] = 3.0
		_su_chi = ""
		_da_quanto = 0.0
		return null
	return scelto


## Mira al petto e spara quando il petto è vicino al mirino: lo stesso tiro dello SCONTRO.
func _tira_a(bersaglio: Avversario) -> void:
	if _modo == "scontro":
		_di_fianco(bersaglio)
	else:
		_leva(0.3)
	# **Legge il segno d'anticipo** (tappa 15), come chi gioca: mira lì e preme quando si
	# accende. Senza segno mira al corpo, come ha sempre fatto.
	var segno: Vector3 = _tu.segno()
	if _come_lui and not _ci_arriva(bersaglio):
		return
	var scarto := _metti_nel_mirino((segno if segno != Vector3.INF
			else bersaglio.global_position + Vector3(0, 1.1, 0)) + _sbaglio, true)
	if _a_raffica:
		_tira = true
		_scappa = _scappa + root.get_process_delta_time() if scarto.length() > SCAPPATO else 0.0
		if not _sul_fuoco and scarto.length() < COMINCIA_DA and _mira_giu:
			_pollice_sul_fuoco(true)
		elif _sul_fuoco and _scappa > 0.3:
			_pollice_sul_fuoco(false)
		return
	var adesso: bool = _tu.sul_segno() if segno != Vector3.INF and not _come_lui else scarto.length() < CENTRATO
	if adesso and _ricarica <= 0.0 and _tasto_su_fra == 0:
		_colpi += 1
		_ricarica = 0.45
		if _dal_fuoco:
			_alza_dal_fuoco()
		else:
			_premi(_pulsante("FUOCO"))


## **Chi gioca non è una macchina**: ci mette un attimo ad accorgersi di qualcuno, e la mira gli balla attorno. Falso finché non se n'è accorto.
func _ci_arriva(bersaglio: Avversario) -> bool:
	var passo := root.get_process_delta_time()
	if bersaglio != _guardato:
		_guardato = bersaglio
		_lo_guarda_da = 0.0
	_lo_guarda_da += passo
	_prossimo_sbaglio -= passo
	if _prossimo_sbaglio <= 0.0:
		_prossimo_sbaglio = SI_CORREGGE * randf_range(0.6, 1.4)
		var di_lato := _tu.camera().global_basis.x
		_sbaglio_nuovo = di_lato * randfn(0.0, _sbaglia_di) + Vector3.UP * randfn(0.0, _sbaglia_di * 0.6)
	_sbaglio = _sbaglio.lerp(_sbaglio_nuovo, minf(passo * 6.0, 1.0))
	return _lo_guarda_da > SE_NE_ACCORGE


## Il pollice destro passa dallo schermo al bottone d'oro, o torna: si alza, e un decimo dopo è di là.
func _pollice_sul_fuoco(si: bool) -> void:
	if _mira_giu:
		_tocco(DITO_MIRA, _mira_punto, false)
	_mira_giu = false
	_sul_fuoco = si
	_scappa = 0.0
	_colpi += int(si)
	_riappoggia_fra = 4


## Quanto ci mette chi gioca a far uscire un avversario, dal primo colpo che gli dà.
func _conta_le_uscite() -> void:
	if _modo != "scontro":
		return
	var mie := int(_arena._righe_di(_tu).get("eliminazioni", 0))
	if mie > _mie_eliminazioni and not _primo_colpo.is_empty():
		_mie_eliminazioni = mie
		var ultimo: Object = _primo_colpo.keys().reduce(func(a: Variant, b: Object) -> Object: return b if a == null or _primo_colpo[b][1] > _primo_colpo[a][1] else a, null)
		_abbattuti.append(float(_primo_colpo[ultimo][1]) - float(_primo_colpo[ultimo][0]))
		_primo_colpo.erase(ultimo)


func _su_colpo_dato(chi: Object, _punti: int, _muri: int, a_chi: Avversario) -> void:
	if chi == _tu:
		var da: float = _primo_colpo[a_chi][0] if _primo_colpo.has(a_chi) and _tempo - float(_primo_colpo[a_chi][1]) < 8.0 else _tempo
		_primo_colpo[a_chi] = [da, _tempo]


## Nello SCONTRO, dal 22/12/2026, chi è colpito resta lì e il duello dura: il pollice
## sinistro va di lato, cambiando verso ogni secondo scarso, e tiene le distanze. Prima il
## pilota camminava dritto addosso a chi gli sparava, e finiva a tre metri.
func _di_fianco(bersaglio: Avversario) -> void:
	if not _leva_giu:
		return
	var lato := 1.0 if fmod(_tempo, 1.7) < 0.85 else -1.0
	# Chi gioca, con la mira a cui badare, di lato va a tratti: due secondi su cinque.
	if _come_lui and fmod(_tempo, 5.1) > 2.0:
		lato *= 0.15
	var lontano := bersaglio.global_position.distance_to(_tu.global_position)
	var avanti := -0.4 if lontano > 12.0 else (0.5 if lontano < 7.0 else 0.0)
	_trascina(DITO_LEVA, _punto(LEVA) + Vector2(lato * 0.85, avanti) * Comandi.RAGGIO_LEVA)


func _conta_i_colpi_a_segno() -> void:
	var marcatore := float(_comandi.get("_marcatore"))
	if marcatore > _marcatore_prima + 0.05:
		_a_segno += 1
		_diario("a segno (%d su %d colpi)" % [_a_segno, _colpi])
	_marcatore_prima = marcatore


## Lanci e gol di tutti (tappa 13, blocco B): una palla che smette di essere portata ed è
## «lanciata da» chi la portava è un lancio; i gol li dice il segnale della porta.
var _portatori := {}
var _lanci_di := {}
var _gol_di := {}


func _conta_i_lanci(palle: Palle) -> void:
	for palla in palle.palle():
		var prima: Node3D = _portatori.get(palla.indice, null)
		if prima != null and is_instance_valid(prima) and palla.portata_da == null 				and palla.lanciata_da == prima:
			var nome := _nome_di(prima)
			_lanci_di[nome] = int(_lanci_di.get(nome, 0)) + 1
		_portatori[palla.indice] = palla.portata_da


func _su_presa(chi: Node3D, palla: Palla) -> void:
	if chi == _tu:
		_diario("presa la palla %d" % palla.indice)


func _su_gol(_palla: Palla, autore: Node3D) -> void:
	if autore != null:
		_gol_di[_nome_di(autore)] = int(_gol_di.get(_nome_di(autore), 0)) + 1
	if autore != _tu:
		return
	_gol += 1
	_diario("GOL (%d su %d lanci)" % [_gol, _lanci])


## **Il pilota schiva** (tappa 15, blocco B) come farebbe chi gioca: vede sullo schermo un
## dardo che gli arriverà addosso, ci mette `RIFLESSI` secondi ad accorgersene, spinge la
## leva di lato e preme. Con `non_schiva` sta al gioco di prima, per il confronto.
const RIFLESSI := 0.22
var _allarme := -1.0
var _di_lato := 0
var _schivate := 0


func _schiva_se_serve(passo: float) -> void:
	if _di_lato > 0:
		_di_lato -= 1
		if _di_lato == 0:
			_premi(_pulsante("SCHIVATA"))
			_schivate += 1
		return
	if _non_schiva or _comandi.quota_schivata() > 0.0 or _tasto_su_fra > 0:
		return
	var arriva := false
	for dardo: Proiettile in root.get_tree().get_nodes_in_group(Proiettile.GRUPPO):
		if dardo.tiratore == _tu or not dardo.in_volo() \
				or not _tu.camera().is_position_in_frustum(dardo.global_position) \
				or not _si_vede(dardo.global_position, null):
			continue
		var tratti := Balistica.traiettoria(_arena.get_world_3d().direct_space_state, dardo.global_position,
				dardo.verso(), dardo.corsa(), dardo.muri_restanti(), dardo.esclusi())
		if not tratti.is_empty() and float(Balistica.avvicinamento(tratti,
				_tu.global_position + Vector3(0, 0.95, 0))[0]) < 0.8:
			arriva = true
	if not arriva:
		_allarme = -1.0
		return
	_allarme = RIFLESSI if _allarme < 0.0 else _allarme - passo
	if _allarme <= 0.0 and _leva_giu:
		_allarme = -1.0
		if _come_lui and randi() % SCHIVA_UNA_SU != 0:
			_allarme = 1.0
			return
		_di_lato = 2
		_trascina(DITO_LEVA, _punto(LEVA) + Vector2(Comandi.RAGGIO_LEVA * (1.0 if randf() < 0.5 else -1.0), 0))


## Quelli contro cui si gioca: tutti, o gli arancio.
func _nemici() -> Array[Avversario]:
	return _arena.avversari().filter(func(b: Avversario) -> bool: return not b.con_te)


func _scontro(passo: float) -> void:
	_conta_chi_si_vede(passo)
	_ricarica = maxf(_ricarica - passo, 0.0)
	_conta_i_colpi_a_segno()
	_schiva_se_serve(passo)
	if _di_lato > 0:
		return
	if _segue_il_segno:
		_come_chi_gioca(passo)
		return
	var bersaglio: Avversario = null
	for chi in _nemici():
		if chi.global_position.y < SOTTO_L_ARENA:
			continue
		if bersaglio == null or chi.global_position.distance_to(_tu.global_position) \
				< bersaglio.global_position.distance_to(_tu.global_position):
			bersaglio = chi
	if bersaglio == null:
		_leva(0.0)
		return
	var petto := bersaglio.global_position + Vector3(0, 1.1, 0)
	var lontano := petto.distance_to(_tu.global_position)
	# Una pillola vicina si va a prendere, se non c'è nessuno davanti (tappa 15, blocco C).
	if lontano > PORTATA or not _si_vede(petto, bersaglio):
		for p: Dictionary in _arena.pillole().in_campo():
			if (p["dove"] as Vector3).distance_to(_tu.global_position) < 18.0:
				_vai_a(p["dove"])
				return
		# A squadre si va dove si combatte: verso l'arancio più vicino, non in giro per sfere.
		_vai_a(_una_sfera() if _posti != null and not _a_squadre else bersaglio.global_position)
		return
	_tira_a(bersaglio)


## **Chi gioca non sa dove sono gli arancio** (tappa 28): vede quelli sullo schermo, sa da che parte gli arriva un colpo, si ricorda per `SE_LO_RICORDA` secondi dov'era
## l'ultimo, e per il resto va dietro al segno coi metri.
const TIRA_FINO_A := 24.0
const SE_LO_RICORDA := 4.0
var _segue_il_segno := false
var _mai_fuori := false
var _era_li := Vector3.INF
var _era_li_da := 100.0


func _come_chi_gioca(passo: float) -> void:
	_era_li_da += passo
	if _mai_fuori:
		_arena._righe_di(_tu)["vita"] = maxf(float(_arena._righe_di(_tu)["vita"]), 1.01)
	var davanti: Avversario = null
	for chi in _nemici():
		if not _tu.camera().is_position_in_frustum(chi.global_position + Vector3(0, 1.1, 0)) or not _si_vede(chi.global_position + Vector3(0, 1.1, 0), chi):
			continue
		# Chi ha già davanti se lo tiene, se non è molto più lontano.
		if davanti == null or _quanto_pesa(chi) < _quanto_pesa(davanti):
			davanti = chi
	if davanti != null:
		_era_li = davanti.global_position
		_era_li_da = 0.0
		if davanti.global_position.distance_to(_tu.global_position) < TIRA_FINO_A:
			_tira_a(davanti)
		else:
			_vai_a(davanti.global_position)
		return
	if _era_li_da < SE_LO_RICORDA and _era_li.distance_to(_tu.global_position) > 2.0:
		_vai_a(_era_li)
		return
	var segno := _arena.squadre().dove_si_combatte()
	if segno != Vector3.INF:
		_vai_a(segno)
	elif _meta != Vector3.INF:
		_cammina()


func _quanto_pesa(chi: Avversario) -> float:
	return chi.global_position.distance_to(_tu.global_position) * (0.7 if chi == _guardato else 1.0)


## Nelle mappe a posti, quando non c'è nessuno davanti, si va a prendere una sfera, come chi gira la
## mappa per vederla: quella del posto dove si è stati di meno, e finché c'è quella.
var _sfera := Vector3.INF


func _una_sfera() -> Vector3:
	if not Potenziamenti.disponibili.has(_sfera):
		_sfera = Vector3.INF
		var meno := INF
		for dove in Potenziamenti.disponibili:
			var posto := Posti.posto_di(_arena.pianta(), dove)
			var stato := float(_posti._secondi.get("TU", {}).get(posto, 0.0)) \
					+ dove.distance_to(_tu.global_position) * 0.1
			if stato < meno:
				meno = stato
				_sfera = dove
	if _sfera == Vector3.INF:
		return _nemici()[0].global_position
	return _sfera


# ------------------------------------------------------------------ le misure della tappa 12

## Un colpo preso, nell'istante in cui arriva: chi ha sparato è ancora dove stava, e chi è
## stato preso non è ancora ricomparso (la ricomparsa è differita). Conta quando conta per
## l'arena: dopo il VIA e prima della fine.
func _su_colpo_preso(chi: Object, _punti: int, _muri: int) -> void:
	if not _arena.in_sfida() or bool(_arena.get("_finita")) or _arena.conto_alla_rovescia() > 0.0:
		return
	var nome := _nome_di(chi)
	var metri := (chi as Node3D).global_position.distance_to(_tu.global_position) \
			if chi is Node3D else -1.0
	_presi.append({"t": _tempo, "chi": nome, "prima": _arena.bandiere_di(_tu) == 0})
	if chi is Node3D:
		_era_li = (chi as Node3D).global_position
		_era_li_da = 0.0
	if _modo == "scontro":
		_conta_di_fila(nome, metri)
	var bandiere := ""
	if _modo == "gara":
		bandiere = ", bandiere: TU %d, %s %d" % [_arena.bandiere_di(_tu), nome, _arena.bandiere_di(chi)]
	# A chi mirava: un dardo tirato a un altro prende chi gli passa davanti.
	var mirava := ""
	if chi is Avversario:
		var suo: Node3D = (chi as Avversario).bersaglio
		mirava = ", mirava a %s" % (_nome_di(suo) if suo != null else "nessuno")
		if suo != null and _modo == "gara":
			mirava += " (%d bandiere)" % _arena.bandiere_di(suo)
	_diario("COLPITO DA %s a %.1f m%s%s" % [nome, metri, bandiere, mirava])


## **Da piena a un colpo dalla fine** (tappa 26, la critica: «in 0,8 secondi»): dal primo al quarto colpo, contati sui passi della fisica, e chi li ha dati. Se in mezzo la
## vita ha ricominciato a tornare è un'altra storia, e non si conta.
func _conta_di_fila(nome: String, metri: float) -> void:
	var adesso := float(Engine.get_physics_frames()) / Engine.physics_ticks_per_second
	if not _di_fila.is_empty() and adesso - float(_di_fila[-1][0]) >= Arena.SENZA_COLPI:
		_di_fila.clear()
	var resta := _arena.vita_di(_tu)
	if resta >= Arena.COLPI_PER_USCIRE - 1.001:
		_di_fila.clear()
	elif _di_fila.is_empty():
		return
	_di_fila.append([adesso, nome, metri])
	if resta > 1.001 or _di_fila.size() < 4:
		return
	_al_quarto.append(adesso - float(_di_fila[0][0]))
	_diario("DI FILA %.2f s dal primo al quarto: %s" % [_al_quarto[-1], ", ".join(PackedStringArray(_di_fila.map(
			func(c: Array) -> String: return "%s %.1f m +%.2f" % [c[1], c[2], float(c[0]) - float(_di_fila[0][0])])))])
	_di_fila.clear()


## Un bersaglio bonus preso da chiunque. Prima del VIA un disco non si lascia prendere
## (`BersaglioBonus.conta`), quindi qui arriva solo quello che vale. Doppio con i PUNTI
## DOPPI, come lo conta l'arena.
func _su_disco(chi: Object, punti: int, bonus: BersaglioBonus) -> void:
	var potenziamenti: Potenziamenti = _arena.get("_potenziamenti")
	if potenziamenti != null and potenziamenti.ha(chi, "doppio"):
		punti *= 2
	var nome := _nome_di(chi)
	_dai_dischi[nome] = int(_dai_dischi.get(nome, 0)) + punti
	_diario("disco da %d preso da %s (+%d)" % [bonus.valore, nome, punti])


## Un avversario è sullo schermo se il mezzo del corpo sta nell'inquadratura e fra la camera
## e lui non c'è un muro. Si conta il più vicino.
func _conta_chi_si_vede(passo: float) -> void:
	var camera := _tu.camera()
	var vicino := INF
	for chi in _nemici():
		var mezzo := chi.global_position + Vector3(0, Avversario.ALTEZZA_CORPO * 0.5, 0)
		if not camera.is_position_in_frustum(mezzo) or not _si_vede(mezzo, chi):
			continue
		vicino = minf(vicino, camera.global_position.distance_to(mezzo))
	if vicino <= Avversario.PORTATA_ALONE:
		_in_vista_15 += passo
	if vicino <= Avversario.PORTATA_NOMI_APERTA:
		_in_vista_40 += passo
	if _posti != null:
		_dove_non_si_vede(vicino <= Avversario.PORTATA_NOMI_APERTA, passo)
	var accanto := vicino < INF
	for chi in _nemici():
		accanto = accanto or chi.global_position.distance_to(_tu.global_position) <= Avversario.PORTATA_ALONE
	_da_solo = 0.0 if accanto else _da_solo + passo
	if _da_solo > _da_solo_massimo:
		_da_solo_massimo = _da_solo
		_da_solo_dove = "a %.0f s in %s" % [_tempo, _dove(_tu.global_position)]
	if _posti != null:
		_posti.segui(passo)
	if _calca != null:
		_calca.segui(passo)


## Posto per posto, i secondi in cui non si vede un avversario e quelli passati lì; e perché: si è fuori, non c'è nessuno vicino, o c'è ma lo copre un muro o le spalle.
var _senza_vedere := {}
var _perche_no := {"fuori": 0.0, "nessuno entro 20 m": 0.0, "vicino, ma coperto o alle spalle": 0.0}


func _dove_non_si_vede(si_vede: bool, passo: float) -> void:
	var posto := Posti.posto_di(_arena.pianta(), _tu.global_position)
	var conto: Array = _senza_vedere.get_or_add(posto, [0.0, 0.0])
	conto[1] += passo
	if si_vede:
		return
	conto[0] += passo
	var vicini := _nemici().any(func(chi: Avversario) -> bool: return chi.global_position.distance_to(_tu.global_position) < 20.0)
	_perche_no["fuori" if _arena.fuori() else "vicino, ma coperto o alle spalle" if vicini else "nessuno entro 20 m"] += passo


## **Il problema 5 di `PROBLEMI.md`** (tappa 13, blocco A): quanto schermo copre un solido
## **più vicino del personaggio**. Una griglia di 16 × 9 raggi dalla camera; un raggio
## conta se tocca un solido prima del petto e se quel solido non è un piano su cui si
## cammina (normale con y sopra 0,7: pavimenti e piano delle rampe si guardano dall'alto e
## non coprono niente). Un fotogramma ha il muro «in faccia» se ne è coperto il 40 %.
## Ogni volta che succede, il diario dice per quanto, quale pezzo e dove stava la camera.
const GRIGLIA_MURI := Vector2i(16, 9)
const IN_FACCIA := 0.4
var _secondi_in_faccia := 0.0
var _copertura_sommata := 0.0
var _fotogrammi_misurati := 0
var _episodio := {}
var _episodi: Array[Dictionary] = []
## Le ampiezze della sfumatura messe a confronto sulla stessa strada: da, a (metri).
## Il terzo numero, se c'è, è il margine sul pavimento che si vede (nel gioco 0,35).
const PROVE_SFUMA := [[0.0, 0.0], [0.9, 1.5], [1.5, 2.1], [1.8, 2.5], [2.2, 3.0], [1.8, 2.5, 0.1]]
var _per_prova: Array[Dictionary] = []
var _diradati_sommati := 0
var _triangoli_sommati := 0
var _triangoli_massimi := 0
var _facce := {}
const InVista := preload("res://tools/personaggio_in_vista.gd")
## **Chi gioca vede il suo personaggio**: nascosto per più di tanti secondi su sessanta, è rosso (tappa 18, passo 8; fino
## ad allora il numero si stampava e basta, 4,9 s compresi). In 29 partite la media è 2 s, e una sola passa i 5: con
## quattro ne diventava rossa una su sette per caso. La stessa domanda, sempre negli stessi punti, la fa
## `tools/prova_camera.gd`.
const NASCOSTO_AL_MASSIMO := 5.0
var _senza_corpo := 0.0
var _ingombra := 0.0
var _senza_corpo_dove := {}
var _senza_corpo_perche := {}
var _camera_dentro := 0.0


## I triangoli disegnati col materiale che scarta pixel: è quello che costa sull'iPhone.
func _triangoli_diradati() -> int:
	var fuori := 0
	for i in Arena._accesi.size():
		if Arena._accesi[i] == 1 and is_instance_valid(Arena._sfumabili[i]):
			fuori += (Arena._sfumabili[i].mesh as ArrayMesh).surface_get_array_index_len(0) / 3 \
					if Arena._sfumabili[i].mesh is ArrayMesh else 12
	for tratti in Arena._a_tratti:
		if tratti._quanti == 0:
			continue
		# Quanti triangoli ha ogni elemento: si conta una volta.
		if not _facce.has(tratti):
			var facce := PackedInt32Array()
			facce.resize(tratti._accesi.size())
			var indici: PackedInt32Array = tratti._pieno.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
			var inizi := tratti._tratti.map(func(t: Vector2i) -> int: return t.x)
			for i in range(0, indici.size(), 3):
				var k := inizi.bsearch(indici[i], false) - 1
				if k >= 0 and indici[i] < tratti._tratti[k].y:
					facce[k] += 1
			_facce[tratti] = facce
		for k in tratti._accesi.size():
			fuori += _facce[tratti][k] * tratti._accesi[k]
	return fuori


func _conta_i_muri(passo: float) -> void:
	var camera := _tu.camera()
	var occhio := camera.global_position
	var petto := occhio.distance_to(_tu.global_position + Vector3(0, 1.1, 0))
	var spazio := _arena.get_world_3d().direct_space_state
	var coperti := 0
	var sopra := 0
	var pezzi := {}
	# Quello che sta a ridosso della camera è diradato (`Arena.sfuma`): metà dei puntini c'è
	# a metà fra i due estremi, e lì il raggio passa oltre. Le altre ampiezze di prova si
	# contano sulla stessa strada, con la stessa protezione del pavimento.
	var da := Arena.sfumato_fino() * (Arena.SFUMA_DA + Arena.SFUMA_A) * 0.5 / Arena.SFUMA_DA
	var pavimento := float(_tu.call("_pavimento_in_vista"))
	var soglie: Array[float] = []
	for prova: Array in PROVE_SFUMA:
		var margine := float(prova[2]) if prova.size() > 2 else 0.35
		var q := clampf((pavimento - margine) / maxf(float(prova[1]), 0.001), 0.0, 1.0) if float(prova[1]) > 0.0 else 0.0
		soglie.append(q * (float(prova[0]) + float(prova[1])) * 0.5)
	var coperti_per_prova: Array[int] = []
	coperti_per_prova.resize(PROVE_SFUMA.size())
	coperti_per_prova.fill(0)
	for j in GRIGLIA_MURI.y:
		for i in GRIGLIA_MURI.x:
			var p := Vector2((i + 0.5) / GRIGLIA_MURI.x, (j + 0.5) / GRIGLIA_MURI.y) * _vista
			var verso := camera.project_ray_normal(p)
			# Tutti i solidi lungo il raggio fino al petto, in ordine.
			var urti: Array[Dictionary] = []
			var partenza := occhio
			for tentativo in 5:
				var domanda := PhysicsRayQueryParameters3D.create(partenza, occhio + verso * petto, Strati.SOLIDO)
				var u := spazio.intersect_ray(domanda)
				if u.is_empty():
					break
				urti.append(u)
				partenza = (u["position"] as Vector3) + verso * 0.02
			for k in PROVE_SFUMA.size():
				for u in urti:
					if occhio.distance_to(u["position"]) >= soglie[k] or _resta_pieno(u["collider"]):
						if (u["normal"] as Vector3).y <= 0.7:
							coperti_per_prova[k] += 1
						break
			var urto := {}
			for u in urti:
				if occhio.distance_to(u["position"]) >= da or _resta_pieno(u["collider"]):
					urto = u
					break
			if urto.is_empty() or (urto["normal"] as Vector3).y > 0.7:
				continue
			coperti += 1
			if (urto["normal"] as Vector3).y < -0.5:
				sopra += 1
			var nome := _nome_del_pezzo(urto["collider"])
			pezzi[nome] = int(pezzi.get(nome, 0)) + 1
	var copertura := float(coperti) / float(GRIGLIA_MURI.x * GRIGLIA_MURI.y)
	if _per_prova.is_empty():
		for k in PROVE_SFUMA.size():
			_per_prova.append({"secondi": 0.0, "somma": 0.0})
	for k in PROVE_SFUMA.size():
		var c := float(coperti_per_prova[k]) / float(GRIGLIA_MURI.x * GRIGLIA_MURI.y)
		_per_prova[k]["somma"] = float(_per_prova[k]["somma"]) + c
		if c >= IN_FACCIA:
			_per_prova[k]["secondi"] = float(_per_prova[k]["secondi"]) + passo
	_copertura_sommata += copertura
	# Quanti pezzi portano la copia diradata (`Arena.avvicina`): è il costo sulla scheda.
	var accesi := 0
	for acceso in Arena._accesi:
		accesi += acceso
	_diradati_sommati += accesi
	# E la camera: quanto si resta senza vedere il proprio personaggio, e se finisce dentro un solido.
	var qui := _dove(_tu.global_position.snappedf(8.0))
	var non_si_vede: String = "" if _tu.in_prima_persona() else InVista.perche_no(_tu)
	if InVista.INGOMBRA.has(non_si_vede):
		_ingombra += passo
	elif non_si_vede != "":
		_senza_corpo += passo
		_senza_corpo_perche[non_si_vede] = snappedf(float(_senza_corpo_perche.get(non_si_vede, 0.0)) + passo, 0.01)
		_senza_corpo_dove[qui] = float(_senza_corpo_dove.get(qui, 0.0)) + passo
	var dentro := PhysicsPointQueryParameters3D.new()
	dentro.position = occhio
	dentro.collision_mask = Strati.SOLIDO
	if not spazio.intersect_point(dentro, 1).is_empty():
		_camera_dentro += passo
		_diario("camera dentro un solido in %s" % _dove(occhio))
	var triangoli := _triangoli_diradati()
	_triangoli_sommati += triangoli
	_triangoli_massimi = maxi(_triangoli_massimi, triangoli)
	_fotogrammi_misurati += 1
	if copertura >= IN_FACCIA:
		_secondi_in_faccia += passo
		if _episodio.is_empty():
			_episodio = {"da": _tempo, "fino": _tempo, "massimo": 0.0, "pezzi": {}, "sopra": 0,
					"coperti": 0, "dove": _tu.global_position, "braccio": INF, "spalla": INF,
					"sfuma": INF, "pavimento": INF}
		_episodio["fino"] = _tempo
		_episodio["massimo"] = maxf(float(_episodio["massimo"]), copertura)
		_episodio["sopra"] = int(_episodio["sopra"]) + sopra
		_episodio["coperti"] = int(_episodio["coperti"]) + coperti
		for nome: String in pezzi:
			_episodio["pezzi"][nome] = int(_episodio["pezzi"].get(nome, 0)) + int(pezzi[nome])
		var braccio := _tu.get("_braccio") as SpringArm3D
		_episodio["braccio"] = minf(float(_episodio["braccio"]), braccio.get_hit_length())
		_episodio["spalla"] = minf(float(_episodio["spalla"]), braccio.position.x)
		_episodio["sfuma"] = minf(float(_episodio["sfuma"]), Arena.sfumato_fino())
		_episodio["pavimento"] = minf(float(_episodio["pavimento"]), pavimento)
	elif not _episodio.is_empty():
		_chiudi_episodio()


func _i_piu_lunghi(dove: Dictionary) -> Array:
	var chi := dove.keys()
	chi.sort_custom(func(a: String, b: String) -> bool: return dove[a] > dove[b])
	return chi.slice(0, 4).map(func(c: String) -> String: return "%s %.1f" % [c, dove[c]])


## Nelle mappe a posti i pezzi pieni non si diradano (`Posti.Cantiere.metti`): da vicino coprono.
func _resta_pieno(corpo: Object) -> bool:
	if not (corpo is Node) or not Posti.e_a_posti(_arena.pianta()):
		return false
	for voce in [&"rampe", &"scivoli", &"rocce", &"soffitti"]:
		if (corpo as Node).has_meta(voce):
			return true
	if (corpo as Node).has_meta(&"zona"):
		return not bool(_arena.pianta()["zone"][int((corpo as Node).get_meta(&"zona"))].get("sospesa", false))
	return (corpo as Node).has_meta(&"muro") \
			and Posti.resta_pieno(_arena.pianta()["muri"][int((corpo as Node).get_meta(&"muro"))])


func _chiudi_episodio() -> void:
	var e := _episodio
	_episodio = {}
	_episodi.append(e)
	var chi := ""
	var quanti := 0
	for nome: String in e["pezzi"]:
		if int(e["pezzi"][nome]) > quanti:
			quanti = int(e["pezzi"][nome])
			chi = nome
	_diario("muro in faccia per %.1f s (da %.1f), fino al %d %%: %s, sopra la camera %d %% · braccio %.1f m, spalla %.2f m, diradato fino a %.1f m (pavimento a %.1f), in %s"
			% [float(e["fino"]) - float(e["da"]) + 1.0 / 30.0, float(e["da"]), roundi(float(e["massimo"]) * 100.0),
			chi, roundi(100.0 * float(e["sopra"]) / maxf(float(e["coperti"]), 1.0)), float(e["braccio"]),
			float(e["spalla"]), float(e["sfuma"]), float(e["pavimento"]), _dove(e["dove"])])


func _nome_del_pezzo(corpo: Object) -> String:
	if not (corpo is Node):
		return "?"
	var nodo := corpo as Node
	if nodo.is_in_group(Arena.GRUPPO_RAMPE):
		return "rampa"
	if nodo.has_meta(&"muro"):
		var muri: Array = (_arena.get("_pianta") as Dictionary)["muri"]
		return "muro «%s»" % String((muri[int(nodo.get_meta(&"muro"))] as Dictionary).get("nome", "?"))
	if nodo.has_meta(&"zona"):
		return "piano della zona %d" % int(nodo.get_meta(&"zona"))
	return "%s %s %s" % [nodo.name, str(nodo.get_groups()), _dove((nodo as Node3D).global_position) if nodo is Node3D else ""]


## Un cartello nuovo al centro: `Comandi.annuncia` rimette il suo tempo a 1,6 s, quindi
## basta vederlo risalire (anche quando il testo è lo stesso di prima).
func _guarda_il_cartello() -> void:
	var resta := float(_comandi.get("_tempo_avviso"))
	if resta > _resta_annuncio + 0.01 and _comandi.testo_annunciato() != "":
		_annunci.append({"t": _tempo, "testo": _comandi.testo_annunciato()})
		_diario("cartello: %s" % _comandi.testo_annunciato())
	_resta_annuncio = resta
	if _comandi.testo_del_consiglio() != _consiglio:
		_diario("consiglio: %s" % (_comandi.testo_del_consiglio() if _comandi.testo_del_consiglio() != "" else "fatto"))
		_consiglio = _comandi.testo_del_consiglio()


## I due numeri del blocco F: i «TI HA COLPITO …» coperti da un altro cartello prima della
## loro fine, e i «NON SEI PIÙ PRIMO» del primo mezzo minuto.
func _conto_dei_cartelli() -> String:
	var colpito := 0
	var coperti := 0
	var superato := 0
	for i in _annunci.size():
		var testo := String(_annunci[i]["testo"])
		if testo.begins_with("NON SEI PIÙ PRIMO") and float(_annunci[i]["t"]) <= 30.0:
			superato += 1
		if testo.begins_with("TI HA COLPITO"):
			colpito += 1
			if i + 1 < _annunci.size() and float(_annunci[i + 1]["t"]) - float(_annunci[i]["t"]) < 1.6:
				coperti += 1
	return "cartelli %d · «TI HA COLPITO…» coperti prima della fine: %d su %d · «NON SEI PIÙ PRIMO» nei primi 30 s: %d" \
			% [_annunci.size(), coperti, colpito, superato]


## La gara con gli avversari è combattuta (`PROBLEMI.md` 12, 13 e 14) se qualcuno la chiude al traguardo fra
## 40 e 60 secondi (il giro è di 42-59: più in fretta vuol dire che gli avversari corrono più di chi gioca); se
## alla prima bandiera si arriva in 9 s e senza un colpo (prima della tappa 12: 20 s e tre ritorni in
## griglia); se nessuno colpisce tre volte in sei secondi chi riparte; e se quando il primo chiude chi
## corre soltanto gli sta a due bandiere, non di più (prima: a tre, quattro o cinque). Vuoto, o cosa non va.
func _combattuta() -> String:
	var mie := _arena.bandiere_di(_tu)
	var tutte := _arena.bandiere().quante()
	var prime := _presi.filter(func(c: Dictionary) -> bool: return bool(c["prima"])).size()
	if float(_arena.get("_tempo")) <= 0.0:
		return "nessuno ha chiuso la gara nel suo tempo"
	if _tempo < 40.0 or _tempo > 60.0:
		return "la gara si è chiusa in %.1f s" % _tempo
	if _prima_bandiera < 0.0 or _prima_bandiera > 9.0:
		return "la prima bandiera a %.1f s" % _prima_bandiera
	if prime > 0:
		return "%d colpi presi prima della prima bandiera" % prime
	if _serie()[0] >= 3:
		return "%d colpi in sei secondi da %s" % _serie()
	return "" if mie >= tutte - 2 else "il primo ha chiuso con TU a %d bandiere su %d" % [mie, tutte]


## Il numero più alto di colpi dallo stesso avversario dentro sei secondi.
func _serie() -> Array:
	var meglio := 0
	var chi_meglio := ""
	for i in _presi.size():
		var quanti := 0
		for j in range(i, _presi.size()):
			if _presi[j]["chi"] == _presi[i]["chi"] \
					and float(_presi[j]["t"]) - float(_presi[i]["t"]) < 6.0:
				quanti += 1
		if quanti > meglio:
			meglio = quanti
			chi_meglio = _presi[i]["chi"]
	return [meglio, chi_meglio]


func _serie_piu_fitta() -> String:
	return "%d di %s" % _serie() if _serie()[0] > 0 else "nessun colpo"


func _nome_di(chi: Object) -> String:
	if chi is Avversario:
		return (chi as Avversario).personaggio
	return "TU" if chi == _tu else "?"


# ------------------------------------------------------------------ camminare

## Verso un punto che si muove (una palla, un avversario): la strada si rifà spesso.
func _vai_a(dove: Vector3) -> void:
	if _meta == Vector3.INF or dove.distance_to(_meta) > 1.5:
		_meta = dove
		_ricalcolo = 0.0
	_cammina()


## Un passo sulla strada verso `_meta`: si gira la visuale verso il prossimo punto col
## pollice destro, e si spinge la leva tanto più quanto più si è girati giusti.
func _cammina() -> void:
	_ricalcolo -= root.get_process_delta_time()
	if _ricalcolo <= 0.0 or _strada.is_empty():
		_ricalcolo = RICALCOLO
		var mappa := _arena.get_world_3d().navigation_map
		_strada = NavigationServer3D.map_get_path(mappa, _tu.global_position, _meta, true)
		_passo = 0
	var qui := _tu.global_position
	while _passo < _strada.size() - 1 and Vector2(_strada[_passo].x - qui.x,
			_strada[_passo].z - qui.z).length() < VICINO:
		_passo += 1
	var prossimo := _meta if _strada.is_empty() else _strada[_passo]
	var verso := Vector2(prossimo.x - qui.x, prossimo.z - qui.z)
	if verso.length() < 0.05:
		_leva(0.0)
		return
	var sbaglio := _gira_verso(verso)
	var spinta := 1.0 if absf(sbaglio) < 0.6 else (0.4 if absf(sbaglio) < 1.2 else 0.0)
	_leva(spinta)
	_controlla_se_fermo(spinta)


## Gira la visuale verso `verso` (in pianta) e tiene la testa in corsa. Rende di quanto
## si è ancora storti, in radianti.
func _gira_verso(verso: Vector2) -> float:
	var voluto := atan2(-verso.x, -verso.y)
	var sbaglio := wrapf(voluto - _tu.global_rotation.y, -PI, PI)
	var scala := _scala()
	var dx := -sbaglio / (_sensibilita() * scala)
	var pendenza := rad_to_deg(float(_tu.get("_pendenza")))
	var dy := 0.0
	if absf(pendenza - PENDENZA_IN_CORSA) > 2.0:
		dy = -deg_to_rad(PENDENZA_IN_CORSA - pendenza) / (_sensibilita() * scala)
	_trascina_la_mira(Vector2(dx, dy))
	return sbaglio


## Porta `punto` sotto il mirino trascinando, guardando dove cade sullo schermo. Rende lo
## scarto rimasto, in punti della tela.
func _metti_nel_mirino(punto: Vector3, anche_in_alto: bool) -> Vector2:
	var camera := _tu.camera()
	if camera.is_position_behind(punto):
		var verso := Vector2(punto.x - _tu.global_position.x, punto.z - _tu.global_position.z)
		_gira_verso(verso)
		return Vector2.INF
	var scarto := camera.unproject_position(punto) - _vista * 0.5
	var focale := _vista.y * 0.5 / tan(deg_to_rad(camera.fov) * 0.5)
	var guadagno := 0.8 / (focale * _sensibilita() * _scala())
	_trascina_la_mira(Vector2(scarto.x * guadagno, scarto.y * guadagno if anche_in_alto else 0.0))
	return scarto


func _si_vede(punto: Vector3, chi: Node3D) -> bool:
	var occhio := _tu.camera().global_position
	var domanda := PhysicsRayQueryParameters3D.create(occhio, punto, Strati.SOLIDO)
	var urto := _arena.get_world_3d().direct_space_state.intersect_ray(domanda)
	return urto.is_empty() or urto.get("collider") == chi


func _controlla_se_fermo(spinta: float) -> void:
	var corsa := Vector2(_tu.velocity.x, _tu.velocity.z).length()
	if spinta < 0.5 or corsa > 0.6:
		_fermo = 0.0
		_prossimo_salto = FERMO_SALTA
		return
	_fermo += root.get_process_delta_time()
	if _fermo >= FERMO_ROSSO:
		_rosso = "fermo %.1f s spingendo, in %s" % [_fermo, _dove(_tu.global_position)]
	elif _fermo >= _prossimo_salto and _tasto_su_fra == 0:
		_prossimo_salto += FERMO_SALTA
		_salti.append("%.1f s in %s" % [_tempo, _dove(_tu.global_position)])
		_diario("salta per sbloccarsi, in %s" % _dove(_tu.global_position))
		_premi(_pulsante("SALTA"))


# ------------------------------------------------------------------ i pollici

func _leva(spinta: float) -> void:
	if not _leva_giu:
		return
	var centro := _punto(LEVA)
	_trascina(DITO_LEVA, centro + Vector2(0, -Comandi.RAGGIO_LEVA * spinta))


func _appoggia_la_mira() -> void:
	if _dal_fuoco or _sul_fuoco:
		var fuoco := _pulsante("FUOCO")
		if fuoco == null or not fuoco.visible:
			_riappoggia_fra = 2
			return
		_mira_punto = fuoco.get_global_rect().get_center()
	else:
		_mira_punto = _punto(MIRA)
	_mira_percorso = 0.0
	_tocco(DITO_MIRA, _mira_punto, true)
	_mira_giu = true


## Il dito si alza dal fuoco: è un colpo. Fra due fotogrammi è di nuovo sul bottone.
func _alza_dal_fuoco() -> void:
	if not _mira_giu:
		return
	_tocco(DITO_MIRA, _mira_punto, false)
	_mira_giu = false
	_riappoggia_fra = 2


## Il pollice destro trascina di `quanto`, al massimo `PASSO_MASSIMO` per fotogramma.
## Uscito dal suo riquadro si alza (ha già trascinato: non è un colpo) e si riappoggia.
func _trascina_la_mira(quanto: Vector2) -> void:
	if not _mira_giu:
		return
	quanto = quanto.limit_length(PASSO_LENTO if _come_lui else PASSO_MASSIMO)
	if quanto.length() < 0.5:
		return
	var dove := _mira_punto + quanto
	var riquadro := Rect2(RIQUADRO_MIRA.position * _vista, RIQUADRO_MIRA.size * _vista)
	if _dal_fuoco or _sul_fuoco:
		# Fin dove arriva un pollice partito dall'angolo: a destra e in basso c'è il bordo.
		riquadro = Rect2(Vector2(0.55, 0.30) * _vista, Vector2(0.45, 0.70) * _vista).grow(-6.0)
		if not riquadro.has_point(dove):
			_finito_lo_schermo += 1
			_alza_dal_fuoco()
			return
	if not riquadro.has_point(dove) and _mira_percorso > Comandi.SOGLIA_TRASCINAMENTO * 2.0:
		_tocco(DITO_MIRA, _mira_punto, false)
		_appoggia_la_mira()
		return
	_trascina(DITO_MIRA, dove)
	_mira_percorso += quanto.length()
	_mira_punto = dove


## Un tocco su un pulsante con un terzo dito: giù adesso, su fra due fotogrammi.
func _premi(pulsante: Control) -> void:
	if pulsante == null or not pulsante.visible:
		return
	_tasto_punto = pulsante.get_global_rect().get_center()
	_tocco(DITO_TASTO, _tasto_punto, true)
	_tasto_su_fra = 2


func _lascia_il_tasto() -> void:
	if _tasto_su_fra <= 0:
		return
	_tasto_su_fra -= 1
	if _tasto_su_fra == 0:
		_tocco(DITO_TASTO, _tasto_punto, false)


func _tocca(pulsante: Control) -> void:
	var centro := pulsante.get_global_rect().get_center()
	_tocco(DITO_TASTO, centro, true)
	await _riposa(2)
	_tocco(DITO_TASTO, centro, false)
	await _riposa(2)


func _pulsante(nome: String) -> Button:
	for figlio in _comandi.get_children():
		if figlio is Button and String((figlio as Button).get_meta("nome", "")) == nome:
			return figlio
	return null


func _alza_tutto() -> void:
	if _leva_giu:
		_tocco(DITO_LEVA, _punto(LEVA), false)
		_leva_giu = false
	if _mira_giu:
		_tocco(DITO_MIRA, _mira_punto, false)
		_mira_giu = false


## I tocchi arrivano in punti della **finestra**, come dal telefono, e il motore li porta
## sulla tela: chi li scrivesse in punti della tela toccherebbe 1,85 volte più in là (la
## prima prova del 24/10/2026 toccava fuori dai pulsanti della Home).
func _tocco(dito: int, punto: Vector2, giu: bool) -> void:
	var evento := InputEventScreenTouch.new()
	evento.index = dito
	evento.position = punto * _fattore
	evento.pressed = giu
	Input.parse_input_event(evento)


var _ultimo := {}

func _trascina(dito: int, punto: Vector2) -> void:
	var evento := InputEventScreenDrag.new()
	evento.index = dito
	evento.position = punto * _fattore
	evento.relative = (punto - Vector2(_ultimo.get(dito, punto))) * _fattore
	_ultimo[dito] = punto
	Input.parse_input_event(evento)


# ------------------------------------------------------------------ servizio

func _scala() -> float:
	return _tu.camera().fov / Giocatore.CAMPO_TERZA


## Quanto gira un punto della tela adesso: lo decide il cursore delle impostazioni.
func _sensibilita() -> float:
	return float(_comandi.get("_sensibilita"))


func _punto(frazione: Vector2) -> Vector2:
	return frazione * _vista


func _dove(p: Vector3) -> String:
	return "(%.1f; %.1f; %.1f)" % [p.x, p.y, p.z]


func _diario(testo: String) -> void:
	print("  %6.1f s  %s" % [_tempo, testo])


func _riposa(fotogrammi: int) -> void:
	for i in fotogrammi:
		await process_frame


## Il video: la finestra com'è, un fotogramma per giro, dalla Home alla fine.
func _registra() -> void:
	DirAccess.make_dir_recursive_absolute(_video)
	for vecchio in DirAccess.get_files_at(_video):
		DirAccess.remove_absolute(_video + "/" + vecchio)
	# I fotogrammi non sono roba del gioco: senza questo file il motore li importa tutti al
	# prossimo avvio, duemila immagini, e li mette pure nell'esportazione. La pulizia qui
	# sopra lo porta via ogni volta: si rimette (15/11/2026, un quarto d'ora di esportazione).
	FileAccess.open(_video + "/.gdignore", FileAccess.WRITE).close()
	var n := 0
	while not _finito:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%05d.jpg" % [_video, n], 0.9)
		n += 1


func _fine(errore: String, modalita_di_prima: int) -> void:
	_finito = true
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://pilota_scelte_%d.cfg" % OS.get_process_id()))
	if errore != "":
		_rosso = errore
	Modalita.scegli(modalita_di_prima)
	match _modo:
		"gara":
			if _con_avversari and _arena != null:
				var righe: Array = _arena.get("_concorrenti")
				var bandiere := []
				for riga: Dictionary in righe:
					bandiere.append("%s %d bandiere (l'ultima a %.1f s) e %d colpi presi" % [riga["nome"],
							int(riga.get("bandiere", 0)), float(riga.get("quando", 0.0)),
							int(riga.get("colpito", 0))])
				print("a fine gara: %s" % "; ".join(PackedStringArray(bandiere)))
				var prima := 0
				for colpo in _presi:
					if bool(colpo["prima"]):
						prima += 1
				print("prima bandiera: %s · colpi presi prima della prima bandiera: %d · la serie più fitta in 6 s: %s"
						% ["a %.1f s" % _prima_bandiera if _prima_bandiera >= 0.0 else "mai", prima,
						_serie_piu_fitta()])
		"palla":
			print("lanci %d, gol %d · colpi %d, a segno %d%s" % [_lanci, _gol, _colpi, _a_segno,
					" (non spara)" if _non_spara else ""])
			var righe := PackedStringArray()
			for nome: String in _lanci_di:
				righe.append("%s %d su %d" % [nome, int(_gol_di.get(nome, 0)), int(_lanci_di[nome])])
			print("gol su lanci: %s" % " · ".join(righe))
		"scontro":
			print("colpi %d, a segno %d · dardi partiti %d%s" % [_colpi, _a_segno, _dardi,
					" · solo dal bottone del fuoco, schermo finito %d volte" % _finito_lo_schermo if _dal_fuoco else ""])
			var uscite := 0
			for riga: Dictionary in _arena.get("_concorrenti"):
				uscite += int(riga.get("eliminazioni", 0))
			uscite -= int(_arena.numeri_di_gioco()["uscite"])
			print("%s · un avversario dura in media %.0f s (%d usciti in %.0f s, %d in campo) · dal primo colpo di TU a fuori %.1f s in media (%d eliminati)" % [
					"a raffica" if _a_raffica else "un colpo alla volta", _tempo * _arena.avversari().size() / maxf(uscite, 1.0), uscite, _tempo,
					_arena.avversari().size(), _abbattuti.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / maxf(_abbattuti.size(), 1.0), _abbattuti.size()])
			print("schivate %d · uscite di TU %d · pillole prese %d" % [_schivate,
					int(_arena.numeri_di_gioco()["uscite"]), int(_arena.numeri_di_gioco()["pillole"])])
			print("numeri: %s" % JSON.stringify(_arena.numeri_di_gioco()))
			var loro := [0, 0]
			for riga: Dictionary in (_arena.get("_concorrenti") as Array).slice(1):
				loro = [loro[0] + int(riga["a_segno"]), loro[1] + int(riga["tiri"])]
			print("gli altri: %d a segno su %d" % loro)
			print("dardi in volo insieme, al massimo: %d (pronti %d)" % [_in_volo, Proiettile.PRONTI])
			if _a_squadre:
				print("SQUADRE blu %d, arancio %d in %.0f s: %s" % [_arena.squadre().punti[0], _arena.squadre().punti[1], _arena.orologio(), "pari" if _arena.squadre().davanti() < 0 else Squadre.NOMI[_arena.squadre().davanti()]])
				for colonna: Dictionary in _arena.squadre().colonne():
					print("  %s: %s" % [colonna["nome"], ", ".join(PackedStringArray((colonna["righe"] as Array).map(func(r: Dictionary) -> String: return "%s %d-%d" % [r["nome"], r["eliminati"], r["uscite"]])))])
			for riga: Dictionary in _arena.get("_concorrenti"):
				print("  %s%s: %d punti, %d a segno su %d, %d eliminati, lo vedeva %.0f s" % [riga["nome"], " (rivale)" if riga["corpo"] is Avversario and riga["corpo"].get("rivale") == true else "",
						riga["punti"], riga["a_segno"], riga["tiri"], riga["eliminazioni"], float(_visti.get(riga["nome"], 0.0))])
			print("il tempo più lungo senza un avversario in vista o entro 15 m: %.1f s, %s" % [_da_solo_massimo, _da_solo_dove])
			if _posti != null:
				_posti.stampa()
			if not _senza_vedere.is_empty():
				print("SENZA VEDERNE %s · %s" % [JSON.stringify(_perche_no), JSON.stringify(_senza_vedere)])
			print("un avversario sullo schermo: entro 15 m per %.1f s, entro 40 m per %.1f s, su %.1f s"
					% [_in_vista_15, _in_vista_40, _tempo])
	if _modo != "gara" and _arena != null:
		print("colpi presi %d · punti dai dischi: %s" % [_presi.size(),
				str(_dai_dischi) if not _dai_dischi.is_empty() else "nessuno"])
		# La classifica com'è quando il pilota smette: non è il risultato finale (§ 78).
		var pezzi := PackedStringArray()
		for riga in _arena.classifica():
			pezzi.append("%s %d" % [String(riga["nome"]), int(riga["punti"])])
		print("classifica a %.0f s: %s" % [_tempo, " · ".join(pezzi)])
	print(_conto_dei_cartelli())
	if not _episodio.is_empty():
		_chiudi_episodio()
	print("muri in faccia (più del %d %% dello schermo): %.1f s su %.1f in %d volte · copertura media %.1f %%"
			% [roundi(IN_FACCIA * 100.0), _secondi_in_faccia, _tempo, _episodi.size(),
			100.0 * _copertura_sommata / maxf(float(_fotogrammi_misurati), 1.0)])
	print("  il personaggio non si vede per %.1f s %s %s · ingombra per %.1f s · la camera dentro un solido per %.1f s" % [
			_senza_corpo, str(_i_piu_lunghi(_senza_corpo_dove)), str(_senza_corpo_perche), _ingombra, _camera_dentro])
	print("  pezzi con la copia diradata: in media %.1f su %d" % [
			float(_diradati_sommati) / maxf(float(_fotogrammi_misurati), 1.0), Arena._sfumabili.size()])
	print("  triangoli diradati: in media %d, al massimo %d" % [
			_triangoli_sommati / maxi(_fotogrammi_misurati, 1), _triangoli_massimi])
	for k in _per_prova.size():
		print("  sfumatura %.1f-%.1f m%s: in faccia %.1f s, copertura media %.1f %%" % [float(PROVE_SFUMA[k][0]),
				float(PROVE_SFUMA[k][1]), (" (margine %.2f)" % float(PROVE_SFUMA[k][2])) if PROVE_SFUMA[k].size() > 2 else "",
				float(_per_prova[k]["secondi"]),
				100.0 * float(_per_prova[k]["somma"]) / maxf(float(_fotogrammi_misurati), 1.0)])
	print("salti per sbloccarsi: %d%s" % [_salti.size(),
			("  — " + ", ".join(PackedStringArray(_salti))) if not _salti.is_empty() else ""])
	if _rosso != "":
		print("ROSSO: %s (%.1f s)" % [_rosso, _tempo])
		quit(1)
	else:
		print("VERDE: %s in %.1f s" % [_modo, _tempo])
		quit(0)

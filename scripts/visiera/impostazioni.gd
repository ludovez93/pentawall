class_name VisieraImpostazioni
extends SchermataVisiera

## **Le impostazioni** (tappa 20, passo C2). Si aprono dalla Home e dalla pausa. Qui non si tiene niente: si legge e si
## scrive in `Preferenze`, che salva sul telefono e fa valere subito; chi gioca se le ritrova tornando in partita.

signal chiusa
## I banchi di prova, dietro i cinque tocchi sulla versione: la scena da aprire.
signal attrezzo(scena: String)
## Si è cancellato tutto: il gioco è come la prima volta.
signal ricominciato
## Si è scelto da dove si guarda: a gioco fermo chi gioca non se ne accorge da solo.
signal visuale

const X := 250.0
const DESTRA := 547.0
const X1 := 812.0
const LARGO := 265.0
const SEZIONI: Array[String] = ["Comandi", "Audio", "Grafica", "Lingua", "Informazioni"]
const S_SCRITTA := {"peso": 640, "largo": 100, "lettere": 0.0, "parole": 0.0}
const S_SCRITTA_FORTE := {"peso": 740, "largo": 100, "lettere": 0.0, "parole": 0.0}
const FONDO_SPENTO := Color(0, 0, 0, 0.22)

## Grandezza dei bottoni: la voce di `Preferenze`, la parola, il centro del disegno (da `DESTRA`) e il suo raggio.
const MISURE := [["piccoli", "Piccoli", 24.0, 11.5], ["normali", "Normali", 130.0, 14.5], ["grandi", "Grandi", 240.0, 17.5]]
## Le tre righe dei Comandi (tappa 26, con lo «Sparo»): dove sta la scritta di ognuna. Quello che si tocca sta sotto.
const RIGHE := [141.0, 229.0, 317.0]
## L'aiuto alla mira: la voce di `Preferenze`, la parola, e che cosa fa.
const AIUTI := [["spento", "Spento", "Niente cerchio bianco: miri tutto tu."], ["leggero", "Leggero", "Sul cerchio bianco il mirino frena un po’."],
		["normale", "Normale", "Sul cerchio bianco il mirino frena e segue."]]
const VOLUMI := [["musica", "Musica", "Quella del menù e quella della partita."],
		["effetti", "Effetti", "Dardi, colpi e pubblico."], ["voce", "Voce", "Quella che annuncia la partita."]]

const QUALITA := [["automatica", "Automatica"], ["alta", "Alta"], ["leggera", "Leggera"]]
## Ogni quanto cominciano le tre qualità, e com'è rimpicciolito il posto in quella leggera.
const PASSO_QUALITA := 193.0
const QUADRETTI := Vector2i(104, 64)

const TOCCHI_PER_APRIRE := 5
const ATTREZZI := [["Arena libera", "res://scenes/arena.tscn", 547.0, 266.0], ["Poligono", "res://scenes/poligono.tscn", 684.0, 266.0],
		["Angolo", "res://scenes/angolo.tscn", 547.0, 322.0]]

static var _pubblicazione := ""

var _fila: FilaVisiera
var _foglio_fila: Control
var _parole: Array[BottoneVisiera] = []
var _indietro: BottoneVisiera
## Le cose da toccare di ogni sezione: si accendono con lei.
var _di: Array[Array] = [[], [], [], [], []]
var _mira: CursoreVisiera
var _volumi: Array[CursoreVisiera] = []
var _tocchi := 0
var _mappa := ""
## Il riflesso a quadretti della qualità leggera, fatto una volta per mappa.
var _leggero: Texture2D = null
var _leggero_di := ""
## Le schermate che si aprono da qui, accanto a questa.
var _licenze: VisieraLicenze
var _conferma: VisieraConferma
## Aperta dalla pausa: di là non si butta via niente, né la partita né i record.
var in_partita := false
var _attrezzi: Array[BottoneVisiera] = []
var _cancella: BottoneVisiera


func _init() -> void:
	super()
	# Dalla pausa il gioco è fermo, e lei no.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fila = FilaVisiera.new(SEZIONI, 0, X, X1, 112, 33, 18)
	_foglio_fila = foglio(func(p: Penna) -> void:
		_fila.disegna(p, func(i: int) -> Color: return _parole[i].tinta(Visiera.SPENTA)))
	for i in SEZIONI.size():
		_parole.append(posa(BottoneVisiera.area(SEZIONI[i]), X, 78, 0, 0))
		_parole[i].pressed.connect(func() -> void: apri_sezione(i))
	_indietro = posa_l_indietro()
	_indietro.pressed.connect(func() -> void: chiusa.emit())
	_fai_i_comandi()
	_fai_l_audio()
	_fai_la_grafica()
	_fai_le_informazioni()
	apri_sezione(0)


## `mappa`: quella del riflesso, la stessa da cui si viene.
func prepara(mappa: String) -> void:
	della_mappa(mappa, 187.0)
	_mappa = mappa
	_mira.valore = Preferenze.cursore_dalla_mira(Preferenze.mira())
	for i in VOLUMI.size():
		_volumi[i].valore = float(Preferenze.leggi(VOLUMI[i][0]))
	_tocchi = 0
	_fila.scegli(0, true)
	apri_sezione(0)
	_leggi_la_pubblicazione()


## Se si vede lei o una delle schermate che ha aperto.
func aperta() -> bool:
	return visible or (_licenze != null and _licenze.visible) or (_conferma != null and _conferma.visible)


func licenze() -> VisieraLicenze:
	return _licenze


func conferma() -> VisieraConferma:
	return _conferma


func sezione() -> int:
	return _fila.scelta


func apri_sezione(quale: int) -> void:
	_fila.scegli(quale)
	for i in _di.size():
		for cosa: Control in _di[i]:
			cosa.visible = i == quale and not (in_partita and cosa == _cancella)
	for b in _attrezzi:
		b.visible = quale == 4 and _tocchi >= TOCCHI_PER_APRIRE
	_disponi()
	ridisegna()


func _disponi() -> void:
	if _parole.size() == SEZIONI.size() and _si_dispone():
		var aree := _fila.aree(Penna.new(_davanti, Visiera.unita(size)))
		for i in _parole.size():
			_parole[i].posto = aree[i]
	super()


# ------------------------------------------------------------------ le cose da toccare

func _scelta(sezione_: int, nome: String, x: float, y: float, w: float, h: float, fai: Callable) -> BottoneVisiera:
	var b := posa(BottoneVisiera.area(nome), x, y, w, h)
	b.pressed.connect(func() -> void:
		fai.call()
		_davanti.queue_redraw())
	_di[sezione_].append(b)
	return b


func _fai_i_comandi() -> void:
	_mira = posa_cursore(CursoreVisiera.nuovo("Mira", 0.5, SegniVisiera.mirino), X, RIGHE[0] + 20, LARGO)
	_mira.tacca = Preferenze.MIRA_A_META
	_mira.cambia.connect(func(v: float) -> void: Preferenze.prova("mira", Preferenze.mira_dal_cursore(v)))
	_mira.lasciato.connect(func(v: float) -> void: Preferenze.scrivi("mira", Preferenze.mira_dal_cursore(v)))
	_di[0].append(_mira)
	_scelta(0, "Sinistra", DESTRA, RIGHE[0] + 21, 128, 48, func() -> void: Preferenze.scrivi("mano", "sinistra"))
	_scelta(0, "Destra", DESTRA + 137, RIGHE[0] + 21, 128, 48, func() -> void: Preferenze.scrivi("mano", "destra"))
	_scelta(0, "A raffica", X, RIGHE[1] + 21, 132, 46, func() -> void: Preferenze.scrivi("sparo", "raffica"))
	_scelta(0, "Un colpo alla volta", X + 133, RIGHE[1] + 21, 132, 46, func() -> void: Preferenze.scrivi("sparo", "uno"))
	_scelta(0, "Spenta", DESTRA, RIGHE[1] + 21, 132, 46, func() -> void: _vibrazione(false))
	_scelta(0, "Accesa", DESTRA + 133, RIGHE[1] + 21, 132, 46, func() -> void: _vibrazione(true))
	for i in AIUTI.size():
		_scelta(0, AIUTI[i][1], X + LARGO / 3.0 * i, RIGHE[2] + 21, LARGO / 3.0, 46, func() -> void: Preferenze.scrivi("aiuto", AIUTI[i][0]))
	for m: Array in MISURE:
		_scelta(0, m[1], DESTRA + float(m[2]) - 44, RIGHE[2] + 6, 88, 65, func() -> void: Preferenze.scrivi("bottoni", m[0]))


func _vibrazione(accesa: bool) -> void:
	if Preferenze.si_puo_vibrare():
		Preferenze.scrivi("vibrazione", accesa)
		# Accendendola, si sente subito che cosa si è acceso.
		Preferenze.vibra(40)


func _fai_l_audio() -> void:
	var segni: Array[Callable] = [SegniVisiera.nota, SegniVisiera.colpo, SegniVisiera.voce]
	for i in VOLUMI.size():
		var voce: String = VOLUMI[i][0]
		var c := posa_cursore(CursoreVisiera.nuovo(VOLUMI[i][1], 1.0, segni[i]), DESTRA, 157 + 78 * i, LARGO)
		c.cambia.connect(func(v: float) -> void: Preferenze.prova(voce, v))
		c.lasciato.connect(func(v: float) -> void:
			Preferenze.scrivi(voce, v)
			Suoni.assaggio(voce))
		_volumi.append(c)
		_di[1].append(c)


func _fai_la_grafica() -> void:
	for i in QUALITA.size():
		_scelta(2, QUALITA[i][1], X + PASSO_QUALITA * i, 182, 176, 90, func() -> void: Preferenze.scrivi("qualita", QUALITA[i][0]))
	_scelta(2, "Da dietro", X, 332, 132, 52, func() -> void: _guarda("dietro"))
	_scelta(2, "In prima persona", X + 133, 332, 132, 52, func() -> void: _guarda("occhi"))
	_scelta(2, "30", DESTRA, 332, 132, 52, func() -> void: Preferenze.scrivi("fluidita", 30))
	_scelta(2, "60", DESTRA + 133, 332, 132, 52, func() -> void: Preferenze.scrivi("fluidita", 60))


func _guarda(da_dove: String) -> void:
	Preferenze.scrivi("visuale", da_dove)
	visuale.emit()


func _fai_le_informazioni() -> void:
	_scelta(4, "Versione", X, 138, 240, 100, _tocco_sulla_versione)
	var leggi := posa(BottoneVisiera.contorno("Leggi", 16), DESTRA, 190, 150, 50)
	leggi.pressed.connect(_apri_le_licenze)
	_cancella = posa(BottoneVisiera.contorno("Cancella", 16), X, 312, 150, 50)
	_cancella.pressed.connect(_chiedi_conferma)
	_di[4].append_array([leggi, _cancella])
	for a: Array in ATTREZZI:
		var b := posa(BottoneVisiera.contorno(a[0], 13.5), a[2], a[3], 128, 48)
		b.pressed.connect(func() -> void: attrezzo.emit(a[1]))
		_attrezzi.append(b)


## **Il gesto nascosto**: cinque tocchi sulla versione aprono i banchi di prova. Prima dello store si toglie. Dalla
## pausa no: aprirne uno butterebbe via la partita.
func _tocco_sulla_versione() -> void:
	_tocchi += 1
	if attrezzo.get_connections().is_empty():
		_tocchi = 0
	# Nell'app gli stessi cinque tocchi accendono i numeri della sonda sullo schermo, dalla partita dopo.
	if _tocchi == TOCCHI_PER_APRIRE and Sonda.nell_app:
		Sonda.a_schermo = true
	apri_sezione(4)


func _apri_le_licenze() -> void:
	if _licenze == null:
		_licenze = VisieraLicenze.new()
		get_parent().add_child(_licenze)
		_licenze.chiusa.connect(func() -> void: _licenze.vai_a(self, true))
	_licenze.prepara(_mappa)
	vai_a(_licenze)


func _chiedi_conferma() -> void:
	if _conferma == null:
		_conferma = VisieraConferma.new()
		get_parent().add_child(_conferma)
		_conferma.no.connect(func() -> void: _conferma.vai_a(self, true))
		_conferma.si.connect(_ricomincia)
	_conferma.della_mappa(_mappa)
	vai_a(_conferma)


## Tutto come la prima volta: impostazioni, record, consigli già visti, modalità e mappa scelte.
func _ricomincia() -> void:
	Preferenze.ricomincia()
	Modalita.scegli(Modalita.SCONTRO)
	Mappe.scegli(Mappe.DI_SERIE)
	ricominciato.emit()


func attrezzi_aperti() -> bool:
	return _attrezzi.any(func(b: Control) -> bool: return b.visible)


# ------------------------------------------------------------------ il disegno

func _righe(p: Penna) -> void:
	_fila.righe(p, dal_casco(170))


func _disegna(p: Penna) -> void:
	SegniVisiera.testata(p, "IMPOSTAZIONI", X, 27)
	match _fila.scelta:
		0: _disegna_i_comandi(p)
		1: _disegna_l_audio(p)
		2: _disegna_la_grafica(p)
		3: _disegna_la_lingua(p)
		4: _disegna_le_informazioni(p)


func _voce(p: Penna, x: float, base: float, titolo: String, riga: String) -> void:
	p.scritta(titolo, x, base, 17, Visiera.S_TITOLETTO)
	p.scritta(riga, x, base + 17.5, 13.5, Visiera.S_DESCRIZIONE, Visiera.DESCRIZIONE)


func _disegna_i_comandi(p: Penna) -> void:
	_voce(p, X, RIGHE[0], "Velocità della mira", "Quanto gira la visuale col pollice.")
	_voce(p, DESTRA, RIGHE[0], "Mano che spara", "I bottoni passano da quella parte.")
	_telefono(p, DESTRA, RIGHE[0] + 24.5, "Sinistra", true, Preferenze.mancino())
	_telefono(p, DESTRA + 137, RIGHE[0] + 24.5, "Destra", false, not Preferenze.mancino())
	var raffica := Preferenze.a_raffica()
	_voce(p, X, RIGHE[1], "Sparo", "Tocca e spari. Tieni premuto e miri." if raffica else "Il dardo parte quando alzi il dito.")
	_doppio(p, X, RIGHE[1] + 24, LARGO, 40, "A raffica", "Un colpo alla volta", 0 if raffica else 1, 12.5)
	var si_puo := Preferenze.si_puo_vibrare()
	_voce(p, DESTRA, RIGHE[1], "Vibrazione", "Un tocco quando colpisci o ti colpiscono." if si_puo
			else "Il browser di questo telefono non la fa.")
	p.alfa = 1.0 if si_puo else 0.4
	_doppio(p, DESTRA, RIGHE[1] + 24, LARGO, 40, "Spenta", "Accesa", 1 if si_puo and bool(Preferenze.leggi("vibrazione")) else 0)
	p.alfa = 1.0
	var quale := 0
	for i in AIUTI.size():
		if is_equal_approx(Preferenze.AIUTI[AIUTI[i][0]], Preferenze.aiuto()):
			quale = i
	_voce(p, X, RIGHE[2], "Aiuto alla mira", AIUTI[quale][2])
	_in_fila(p, X, RIGHE[2] + 24, LARGO, 40, AIUTI.map(func(a: Array) -> String: return a[1]), quale, 13.0, [0.18, 0.505, 0.82])
	p.scritta("Grandezza dei bottoni", DESTRA, RIGHE[2], 17, Visiera.S_TITOLETTO)
	for m: Array in MISURE:
		var sua: bool = String(Preferenze.leggi("bottoni")) == m[0]
		var x := DESTRA + float(m[2])
		p.tondo(x, RIGHE[2] + 29, float(m[3]), Visiera.ORO if sua else FONDO_SPENTO)
		p.anello(x, RIGHE[2] + 29, float(m[3]), Visiera.ORO if sua else Visiera.CONTORNO, 2.0)
		SegniVisiera.dardo(p, x, RIGHE[2] + 29, float(m[3]), Visiera.SULL_ORO if sua else Visiera.BIANCO)
		p.scritta(m[1], x, RIGHE[2] + 63, 14, S_SCRITTA, Visiera.ORO if sua else Visiera.BIANCO, Penna.CENTRO)


## Un telefono coi comandi al loro posto: il bottone del fuoco pieno, la leva dall'altra parte.
func _telefono(p: Penna, x: float, y: float, nome: String, mancino: bool, suo: bool) -> void:
	var forma := p.scatola(x + 1.5, y, 125, 41, 11)
	p.pieno(forma, Visiera.ORO if suo else FONDO_SPENTO)
	p.bordo(forma, Visiera.ORO if suo else Visiera.CONTORNO, 2.0)
	var linea := Visiera.SULL_ORO if suo else Visiera.CONTORNO
	var leva := x + (108.0 if mancino else 20.0)
	p.anello(leva, y + 20.5, 8.5, linea, 2.0)
	p.tondo(leva, y + 20.5, 3, linea)
	p.tondo(x + (22.0 if mancino else 106.0), y + 20.5, 10.5, Visiera.SULL_ORO if suo else Visiera.BIANCO)
	p.scritta(nome, x + (65.0 if mancino else 63.0), y + 25.5, 14, S_SCRITTA_FORTE if suo else S_SCRITTA,
			Visiera.SULL_ORO if suo else Visiera.BIANCO, Penna.CENTRO)


## Due scelte in una visiera sola: metà piena, metà vuota.
func _doppio(p: Penna, x: float, y: float, w: float, h: float, prima: String, seconda: String, quale: int, corpo := 14.0) -> void:
	_in_fila(p, x, y, w, h, [prima, seconda], quale, corpo, [0.27, 0.74])


## Due o più scelte in una visiera sola: piena dov'è quella che vale. `dove`: il centro di ogni parola, da 0 a 1.
func _in_fila(p: Penna, x: float, y: float, w: float, h: float, parole: Array, quale: int, corpo: float, dove: Array) -> void:
	var tutto := p.riquadro(x, y, w, h)
	var forma := Visiera.sagoma(tutto)
	p.pieno(forma, FONDO_SPENTO)
	p.bordo(forma, Visiera.CONTORNO, 2.0)
	var fetta := tutto.size.x / parole.size()
	var da := fetta * quale if quale > 0 else -20.0
	var a := fetta * (quale + 1) if quale < parole.size() - 1 else tutto.size.x + 20.0
	var taglio := Rect2(tutto.position + Vector2(da, -20.0), Vector2(a - da, tutto.size.y + 40.0))
	var ritaglio := PackedVector2Array([taglio.position, Vector2(taglio.end.x, taglio.position.y), taglio.end, Vector2(taglio.position.x, taglio.end.y)])
	for pezzo in Geometry2D.intersect_polygons(forma, ritaglio):
		p.pieno(pezzo, Visiera.ORO)
	for i in parole.size():
		p.scritta(parole[i], x + w * float(dove[i]), y + h * 0.5 + corpo * 0.36, corpo,
				S_SCRITTA_FORTE if i == quale else S_SCRITTA, Visiera.SULL_ORO if i == quale else Visiera.BIANCO, Penna.CENTRO)


func _disegna_l_audio(p: Penna) -> void:
	for i in VOLUMI.size():
		_voce(p, X, 177 + 78 * i, VOLUMI[i][1], VOLUMI[i][2])


func _disegna_la_grafica(p: Penna) -> void:
	_voce(p, X, 158.5, "Qualità", "Automatica: il gioco si regola da solo sul tuo telefono.")
	for i in QUALITA.size():
		var sua: bool = String(Preferenze.leggi("qualita")) == QUALITA[i][0]
		var x := X + PASSO_QUALITA * i
		p.visierina(_a_quadretti() if i == 2 else Visiera.della_mappa("riflesso", _mappa), Rect2(x, 182, 176, 70),
				Visiera.ORO if sua else Visiera.CONTORNO, 3.5 if sua else 2.0)
		p.scritta(QUALITA[i][1], x + 88, 269, 14, S_SCRITTA, Visiera.ORO if sua else Visiera.BIANCO, Penna.CENTRO)
	_voce(p, X, 304, "Visuale", "Da dove guardi la partita.")
	_doppio(p, X, 332, LARGO, 52, "Da dietro", "In prima persona", 1 if Preferenze.in_prima_persona() else 0, 13.0)
	_voce(p, DESTRA, 304, "Fluidità", "60 è più scorrevole, 30 consuma meno.")
	_doppio(p, DESTRA, 332, LARGO, 52, "30", "60", 0 if int(Preferenze.leggi("fluidita")) == 30 else 1, 24.0)


## Il posto visto con la qualità leggera, esagerato: rimpicciolito e reingrandito senza sfumare.
func _a_quadretti() -> Texture2D:
	if _leggero == null or _leggero_di != _mappa:
		var immagine := Visiera.della_mappa("riflesso", _mappa).get_image()
		if immagine.is_compressed():
			immagine.decompress()
		var intera := immagine.get_size()
		immagine.resize(QUADRETTI.x, QUADRETTI.y, Image.INTERPOLATE_TRILINEAR)
		immagine.resize(intera.x, intera.y, Image.INTERPOLATE_NEAREST)
		_leggero = ImageTexture.create_from_image(immagine)
		_leggero_di = _mappa
	return _leggero


func _disegna_la_lingua(p: Penna) -> void:
	BottoneVisiera.d_oro_su(p, p.riquadro(X, 158, 272, 112))
	p.scritta("Italiano", X + 138, 211, 30, Visiera.S_SCELTA, Visiera.SULL_ORO, Penna.CENTRO)
	p.scritta("Qui non si muore: si fanno punti.", X + 138, 235, 13.5, Visiera.S_PICCOLA, Visiera.SULL_ORO, Penna.CENTRO)
	var forma := Visiera.sagoma(p.riquadro(X + 290, 158, 272, 112))
	p.pieno(forma, FONDO_SPENTO)
	p.bordo(forma, Visiera.CONTORNO, 2.0)
	p.scritta("English", X + 428, 211, 30, Visiera.S_SCELTA, Visiera.SPENTA, Penna.CENTRO)
	p.scritta("In arrivo", X + 428, 235, 13.5, S_SCRITTA_FORTE, Visiera.ORO, Penna.CENTRO)
	p.scritta("La lingua cambia tutte le scritte del gioco.", X, 308, 15, Visiera.S_DESCRIZIONE, Visiera.TESTO)


func _disegna_le_informazioni(p: Penna) -> void:
	_voce(p, X, 158.5, "Versione", "Quella che stai giocando.")
	var larga := p.scritta(String(ProjectSettings.get_setting("application/config/version")), X - 1, 226, 43, Visiera.S_TITOLO)
	# Quale pubblicazione sta servendo la pagina: serve a noi, quando un difetto «non si è chiuso».
	p.scritta(_pubblicazione, X + larga + 10, 226, 13.5, Visiera.S_DESCRIZIONE, Visiera.SPENTA)
	_voce(p, DESTRA, 158.5, "Licenze", "Chi ha fatto suoni, caratteri e modelli.")
	_voce(p, X, 280.5, "Ricomincia da capo", "Cancella scelte e risultati dal telefono.")
	if in_partita:
		p.scritta("Si fa dalla Home, fuori dalla partita.", X, 341, 13.5, Visiera.S_DESCRIZIONE, Visiera.DESCRIZIONE)
	if not attrezzi_aperti():
		if not in_partita:
			p.scritta("Prima chiede conferma.", X + 166, 341, 13.5, Visiera.S_DESCRIZIONE, Visiera.DESCRIZIONE)
		SegniVisiera.marchio(p, DESTRA, 300, 30)
		p.scritta("Qui non si muore: si fanno punti.", DESTRA, 322, 13.5, Visiera.S_DESCRIZIONE, Visiera.DESCRIZIONE)


func _a_ogni_fotogramma(delta: float) -> void:
	if _fila.avanza(delta):
		_foglio_fila.queue_redraw()
		_dietro.queue_redraw()


## La pubblicazione la conosce solo la pagina: `versione.txt` lo scrive la lavorazione accanto al gioco.
func _leggi_la_pubblicazione() -> void:
	if Sonda.nell_app:
		_pubblicazione = Sonda.pubblicazione()
	if _pubblicazione != "" or not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("""
		window.__pw_v = window.__pw_v || '';
		fetch('versione.txt', {cache: 'no-cache'})
			.then(function (r) { return r.text(); })
			.then(function (t) { window.__pw_v = t.trim().slice(0, 7); })
			.catch(function () {});
	""")
	get_tree().create_timer(1.5).timeout.connect(func() -> void:
		var letta: Variant = JavaScriptBridge.eval("String(window.__pw_v || '')", true)
		if letta is String:
			_pubblicazione = String(letta)
			if is_inside_tree():
				_davanti.queue_redraw())

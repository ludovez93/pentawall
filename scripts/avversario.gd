class_name Avversario
extends CharacterBody3D

## Lo sparring partner: la tappa 2.
##
## L'originale del 1999 non era stupido — la mira con l'anticipo c'era, scritta
## bene, e la schivata pure. Erano **spente ai livelli bassi** da tre interruttori,
## e questo gli è costato la fama di gioco per bambini (RICERCA-ORIGINALE.md § 8).
## Qui le tre capacità sono **sempre accese, a ogni livello**: anticipa, schiva, e
## ogni colpo lo avvisa. Fra facile e duro cambiano solo tempo di reazione,
## precisione e cadenza — mai **cosa sa fare** (MIGLIORIE.md § 1).
##
## E c'è il pezzo che il 1999 non poteva avere: schiva anche i rimbalzi. Il conto
## della traiettoria lo stiamo già facendo per disegnare la linea di mira al
## giocatore; lo stesso conto, letto dall'altra parte, dice all'avversario che sta
## per arrivargli addosso qualcosa da dietro l'angolo.

## Il giocatore l'ha centrato: punti a lui. Stesso segnale dei bersagli, così chi
## tiene il punteggio non deve sapere cosa ha colpito.
## I candidati per il colore dell'alone, che è il **terzo colore riservato** del
## gioco dopo il bianco-arancio del dardo e il ciano-turchese delle sponde. Si
## sceglie sulla scena vera con il pulsante ALONE, non su un campionario.
const ALONI := [
	{"nome": "verde lime", "colore": Color(0.60, 1.0, 0.24)},
	{"nome": "bianco", "colore": Color(0.96, 0.96, 0.92)},
	{"nome": "magenta", "colore": Color(1.0, 0.30, 0.72)},
]

## Il contorno lavora **da tre a quindici metri**, e oltre si spegne. Non è un
## limite tecnico, è una regola di gioco: un contorno che ti trova l'avversario
## in fondo all'arena è il marcatore da sparatutto moderno, e questo è un gioco a
## punti del 1999 rifatto oggi. Da lontano l'avversario lo si cerca — e quando
## spara è il suo dardo incandescente a tradirlo.
const PORTATA_ALONE := 15.0
const DISSOLVENZA_ALONE := 3.5
## Fin dove si legge il nome: nell'arena aperta dalla tappa 11 (blocco C2), in tutte le arene
## dalla tappa 12 (D1, 12/11/2026).
const PORTATA_NOMI_APERTA := 40.0
const ANELLO_PIENO_FINO_A := 15.0

## Lo spessore del contorno si misura **sullo schermo, non nel mondo**: `grow`
## lavora in metri, quindi da vicino diventerebbe un tubo e da lontano un filo.
## Questo è il numero che tiene fermo il tratto: metri di crescita per metro di
## distanza.
const SPESSORE_PER_METRO := 0.0069
const SPESSORE_FILO := 0.4  ## il filo scuro è una frazione del contorno

## Il contorno si può spegnere, per confrontare col pollice invece che a parole.
static var ALONE_ACCESO := true
static var alone_scelto := 0

var _contorni: Array[Dictionary] = []

signal centrato(punti: int, muri: int)
## Ha centrato il suo bersaglio: punti a sé.
signal ha_centrato(punti: int, muri: int)
## Lo stesso colpo di `centrato`, ma dicendo **da chi** è arrivato. È il segnale
## su cui si regge la partita a sei: là un colpo può venire da chiunque, e
## `centrato` da solo non basta più a sapere a chi vanno i punti.
signal preso_da(chi: Object, punti: int, muri: int)

## Il corpo si muove con i numeri del giocatore, non con numeri suoi: se corresse
## a una velocità diversa, tarare i comandi guardando lui non direbbe niente.
const ALTEZZA_OCCHI := 1.62
const ALTEZZA_PETTO := 0.95
const ALTEZZA_SPALLE := 1.55
const RAGGIO_CORPO := 0.42
const ALTEZZA_CORPO := 1.8

## `Corpo.dirada` di chi copre: quello che sta a meno di 2,4 m dalla camera sparisce, a 2,9 è pieno.
const DIRADATO := 1.1

## Fra un colpo e l'altro, prima del moltiplicatore della taratura. È sua: quella di chi gioca è cambiata (tappa 26), la loro no.
const CADENZA := 0.42
const IMMUNITA := 0.8           ## secondi di pace dopo un colpo incassato; nello SCONTRO non c'è (`pace`)
const CONTRACCOLPO := 3.4       ## m/s di spinta all'indietro quando incassa

## La schivata è il balzo laterale dell'originale: 400 u/s, più lenta di quella
## del giocatore, che ne faceva 600 (RICERCA-ORIGINALE.md § 8).
const VELOCITA_SCHIVATA := 7.62
const DURATA_SCHIVATA := 0.34
const SPAZIO_MINIMO_SCHIVATA := 1.1  ## metri liberi di lato, o si schiva dentro un muro

## Quanto avanti guarda l'allarme. Oltre, sarebbe preveggenza: reagirebbe a colpi
## che non sono ancora un pericolo.
const ORIZZONTE_ALLARME := 1.3   ## secondi di volo del dardo
const ESAMI_AL_SECONDO := 20.0

## Quanto deve passargli vicino un dardo perché sia un pericolo: mezzo corpo, il
## raggio del dardo, e un dito di margine.
const MARGINE_PERICOLO := 0.18

## La distanza a cui gli piace stare: abbastanza vicino da colpire, abbastanza
## lontano da avere il tempo di schivare.
const DISTANZA_MINIMA := 6.0
const DISTANZA_MASSIMA := 14.0

## Ogni quanto si richiede la strada. Un percorso è una domanda al motore di
## navigazione: farla a ogni fotogramma vuol dire pagarla sessanta volte al secondo
## per una risposta che cambia a passo d'uomo.
const RICALCOLO_PERCORSO := 0.5

## Quanto ci si avvicina a un passo del percorso prima di puntare al successivo.
## Più stretto di così si gira attorno ai punti invece di attraversarli.
const PASSO_PRESO := 1.2

## Quanto tempo di spinta senza moto basta per dire «sono incastrato».
##
## Serve perché i punti di un percorso stanno **sugli spigoli**: la rete si ritira
## di mezzo metro dai muri, e puntare dritto al suo vertice vuol dire strusciare
## contro l'angolo — dove non c'è niente da far scivolare, perché il muro è quasi
## perpendicolare al moto. Misurato il 26/08/2026: undici secondi fermo contro il
## pilastro dell'ocra, con la spinta al massimo e la velocità a zero.
const PAZIENZA_INCASTRO := 0.45

# ------------------------------------------------------- la caccia (blocco C)

## Il gruppo in cui stanno tutti. Serve a **farsi sentire**: chi spara avvisa il
## gruppo, e non deve conoscere questa classe — in GDScript due classi che si
## nominano a vicenda sono un ciclo, e il giocatore è già nominato qui.
const GRUPPO := &"avversari"

## Quanto vale una notizia. Dopo sei secondi chi si cercava può essere ovunque:
## a 7,62 m/s in sei secondi si attraversano quarantacinque metri.
const MEMORIA := 6.0
## L'età di una notizia buttata: più vecchia di qualunque memoria.
const SCADUTA := 100.0

## Quanto lontano si sente uno sparo. L'arena è larga ottanta metri: a
## trentaquattro se ne sente mezza, non tutta (erano 28 su 66, fino al 06/10/2026).
const ORECCHIO := 34.0

## Quanto vicino si arriva a un punto di ronda perché valga «ci sono stato», e
## quanto si insiste prima di cambiarlo comunque (un punto dietro una porta
## chiusa terrebbe fermi per sempre).
const RONDA_ARRIVATO := 4.0
const RONDA_PAZIENZA := 14.0

## I posti dove si va a cercare quando non si hanno notizie: **le sei partenze**,
## che sono i posti dove la gente c'è. Le riempie l'arena quando comincia la
## partita; dove l'elenco è vuoto, chi non ha notizie resta dov'è.
static var punti_di_ronda: Array[Vector3] = []

## **Come si gira in una mappa a posti** (tappa 17, blocco B, 25/12/2026). La accende l'arena; nella
## mappa di oggi resta tutto com'era. Con le regole di prima, contate su sei partite, metà del tempo
## degli avversari finiva nella PIAZZA, che si vede da dappertutto, e le strade in quota restavano
## vuote. Quindi, qui:
## - i punti di ronda sono tutte le ricomparse e le cose da prendere: sono loro a far girare la gente,
##   come nel 1999 (li mette l'arena); e c'è il tempo di arrivarci, che le strade sono lunghe il doppio;
## - si va addosso, e si va a vedere, solo a chi sta entro `ADDOSSO`; a chi è più lontano si spara
##   passando, senza lasciare la propria strada;
## - un duello dura al massimo `DUELLO` secondi: poi si riparte per la ronda, sparando ancora a chi si
##   vede, e per `TREGUA` secondi non si va addosso a nessuno;
## - chi arriva dove aveva visto la sua preda e non la trova riparte subito, invece di aspettare lì
##   che la notizia invecchi;
## - un passo della strada è preso più da vicino: accanto a una rampa piena, tagliare l'angolo di un
##   metro vuol dire spingere contro il suo fianco.
static var a_posti := false
const RONDA_PAZIENZA_LUNGA := 24.0
const ADDOSSO := 22.0
const DUELLO := 7.0
const TREGUA := 5.0
## La ronda va in un altro posto, non dietro l'angolo.
const RONDA_LONTANO := 25.0
const PASSO_PRESO_STRETTO := 0.7
## **Una mappa piccola si gira a turni** (tappa 19, IL PAESE): entro i 22 metri di `ADDOSSO` c'è quasi tutto il paese, e gli
## avversari stavano in piazza quattro minuti su cinque. Qui ogni punto di ronda sa in che zona sta (`{"dove", "zona"}`); si
## va nella zona dove non si va da più tempo e dove non sta andando un altro, e ci si resta per qualche punto. `giro` sono i
## numeri della mappa al posto dei tre qui sopra (`Mappe`, "giro"). Vuoti nelle altre: lì resta com'era.
## Una mappa grande gira per posti interi e non per pavimenti: `pesi` dice, posto per posto, quanti secondi in più o in meno
## vale l'attesa (la CANTINA e i TETTI non stanno sulla strada di nessuno, la PIAZZA sì).
## Difficoltà, mira e danni non c'entrano: è solo dove si va quando non si sta combattendo.
static var posti_di_ronda: Array[Dictionary] = []
static var giro := {}
const RONDA_ARRIVATO_STRETTO := 1.6
const RESTA := 13.0              ## secondi nella stessa zona, da quando ci si arriva
const QUANTO_PESA_UN_ALTRO := 25.0  ## secondi
var _zona := ""
var _arrivato_il := -1.0
var _stato_in := {}
var _vissuto := 0.0

## Le tre tarature. Cambiano **solo** come esegue, mai cosa sa fare — con un'eccezione,
## i bersagli bonus a «facile» (tappa 12, A2: lì li lascia a chi gioca).
const TARATURE := [
	{
		"nome": "facile",
		"reazione": 0.45,      ## secondi prima di accorgersi di un dardo in arrivo
		"errore_gradi": 4.5,   ## quanto può sbagliare la mira
		"ricarica": 3.0,       ## moltiplicatore di `CADENZA` (era 1,8 col dardo a 19: a 24 i colpi fra avversari arrivano di più, e la prima partita tornava persa — misurato con prova_ritmo il 03/10/2026; 2,2 fino al 12/11/2026: al ritmo visto davvero, un colpo ogni 16-24 s, si finiva 4° e 5° — tappa 12, C1)
		"errore_duello": 2.0,  ## lo stesso, nello SCONTRO (tappa 26, la vita): lì si spara a raffica
		"errore_con_te": 6.0,  ## e quante volte tanto quando mira a chi gioca
		"riflessi_con_te": 0.9,  ## secondi fra quando ti vede e il primo dardo: il tempo di accorgersene, e per te di girarti
		"addosso_a_te": 2,     ## quanti, al massimo, ti puntano insieme (`Arena._chi_attaccare`)
		"raffica": [3, 4],     ## quanti dardi di fila, da tanti a tanti
		"fra_dardi": 0.26,     ## secondi fra un dardo e l'altro della stessa raffica
		"pausa": [1.0, 1.9],   ## secondi fra una raffica e l'altra: chi gioca riprende la mira, si sposta, guarda dove sono gli altri
		"lato_giusto": 0.5,    ## quante volte schiva dalla parte con più spazio
		"salto": 0.10,         ## quanto spesso salta cambiando direzione
		"dischi": false,       ## se tira ai bersagli bonus (`Arena._bonus_per`)
		"pillole": 6.0,        ## entro quanti metri devia per una pillola; a «facile» fino alla tappa 26 la prendeva solo se ci passava sopra; con le vite lunghe i bottini andavano tutti a chi gioca
		"solo_chi_porta": 10.0,  ## nella PALLA tira solo a chi porta palle, ed entro questi metri; -1: a chiunque (`Arena._chi_attaccare`; tappa 13, B)
	},
	{
		"nome": "medio",
		"reazione": 0.25,
		"errore_gradi": 2.2,
		"ricarica": 1.3,
		"errore_duello": 1.6,
		"errore_con_te": 5.4,
		"riflessi_con_te": 0.65,
		"addosso_a_te": 2,
		"raffica": [3, 4],
		"fra_dardi": 0.22,
		"pausa": [0.9, 1.7],
		"lato_giusto": 0.85,
		"salto": 0.18,
		"dischi": true,
		"pillole": 8.0,
		"solo_chi_porta": -1.0,
	},
	{
		"nome": "duro",
		"reazione": 0.12,
		"errore_gradi": 0.8,
		"ricarica": 1.0,
		"errore_duello": 1.2,
		"errore_con_te": 1.8,
		"riflessi_con_te": 0.25,
		"addosso_a_te": 99,
		"raffica": [4, 6],
		"fra_dardi": 0.20,
		"pausa": [0.6, 1.1],
		"lato_giusto": 1.0,
		"salto": 0.28,
		"dischi": true,
		"pillole": 13.0,
		"solo_chi_porta": -1.0,
	},
]

## Chi insegue e a chi spara. Senza, resta dov'è — ma continua a schivare: è così
## che i collaudi possono sparargli addosso senza rincorrerlo.
var bersaglio: Node3D = null

## **Un bersaglio bonus a tiro** (tappa 11, blocco F). Lo assegna l'arena, nel turno in cui
## l'avversario si guarda intorno, quando ne vede uno acceso. Ci spara solo se intanto non
## ha un concorrente davanti: i punti di un bersaglio non valgono un avversario che ti
## spara addosso. Non cambia dove va: lo prende passando, come chiunque.
var bonus: BersaglioBonus = null

## **L'interruttore della caccia** (tappa 7, blocco C). Spento — poligono,
## angolo, i collaudi delle tappe 1-3 — l'avversario sa sempre dove sei, che è
## quello che serve a uno sparring partner e che quelle tappe hanno provato.
## Acceso — la partita nell'arena — ti vede, ti ricorda, o ti cerca: misurato il
## 12/09/2026, ti inseguiva senza vederti l'84% del tempo.
var caccia := false

## **La meta da raggiungere**, e la mette l'arena: nella GARA la prossima bandiera (tappa 11,
## blocco D1), nella PALLA la palla da prendere o il posto davanti alla porta da cui tirare
## (blocco D2). Finché c'è, i piedi vanno lì e basta — sulla rete di cammino, senza girare
## intorno a nessuno — e il bersaglio serve solo a sparare, senza fermarsi. `Vector3.INF`:
## nessuna meta, e tutto il resto si comporta come prima.
var traguardo := Vector3.INF

## Se lo vede **in questo fotogramma**: lo stesso raggio serve a guardare, a
## muoversi e a sparare, e si paga una volta sola.
var _vede := false
var _vedeva := false
## L'ultima notizia: dove l'ha visto, o sentito sparare, o da dove l'ha colpito.
## L'età negativa vuol dire «nessuna notizia».
var _notizia := Vector3.ZERO
var _eta_notizia := -1.0
var _ronda := Vector3.ZERO
var _ronda_da := 0.0
## Quanto dura il duello, e quanto manca alla fine della tregua che lo segue.
var _duello_da := 0.0
var _tregua := 0.0

var _livello := 1
var _ricarica := 0.0
## Quanti dardi restano della raffica che sta tirando, a chi, e da quanto non lo vede.
var _in_canna := 0
var _guardato: Node3D = null
var _perso_da := 0.0
var _immunita := 0.0
## Sta dietro a chi scappa in classifica: lo sceglie l'arena (`Arena._chi_ti_sta_dietro`).
var rivale := false
## **A SQUADRE** (tappa 26, pezzo 4). Di che squadra è, meno uno se si gioca tutti contro tutti; se sta con chi gioca; i compagni, coi loro corpi per la fisica: i
## suoi dardi ci passano attraverso, e non gli coprono la vista. Dove va lo decide `Squadre`: il posto a cui l'ha mandato, chi va ad aiutare, dove si ripara
## quando la vita è poca. `mano`: quante volte tanto sbaglia la mira.
var squadra := -1
## Nello SCONTRO contorno e anello sono arancio (Ludovico, 2/01/2027): il lime fra le foglie si perdeva. In GARA, nella PALLA e nelle prove resta il lime.
var nello_scontro := false
var con_te := false
var compagni: Array[Node3D] = []
var amici: Array[RID] = []
var mano := 1.0
var _mandato := Vector3.INF
var _aiuta: Node3D = null
var _aiuta_per := 0.0
var _riparo := Vector3.INF
var _riparo_per := 0.0
var _minaccia := Vector3.INF
## Il posto che tiene chi si apposta, verso dove guarda, e per quanto ancora (`apposta`). `da_vicino`: chi corre combatte più sotto degli altri.
var _posta := Vector3.INF
var _posta_verso := Vector3.FORWARD
var _posta_per := 0.0
var da_vicino := false
## Da quanti metri sente sparare quelli di là (`Squadre.ORECCHIO`); zero, come nello SCONTRO.
var orecchio := 0.0
## Come in `Giocatore`: li mette l'arena.
var pace := IMMUNITA
var vale := Balistica.PUNTI_DIRETTO
var _schivata := 0.0
var _verso_schivata := Vector3.ZERO
var _strafe := 1.0
var _cambio_strafe := 0.0
var _prossimo_esame := 0.0
var _posizione_vista := Vector3.ZERO
var _velocita_vista := Vector3.ZERO
var _prima_occhiata := true

## I dardi già visti: quanto manca prima che l'occhio li registri, e quelli su cui
## la schivata è già partita. Chiave: l'identificativo del dardo.
var _allarmi := {}
var _gia_schivati := {}

## La strada verso il bersaglio, e a che punto la sta percorrendo.
var _percorso := PackedVector3Array()
var _passo := 0
var _prossimo_percorso := 0.0
## Da quanto si segue la stessa strada, e per quanto ancora se ne toccano i punti da vicino.
var _eta_strada := 0.0
var _preciso := 0.0
var _stava_camminando := false
var _fermo_da := 0.0

var _aspetto: Node3D
var _canna: Node3D
## Il gradino appena salito che il corpo visibile non ha ancora raggiunto (`Gradino`).
var _scalino := 0.0
## Il corpo vero (tappa 8): chi è, e il nodo che corre, spara e accusa i colpi.
var personaggio := "BRACE"
## Il turbo dei potenziamenti (tappa 8, blocco H): lo accende `Potenziamenti`. Il
## FULMINE di un altro la porta a metà (tappa 11, blocco B).
var spinta := 1.0
## Il RADAR (tappa 11, blocco B): finché dura sa sempre dov'è il suo bersaglio, anche
## dietro un muro. Lo accende `Potenziamenti`; chi attaccare lo decide l'arena.
var radar := false
var _corpo: Corpo
var _targhetta: Label3D
## La barra della vita sotto il nome (tappa 26): quanta ne resta, da 0 a 1 (-1: non si conta, fuori dallo SCONTRO), e
## quanto dura ancora il lampo di quella appena persa.
var _barra: Sprite3D
var _vita := -1.0
var _lampo_vita := 0.0
var _anello: MeshInstance3D
var _nome_zitto := 0.0
var _fantasma := false
## Quanto è diradato (`dirada`): 0 pieno.
var _rado := 0.0
## Ha addosso la pelle a puntini perché visto da vicino, dagli occhi (`consuma`).
var _consumato := false
## La festa del podio (tappa 14, blocco F): fermo, senza contorno, e salta sul posto.
var _festa := false
var _festa_senza_nome := false


static func crea(genitore: Node, dove: Vector3, livello: int = 1, chi := "BRACE", di := -1, scontro := false) -> Avversario:
	var bot := Avversario.new()
	bot._livello = clampi(livello, 0, TARATURE.size() - 1)
	bot.personaggio = chi
	bot.squadra = di
	bot.nello_scontro = scontro
	bot.con_te = di == 0
	genitore.add_child(bot)
	bot.global_position = dove
	return bot


func _ready() -> void:
	add_to_group(GRUPPO)
	collision_layer = Strati.COMBATTENTI
	collision_mask = Strati.SOLIDO
	_costruisci()


## Il contorno si aggiorna con il disegno, non con la fisica: dipende da dove sta
## la camera, e la camera si muove a ogni fotogramma.
func _process(delta: float) -> void:
	_nome_zitto = maxf(_nome_zitto - delta, 0.0)
	if _lampo_vita > 0.0:
		_lampo_vita -= delta
		if _lampo_vita <= 0.0:
			_barra.texture = disegno_della_barra(_vita, false, squadra >= 0)
	_aggiorna_i_contorni()
	if _scalino > 0.0:
		_scalino = move_toward(_scalino, 0.0, delta * Gradino.VISTA)
		_aspetto.position.y = -_scalino


func _physics_process(delta: float) -> void:
	_ricarica = maxf(_ricarica - delta, 0.0)
	_immunita = maxf(_immunita - delta, 0.0)
	_lampeggia()
	# Una volta per fotogramma, non due: guardare, muoversi e sparare fanno la
	# stessa domanda allo stesso spazio.
	_vede = _guarda_se_lo_vede()
	_guarda_il_bersaglio(delta)
	_gira_per_l_arena(delta)

	_prossimo_esame -= delta
	if _prossimo_esame <= 0.0:
		_prossimo_esame = 1.0 / ESAMI_AL_SECONDO
		_esamina_i_dardi()
	_scala_gli_allarmi(delta)

	_aggiorna_il_percorso(delta)
	_muovi(delta)
	_controlla_se_sono_incastrato(delta)
	_si_accorge(delta)
	_mira_e_spara()
	_aggiorna_il_corpo(delta)


## Il corpo segue i piedi e la mira: la velocità vera, se tocca terra, e quanto
## alza o abbassa il blaster per puntare dove mira. L'origine è l'altezza degli
## occhi e non la bocca dell'arma: la bocca costa un raggio, e qui basta l'angolo.
func _aggiorna_il_corpo(delta: float) -> void:
	if _corpo == null:
		return
	var verso := punto_di_mira() - (global_position + Vector3(0, ALTEZZA_OCCHI, 0))
	var orizzontale := Vector2(verso.x, verso.z).length()
	var pendenza := atan2(verso.y, maxf(orizzontale, 0.01))
	_corpo.aggiorna(velocity, is_on_floor(), pendenza, delta)


func livello() -> int:
	return _livello


func nome_livello() -> String:
	return String(TARATURE[_livello]["nome"])


func imposta_livello(nuovo: int) -> void:
	_livello = clampi(nuovo, 0, TARATURE.size() - 1)
	_ricarica = 0.0


func passa_al_livello_seguente() -> void:
	imposta_livello((_livello + 1) % TARATURE.size())


## L'hanno preso. Stesso conto dei bersagli: 25 punti, 50 se di sponda.
## Restituisce falso se era immune, così chi ha sparato sa se ha fatto punti
## davvero.
func incassa(muri: int, da: Object = null) -> bool:
	if _immunita > 0.0:
		return false
	_immunita = pace
	# Sopra chi è stato colpito sale l'etichetta dei punti: il suo nome tace finché dura,
	# perché due scritte non si coprono mai (tappa 14).
	_nome_zitto = Comandi.VITA_ETICHETTA
	if _corpo != null:
		_corpo.colpito(da)
	var valgono := Balistica.punti_del_colpo(muri, vale)
	centrato.emit(valgono, muri)
	preso_da.emit(da, valgono, muri)
	if caccia and da is Node3D and da == bersaglio:
		# Chi ti prende, sai da dove: è la notizia più cara che ci sia.
		_notizia = (da as Node3D).global_position
		_eta_notizia = 0.0
	if da is Node3D:
		var indietro := global_position - (da as Node3D).global_position
		indietro.y = 0.0
		if indietro.length_squared() > 0.001:
			velocity += indietro.normalized() * CONTRACCOLPO
	return true


## Chi è appena rinato non si può colpire per qualche secondo, e lampeggia come
## dopo un colpo (tappa 11, blocco A: `Arena.PROTEZIONE`).
func proteggi(secondi: float) -> void:
	_immunita = maxf(_immunita, secondi)


func immune() -> bool:
	return _immunita > 0.0


## Se il segno d'anticipo di chi gioca può puntarlo (tappa 15, blocco A): non da FANTASMA,
## che serve a non farsi trovare, e non mentre un colpo non varrebbe niente.
func si_anticipa() -> bool:
	return visible and not con_te and not _fantasma and not _festa and not immune()


## Il corpo vero: serve all'arena, che ci accende la sagoma del radar.
func corpo() -> Corpo:
	return _corpo


## **La festa del podio** (tappa 14, blocco F): a partita finita i primi tre non giocano
## più e si guardano da vicino. La fisica si ferma (il corpo lo muove l'arena, con
## `festeggia`) e il contorno lime si spegne: dice «avversario», e lì non serve più.
## Nome e anello a terra restano; chi ha vinto il nome non lo porta (`senza_nome`): lo
## dice la striscia sotto la parola, e sopra la sua testa ci finirebbe dietro.
func in_festa(accesa: bool, senza_nome := false) -> void:
	_festa = accesa
	_festa_senza_nome = accesa and senza_nome
	set_physics_process(not accesa)
	velocity = Vector3.ZERO
	if _corpo != null:
		_corpo.lampeggia(false)


## Il FANTASMA (tappa 11, blocco B): il corpo diventa un velo e il nome sopra la testa
## si spegne. Lo accende `Potenziamenti`.
func fantasma(acceso: bool) -> void:
	_fantasma = acceso
	if _corpo != null:
		_corpo.fantasma(acceso)


## **Chi sta fra la camera e chi gioca si dirada** (tappa 18, passo 8): al via della GARA quattro avversari
## coprivano mezzo schermo e tutto il personaggio. Lo decide `Giocatore._dirada_chi_copre`.
func dirada(copre: bool, delta: float) -> void:
	if not copre and _rado == 0.0 and not _consumato:
		return
	_consumato = false
	_rado = move_toward(_rado, 1.0 if copre else 0.0, delta / 0.15)
	_corpo.dirada(_rado * DIRADATO)


## **Visto dagli occhi e da addosso** (tappa 26, `Giocatore._consuma_chi_e_addosso`): quello che sta a meno di `metri` dalla camera non si disegna, da subito. Un
## compagno che `copre` il mirino si fa trasparente in un decimo e mezzo: si vede a puntini da `a_meta` metri in poi.
func consuma(metri: float, copre: bool, delta: float, a_meta := 0.0) -> void:
	if metri <= 0.0 and not copre and _rado == 0.0 and not _consumato:
		return
	_rado = move_toward(_rado, 1.0 if copre else 0.0, delta / 0.15)
	var quanto := maxf(metri, a_meta * _rado)
	_consumato = quanto > 0.0
	_corpo.dirada(quanto / Corpo.SPARISCE)


## Se è più rado che pieno: serve ai collaudi.
func diradato() -> bool:
	return _rado > 0.5


## Dove mira adesso: il punto **davanti** al bersaglio, non il bersaglio.
## È pubblica perché è la cosa che il collaudo deve poter guardare da fuori.
func punto_di_mira() -> Vector3:
	# Un bersaglio bonus sta fermo: niente anticipo.
	if _al_bonus():
		return bonus.centro()
	# In gara, se non ha nessuno davanti, guarda la strada: il prossimo passo, non la
	# bandiera dall'altra parte del muro.
	if in_gara() and (bersaglio == null or not is_instance_valid(bersaglio) or not _vede):
		var passo := _prossimo_passo()
		if passo.length_squared() < 0.04:
			passo = _meta() - global_position
		return global_position + passo + Vector3(0, ALTEZZA_PETTO, 0)
	if bersaglio == null or not is_instance_valid(bersaglio):
		return global_position - global_transform.basis.z * 10.0
	# In caccia, se non lo vede, guarda dove sta andando — l'ultima notizia o il
	# giro di ronda. Un avversario che punta l'arma verso un corpo dietro un muro
	# è esattamente quello che dal telefono sembrava telepatia.
	if caccia and not _vede:
		if al_riparo() and _minaccia != Vector3.INF:
			return _minaccia + Vector3(0, ALTEZZA_PETTO, 0)
		if appostato() and global_position.distance_to(_posta) < SULLA_POSTA:
			# Guarda il campo, girando piano la testa di qua e di là.
			return global_position + _posta_verso.rotated(Vector3.UP, sin(_vissuto * 0.7) * 0.6) * 10.0 + Vector3(0, ALTEZZA_PETTO, 0)
		return _meta() + Vector3(0, ALTEZZA_PETTO, 0)
	var centro := _centro_del_bersaglio()
	var bocca := _bocca()
	# Due giri: il tempo di volo dipende dalla distanza, e la distanza dipende dal
	# punto anticipato. È la correzione del 1999, che funzionava anche in bassa
	# gravità perché teneva conto della zona (RICERCA-ORIGINALE.md § 8).
	var mira := centro
	for giro in 2:
		var tempo := bocca.distance_to(mira) / Proiettile.velocita
		mira = centro + _velocita_vista * tempo
	return mira


## Quanto tempo manca prima che un dardo gli arrivi addosso, contando tutti i
## rimbalzi che gli restano. Negativo se quel dardo non è un problema.
##
## Qui sta il cuore della tappa: **è la stessa funzione della linea di mira**.
## Chi sa leggere un rimbalzo lo schiva, chiunque sia.
func tempo_all_impatto(dardo: Proiettile) -> float:
	if dardo == null or not is_instance_valid(dardo) or not dardo.in_volo():
		return -1.0
	var portata := dardo.corsa() * ORIZZONTE_ALLARME
	var tratti := Balistica.traiettoria(get_world_3d().direct_space_state,
			dardo.global_position, dardo.verso(), portata,
			dardo.muri_restanti(), dardo.esclusi())
	if tratti.is_empty():
		return -1.0
	# Due altezze invece di una: un corpo è alto quasi due metri, e un colpo alla
	# testa misurato dal petto sembrerebbe passare lontano.
	var soglia := RAGGIO_CORPO + Proiettile.RAGGIO + MARGINE_PERICOLO
	var migliore := -1.0
	for altezza in [ALTEZZA_PETTO, ALTEZZA_SPALLE]:
		var esito := Balistica.avvicinamento(tratti, global_position + Vector3(0, altezza, 0))
		if float(esito[0]) <= soglia:
			var tempo := float(esito[1]) / dardo.corsa()
			if migliore < 0.0 or tempo < migliore:
				migliore = tempo
	return migliore


## Sta schivando in questo momento.
func in_schivata() -> bool:
	return _schivata > 0.0


func _centro_del_corpo() -> Vector3:
	return global_position + Vector3(0, ALTEZZA_PETTO, 0)


func _centro_del_bersaglio() -> Vector3:
	return _posizione_vista + Vector3(0, ALTEZZA_PETTO, 0)


## Dove sta davvero la bocca dell'arma. La canna sporge in avanti e appoggiandosi
## a una parete finirebbe dall'altra parte del muro: sparare da lì vorrebbe dire
## attraversarlo. È lo stesso controllo che fa il giocatore, per lo stesso motivo.
func _bocca() -> Vector3:
	var spalla := global_position + Vector3(0, ALTEZZA_OCCHI, 0)
	var punta := _canna.global_position
	var domanda := PhysicsRayQueryParameters3D.create(spalla, punta, Strati.SOLIDO, [get_rid()])
	var esito := get_world_3d().direct_space_state.intersect_ray(domanda)
	if esito.is_empty():
		return punta
	return (esito["position"] as Vector3) + (esito["normal"] as Vector3) * 0.08


## L'avversario **guarda**, non legge nel pensiero: la velocità del bersaglio la
## ricava dagli spostamenti, come farebbe un giocatore. Così l'anticipo funziona
## contro qualunque cosa si muova, e non solo contro chi ha una velocità da
## esibire.
func _guarda_il_bersaglio(delta: float) -> void:
	if bersaglio == null or not is_instance_valid(bersaglio):
		return
	if caccia and not _vede:
		# Coperto: la posizione resta quella dell'ultima volta e l'anticipo si
		# spegne — non si anticipa un fantasma. La notizia intanto invecchia.
		_vedeva = false
		_velocita_vista = _velocita_vista.lerp(Vector3.ZERO, minf(delta * 4.0, 1.0))
		if radar or _a_caccia():
			# Col RADAR la notizia è sempre fresca: sa dov'è anche dietro un muro.
			_notizia = bersaglio.global_position
			_eta_notizia = 0.0
		elif _eta_notizia >= 0.0:
			_eta_notizia += delta
		return
	if caccia:
		# Lo vede: notizia fresca. E se l'ha appena ritrovato si riparte
		# dall'occhiata, o lo scarto fra dove l'aveva lasciato e dove sta adesso
		# diventerebbe una velocità da trenta metri al secondo.
		if not _vedeva:
			_passa_oltre = squadra >= 0 and bersaglio.global_position.distance_to(global_position) > LI_ACCANTO and ci_sono_gia(bersaglio.global_position)
			_prima_occhiata = true
		if _gli_va_addosso():
			_notizia = bersaglio.global_position
			_eta_notizia = 0.0
		_vedeva = true
	var adesso := bersaglio.global_position
	if _prima_occhiata:
		_prima_occhiata = false
		_posizione_vista = adesso
		_velocita_vista = Vector3.ZERO
		return
	if delta > 0.0:
		var grezza := (adesso - _posizione_vista) / delta
		grezza.y = 0.0
		# Un filo di livellamento: senza, un urto contro un muro manderebbe
		# l'anticipo a dieci metri di distanza per un solo fotogramma.
		_velocita_vista = _velocita_vista.lerp(grezza, 0.35)
	_posizione_vista = adesso


## L'allarme: guarda i dardi in volo che non sono suoi e segna quelli che gli
## arriveranno addosso. Non serve che nessuno glielo dica — nell'originale
## l'avviso era una proprietà per arma, e quasi nessuna ce l'aveva.
func _esamina_i_dardi() -> void:
	for nodo in get_tree().get_nodes_in_group(Proiettile.GRUPPO):
		var dardo := nodo as Proiettile
		if dardo == null or dardo.tiratore == self:
			continue
		# Quelli dei compagni lo attraversano.
		if squadra >= 0 and is_instance_valid(dardo.tiratore) and compagni.has(dardo.tiratore):
			continue
		var chiave := dardo.numero
		if tempo_all_impatto(dardo) < 0.0:
			# Non è più un pericolo: si dimentica del tutto. Anche la schivata
			# già fatta, perché lo stesso dardo può tornare indietro dopo un
			# rimbalzo — e allora è un pericolo nuovo, da schivare di nuovo.
			_allarmi.erase(chiave)
			_gia_schivati.erase(chiave)
		elif not _allarmi.has(chiave) and not _gia_schivati.has(chiave):
			_allarmi[chiave] = float(TARATURE[_livello]["reazione"])


## Il tempo di reazione: l'allarme è acceso, ma l'avversario si muove solo quando
## se ne accorge. È qui che sta la differenza fra facile e duro — non nel sapere
## schivare, che lo sanno tutti.
func _scala_gli_allarmi(delta: float) -> void:
	for chiave in _allarmi.keys():
		var dardo := Proiettile.del_volo(int(chiave))
		if dardo == null or not dardo.in_volo():
			_allarmi.erase(chiave)
			continue
		_allarmi[chiave] = float(_allarmi[chiave]) - delta
		if float(_allarmi[chiave]) <= 0.0:
			_allarmi.erase(chiave)
			_gia_schivati[chiave] = true
			_schiva(dardo)
	# Le chiavi dei dardi spariti non restano in giro a occupare posto.
	for chiave in _gia_schivati.keys():
		if Proiettile.del_volo(int(chiave)) == null:
			_gia_schivati.erase(chiave)


## Il balzo. Di lato rispetto al dardo, verso la parte dove c'è spazio: schivare
## dentro un muro è peggio che non schivare.
func _schiva(dardo: Proiettile) -> void:
	var lato := dardo.verso().cross(Vector3.UP)
	lato.y = 0.0
	if lato.length_squared() < 0.001:
		lato = global_transform.basis.x
	lato = lato.normalized()

	var spazio_a := _spazio_libero(lato)
	var spazio_b := _spazio_libero(-lato)
	var migliore := lato
	if absf(spazio_a - spazio_b) > 0.3:
		migliore = lato if spazio_a > spazio_b else -lato
	else:
		# Spazio uguale da tutte e due le parti: si continua da dove si stava già
		# andando. Cambiare lato a metà scarto vuol dire **rientrare** nella
		# traiettoria del dardo — e da fuori sembra un avversario ubriaco.
		var moto := Vector3(velocity.x, 0.0, velocity.z)
		if moto.dot(lato) < -0.5:
			migliore = -lato

	var scelto := migliore
	if randf() > float(TARATURE[_livello]["lato_giusto"]):
		scelto = -migliore
	# Il lato sbagliato è un errore di scelta, non un suicidio: se di là c'è un
	# muro a un metro il balzo non parte, e l'errore si vede lo stesso.
	if _spazio_libero(scelto) < SPAZIO_MINIMO_SCHIVATA:
		scelto = migliore
	if _spazio_libero(scelto) < SPAZIO_MINIMO_SCHIVATA:
		# Chiuso da tutte e due le parti: si salta, che è l'altra via d'uscita.
		if is_on_floor():
			velocity.y = Giocatore.SPINTA_SALTO
		return

	_verso_schivata = scelto
	_schivata = DURATA_SCHIVATA
	if _corpo != null:
		_corpo.schiva(scelto)


func _spazio_libero(verso: Vector3) -> float:
	var portata := SPAZIO_MINIMO_SCHIVATA + 1.5
	var da := _centro_del_corpo()
	var domanda := PhysicsRayQueryParameters3D.create(da, da + verso * portata,
			Strati.SOLIDO, [get_rid()])
	var esito := get_world_3d().direct_space_state.intersect_ray(domanda)
	if esito.is_empty():
		return portata
	return da.distance_to(esito["position"])


## Il movimento: gira intorno al bersaglio tenendosi a distanza di tiro. Non è un
## percorso calcolato — in una stanza sola non serve, e il navmesh è di un'altra
## tappa — ma non resta mai fermo, che è la cosa che conta per chi deve imparare
## ad anticipare.
func _muovi(delta: float) -> void:
	var voluta := Vector3.ZERO
	if _schivata > 0.0:
		_schivata -= delta
		# Il turbo non allunga il balzo, come prima; il FULMINE lo accorcia.
		voluta = _verso_schivata * VELOCITA_SCHIVATA * minf(spinta, 1.0)
	elif in_gara():
		voluta = _direzione_di_corsa() * Giocatore.VELOCITA * spinta
	elif bersaglio != null and is_instance_valid(bersaglio):
		voluta = _direzione_tattica(delta) * Giocatore.VELOCITA * spinta * (PASSO_DI_CHI_ARRIVA if _arriva > 0.0 else 1.0)
	else:
		# Senza bersaglio non si cammina: senza questa riga restava acceso il «stavo
		# camminando» dell'ultimo percorso, e da fermo l'avversario si credeva
		# incastrato e saltava ogni mezzo secondo — a fine partita, sul podio, tutti
		# e cinque (visto il 03/10/2026, appena i corpi hanno avuto le gambe).
		_stava_camminando = false

	if squadra >= 0 and _schivata <= 0.0 and voluta.length_squared() > 0.001:
		voluta = _non_in_fila(voluta)
	if con_te and _schivata <= 0.0 and bersaglio != null:
		voluta = _fuori_dal_tiro(voluta, delta)
	var presa := 1.0 if is_on_floor() else Giocatore.CONTROLLO_ARIA
	var piano := Vector3(velocity.x, 0.0, velocity.z)
	if voluta.length_squared() > 0.001:
		piano = piano.move_toward(voluta, Giocatore.ACCELERAZIONE * presa * delta)
	elif is_on_floor():
		piano = piano.move_toward(Vector3.ZERO, Giocatore.ATTRITO * delta)
	velocity.x = piano.x
	velocity.z = piano.z

	if not is_on_floor():
		velocity.y -= Giocatore.GRAVITA * delta
	elif velocity.y < 0.0:
		velocity.y = -0.1
	_scalino = minf(_scalino + Gradino.sali(self, delta), Gradino.ALTEZZA)
	move_and_slide()

	# Guarda dove spara, non dove corre: l'arma deve seguire la mira, o si vede
	# un avversario che colpisce di spalle.
	var verso_mira := punto_di_mira() - global_position
	verso_mira.y = 0.0
	if verso_mira.length_squared() > 0.01:
		rotation.y = atan2(-verso_mira.x, -verso_mira.z)


## **I compagni non si corre in fila né uno dentro l'altro**: chi ne ha uno a un passo si sposta di lato, e chi gli sta dietro rallenta un poco. Solo di lato
## alla propria strada: in una porta si passa lo stesso, un corpo non ferma l'altro.
const FRA_COMPAGNI := 1.9


func _non_in_fila(voluta: Vector3) -> Vector3:
	var avanti := voluta.normalized()
	var fuori := voluta
	for altro in compagni:
		if altro == self or not is_instance_valid(altro):
			continue
		var da_lui := global_position - altro.global_position
		if absf(da_lui.y) > 1.2:
			continue
		da_lui.y = 0.0
		var quanto := da_lui.length()
		if quanto >= FRA_COMPAGNI:
			continue
		var lato := avanti.cross(Vector3.UP)
		var verso := da_lui.dot(lato)
		if absf(verso) < 0.05:
			verso = 1.0 if get_instance_id() > altro.get_instance_id() else -1.0
		fuori += lato * signf(verso) * 2.6 * (1.0 - quanto / FRA_COMPAGNI)
		if da_lui.dot(avanti) < -0.2:
			fuori -= avanti * 1.4
	return fuori.limit_length(voluta.length())


## **Chi sta davanti alla canna di chi gioca si scosta** (tappa 26, la critica: in un corridoio Gelo copriva tutta la mira). Un compagno a meno di `DAVANTI_A_TE` metri
## e a meno di `FUORI_DAL_TIRO` dalla linea in cui guarda chi gioca va di lato, dalla parte dove sta già; se lì c'è un muro, dall'altra. Chi sta attraversando passa. E
## non ci si mette più di `SI_SCOSTA_PER` secondi di seguito: senza, chi doveva andare di là dalla linea restava sul suo filo per dieci.
const DAVANTI_A_TE := 5.0
const FUORI_DAL_TIRO := 1.0
const PASSO_DI_LATO := 4.5
const SI_SCOSTA_PER := 1.0
const POI_ASPETTA := 2.0
var _scosta := 0.0
var _scosta_da := 100.0


func _fuori_dal_tiro(voluta: Vector3, delta: float) -> Vector3:
	_scosta_da += delta
	var tu := compagni[0] if not compagni.is_empty() else null
	if tu == null or not is_instance_valid(tu) or not tu.visible:
		return voluta
	var da_te := global_position - tu.global_position
	var avanti := -tu.global_transform.basis.z
	var lato := avanti.cross(Vector3.UP)
	var fuori := da_te.dot(lato)
	var lungo := da_te.dot(avanti)
	var di_lato := voluta.dot(lato)
	if lungo < 0.2 or lungo > DAVANTI_A_TE or absf(da_te.y) > 1.5 or absf(fuori) > FUORI_DAL_TIRO or absf(di_lato) > PASSO_DI_LATO:
		return voluta
	if _scosta_da > SI_SCOSTA_PER + POI_ASPETTA:
		_scosta_da = 0.0
		_scosta = signf(fuori) if absf(fuori) > 0.05 else 1.0
		if _spazio_libero(lato * _scosta) < FUORI_DAL_TIRO - absf(fuori) + RAGGIO_CORPO and _spazio_libero(lato * -_scosta) > _spazio_libero(lato * _scosta):
			_scosta = -_scosta
	# Quello che lo riporterebbe in mezzo non conta: avanti e indietro va come voleva.
	if _scosta_da < SI_SCOSTA_PER:
		voluta += lato * (_scosta * PASSO_DI_LATO - di_lato)
	return voluta


## **Dove si sta andando.** È l'unica cosa che la caccia cambia nei piedi: chi lo
## vede gli va addosso come sempre, chi non lo vede va dove l'ha lasciato, e chi
## non ha notizie gira per l'arena. Con la caccia spenta è sempre il bersaglio, e
## tutto quello che c'è sotto si comporta come prima.
func _meta() -> Vector3:
	# In gara si va alla bandiera; una palla colorata a due passi vale la deviazione anche
	# qui, come in Mario Kart (in gara restano TURBO, FULMINE, FANTASMA e RADAR).
	if in_gara():
		var vicina := _sfera_vicina()
		return vicina if vicina != Vector3.INF else traguardo
	if al_riparo():
		return _riparo
	if bersaglio == null or not is_instance_valid(bersaglio):
		return global_position
	if appostato() and not _gli_va_addosso():
		return _posta
	# Una palla colorata a due passi vale la deviazione: la si va a prendere, a meno
	# di avere il bersaglio davanti e vicino — lì prima si combatte (tappa 8, H).
	var sfera := _sfera_vicina()
	if sfera != Vector3.INF:
		return sfera
	if not caccia or _gli_va_addosso():
		return bersaglio.global_position
	if ha_notizia():
		return _notizia
	if _ronda == Vector3.ZERO:
		return global_position
	return _ronda


## Quanto lontano si va a prendere una palla colorata: cresciuto con l'arena (era 11).
const RAGGIO_SFERE := 13.0


func _sfera_vicina() -> Vector3:
	if not caccia or (Potenziamenti.disponibili.is_empty() and Pillole.a_terra.is_empty()):
		return Vector3.INF
	if _vede and bersaglio != null and is_instance_valid(bersaglio) 			and bersaglio.global_position.distance_to(global_position) < 9.0:
		return Vector3.INF
	var migliore := Vector3.INF
	# Nelle mappe a turni le sfere sono punti di ronda: la deviazione vale solo per quella che si ha accanto. A tredici metri in
	# linea d'aria, di là da una casa, si andava avanti e indietro senza prenderla mai (un terzo del tempo in piazza).
	var vicina: float = giro.get("sfere", RAGGIO_SFERE)
	for punto in Potenziamenti.disponibili:
		if absf(punto.y - global_position.y) > 2.5:
			continue
		var d := Vector2(punto.x - global_position.x, punto.z - global_position.z).length()
		if d < vicina:
			vicina = d
			migliore = punto
	# Le pillole di chi è uscito, entro i metri del suo livello (tappa 15, blocco C).
	vicina = minf(vicina, float(_modi()["pillole"]))
	for punto in Pillole.a_terra:
		var d := Vector2(punto.x - global_position.x, punto.z - global_position.z).length()
		if d < vicina and absf(punto.y - global_position.y) <= 2.5:
			vicina = d
			migliore = punto
	return migliore


## Se sa ancora dove cercare. Pubblica: è la cosa che il collaudo deve poter
## guardare da fuori senza aprire il codice.
func ha_notizia() -> bool:
	return _eta_notizia >= 0.0 and _eta_notizia < float(giro.get("memoria", MEMORIA))


## Dove sta cercando adesso. Vale la notizia, e in mancanza il punto di ronda.
func dove_cerca() -> Vector3:
	return _meta()


## Uno sparo, da qualche parte. Se è del proprio bersaglio ed è abbastanza
## vicino, è una notizia: si va a vedere. Gli spari degli altri non dicono niente
## su chi si sta cercando — e chi attacca chi lo decide l'arena, ogni sei decimi.
func senti_sparo(dove: Vector3, chi: Object) -> void:
	if not caccia or chi == self:
		return
	# A SQUADRE si va a vedere chiunque spari qui vicino, se è di là: nessuno dice da che parte sono, e gli spari sono l'unico modo di saperlo.
	if chi != bersaglio and (squadra < 0 or _vede or al_riparo() or compagni.has(chi)):
		return
	if global_position.distance_to(dove) > (orecchio if orecchio > 0.0 else float(giro.get("addosso", ADDOSSO)) if a_posti else ORECCHIO):
		return
	if squadra >= 0 and ci_sono_gia(dove):
		return
	_notizia = dove
	_eta_notizia = 0.0


## Lì ci sono già in due dei suoi, **o ci stanno andando**: se la vedono loro. Senza, uno scontro in mezzo alla mappa lo sentivano tutti e dodici, e finivano lì. Fino alla
## tappa 28 si contava solo chi era già arrivato: allo stesso sparo partivano tutti insieme, perché lì non c'era ancora nessuno (Ludovico, 1/01/2027: «momenti di calca»).
const BASTANO := 2
const LI_ACCANTO := 16.0


func ci_sono_gia(dove: Vector3) -> bool:
	var quanti := 0
	for altro in compagni:
		if altro != self and is_instance_valid(altro) and (altro.global_position.distance_to(dove) < LI_ACCANTO or (altro is Avversario and (altro as Avversario).ci_va(dove))):
			quanti += 1
	return quanti >= BASTANO


## **A chi vede da lontano, in mezzo a due dei suoi, tira e basta**: non gli va incontro, e continua per la sua strada. Si decide quando lo si vede, e non si cambia idea a metà.
var _passa_oltre := false


## Sta andando lì, chiamato da un compagno o da uno sparo.
func ci_va(dove: Vector3) -> bool:
	return ha_notizia() and not al_riparo() and _notizia.distance_to(dove) < LI_ACCANTO


## Chi spara avvisa il gruppo. Statica perché la chiama anche chi non è un
## avversario, e passa dai nodi del gruppo per non legare nessuno a questa classe.
static func si_e_sparato(albero: SceneTree, dove: Vector3, chi: Object) -> void:
	if albero == null:
		return
	for nodo in albero.get_nodes_in_group(GRUPPO):
		(nodo as Avversario).senti_sparo(dove, chi)


## **La ronda**: nessuna notizia, e allora si gira. Si punta a una delle partenze
## — i posti dove la gente c'è — e se ne cambia quando ci si arriva, o quando è
## chiaro che non ci si arriva.
func _gira_per_l_arena(delta: float) -> void:
	if not caccia or in_gara() or bersaglio == null or not is_instance_valid(bersaglio):
		return
	_vissuto += delta
	_aiuta_per = maxf(_aiuta_per - delta, 0.0)
	if _riparo_per > 0.0:
		_riparo_per -= delta
		# Si torna a combattere con la vita piena, o quando si è aspettato abbastanza.
		if _riparo_per <= 0.0 or _vita >= 0.999:
			_riparo = Vector3.INF
			_riparo_per = 0.0
			ricomincia_il_cammino()
	if appostato():
		_posta_per -= delta
		# Se ha qualcuno davanti finisce prima quello, ma non resta lì per sempre.
		if _posta_per <= (-ANCORA_UN_PO if _vede else 0.0):
			lascia_la_posta()
	if a_posti:
		_tregua = maxf(_tregua - delta, 0.0)
		_arriva = maxf(_arriva - delta, 0.0)
		_duello_da = _duello_da + delta if _gli_va_addosso() else 0.0
		if _duello_da > float(giro.get("duello", DUELLO)) and not _a_caccia():
			_tregua = float(giro.get("tregua", TREGUA))
			_eta_notizia = SCADUTA
	# Arrivato dov'era, o fin dove porta la strada: chi si è visto l'ultima volta a mezz'aria sopra uno
	# scivolo non si raggiunge, e ci si restava fermi in cima ad aspettare.
	if a_posti and not _vede and not radar and not _a_caccia() and ha_notizia() \
			and (global_position.distance_to(_notizia) < PASSO_PRESO * 1.5 or (_eta_notizia > 1.0
			and not _percorso.is_empty() and global_position.distance_to(_percorso[-1]) < PASSO_PRESO)):
		_eta_notizia = SCADUTA
	if squadra >= 0:
		# A SQUADRE non c'è ronda: si va dove manda `Squadre`, e finito uno scontro si riprende di lì.
		if _mandato != Vector3.INF and _ronda != _mandato and not _gli_va_addosso() and not ha_notizia():
			_ronda = _mandato
			ricomincia_il_cammino()
		return
	if _gli_va_addosso() or ha_notizia():
		_ronda = Vector3.ZERO
		return
	_ronda_da += delta
	if _ronda == Vector3.ZERO or _ronda_da > (RONDA_PAZIENZA_LUNGA if a_posti else RONDA_PAZIENZA) 			or global_position.distance_to(_ronda) < (RONDA_ARRIVATO if posti_di_ronda.is_empty() else RONDA_ARRIVATO_STRETTO):
		_scegli_la_ronda()


func _scegli_la_ronda() -> void:
	if not posti_di_ronda.is_empty():
		_scegli_la_zona()
		return
	if punti_di_ronda.is_empty():
		_ronda = Vector3.ZERO
		return
	var candidati: Array[Vector3] = []
	for punto in punti_di_ronda:
		if punto != _ronda and global_position.distance_to(punto) > (RONDA_LONTANO if a_posti else RONDA_ARRIVATO * 2.0):
			candidati.append(punto)
	if candidati.is_empty():
		candidati = punti_di_ronda.duplicate()
	# Una volta su due si va a prendere una sfera che c'è, dovunque sia: è quello che porta qualcuno in
	# cima alla TORRE e in fondo al CANYON.
	if a_posti and randf() < 0.5 and not Potenziamenti.disponibili.is_empty():
		candidati.assign(Potenziamenti.disponibili)
	_ronda = candidati[randi() % candidati.size()]
	_ronda_da = 0.0
	ricomincia_il_cammino()


## La ronda a turni: ancora un punto della zona in cui si è, o la zona dove si manca da più tempo.
func _scegli_la_zona() -> void:
	if _arrivato_il < 0.0 and global_position.distance_to(_ronda) < RONDA_ARRIVATO_STRETTO:
		_arrivato_il = _vissuto
	# Dopo una zona, un'altra: anche quando alla prima non ci si arriva in tempo.
	if _zona == "" or (_arrivato_il >= 0.0 and _vissuto - _arrivato_il > RESTA) or _ronda_da > RONDA_PAZIENZA_LUNGA:
		if _zona != "":
			_stato_in[_zona] = _vissuto
		var meglio := -INF
		var nuova := _zona
		for posto in posti_di_ronda:
			var z: String = posto["zona"]
			var voto := _vissuto - float(_stato_in.get(z, -60.0)) + randf() * 12.0
			voto += float((giro.get("pesi", {}) as Dictionary).get(z, 0.0))
			for altro in get_tree().get_nodes_in_group(GRUPPO):
				if altro != self and (altro as Avversario)._zona == z:
					voto -= QUANTO_PESA_UN_ALTRO
			if z != _zona and voto > meglio:
				meglio = voto
				nuova = z
		_zona = nuova
		_arrivato_il = -1.0
	var suoi := posti_di_ronda.filter(func(p: Dictionary) -> bool: return p["zona"] == _zona and p["dove"] != _ronda)
	if not suoi.is_empty():
		_ronda = suoi[randi() % suoi.size()]["dove"]
	_ronda_da = 0.0
	ricomincia_il_cammino()


## La prossima ronda passa di qui, senza fermarsi con altri: lo chiede l'arena, una volta al secondo,
## finché chi gioca è solo. Ci si arriva un po' più in fretta di quanto si corra, che da lì non si vede;
## appena si è vicini o in vista l'arena smette di chiederlo, e si torna al passo di tutti.
const PASSO_DI_CHI_ARRIVA := 1.45
var _arriva := 0.0


func passa_di_qui(dove: Vector3) -> void:
	_ronda = dove
	_ronda_da = 0.0
	_eta_notizia = SCADUTA
	_tregua = maxf(_tregua, 1.2)
	_arriva = 1.2
	ricomincia_il_cammino()


# ------------------------------------------------------------------ a squadre

## Il posto a cui lo manda la sua squadra.
func vai_in(dove: Vector3) -> void:
	_mandato = dove


## Un compagno è sotto tiro qui vicino: per `per` secondi si va da chi gli spara.
func accorri(da_chi: Node3D, per := 5.0) -> void:
	_aiuta = da_chi
	_aiuta_per = per
	_tregua = 0.0
	punta_a(da_chi)
	_notizia = da_chi.global_position
	_eta_notizia = 0.0


## Chi sta andando ad aiutare, o nessuno.
func aiuta() -> Node3D:
	return _aiuta if _aiuta_per > 0.0 and is_instance_valid(_aiuta) else null


## La vita è poca: si va lì, sparando a chi si vede, e ci si resta finché non è tornata.
func riparati(dove: Vector3, da_dove: Vector3, per := 9.0) -> void:
	_riparo = dove
	_riparo_per = per
	_minaccia = da_dove
	_posta = Vector3.INF
	_aiuta_per = 0.0
	ricomincia_il_cammino()


func al_riparo() -> bool:
	return _riparo != Vector3.INF


## **Chi si apposta** (tappa 26, pezzo 5): arrivato, tiene il posto per `per` secondi. Sta fermo, guarda il campo e tira a chi vede; esce solo da chi gli arriva sotto. Da lontano
## tira più largo (`LARGO_DA`): non è un cecchino.
const SULLA_POSTA := 1.6
const GLI_ARRIVA_SOTTO := 9.0
const ANCORA_UN_PO := 6.0
const LARGO_DA := Vector2(14.0, 34.0)
const LARGO_QUANTO := 2.2


func apposta(dove: Vector3, verso: Vector3, per: float) -> void:
	_posta = dove
	_posta_verso = verso
	_posta_per = per
	_eta_notizia = SCADUTA


func appostato() -> bool:
	return _posta != Vector3.INF


func lascia_la_posta() -> void:
	_posta = Vector3.INF
	ricomincia_il_cammino()


## Appena rientrato: gli ordini di prima non valgono più.
func dimentica_gli_ordini() -> void:
	_riparo = Vector3.INF
	_riparo_per = 0.0
	_aiuta_per = 0.0
	_mandato = Vector3.INF
	_posta = Vector3.INF
	_ronda = Vector3.ZERO
	_eta_notizia = -1.0
	_passa_oltre = false


## Sta combattendo: ha davanti qualcuno a cui va addosso, o a cui tira dalla sua posta.
func combatte() -> bool:
	return bersaglio != null and is_instance_valid(bersaglio) and (_gli_va_addosso() or (_vede and appostato()))


func _direzione_tattica(delta: float) -> Vector3:
	var verso_lui := _meta() - global_position
	verso_lui.y = 0.0
	var distanza := verso_lui.length()
	if (al_riparo() and distanza < 1.4) or (appostato() and distanza < 0.5 and not _gli_va_addosso()):
		_stava_camminando = false
		return Vector3.ZERO
	if distanza < 0.01:
		return Vector3.ZERO
	verso_lui = verso_lui.normalized()
	var lato := verso_lui.cross(Vector3.UP).normalized()

	_cambio_strafe -= delta
	if _cambio_strafe <= 0.0:
		_cambio_strafe = randf_range(1.1, 2.3)
		_strafe = -_strafe
		if is_on_floor() and randf() < float(TARATURE[_livello]["salto"]):
			velocity.y = Giocatore.SPINTA_SALTO

	var lo_vede := _gli_va_addosso()

	# Lontano o coperto: si **cammina**, e la strada la dà la rete di cammino. In
	# una scena che non ne ha — il poligono, l'angolo — la strada è vuota e vale
	# tutto quello che c'era prima.
	var strada := _direzione_del_cammino(distanza, lo_vede)
	if strada != Vector3.ZERO:
		return strada

	if _esce > 0.0:
		_esce -= delta
		if _spazio_libero(verso_lui) > 1.2:
			return verso_lui
	var direzione := lato * _strafe
	if distanza > _fin_dove():
		direzione += verso_lui * 1.2
	elif distanza < (SOTTO.x if da_vicino else DISTANZA_MINIMA):
		direzione -= verso_lui * 1.2
	if not lo_vede:
		# Coperto: si sposta di lato per riaprirsi la linea, invece di restare lì
		# a sparare contro un pilastro.
		direzione += lato * _strafe * 0.8

	# Anti-incastro: se davanti c'è un muro si gira dall'altra parte. In una
	# stanza sola vale più di un percorso calcolato.
	if direzione.length_squared() > 0.001:
		direzione = direzione.normalized()
		if _spazio_libero(direzione) < 1.2:
			return _fuori_dall_angolo(verso_lui, lato)
	return direzione


## Si cambia lato solo se è quello a essere chiuso, e se c'è poco posto da tutte e due le parti se ne esce andando avanti per `ESCE_PER` secondi. Girando a ogni
## fotogramma in un angolo si restava piantati anche venti secondi (`prova_squadre`, `prova_com`, 31/12/2026). Fino al 2/01/2027 valeva solo A SQUADRE.
const POCO_POSTO := 2.0
const ESCE_PER := 0.5
var _esce := 0.0


func _fuori_dall_angolo(verso_lui: Vector3, lato: Vector3) -> Vector3:
	var di_qua := _spazio_libero(lato * _strafe)
	if di_qua < POCO_POSTO and _spazio_libero(lato * -_strafe) < POCO_POSTO:
		_esce = ESCE_PER
		return verso_lui
	if di_qua < 1.2:
		_strafe = -_strafe
		_cambio_strafe = randf_range(0.6, 1.2)
	return lato * _strafe


# ------------------------------------------------------------------ il cammino

## La strada verso il bersaglio, ricalcolata due volte al secondo.
##
## Serve dall'arena intera in poi. In una stanza sola non serviva — girargli
## intorno bastava, ed era scritto nel codice — ma con rampe, scala e ballatoio un
## avversario senza percorso si incastra nel primo angolo, e un avversario
## incastrato rende impossibile giudicare se perdere contro di lui sembra giusto.
##
## La rete è **cotta in anticipo** (`tools/cuoci_percorsi.gd`) perché la pagina web
## gira senza thread: qui si fa solo la domanda. Dove la rete non c'è la risposta è
## vuota, e allora comanda la tattica di sempre.
func _aggiorna_il_percorso(delta: float) -> void:
	_prossimo_percorso -= delta
	_eta_strada += delta
	_preciso = maxf(_preciso - delta, 0.0)
	if _prossimo_percorso > 0.0:
		return
	_prossimo_percorso = RICALCOLO_PERCORSO
	_eta_strada = 0.0
	if not in_gara() and (bersaglio == null or not is_instance_valid(bersaglio)):
		_percorso = PackedVector3Array()
		return
	var mappa := get_world_3d().navigation_map
	if NavigationServer3D.map_get_regions(mappa).is_empty():
		_percorso = PackedVector3Array()
		return
	_percorso = NavigationServer3D.map_get_path(mappa, global_position, _meta(), true)
	_passo = 0


## Cambia bersaglio, che in una partita a sei succede di continuo.
##
## Non basta assegnare il campo: chi guarda si porta dietro **la posizione vista
## la volta prima**, e passando da un bersaglio all'altro quello scarto diventa
## una velocità di quaranta metri al secondo — l'anticipo sparerebbe fuori
## dall'arena per un fotogramma. Si riparte dall'occhiata come se lo vedesse
## adesso, e si butta la strada, che portava dall'altro.
func punta_a(nuovo_bersaglio: Node3D) -> void:
	if nuovo_bersaglio == bersaglio:
		return
	bersaglio = nuovo_bersaglio
	_prima_occhiata = true
	_velocita_vista = Vector3.ZERO
	# Bersaglio nuovo, notizie da rifare: di dove sia non si sa ancora niente, e
	# lo si scopre al primo fotogramma in cui lo si vede.
	_eta_notizia = -1.0
	_vedeva = false
	# In una mappa a posti la ronda è un viaggio, e cambiare preda non lo interrompe: dove passano in
	# tanti la preda cambia ogni secondo, e con lei la meta — ci si restava a girare in tondo.
	if not a_posti:
		_ronda = Vector3.ZERO
	if nuovo_bersaglio != null:
		_posizione_vista = nuovo_bersaglio.global_position
	ricomincia_il_cammino()


## Butta la strada che stava seguendo. Serve a chi lo sposta di colpo — la
## ricomparsa dopo un colpo incassato — perché senza continuerebbe mezzo secondo a
## camminare verso un punto che ormai sta dall'altra parte dell'arena.
func ricomincia_il_cammino() -> void:
	_percorso = PackedVector3Array()
	_passo = 0
	_prossimo_percorso = 0.0


## Fra una sponda e il fianco dello scalone c'è una sacca stretta, che la rete di cammino non copre: da lì la strada comincia dal
## punto più vicino, che sta dall'altra parte della sponda, e ci si restava a spingere anche venti secondi. Allora si cerca
## intorno un punto della rete a cui si arriva davvero, col corpo: dritto, o girando una volta.
var _uscita := PackedVector3Array()


func _una_via_d_uscita() -> PackedVector3Array:
	var corpo := SphereShape3D.new()
	corpo.radius = RAGGIO_CORPO * 0.8
	var prova := PhysicsShapeQueryParameters3D.new()
	prova.shape = corpo
	prova.collision_mask = Strati.SOLIDO
	prova.exclude = [get_rid()]
	var dritto := _punto_della_rete_da(global_position, prova)
	if dritto != Vector3.INF:
		return [dritto]
	for lontano: float in [1.2, 2.0, 3.0]:
		for k in 8:
			var svolta := global_position + Vector3(lontano, 0, 0).rotated(Vector3.UP, TAU * k / 8.0)
			if _ci_passo(global_position, svolta, prova):
				var poi := _punto_della_rete_da(svolta, prova)
				if poi != Vector3.INF:
					return [svolta, poi]
	return []


func _punto_della_rete_da(da: Vector3, prova: PhysicsShapeQueryParameters3D) -> Vector3:
	var mappa := get_world_3d().navigation_map
	for lontano: float in [1.2, 2.2]:
		for k in 8:
			var dove := da + Vector3(lontano, 0, 0).rotated(Vector3.UP, TAU * k / 8.0)
			var punto := NavigationServer3D.map_get_closest_point(mappa, dove)
			if Vector2(punto.x - dove.x, punto.z - dove.z).length() < 0.25 and absf(punto.y - da.y) < 0.9 and _ci_passo(da, punto, prova):
				return punto
	return Vector3.INF


func _ci_passo(da: Vector3, a: Vector3, prova: PhysicsShapeQueryParameters3D) -> bool:
	prova.transform.origin = da + Vector3(0, 0.9, 0)
	prova.motion = Vector3(a.x - da.x, 0, a.z - da.z)
	return get_world_3d().direct_space_state.cast_motion(prova)[0] >= 1.0


## Sta seguendo una strada in questo momento. Serve al collaudo, che deve poter
## distinguere «cammina» da «gli gira intorno» senza aprire il codice.
func in_cammino() -> bool:
	return not _percorso.is_empty()


## Quando la spinta non produce moto, il passo si dà per preso e si salta: contro
## uno spigolo un corpo resta lì finché qualcosa non lo smuove, e il salto è quello
## che farebbe chiunque. La strada non si richiede subito — sarebbe la stessa, con
## lo stesso spigolo davanti — ma dopo un secondo.
func _controlla_se_sono_incastrato(delta: float) -> void:
	if not _stava_camminando:
		_fermo_da = 0.0
		return
	if Vector3(velocity.x, 0.0, velocity.z).length() > 1.0:
		_fermo_da = 0.0
		return
	_fermo_da += delta
	if _fermo_da < PAZIENZA_INCASTRO:
		return
	_fermo_da = 0.0
	if a_posti and _preciso <= 0.0:
		# Contro lo spigolo di un riparo più alto di un salto, saltare non serve: si rifà la strada da qui e
		# si passa proprio sui suoi punti, senza tagliare l'angolo. Se non basta, il salto di sempre.
		_preciso = 2.0 if giro.is_empty() else 3.0
		_uscita = PackedVector3Array() if giro.is_empty() else _una_via_d_uscita()
		ricomincia_il_cammino()
		return
	_passo += 1
	# In una mappa a posti la strada si rimanda una volta sola: chi scivola giù dalla mesa ha ancora
	# quella di lassù, e a rimandarla ogni mezzo secondo non la rifaceva più.
	if not a_posti or _eta_strada < 1.0:
		_prossimo_percorso = maxf(_prossimo_percorso, 1.0)
	if is_on_floor():
		velocity.y = Giocatore.SPINTA_SALTO


## Sta correndo una gara: ha una bandiera da raggiungere.
func in_gara() -> bool:
	return traguardo != Vector3.INF


## **La corsa** (tappa 11, blocco D1): la strada della rete fino alla meta, sempre. Niente
## distanza di tiro né passi di lato: in gara chi si ferma a duellare perde. Dove la rete
## non c'è si va dritti.
func _direzione_di_corsa() -> Vector3:
	_stava_camminando = false
	var passo := _prossimo_passo()
	if _percorso.is_empty() or passo.length_squared() < 0.04:
		passo = _meta() - global_position
		passo.y = 0.0
	if passo.length_squared() < 0.04:
		return Vector3.ZERO
	_stava_camminando = true
	return passo.normalized()


func _direzione_del_cammino(distanza: float, lo_vede: bool) -> Vector3:
	_stava_camminando = false
	if _percorso.is_empty():
		return Vector3.ZERO
	# A tiro e in vista comanda la tattica: avvicinarsi ancora seguendo la strada
	# vorrebbe dire camminargli addosso in linea retta, che è il modo più semplice
	# di farsi anticipare.
	if distanza <= _fin_dove() and lo_vede:
		return Vector3.ZERO
	if not _uscita.is_empty():
		var fuori := Vector3(_uscita[0].x - global_position.x, 0.0, _uscita[0].z - global_position.z)
		if fuori.length() > 0.35 and _preciso > 0.0:
			_stava_camminando = true
			return fuori.normalized()
		_uscita.remove_at(0)
		if _uscita.is_empty() or _preciso <= 0.0:
			_uscita.clear()
			ricomincia_il_cammino()
		return Vector3.ZERO
	var passo := _prossimo_passo()
	if passo.length_squared() < 0.04:
		return Vector3.ZERO
	_stava_camminando = true
	return passo.normalized()


## Il primo passo che vale ancora la pena inseguire. Quelli che si ha già addosso
## si buttano, o si resta a girare attorno a un punto raggiunto.
func _prossimo_passo() -> Vector3:
	while _passo < _percorso.size():
		var scarto := _percorso[_passo] - global_position
		scarto.y = 0.0
		if scarto.length() > (PASSO_PRESO if not a_posti else (PASSO_PRESO_STRETTO if _preciso <= 0.0 else 0.25)) or _passo == _percorso.size() - 1:
			return scarto
		_passo += 1
	return Vector3.ZERO


## Se lo vede e gli va addosso: nella mappa di oggi, e nel poligono, è la stessa cosa.
func _gli_va_addosso() -> bool:
	return _vede and not al_riparo() and not (_passa_oltre and bersaglio.global_position.distance_to(global_position) > LI_ACCANTO) and (not a_posti or not caccia or (_tregua <= 0.0
			and bersaglio.global_position.distance_to(global_position) <= (GLI_ARRIVA_SOTTO if appostato() else float(giro.get("addosso", ADDOSSO)))))


## Chi corre combatte da vicino: fra tanti e tanti metri.
const SOTTO := Vector2(4.0, 8.0)


func _fin_dove() -> float:
	return SOTTO.y if da_vicino else DISTANZA_MASSIMA


## Se lo vede: la risposta di questo fotogramma, calcolata una volta sola.
func _lo_vede() -> bool:
	return _vede


## Se adesso tira al bersaglio bonus: ce n'è uno acceso, e nessun concorrente davanti.
func _al_bonus() -> bool:
	return bonus != null and is_instance_valid(bonus) and bonus.acceso() and not _vede


func _guarda_se_lo_vede() -> bool:
	if bersaglio == null or not is_instance_valid(bersaglio):
		return false
	# A SQUADRE si guarda dov'è, non dov'era sparito (2/01/2027): `_centro_del_bersaglio` è dove l'ha visto l'ultima volta, e chi sbucava da un'altra parte, anche a otto metri e allo
	# scoperto, non lo si vedeva finché non si cambiava bersaglio. Dietro un muro il raggio si ferma lo stesso. Nello SCONTRO è ancora com'era.
	var la := _centro_del_bersaglio() if squadra < 0 else bersaglio.global_position + Vector3(0, ALTEZZA_PETTO, 0)
	var domanda := PhysicsRayQueryParameters3D.create(_bocca(), la, Strati.TIRO, _non_prende())
	var esito := get_world_3d().direct_space_state.intersect_ray(domanda)
	if esito.is_empty():
		return false
	return esito["collider"] == bersaglio


## Il colpo. Anticipa sempre — a ogni livello, dal primo minuto di gioco: un
## avversario che non anticipa insegna al giocatore che l'anticipo non serve.
func _mira_e_spara() -> void:
	if _ricarica > 0.0:
		return
	if not _al_bonus():
		if bersaglio == null or not is_instance_valid(bersaglio) or not _lo_vede():
			return
	_ricarica = _aspetta_il_turno()
	if _ricarica > 0.0:
		return
	_ricarica = _fra_quanto()

	var partenza := _bocca()
	var verso := punto_di_mira() - partenza
	if verso.length_squared() < 0.01:
		return
	var dardo := Proiettile.lancia(get_parent(), partenza, _sbaglia(verso.normalized()),
			_non_prende(), self)
	dardo.colpito.connect(_su_colpo)
	Suoni.sparo(partenza, false)
	if _corpo != null:
		_corpo.spara()
	si_e_sparato(get_tree(), partenza, self)


## Chi i suoi dardi attraversano: lui, e i compagni.
func _non_prende() -> Array[RID]:
	if amici.is_empty():
		return [get_rid()]
	return amici


## **Ti vede, e ci mette un attimo** (tappa 26): il primo dardo di uno scontro con te arriva dopo i suoi riflessi, non nel fotogramma in cui spunti da un angolo.
## Perso di vista per meno di `DI_VISTA` secondi (una colonna in mezzo) è ancora lo stesso scontro.
const DI_VISTA := 1.0
## A SQUADRE anche fra loro ci si accorge con calma, e più si sbaglia più si aspetta (`mano`): da vicino la mira larga da sola non cambia niente, si prende lo stesso.
const RIFLESSI_FRA_SQUADRE := 0.4


func _si_accorge(delta: float) -> void:
	if bersaglio != _guardato:
		_guardato = bersaglio
		_perso_da = DI_VISTA
	if not _vede:
		_perso_da += delta
		return
	if _perso_da >= DI_VISTA and _vita >= 0.0:
		_in_canna = 0
		if bersaglio is Giocatore:
			_ricarica = maxf(_ricarica, float(TARATURE[_livello]["riflessi_con_te"]))
		elif squadra >= 0:
			_ricarica = maxf(_ricarica, RIFLESSI_FRA_SQUADRE * mano)
	_perso_da = 0.0


## **A chi gioca si tira una raffica alla volta** (`Squadre.taratura`: `respiro`): quando arriva l'ultimo dardo di quella in corso, in secondi di fisica.
static var _finisce_su_di_te := -100.0


## Quanto manca al suo turno: niente, se ha già cominciato, o se tira a un altro.
func _aspetta_il_turno() -> float:
	if squadra < 0 or _in_canna > 0 or not bersaglio is Giocatore or _al_bonus():
		return 0.0
	return maxf(_finisce_su_di_te + float(Squadre.taratura["respiro"]) - _gli_arriva(), 0.0)


## Quando arriva a chi gioca un dardo tirato adesso.
func _gli_arriva() -> float:
	return float(Engine.get_physics_frames()) / Engine.physics_ticks_per_second + _bocca().distance_to(_centro_del_bersaglio()) / Proiettile.velocita


## **Raffiche corte e pause umane** (tappa 26): nello SCONTRO due o tre dardi di fila e poi si fiata, un po' più o un po' meno ogni volta. In GARA e
## nella PALLA un dardo alla volta, come prima. La vita si conta solo nello SCONTRO: è da lì che si sa di essere in un duello.
func _fra_quanto() -> float:
	var modi := _modi()
	if _vita < 0.0:
		return CADENZA * float(modi["ricarica"])
	if _in_canna <= 0:
		_in_canna = randi_range(modi["raffica"][0], modi["raffica"][1])
		if squadra >= 0 and bersaglio is Giocatore:
			_in_canna = mini(_in_canna, int(Squadre.taratura["raffica"]))
	_in_canna -= 1
	if squadra >= 0 and bersaglio is Giocatore:
		_finisce_su_di_te = _gli_arriva() + _in_canna * float(modi["fra_dardi"])
	var calma := mano if squadra >= 0 and not bersaglio is Giocatore else 1.0
	return float(modi["fra_dardi"]) if _in_canna > 0 else randf_range(modi["pausa"][0], modi["pausa"][1]) * calma


## Coi numeri di che livello spara. **Il rivale** (tappa 26): quando chi gioca scappa in classifica, il secondo si mette a caccia degli altri. Tira a loro
## come uno del livello duro, sa dove sono come col RADAR, arriva più da lontano sui bottini e finito uno scontro non fa pausa. Con chi gioca resta quello di
## sempre: serve a chi vince, per avere qualcuno che gli stia dietro.
func _modi() -> Dictionary:
	return TARATURE[TARATURE.size() - 1 if _a_caccia() else _livello]


func _a_caccia() -> bool:
	return rivale and _vita >= 0.0 and bersaglio != null and not bersaglio is Giocatore


## L'errore di mira: un cono attorno alla direzione giusta, largo quanto dice la
## taratura. È **questo** che separa facile da duro, insieme alla reazione.
func _sbaglia(verso: Vector3) -> Vector3:
	var modi := _modi()
	var apertura := deg_to_rad(float(modi["errore_gradi"]))
	if _vita >= 0.0:
		apertura = deg_to_rad(float(modi["errore_duello"]) * (float(modi["errore_con_te"]) * (float(Squadre.taratura["su_di_te"]) if squadra >= 0 else 1.0)
				if bersaglio is Giocatore and not _al_bonus() else mano))
		if appostato() and bersaglio != null:
			apertura *= remap(clampf(global_position.distance_to(bersaglio.global_position), LARGO_DA.x, LARGO_DA.y), LARGO_DA.x, LARGO_DA.y, 1.0, LARGO_QUANTO)
	if apertura <= 0.0:
		return verso
	var asse := verso.cross(Vector3.UP)
	if asse.length_squared() < 0.001:
		asse = Vector3.RIGHT
	var sbandata := verso.rotated(asse.normalized(), randf_range(-apertura, apertura))
	return sbandata.rotated(verso, randf_range(0.0, TAU)).normalized()


## Chi tiene il punteggio non deve sapere cosa è stato colpito: tutto ciò che si
## può colpire sa incassare, e risponde se il colpo è valso punti. È anche il
## motivo per cui questo file non nomina mai la classe del giocatore.
func _su_colpo(corpo: Object, _punto: Vector3, _normale: Vector3, muri: int) -> void:
	if corpo == null or corpo == self or not corpo.has_method("incassa"):
		return
	var valido: bool = corpo.call("incassa", muri, self)
	if valido and corpo == bersaglio:
		ha_centrato.emit(Balistica.punti_del_colpo(muri), muri)


## Il lampeggio dell'immunità: finché dura la pace il corpo sparisce e ricompare. Il colpo
## appena preso lo dice la stella sul petto (`Corpo.colpito`).
func _lampeggia() -> void:
	if _corpo != null:
		_corpo.lampeggia(_immunita > 0.0 and fmod(_immunita, 0.16) > 0.08)


func _costruisci() -> void:
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = RAGGIO_CORPO
	capsula.height = ALTEZZA_CORPO
	forma.shape = capsula
	forma.position = Vector3(0, ALTEZZA_CORPO * 0.5, 0)
	add_child(forma)

	_aspetto = Node3D.new()
	add_child(_aspetto)
	Aspetto.ombra(self)

	# **Il corpo vero** (tappa 8): fino al 03/10/2026 qui c'erano una capsula, una
	# sfera per casco e una scatola per arma. Per il motore resta una capsula — la
	# forma di sopra — e cambia solo cosa si vede.
	_corpo = Corpo.crea(personaggio)
	_aspetto.add_child(_corpo)

	# **L'alone.** È la risposta alla domanda della tappa 4: due gusci attorno al
	# corpo, filo scuro attaccato e contorno acceso fuori, così il contorno non
	# tocca mai il colore della squadra, **qualunque** colore sia. Serve perché il
	# colore del corpo non può essere riservato — è quello della squadra — e in
	# un'arena satura nessuna tinta va bene dappertutto (DECISIONI.md § B e 15).
	if ALONE_ACCESO:
		for contorno in _corpo.contorni(Color(0.03, 0.03, 0.06), _tinta_dei_segni(), SPESSORE_FILO):
			_contorni.append(contorno as Dictionary)
	_corpo.prepara_a_diradarsi()

	# Il nome sopra la testa: risponde a «chi mi ha preso?» e a «chi sto colpendo?». Ha
	# misura fissa sullo schermo e si legge fino a quaranta metri (tappa 12, D1): quando
	# spariva a quindici col contorno, chi colpivi da lontano era una figurina senza nome.
	# I muri lo coprono come coprono il corpo. E dietro ha la targhetta scura (tappa 14):
	# «BRACE» era bianco sul cielo.
	_targhetta = targhetta(personaggio)
	_aspetto.add_child(_targhetta)
	_targhetta.outline_size = 46
	# Sta sopra la testa a ogni distanza: centrato sul suo punto, da lontano scendeva a
	# coprire la faccia.
	_targhetta.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_targhetta.position = Vector3(0, ALTEZZA_CORPO + 0.62, 0)
	_targhetta.outline_modulate = Color(0.04, 0.06, 0.18, 0.92)
	# L'anello lime a terra (tappa 14).
	_anello = Corpo.anello_a_terra(_tinta_dei_segni(), squadra >= 0 and not con_te)
	_aspetto.add_child(_anello)

	# La canna del gioco: da qui parte il dardo, come sempre. Il lampo alla bocca lo
	# fa il blaster del corpo, che sta nella mano e si muove con lei.
	_canna = Node3D.new()
	_canna.position = Vector3(0.52, ALTEZZA_OCCHI - 0.14, -0.9)
	_aspetto.add_child(_canna)


## Il lime degli avversari, nello SCONTRO l'arancio; a squadre il colore della sua.
func _tinta_dei_segni() -> Color:
	return (Corpo.SEGNI[1] if nello_scontro else Color(ALONI[alone_scelto]["colore"])) if squadra < 0 else Corpo.SEGNI[squadra]


## La targhetta col nome, come la porta ogni avversario. Sta in una funzione sola
## perché la usa anche l'ingresso, che ne scalda lo shader prima della partita
## (tappa 9): una copia scritta a mano altrove smetterebbe presto di essere uguale.
static func targhetta(nome: String) -> Label3D:
	var etichetta := Label3D.new()
	etichetta.text = nome
	etichetta.font = Visiera.carattere(Visiera.S_FORTE, 58)
	etichetta.font_size = 58
	etichetta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etichetta.modulate = Color(1, 1, 1, 0.95)
	etichetta.outline_modulate = Color(0.02, 0.02, 0.06, 0.85)
	etichetta.shaded = false
	etichetta.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	a_misura_fissa(etichetta)
	return etichetta


## Una scritta alla stessa misura sullo schermo a qualunque distanza (tappa 11): alto 26
## centimetri, a quindici metri un nome non si leggeva.
static func a_misura_fissa(etichetta: Label3D) -> void:
	etichetta.fixed_size = true
	etichetta.pixel_size = 0.0007
	etichetta.outline_size = 22


## Il nome tace almeno per `per` secondi. Lo chiedono i comandi quando un'etichetta dei
## punti, o la parola grande, ci finirebbe sopra: due scritte non si coprono mai.
func zittisci_il_nome(per: float) -> void:
	_nome_zitto = maxf(_nome_zitto, per)


## Se il suo corpo c'è da vedere: non col FANTASMA, e non dove il castello non lo disegna (`VistaCorpi`).
func si_mostra() -> bool:
	return not _fantasma and (_corpo == null or _corpo.si_vede())


func nome_acceso() -> bool:
	return _targhetta != null and _targhetta.visible


## Dove sta il nome sullo schermo, nelle coordinate di `unproject_position`, che sono
## quelle dei comandi. Il motore disegna un punto del carattere grande `pixel_size` metri;
## a misura fissa lo scala con la profondità, e allora la misura sullo schermo non dipende
## dalla distanza. Vuoto se il nome non c'è o sta dietro la camera.
func rettangolo_del_nome(camera: Camera3D) -> Rect2:
	if _targhetta == null or _targhetta.font == null or not _targhetta.is_inside_tree():
		return Rect2()
	var punto := _targhetta.global_position
	if camera.is_position_behind(punto):
		return Rect2()
	var vista := camera.get_viewport().get_visible_rect().size
	var lato := vista.x if camera.keep_aspect == Camera3D.KEEP_WIDTH else vista.y
	var per_punto := _targhetta.pixel_size * lato / (2.0 * tan(deg_to_rad(camera.fov) * 0.5))
	if not _targhetta.fixed_size:
		per_punto /= maxf(-(camera.global_transform.affine_inverse() * punto).z, 0.01)
	var testo := _targhetta.font.get_string_size(_targhetta.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			_targhetta.font_size)
	var misura := (testo + Vector2.ONE * float(_targhetta.outline_size)) * per_punto
	var dove := camera.unproject_position(punto) - Vector2(0, _targhetta.offset.y * per_punto)
	# Col nome appoggiato sopra la testa (corpi a cartone) il punto è il bordo di sotto.
	var sopra := misura.y if _targhetta.vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM \
			else misura.y * 0.5
	return Rect2(dove.x - misura.x * 0.5, dove.y - sopra, misura.x, misura.y)


## **La barra della vita** (tappa 26, al posto delle tre tacche della tappa 15): quanto regge ancora, fra la testa e il nome, a
## misura fissa sullo schermo come lui, larga quanto il nome. Resta accesa anche quando il nome tace: è nel momento del colpo che si
## deve leggere. Un disegno per stato, fatti tutti prima (`prepara_le_barre`) e prestati a tutti: in partita si cambia solo quale si
## mostra. Lo stesso tipo di materiale del nome, quindi niente shader nuovo. Misure in punti del disegno: uno sul telefono ne vale poco più di quattro.
const BARRA := Vector2i(142, 17)
const BORDO_BARRA := 4
const TELA_BARRA := Vector2i(152, 28)
## In quanti passi si vede: quattro per ogni colpo, ognuno poco più di un punto sul telefono.
const PASSI_BARRA := Arena.COLPI_PER_USCIRE * 4
const LAMPO_VITA := 0.16
const BARRA_PIENA := Color("99ff3d")
const BARRA_NAVY := Color("0f1b3d")
## Di quanto sale il nome per farle posto.
const POSTO_BARRA := 32.0
static var _disegni_barra := {}


## `quota` ne resta, da 0 a 1; meno di zero la toglie, e il nome torna al suo posto. `colpito`: il pezzo appena perso lampeggia.
func mostra_la_vita(quota: float, colpito := false) -> void:
	var prima := _passo_di(_vita)
	_vita = quota
	if quota < 0.0:
		if _barra != null:
			_barra.visible = false
			_targhetta.offset.y = 0.0
		return
	if con_te:
		# Un compagno porta il suo nome e il suo segno nell'interfaccia (`CompagniVisiera`), che si vedono anche dietro ai muri.
		return
	if _barra == null:
		_barra = barra_della_vita()
		_aspetto.add_child(_barra)
		_targhetta.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		prima = -1
	elif _passo_di(quota) == prima and not colpito:
		return
	_lampo_vita = LAMPO_VITA if colpito else 0.0
	_barra.texture = disegno_della_barra(quota, colpito, squadra >= 0)
	_barra.position = _targhetta.position
	_barra.visible = _targhetta.visible or _barra.visible
	_targhetta.offset.y = POSTO_BARRA


## Il pezzo che la mostra. In una funzione sola perché lo usa anche l'ingresso, che lo
## scalda col nome prima della partita.
static func barra_della_vita() -> Sprite3D:
	var striscia := Sprite3D.new()
	striscia.texture = disegno_della_barra(1.0, false)
	striscia.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	striscia.fixed_size = true
	striscia.pixel_size = 0.0007
	striscia.shaded = false
	striscia.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	striscia.offset = Vector2(0, BARRA.y * 0.5 + BORDO_BARRA)
	return striscia


## In che passo si disegna: un filo di vita si vede sempre, e piena è solo quando è piena.
static func _passo_di(quota: float) -> int:
	if quota <= 0.0:
		return 0 if quota == 0.0 else -1
	return clampi(ceili(quota * PASSI_BARRA - 0.01), 1, PASSI_BARRA)


## Tutti i disegni che serviranno, prima della partita.
static func prepara_le_barre(a_squadre := false) -> void:
	for passo in PASSI_BARRA + 1:
		for colpito: bool in [false, true]:
			disegno_della_barra(float(passo) / PASSI_BARRA, colpito, a_squadre)


## Quella che resta lime su navy; col lampo il pezzo appena perso, quanto un colpo, è bianco.
## A squadre è arancio, come chi la porta.
static func disegno_della_barra(quota: float, colpito: bool, a_squadre := false) -> Texture2D:
	var passo := maxi(_passo_di(quota), 0)
	var chiave := passo * 2 + (1 if colpito else 0) + (1000 if a_squadre else 0)
	if _disegni_barra.has(chiave):
		return _disegni_barra[chiave]
	var tela := Image.create(TELA_BARRA.x, TELA_BARRA.y, false, Image.FORMAT_RGBA8)
	var dentro := Rect2i((TELA_BARRA - BARRA) / 2, BARRA)
	tela.fill_rect(dentro.grow(BORDO_BARRA), BARRA_NAVY)
	var fin_qui := BARRA.x * passo / PASSI_BARRA
	if colpito:
		var era := BARRA.x * mini(passo + PASSI_BARRA / Arena.COLPI_PER_USCIRE, PASSI_BARRA) / PASSI_BARRA
		tela.fill_rect(Rect2i(dentro.position + Vector2i(fin_qui, 0), Vector2i(era - fin_qui, BARRA.y)), Color.WHITE)
	if fin_qui > 0:
		tela.fill_rect(Rect2i(dentro.position, Vector2i(fin_qui, BARRA.y)), Corpo.SEGNI[1] if a_squadre else BARRA_PIENA)
	tela.generate_mipmaps()
	_disegni_barra[chiave] = ImageTexture.create_from_image(tela)
	return _disegni_barra[chiave]


## Il contorno, fotogramma per fotogramma: spessore fermo sullo schermo e
## dissolvenza oltre la portata. Sono le due cose che lo tengono un **segnale**
## invece che una decorazione che cresce e cala da sola.
func _aggiorna_i_contorni() -> void:
	if _contorni.is_empty() and _targhetta == null:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var distanza := camera.global_position.distance_to(
			global_position + Vector3(0, ALTEZZA_CORPO * 0.5, 0))
	var spessore := clampf(distanza * SPESSORE_PER_METRO, 0.02, 0.14)
	var quanto := clampf((PORTATA_ALONE - distanza) / DISSOLVENZA_ALONE, 0.0, 1.0)
	if _festa:
		quanto = 0.0
	var dietro := Corpo.dietro_di(camera, distanza)
	for contorno in _contorni:
		var materiale: StandardMaterial3D = contorno["materiale"]
		materiale.z_clip_scale = dietro
		materiale.grow_amount = spessore * float(contorno["quota"])
		materiale.albedo_color.a = Disegno.velo(Color(materiale.albedo_color, quanto)).a
		# Oltre la portata il guscio **si spegne**, non resta trasparente: un guscio
		# trasparente la scheda video lo disegna lo stesso, e sono due copie del corpo
		# intero per ogni avversario lontano.
		var nodo: Variant = contorno.get("nodo")
		if nodo is Node3D:
			(nodo as Node3D).visible = quanto > 0.0
	# Il contorno del corpo vero sono passate in più dei suoi materiali (`Corpo`).
	if _corpo != null:
		_corpo.accendi_contorni(quanto > 0.0)
		# La sagoma del RADAR di chi gioca: solo finché dura, un raggio a fotogramma.
		if _corpo.radar_acceso():
			var petto := global_position + Vector3(0, ALTEZZA_PETTO, 0)
			var domanda := PhysicsRayQueryParameters3D.create(camera.global_position, petto, Strati.SOLIDO)
			_corpo.aggiorna_la_sagoma(distanza,
					not get_world_3d().direct_space_state.intersect_ray(domanda).is_empty())
	if _targhetta != null:
		# Il nome ha la sua misura fissa sullo schermo e si legge fino a quaranta metri, in
		# tutte le arene (tappa 12, D1): chi ci gioca si vede da lontano. Il contorno no.
		var nome := clampf((PORTATA_NOMI_APERTA - distanza) / DISSOLVENZA_ALONE, 0.0, 1.0)
		var corpo_in_vista := _corpo == null or _corpo.si_vede()
		_targhetta.visible = nome > 0.0 and not _fantasma and not con_te and corpo_in_vista and _nome_zitto <= 0.0 				and not _festa_senza_nome
		if _barra != null:
			_barra.visible = _vita >= 0.0 and nome > 0.0 and not _fantasma and not _festa
			_barra.modulate.a = maxf(nome, 0.51)
		_targhetta.modulate.a = 0.95 * nome
		_targhetta.outline_modulate.a = (0.92 if _anello != null else 0.85) * nome
		if _anello != null:
			_anello.visible = nome > 0.0 and not _fantasma and corpo_in_vista
			# Una misura minima sullo schermo, come il nome: oltre i quindici metri
			# l'anello cresce con la distanza, o a trenta è un filo che non si vede.
			var largo := clampf(distanza / ANELLO_PIENO_FINO_A, 1.0, 2.6)
			# E si alza: da lontano la camera guarda l'anello quasi di taglio, e largo
			# quanto si vuole resta un filo di mezzo punto (visto sullo scatto a trenta
			# metri, 15/11/2026). Fin dove è piatto è il disegno di sempre; oltre diventa
			# un cordolo alto fino a venticinque centimetri, appoggiato a terra.
			var alto := 0.12 * largo * (1.0 + 4.0 * clampf(distanza / ANELLO_PIENO_FINO_A - 1.0, 0.0, 1.0))
			_anello.scale = Vector3(largo, alto, largo)
			_anello.position.y = maxf(0.035, 0.1 * alto)

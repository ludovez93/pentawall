class_name Arena
extends Node3D

## L'arena intera: la tappa 5.
##
## Non è più un angolo. È la palestra completa — 80 × 80 metri, quattro quote,
## traversata in quindici secondi — dentro cui si gioca una partita vera. Era
## 66 × 66 fino al 06/10/2026: dal telefono «arena piccola», ed è tornata alla misura
## di Amateur del 1999 (tappa 11, blocco E, `tools/scala_pianta.py`).
##
## **La pianta non sta in questo file.** Sta in `arene/palestra.json` (`Mappe` tiene
## l'elenco delle mappe e dei loro file), che è la sorgente unica: da lì si disegna la planimetria (`planimetrie/pianta_nostra.py`,
## nello stesso stile delle 39 mappe del 1999) e da lì si costruisce la scena. Un
## disegno che nasce dallo stesso file dell'arena non può raccontarne una diversa,
## ed è per questo che si può ragionare sulla carta prima di costruire — che è
## quello che ha permesso a Fable di bocciare la prima stesura senza che fosse
## costata una riga di codice.
##
## Le quattro quote hanno un nome, e sono il modo in cui ci si orienta senza
## mappa: **catino −2, campo 0, terrazze +3,5, ballatoio +7**.

const SPESSORE_PIANO := 0.6
const SPESSORE_RAMPA := 0.45

## I muri della pianta e le rampe (tappa 10, blocco D): l'arena-giocattolo costruisce i
## suoi moduli sopra le loro scatole, e li ritrova qui. Ogni muro porta il suo posto
## nell'elenco della pianta (`muro`), ogni pavimento quello della sua zona (`zona`).
const GRUPPO_PARETI := &"pareti"
const GRUPPO_RAMPE := &"rampe"

## **Si gioca a tempo, tre minuti** (decisione 19, dal blocco C). Il duello del
## poligono resta a 500 punti; qui no, e per due motivi misurati: a 500 la partita
## finiva in cinquanta secondi, e sapere quanto manca vale più di sapere quanto
## serve — è `MIGLIORIE.md` § 3, che lo diceva dal 25/08/2026.
const DURATA_PARTITA := 180.0

## Il fischio d'inizio: 3 · 2 · 1 · VIA. Prima del via nessuno ha un bersaglio e
## nessun colpo fa punti — la partita comincia per tutti nello stesso istante.
const CONTO_INIZIALE := 3.0

## Gli annunci dell'ultimo pezzo di partita, in secondi che mancano.
const AVVISI_TEMPO := [{"quando": 60.0, "cosa": "ULTIMO MINUTO!"},
	{"quando": 30.0, "cosa": "MANCANO 30 SECONDI"}]

## Quanto si aspetta fra due annunci di posizione: senza, in mischia sarebbe una
## mitragliata di «NON SEI PIÙ PRIMO».
const ATTESA_ANNUNCIO := 3.0

## **Come si è entrati.** Dal pulsante GIOCA dell'ingresso si arriva con questa
## accesa: partita che parte da sola, interfaccia di gioco, niente pulsanti di
## prova. Dal banco di prova («ARENA LIBERA») si arriva con questa spenta, e
## l'arena è quella di sempre.
static var modo_partita := false

## **Quale mappa si apre** (`Mappe`, tappa 17). La mette l'ingresso prima di preparare
## l'arena, o un attrezzo; chi non dice niente apre quella di serie, qualunque cosa abbia
## scelto il telefono.
static var mappa := Mappe.DI_SERIE

## **L'arena che si prepara dietro l'ingresso** (tappa 9, 03/10/2026). Accesa da
## chi la costruisce in una vetrina invisibile: si fa solo il mondo — muri, pubblico,
## luci, il giocatore — un passo per fotogramma, e poi si aspetta. Interfaccia,
## suoni, sonda e partita arrivano con `entra_in_campo`, quando l'ingresso la porta
## sullo schermo. Spenta (i collaudi, il banco di prova) l'arena nasce tutta subito.
static var in_preparazione := false

## **Il banco della scheda video** (`BancoScheda`, 04/10/2026): acceso dall'ingresso
## quando l'indirizzo dice `?scheda`. La partita parte come sempre, poi il banco ferma
## tutti e misura; la risoluzione resta quella di partenza, perché ogni voce si
## confronta con la stessa.
static var banco_scheda := false
## Le voci del banco, se l'indirizzo le sceglie (`?scheda=base,pieno`); vuoto, tutte.
static var voci_banco: Array = []

## **La vita, nello SCONTRO** (tappa 26, 30/12/2026; Ludovico, dopo la sua partita del 29: «la vita dei personaggi troppo corta», una ogni trenta secondi).
## Si esce al quinto colpo, e ogni dardo conta: dopo un colpo non c'è pace, una raffica si prende tutta. Chi sta `SENZA_COLPI` secondi senza prenderne la riprende
## da solo, tutta in `TORNA_IN` secondi, finché qualcuno non lo colpisce di nuovo. È uguale per tutti. Chi esce lascia la pillola (`Pillole`).
## In GARA e nella PALLA basta un colpo, come prima.
const COLPI_PER_USCIRE := 5
const SENZA_COLPI := 5.0
const TORNA_IN := 2.0
## Quanto vale un colpo dritto nello SCONTRO (di sponda il doppio), e quanto far uscire qualcuno: con la raffica se ne segnano molti di più, e una partita
## deve finire coi numeri di prima. Eliminare vale quanto cinque colpi, così conviene finire chi si è cominciato. GARA e PALLA hanno i loro 25 e 50.
const PUNTI_COLPO := 10
const PUNTI_ELIMINAZIONE := 50

## **Chi gioca, quando esce, resta fuori un secondo** (tappa 20, C1, 26/12/2026). Fino a qui passava
## da una stanza all'altra fra un fotogramma e il seguente, e chi non sapeva le regole credeva che il
## gioco fosse rotto (`critica/CRITICA.md`). In quel secondo lo schermo dice chi l'ha preso; nessuno lo
## può colpire né inseguire, e non raccoglie niente. Poi rientra, con la protezione di sempre.
const STACCO := 1.0

## Il mondo è pronto e l'arena aspetta di entrare in campo.
signal preparata

## **La GARA** (tappa 11, blocco D1, approvata il 13/10/2026): sette bandiere in ordine,
## un giro solo, e chi viene colpito riparte dall'ultima che ha toccato. Vince il primo
## alla settima, e la partita finisce lì. Il 1999 non aveva un limite di tempo; questo è
## di sicurezza, e allo scadere vale la classifica delle bandiere. Misurato con G0
## (`tools/misura_gara.gd`, 23/10/2026): dieci gare fra soli avversari al livello facile,
## tutte chiuse, fra 42 e 53 secondi (mediana 48); tre a velocità vera, 44-50. Due minuti
## sono più del doppio della più lunga.
const DURATA_GARA := 120.0
## **Quando arriva il primo, gli altri hanno venti secondi** (chiesto da Ludovico il 26/12/2026,
## `DECISIONI.md` § 37): prima la gara si chiudeva lì, con tutti gli altri a sei bandiere su sette. Chi
## arriva si mette in ordine d'arrivo; allo scadere gli altri vanno in ordine di bandiere, e a pari
## bandiere davanti chi è più vicino, in linea d'aria, alla sua prossima.
const ULTIMI := Esito.ULTIMI
## Quanto resta al centro il cartello che lo dice.
const AVVISO_DEGLI_ULTIMI := 3.0
## **La fine ha il suo momento** (tappa 20, passo D): il campo fermo, la parola grande che dice che cosa l'ha chiusa e chi ha
## vinto, poi la classifica. Prima era un taglio secco, una volta con la palla in mano. Vale dovunque non ci sia la festa del
## podio, che il suo momento ce l'ha già: lo SCONTRO nelle mappe senza tribune compreso.
const MOMENTO := 2.0
## In gara restano TURBO, FULMINE, FANTASMA e RADAR; PUNTI DOPPI e LADRO parlano di punti,
## e qui non ce ne sono. Per lo stesso motivo i bersagli bonus si fanno da parte.
const FUORI_GARA := ["doppio", "ladro"]
## Il tuo posto nella griglia di partenza: la fila davanti, in mezzo (*mio*: la prima gara
## si deve poter vincere, come la prima partita).
const POSTO_TUO := 1
## Ogni quanto si ripete l'avviso di una bandiera toccata fuori ordine.
const ATTESA_FUORI_ORDINE := 2.5
## **La PALLA** (tappa 11, blocco D2, approvata il 13/10/2026 col pulsante LANCIA): sei palle
## colorate e la dorata da lanciare in porta (`Palle`, `Palla`). Ogni gol vale la sua palla;
## vince chi ha più punti, e la partita finisce quando chi ha segnato tutte e sei le colorate
## segna anche la dorata (1999). Il 1999 non aveva limite di tempo; questo è di sicurezza, e
## allo scadere vince chi ha più punti. Misurato con P0 (`tools/misura_palla.gd`, 23/10/2026):
## sei partite fra soli avversari al livello facile, tutte chiuse dalla dorata fra 78 e 163
## secondi (mediana 135), 22-49 gol a partita; le palle fanno tre quarti dei punti, i colpi un
## quarto. Cinque minuti sono quasi il doppio della più lunga.
const DURATA_PALLA := 300.0
## I nomi delle palle negli annunci, nell'ordine di `Palla.COLORI`.
const NOMI_PALLE := ["BLU", "VERDE", "GIALLA", "ARANCIONE", "ROSSA", "VIOLA", "DORATA"]
## Quanto pesa, per un avversario nella PALLA, chi porta palle: la sua distanza conta a sei
## decimi. Preferisce fermare chi sta per segnare (`PLAN.md`).
const PREFERENZA_PORTATORI := 0.6
## Dove va a tirare un avversario che porta una palla, in metri davanti alla bocca, e da
## quanto lontano tira se la vede.
const DAVANTI_ALLA_PORTA := 8.0
const TIRO_IN_PORTA := 14.0
## Fin dove un avversario va a prendere una palla che ha già segnato (vale comunque i suoi
## punti); quelle che gli mancano le va a prendere ovunque.
const PALLA_COMUNQUE := 25.0

## *Nostro*: al via della gara nessuno si può colpire per tanto. In griglia si sta a due metri
## l'uno dall'altro, e senza questo al VIA ci si sparava addosso a bruciapelo: chi veniva
## preso ripartiva dalla griglia, cioè di nuovo lì in mezzo (scatto del 23/10/2026).
const PARTENZA_PROTETTA := 3.0

## **I cinque avversari.** Il numero non è nostro: la partita di carriera del 1999
## girava con cinque bot più il giocatore (`RICERCA-ORIGINALE.md` § 2), ed è anche
## il motivo per cui questa pianta ha sei partenze. Uno per partenza, nessuno
## avanza.
##
## I nomi servono alla classifica: cinque avversari senza nome sono cinque
## capsule, e in classifica sarebbero cinque righe uguali.
const NOMI := ["BRACE", "QUARZO", "LAMPO", "NEBBIA", "TORO"]
## I quattro in più di chi gioca in dieci (tappa 24, provvisori): quanti ne entrano lo dice la mappa (`in_campo` in `Mappe`).
const NOMI_IN_PIU := ["CORVO", "GELO", "DUNA", "MOSTO"]
## E i due di quando si è in dodici (`Mappe.a_squadre`, `Mappe.in_dodici`), col corpo di un altro della loro squadra (`Corpo.PRESTATI`).
const NOMI_DEI_DODICI := ["ONDA", "RAME"]

## Quante righe di classifica si vedono mentre si gioca, oltre alla tua.
const PODIO := 3

## Ogni quanto un avversario si guarda intorno e sceglie di nuovo chi attaccare.
## Non tutti insieme: **uno per volta, a turno**, così i raggi di vista sono
## cinque ogni sei decimi di secondo invece di venticinque tutti nello stesso
## fotogramma. È il primo dei quattro rimedi del piano, e costa così poco che si
## spende subito.
const RISCELTA := 0.6

## Quanti dei più vicini si controllano davvero con un raggio. Guardarli tutti
## costerebbe cinque volte tanto per cambiare idea quasi mai: chi è il quarto più
## vicino, in un'arena da ottanta metri, è lontano comunque.
const CANDIDATI_VISTA := 3

## Quanto tiene il bersaglio che si ha già. Senza questo margine un avversario
## cambierebbe preda a ogni riscelta — due nemici quasi alla stessa distanza se lo
## rimpallerebbero — e da fuori si vedrebbe uno che gira su se stesso.
const AFFEZIONE := 1.4

## **Dove si rinasce** (tappa 11, blocco A). Dal telefono, il 05/10/2026: *«quando
## muori non devi rinascere vicino ad altri avversari, ti uccidono subito»*. Si
## sceglieva fra le sei partenze guardando solo chi aveva sparato; adesso vale la
## regola del 1999 (`RICERCA-ORIGINALE.md` § 2): pesano i posti vicini o in vista di
## **qualunque** concorrente in campo. I posti sono le partenze più i punti presi
## dai pavimenti della pianta (`_prepara_le_rinascite`): in tutto `RINASCITE`, cercati
## ogni `PASSO_RINASCITE` metri.
const RINASCITE := 24
const PASSO_RINASCITE := 4.0
## Un punto di rinascita sta ad almeno tanto da ogni muro alla sua altezza, e almeno
## tanto dentro il suo pavimento e lontano dalle rampe: mai a filo di un cassone o
## sull'orlo di una terrazza.
const MARGINE_MURI := 1.2
const MARGINE_BORDO := 1.0

## Oltre questa distanza dal concorrente più vicino un posto vale l'altro: senza un
## tetto si rinascerebbe sempre nello stesso angolo, il più lontano di tutti.
## Questa e lo scarto qui sotto crescono con l'arena: erano 25 e 15 a 66 metri.
const LONTANO_ABBASTANZA := 30.0

## E la rinascita deve **spostare**: almeno tanti metri da dove si è stati presi.
## Con le sole sei partenze, lontane fra loro, bastava escludere quella in cui si
## stava (collaudo dell'arena, 27/08/2026); fra ventiquattro posti un punto a due
## passi vincerebbe, e chi viene centrato ricompare da un'altra parte dell'arena.
const SCARTO_MINIMO := 18.0

## Quanto pesa ogni concorrente che vede il posto: più del tetto della distanza, così
## un posto in vista perde sempre contro uno coperto, per vicino che sia.
const PENALITA_IN_VISTA := 100.0

## *Nostro*: per tanti secondi chi è appena rinato non si può colpire, e lampeggia
## come dopo un colpo (`Giocatore.proteggi`, `Avversario.proteggi`).
const PROTEZIONE := 2.0
## Chi gioca, di più (Ludovico, 29/12/2026: «dovrei avere due o tre secondi di invulnerabilità»): a ogni ricomparsa e anche al VIA. In GARA il VIA ha già
## la sua, più lunga (`PARTENZA_PROTETTA`). I dardi gli rimbalzano addosso.
const PROTEZIONE_TUA := 2.5

## **Dove rientra chi gioca** (stesso giorno: «quando muoio non devo ricomparire vicino ad altri»). Conta la strada a piedi, non la linea d'aria: un posto a
## venti metri dietro a un muro può essere a due secondi, o a dieci. Si cerca un posto che nessuno vede e a più di tanti secondi di corsa dal più vicino; se
## non ce n'è, il più lontano fra quelli che nessuno vede. I conti si fanno un po' per fotogramma sotto a «FUORI!».
const LONTANO_A_PIEDI := 5.0
## Oltre questi secondi non serve sapere di quanto: i posti così lontani si equivalgono, e si estraggono a sorte.
const SECONDI_GUARDATI := 8.0
## Quanti posti si misurano a ogni fotogramma: trentadue in mezzo secondo, poi si ricomincia, perché intanto gli altri corrono.
const POSTI_A_FOTOGRAMMA := 1
var _a_piedi := PackedFloat32Array()        ## di ogni posto, i secondi di corsa dal più vicino; meno uno, non ancora misurato
var _prossimo_posto := 0

## La tavolozza della palestra, la stessa dell'angolo della tappa 3: nessuna di
## queste tinte è il bianco-arancio del dardo, e nessuna è il ciano delle sponde.
const TINTE := {
	"moquette": Color(0.24, 0.13, 0.36),
	"ocra": Color(0.66, 0.47, 0.15),
	"mattone": Color(0.58, 0.19, 0.20),
	"tribuna": Color(0.19, 0.16, 0.38),
}

## La lastra della sponda è scura e spenta (tappa 14): il ciano pieno resta alla cornice,
## che è il segno. La lastra intera a pieno colore era la forma più grossa e più accesa
## dello schermo.
const SPONDA := Color(0.10, 0.34, 0.42)
const NEON_SPONDA := Color(0.30, 0.99, 0.95)

const CANDIDATI := [
	{"nome": "bianco-arancio", "colore": Color(1.0, 0.62, 0.24)},
	{"nome": "ciano-bianco", "colore": Color(0.35, 0.9, 1.0)},
	{"nome": "magenta-bianco", "colore": Color(1.0, 0.36, 0.78)},
]

const SCORCIATOIE := {KEY_C: "colore", KEY_S: "sponde", KEY_A: "poligono", KEY_P: "partenza",
	KEY_B: "sfida", KEY_L: "livello", KEY_R: "dardo", KEY_T: "lancia"}

## Gli anelli del rimbalzo, riciclati: nascerne uno a ogni impatto è quello che
## faceva scattare l'immagine sparando a raffica (LEARNED.md § 25).
const ANELLI_IN_RISERVA := 12
const VITA_ANELLO := 0.36

var _mappa := ""
var _pianta: Dictionary = {}
## I pezzi di ogni zona dopo il ritaglio delle rampe che le passano sotto, nello
## stesso ordine della pianta (`_ritaglia_le_rampe`).
var _pezzi: Array = []
## I posti in cui si rinasce: `{"dove", "giro"}`, con `giro` NAN dove il verso si
## sceglie al momento (`_prepara_le_rinascite`).
var _rinascite: Array[Dictionary] = []
var _giocatore: Giocatore
var _comandi: Comandi
var _bersagli: Array[Bersaglio] = []
## I bersagli bonus della pianta (tappa 11, blocco F): restano anche in partita.
var _bonus: Array[BersaglioBonus] = []
var _punteggio := 0
var _migliore := 0
var _migliore_muri := 0
var _candidato := 0
var _tasti := {}
var _solo_sponde := true
var _bottone_sponde: Button
var _bottone_dardo: Button
var _partenza := 0
var _anelli: Array[MeshInstance3D] = []
var _vita_anelli: Array[float] = []
var _prossimo_anello := 0

## Chi è in campo: `{"nome": String, "corpo": Node3D, "punti": int}`. Il giocatore
## è una riga come le altre — è la differenza fra una partita a sei e un duello
## con quattro comparse.
var _concorrenti: Array[Dictionary] = []
var _sfida := false
var _finita := false
## Il livello di partenza è **il facile**: la prima partita si deve poter vincere.
var _livello := 0
var _modo_partita := false
var _in_preparazione := false
var _durata := DURATA_PARTITA
var _tempo := 0.0
var _conto := 0.0
var _posizione_annunciata := 0
var _attesa_annuncio := 0.0
## Quanto resta del cartello di un colpo preso (i 1,6 s di `Comandi.annuncia`): finché c'è,
## le notizie sui potenziamenti degli altri tacciono (tappa 12, F, 12/11/2026).
var _cartello_del_colpo := 0.0
var _avvisi_dati := 0
var _prossima_riscelta := 0.0
var _turno_riscelta := 0
## Chi deve ancora nascere: `{"riga", "partenza"}`, un corpo per fotogramma. In
## classifica ci sono già tutti dal fischio d'inizio — è il **corpo** ad arrivare
## un attimo dopo, non il concorrente.
var _in_arrivo: Array[Dictionary] = []
var _rivale: Avversario = null
## A SQUADRE (tappa 26, pezzo 4): punteggio, rientri, chi va dove. Vuoto nelle altre modalità.
var _squadre: Squadre = null
## La sonda dei fotogrammi: in partita manda i numeri del telefono al Server 2.
var _sonda: Sonda
## Come gioca chi gioca, dal VIA: colpi tirati, a segno su un concorrente, presi. Li manda
## la sonda (tappa 15, blocco 0): fino a qui da una partita al telefono tornavano solo i
## fotogrammi, e se si colpiva qualcuno non lo sapeva nessuno.
var _tiri := 0
var _a_segno := 0
var _presi := 0
var _schivate := 0
var _uscite := 0
var _pillole_prese := 0
## Il conto delle sfide del giorno, nella partita in corso (`Sfide`): si ricomincia a ogni fischio.
var _sfide := Sfide.new()
var _pillole: Pillole
## Il tabellone sopra il catino, e ogni quanto si riscrive (quattro volte al secondo
## basta per un cronometro che cambia una volta al secondo).
var _tabellone: Node3D
var _mondo: WorldEnvironment
var _prossimo_tabellone := 0.0
var _tempo_vivo := 0.0
## Le palle colorate (tappa 8, blocco H).
var _potenziamenti: Potenziamenti
## Le sagome del tuo RADAR sono accese (tappa 11, blocco B).
var _radar_acceso := false
## La modalità della prossima partita (`Modalita`), e quella della partita in corso.
var _modalita := Modalita.SCONTRO
var _gara := false
## Le sette bandiere (tappa 11, blocco D1): ci sono sempre, accese solo in gara.
var _bandiere: Bandiere
## Le palle, le porte e i cannoni (tappa 11, blocco D2): ci sono sempre, accese solo nella
## PALLA. E l'arco che mostra dove cade la palla che lanceresti.
var _palle: Palle
var _palla := false
var _arco: ArcoLancio
var _dorata_in_campo := false
var _chiusa_dalla_dorata := false
## L'arco si ricalcola un fotogramma su tre: sono fino a sessanta passi di una sfera, e un
## ventesimo di secondo di ritardo nella linea non si vede.
var _arco_fra := 0
## I secondi dal via. In gara, a pari bandiere passa chi l'ha toccata prima.
var _orologio := 0.0
## La GARA è agli ultimi venti secondi, e quanti sono arrivati fin qui.
var _ultimi := false
var _arrivati := 0
## Sei arrivato e guardi gli altri: un tocco chiude, ma non quello del pollice che correva (`Sordina`).
var _guardo := false
var _sordina := Sordina.new()
var _camera_arrivo: Camera3D
## Quanto manca al tuo rientro dopo un'eliminazione; zero, sei in campo.
var _fuori := 0.0
## Chi ha segnato la dorata che ha chiuso la PALLA.
var _dorata_di := ""
## Dove andare nella PALLA, la strada fino alla tua bandiera in GARA, e i palloni d'arredo che nella PALLA non ci sono.
var _guida := GuidaPalla.new()
var _strada := Strada.new()
var _palloni: Palloni
## I consigli della prima volta, e quanto si è corso e girato dal VIA (serve al primo).
var _consigli := Consigli.new()
var _corso := 0.0
var _girato := 0.0
var _dov_ero := Vector3.INF
var _giro_di_prima := 0.0
var _fuori_ordine := -1
var _attesa_fuori_ordine := 0.0
## La festa del podio (tappa 14, blocco F): quanto ne resta, da quanto dura, chi festeggia
## (`{"corpo", "posto", "nome"}`), la sua camera e il podio che aspetta la fine.
var _festa := 0.0
var _eta_festa := 0.0
var _festa_aperta := false
var _scoppi_fatti := 0
var _festeggiati: Array[Dictionary] = []
var _camera_festa: Camera3D
var _podio_in_attesa := {}
## Quanto manca alla classifica, mentre la parola grande dice perché è finita (`MOMENTO`).
var _momento := 0.0
## Quello che va detto al centro appena si può: `[testo, dettaglio]`. Sopra un colpo appena preso, o mentre si è fuori, no.
var _da_dire: Array[Array] = []


func _ready() -> void:
	_in_preparazione = in_preparazione
	# **Il mondo**, in passi. Preparata dietro l'ingresso, fra un passo e l'altro
	# l'arena lascia passare un fotogramma: sul telefono l'arena intera costava un
	# fotogramma solo da secondi, e così il palco continua a muoversi.
	_mappa = mappa
	_pianta = carica_pianta(Mappe.pianta(_mappa))
	(_pianta["partenze"] as Array).append_array(Mappe.partenze_in_piu(_mappa))
	if Mappe.a_squadre(_mappa):
		_pianta["partenze"] = Mappe.schieramento(_mappa)
	# L'arena aperta (tappa 11): la stessa pianta, coi muri più bassi.
	if bool(Mappe.dati(_mappa)["apertura"]):
		_pianta = Apertura.apri(_pianta)
	_ambiente()
	await _costruisci()
	await _respiro()
	_prepara_le_rinascite()
	await _respiro()
	# L'aspetto (tappa 10): si veste prima della luce per vertice, così i pezzi che aggiunge
	# la calcolano sui vertici come tutti gli altri. Lo fa a passi, un fotogramma l'uno quando
	# si prepara dietro l'ingresso.
	if Posti.e_a_posti(_pianta):
		await Posti.veste(self)
	else:
		await VestitoArena.veste(self)
		_tabellone = VestitoArena.cubo(self)
		_palloni = Palloni.new(self)
	await _sfuma_da_vicino()
	# Le bandiere della GARA nascono sempre, spente: così l'arena preparata dietro
	# l'ingresso le scalda con tutto il resto, qualunque modalità si scelga dopo.
	_bandiere = Bandiere.new()
	add_child(_bandiere)
	_bandiere.prepara(Bandiere.carica())
	# E le palle con le porte e i cannoni, per lo stesso motivo.
	_palle = Palle.new()
	add_child(_palle)
	_palle.prepara(_pianta if _pianta.has("porte") else Palle.carica())
	_palle.concorrenti = _corpi_in_campo
	_palle.presa.connect(_su_palla_presa)
	_palle.in_porta.connect(_su_palla_in_porta)
	_arco = ArcoLancio.new()
	add_child(_arco)
	_luce_per_vertice()
	await _respiro()
	_rete_di_cammino()
	_luci()
	Giocattolo.illumina(self, _mondo.environment, Mappe.dati(_mappa).get("luce", {}))
	_segna_le_case_vuote()
	_segna_i_sottili()
	_prepara_gli_anelli()
	add_child(Scintille.new())
	Proiettile.prepara(self)
	Avversario.prepara_le_barre(Mappe.a_squadre(_mappa))
	_potenziamenti = Potenziamenti.new()
	_potenziamenti.name = "potenziamenti"
	add_child(_potenziamenti)
	_potenziamenti.concorrenti = _corpi_in_campo
	_potenziamenti.insieme = _stessa_squadra
	_potenziamenti.prepara(sfere_della_pianta())
	_potenziamenti.preso.connect(_su_potenziamento_preso)
	_potenziamenti.finito.connect(_su_potenziamento_finito)
	_pillole = Pillole.new()
	_pillole.name = "pillole"
	add_child(_pillole)
	_pillole.concorrenti = _corpi_in_campo
	_pillole.presa.connect(_su_pillola_presa)
	if Posti.e_a_posti(_pianta):
		Posti.segna_le_cose(_potenziamenti._sfere.map(func(s: Dictionary) -> Node: return s["nodo"]),
				_bersagli, _bonus)
		Vista.accendi(self, Mappe.vista(_mappa), Mappe.pianta(_mappa))
		VistaCorpi.accendi(self, Mappe.corpi(_mappa), Mappe.pianta(_mappa))
	Gradino.spigoli = bool(Mappe.dati(_mappa).get("spigoli", false))
	await _respiro()
	_giocatore = Giocatore.new()
	add_child(_giocatore)
	# Si collega una volta sola, non a ogni partita: `preso_da` porta **chi** ha
	# sparato, ed è l'unico posto da cui passano i punti di chiunque.
	_giocatore.preso_da.connect(_su_colpo_valido.bind(_giocatore))
	_giocatore.sparato.connect(func(_muri: int) -> void:
		if _sfida and not _finita and _conto <= 0.0:
			_tiri += 1)
	_giocatore.schivato.connect(func() -> void:
		if _sfida and not _finita and _conto <= 0.0:
			_schivate += 1)
	_giocatore.saltato.connect(func() -> void: _saltato = true)
	_mettiti_alla_partenza(int(Mappe.dati(_mappa).get("comincia", 0)))

	if _in_preparazione:
		preparata.emit()
		return
	entra_in_campo()


## **La luce per vertice** (tappa 9, terza parte, 04/10/2026). Sul telefono, dopo i primi
## 15-35 secondi, un fotogramma costava 45-54 ms, e le lampade ne valevano 26: Godot
## calcola su ogni pixel le otto lampade migliori di ogni pezzo, e con 23 lampade da 10-26
## metri di portata ogni pezzo ne ha quasi sempre otto. Qui i pezzi dell'arena le
## calcolano sui vertici e le sfumano: nel banco del telefono, da 46 a 11 ms. Si perdono
## i riflessi bianchi sulle superfici lucide (scelta di Ludovico, 04/10/2026). Le lampade
## non ci sono più — a cielo aperto la luce è un sole — e sui vertici resta: costa meno.
## Corpi, pubblico e quello che nasce dopo (anelli, palle colorate, dardi) restano per
## pixel: sono piccoli sullo schermo. Si cambia il materiale stesso, che i moduli
## dell'arena condividono. Va fatto prima della vetrina, che così scalda gli shader nella
## variante della partita.
func _luce_per_vertice() -> void:
	for nodo in find_children("*", "MeshInstance3D", true, false):
		var materiale := (nodo as MeshInstance3D).material_override as BaseMaterial3D
		if materiale != null and materiale.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL:
			materiale.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX


## **I muri che riempivano lo schermo** (problema 5 di `PROBLEMI.md`, tappa 13 blocco A).
## Correndo, la camera in terza persona sta 3,9 m dietro e 85 cm a destra: lungo un muro,
## sotto una rampa o sotto una terrazza il pezzo più vicino copriva metà dello schermo (col
## pilota nella palestra, 8,7 s su 60 sopra il 40 %). Come nei giochi in terza persona di
## oggi, quello che sta a ridosso della camera si dirada a puntini e lascia vedere oltre:
## invisibile sotto `SFUMA_DA`, pieno da `SFUMA_A`; solo in terza persona e mai fin dove
## arriva il pavimento che si vede (`sfuma`, lo chiama il giocatore): in prima, addossati a
## un muro, ci si vedrebbe attraverso, e il pavimento diradato mostrerebbe il vuoto sotto
## l'arena (`Giocatore._pavimento_in_vista`). I pavimenti non si diradano mai.
##
## **Solo i pezzi vicini** (`avvicina`, 14/11/2026). Diradare vuol dire scartare pixel, e un
## materiale che scarta pixel toglie all'iPhone il suo modo di non disegnare quello che sta
## dietro: col diradato su tutti i materiali dell'arena la prima partita al telefono è
## andata a 30 fotogrammi, scala al minimo, con 8 ms di lavoro su 33 (le partite di prima
## stavano fra 51 e 60). Adesso ogni pezzo ha due materiali, il suo e una copia diradata, e
## prende la copia solo quando la camera entra nella sua scatola allargata di `SFUMA_A`: di
## solito il settore dei muri in cui si corre, non l'arena intera. Le copie hanno un gemello
## spento, così la vetrina dell'ingresso ne compila lo shader prima della partita.
const SFUMA_DA := 1.8
const SFUMA_A := 2.5
static var _sfumabili: Array[MeshInstance3D] = []
## **Le case in cui la camera può entrare** (tappa 19, IL PAESE): scatoloni pieni per chi cammina, ma disegnati solo da fuori.
## Da dentro il muro non si vede, quindi con le spalle al muro la camera resta indietro invece di schiacciarsi sulla nuca
## (`Giocatore._dentro_una_casa`). Vuoto nelle altre mappe.
static var case_vuote: Array[AABB] = []
## I solidi sottili che la camera scavalca nelle stesse mappe: le sponde e i muri di cinta.
static var camera_passa: Array[RID] = []
## **I solidi sottili, in ogni mappa: non spostano la camera da dietro** (1/01/2027: un palo la portava avanti di due metri in un fotogramma). Pali, ritti e aste, cioè i corpi con due misure su
## tre sotto `SOTTILE`, e le ringhiere di legno e di corda, che si vede attraverso. Fermano chi cammina e i dardi come prima.
static var sottili: Array[RID] = []
## Se uno sta fra la camera e chi gioca, proprio sul mirino: a che distanza finisce. Da lì in poi si mira; se no il dardo andrebbe verso il palo, che è alle spalle di chi tira.
static var oltre_i_pali := 0.0
const SOTTILE := 0.45
const RINGHIERE: Array[String] = ["ringhiera", "corda", "balaustra"]
## Di quanti metri ci è entrata adesso: chi guarda dalla camera parte da qui in avanti (`Vista`).
static var camera_dentro := 0.0
## Dove le forme non si sanno diradare (il castello: `AltoLivello`) quello che sta addosso alla camera si salta: si comincia a disegnare da qui, in
## metri, se davanti non c'è un muro (`Giocatore._salta_quello_addosso`). Zero, dappertutto altrove.
static var salta_fino_a := 0.0
## Nelle mappe a posti un pezzo è un posto intero: si diradano i suoi elementi (`Posti.Tratti`).
static var _a_tratti: Array[Posti.Tratti] = []
static var _pieni: Array[Material] = []
static var _diradati: Array[Material] = []
static var _scatole: Array[AABB] = []
static var _accesi := PackedByteArray()
## Le copie diradate, e il gemello rado dei vestiti cotti (`Vestito.materiale_rado`).
static var _sfumati: Array[Material] = []
static var _quanto_sfuma := 1.0
static var _sfumati_da := 0


func _sfuma_da_vicino() -> void:
	_non_sfumare_piu()
	_sfumati_da = get_instance_id()
	var copie := {}
	for nodo in find_children("*", "MeshInstance3D", true, false):
		var pezzo := nodo as MeshInstance3D
		var pieno := pezzo.material_override
		if pieno == null or pezzo.mesh == null:
			continue
		if pezzo.get_parent() is StaticBody3D and pezzo.get_parent().has_meta(&"zona"):
			continue
		# La sabbia e il canyon intorno a una mappa a posti: la camera non ci arriva mai, ma nella
		# loro scatola ci sta sempre.
		if Posti.e_a_posti(_pianta) and pezzo.is_in_group(Giocattolo.GRUPPO) and not pezzo.has_meta(Posti.GRUPPO):
			continue
		# Un posto cotto porta con sé i suoi tratti e il suo gemello (`Vestito`).
		if pezzo.has_meta(Vestito.COTTO):
			var a_stampi: bool = (pezzo.get_meta(Vestito.COTTO) as Dictionary).has("isolato")
			_a_tratti.append(Vestito.tratti(pezzo))
			var rado := Vestito.rado_di(pezzo)
			if not _sfumati.has(rado):
				_sfumati.append(rado)
			if a_stampi:
				await VestitoStampi.respira(self)
			else:
				await _respiro()
			continue
		if pieno is ShaderMaterial:
			if (pieno as ShaderMaterial).shader != null 					and (pieno as ShaderMaterial).shader.code.contains("uniform float sfuma_da") 					and not _sfumati.has(pieno):
				_sfumati.append(pieno)
			continue
		if not (pieno is BaseMaterial3D) 				or (pieno as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
			continue
		if not copie.has(pieno):
			var copia := pieno.duplicate() as BaseMaterial3D
			copia.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
			copie[pieno] = copia
			_sfumati.append(copia)
			var gemello := MeshInstance3D.new()
			gemello.mesh = pezzo.mesh
			gemello.material_override = copia
			gemello.visible = false
			add_child(gemello)
		if pezzo.has_meta(Posti.TRATTI):
			var suoi: Array = pezzo.get_meta(Posti.TRATTI)
			pezzo.remove_meta(Posti.TRATTI)
			_a_tratti.append(Posti.Tratti.dal_getto(pezzo, suoi[0], suoi[1], copie[pieno]))
			await _respiro()
			continue
		_sfumabili.append(pezzo)
		_pieni.append(pieno)
		_diradati.append(copie[pieno])
		_scatole.append((pezzo.global_transform * pezzo.get_aabb()).grow(SFUMA_A))
	_accesi.resize(_sfumabili.size())
	_accesi.fill(0)
	sfuma(_quanto_sfuma)


## I gemelli diradati dei pezzi cotti (`Palloni` ci cambia dei vertici).
static func i_tratti() -> Array[Posti.Tratti]:
	return _a_tratti


## Quanto si diradano i pezzi a ridosso della camera: 1 in terza persona, 0 in prima.
static func sfuma(quanto: float) -> void:
	_quanto_sfuma = quanto
	var da := SFUMA_DA * quanto
	# `smoothstep` con i due estremi uguali non è definito: il secondo resta sopra il primo.
	var a := maxf(SFUMA_A * quanto, da + 0.001)
	for materiale in _sfumati:
		if materiale is BaseMaterial3D:
			(materiale as BaseMaterial3D).distance_fade_min_distance = da
			(materiale as BaseMaterial3D).distance_fade_max_distance = a
		else:
			(materiale as ShaderMaterial).set_shader_parameter(&"sfuma_da", da)
			(materiale as ShaderMaterial).set_shader_parameter(&"sfuma_a", a)


## Ogni fotogramma, dalla camera di chi gioca: la copia diradata ai pezzi vicini, il
## materiale pieno a tutti gli altri.
static func avvicina(occhio: Vector3) -> void:
	var acceso := _quanto_sfuma > 0.0
	for i in _sfumabili.size():
		var vicino := 1 if acceso and _scatole[i].has_point(occhio) else 0
		if vicino != _accesi[i] and is_instance_valid(_sfumabili[i]):
			_accesi[i] = vicino
			_sfumabili[i].material_override = _diradati[i] if vicino == 1 else _pieni[i]
	for tratti in _a_tratti:
		tratti.guarda(occhio, acceso)


## Fin dove, davanti alla camera, i pezzi sono diradati, o c'è un palo che le sta davanti (`oltre_i_pali`): la mira comincia da lì. Senza
## un'arena (gli attrezzi con l'angolo di prova) non c'è niente di diradato.
static func sfumato_fino() -> float:
	return maxf(SFUMA_DA * _quanto_sfuma if not _sfumati.is_empty() else 0.0, oltre_i_pali)


## Quanti campioni per punto vuole una mappa; senza mappa, quelli del progetto. Li chiede anche la vetrina dell'ingresso: uno shader
## già pronto su una superficie con altri campioni l'iPhone lo prepara daccapo, la prima volta che disegna.
static func campioni(quale: String) -> int:
	var di_serie: int = ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d", Viewport.MSAA_4X)
	return di_serie if quale == "" else int(Mappe.dati(quale).get("campioni", di_serie))


## I campioni per punto della mappa, finché ci si gioca: uscendo tornano quelli del progetto.
func _regola_i_campioni(vista: Viewport) -> void:
	var di_serie := campioni("")
	var suoi := campioni(_mappa)
	if suoi != di_serie:
		vista.msaa_3d = suoi as Viewport.MSAA
		tree_exiting.connect(func() -> void: vista.msaa_3d = di_serie as Viewport.MSAA)


## Solo i muri grossi e dritti: dentro a una siepe o a un muretto la camera ci starebbe a metà.
func _segna_le_case_vuote() -> void:
	case_vuote.clear()
	camera_passa.clear()
	camera_dentro = 0.0
	if not bool(Mappe.dati(_mappa).get("case_vuote", false)):
		return
	for m: Dictionary in _pianta["muri"]:
		var misura := Vector3(float(m["misura"][0]), float(m["alto"]), float(m["misura"][1]))
		if m["tipo"] == "parete" and float(m["giro"]) == 0.0 and minf(misura.x, misura.z) >= 2.4:
			case_vuote.append(AABB(Vector3(float(m["centro"][0]) - misura.x * 0.5, float(m["quota"]),
					float(m["centro"][1]) - misura.z * 0.5), misura))
	# E i muri di cinta, che da fuori nessuno ha disegnato.
	for corpo in get_tree().get_nodes_in_group(GRUPPO_PARETI):
		if is_ancestor_of(corpo) and String(_pianta["muri"][int(corpo.get_meta("muro"))]["nome"]).begins_with("muro di "):
			camera_passa.append((corpo as CollisionObject3D).get_rid())
	for sponda in get_tree().get_nodes_in_group(Muratura.GRUPPO_SPONDE):
		if is_ancestor_of(sponda) and sponda is CollisionObject3D:
			camera_passa.append((sponda as CollisionObject3D).get_rid())


func _segna_i_sottili() -> void:
	sottili.clear()
	oltre_i_pali = 0.0
	for nodo in find_children("*", "StaticBody3D", true, false):
		var corpo := nodo as StaticBody3D
		if corpo.collision_layer & Strati.SOLIDO == 0:
			continue
		var forme := corpo.get_children().filter(func(f: Node) -> bool: return f is CollisionShape3D)
		var nome := String(_pianta["muri"][int(corpo.get_meta("muro"))].get("nome", "")) if corpo.has_meta("muro") else ""
		if RINGHIERE.any(func(r: String) -> bool: return nome.contains(r)) \
				or (not forme.is_empty() and forme.all(func(f: CollisionShape3D) -> bool: return e_sottile(f.shape))):
			sottili.append(corpo.get_rid())


static func e_sottile(forma: Shape3D) -> bool:
	var misura := Vector3.INF
	if forma is BoxShape3D:
		misura = (forma as BoxShape3D).size
	elif forma is CylinderShape3D:
		misura = Vector3((forma as CylinderShape3D).radius * 2.0, (forma as CylinderShape3D).height, (forma as CylinderShape3D).radius * 2.0)
	elif forma is ConvexPolygonShape3D:
		var punti := (forma as ConvexPolygonShape3D).points
		var scatola := AABB(punti[0], Vector3.ZERO)
		for p in punti:
			scatola = scatola.expand(p)
		misura = scatola.size
	return int(misura.x < SOTTILE) + int(misura.y < SOTTILE) + int(misura.z < SOTTILE) >= 2


## Alla fine dell'arena, non quando esce dall'albero: quella preparata dietro l'ingresso ne
## esce e ci rientra al GIOCA.
func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_PREDELETE and _sfumati_da == get_instance_id():
		_non_sfumare_piu()


## Gli shader che sfumano tornano pieni (il loro materiale vale per tutte le arene),
## e le liste si svuotano: le copie diradate muoiono con l'arena.
static func _non_sfumare_piu() -> void:
	for materiale in _sfumati:
		if materiale is ShaderMaterial:
			(materiale as ShaderMaterial).set_shader_parameter(&"sfuma_da", 0.0)
			(materiale as ShaderMaterial).set_shader_parameter(&"sfuma_a", 0.001)
	_sfumati.clear()
	_sfumabili.clear()
	_a_tratti.clear()
	_pieni.clear()
	_diradati.clear()
	_scatole.clear()
	_accesi.resize(0)


## Un fotogramma di respiro fra due passi della costruzione, solo quando l'arena si
## prepara dietro l'ingresso.
func _respiro() -> void:
	if _in_preparazione:
		await get_tree().process_frame
		if not is_inside_tree():
			# La Home si è ricaricata a metà (un'altra mappa): quest'arena sta per sparire. Ci si ferma
			# qui, su un segnale che non arriva più, invece di finirla tutta in un fotogramma.
			await preparata


## **L'arena entra in campo**: la resa del telefono, la sonda, i suoni,
## l'interfaccia, la camera — e la partita, se si è arrivati da GIOCA. Quando
## l'arena si è preparata dietro l'ingresso, la chiama l'ingresso dopo averla
## portata sullo schermo: niente di questo ha senso dentro una vetrina invisibile
## (la sonda misurerebbe l'ingresso, i suoni ruberebbero la musica al palco,
## l'interfaccia si disporrebbe su una finestra di 128 punti).
func entra_in_campo() -> void:
	_in_preparazione = false
	for solido in _in_piedi:
		solido.disable_mode = CollisionObject3D.DISABLE_MODE_REMOVE
	_in_piedi.clear()
	Resa.regola(get_viewport())
	_regola_i_campioni(get_viewport())
	if Posti.e_a_posti(_pianta):
		Posti.non_da_lontano(self)
	if not banco_scheda:
		add_child(Resa.new())
	_sonda = Sonda.new()
	_sonda.arena = self
	add_child(_sonda)
	add_child(Suoni.new())

	if _comandi == null:
		_comandi = Comandi.new()
		add_child(_comandi)
	else:
		_comandi.accendi()
	_comandi.colore_richiesto.connect(_cambia_colore)
	_comandi.camera_richiesta.connect(func() -> void: _giocatore.cambia_camera())
	_comandi.sfida_richiesta.connect(commuta_sfida)
	_comandi.livello_richiesto.connect(cambia_livello)
	_bottone_sponde = _comandi.pulsante_di_scena("SPONDE", Color(0.2, 0.75, 0.7), commuta_sponde)
	_comandi.pulsante_di_scena("PARTENZA", Color(0.85, 0.45, 0.35), passa_alla_partenza_seguente)
	_comandi.pulsante_di_scena("POLIGONO", Color(0.35, 0.4, 0.55), torna_al_poligono)
	# La manopola del «lento» che si gira giocando: il dardo a 19 o a 24 m/s
	# (tappa 7, blocco B). Decide il pollice, non il PC.
	_bottone_dardo = _comandi.pulsante_di_scena("DARDO 19", Color(0.8, 0.55, 0.25), commuta_dardo)
	_scrivi_il_dardo()

	_giocatore.comandi = _comandi
	# Dalla vetrina la camera corrente era un'altra: qui torna quella di chi gioca.
	_giocatore.camera().make_current()
	# Quella scelta nelle Impostazioni, già dal primo fotogramma.
	_giocatore.visuale_subito()

	# Il primo colpo di una partita costava un fotogramma intero: si scalda lo
	# shader del bagliore appena la scena si apre (LEARNED.md § 26 e 27).
	Proiettile.scalda(self, _giocatore.camera())
	# E le cose nuove della tappa 8: le particelle.
	if Scintille.attivo != null:
		Scintille.attivo.scalda(_giocatore.camera())

	_comandi.rigioca_richiesta.connect(rigioca)
	_comandi.lancio_richiesto.connect(_lancia_la_tua)
	_comandi.uscita_richiesta.connect(torna_all_ingresso)

	_applica_regola()
	_aggiorna_righe()

	# Da GIOCA si entra in partita, non in un'arena da guardare: nella modalità scelta
	# sulla Home.
	_modo_partita = modo_partita
	if _modo_partita:
		imposta_modalita(Modalita.scelta())
		avvia_sfida()
		# Il quadro di partita subito, non al primo giro: le scritte di prova dei comandi si disegnavano una volta prima di
		# sparire, mai viste, e mandavano alla scheda 174 pagine di lettere nel fotogramma dell'ingresso.
		if _squadre != null:
			_comandi.partita_a_squadre(tempo_scritto(), _squadre.punti, 0, 1.0)
		else:
			_comandi.modalita_partita(tempo_scritto(), 1, 0)
		if banco_scheda:
			var banco := BancoScheda.new()
			banco.arena = self
			banco.sonda = _sonda
			if not voci_banco.is_empty():
				banco.voci = voci_banco
			add_child(banco)


## La pianta si legge da un file di testo, non da un file del motore: si apre con
## un editor qualunque, si confronta con la planimetria e si corregge a mano.
static func carica_pianta(percorso := Mappe.pianta(Mappe.DI_SERIE)) -> Dictionary:
	var testo := FileAccess.get_file_as_string(percorso)
	assert(testo != "", "pianta non trovata: %s" % percorso)
	var letto: Variant = JSON.parse_string(testo)
	assert(letto is Dictionary, "pianta illeggibile: %s" % percorso)
	return letto as Dictionary


# ------------------------------------------------------------------ costruzione

func _costruisci() -> void:
	var zone: Array = _pianta["zone"]
	_pezzi.clear()
	for zona in zone:
		_pezzi.append(_ritaglia_le_rampe(_contorno(zona["poligono"]), float(zona["quota"])))
	if Posti.e_a_posti(_pianta):
		await Posti.solidi(self)
	else:
		_solidi_della_palestra(zone)

	for s in _pianta["sponde"]:
		var faccia := Vector2(float(s["faccia"][0]), float(s["faccia"][1]))
		var dove := Vector3(float(s["centro"][0]), float(s["quota"]), float(s["centro"][1]))
		Muratura.sponda(self, dove, faccia, _giro_sponda(s),
				SPONDA, NEON_SPONDA, false)

	for b in _pianta["bersagli"]:
		var dove := Vector3(float(b["dove"][0]), float(b["quota"]), float(b["dove"][1]))
		_aggiungi_bersaglio(dove, Color(0.32, 0.92, 0.56) if b["solo_di_sponda"]
				else Color(0.26, 0.74, 1.0))

	# I bersagli bonus: dove, quanto valgono e quanto restano spenti lo dice la pianta,
	# come nel 1999 lo diceva chi disegnava la mappa.
	for b in _pianta.get("bonus", []):
		var bonus := BersaglioBonus.crea(self, Vector3(float(b["dove"][0]), float(b["quota"]),
				float(b["dove"][1])), float(b["giro"]), int(b["valore"]), float(b["spento"]))
		bonus.conta = _si_puo_segnare
		bonus.preso.connect(_su_bonus_preso.bind(bonus))
		_bonus.append(bonus)


## I solidi della mappa di oggi: pavimenti, rampe e muri. Quello che si vede è cotto (`VestitoArena`).
func _solidi_della_palestra(zone: Array) -> void:
	for i in zone.size():
		var contorno := _contorno(zone[i]["poligono"])
		var solidi: Array[PackedVector2Array] = []
		if _pezzi[i].size() != 1 or _pezzi[i][0] != contorno:
			solidi.assign(_pezzi[i])
		Muratura.piano(self, contorno, float(zone[i]["quota"]),
				SPESSORE_PIANO, _tinta(zone[i]["tinta"]), [], solidi, false).set_meta(&"zona", i)

	for r in _pianta["rampe"]:
		Muratura.rampa(self, _punto(r["da"]), _punto(r["a"]), float(r["larghezza"]),
				float(r["quota_da"]), float(r["quota_a"]), SPESSORE_RAMPA,
				_tinta("moquette"), false).add_to_group(GRUPPO_RAMPE)

	var muri: Array = _pianta["muri"]
	for i in muri.size():
		var m: Dictionary = muri[i]
		var misura := Vector3(float(m["misura"][0]), float(m["alto"]), float(m["misura"][1]))
		var centro := Vector3(float(m["centro"][0]),
				float(m["quota"]) + misura.y * 0.5, float(m["centro"][1]))
		var nome := String(m.get("nome", ""))
		# Colonne, piloni e pilastri sono tondi, anche per i colpi: lo decide il nome nella
		# pianta, non la misura. Qui nasce la scatola che ferma il dardo.
		var corpo: StaticBody3D
		if _e_tondo(nome) and absf(misura.x - misura.z) < 0.01:
			corpo = Muratura.pilone(self, centro, misura.x * 0.5, misura.y, _tinta(m["tinta"]), false)
		else:
			corpo = Muratura.muro(self, centro, misura, _tinta(m["tinta"]),
					Vector3(0, float(m.get("giro", 0)), 0), false)
		corpo.add_to_group(GRUPPO_PARETI)
		corpo.set_meta(&"muro", i)

	# I tetti a spioventi del castello grande: il solido è quello che si vede, e un dardo che passa sopra la gronda non si ferma nell'aria.
	for t: Dictionary in _pianta.get("tetti", []):
		var spioventi := ConvexPolygonShape3D.new()
		var vertici := PackedVector3Array()
		for v: Array in t["punti"]:
			vertici.append(Vector3(float(v[0]), float(v[1]), float(v[2])))
		spioventi.points = vertici
		var forma := CollisionShape3D.new()
		forma.shape = spioventi
		var tetto := StaticBody3D.new()
		tetto.name = "Tetto"
		tetto.collision_layer = Strati.OSTACOLO
		tetto.collision_mask = 0
		tetto.add_to_group(Muratura.GRUPPO_MURI)
		tetto.add_child(forma)
		add_child(tetto, true)


## **Dove un pavimento si vede.** Nella pianta i quattro passaggi diagonali passano
## sopra le ali e gli angoli **alla stessa quota**: due pavimenti nello stesso piano,
## e la scheda video li disegnava tutti e due — moquette e parquet, e a ogni passo
## vinceva l'altro. Dal telefono, il 04/10/2026: *«qualche zona del pavimento
## lampeggia quando ci passo»*. Non si era mai visto perché fino alla tappa 8 i
## pavimenti erano invisibili dall'alto (`LEARNED.md` § 42).
##
## Una zona si disegna solo dove nessuna zona scritta **dopo** di lei sta alla stessa
## quota: chi viene dopo vince, come nella planimetria. È solo l'aspetto: la
## collisione resta il contorno intero, e con lei la rete di cammino.
func _parti_scoperte(indice: int) -> Array[PackedVector2Array]:
	var zone: Array = _pianta["zone"]
	var quota := float(zone[indice]["quota"])
	var parti: Array[PackedVector2Array] = []
	parti.assign(_pezzi[indice])
	for j in range(indice + 1, zone.size()):
		if absf(float(zone[j]["quota"]) - quota) > 0.01:
			continue
		var sopra := _contorno(zone[j]["poligono"])
		var restano: Array[PackedVector2Array] = []
		for parte in parti:
			var pezzi := Geometry2D.clip_polygons(parte, sopra)
			# Una zona tutta dentro un'altra lascerebbe un buco, e un pavimento col buco
			# non si triangola così: si tiene intera e lo dice. Il collaudo dei
			# pavimenti (`prova_vivo`) la troverebbe doppia.
			if _ha_un_buco(pezzi):
				push_warning("pavimento con un buco, non ritagliato: %s" % zone[indice]["nome"])
				restano.append(parte)
				continue
			restano.append_array(pezzi)
		parti = restano
	return parti


## **Un pavimento non copre una rampa che gli passa sotto** (tappa 10, blocco A).
## Dove la rampa sta fra i piedi e la testa di chi la sale — sotto la quota del
## pavimento, ma non tanto da passarci sotto in piedi — il pavimento si ritaglia,
## anche nella collisione, e la rampa ci arriva a filo. Dalla tappa 5 non lo faceva:
## la scala nord-est usciva dal catino contro un gradino di 80 cm (la zona della
## scala e gli spigoli delle due ali le passavano sopra) e finiva contro l'angolo
## della terrazza, e la rampa dell'ocra finiva mezzo metro dentro la piattaforma
## (31 cm). Misurato con una capsula come il giocatore, 04/10/2026.
func _ritaglia_le_rampe(contorno: PackedVector2Array, quota: float) -> Array[PackedVector2Array]:
	var pezzi: Array[PackedVector2Array] = [contorno]
	for r in _pianta["rampe"]:
		var taglio := _rampa_sotto(r, quota)
		if taglio.is_empty():
			continue
		var restano: Array[PackedVector2Array] = []
		for pezzo in pezzi:
			var esito := Geometry2D.clip_polygons(pezzo, taglio)
			if _ha_un_buco(esito):
				push_warning("pavimento bucato da una rampa, non ritagliato: %s" % r["nome"])
				restano.append(pezzo)
				continue
			restano.append_array(esito)
		pezzi = restano
	return pezzi


## I pezzi di una zona dopo il ritaglio delle rampe: servono a chi collauda i
## pavimenti, che altrimenti scambierebbe per un buco il posto di una rampa.
func pezzi_della_zona(indice: int) -> Array:
	return _pezzi[indice]


## L'impronta del pezzo di rampa che sta fra i piedi e la testa di chi starebbe su
## un pavimento a questa quota: vuota se la rampa non ci passa.
func _rampa_sotto(r: Dictionary, quota: float) -> PackedVector2Array:
	var q_da := float(r["quota_da"])
	var q_a := float(r["quota_a"])
	if is_equal_approx(q_da, q_a):
		return PackedVector2Array()
	var basso := quota - SPESSORE_PIANO - Giocatore.ALTEZZA_CORPO
	var t1 := clampf((basso - q_da) / (q_a - q_da), 0.0, 1.0)
	var t2 := clampf((quota - q_da) / (q_a - q_da), 0.0, 1.0)
	if absf(t2 - t1) < 0.001:
		return PackedVector2Array()
	var da := _punto(r["da"])
	var a := _punto(r["a"])
	var lato := (a - da).normalized().orthogonal() * float(r["larghezza"]) * 0.5
	var p1 := da.lerp(a, minf(t1, t2))
	var p2 := da.lerp(a, maxf(t1, t2))
	return PackedVector2Array([p1 - lato, p2 - lato, p2 + lato, p1 + lato])


## Un ritaglio ha un buco quando un pezzo sta dentro un altro.
static func _ha_un_buco(pezzi: Array[PackedVector2Array]) -> bool:
	for a in pezzi:
		for b in pezzi:
			if a != b and Geometry2D.is_point_in_polygon(a[0], b):
				return true
	return false


## Tondi: colonne, piloni, pilastri. Tutto il resto è una scatola.
static func _e_tondo(nome: String) -> bool:
	return nome.contains("colonna") or nome.contains("pilone") or nome.contains("pilastro")


## C'è un pavimento a quella quota, in quel punto della pianta? Si guarda la
## pianta, non la scena: qui la scena non è ancora costruita. E la pianta già
## ritagliata dalle rampe: dove passa una rampa, a quella quota non c'è pavimento.
func _piano_alla_quota(dove: Vector2, quota: float) -> bool:
	var zone: Array = _pianta["zone"]
	for z in zone.size():
		if absf(float(zone[z]["quota"]) - quota) > 0.2:
			continue
		for pezzo: PackedVector2Array in _pezzi[z]:
			if Geometry2D.is_point_in_polygon(dove, pezzo):
				return true
	return false


## La rete di cammino: si carica, non si cuoce. L'ha **cotta in anticipo**
## `tools/cuoci_percorsi.gd`, accanto alla pianta: la pagina web gira senza thread, e lì la
## cottura sarebbe mezzo secondo di gioco fermo appena aperto il link.
##
## È il pezzo che permette all'avversario di **camminare** invece di girarti
## intorno: in una stanza sola bastava tenersi a distanza, qui con rampe, scala e
## ballatoio senza un percorso ci si incastra in un angolo — e un avversario
## incastrato rende impossibile giudicare se perdere contro di lui sembra giusto.
##
## Se il file non c'è, l'arena si apre lo stesso e il bot torna a fare quello che
## faceva prima: una rete che manca non deve togliere il gioco.
func _rete_di_cammino() -> void:
	var rete := Mappe.rete(_mappa)
	if not ResourceLoader.exists(rete):
		push_warning("la rete di cammino non c'è: %s — si gioca senza percorsi" % rete)
		return
	var regione := NavigationRegion3D.new()
	regione.navigation_mesh = load(rete)
	add_child(regione)


## Una sponda è un piano orientato: in piedi guarda avanti, sdraiata guarda in su
## (pavimento) o in giù (soffitto). Sdraiata si **dichiara**, non si deduce da un
## angolo di rotazione — dedurla è il modo per ritrovarsi un pavimento in verticale.
func _giro_sponda(s: Dictionary) -> Vector3:
	match String(s.get("sdraiata", "")):
		"pavimento": return Vector3(-90, 0, 0)
		"soffitto": return Vector3(90, 0, 0)
		_: return Vector3(0, float(s.get("giro", 0)), 0)


func _contorno(punti: Array) -> PackedVector2Array:
	var fuori := PackedVector2Array()
	for p in punti:
		fuori.append(Vector2(float(p[0]), float(p[1])))
	return fuori


func _punto(p: Array) -> Vector2:
	return Vector2(float(p[0]), float(p[1]))


func _tinta(nome: Variant) -> Color:
	return TINTE.get(String(nome), TINTE["moquette"])


func _aggiungi_bersaglio(dove: Vector3, colore: Color) -> Bersaglio:
	var bersaglio := Bersaglio.crea(self, dove, dove, 0.0, colore)
	bersaglio.centrato.connect(_su_bersaglio_centrato)
	_bersagli.append(bersaglio)
	return bersaglio


# ------------------------------------------------------------------ luce

## Quante figure ci sono sulla gradinata dentro l'arena. Serve al collaudo: una tribuna vuota si vede solo
## guardandola, e un errore nella pianta la svuoterebbe in silenzio.
func quanto_pubblico() -> int:
	return Tribune.quante(get_node_or_null("tribune"), "gradinata")


## L'ambiente nasce col solo bagliore: cielo, sole e colori li mette `Giocattolo.illumina`,
## gli stessi dell'ingresso.
func _ambiente() -> void:
	_mondo = WorldEnvironment.new()
	var ambiente := Environment.new()
	ambiente.glow_enabled = true
	# Nell'app il bagliore si somma alla luce e non al colore: alla stessa forza l'alone sui fondi scuri è il doppio.
	ambiente.glow_intensity = 0.55 if Disegno.lineare() else 1.1
	# Sopra questa soglia ci va **solo il dardo**: è la regola che tiene insieme
	# «arena satura» e «dardo sempre leggibile».
	ambiente.glow_hdr_threshold = 1.0
	_mondo.environment = ambiente
	add_child(_mondo)


## Il sole, senza ombre: quelle a terra sono cotte (`Vestito`). Serve ai corpi e alle cose che si muovono. Nessuna
## lampada: a cielo aperto la luce è una.
func _luci() -> void:
	var sole := DirectionalLight3D.new()
	sole.shadow_enabled = false
	add_child(sole)


# ------------------------------------------------------------------ comandi

## Le sei partenze, girate col pollice: servono a giocare e servono a controllare
## che nessuna guardi in faccia un'altra.
func passa_alla_partenza_seguente() -> void:
	_mettiti_alla_partenza((_partenza + 1) % int(_pianta["partenze"].size()))
	_comandi.annuncia(String(_pianta["partenze"][_partenza]["nome"]).to_upper())


func _mettiti_alla_partenza(quale: int) -> void:
	_partenza = quale
	var p: Dictionary = _pianta["partenze"][quale]
	_giocatore.global_position = _dove_partenza(quale)
	_giocatore.ferma()
	_giocatore.punta(float(p["giro"]), PENDENZA_RICOMPARSA)
	if _in_preparazione:
		return  # dietro la Home il verso lo cerca `metti_in_piedi`, quando il mondo c'è
	var dove := _giocatore.global_position
	if not await _finche_c_e_il_mondo(dove) or _partenza != quale or _gara:
		return
	if not _versi_di_partenza.has(quale):
		_versi_di_partenza[quale] = await _verso_con_aria(dove, float(p["giro"]))
	_giocatore.punta(_versi_di_partenza[quale], PENDENZA_RICOMPARSA)


## **Il mondo si mette in piedi dietro la Home** (2/01/2027, `PROBLEMI.md` n. 19). Un'arena ferma non ha solidi nella fisica:
## entravano tutti nel primo passo dopo GIOCA, insieme alla rete di cammino, e al secondo si cercava da che parte guardare. In
## Chromium erano 220 millesimi su 540 di schermo fermo. Qui la chiama l'ingresso, con l'arena già nel suo mondo: pochi solidi
## per fotogramma, poi i comandi, spenti, il verso di partenza e quelli delle ricomparse, uno per volta. `in_fretta`: chi ha già toccato GIOCA non
## aspetta le ricomparse, che si finiscono sotto al conto (`_cerca_un_verso`).
const SOLIDI_A_FOTOGRAMMA := 10
func metti_in_piedi(in_fretta: Callable) -> void:
	var entrati := 0
	for nodo in find_children("*", "CollisionObject3D", true, false):
		var su := nodo
		while su != self and su.process_mode == Node.PROCESS_MODE_INHERIT:
			su = su.get_parent()
		if su != self:
			continue  # messo da parte per conto suo (`BersaglioBonus`): i colpi non lo trovano nemmeno in partita
		(nodo as CollisionObject3D).disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
		_in_piedi.append(nodo)
		entrati += 1
		if entrati % SOLIDI_A_FOTOGRAMMA == 0:
			await _respiro()
	_comandi = Comandi.new()
	_comandi.visible = false
	add_child(_comandi)
	await _respiro()
	var dove := _giocatore.global_position
	if not await _finche_c_e_il_mondo(dove):
		return
	if not _versi_di_partenza.has(_partenza):
		_versi_di_partenza[_partenza] = await _verso_con_aria(dove, float(_pianta["partenze"][_partenza]["giro"]))
	for posto in _rinascite:
		if in_fretta.call():
			return
		_verso_alla_ricomparsa(posto)
		await _respiro()


## I solidi entrati nella fisica con l'arena ancora ferma: in campo tornano alla regola di tutti.
var _in_piedi: Array[CollisionObject3D] = []


## Un'arena aperta senza passare dalla Home appena arriva sullo schermo non ha ancora i solidi nella fisica: si aspetta che ci
## siano il pavimento e la rete di cammino, che si prepara per conto suo: di solito un passo o due, al massimo due secondi.
## Falso se non è arrivato: una corsa provata a vuoto direbbe che si passa dappertutto.
func _finche_c_e_il_mondo(dove: Vector3) -> bool:
	var sotto := PhysicsRayQueryParameters3D.create(dove + Vector3.UP, dove + Vector3.DOWN * 2.0, Strati.SOLIDO)
	for tentativo in 120:
		if Strada.c_e(self) and not get_world_3d().direct_space_state.intersect_ray(sotto).is_empty():
			_il_mondo_c_e = true
			return true
		await get_tree().physics_frame
		if not is_inside_tree():
			return false
	return false


var _il_mondo_c_e := false
## I versi già trovati, per partenza: ricominciando non si ricercano.
var _versi_di_partenza := {}

## Quanto si guarda avanti, al meno, per dire che non si ha un muro in faccia.
const VISTA_LIBERA := 12.0
## **Quanto si corre dritto, al meno, dal posto in cui si compare** (tappa 20, passo D, il primo difetto del critico): nell'ARENA
## si cominciava davanti a una fessura fra due blocchi da cui si vede il campo e non si passa, e il gioco diceva «Corri».
const STRADA_DAVANTI := 8.0
## E chi comincia la partita ha davanti una strada larga: tanti metri liberi per parte, oltre al corpo.
const STRADA_LARGA := 0.8


## **E si guarda il campo, non un muro** (tappa 26, la critica): di `SGUARDI` a ventaglio, trenta gradi per parte, più di `MURI_DAVANTI` che ne trovano uno entro
## `MURO_VICINO` metri sono mezzo schermo di parete.
const SGUARDI := 13
const MURO_VICINO := 10.0
const MURI_DAVANTI := 6


## Dove si guarda quando si comincia: il verso scritto nella pianta, se da lì **si corre dritto** (`STRADA_DAVANTI`), la
## camera ha il suo posto alle spalle (tappa 18, passo 7: lo STADIO della PIANA comincia con la gradinata a un metro e
## mezzo) e davanti c'è il campo. Se no, di quindici gradi in quindici, quello da cui se ne vede di più, e a pari merito il più vicino
## alla strada che va in mezzo; largo, e mai verso un muro vicino. Quando tutto insieme non si può, vince la strada.
func _verso_con_aria(dove: Vector3, giro: float) -> float:
	var occhi := dove + Vector3(0, Giocatore.ALTEZZA_OCCHI - 0.4, 0)
	var spazio := get_world_3d().direct_space_state
	if _si_corre(dove, giro) and _braccio_libero(spazio, occhi, _davanti(giro)) > Giocatore.BRACCIO_TERZA - 0.05 \
			and quanto_campo(occhi, giro).x <= MURI_DAVANTI and not palo_in_mezzo(spazio, occhi, _davanti(giro)):
		return giro
	var in_mezzo := Vector3.ZERO
	for r in _rinascite:
		in_mezzo += (r["dove"] as Vector3) / float(_rinascite.size())
	var strada := Strada.da_a(self, dove, in_mezzo)
	var al_campo := Strada.giro_verso(dove, Strada.a_metri(strada, STRADA_DAVANTI)) if strada.size() > 1 else giro
	var di_ripiego := NAN
	var meglio := -INF
	var migliore := NAN
	# Prima quelli che paiono liberi, che sono pochi; se lì non si corre, tutti gli altri.
	for almeno in [STRADA_DAVANTI, 0.0]:
		for k in 24:
			var suo := al_campo + 15.0 * ceilf(k * 0.5) * (1.0 if k % 2 == 1 else -1.0)
			var verso := _davanti(suo)
			if Strada.pare_libero(self, dove, verso, STRADA_DAVANTI) < almeno or not _si_corre(dove, suo):
				continue
			var fianco := verso.cross(Vector3.UP) * STRADA_LARGA
			await _respiro()
			var muro := PhysicsRayQueryParameters3D.create(occhi, occhi + verso * VISTA_LIBERA, Strati.SOLIDO, [_giocatore.get_rid()])
			if _si_corre(dove + fianco, suo) and _si_corre(dove - fianco, suo) and spazio.intersect_ray(muro).is_empty() \
					and _braccio_libero(spazio, occhi, verso) > Giocatore.BRACCIO_TERZA - 0.05 and not palo_in_mezzo(spazio, occhi, verso):
				var campo := quanto_campo(occhi, suo)
				if campo.y - 2.0 * campo.x - 0.5 * k > meglio:
					meglio = campo.y - 2.0 * campo.x - 0.5 * k
					migliore = suo
			if is_nan(di_ripiego):
				di_ripiego = suo
		if not is_nan(migliore):
			return migliore
		if not is_nan(di_ripiego):
			return di_ripiego
	return giro


## Quanti sguardi del ventaglio trovano un muro vicino, e a quanti metri si vede in media (al massimo quaranta).
func quanto_campo(occhi: Vector3, giro: float) -> Vector2:
	var fuori := Vector2.ZERO
	for k in SGUARDI:
		var urto := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(occhi,
				occhi + _davanti(giro + lerpf(-30.0, 30.0, float(k) / (SGUARDI - 1))) * 40.0, Strati.SOLIDO, [_giocatore.get_rid()]))
		var metri := 40.0 if urto.is_empty() else occhi.distance_to(urto["position"])
		fuori += Vector2(float(metri < MURO_VICINO), metri / SGUARDI)
	return fuori


static func _davanti(giro: float) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(giro))


func _si_corre(dove: Vector3, giro: float) -> bool:
	return Strada.quanto_si_corre(_giocatore, dove, _davanti(giro), STRADA_DAVANTI + 0.1) >= STRADA_DAVANTI + 0.1


## Dove si nasce: il piede della partenza, quaranta centimetri sopra il pavimento
## dichiarato, così nessuno compare mezzo dentro la moquette.
func _dove_partenza(quale: int) -> Vector3:
	var p: Dictionary = _pianta["partenze"][quale]
	return Vector3(float(p["dove"][0]), float(p["quota"]) + 0.4, float(p["dove"][1]))


func partenza() -> int:
	return _partenza


func pianta() -> Dictionary:
	return _pianta


## Quale mappa è questa (`Mappe`): la dice la sonda.
func mappa_aperta() -> String:
	return _mappa


func comandi() -> Comandi:
	return _comandi


func giocatore() -> Giocatore:
	return _giocatore


func nome_colore() -> String:
	return String(CANDIDATI[_candidato]["nome"])


func passa_al_colore_seguente() -> void:
	_cambia_colore()


func solo_sponde() -> bool:
	return _solo_sponde


func commuta_sponde() -> void:
	_solo_sponde = not _solo_sponde
	_applica_regola()
	_comandi.annuncia("SOLO LE SPONDE" if _solo_sponde else "RIMBALZA TUTTO")


func torna_al_poligono() -> void:
	get_tree().change_scene_to_file("res://scenes/poligono.tscn")


## Il dardo a 19 o a 24 m/s, per tutti: anche gli avversari sparano e schivano
## con la velocità del momento, così il confronto è alla pari.
func commuta_dardo() -> void:
	if is_equal_approx(Proiettile.velocita, Proiettile.VELOCITA_BASE):
		Proiettile.velocita = Proiettile.VELOCITA_VELOCE
	else:
		Proiettile.velocita = Proiettile.VELOCITA_BASE
	_scrivi_il_dardo()
	_comandi.annuncia("DARDO %d m/s" % int(round(Proiettile.velocita)))


func velocita_del_dardo() -> float:
	return Proiettile.velocita


func _scrivi_il_dardo() -> void:
	if _bottone_dardo != null:
		_bottone_dardo.text = "DARDO %d" % int(round(Proiettile.velocita))


func _process(delta: float) -> void:
	_sordina.passa(delta)
	_aggiorna_righe()
	_respiro_degli_anelli(delta)
	# Quello che si muove sempre (tappa 14): i palloni appesi, i festoni e il tifo.
	_tempo_vivo += delta
	Giocattolo.dondola(self, _tempo_vivo)
	Tribune.muovi(get_node_or_null("tribune"), _tempo_vivo, delta)
	if _festa_aperta:
		_muovi_la_festa(delta)
	if _momento > 0.0:
		_momento -= delta
		if _momento <= 0.0:
			_chiudi_il_momento()
	_prossimo_tabellone -= delta
	if _prossimo_tabellone <= 0.0:
		_prossimo_tabellone = 0.25
		_scrivi_il_tabellone()
	if _sfida and not _finita:
		# I corpi entrano anche durante il conto alla rovescia: i tre secondi del
		# fischio d'inizio servono anche a questo.
		if not _in_arrivo.is_empty():
			_fai_entrare_il_prossimo()
		elif _conto > 0.0:
			_scorre_il_conto(delta)
			if _il_mondo_c_e and not _gara and delta < FOTOGRAMMA_CORTO:
				_cerca_un_verso()
		else:
			_orologio += delta
			if _fuori > 0.0:
				_fuori -= delta
				if _fuori <= 0.0:
					_rientra(_giocatore)
				elif not _gara:
					_cerca_un_verso()
					for i in POSTI_A_FOTOGRAMMA:
						_misura_un_posto()
			_guarda_la_quiete()
			if _squadre != null:
				_squadre.pensa(delta)
			_scegli_i_bersagli(delta)
			_ridai_la_vita(delta)
			if _gara:
				_guarda_le_bandiere(delta)
			if not _finita:
				_scorre_il_tempo(delta)
				_guarda_la_classifica(delta)
				_di_quello_che_resta()
	if _modo_partita and _sfida and _squadre != null:
		_comandi.partita_a_squadre(tempo_scritto(), _squadre.punti, int(_concorrenti[0]["eliminazioni"]), quota_del_tempo())
		_comandi.mirino_su(_compagno_nel_mirino())
		_comandi.regola(_conto > 0.0 and not _finita)
	elif _modo_partita and _sfida:
		_comandi.modalita_partita(tempo_scritto(), maxi(posizione_mia(), 1), punteggi()[0],
				_bandiera_scritta(), quota_del_tempo(), _ultimi)
	if _comandi != null:
		_segui_la_tua_bandiera(delta)
		_segui_la_tua_palla()
		_guida_verso_la_palla(delta)
		_segui_il_punto_caldo(delta)
		_segui_i_consigli(delta)
	_segui_i_potenziamenti()
	for tasto in SCORCIATOIE:
		var giu := Input.is_physical_key_pressed(tasto)
		if giu and not bool(_tasti.get(tasto, false)):
			match String(SCORCIATOIE[tasto]):
				"colore": _cambia_colore()
				"sponde": commuta_sponde()
				"poligono": torna_al_poligono()
				"partenza": passa_alla_partenza_seguente()
				"sfida": commuta_sfida()
				"livello": cambia_livello()
				"dardo": commuta_dardo()
				"lancia": _lancia_la_tua()
		_tasti[tasto] = giu


## **Dove stanno le palle colorate**: sei, una per tipo (tappa 11, blocco B). Ognuna
## dove passano più strade nella sua ala — misurato coi 276 percorsi della rete di
## cammino fra tutti i punti di rinascita — a più di 6 m da partenze e rinascite, mai su
## una rampa (`ricerca-grezza/stato-2026-10-05/sfere-sei.png`, approvata da Ludovico il
## 05/10/2026). Ballatoio e terrazza nord-est sono i posti della tappa 8; chi va dove è
## scelta mia: i punti doppi nel posto più scomodo, il radar in alto, il fulmine al
## centro dove sono tutti, il turbo nel corridoio lungo.
##
## I posti stanno nella pianta (`sfere`) dal 06/10/2026: quando l'arena è cresciuta a
## 80 × 80 (blocco E) sono cresciuti con lei, come tutto il resto.
func sfere_della_pianta() -> Array:
	var posti := []
	for s in _pianta["sfere"]:
		posti.append({"tipo": String(s["tipo"]), "dove": Vector3(float(s["dove"][0]),
				float(s["quota"]), float(s["dove"][1]))})
	return posti

## Quando un avversario prende una palla si annuncia solo se ti tocca da vicino: i
## punti doppi e il ladro pesano sui tuoi punti, il fulmine ti rallenta. Fantasma e
## radar restano zitti: sono armi di nascosto.
##
## Il FULMINE rallenta anche te: sta al centro, con quello che ti riguarda. Gli altri due sono notizie
## degli altri, piccole e di lato (tappa 20, C1).
const ANNUNCI_ALTRUI := {"doppio": "%s ha i punti doppi", "ladro": "%s ruba i punti"}


## Chi può raccogliere una palla colorata: tutti i corpi in campo durante la partita.
func _corpi_in_campo() -> Array:
	var fuori := []
	if not _sfida or _finita or _conto > 0.0:
		return fuori
	for riga in _concorrenti:
		var corpo: Node3D = riga["corpo"]
		if corpo != null and is_instance_valid(corpo) and _in_gioco(riga):
			fuori.append(corpo)
	return fuori


## Chi si può inseguire, colpire, e può raccogliere qualcosa: non tu mentre sei fuori, né chi è già
## arrivato in fondo alla gara.
func _in_gioco(riga: Dictionary) -> bool:
	return int(riga.get("arrivo", 0)) == 0 and not (_fuori > 0.0 and riga["corpo"] == _giocatore)


func _su_potenziamento_preso(chi: Node3D, tipo: String) -> void:
	var dati: Dictionary = Potenziamenti.TIPI[tipo]
	if tipo == "fantasma":
		# Chi ti stava puntando ti perde adesso, non alla prossima riscelta.
		for bot in avversari():
			if bot.bersaglio == chi:
				bot.punta_a(_chi_attaccare(bot))
	if chi == _giocatore:
		_sfide.potenziamenti += 1
		# I punti doppi presi da te sono una parola grande: sotto si dice che cosa fanno.
		_comandi.annuncia(String(dati["nome"]) + "!", "Ogni colpo vale il doppio" if tipo == "doppio" else "")
		Suoni.potenziamento(true)
	else:
		Suoni.potenziamento(false)
		var riga := _riga_di(chi)
		if riga < 0:
			return
		if tipo == "fulmine" and _stessa_squadra(chi, _giocatore):
			return      # non ti rallenta
		if tipo == "fulmine" and _cartello_del_colpo <= 0.0:
			_comandi.annuncia("%s TI HA RALLENTATO" % String(_concorrenti[riga]["nome"]))
		elif ANNUNCI_ALTRUI.has(tipo):
			_comandi.notizia(String(ANNUNCI_ALTRUI[tipo]) % Esito.nome(String(_concorrenti[riga]["nome"])))


func _su_potenziamento_finito(chi: Node3D, _tipo: String) -> void:
	if chi == _giocatore:
		Suoni.potenziamento_finito()


## Quello che dei tuoi potenziamenti vale per te: i punti doppi nell'etichetta del colpo
## e, col RADAR, le sagome di tutti gli avversari attraverso i muri. Si guarda a ogni
## fotogramma cosa hai, invece di accendere e spegnere: così a partita chiusa o rifatta
## a metà non resta acceso niente (fino al 05/10/2026 i punti doppi restavano, se si
## chiudeva la partita prima che scadessero).
func _segui_i_potenziamenti() -> void:
	if _potenziamenti == null or _giocatore == null or _comandi == null:
		return
	_giocatore.moltiplicatore_punti = 2 if _potenziamenti.ha(_giocatore, "doppio") else 1
	var radar := _sfida and not _finita and _potenziamenti.ha(_giocatore, "radar")
	if radar != _radar_acceso:
		_radar_acceso = radar
		for bot in avversari():
			if bot.corpo() != null and not bot.con_te:
				bot.corpo().radar(radar, Potenziamenti.TIPI["radar"]["colore"])
	# Le pillole sotto il cronometro: tutti quelli che hai, con quanto ti resta.
	var voci: Array = []
	# Prima quello che ti hanno fatto gli altri: «ti ha rallentato» passava, e non si sapeva per quanto (tappa 20, passo D).
	# Ai piedi, finché dura, c'è l'anello del FULMINE.
	var rallentato := _potenziamenti.rallentato(_giocatore) if _sfida and not _finita else 0.0
	_potenziamenti.segna_il_rallentato(_giocatore, rallentato > 0.0)
	if rallentato > 0.0:
		voci.append({"testo": "Rallentato %d" % int(ceil(rallentato)), "colore": Potenziamenti.TIPI["fulmine"]["colore"]})
	for tipo in Potenziamenti.TIPI:
		var resto := _potenziamenti.resto(_giocatore, tipo)
		if resto > 0.0:
			var dati: Dictionary = Potenziamenti.TIPI[tipo]
			voci.append({"testo": "%s %d" % [Esito.nome(String(dati["nome"])), int(ceil(resto))],
					"colore": dati["colore"]})
	_comandi.potenziamenti(voci)


## Il tabellone sopra il catino: durante la partita il tempo e chi comanda, a
## partita finita chi ha vinto, fuori dalla partita il nome del gioco.
func _scrivi_il_tabellone() -> void:
	var tribune := get_node_or_null("tribune")
	if not _sfida:
		Vestizione.aggiorna_tabellone(_tabellone, Visiera.nome(), "ARENA")
		Tribune.scrivi(tribune, Visiera.nome(), [])
		return
	var righe := classifica()
	# I tabelloni grandi delle tribune (tappa 14): la modalità, il tempo e i primi tre.
	# In testa la modalità e basta: il tempo sta già nel cronometro in alto, e scritto
	# anche qui, a un dito da lui, sembrava un pezzo dei comandi.
	Tribune.scrivi(tribune, "FINE" if _finita else String(Modalita.NOMI[modalita()]), righe)
	# Quello dello STADIO, nelle mappe a posti (`Vestito`).
	Tribune.scrivi(get_node_or_null("tabelloni"), "", righe)
	if _tabellone == null:
		return
	var capo := "" if righe.is_empty() else "1° %s %s" % [String(righe[0]["nome"]),
			Comandi.valore_di(righe[0])]
	if _finita:
		Vestizione.aggiorna_tabellone(_tabellone, "FINE",
				"" if righe.is_empty() else "VINCE %s" % String(righe[0]["nome"]))
	else:
		Vestizione.aggiorna_tabellone(_tabellone, tempo_scritto(), capo)


# ------------------------------------------------------------- il cronometro

## **Il fischio d'inizio.** Tre numeri e un via, uno al secondo, con il bip. Chi
## gioca può girarsi e guardare dov'è finito, ma nessuno spara sul serio: prima
## del via i colpi non fanno punti e gli avversari non hanno un bersaglio.
func _scorre_il_conto(delta: float) -> void:
	var prima := int(ceil(_conto))
	_conto -= delta
	var adesso := int(ceil(_conto))
	if adesso != prima and adesso > 0:
		_comandi.fischio("%d" % adesso)
		Suoni.conto(adesso)
	if _conto <= 0.0:
		_conto = 0.0
		_via()


func _via() -> void:
	_giocatore.alla_partenza = false
	if not _gara:
		_giocatore.proteggi(PROTEZIONE_TUA)
	_comandi.fischio("VIA!")
	Pacchetto.segna("via")
	Suoni.via()
	_prossima_riscelta = RISCELTA
	_turno_riscelta = 0
	for bot in avversari():
		bot.punta_a(_chi_attaccare(bot))
		if _squadre != null:
			bot.proteggi(PROTEZIONE_TUA)
	for i in _concorrenti.size():
		_dai_il_traguardo(i)
		var corpo: Node3D = _concorrenti[i]["corpo"]
		if _gara and corpo != null and is_instance_valid(corpo) and corpo.has_method("proteggi"):
			corpo.call("proteggi", PARTENZA_PROTETTA)


## Il tempo che scende. Finito, finisce la partita: è l'unico modo in cui una
## partita dell'arena può finire, dalla decisione 19.
func _scorre_il_tempo(delta: float) -> void:
	_tempo = maxf(_tempo - delta, 0.0)
	if not _ultimi and _avvisi_dati < AVVISI_TEMPO.size() \
			and _tempo <= float(AVVISI_TEMPO[_avvisi_dati]["quando"]):
		_comandi.annuncia(String(AVVISI_TEMPO[_avvisi_dati]["cosa"]))
		# L'ultimo minuto si sente: l'annunciatore, e la musica che cambia passo.
		if _avvisi_dati == 0:
			Suoni.ultimo_minuto()
		_avvisi_dati += 1
	if _tempo <= 0.0:
		_finisci_la_partita(_ultimi, "TEMPO SCADUTO")


## Il cronometro come si legge: minuti e secondi. Durante il conto alla rovescia
## segna la durata piena — la partita non è ancora cominciata.
func tempo_scritto() -> String:
	var quanto := int(ceil(_durata if _conto > 0.0 else _tempo))
	return "%d:%02d" % [quanto / 60, quanto % 60]


func tempo_rimasto() -> float:
	return _tempo


## Quanta partita resta, da uno a zero: la doppia riga sotto l'orologio. Negli ultimi venti secondi della
## gara riparte piena.
func quota_del_tempo() -> float:
	if _conto > 0.0:
		return 1.0
	return clampf(_tempo / (ULTIMI if _ultimi else _durata), 0.0, 1.0)


## Gli ultimi venti secondi della gara, da quando arriva il primo.
func agli_ultimi() -> bool:
	return _ultimi


## Sei fuori, e rientri fra poco.
func fuori() -> bool:
	return _fuori > 0.0


## Sei arrivato e guardi arrivare gli altri.
func guarda_gli_arrivi() -> bool:
	return _guardo


func conto_alla_rovescia() -> float:
	return _conto


## Quanto dura una partita. I collaudi la abbassano: aspettare tre minuti veri
## per sapere se il cronometro chiude non dimostra niente di più.
func imposta_durata(secondi: float) -> void:
	_durata = maxf(secondi, 1.0)


## «SEI PRIMO!» e «NON SEI PIÙ PRIMO»: gli annunci che tengono dentro. Uno ogni
## tre secondi al massimo, o in mischia diventano una mitragliata.
##
## **«NON SEI PIÙ PRIMO» solo quando perdi il primo posto, e mai da zero** (tappa 12, F1,
## approvata il 10/11/2026). Partiva a ogni posizione persa: all'inizio dello scontro erano
## sei cartelli in venticinque secondi, e la posizione si legge già nel riquadro in alto. A
## zero punti (in gara a zero bandiere) si è primi solo per l'ordine delle partenze, e perdere
## quel posto non è una notizia.
func _guarda_la_classifica(delta: float) -> void:
	_attesa_annuncio = maxf(_attesa_annuncio - delta, 0.0)
	_cartello_del_colpo = maxf(_cartello_del_colpo - delta, 0.0)
	# Quando il primo è arrivato il posto lo dice il traguardo; e mentre si è fuori parla quello.
	if _ultimi or _fuori > 0.0 or _squadre != null:
		return
	var adesso := posizione_mia()
	if adesso <= 0 or adesso == _posizione_annunciata or _attesa_annuncio > 0.0:
		return
	if _posizione_annunciata > 0:
		var da_zero := (_bandiere_di(_giocatore) if _gara else int(punteggi()[0])) == 0
		if adesso == 1:
			_comandi.annuncia("SEI PRIMO!", "" if _gara else "%d PUNTI" % int(punteggi()[0]))
		elif _posizione_annunciata == 1 and not da_zero:
			_comandi.annuncia("NON SEI PIÙ PRIMO")
	_posizione_annunciata = adesso
	_attesa_annuncio = ATTESA_ANNUNCIO


# ------------------------------------------------------------------ la partita

## L'interruttore. Acceso: entrano i cinque avversari, i bersagli si fanno da
## parte e i punteggi ripartono da zero. Spento: l'arena torna il posto in cui si
## gira per guardarla.
func commuta_sfida() -> void:
	if _sfida:
		chiudi_sfida()
	else:
		avvia_sfida()


## **La partita a sei.** Uno per partenza: tu dove sei, i cinque avversari sulle
## altre cinque. Nessuno avanza e nessuno nasce addosso a un altro — è la ragione
## per cui la pianta ne ha sei, e viene dal 1999 (`RICERCA-ORIGINALE.md` § 2).
##
## Tutti contro tutti, non a squadre: le squadre nell'originale esistevano solo
## nei menù di rete, e la carriera non le usava mai. Qui vuol dire che **anche i
## colpi fra avversari valgono punti**, e senza quello gli altri quattro sarebbero
## arredamento intorno al duello di sempre.
func avvia_sfida() -> void:
	_sciogli_la_festa()
	_ferma_chi_gioca(false)
	_sfida = true
	_finita = false
	_gara = _modalita == Modalita.GARA
	_palla = _modalita == Modalita.PALLA
	_dorata_in_campo = false
	_chiusa_dalla_dorata = false
	_tempo = _durata
	_conto = CONTO_INIZIALE
	_giocatore.alla_partenza = true
	AltoLivello.completa()
	_avvisi_dati = 0
	_posizione_annunciata = 0
	_attesa_annuncio = 0.0
	_orologio = 0.0
	_ultimi = false
	_arrivati = 0
	_dorata_di = ""
	_da_dire.clear()
	_tiri = 0
	_a_segno = 0
	_presi = 0
	_schivate = 0
	_uscite = 0
	_pillole_prese = 0
	_sfide = Sfide.new()
	_pillole.svuota()
	_fuori_ordine = -1
	_attesa_fuori_ordine = 0.0
	_comandi.chiudi_la_fine()
	_comandi.senza_punti = _gara
	# I posti dove si va a cercare chi non si trova: le sei partenze.
	var ronda: Array[Vector3] = []
	for i in int(_pianta["partenze"].size()):
		ronda.append(_dove_partenza(i))
	Avversario.a_posti = Posti.e_a_posti(_pianta)
	if Avversario.a_posti:
		ronda.assign(_rinascite.map(func(r: Dictionary) -> Vector3: return r["dove"]))
		for s: Dictionary in sfere_della_pianta():
			ronda.append((s["dove"] as Vector3) + Vector3(0, 0.4, 0))
	Avversario.punti_di_ronda = ronda
	var a_squadre := _modalita == Modalita.SQUADRE and Mappe.a_squadre(_mappa)
	Avversario.giro = Squadre.GIRO if a_squadre else Mappe.dati(_mappa).get("giro", {})
	Avversario.posti_di_ronda.clear()
	if not Avversario.giro.is_empty():
		for dove in ronda:
			Avversario.posti_di_ronda.append({"dove": dove, "zona": Posti.posto_di(_pianta, dove)
					if Avversario.giro.has("pesi") else _zona_della_pianta(dove)})
	for bersaglio in _bersagli:
		bersaglio.metti_in_pausa(true)

	_svuota_il_campo()
	_squadre = Squadre.new(self, _concorrenti, float(Mappe.dati(_mappa)["squadre"]["confine"])) if a_squadre else null
	_giocatore.amici = []
	_comandi.a_squadre(a_squadre)
	_bandiere.mostra(_gara)
	_bandiere.segna(0)
	var griglia := _bandiere.griglia()
	if _gara:
		_mettiti_in_griglia(POSTO_TUO)
	else:
		_mettiti_alla_partenza(_partenza)
	_potenziamenti.escludi(FUORI_GARA if _gara else Squadre.FUORI_DI_QUI if a_squadre else [])
	_potenziamenti.riparti()
	for bonus in _bonus:
		bonus.metti_da_parte(_gara or a_squadre)
		if not _gara and not a_squadre:
			# Il tempo parte dal VIA, non dal fischio: il conto alla rovescia si aggiunge.
			bonus.accendi_fra(_conto + bonus.spento_per * PRIMA_ACCENSIONE_BONUS)
	_palle.mostra(_palla)
	if _palloni != null:
		_palloni.togli(_palla)
	_guida.riparti()
	_strada.spegni()
	_consigli.riparti(_modalita)
	_quiete = _modo_partita and _in_duello() and _consigli.in_apertura() and not Preferenze.visto(PRIMA_PARTITA)
	_saltato = false
	_ha_mirato = false
	_di_sponda = false
	_bersagli_presi = 0
	_colpito_alle = -100.0
	_corso = 0.0
	_girato = 0.0
	_senza_arancio = 0.0
	_dov_ero = Vector3.INF
	_comandi.consiglia("")
	# Quello che si diceva alla fine della partita di prima è finito con lei.
	_comandi.annuncia("")
	_comandi.notizia("")
	if _palla:
		_palle.riparti()
	_concorrenti.append({"nome": "TU", "corpo": _giocatore, "punti": 0, "bandiere": 0,
			"quando": 0.0, "posto": POSTO_TUO, "colpito": 0, "segnate": [], "gol": 0,
			"punti_palle": 0, "vita": float(COLPI_PER_USCIRE), "senza_colpi": 0.0, "eliminazioni": 0, "a_segno": 0, "tiri": 0,
			"arrivo": 0, "tempo": 0.0, "squadra": 0 if a_squadre else -1, "uscite": 0})
	_mostra_la_vita(0)

	# **Entrano uno per fotogramma.** Costruire un corpo — mesh, materiali, i due
	# gusci del contorno — costa tredici millesimi di secondo, e cinque tutti
	# insieme facevano un fotogramma da sessantatré: un inciampo netto proprio nel
	# momento in cui si preme SFIDA (misurato il 27/08/2026). Distribuiti, nessun
	# fotogramma supera i venti, e in un decimo di secondo ci sono tutti.
	# In gara si parte tutti dalla griglia, raggruppati come nel 1999; nello scontro uno
	# per partenza.
	var quante := int(_pianta["partenze"].size())
	var nomi := nomi_per(_mappa)
	var quanti := mini(nomi.size(), quante - 1)
	var posti_liberi: Array[int] = []
	for p in griglia.size():
		if p != POSTO_TUO:
			posti_liberi.append(p)
	_in_arrivo.clear()
	_rivale = null
	# A SQUADRE ognuno parte coi suoi: chi gioca ha il primo dei posti blu.
	var prossimo := [1, Modalita.PER_SQUADRA]
	for i in quanti:
		var posto := posti_liberi[i % posti_liberi.size()]
		_concorrenti.append({"nome": String(nomi[i]), "corpo": null, "punti": 0, "bandiere": 0,
				"quando": 0.0, "posto": posto, "colpito": 0, "segnate": [], "gol": 0,
				"punti_palle": 0, "vita": float(COLPI_PER_USCIRE), "senza_colpi": 0.0, "eliminazioni": 0, "a_segno": 0, "tiri": 0,
				"arrivo": 0, "tempo": 0.0, "squadra": Corpo.squadra_di(String(nomi[i])) if a_squadre else -1, "uscite": 0})
		var dove := _dove_partenza((_partenza + 1 + i) % quante)
		if a_squadre:
			var quale := Corpo.squadra_di(String(nomi[i]))
			dove = _dove_partenza(prossimo[quale])
			prossimo[quale] += 1
		if _gara:
			dove = griglia[posto] + Vector3(0, 0.4, 0)
		_in_arrivo.append({"riga": _concorrenti.size() - 1, "dove": dove})
	# Nemmeno il primo nasce adesso: il fotogramma in cui si preme il pulsante ha
	# già da fare — i bersagli che si fanno da parte, il giocatore che va alla
	# partenza, la classifica che si accende — e sommarci un corpo lo portava a
	# quarantacinque millesimi. Il primo entra al fotogramma dopo, e la partita
	# comincia lo stesso: nessuno spara nei primi otto centesimi di secondo.

	_prossima_riscelta = RISCELTA
	_turno_riscelta = 0
	_comandi.fischio("%d" % int(ceil(_conto)))
	Suoni.conto(int(ceil(_conto)))
	# La partita ha la sua musica e il suo pubblico: si accendono col fischio.
	Suoni.musica("musica_partita")
	Suoni.folla(true)
	_sonda.parti()
	_aggiorna_la_classifica()
	_comandi.scrivi_sfida("CHIUDI")
	if not _modo_partita:
		_comandi.annuncia("%s %s" % ["GARA" if _gara else "PARTITA",
				String(Avversario.TARATURE[_livello]["nome"]).to_upper()])


## Gli avversari di una mappa, coi loro nomi: cinque, dove non è detto altro. Chi ha il personaggio scelto da chi gioca lascia il posto a STELLA.
static func nomi_per(mappa_: String) -> Array:
	var tutti := NOMI + NOMI_IN_PIU + NOMI_DEI_DODICI
	if not Mappe.a_squadre(mappa_):
		var mio := Corpo.scelto(mappa_)
		return tutti.slice(0, Mappe.in_campo(mappa_) - 1).map(func(nome: String) -> String: return Corpo.STELLA if nome == mio else nome)
	var restano := [Modalita.PER_SQUADRA - 1, Modalita.PER_SQUADRA]
	return tutti.filter(func(nome: String) -> bool:
		restano[Corpo.squadra_di(nome)] -= 1
		return restano[Corpo.squadra_di(nome)] >= 0)


## I corpi che servono in quella mappa: il tuo, quelli degli avversari, e «TU», che colora il lanciadardi di tutti.
static func corpi_in_campo(mappa_: String) -> Array:
	return ["TU", Corpo.scelto(mappa_)] + nomi_per(mappa_).map(Corpo.corpo_di)


## Uno solo per fotogramma, finché la coda non è vuota. Il bersaglio se lo
## sceglie appena entrato: chi arriva per ultimo trova gli altri già in campo, e
## chi era già dentro lo aggiusta al suo turno di riscelta.
func _fai_entrare_il_prossimo() -> void:
	if _in_arrivo.is_empty():
		return
	var chi: Dictionary = _in_arrivo.pop_front()
	# Il nome è anche la faccia: ogni concorrente ha il suo corpo (`Corpo.PERSONAGGI`).
	var bot := Avversario.crea(self, chi["dove"], _livello,
			String(_concorrenti[int(chi["riga"])]["nome"]), int(_concorrenti[int(chi["riga"])]["squadra"]), _in_duello())
	# **Cerca, non sa** (blocco C): nella partita a sei l'avversario ti vede, ti
	# ricorda o ti cerca. Nel poligono e nell'angolo resta lo sparring partner
	# che ti sta addosso, che è quello che serve là.
	bot.caccia = true
	bot.preso_da.connect(_su_colpo_valido.bind(bot))
	_concorrenti[int(chi["riga"])]["corpo"] = bot
	_mostra_la_vita(int(chi["riga"]))
	if _squadre != null:
		# Si guarda verso il campo, come chi gioca; e quando ci sono tutti si sa chi sono i propri.
		bot.rotation.y = deg_to_rad(-90.0 if bot.con_te else 90.0)
		if _in_arrivo.is_empty():
			_squadre.schiera()
			_comandi.segui_i_compagni(avversari().filter(func(b: Avversario) -> bool: return b.con_te), avversari().filter(func(b: Avversario) -> bool: return not b.con_te))
	if _gara:
		# In griglia si guarda la prima bandiera, come chi gioca.
		bot.rotation.y = deg_to_rad(Bandiere.giro_verso(bot.global_position, _bandiere.dove(0)))
	# Prima del via non attacca nessuno: entra, si guarda intorno e aspetta.
	if _conto <= 0.0:
		bot.punta_a(_chi_attaccare(bot))
		_dai_il_traguardo(int(chi["riga"]))
	_aggiorna_la_classifica()


func chiudi_sfida() -> void:
	_sciogli_la_festa()
	_ferma_chi_gioca(false)
	_sonda.fermati("chiusa")
	Suoni.ferma_la_musica()
	Suoni.folla(false)
	_sfida = false
	_finita = false
	_giocatore.alla_partenza = false
	_in_arrivo.clear()
	_svuota_il_campo()
	_pillole.svuota()
	_spegni_la_vita()
	if _squadre != null:
		_squadre = null
		_giocatore.amici = []
		_comandi.a_squadre(false)
		_potenziamenti.escludi([])
		_potenziamenti.riparti()
	for bersaglio in _bersagli:
		bersaglio.metti_in_pausa(false)
	# Chiusa una partita i bersagli bonus tornano accesi: quelli che la gara aveva messo da
	# parte, e quelli spenti al via (A1) o presi, che nel banco di prova stanno accesi.
	for bonus in _bonus:
		bonus.metti_da_parte(false)
	# Chiusa una gara l'arena torna com'era: bandiere spente, e le sfere che la gara aveva
	# messo da parte di nuovo al loro posto.
	if _gara:
		_gara = false
		_comandi.senza_punti = false
		_bandiere.mostra(false)
		_potenziamenti.escludi([])
		_potenziamenti.riparti()
	# E chiusa una PALLA, via porte e palle.
	if _palla:
		_palla = false
		_palle.mostra(false)
		if _palloni != null:
			_palloni.togli(false)
		_comandi.lancia(false)
		_arco.nascondi()
	_comandi.spegni_la_classifica()
	_comandi.chiudi_la_fine()
	_comandi.scrivi_sfida("SFIDA")
	_comandi.annuncia("ARENA")


## Manda via chi è in campo. Il bersaglio si toglie **prima** di liberare il
## corpo: un avversario che se ne va mentre gli altri lo stanno inseguendo
## lascerebbe in giro riferimenti a un nodo che non c'è più.
func _svuota_il_campo() -> void:
	for riga in _concorrenti:
		var corpo: Node3D = riga["corpo"]
		if corpo is Avversario and is_instance_valid(corpo):
			(corpo as Avversario).bersaglio = null
			corpo.queue_free()
	_concorrenti.clear()


## Il livello si cambia dentro la partita: i tre si confrontano col pollice nello
## stesso posto, non leggendo una tabella. Vale per tutti e cinque insieme —
## avversari di livelli diversi nella stessa partita non direbbero niente su
## nessuno dei tre.
func cambia_livello() -> void:
	_livello = (_livello + 1) % Avversario.TARATURE.size()
	for bot in avversari():
		bot.imposta_livello(_livello)
	_comandi.annuncia(String(Avversario.TARATURE[_livello]["nome"]).to_upper())


func in_sfida() -> bool:
	return _sfida


## Il primo degli avversari. Resta per chi ne guarda **uno** — i collaudi della
## tappa 2 e gli attrezzi degli scatti, che di corpi ne vogliono uno solo.
func avversario() -> Avversario:
	for bot in avversari():
		return bot
	return null


## Tutti gli avversari vivi, in ordine di entrata.
func avversari() -> Array[Avversario]:
	var elenco: Array[Avversario] = []
	for riga in _concorrenti:
		var corpo: Node3D = riga["corpo"]
		if corpo is Avversario and is_instance_valid(corpo):
			elenco.append(corpo as Avversario)
	return elenco


## I tuoi punti e quelli del migliore fra gli avversari. Serve a chi vuole sapere
## come sta andando senza leggere tutta la classifica.
func punteggi() -> Array:
	var miei := 0
	var loro := 0
	for riga in _concorrenti:
		var punti := int(riga["punti"])
		if riga["corpo"] == _giocatore:
			miei = punti
		else:
			loro = maxi(loro, punti)
	return [miei, loro]


## La classifica: `{"nome", "punti", "tu"}`, dal primo all'ultimo. A pari punti
## passa chi ne ha eliminati di più (Ludovico, 2/01/2027), e a pari anche di quelli
## chi è entrato prima, che è l'ordine delle partenze: senza un'ultima chiave l'ordinamento potrebbe cambiare da solo fra un fotogramma e
## l'altro, e la classifica ballerebbe senza motivo.
##
## **In gara** (tappa 11, blocco D1) conta le bandiere, e a pari bandiere passa chi l'ha
## toccata prima; la riga dice «3 su 7» al posto dei punti. Dal momento in cui arriva il primo
## (`ULTIMI`) chi è arrivato sta davanti, in ordine d'arrivo e col suo tempo, e a pari bandiere passa
## chi è più vicino alla prossima: la classifica che si vede correre è già quella finale.
func classifica() -> Array:
	var righe: Array = []
	for i in _concorrenti.size():
		var riga: Dictionary = _concorrenti[i]
		righe.append({
			"nome": String(riga["nome"]),
			"punti": int(riga["punti"]),
			"tu": riga["corpo"] == _giocatore,
			"ordine": i,
			"eliminazioni": int(riga.get("eliminazioni", 0)),
			"colpi": int(riga.get("a_segno", 0)),
			"tiri": int(riga.get("tiri", 0)),
			"gol": int(riga.get("gol", 0)),
		})
		if _palla:
			righe[i]["cerca_la_dorata"] = _ha_tutti_i_colori(riga)
		if _gara:
			var arrivo := int(riga.get("arrivo", 0))
			righe[i]["bandiere"] = int(riga["bandiere"])
			righe[i]["quando"] = float(riga["quando"])
			righe[i]["arrivo"] = arrivo
			righe[i]["tempo"] = float(riga.get("tempo", 0.0))
			righe[i]["manca"] = _quanto_manca(riga) if _ultimi else 0.0
			righe[i]["testo"] = Esito.tempo(righe[i]["tempo"]).get_slice(",", 0) if arrivo > 0 \
					else "%d su %d" % [int(riga["bandiere"]), _bandiere.quante()]
	var gara := _gara
	righe.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if gara:
			if int(a["arrivo"]) != int(b["arrivo"]):
				return int(b["arrivo"]) == 0 or (int(a["arrivo"]) > 0 and int(a["arrivo"]) < int(b["arrivo"]))
			if int(a["bandiere"]) != int(b["bandiere"]):
				return int(a["bandiere"]) > int(b["bandiere"])
			if float(a["manca"]) != float(b["manca"]):
				return float(a["manca"]) < float(b["manca"])
			if int(a["bandiere"]) > 0 and float(a["quando"]) != float(b["quando"]):
				return float(a["quando"]) < float(b["quando"])
		elif _squadre != null and int(a["eliminazioni"]) != int(b["eliminazioni"]):
			return int(a["eliminazioni"]) > int(b["eliminazioni"])
		elif int(a["punti"]) != int(b["punti"]):
			return int(a["punti"]) > int(b["punti"])
		elif int(a["eliminazioni"]) != int(b["eliminazioni"]):
			return int(a["eliminazioni"]) > int(b["eliminazioni"])
		return int(a["ordine"]) < int(b["ordine"]))
	for i in righe.size():
		righe[i]["posizione"] = i + 1
	return righe


## Quanti metri mancano, in linea d'aria, alla prossima bandiera di un concorrente.
func _quanto_manca(riga: Dictionary) -> float:
	var corpo: Variant = riga["corpo"]
	var prossima := int(riga["bandiere"])
	if prossima >= _bandiere.quante() or not is_instance_valid(corpo):
		return 0.0
	return (corpo as Node3D).global_position.distance_to(_bandiere.dove(prossima))


## Quella che si vede in partita: **tre righe, e la tua c'è sempre** (tappa 20, C1): le prime tre, o le
## prime due e te. A partita finita si mostrano tutte: l'ordine d'arrivo è la cosa per cui si è giocato. Nella PALLA chi ha
## tutti i colori si vede sempre: se segna la dorata è finita.
func classifica_da_mostrare() -> Array:
	if _squadre != null:
		return []       # al suo posto c'è il punteggio delle due squadre
	var righe := classifica()
	if _finita or righe.size() <= PODIO:
		return righe
	var corte := righe.slice(0, PODIO)
	for riga in righe:
		if bool(riga["tu"]) and int(riga["posizione"]) > PODIO:
			corte[PODIO - 1] = riga
	for riga in righe.slice(PODIO - 1):
		if bool(riga.get("cerca_la_dorata", false)) and not corte.has(riga):
			# Al posto dell'ultimo che non sei tu.
			corte[PODIO - 2 if bool(corte[PODIO - 1]["tu"]) else PODIO - 1] = riga
			break
	corte.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["posizione"]) < int(b["posizione"]))
	return corte


## In che posizione stai. È il numero che in partita si guarda per primo.
func posizione_mia() -> int:
	var righe := classifica()
	for i in righe.size():
		if bool(righe[i]["tu"]):
			return i + 1
	return 0


func _aggiorna_la_classifica() -> void:
	if _comandi != null:
		_comandi.classifica(classifica_da_mostrare())
	# Il tabellone e l'elenco dicono la stessa cosa nello stesso momento (tappa 14), e
	# quando i punti cambiano il pubblico delle tribune salta.
	_scrivi_il_tabellone()
	if _sfida and not _finita:
		Tribune.tifa(get_node_or_null("tribune"))


# ------------------------------------------------------------- chi attacca chi

## **A turno, uno per volta.** Ogni avversario si guarda intorno ogni sei decimi
## di secondo, ma non tutti nello stesso fotogramma: il turno gira, e in un
## fotogramma si paga un giro di raggi solo, non cinque.
func _scegli_i_bersagli(delta: float) -> void:
	if not _in_arrivo.is_empty():
		_fai_entrare_il_prossimo()
		return
	var quanti := _concorrenti.size() - 1
	if quanti <= 0:
		return
	if Avversario.a_posti and _squadre == null and not _quiete:
		_non_lasciarlo_solo(delta)
	_prossima_riscelta -= delta
	if _prossima_riscelta > 0.0:
		return
	_prossima_riscelta = RISCELTA / float(quanti)
	_turno_riscelta = (_turno_riscelta + 1) % quanti
	var corpo: Node3D = _concorrenti[_turno_riscelta + 1]["corpo"]
	if corpo is Avversario and is_instance_valid(corpo):
		var bot := corpo as Avversario
		bot.punta_a(_chi_attaccare(bot))
		bot.bonus = _bonus_per(bot)
		if _palla:
			_gioca_la_palla(bot)


## **In una mappa a posti chi gioca non resta solo** (tappa 17, blocco B, 25/12/2026). In sei su un terzo
## di spazio in più, chi se ne va in cima alla TORRE poteva restare dieci secondi senza incontrare
## nessuno. Appena un secondo passa senza un avversario vicino o davanti, due girano la loro ronda
## verso di lui: uno dov'è adesso, l'altro dove sarà fra poco — chi gioca corre quanto loro, e chi gli
## viene solo dietro non lo raggiunge mai (sedici secondi con due avversari venti metri alle spalle).
## Vanno quelli che hanno meno strada, e finché non arrivano non si fermano con altri. Gli capitano
## addosso come chiunque passi di lì, e finché non lo vedono non lo attaccano.
const VICINO := 15.0
const IN_VISTA := 25.0
const FRA_QUANTO := 3.0
var _solo_da := 0.0


## In che zona sta un punto: il posto, e il pavimento su cui poggia («PIAZZA, il ballatoio»).
func _zona_della_pianta(dove: Vector3) -> String:
	var fuori := Posti.posto_di(_pianta, dove)
	for z: Dictionary in _pianta["zone"]:
		if absf(float(z["quota"]) - dove.y) < 0.9 and Geometry2D.is_point_in_polygon(Vector2(dove.x, dove.z), Posti.contorno(z["poligono"])):
			return "%s, %s" % [fuori, z["nome"]]
	return fuori


func _non_lasciarlo_solo(delta: float) -> void:
	# Una volta al secondo: sono cinque raggi.
	var prima := _solo_da
	_solo_da += delta
	if int(_solo_da) == int(prima):
		return
	for bot in avversari():
		var verso := bot.global_position - _giocatore.global_position
		# Alle spalle non conta: chi gioca non lo vede, e finché corre non se lo trova addosso.
		if verso.length() < VICINO or (verso.length() < IN_VISTA and _si_vedono(_giocatore, bot)
				and verso.normalized().dot(-_giocatore.global_transform.basis.z) > 0.6):
			_solo_da = 0.0
			return
	var rete := get_world_3d().navigation_map
	var qui := _giocatore.global_position
	var fra_poco := NavigationServer3D.map_get_closest_point(rete, qui
			+ Vector3(_giocatore.velocity.x, 0.0, _giocatore.velocity.z) * FRA_QUANTO)
	var liberi := avversari()
	for dove: Vector3 in [qui, fra_poco]:
		var chi: Avversario = null
		var meno := INF
		for bot in liberi:
			var strada := NavigationServer3D.map_get_path(rete, bot.global_position, dove, true)
			var metri := 0.0
			for i in range(1, strada.size()):
				metri += strada[i - 1].distance_to(strada[i])
			if metri < meno:
				meno = metri
				chi = bot
		if chi != null:
			chi.passa_di_qui(dove)
			liberi.erase(chi)


## Chi attaccare: **il più vicino che si vede**, e in mancanza di meglio il più
## vicino e basta — perché la rete di cammino sa portarcelo, e un avversario senza
## nessuno da cercare resterebbe fermo.
##
## Si controllano col raggio solo i tre più vicini: il quarto, in un'arena da
## ottanta metri, è dall'altra parte comunque.
##
## I potenziamenti (tappa 11, blocco B): **il FANTASMA non lo sceglie nessuno**, e chi
## ha **il RADAR** sa dove sono tutti — prende il più vicino, che lo veda o no.
##
## **In gara si tira solo a chi ha più bandiere** (tappa 12, B1, approvata il 10/11/2026).
## Prima si tirava al più vicino, con una preferenza leggera per chi stava davanti, e
## vinceva la vicinanza: chi correva davanti non prendeva un colpo, l'ultimo li prendeva
## tutti, e alla griglia, tutti a zero bandiere, ci si sparava addosso (blocco 0: 12 colpi
## su 13 presi da TU venivano da chi aveva le sue stesse bandiere). Adesso alla griglia
## non tira nessuno, l'ultimo non è il bersaglio di nessuno, il primo è il bersaglio di chi
## lo insegue, e chi ha colpito smette appena tocca la stessa bandiera. Senza nessuno
## davanti l'avversario corre alla sua bandiera e basta. Chi gioca tira a chi vuole.
##
## **Nella PALLA, a «facile», si tira solo a chi porta palle, entro dieci metri** (tappa 13,
## blocco B): è la stessa regola della gara portata alla palla — si ferma chi sta per
## segnare, e da vicino. Prima si tirava a chiunque e da ovunque: il pilota che spara finiva
## ultimo in tre partite su tre, colpito ogni 8-12 secondi; sei colpi su otto li prendeva
## senza palla in mano (colpi che non fermano nessuno, lo rimandavano solo alla rinascita), e
## con la sola prima regola i colpi arrivavano appena presa una palla, da tutti, 5 su 8 da
## 12-18 metri.
func _chi_attaccare(bot: Avversario) -> Node3D:
	if _squadre != null:
		return _squadre.chi_attaccare(bot)
	var altri: Array = []
	var mie := _bandiere_di(bot)
	var entro := float(Avversario.TARATURE[bot.livello()]["solo_chi_porta"])
	var solo_chi_porta := _palla and entro >= 0.0
	var ti_puntano := 0
	if _in_duello():
		for altro in avversari():
			ti_puntano += int(altro != bot and altro.bersaglio == _giocatore)
	for riga in _concorrenti:
		var corpo: Node3D = riga["corpo"]
		if corpo == null or corpo == bot or not is_instance_valid(corpo) or not _in_gioco(riga):
			continue
		if _potenziamenti.ha(corpo, "fantasma") or (_quiete and corpo == _giocatore):
			continue
		if _gara and int(riga.get("bandiere", 0)) <= mie:
			continue
		# Nello SCONTRO non ti saltano addosso tutti insieme (tappa 26): quanti, lo dice il livello.
		if corpo == _giocatore and ti_puntano >= int(Avversario.TARATURE[bot.livello()]["addosso_a_te"]):
			continue
		var quanto := bot.global_position.distance_to(corpo.global_position)
		if solo_chi_porta and (_palle.portate_da(corpo).is_empty() or quanto > entro):
			continue
		if _palla and not _palle.portate_da(corpo).is_empty():
			quanto *= PREFERENZA_PORTATORI
		altri.append({"corpo": corpo, "quanto": quanto})
	if altri.is_empty() or int(_concorrenti[_riga_di(bot)].get("arrivo", 0) if _riga_di(bot) >= 0 else 0) > 0:
		return null
	altri.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["quanto"]) < float(b["quanto"]))
	if _potenziamenti.ha(bot, "radar"):
		return altri[0]["corpo"] as Node3D

	var scelto: Node3D = null
	var quanto_scelto := 0.0
	for i in mini(CANDIDATI_VISTA, altri.size()):
		var corpo: Node3D = altri[i]["corpo"]
		if _si_vedono(bot, corpo):
			scelto = corpo
			quanto_scelto = float(altri[i]["quanto"])
			break
	if scelto == null:
		if bot.rivale and altri[0]["corpo"] == _giocatore and altri.size() > 1:
			return altri[1]["corpo"] as Node3D
		return altri[0]["corpo"] as Node3D

	# Chi ce l'ha già davanti se lo tiene, se non è molto più lontano di quello
	# nuovo: cambiare preda per mezzo metro vuol dire non attaccarne mai nessuno.
	var attuale := bot.bersaglio
	if attuale != null and is_instance_valid(attuale) and attuale != scelto \
			and not _potenziamenti.ha(attuale, "fantasma") \
			and altri.any(func(a: Dictionary) -> bool: return a["corpo"] == attuale) \
			and not (_gara and _bandiere_di(attuale) <= mie) \
			and not (solo_chi_porta and (_palle.portate_da(attuale).is_empty()
					or bot.global_position.distance_to(attuale.global_position) > entro)):
		var quanto := bot.global_position.distance_to(attuale.global_position)
		if quanto <= quanto_scelto * AFFEZIONE and _si_vedono(bot, attuale):
			return attuale
	return scelto


## Due corpi si vedono? Lo stesso raggio con cui l'avversario decide se ha la
## linea libera per sparare: i combattenti stanno su un altro strato, quindi non
## si fanno ombra a vicenda.
func _si_vedono(uno: Node3D, altro: Node3D) -> bool:
	var da := uno.global_position + Vector3(0, Avversario.ALTEZZA_PETTO, 0)
	var a := altro.global_position + Vector3(0, Avversario.ALTEZZA_PETTO, 0)
	var domanda := PhysicsRayQueryParameters3D.create(da, a, Strati.SOLIDO)
	return get_world_3d().direct_space_state.intersect_ray(domanda).is_empty()


# ------------------------------------------------------------------------ i punti

## **La partita è finita**, o perché è scaduto il tempo, o perché qualcuno ha preso il
## traguardo (la settima bandiera, la dorata in porta). Il campo si ferma, la classifica
## si apre tutta e sopra arriva il podio con RIGIOCA: è il momento per cui esiste la
## tappa 7, perché è lì che si vede se una partita ne chiama un'altra.
## `perche` è la parola grande del momento finale; vuota (chi salta gli arrivi della GARA), si va dritti alla classifica.
func _finisci_la_partita(per_traguardo := false, perche := "") -> void:
	if _finita:
		return
	_finita = true
	_da_dire.clear()
	# Il cronometro si azzera solo quando è lui a chiudere. Chi arriva al traguardo si tiene
	# il suo tempo sul quadrante, e il podio lo scrive: una gara chiusa con un minuto
	# d'avanzo, letta a 0:00, sembrava tempo scaduto — e il tempo, in una gara, è il
	# risultato (corretto il 25/10/2026).
	if not per_traguardo:
		_tempo = 0.0
	_sonda.fermati("traguardo")
	_pillole.svuota()
	_spegni_la_vita()
	_comandi.fuori({})
	_fuori = 0.0
	_giocatore.visible = true
	_potenziamenti.riparti()
	if _palla:
		_palle.ferma()
	for bot in avversari():
		bot.bersaglio = null
		bot.bonus = null
		bot.traguardo = Vector3.INF
	_aggiorna_la_classifica()
	_comandi.scrivi_sfida("ANCORA")
	var righe := classifica()
	var mia := posizione_mia()
	# **Sotto il riquadro finale niente si muove più** (tappa 20, C1): in GARA e nella PALLA ci si
	# muoveva ancora, coi tasti accesi.
	_ferma_chi_gioca(true)
	Suoni.fine_partita(_squadre.davanti() == Squadre.BLU if _squadre != null else mia == 1)
	var dati := _racconta_le_squadre(perche == "TEMPO SCADUTO") if _squadre != null else _racconta_la_fine(righe, maxi(mia, 1))
	# Dove ci sono le tribune lo scontro finisce con la festa, e la classifica arriva dopo.
	if _festa_possibile():
		_apri_la_festa(righe, maxi(mia, 1), dati)
		return
	for bot in avversari():
		bot.in_festa(true)
	if perche != "":
		_podio_in_attesa = dati
		_momento = MOMENTO
		_comandi.annuncia("")
		_comandi.festa(true)
		_comandi.parola(perche, Esito.che_squadra_ha_vinto(_squadre.davanti()) if _squadre != null else
				Esito.chi_ha_vinto(modalita(), righe, _dorata_di, _arrivati), MOMENTO, true)
		return
	_comandi.fine(dati)
	Suoni.folla(false)


## Finito il momento, la classifica.
func _chiudi_il_momento() -> void:
	_momento = 0.0
	_comandi.festa(false)
	_comandi.parola("")
	var attesa := _podio_in_attesa
	_podio_in_attesa = {}
	_comandi.fine(attesa)
	Suoni.folla(false)


## Chi gioca si ferma (partita finita, o appena arrivato in fondo), o torna alla sua camera e ai suoi
## comandi. Il corpo resta in campo e si vede.
func _ferma_chi_gioca(fermo: bool) -> void:
	if fermo:
		_giocatore.in_festa(true)
		return
	_fuori = 0.0
	_guardo = false
	if _comandi != null:
		_comandi.fuori({})
		_comandi.guarda_gli_arrivi(false)
	if _giocatore.is_physics_processing() and _giocatore.visible:
		return
	_giocatore.visible = true
	_giocatore.in_festa(false)
	_giocatore.set("_immunita", 0.0)
	_giocatore.camera().make_current()


## Tutto quello che dice la schermata finale: il posto, perché è finita, i sei coi loro conti, e le tre
## righe su di te coi record, che si salvano qui. Una partita da cui si esce prima non arriva qui.
func _racconta_la_fine(righe: Array, posto: int) -> Dictionary:
	var modo := modalita()
	var tabella: Array[Dictionary] = []
	for r: Dictionary in righe:
		var valore := "%d" % int(r["punti"])
		if _gara:
			valore = Esito.tempo(float(r["tempo"])) if int(r["arrivo"]) > 0 \
					else Esito.bandiere(int(r["bandiere"]))
		tabella.append({"posizione": int(r["posizione"]), "nome": Esito.nome(String(r["nome"])),
				"tu": bool(r["tu"]), "valore": valore, "gol": int(r["gol"]),
				"eliminazioni": int(r["eliminazioni"]), "colpi": int(r["colpi"]), "tiri": int(r["tiri"])})
	var mia: Dictionary = righe[posto - 1]
	var numeri := {"punti": int(mia["punti"]), "gol": int(mia["gol"]),
			"tempo": float(mia.get("tempo", 0.0)), "colpi": int(mia["colpi"]),
			"eliminazioni": int(mia["eliminazioni"]), "vinta": posto == 1, "giorno": _sfide.giorno,
			"sfide": _sfide.numeri(int(mia["colpi"]), int(mia["tiri"]), int(mia["eliminazioni"]), posto == 1, posto <= PODIO)}
	var prima := Preferenze.segna_la_partita(modo, numeri)
	return {"titolo": Esito.titolo(posto), "posto": posto, "vinta": posto == 1, "profilo": prima["profilo"], "sfide": prima["sfide"],
			"motivo": Esito.motivo(modo, righe, posto, _dorata_di, _arrivati),
			"misura": misura_della_fine(modo), "coi_gol": _palla, "righe": tabella,
			"su_di_te": Esito.su_di_te(modo, numeri, prima),
			"mappa": _mappa}


## La fine A SQUADRE: chi ha vinto, le due colonne, e le righe su di te.
func _racconta_le_squadre(a_tempo: bool) -> Dictionary:
	var chi := _squadre.davanti()
	var mia: Dictionary = _concorrenti[0]
	var vinta := chi == Squadre.BLU
	var numeri := {"colpi": int(mia["a_segno"]), "eliminazioni": int(mia["eliminazioni"]), "vinta": vinta, "giorno": _sfide.giorno,
			"sfide": _sfide.numeri(int(mia["a_segno"]), int(mia["tiri"]), int(mia["eliminazioni"]), vinta, vinta)}
	var prima := Preferenze.segna_la_partita(modalita(), numeri)
	return {"titolo": Esito.titolo_a_squadre(chi), "vince": chi, "vinta": vinta, "profilo": prima["profilo"], "sfide": prima["sfide"], "motivo": Esito.motivo_a_squadre(_squadre.punti, a_tempo),
			"squadre": _squadre.colonne(), "righe": [], "coi_gol": false, "misura": "",
			"su_di_te": Esito.su_di_te(modalita(), numeri, prima), "mappa": _mappa}


## Come si chiama la colonna del risultato: la prepara anche `LettereVisiera`.
static func misura_della_fine(modo: int) -> String:
	return "Tempo" if modo == Modalita.GARA else "Punti"


## Un'altra partita, a un tocco: stesso posto, punti e tempo da zero. È la
## domanda della tappa fatta col pollice invece che a parole.
func rigioca() -> void:
	_comandi.chiudi_la_fine()
	avvia_sfida()


# ------------------------------------------------------------------ la festa

## **La festa del podio** (tappa 14, blocco F). Dove ci sono le tribune — il PARCO
## GONFIABILE — lo scontro non finisce più sul riquadro: per tre secondi e mezzo si
## guardano i primi tre. La camera lascia la spalla di chi gioca e scende all'altezza
## delle teste davanti alla gradinata ovest; i tre saltano col blaster in aria, il
## pubblico salta con loro, sopra scoppiano i coriandoli nei loro colori, e in alto sta
## la parola («HAI VINTO», «2° POSTO») con la faccia di chi ha vinto. Poi la camera sale
## sull'arena e arriva il riquadro di sempre con RIGIOCA. Un tocco la salta.
##
## Dal 26/12/2026 (tappa 19) i tre sono persone ed esultano da sé: saltano, e poi agitano il lanciadardi (`Umano.gesto`).
## Gara e palla tengono il podio di prima: la tappa 14 riguarda lo scontro.
const FESTA := 3.6
## Fin qui la camera sta bassa; poi sale, in `FESTA_SALITA` secondi.
const FESTA_BASSA := 2.2
const FESTA_SALITA := 1.2
## Il posto del primo: il tratto libero davanti alla gradinata ovest, verso sud. Tutti e
## tre guardano a est, verso il campo, e dietro hanno solo pubblico. Più a nord la parola
## finiva sopra il tabellone grande della tribuna (due scritte una sull'altra), o la camera
## aveva in faccia la sponda del blocco accanto: visto negli scatti del 15/11/2026. Fra i
## due c'è la piastra a terra, che è una sponda: il podio non ci sta sopra.
const POSTO_FESTA := Vector3(-31.0, 0.0, 12.8)
const GIRO_FESTA := -PI * 0.5
## Il secondo e il terzo rispetto al primo: mezzo passo indietro, uno per lato.
const POSTI_FESTA := [Vector3.ZERO, Vector3(-0.7, 0.0, 1.75), Vector3(-0.7, 0.0, -1.75)]
## La camera, rispetto al posto del primo. Bassa: davanti ai tre, all'altezza delle
## teste, che scivola di lato di sessanta centimetri; guarda sopra le teste, così i tre
## stanno nella metà bassa dello schermo e parola e striscia sopra di loro, sul pubblico.
## Alta: sopra il campo, con le due tribune sullo sfondo.
const CAMERA_FESTA := Vector3(5.0, 1.3, 1.0)
const DERIVA_FESTA := Vector3(0.0, 0.0, -0.5)
const MIRA_FESTA := Vector3(0.0, 2.05, 0.0)
const CAMERA_FESTA_ALTA := Vector3(33.0, 25.0, 17.0)
const MIRA_FESTA_ALTA := Vector3(3.0, 0.0, -9.0)
const CAMPO_FESTA := 52.0
const CAMPO_FESTA_ALTO := 60.0
## I tre scoppi di coriandoli, in secondi dall'inizio.
const SCOPPI_FESTA := [0.15, 1.0, 1.85]
## Con che ritardo sul primo esultano gli altri due (secondi): tutti insieme sembravano la stessa persona.
const RITARDO_FESTA := [0.0, 0.22, 0.41]


## La festa è in corso (la camera sui tre, il podio non ancora arrivato).
func in_festa() -> bool:
	return _festa > 0.0


func _festa_possibile() -> bool:
	return not _gara and not _palla and _comandi != null and _giocatore != null \
			and get_node_or_null("tribune") != null


func _apri_la_festa(righe: Array, posizione: int, dati: Dictionary) -> void:
	_festa_aperta = true
	_podio_in_attesa = dati
	_festa = FESTA
	_eta_festa = 0.0
	_sordina.comincia()
	_scoppi_fatti = 0
	_festeggiati.clear()
	for i in mini(PODIO, righe.size()):
		var corpo: Variant = _concorrenti[int(righe[i]["ordine"])]["corpo"]
		if not is_instance_valid(corpo):
			continue
		var chi := corpo as Node3D
		if chi != _giocatore:
			chi.call("in_festa", true, i == 0)
		chi.global_position = POSTO_FESTA + POSTI_FESTA[i]
		chi.rotation.y = GIRO_FESTA
		_festeggiati.append({"corpo": chi, "posto": i, "nome": String(righe[i]["nome"])})
	if _camera_festa == null:
		_camera_festa = Camera3D.new()
		_camera_festa.name = "camera_della_festa"
		_camera_festa.near = 0.05
		_camera_festa.far = 270.0
		add_child(_camera_festa)
	_metti_la_camera_della_festa(0.0)
	_camera_festa.make_current()
	# La parola e, sotto, chi ha vinto coi suoi punti.
	var vince: Dictionary = righe[0]
	var nome := String(vince["nome"])
	_comandi.annuncia("")
	_comandi.festa(true)
	var punti := "%s punti" % Comandi.valore_di(vince)
	_comandi.parola(Esito.titolo(posizione),
			punti if posizione == 1 else "Vince %s con %s" % [Esito.nome(nome), punti], FESTA, true)
	Tribune.tifa(get_node_or_null("tribune"), FESTA)


## La festa, fotogramma per fotogramma: la camera, gli scoppi, e i tre che saltano. Finita
## la festa i tre restano dove sono, a terra, finché la partita non riparte.
func _muovi_la_festa(delta: float) -> void:
	var in_corso := _festa > 0.0
	if in_corso:
		_eta_festa += delta
		_festa = maxf(_festa - delta, 0.0)
		_metti_la_camera_della_festa(_eta_festa)
		while _scoppi_fatti < SCOPPI_FESTA.size() \
				and _eta_festa >= float(SCOPPI_FESTA[_scoppi_fatti]):
			_scoppi_fatti += 1
			_scoppia_la_festa()
	for voce in _festeggiati:
		if not is_instance_valid(voce["corpo"]):
			continue
		var chi := voce["corpo"] as Node3D
		var posto := int(voce["posto"])
		chi.rotation.y = GIRO_FESTA
		var corpo := chi.call("corpo") as Umano
		if corpo != null:
			if in_corso and _eta_festa >= float(RITARDO_FESTA[posto]):
				corpo.gesto(&"esulta")
			corpo.aggiorna(Vector3.ZERO, true, 0.0, delta)
	if in_corso and _festa <= 0.0:
		_chiudi_la_festa()


## Dove sta la camera della festa dopo `eta` secondi, e dove guarda.
func _metti_la_camera_della_festa(eta: float) -> void:
	var sale := smoothstep(FESTA_BASSA, FESTA_BASSA + FESTA_SALITA, eta)
	var bassa := POSTO_FESTA + CAMERA_FESTA + DERIVA_FESTA * clampf(eta / FESTA_BASSA, 0.0, 1.0)
	var dove := bassa.lerp(POSTO_FESTA + CAMERA_FESTA_ALTA, sale)
	var mira := (POSTO_FESTA + MIRA_FESTA).lerp(POSTO_FESTA + MIRA_FESTA_ALTA, sale)
	_camera_festa.look_at_from_position(dove, mira)
	_camera_festa.fov = lerpf(CAMPO_FESTA, CAMPO_FESTA_ALTO, sale)


## Uno scoppio: sopra ognuno dei tre i coriandoli nel colore della sua tuta (TORO, che è
## in nero, nel suo rosso) e uno sbuffo chiaro dietro i piedi. Dalla riserva di `Scintille`.
func _scoppia_la_festa() -> void:
	for voce in _festeggiati:
		if not is_instance_valid(voce["corpo"]):
			continue
		var dove: Vector3 = (voce["corpo"] as Node3D).global_position
		var dati: Dictionary = Corpo.PERSONAGGI[Corpo.corpo_di(String(voce["nome"]))]
		var colore: Color = dati["tuta"]
		if colore.get_luminance() < 0.2:
			colore = dati["secondo"]
		Scintille.presa(dove + Vector3(0.0, 2.0, 0.0), colore)
		Scintille.spento(dove + Vector3(-0.5, 0.25, 0.0), Vector3.UP)


## La festa finisce, da sola o con un tocco: la camera resta in alto sull'arena e arriva
## il riquadro di sempre, con l'ordine d'arrivo e RIGIOCA.
func _chiudi_la_festa() -> void:
	_festa = 0.0
	if _podio_in_attesa.is_empty():
		return
	var attesa := _podio_in_attesa
	_podio_in_attesa = {}
	_metti_la_camera_della_festa(FESTA)
	_comandi.fine(attesa)
	Suoni.folla(false)


## La partita riparte, o si chiude: chi gioca torna alla sua camera e ai suoi comandi.
## Gli avversari non c'è bisogno di rimetterli a posto: escono dal campo.
func _sciogli_la_festa() -> void:
	if _momento > 0.0:
		_momento = 0.0
		_podio_in_attesa = {}
		_comandi.festa(false)
		_comandi.parola("")
	if not _festa_aperta:
		return
	_festa_aperta = false
	_festa = 0.0
	_podio_in_attesa = {}
	for voce in _festeggiati:
		if not is_instance_valid(voce["corpo"]):
			continue
		((voce["corpo"] as Node).call("corpo") as Umano).gesto(&"")
		if voce["corpo"] != _giocatore:
			(voce["corpo"] as Node).call("in_festa", false)
	_festeggiati.clear()
	_comandi.festa(false)
	_comandi.parola("")


## **Un tocco salta la festa**, o l'attesa degli altri per chi è arrivato in fondo alla gara: un dito nuovo, appoggiato e
## alzato, non quello che stava giocando (`Sordina`). Chi si appoggia si ferma qui: non deve diventare un colpo.
func _input(evento: InputEvent) -> void:
	if not (evento is InputEventScreenTouch or evento is InputEventMouseButton):
		return
	# Prima di tutto: con che passo battono le dita si impara mentre si gioca.
	var suo := _sordina.tocco(evento)
	var agli_arrivi := _guardo and not _finita and not get_tree().paused \
			and not _comandi.sul_tasto_di_pausa(evento.position)
	if _festa <= 0.0 and _momento <= 0.0 and not agli_arrivi:
		return
	if evento.pressed:
		get_viewport().set_input_as_handled()
	if _momento > 0.0 or not suo:
		return
	if agli_arrivi:
		_finisci_la_partita(true)
	else:
		_chiudi_la_festa()


## Si esce dalla partita e si torna all'ingresso, da dove si può rientrare.
func torna_all_ingresso() -> void:
	modo_partita = false
	get_tree().change_scene_to_file("res://scenes/ingresso.tscn")


## **L'unico posto da cui passano i punti.** Ogni corpo che si può colpire dice
## chi l'ha preso e quanto vale; qui si accredita a chi ha sparato, si annuncia se
## la cosa ti riguarda, e si fa ricomparire chi ha incassato.
##
## Nel duello bastava sapere che qualcuno era stato colpito, perché chi sparava
## era per forza l'altro. In sei no: senza il nome di chi ha sparato, un colpo fra
## avversari finirebbe nel tuo punteggio.
func _su_colpo_valido(chi_spara: Object, punti: int, muri: int, chi_incassa: Node3D) -> void:
	# Prima del via i colpi non contano: si entra in campo tutti insieme.
	if not _sfida or _finita or _conto > 0.0:
		return
	if chi_spara == _giocatore:
		_a_segno += 1
		if chi_incassa != _giocatore:
			_sfide.a_segno(_riga_di(chi_incassa), _giocatore.global_position.distance_to(chi_incassa.global_position), _orologio)
	if chi_incassa == _giocatore:
		_presi += 1
		_sfide.preso()
		_colpito_alle = _orologio
	var autore := _riga_di(chi_spara)
	# I colpi a segno di tutti e sei, per la classifica finale (tappa 20, C1): solo quelli presi da un
	# concorrente. I bersagli bonus danno punti, ma non sono qualcuno che hai colpito.
	if autore >= 0:
		_concorrenti[autore]["a_segno"] = int(_concorrenti[autore].get("a_segno", 0)) + 1
		# Un dardo partito un attimo prima del VIA e arrivato dopo: a segno, quindi anche sparato.
		_concorrenti[autore]["tiri"] = maxi(int(_concorrenti[autore].get("tiri", 0)), int(_concorrenti[autore]["a_segno"]))
	if _gara:
		_colpo_in_gara(chi_spara, chi_incassa)
		return
	if _squadre != null:
		_colpo_a_squadre(chi_spara, autore, chi_incassa)
		return
	var vittima := _riga_di(chi_incassa)
	# L'ultimo colpo, e quanto vale chi esce: il suo posto è quello che aveva **prima** di
	# questo colpo, o chi butta fuori il primo lo troverebbe già secondo.
	var esce := _perde_vita(vittima)
	if esce:
		_segna_l_eliminazione(autore, vittima)
	var pillola := 0
	if esce and _in_duello() and vittima >= 0:
		pillola = Pillole.valore_di(int(_concorrenti[vittima]["punti"]),
				_concorrenti.map(func(r: Dictionary) -> int: return int(r["punti"])))
		punti += PUNTI_ELIMINAZIONE
		if chi_spara == _giocatore:
			_giocatore.premio = PUNTI_ELIMINAZIONE
		# Rientra al prossimo giro: fino ad allora un altro dardo della stessa raffica non lo prende due volte.
		chi_incassa.call("proteggi", PROTEZIONE)
	# I punti doppi di chi spara (tappa 8, blocco H).
	if _potenziamenti != null and _potenziamenti.ha(chi_spara, "doppio"):
		punti *= 2
	# Il LADRO di chi spara (tappa 11, blocco B): chi incassa perde i punti che il colpo
	# dà a chi spara, mai sotto zero.
	var rubati := 0
	if autore >= 0 and vittima >= 0 and _potenziamenti.ha(chi_spara, "ladro"):
		rubati = mini(punti, int(_concorrenti[vittima]["punti"]))
		_concorrenti[vittima]["punti"] = int(_concorrenti[vittima]["punti"]) - rubati
	if autore >= 0:
		_concorrenti[autore]["punti"] = int(_concorrenti[autore]["punti"]) + punti
		if chi_spara == _giocatore:
			# In partita il colpo si vede già dove succede — l'etichetta che sale
			# dal punto d'impatto, blocco B — e l'annuncio grande al centro serve
			# alla gara: «SEI PRIMO», l'ultimo minuto.
			if not _modo_partita:
				_comandi.annuncia(Comandi.annuncio_del_colpo(punti, muri))
		elif chi_incassa == _giocatore and rubati > 0:
			_comandi.annuncia("%s TI RUBA %d PUNTI" % [String(_concorrenti[autore]["nome"]), rubati])
		elif chi_incassa == _giocatore:
			_comandi.annuncia("TI HA COLPITO %s" % String(_concorrenti[autore]["nome"]))
		else:
			# Un colpo fra due avversari: si sente da dove succede, sordo. È il
			# rumore di una partita che va avanti anche dove non guardi.
			Suoni.colpo_nel_mondo(chi_incassa.global_position)
	elif chi_incassa == _giocatore:
		_comandi.annuncia("TI HANNO COLPITO")
	if chi_incassa == _giocatore:
		_tieni_il_cartello()
	_aggiorna_la_classifica()
	if vittima >= 0:
		_mostra_la_vita(vittima, true)
	if not esce:
		return
	if chi_incassa == _giocatore:
		_uscite += 1
	if pillola > 0:
		_pillole.lascia(chi_incassa.global_position, pillola)
	# Nella PALLA chi è colpito perde la palla che ha in mano: cade dove stava, prima che
	# ricompaia altrove, e le altre restano sue (tappa 12, C3). Nel 1999 cadevano tutte, ma
	# solo morendo, cioè dopo più colpi: qui un colpo solo rimanda già alla rinascita.
	if _palla:
		var riga_colpito := _riga_di(chi_incassa)
		_palle.lascia_una(chi_incassa,
				_concorrenti[riga_colpito]["segnate"] if riga_colpito >= 0 else [])
	_ricompari.call_deferred(chi_incassa, chi_spara)


## A SQUADRE non ci sono punti: si contano gli eliminati. Fra compagni i dardi passano, quindi qui arrivano solo i colpi degli altri; chi colpisce si legge
## dalla barra di chi è colpito, e chi ti colpisce dal bordo dello schermo.
func _colpo_a_squadre(chi_spara: Object, autore: int, chi_incassa: Node3D) -> void:
	var vittima := _riga_di(chi_incassa)
	if vittima < 0 or autore < 0 or int(_concorrenti[autore]["squadra"]) == int(_concorrenti[vittima]["squadra"]):
		return
	var esce := _perde_vita(vittima)
	if chi_spara != _giocatore and chi_incassa != _giocatore:
		Suoni.colpo_nel_mondo(chi_incassa.global_position)
	if esce:
		_segna_l_eliminazione(autore, vittima)
		if chi_spara == _giocatore:
			_giocatore.premio = 1
		chi_incassa.call("proteggi", PROTEZIONE_TUA)
	_squadre.colpo(autore, vittima, esce)
	_mostra_la_vita(vittima, true)
	if chi_incassa == _giocatore:
		_cartello_del_colpo = 1.6
		_senza_arancio = 0.0
	if not esce:
		return
	_uscite += int(chi_incassa == _giocatore)
	if _squadre.arrivata() < 0:
		_ricompari.call_deferred(chi_incassa, chi_spara)
		return
	if chi_incassa is Avversario:
		# L'ultimo cade come gli altri, mentre la parola grande dice che è finita.
		Scintille.uscita(chi_incassa.call("corpo"), _concorrenti[_riga_di(chi_incassa)]["nome"])
		chi_incassa.global_position = _dove_ricomparire(chi_incassa)["dove"]
	_finisci_la_partita(true, "%d ELIMINATI" % Modalita.TRAGUARDO)


func _stessa_squadra(uno: Object, altro: Object) -> bool:
	if _squadre == null or uno == null or altro == null:
		return false
	var a := _riga_di(uno)
	var b := _riga_di(altro)
	return a >= 0 and b >= 0 and int(_concorrenti[a]["squadra"]) == int(_concorrenti[b]["squadra"])


func squadre() -> Squadre:
	return _squadre


## Il compagno che sta sotto al mirino, o niente: un raggio dalla camera, che si ferma sul primo muro o sul primo corpo.
func _compagno_nel_mirino() -> String:
	# Nel primo secondo in mezzo allo schermo c'è ancora «VIA!».
	if _finita or _conto > 0.0 or _fuori > 0.0 or _orologio < 1.0:
		return ""
	var camera := _giocatore.camera()
	var verso := -camera.global_transform.basis.z
	var domanda := PhysicsRayQueryParameters3D.create(camera.global_position + verso * sfumato_fino(), camera.global_position + verso * Balistica.PORTATA_MIRA,
			Strati.SOLIDO | Strati.COMBATTENTI, [_giocatore.get_rid()])
	var bot := get_world_3d().direct_space_state.intersect_ray(domanda).get("collider") as Avversario
	return Esito.nome(bot.personaggio) if bot != null and bot.con_te else ""


## Un'eliminazione a chi ha tirato: nello SCONTRO il quinto colpo, in GARA e nella PALLA ogni colpo,
## perché lì ne basta uno per rimandare via chi lo prende. Chi gioca è sempre la riga zero.
func _segna_l_eliminazione(autore: int, vittima: int) -> void:
	if vittima == 0:
		_sfide.uscito(autore)
	elif autore == 0:
		_sfide.eliminato(vittima, _orologio)
	if autore >= 0:
		_concorrenti[autore]["eliminazioni"] = int(_concorrenti[autore].get("eliminazioni", 0)) + 1


## La vita si conta solo nello SCONTRO.
func _in_duello() -> bool:
	return not _gara and not _palla


## **Chi scappa ha qualcuno che gli sta dietro** (tappa 26): quando hai `FUGA` volte i punti del secondo, il secondo si mette a caccia (`Avversario._modi`), e
## smette quando ti è di nuovo vicino. Chi gioca bene vince lo stesso, ma non da solo: senza, col doppio dei dardi a segno, si finiva a tre volte e mezza.
const FUGA := 1.5
const DI_NUOVO_VICINO := 1.35
## I primi punti non sono una fuga.
const FUGA_DA := 200


func _chi_ti_sta_dietro() -> void:
	var secondo := 1
	for i in range(2, _concorrenti.size()):
		if int(_concorrenti[i]["punti"]) > int(_concorrenti[secondo]["punti"]):
			secondo = i
	var tuoi := float(_concorrenti[0]["punti"])
	var suoi := float(_concorrenti[secondo]["punti"])
	if _rivale == null and tuoi >= maxf(FUGA_DA, suoi * FUGA):
		_rivale = _concorrenti[secondo]["corpo"] as Avversario
	elif _rivale != null and tuoi < suoi * DI_NUOVO_VICINO:
		_rivale.rivale = false
		_rivale = null
	if _rivale != null:
		_rivale.rivale = true


## Un colpo preso: se con questo si esce. Fuori dallo SCONTRO si esce sempre, al primo.
func _perde_vita(riga: int) -> bool:
	if not _in_duello() or riga < 0:
		return true
	_concorrenti[riga]["vita"] = float(_concorrenti[riga]["vita"]) - 1.0
	_concorrenti[riga]["senza_colpi"] = 0.0
	return float(_concorrenti[riga]["vita"]) <= 0.001


## **La vita torna da sola** (tappa 26): dopo `SENZA_COLPI` secondi, per tutti allo stesso passo. Chi è fuori la ritrova piena quando rientra.
func _ridai_la_vita(delta: float) -> void:
	if not _in_duello():
		return
	if _squadre == null:
		_chi_ti_sta_dietro()
	for i in _concorrenti.size():
		var riga: Dictionary = _concorrenti[i]
		var vita := float(riga["vita"])
		if vita <= 0.001 or vita >= COLPI_PER_USCIRE:
			continue
		var da := float(riga["senza_colpi"]) + delta
		riga["senza_colpi"] = da
		if da < SENZA_COLPI:
			continue
		if da - delta < SENZA_COLPI and riga["corpo"] == _giocatore:
			Suoni.vita_che_torna()
		riga["vita"] = minf(vita + delta * COLPI_PER_USCIRE / TORNA_IN, COLPI_PER_USCIRE)
		_mostra_la_vita(i)


## La vita di un concorrente, dove si legge: la tua in basso al centro, quella degli altri sotto il nome.
## `colpito` fa lampeggiare il pezzo appena perso. E la regola va con lei: niente pace dopo un colpo, e un colpo vale meno.
func _mostra_la_vita(riga: int, colpito := false) -> void:
	var conta := _in_duello()
	var quota := clampf(float(_concorrenti[riga]["vita"]) / COLPI_PER_USCIRE, 0.0, 1.0) if conta else -1.0
	var corpo: Node3D = _concorrenti[riga]["corpo"]
	if corpo == null:
		return
	corpo.set("pace", 0.0 if conta else Giocatore.IMMUNITA)
	corpo.set("vale", PUNTI_COLPO if conta else Balistica.PUNTI_DIRETTO)
	if corpo == _giocatore:
		_comandi.vita(quota, float(_concorrenti[riga]["senza_colpi"]) >= SENZA_COLPI)
	elif corpo is Avversario:
		(corpo as Avversario).mostra_la_vita(quota, colpito)


## Partita chiusa: la tua barra se ne va, e fuori dalla partita vale quello che vale in palestra.
func _spegni_la_vita() -> void:
	_comandi.vita(-1.0)
	_giocatore.pace = Giocatore.IMMUNITA
	_giocatore.vale = Balistica.PUNTI_DIRETTO


## Quanti colpi regge ancora un corpo: serve ai collaudi e al pilota.
func vita_di(corpo: Object) -> float:
	var riga := _riga_di(corpo)
	return float(_concorrenti[riga]["vita"]) if riga >= 0 else 0.0


func pillole() -> Pillole:
	return _pillole


## La pillola a chi ci è passato sopra: il numero che ha scritto, senza PUNTI DOPPI.
func _su_pillola_presa(chi: Node3D, valore: int, dove: Vector3) -> void:
	var riga := _riga_di(chi)
	if riga < 0 or not _sfida or _finita:
		return
	_concorrenti[riga]["punti"] = int(_concorrenti[riga]["punti"]) + valore
	Suoni.pillola(dove, chi == _giocatore)
	if chi == _giocatore:
		_pillole_prese += 1
		_comandi.scritta_dal_mondo(dove + Vector3(0, 1.6, 0), "+%d BOTTINO" % valore)
	_aggiorna_la_classifica()


## **Il cartello di un colpo preso resta suo** (tappa 12, F1): il cartello al centro ha un
## posto solo, e l'annuncio di classifica che arrivava mezzo secondo dopo copriva «TI HA
## COLPITO …». Dopo un colpo preso la classifica aspetta i suoi tre secondi, e le notizie sui
## potenziamenti degli altri finché il cartello è acceso: «TORO HA IL LADRO» copriva
## «COLPITO DA NEBBIA» dopo 1,4 s (pilota, scontro in GIOCATTOLO, 12/11/2026).
func _tieni_il_cartello() -> void:
	_attesa_annuncio = ATTESA_ANNUNCIO
	_cartello_del_colpo = 1.6


## In che riga della partita sta un corpo. Sei righe: cercarle una per una costa
## meno che tenere in piedi un secondo elenco da mantenere allineato.
func _riga_di(corpo: Object) -> int:
	# Senza questa riga, un colpo senza padrone troverebbe la prima riga con il
	# corpo ancora da nascere e gli accrediterebbe i punti.
	if corpo == null:
		return -1
	for i in _concorrenti.size():
		if _concorrenti[i]["corpo"] == corpo:
			return i
	return -1


## **I bersagli bonus** (tappa 11, blocco F). Un colpo conta quando conterebbe un colpo
## a un concorrente: in partita dopo il via e prima della fine; nel banco di prova sempre.
func _si_puo_segnare() -> bool:
	return not _sfida or (not _finita and _conto <= 0.0)


## Entro questa distanza un avversario vede un bersaglio bonus e ci tira: oltre, un disco
## di un metro è un francobollo e il colpo sarebbe a caso.
const PORTATA_BONUS := 30.0
## **Al via i dischi sono spenti** (tappa 12, A1, approvata il 10/11/2026): ognuno si accende
## la prima volta dopo questa frazione del suo tempo da spento — 20, 20, 30 e 60 secondi.
## Accesi dal secondo zero, con sei tiratori fermi alle partenze, il 400 lo prendeva un
## avversario entro 1,8 s dal via, in tutte le prove (blocco 0).
const PRIMA_ACCENSIONE_BONUS := 1.0 / 3.0
## Da questo valore in su si annuncia quando lo prende un avversario: il più ricco si
## accende una volta sola, ed è una notizia.
const BONUS_ANNUNCIATO := 400


## Preso: i punti a chi ha sparato, doppi se ha i PUNTI DOPPI. Il LADRO non c'entra: un
## bersaglio non ha punti da farsi rubare. Nessuno ricompare.
func _su_bonus_preso(chi: Object, punti: int, bersaglio: BersaglioBonus) -> void:
	if _potenziamenti != null and _potenziamenti.ha(chi, "doppio"):
		punti *= 2
	if not _sfida:
		_punteggio += punti
		return
	var autore := _riga_di(chi)
	if autore < 0:
		return
	_concorrenti[autore]["punti"] = int(_concorrenti[autore]["punti"]) + punti
	_bersagli_presi += 1 if chi == _giocatore else 0
	if chi != _giocatore and bersaglio.valore >= BONUS_ANNUNCIATO:
		_comandi.notizia("%s prende %d punti" % [Esito.nome(String(_concorrenti[autore]["nome"])),
				bersaglio.valore])
	_aggiorna_la_classifica()


## Il bersaglio bonus che l'arena dà a un avversario nel suo turno: in gara nessuno (i
## bersagli sono da parte), e **a «facile» nessuno** (tappa 12, A2, approvata il
## 10/11/2026): lì i dischi sono il modo di recuperare di chi gioca, e imparare dove sono è
## imparare l'arena. Le prove del blocco 0 davano agli avversari 1.400 punti da disco a
## partita.
func _bonus_per(bot: Avversario) -> BersaglioBonus:
	if _gara or not bool(Avversario.TARATURE[bot.livello()]["dischi"]):
		return null
	return _bonus_a_tiro(bot)


## Il bersaglio bonus a cui un avversario può tirare adesso: acceso, entro la portata, di
## faccia (un disco si prende davanti) e senza niente in mezzo; il più vicino. Un raggio
## per bersaglio buono, nello stesso turno in cui l'avversario sceglie chi attaccare.
func _bonus_a_tiro(bot: Avversario) -> BersaglioBonus:
	var occhi := bot.global_position + Vector3(0, Avversario.ALTEZZA_OCCHI, 0)
	var spazio := get_world_3d().direct_space_state
	var migliore: BersaglioBonus = null
	var vicino := PORTATA_BONUS
	for bonus in _bonus:
		if not bonus.acceso():
			continue
		var distanza := occhi.distance_to(bonus.centro())
		if distanza >= vicino:
			continue
		if bonus.global_transform.basis.z.dot((occhi - bonus.centro()) / distanza) < 0.2:
			continue
		var domanda := PhysicsRayQueryParameters3D.create(occhi, bonus.centro(), Strati.SOLIDO,
				[bot.get_rid()])
		if spazio.intersect_ray(domanda).is_empty():
			migliore = bonus
			vicino = distanza
	return migliore


func bersagli_bonus() -> Array[BersaglioBonus]:
	return _bonus


## **La ricomparsa.** Nel nostro gioco un colpo non toglie la vita — dà venticinque
## punti a chi lo tira, cinquanta se di sponda — ma **sposta**: chi è stato
## centrato ricompare da un'altra parte dell'arena. Nello SCONTRO succede al quinto
## colpo (`COLPI_PER_USCIRE`), in GARA e nella PALLA al primo.
##
## È una regola nostra, del 26/08/2026, e discende dal 1999 in un punto solo: là
## chi veniva eliminato riappariva subito e mai vicino a chi lo aveva preso
## (`RICERCA-ORIGINALE.md` § 2). Senza, in un posto da ottanta metri la partita
## si deciderebbe nei primi trenta secondi dentro un angolo: chi trova per primo
## l'altro lo tiene sotto tiro fino a 500, e le altre cinque partenze non servono a
## niente. Con la ricomparsa la caccia ricomincia a ogni colpo, e l'arena serve
## tutta.
func _ricompari(chi: Node3D, da: Object) -> void:
	if not _sfida or _finita or chi == null or not is_instance_valid(chi):
		return
	# Chi esce si gonfia e scoppia dov'era (tappa 18, passo 5): senza, chi ricompare dall'altra parte
	# dell'arena compare e basta, e non si capisce che cosa è successo.
	Scintille.uscita(chi.call("corpo"), _concorrenti[_riga_di(chi)]["nome"])
	if chi == _giocatore:
		_esci_per_un_po(da)
		return
	_rientra(chi)


## **FUORI!** Il corpo non c'è più, i comandi tacciono, lo schermo dice chi ti ha preso e come rientri;
## fra `STACCO` secondi `_rientra`.
func _esci_per_un_po(da: Object) -> void:
	_fuori = STACCO
	_giocatore.in_festa(true)
	_giocatore.visible = false
	_giocatore.proteggi(PROTEZIONE)
	_a_piedi.clear()
	for bot in avversari():
		if bot.bersaglio == _giocatore:
			bot.punta_a(_chi_attaccare(bot))
	var autore := _riga_di(da)
	var fatte := _bandiere_di(_giocatore)
	var come := COME_RIENTRI
	if _gara:
		come = "Riparti dalla bandiera %d." % fatte if fatte > 0 else "Riparti dalla partenza."
	elif _palla:
		come = "Rientri lontano da tutti."
	elif _squadre != null:
		come = COME_RIENTRI_DAI_TUOI
	_comandi.annuncia("")
	_comandi.fuori({"chi": String(_concorrenti[autore]["nome"]) if autore >= 0 else "",
			"come": come, "vita": _in_duello(), "per": STACCO})


const COME_RIENTRI := "Rientri con la vita piena."
const COME_RIENTRI_DAI_TUOI := "Rientri dalla parte dei tuoi, con la vita piena."


## Torna in campo, in un posto nuovo.
func _rientra(chi: Node3D) -> void:
	if not _sfida or _finita or chi == null or not is_instance_valid(chi):
		return
	if chi == _giocatore:
		_fuori = 0.0
		_comandi.fuori({})
		_giocatore.visible = true
		_giocatore.in_festa(false)
	# In gara non si sceglie un posto lontano da tutti: si torna all'ultima bandiera
	# toccata, ed è quello che costa il colpo (tappa 11, blocco D1).
	var posto := _posto_in_gara(chi) if _gara else _dove_ricomparire(chi)
	var dove: Vector3 = posto["dove"]
	# Dove riappare sale una colonna di luce nel suo colore (tappa 8, blocco G).
	var riga := _riga_di(chi)
	var colore := Corpo.colore_di(String(_concorrenti[riga]["nome"]) if riga >= 0 else "TU")
	if chi == _giocatore:
		_giocatore.global_position = dove
		_giocatore.ferma()
		_giocatore.punta(_verso_alla_ricomparsa(posto), PENDENZA_RICOMPARSA)
		Suoni.ricomparsa()
		_strada.spegni()
	elif chi is Avversario:
		(chi as Avversario).global_position = dove
		(chi as Avversario).velocity = Vector3.ZERO
		(chi as Avversario).ricomincia_il_cammino()
		if _squadre != null:
			(chi as Avversario).dimentica_gli_ordini()
			_squadre.rientrato(chi)
	if riga >= 0:
		_concorrenti[riga]["vita"] = float(COLPI_PER_USCIRE)
		_concorrenti[riga]["senza_colpi"] = 0.0
		_mostra_la_vita(riga)
	if chi.has_method("proteggi"):
		chi.call("proteggi", PROTEZIONE_TUA if chi == _giocatore or _squadre != null else PROTEZIONE)
	Scintille.ricomparsa(dove - Vector3(0, 0.4, 0), colore)


# ------------------------------------------------------------------ la gara

## La modalità della prossima partita, SCONTRO o GARA (`Modalita`). Con lei cambia la
## durata: la gara ha il suo limite di sicurezza. I collaudi la scelgono da qui.
func imposta_modalita(quale: int) -> void:
	_modalita = quale
	match quale:
		Modalita.GARA:
			_durata = DURATA_GARA
		Modalita.PALLA:
			_durata = DURATA_PALLA
		Modalita.SQUADRE:
			_durata = Squadre.DURATA
		_:
			_durata = DURATA_PARTITA


func modalita() -> int:
	return _modalita


## La partita in corso, o l'ultima giocata, è una gara.
func in_gara() -> bool:
	return _gara


func bandiere() -> Bandiere:
	return _bandiere


## Quante bandiere ha toccato un corpo, nella gara in corso.
func bandiere_di(corpo: Object) -> int:
	return _bandiere_di(corpo)


func _bandiere_di(corpo: Object) -> int:
	var riga := _riga_di(corpo)
	return int(_concorrenti[riga].get("bandiere", 0)) if riga >= 0 else 0


## I numeri di chi gioca nella partita in corso, per la sonda.
## `vita`: quanti secondi è durata in media una tua vita, solo nello SCONTRO (il secondo passato fuori non conta).
func numeri_di_gioco() -> Dictionary:
	var numeri := {"tiri": _tiri, "segno": _a_segno, "presi": _presi, "schivate": _schivate,
			"uscite": _uscite, "pillole": _pillole_prese,
			"eliminazioni": int(_concorrenti[0].get("eliminazioni", 0)) if not _concorrenti.is_empty() else 0,
			"punti": int(_concorrenti[0]["punti"]) if not _concorrenti.is_empty() else 0,
			"posto": posizione_mia()}
	if _in_duello():
		numeri["vita"] = roundi((_orologio - STACCO * _uscite) / maxf(_uscite, 1.0))
	if _squadre != null:
		numeri["perlato"] = Modalita.PER_SQUADRA
		numeri["blu"] = _squadre.punti[Squadre.BLU]
		numeri["arancio"] = _squadre.punti[Squadre.ARANCIO]
	return numeri


## Quante volte un corpo è stato colpito nella partita in corso: serve alla misura G0.
func colpi_incassati(corpo: Object) -> int:
	var riga := _riga_di(corpo)
	return int(_concorrenti[riga].get("colpito", 0)) if riga >= 0 else 0


## I secondi dal via della gara in corso.
func orologio() -> float:
	return _orologio


## La riga accanto alla posizione: in gara, al posto dei punti, quante bandiere hai preso.
func _bandiera_scritta() -> String:
	if not _gara:
		return ""
	return "%s su %d" % [Esito.bandiere(_bandiere_di(_giocatore)), _bandiere.quante()]


## Chi tocca la sua prossima bandiera, e se tu ne tocchi una fuori ordine.
func _guarda_le_bandiere(delta: float) -> void:
	_attesa_fuori_ordine = maxf(_attesa_fuori_ordine - delta, 0.0)
	for i in _concorrenti.size():
		var corpo: Node3D = _concorrenti[i]["corpo"]
		if corpo == null or not is_instance_valid(corpo) or not _in_gioco(_concorrenti[i]):
			continue
		var prossima := int(_concorrenti[i]["bandiere"])
		if prossima >= _bandiere.quante():
			continue
		if _bandiere.tocca(prossima, corpo.global_position):
			_bandiera_toccata(i, prossima)
			if _finita:
				return
		elif corpo == _giocatore:
			_guarda_fuori_ordine(prossima)


func _bandiera_toccata(riga: int, indice: int) -> void:
	_concorrenti[riga]["bandiere"] = indice + 1
	_concorrenti[riga]["quando"] = _orologio
	var ultima := indice + 1 >= _bandiere.quante()
	if _concorrenti[riga]["corpo"] == _giocatore:
		_bandiere.segna(indice + 1)
		Suoni.bandiera(ultima)
		if not ultima:
			# «HAI 20 SECONDI» vale di più, e nella prova vera ci restava due decimi: finché c'è lui, di lato.
			if _ultimi and _tempo > ULTIMI - AVVISO_DEGLI_ULTIMI:
				_comandi.notizia("Bandiera %d presa" % (indice + 1))
			else:
				_comandi.annuncia("BANDIERA %d PRESA!" % (indice + 1))
	if ultima:
		_arriva(riga)
		return
	_dai_il_traguardo(riga)
	# B1: chi tocca una bandiera può aver raggiunto chi inseguiva, e da lì non gli tira più.
	# Si guarda subito, non al suo turno: altrimenti per fino a sei decimi di secondo poteva
	# ancora sparargli. (I colpi a pari bandiere visti col pilota dopo B1 non vengono da qui:
	# sono dardi già in volo, tirati quando il bersaglio era ancora davanti — chi li ha tirati,
	# al momento del colpo, non mira più a nessuno.)
	var corpo: Node3D = _concorrenti[riga]["corpo"]
	if corpo is Avversario and is_instance_valid(corpo):
		(corpo as Avversario).punta_a(_chi_attaccare(corpo as Avversario))
	_aggiorna_la_classifica()


## **Uno arriva in fondo.** Il primo accende gli ultimi venti secondi per tutti gli altri; arrivati tutti,
## la gara si chiude lì. Chi arriva esce dal gioco: non lo si colpisce, non insegue nessuno, si sposta di
## lato e festeggia — la settima bandiera deve restare libera per chi viene dopo.
func _arriva(riga: int) -> void:
	var r: Dictionary = _concorrenti[riga]
	_arrivati += 1
	r["arrivo"] = _arrivati
	r["tempo"] = _orologio
	var corpo: Node3D = r["corpo"]
	var sei_tu := corpo == _giocatore
	var manca_qualcuno := _concorrenti.any(func(altro: Dictionary) -> bool: return int(altro["arrivo"]) == 0)
	if _arrivati == 1 and manca_qualcuno:
		_ultimi = true
		_tempo = ULTIMI
		Suoni.musica("musica_finale")
	corpo.call("proteggi", 1000.0)
	for bot in avversari():
		if bot.bersaglio == corpo:
			bot.punta_a(_chi_attaccare(bot))
	if not manca_qualcuno:
		_finisci_la_partita(true, "TUTTI AL TRAGUARDO")
		return
	if corpo is Avversario:
		var bot := corpo as Avversario
		bot.traguardo = Vector3.INF
		bot.bersaglio = null
		bot.in_festa(true)
	else:
		_ferma_chi_gioca(true)
		_giocatore.velocity = Vector3.ZERO
	_mettilo_da_parte(corpo, _arrivati)
	_aggiorna_la_classifica()
	if sei_tu:
		_guarda_arrivare_gli_altri()
	elif _arrivati == 1:
		_comandi.annuncia("%s È ARRIVATO: HAI %d SECONDI" % [String(r["nome"]), int(ULTIMI)], "",
				AVVISO_DEGLI_ULTIMI)
	else:
		_comandi.notizia("%s è arrivato %d°" % [Esito.nome(String(r["nome"])), _arrivati])


## Il posto accanto alla settima bandiera di chi è arrivato: un cerchio fuori dal raggio in cui si tocca,
## ognuno il suo, dove c'è posto per un corpo. Ci scivola in mezzo secondo e si gira verso chi arriva.
const ACCANTO_AL_TRAGUARDO := 2.7


func _mettilo_da_parte(corpo: Node3D, posto: int) -> void:
	var ultima := _bandiere.quante() - 1
	var asta := _bandiere.dove(ultima)
	var arrivo := _bandiere.dove(ultima - 1) - asta
	arrivo.y = 0.0
	arrivo = arrivo.normalized()
	var spazio := get_world_3d().direct_space_state
	for k in 12:
		# Prima ai lati dell'arrivo, uno di qua e uno di là; poi, se lì c'è un muro, più avanti.
		var passo := posto - 1 + k
		var verso := arrivo.rotated(Vector3.UP, deg_to_rad((80.0 + 32.0 * float(passo / 2)) \
				* (1.0 if passo % 2 == 0 else -1.0)))
		var dove := asta + verso * ACCANTO_AL_TRAGUARDO
		if not _bandiere._c_e_posto(dove, spazio) or not _piano_alla_quota(Vector2(dove.x, dove.z), asta.y):
			continue
		var moto := create_tween().set_parallel(true)
		moto.tween_property(corpo, "global_position", dove + Vector3(0, 0.05, 0), 0.5)
		moto.tween_property(corpo, "rotation:y", corpo.rotation.y + angle_difference(corpo.rotation.y,
				deg_to_rad(Bandiere.giro_verso(dove, _bandiere.dove(ultima - 1)))), 0.5)
		return


## Sei arrivato: la camera si mette oltre la settima bandiera, girata verso chi corre ancora. I comandi
## si spengono; restano l'orologio, i tre in testa e la pausa. Un tocco salta l'attesa (`_input`).
func _guarda_arrivare_gli_altri() -> void:
	_guardo = true
	_sordina.comincia()
	if _camera_arrivo == null:
		_camera_arrivo = Camera3D.new()
		_camera_arrivo.name = "camera_dell_arrivo"
		_camera_arrivo.near = 0.05
		_camera_arrivo.far = 270.0
		_camera_arrivo.fov = CAMPO_FESTA
		add_child(_camera_arrivo)
	var ultima := _bandiere.quante() - 1
	var asta := _bandiere.dove(ultima)
	var dietro := asta - _bandiere.dove(ultima - 1)
	dietro.y = 0.0
	dietro = dietro.normalized()
	var mira := asta + Vector3(0, 1.5, 0)
	var spazio := get_world_3d().direct_space_state
	var migliore := 0.0
	var dove := asta + dietro * 3.0 + Vector3(0, 3.0, 0)
	for k in 13:
		var verso := dietro.rotated(Vector3.UP, deg_to_rad(12.0 * ceilf(k * 0.5) * (1.0 if k % 2 == 1 else -1.0)))
		var voluto := asta + verso * 7.5 + Vector3(0, 3.4, 0)
		var urto := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(mira, voluto, Strati.SOLIDO))
		var libero := mira.distance_to(urto["position"]) - 0.4 if not urto.is_empty() else mira.distance_to(voluto)
		if libero > migliore + 0.5:
			migliore = libero
			dove = mira + (voluto - mira).normalized() * libero
	_camera_arrivo.look_at_from_position(dove, mira)
	_camera_arrivo.make_current()
	_comandi.guarda_gli_arrivi(true)
	_comandi.parola("TRAGUARDO!", "Gli altri hanno %d secondi" % int(ULTIMI) if _arrivati == 1
			else "Sei arrivato %d°" % _arrivati, 2.4)


## Fuori ordine non conta, come nel 1999, e un avviso dice quale serve: una volta per
## bandiera finché ci resti sopra, e mai più spesso di `ATTESA_FUORI_ORDINE`.
func _guarda_fuori_ordine(prossima: int) -> void:
	var dentro := -1
	for j in range(prossima + 1, _bandiere.quante()):
		if _bandiere.tocca(j, _giocatore.global_position):
			dentro = j
	if dentro >= 0 and dentro != _fuori_ordine and _attesa_fuori_ordine <= 0.0:
		_comandi.annuncia("PRIMA LA BANDIERA %d" % (prossima + 1))
		_attesa_fuori_ordine = ATTESA_FUORI_ORDINE
	_fuori_ordine = dentro


## Il traguardo di un avversario: la sua prossima bandiera, finché si corre.
func _dai_il_traguardo(riga: int) -> void:
	var corpo: Node3D = _concorrenti[riga]["corpo"]
	if not _gara or not (corpo is Avversario) or not is_instance_valid(corpo):
		return
	var bot := corpo as Avversario
	var prossima := int(_concorrenti[riga]["bandiere"])
	if _finita or prossima >= _bandiere.quante():
		bot.traguardo = Vector3.INF
	else:
		bot.traguardo = _bandiere.dove(prossima)
	bot.ricomincia_il_cammino()


## **Il colpo in gara** non fa punti: ferma. Chi lo incassa torna alla sua ultima
## bandiera (alla griglia, se non ne ha toccata nessuna), e se sei tu te lo dice.
func _colpo_in_gara(chi_spara: Object, chi_incassa: Node3D) -> void:
	var autore := _riga_di(chi_spara)
	var vittima := _riga_di(chi_incassa)
	if vittima >= 0:
		_concorrenti[vittima]["colpito"] = int(_concorrenti[vittima]["colpito"]) + 1
	if chi_incassa == _giocatore:
		# Corto come nello scontro: dove si riparte lo dice la colonna, che si accende lì.
		_comandi.annuncia("TI HA COLPITO %s" % String(_concorrenti[autore]["nome"]) if autore >= 0
				else "TI HANNO COLPITO")
		_tieni_il_cartello()
	elif autore >= 0 and chi_spara != _giocatore:
		Suoni.colpo_nel_mondo(chi_incassa.global_position)
	_segna_l_eliminazione(autore, vittima)
	_ricompari.call_deferred(chi_incassa, chi_spara)


## Dove si riparte in gara: un passo dopo l'ultima bandiera toccata, o il proprio posto
## in griglia se ancora nessuna.
func _posto_in_gara(chi: Node3D) -> Dictionary:
	var fatte := _bandiere_di(chi)
	var riga := _riga_di(chi)
	var posto := int(_concorrenti[riga]["posto"]) if riga >= 0 else POSTO_TUO
	var dove := _bandiere.griglia()[posto] + Vector3(0, 0.4, 0)
	if fatte > 0:
		dove = _bandiere.posto_di_ripartenza(mini(fatte, _bandiere.quante()) - 1, get_world_3d().direct_space_state)["dove"]
	# Si riparte girati dalla parte da cui si passa, non verso il muro che sta davanti alla bandiera (tappa 20, passo D).
	return {"dove": dove, "giro": Strada.primo_giro(self, dove, _bandiere.dove(mini(fatte, _bandiere.quante() - 1)))}


## Il giocatore al suo posto in griglia, girato da dove si va alla prima bandiera.
func _mettiti_in_griglia(posto: int) -> void:
	var dove := _bandiere.griglia()[posto] + Vector3(0, 0.4, 0)
	_giocatore.global_position = dove
	_giocatore.ferma()
	_giocatore.punta(Bandiere.giro_verso(dove, _bandiere.dove(0)), PENDENZA_RICOMPARSA)
	if await _finche_c_e_il_mondo(dove) and _gara and _sfida:
		_giocatore.punta(Strada.primo_giro(self, dove, _bandiere.dove(0)), PENDENZA_RICOMPARSA)


## **La freccia segue la strada fino alla bandiera che devi toccare tu** (`Strada`): dice da che parte si gira. Dove sta la
## bandiera lo dicono il suo numero, la colonna di luce e, dietro a un muro, il segnalino.
func _segui_la_tua_bandiera(delta: float) -> void:
	var prossima := _bandiere_di(_giocatore)
	if not _gara or not _sfida or _finita or prossima >= _bandiere.quante():
		_comandi.freccia(Vector3.INF)
		return
	# Il segnalino sta sopra la punta dell'asta.
	var cima := _bandiere.dove(prossima) + Vector3(0, Bandiere.ALTA + 1.0, 0)
	_strada.segui(self, _giocatore.global_position, _bandiere.dove(prossima), delta)
	_comandi.freccia(cima, _bandiere.colore_di(prossima), "%d" % (prossima + 1), _dietro_a_un_muro(cima),
			NAN if _strada.dritto else _strada.giro)


## **Dove si va, A SQUADRE** (30/12/2026): da `SENZA_VEDERNE` secondi non si vede un arancio, e un segno dice dove si combatte e a quanti metri. Se ne va appena se ne
## vede uno, o appena si è colpiti: da lì in poi c'è altro da guardare.
const SENZA_VEDERNE := 4.0
var _senza_arancio := 0.0


func _segui_il_punto_caldo(delta: float) -> void:
	if _squadre == null:
		return
	_senza_arancio = 0.0 if not _sfida or _finita or _conto > 0.0 or _comandi.compagni().ne_vede_uno() else _senza_arancio + delta
	var dove := _squadre.dove_si_combatte() if _senza_arancio >= SENZA_VEDERNE and _fuori <= 0.0 else Vector3.INF
	if dove == Vector3.INF:
		_comandi.punto_caldo(dove)
		return
	_comandi.punto_caldo(dove + Vector3(0, 2.6, 0), roundi(dove.distance_to(_giocatore.global_position)), _dietro_a_un_muro(dove + Vector3(0, 1.6, 0)))


## Fra la camera e quel punto c'è un muro. Un raggio a fotogramma.
func _dietro_a_un_muro(punto: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	return camera != null and not Strada.si_vede(get_world_3d().direct_space_state, camera.global_position, punto)


# ------------------------------------------------------------------ la palla

func palle() -> Palle:
	return _palle


## Le palle colorate che un corpo ha già segnato (gli indici, come `Palla.indice`).
func segnate_da(corpo: Object) -> Array:
	var riga := _riga_di(corpo)
	return _concorrenti[riga].get("segnate", []) if riga >= 0 else []


## La riga della partita di un corpo, per chi la deve guardare da fuori (il collaudo).
func _righe_di(corpo: Object) -> Dictionary:
	var riga := _riga_di(corpo)
	return _concorrenti[riga] if riga >= 0 else {}


## I secondi giocati dal via della partita in corso.
func durata_giocata() -> float:
	return _orologio


## L'ultima PALLA l'ha chiusa la dorata, e non il tempo.
func chiusa_dalla_dorata() -> bool:
	return _chiusa_dalla_dorata


func _su_palla_presa(chi: Node3D, palla: Palla) -> void:
	if chi == _giocatore:
		_comandi.annuncia("PALLA %s: %d PUNTI" % [NOMI_PALLE[palla.indice], palla.valore])
		Suoni.bandiera(false)


## **Il gol.** Vale la palla, doppia coi PUNTI DOPPI, a chi l'ha lanciata; una palla
## entrata senza che nessuno l'abbia lanciata non vale niente. La sesta colorata di uno
## stesso concorrente fa entrare la dorata; la dorata segnata da chi ha già le sei chiude la
## partita, da chi non le ha vale i suoi punti e torna in campo.
func _su_palla_in_porta(palla: Palla, autore: Node3D) -> void:
	var riga := _riga_di(autore)
	if not _sfida or _finita:
		return
	if riga < 0:
		_palle.fai_uscire(palla, Palle.RITORNO)
		return
	var r: Dictionary = _concorrenti[riga]
	var segnate: Array = r["segnate"]
	var aveva_le_sei := segnate.size() >= Palla.DORATA
	var punti := palla.valore * (2 if _potenziamenti.ha(autore, "doppio") else 1)
	r["punti"] = int(r["punti"]) + punti
	r["punti_palle"] = int(r["punti_palle"]) + punti
	r["gol"] = int(r["gol"]) + 1
	if palla.indice < Palla.DORATA and not segnate.has(palla.indice):
		segnate.append(palla.indice)
	var dorata := palla.indice == Palla.DORATA
	if autore == _giocatore:
		if dorata and not aveva_le_sei:
			_comandi.annuncia("GOL! +%d PUNTI" % punti, "Ti mancano dei colori: si continua.", AVVISO_DEGLI_ULTIMI)
		else:
			_comandi.annuncia("GOL! +%d PUNTI" % punti)
		Suoni.bandiera(true)
	_aggiorna_la_classifica()
	if dorata and aveva_le_sei:
		_chiusa_dalla_dorata = true
		_dorata_di = String(r["nome"])
		_finisci_la_partita(true, "GOL DORATO")
		return
	_palle.fai_uscire(palla, Palle.RITORNO)
	if dorata and autore != _giocatore:
		# Chi non sa la regola vedeva passare un gol dorato, e la partita andare avanti (tappa 20, passo D).
		_dillo("%s SEGNA LA DORATA" % String(r["nome"]), "Ma gli mancano dei colori: si continua.")
	if aveva_le_sei or segnate.size() < Palla.DORATA:
		return
	if not _dorata_in_campo:
		_dorata_in_campo = true
		_palle.fai_uscire(_palle.dorata())
	# Da adesso un suo gol dorato chiude: lo si dice a tutti, e in classifica resta il segno accanto al nome.
	if autore == _giocatore:
		_dillo("HAI TUTTI I COLORI", "Se segni la dorata, è finita.")
	else:
		_dillo("%s HA TUTTI I COLORI" % String(r["nome"]), "Se segna la dorata, è finita.")


func _ha_tutti_i_colori(riga: Dictionary) -> bool:
	return (riga.get("segnate", []) as Array).size() >= Palla.DORATA


## Una cosa che non si può perdere: aspetta che si sia in campo, e che chi ti ha colpito abbia avuto il suo cartello.
func _dillo(testo: String, dettaglio: String) -> void:
	_da_dire.append([testo, dettaglio])


func _di_quello_che_resta() -> void:
	if _da_dire.is_empty() or _fuori > 0.0 or _cartello_del_colpo > 0.0 or _comandi.testo_annunciato() != "":
		return
	var detto: Array = _da_dire.pop_front()
	_comandi.annuncia(detto[0], detto[1], AVVISO_DEGLI_ULTIMI)


## Il pulsante LANCIA (o T sul PC): parte la prima palla che porti fra quelle che non hai
## ancora segnato, dove guardi, in arco.
func _lancia_la_tua() -> void:
	if not _palla or not _sfida or _finita or _conto > 0.0:
		return
	var palla := _palle.prossima(_giocatore, segnate_da(_giocatore))
	if palla == null:
		return
	_palle.lancia(_giocatore, palla, Palle.velocita_del_lancio(_mira_tua()))
	Suoni.salto()


## **La freccia della PALLA** (tappa 20, C1): verso la palla da prendere, e con quella in mano verso la porta. È la
## stessa della GARA, con la colonna di luce; ma segue la strada (`GuidaPalla`).
func _guida_verso_la_palla(delta: float) -> void:
	if not _palla or not _sfida or _finita or _fuori > 0.0 or _palle.palle().is_empty():
		if _palla:
			_palle.segna(Vector3.INF)
			_comandi.freccia(Vector3.INF)
		return
	_guida.aggiorna(self, delta)
	if _guida.cosa == "":
		_palle.segna(Vector3.INF)
		_comandi.freccia(Vector3.INF)
		return
	_palle.segna(Vector3(_guida.meta.x, _guida.meta.y - (Palla.RAGGIO if _guida.cosa == "palla" else 0.0), _guida.meta.z),
			_guida.colore)
	# Dritti sulla cosa, e in vista: basta la colonna, e la freccia sul bordo se si guarda altrove. Se no la freccia dice da che
	# parte si gira, e il segnalino dove sta la cosa.
	var dove := _guida.meta + Vector3(0, 1.4, 0)
	_comandi.freccia(dove, _guida.colore, _guida.cosa, _dietro_a_un_muro(dove), NAN if _guida.strada.dritto else _guida.strada.giro)


func guida() -> GuidaPalla:
	return _guida


## **I consigli della prima volta** (`Consigli`): quello che tocca adesso, finché non è fatto o non stanca. Dal VIA, e non
## mentre si è fuori o si guardano gli arrivi.
func _segui_i_consigli(delta: float) -> void:
	if not _modo_partita or not _sfida or _finita or _conto > 0.0 or _guardo:
		_comandi.consiglia("")
		return
	if _fuori > 0.0 or _comandi.consiglio_in_uscita():
		return
	if _dov_ero != Vector3.INF:
		_corso += minf(_giocatore.global_position.distance_to(_dov_ero), 1.0)
		_girato += absf(angle_difference(_giro_di_prima, _giocatore.rotation.y))
	_dov_ero = _giocatore.global_position
	_giro_di_prima = _giocatore.rotation.y
	_ha_mirato = _ha_mirato or _giocatore.in_mira() >= 1.0
	_contro_un_muretto = _contro_un_muretto + delta if _davanti_a_un_muretto() else 0.0
	# Mentre si combatte aspettano, e il loro tempo non passa (`Comandi.in_mischia`); quello appena seguito però lo dice subito.
	if _comandi.in_mischia() and (_consigli.in_mostra() == "" or not _consiglio_seguito(_consigli.in_mostra())):
		return
	if _consigli.passa(delta, _consiglio_seguito, _e_il_momento):
		_comandi.consiglio_fatto()
		return
	var detto := Consigli.testo(_modalita, _consigli.in_mostra())
	_comandi.consiglia(detto[0], detto[1], detto[2])


## **Il primo minuto** (tappa 26, la critica: fermo a leggere «Corri e guardati intorno», colpito dopo 6 secondi e fuori dopo 10). Nella prima partita in cui ci si
## spara, su questo telefono, nessuno prende di mira chi gioca né lo va a cercare finché legge i consigli d'apertura e non ha ancora sparato, e al massimo per `QUIETE`
## secondi dal VIA. Al suo primo dardo vale tutto come sempre: gli avversari sono gli stessi, e non diventano più facili.
const QUIETE := 25.0
const PRIMA_PARTITA := "prima partita"
var _quiete := false


func in_quiete() -> bool:
	return _quiete


func _guarda_la_quiete() -> void:
	if _quiete and (_tiri > 0 or _orologio > QUIETE or not _consigli.in_apertura()):
		_quiete = false
		Preferenze.segna_visto(PRIMA_PARTITA)


## Le cose fatte in questa partita che spengono un consiglio e non stanno già in un altro conto.
var _saltato := false
var _ha_mirato := false
var _di_sponda := false
var _bersagli_presi := 0
var _contro_un_muretto := 0.0
## «Schiva i dardi» arriva a scontro finito: vale ancora per un po'.
const COLPITO_DA_POCO := 8.0
var _colpito_alle := -100.0


func _consiglio_seguito(quale: String) -> bool:
	match quale:
		"corri":
			return _corso > 6.0 and _girato > 0.6
		"spara":
			# A raffica si insegna a tenere premuto: un tocco solo non basta.
			return _ha_mirato if Preferenze.a_raffica() else _tiri > 0
		"cerchio", "compagni":
			return _a_segno > 0
		"elimina":
			return int(_righe_di(_giocatore).get("eliminazioni", 0)) > 0
		"bandiera":
			return _bandiere_di(_giocatore) >= 1
		"ferma":
			# Chi corre davanti a tutti non ha nessuno da colpire: a cinque bandiere basta così.
			return _a_segno > 0 or _bandiere_di(_giocatore) >= 5
		"traguardo":
			return _bandiere_di(_giocatore) >= _bandiere.quante()
		"prendi":
			return not _palle.portate_da(_giocatore).is_empty()
		"porta":
			return _davanti_a_una_porta() or int(_righe_di(_giocatore).get("gol", 0)) > 0
		"lancia":
			return int(_righe_di(_giocatore).get("gol", 0)) > 0
		"schiva":
			return _schivate > 0
		"salta":
			return _saltato
		"bersaglio":
			return _bersagli_presi > 0
		"sponda":
			return _di_sponda
	return false


## Se è il momento di dirlo; `gia_detto`, se si vede già: allora di solito resta, anche se il cerchio o il bersaglio sono
## usciti dallo schermo.
func _e_il_momento(quale: String, gia_detto: bool) -> bool:
	match quale:
		"cerchio":
			return gia_detto or _comandi.dove_il_segno() != Vector2.INF
		"elimina":
			# A squadre viene dopo quello sui compagni: «cerchio» lì non c'è, e fino al 30/12/2026 questo non si vedeva mai.
			# Con l'aiuto alla mira spento il cerchio non c'è, e il suo consiglio non arriva: non lo si aspetta.
			return gia_detto or (_squadre == null and Preferenze.aiuto() <= 0.0) or Consigli.visto(_modalita, "cerchio" if _squadre == null else "compagni")
		"ferma":
			return _bandiere_di(_giocatore) >= 1
		"traguardo":
			return _bandiere_di(_giocatore) >= 5
		"porta", "lancia":
			# Solo con la palla in mano: persa o lanciata, il tasto LANCIA non c'è più e la freccia torna alle palle. Fino al 27/12/2026
			# restava mentre quella lanciata volava, e lo si leggeva davanti a un muro. E «tocca LANCIA» solo davanti alla porta: da
			# lontano la palla finirebbe in mezzo al campo.
			return not _palle.portate_da(_giocatore).is_empty() if quale == "porta" else _davanti_a_una_porta()
		"schiva":
			return gia_detto or _orologio - _colpito_alle < COLPITO_DA_POCO
		"salta":
			return gia_detto or _contro_un_muretto > 0.4
		"bersaglio":
			return gia_detto or (not _gara and _squadre == null and _bonus.any(func(b: BersaglioBonus) -> bool:
				return b.acceso() and _ce_l_hai_davanti(b.centro(), 20.0, b)))
		"sponda":
			return gia_detto or (not _gara and _squadre == null and _consigli_sulle_sponde())
	return true


## Un punto che si vede in mezzo allo schermo, abbastanza vicino da tirarci.
func _ce_l_hai_davanti(punto: Vector3, entro: float, suo: CollisionObject3D = null) -> bool:
	var camera := _giocatore.camera()
	var verso := punto - camera.global_position
	if verso.length() > entro or verso.normalized().dot(-camera.global_transform.basis.z) < 0.9:
		return false
	var domanda := PhysicsRayQueryParameters3D.create(camera.global_position, punto - verso.normalized() * 0.4, Strati.SOLIDO)
	if suo != null:
		domanda.exclude = [suo.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(domanda).is_empty()


## Una sponda in piedi, di fronte, a portata: è lì che si può provare.
func _consigli_sulle_sponde() -> bool:
	for s: Dictionary in _pianta["sponde"]:
		if String(s.get("sdraiata", "")) == "" \
				and _ce_l_hai_davanti(Vector3(float(s["centro"][0]), float(s["quota"]), float(s["centro"][1])), 12.0):
			return true
	return false


## Fin qui si sale con un salto: 1,06 metri il balzo (`Giocatore.SPINTA_SALTO`), più il fondo tondo del corpo sullo spigolo.
## Provato contro i muri di due mappe (26/12/2026): da 1,18 si passa sempre, da 1,20 mai.
const SI_SALTA := 1.19


## Si spinge in avanti contro una cosa alta fra il gradino e il salto: di lì si passa saltando.
func _davanti_a_un_muretto() -> bool:
	var spinta := _comandi.movimento()
	if spinta.length() < 0.6 or Vector2(_giocatore.velocity.x, _giocatore.velocity.z).length() > 1.0 or not _giocatore.is_on_floor():
		return false
	var verso := (_giocatore.global_transform.basis * Vector3(spinta.x, 0, spinta.y)).normalized()
	var spazio := get_world_3d().direct_space_state
	var piedi := _giocatore.global_position
	return not Strada.si_vede(spazio, piedi + Vector3(0, Strada.GINOCCHIA, 0), piedi + Vector3(0, Strada.GINOCCHIA, 0) + verso * 0.9) \
			and Strada.si_vede(spazio, piedi + Vector3(0, SI_SALTA, 0), piedi + Vector3(0, SI_SALTA, 0) + verso * 1.4)


## Con una palla in mano, abbastanza vicino a una porta che si vede: da lì si tira.
func _davanti_a_una_porta() -> bool:
	if _palle.portate_da(_giocatore).is_empty():
		return false
	var porta := _porta_vicina(_giocatore.global_position)
	var bocca := _palle.centro_della_porta(porta)
	var occhi := _giocatore.global_position + Vector3(0, 1.4, 0)
	return occhi.distance_to(bocca) < TIRO_IN_PORTA and _vede(occhi, bocca)


## Dove guardi: la camera, in prima o in terza persona.
func _mira_tua() -> Vector3:
	return -_giocatore.camera().global_transform.basis.z


## Mentre porti una palla: il pulsante LANCIA nel suo colore, l'arco che farebbe e i
## pallini in alto. Fuori dalla PALLA, tutto spento.
func _segui_la_tua_palla() -> void:
	if not _palla or not _sfida:
		_comandi.lancia(false)
		_giocatore.palla_in_mano(null)
		_comandi.pallini([])
		_arco.nascondi()
		return
	var segnate := segnate_da(_giocatore)
	var portate := _palle.portate_da(_giocatore)
	var stati := []
	for i in Palla.VALORI.size():
		var stato := 1 if segnate.has(i) else 0
		for palla in portate:
			if palla.indice == i:
				stato += 2
		stati.append(stato)
	_comandi.pallini(stati, Palla.COLORI)
	var palla := _palle.prossima(_giocatore, segnate)
	if palla == null or _finita:
		_comandi.lancia(false)
		_giocatore.palla_in_mano(null)
		_arco.nascondi()
		return
	_giocatore.palla_in_mano(palla)
	_comandi.lancia(true, palla.colore)
	_arco_fra -= 1
	if _arco_fra > 0:
		return
	_arco_fra = 3
	var velocita := Palle.velocita_del_lancio(_mira_tua())
	_arco.mostra(_palle.traiettoria(_palle.da_dove_si_lancia(_giocatore, velocita), velocita),
			palla.colore)


## **Gli avversari nella PALLA**: chi porta una palla va davanti alla porta più vicina e la
## lancia quando vede la bocca; chi non ne porta va a prendere la più vicina fra quelle che
## non ha ancora segnato (o una qualunque a due passi). Se non c'è niente da prendere, la
## caccia di sempre. Si decide nel turno in cui sceglie chi attaccare.
func _gioca_la_palla(bot: Avversario) -> void:
	var sue := _palle.portate_da(bot)
	var meta := Vector3.INF
	if not sue.is_empty():
		var porta := _porta_vicina(bot.global_position)
		var bocca := _palle.centro_della_porta(porta)
		meta = _palle.davanti_alla_porta(porta, DAVANTI_ALLA_PORTA)
		var petto := bot.global_position + Vector3(0, 1.35, 0)
		if petto.distance_to(bocca) <= TIRO_IN_PORTA and _vede(petto, bocca):
			var palla := _palle.prossima(bot, segnate_da(bot))
			var velocita := Palle.velocita_verso(_palle.da_dove_si_lancia(bot, bocca - petto), bocca)
			if velocita != Vector3.INF:
				_palle.lancia(bot, palla, _sbaglia_il_lancio(bot, velocita))
				if sue.size() <= 1:
					meta = Vector3.INF
	else:
		var palla := palla_da_prendere(bot)
		if palla != null:
			meta = palla.global_position
	if meta == Vector3.INF:
		if bot.traguardo != Vector3.INF:
			bot.traguardo = Vector3.INF
			bot.ricomincia_il_cammino()
	elif bot.traguardo == Vector3.INF or bot.traguardo.distance_to(meta) > 1.5:
		bot.traguardo = meta
		bot.ricomincia_il_cammino()


func _porta_vicina(dove: Vector3) -> int:
	var migliore := 0
	var vicina := INF
	for i in _palle.porte().size():
		var quanto := dove.distance_to(_palle.porte()[i]["bocca"])
		if quanto < vicina:
			vicina = quanto
			migliore = i
	return migliore


func _vede(da: Vector3, a: Vector3) -> bool:
	var domanda := PhysicsRayQueryParameters3D.create(da, a, Strati.SOLIDO)
	return get_world_3d().direct_space_state.intersect_ray(domanda).is_empty()


## La mano che sbaglia: lo stesso errore della mira del suo livello, un po' meno (una palla
## grande in una porta di quattro metri non è un dardo su un corpo).
func _sbaglia_il_lancio(bot: Avversario, velocita: Vector3) -> Vector3:
	var apertura := deg_to_rad(float(Avversario.TARATURE[bot.livello()]["errore_gradi"])) * 0.8
	var giro := velocita.rotated(Vector3.UP, randf_range(-apertura, apertura))
	var asse := giro.cross(Vector3.UP)
	if asse.length_squared() < 0.0001:
		return giro
	return giro.rotated(asse.normalized(), randf_range(-apertura, apertura))


## Pubblica: la freccia non indica una palla a cui un altro arriva prima (`GuidaPalla`).
func palla_da_prendere(bot: Avversario) -> Palla:
	var segnate := segnate_da(bot)
	var mancante: Palla = null
	var qualunque: Palla = null
	var vicina_mancante := INF
	var vicina_qualunque := PALLA_COMUNQUE
	for palla in _palle.palle():
		if not palla.libera():
			continue
		var quanto := bot.global_position.distance_to(palla.global_position)
		var manca := palla.indice == Palla.DORATA or not segnate.has(palla.indice)
		if manca and quanto < vicina_mancante:
			vicina_mancante = quanto
			mancante = palla
		elif quanto < vicina_qualunque:
			vicina_qualunque = quanto
			qualunque = palla
	return mancante if mancante != null else qualunque


## Dove ricomparire: lontano da **tutti** e fuori dalla vista di **tutti**, non solo
## di chi ti ha appena preso. Il criterio è quello del 1999: fra i candidati il gioco
## penalizzava pesantemente quelli vicini o in linea di vista di un giocatore vivo
## (`RICERCA-ORIGINALE.md` § 2). Si guardano i posti dal più lontano dal concorrente
## più vicino (col tetto `LONTANO_ABBASTANZA` e due metri di caso, per non rinascere
## sempre nello stesso angolo), e il primo che nessuno vede è quello giusto: dopo di
## lui nessuno può batterlo. Se tutti sono in vista di qualcuno, vince quello visto
## da meno concorrenti.
func _dove_ricomparire(chi_torna: Node3D) -> Dictionary:
	if chi_torna == _giocatore:
		return _dove_rientro_io()
	if _squadre != null:
		return _squadre.dove_rientra(chi_torna, int(_concorrenti[_riga_di(chi_torna)]["squadra"]), _rinascite)
	var altri: Array[Node3D] = []
	for riga in _concorrenti:
		var altro: Node3D = riga["corpo"]
		if altro != null and altro != chi_torna and is_instance_valid(altro):
			altri.append(altro)
	var posti := []
	for r in _rinascite:
		var dove: Vector3 = r["dove"]
		if dove.distance_to(chi_torna.global_position) < SCARTO_MINIMO:
			continue
		var vicino := LONTANO_ABBASTANZA
		for altro in altri:
			vicino = minf(vicino, dove.distance_to(altro.global_position))
		posti.append([vicino + randf() * 2.0, r])
	posti.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var migliore: Dictionary = _rinascite[0]
	var punteggio := -INF
	for posto in posti:
		var r: Dictionary = posto[1]
		var visti := 0
		for altro in altri:
			if _in_vista(r["dove"], altro):
				visti += 1
		var quanto: float = float(posto[0]) - PENALITA_IN_VISTA * float(visti)
		if quanto > punteggio:
			punteggio = quanto
			migliore = r
		if visti == 0:
			break
	return migliore


## Quelli da cui stare lontano: tutti, o a squadre i sei di là.
func _gli_altri() -> Array[Node3D]:
	if _squadre != null:
		return _squadre.contro(Squadre.BLU)
	var altri: Array[Node3D] = []
	for riga in _concorrenti:
		var altro: Node3D = riga["corpo"]
		if altro != null and altro != _giocatore and is_instance_valid(altro):
			altri.append(altro)
	return altri


## Il posto di chi gioca: lontano a piedi da tutti, e che nessuno vede. Chi non è ancora stato misurato si misura adesso.
func _dove_rientro_io() -> Dictionary:
	var altri := _gli_altri()
	var lontani := []
	var vicini := []
	if _a_piedi.size() != _rinascite.size():
		_a_piedi.resize(_rinascite.size())
		_a_piedi.fill(-1.0)
	for i in _rinascite.size():
		if (_rinascite[i]["dove"] as Vector3).distance_to(_giocatore.global_position) < SCARTO_MINIMO:
			continue
		if _squadre != null and _squadre.occupato(i, _rinascite[i]["dove"], _giocatore):
			continue
		if _a_piedi[i] < 0.0:
			_a_piedi[i] = _secondi_dal_piu_vicino(_rinascite[i]["dove"], altri)
		if _a_piedi[i] >= LONTANO_A_PIEDI:
			lontani.append([minf(_a_piedi[i], SECONDI_GUARDATI - 1.0) + randf() * 1.5, i])
			if _squadre != null and _squadre.parte_di(_rinascite[i]["dove"]) == Squadre.BLU:
				lontani[-1][0] += Squadre.DALLA_TUA_A_PIEDI
		else:
			vicini.append([_a_piedi[i], i])
	var ordine := func(a: Array, b: Array) -> bool: return a[0] > b[0]
	lontani.sort_custom(ordine)
	vicini.sort_custom(ordine)
	var migliore := 0
	var visto_da := altri.size() + 1
	for voce: Array in lontani + vicini:
		var visti := 0
		for altro in altri:
			visti += int(_in_vista(_rinascite[voce[1]]["dove"], altro))
		if visti < visto_da:
			visto_da = visti
			migliore = voce[1]
		if visti == 0:
			break
	_a_piedi.clear()
	if _squadre != null:
		_squadre.occupa(migliore)
	return _rinascite[migliore]


## Un posto in più, a giro: lo chiama il fotogramma mentre lo schermo dice «FUORI!».
func _misura_un_posto() -> void:
	if _a_piedi.size() != _rinascite.size():
		_a_piedi.resize(_rinascite.size())
		_a_piedi.fill(-1.0)
		_prossimo_posto = 0
	_a_piedi[_prossimo_posto] = _secondi_dal_piu_vicino(_rinascite[_prossimo_posto]["dove"], _gli_altri())
	_prossimo_posto = (_prossimo_posto + 1) % _rinascite.size()


## Quanti secondi di corsa ci sono fra un posto e il più vicino degli altri. La strada si cerca solo per chi in linea d'aria potrebbe farcela prima.
func _secondi_dal_piu_vicino(dove: Vector3, altri: Array[Node3D]) -> float:
	var meno := SECONDI_GUARDATI
	for altro in altri:
		var da := altro.global_position
		if da.distance_to(dove) / Giocatore.VELOCITA < meno:
			meno = minf(meno, _secondi_a_piedi(da, dove))
	return meno


func _secondi_a_piedi(da: Vector3, a: Vector3) -> float:
	var strada := Strada.da_a(self, da, a)
	var metri := 0.0
	for i in range(1, strada.size()):
		metri += strada[i - 1].distance_to(strada[i])
	# Dove la rete non arriva (chi è in aria, chi si butta di sotto) vale la linea d'aria: meglio crederlo più vicino.
	if strada.is_empty() or strada[-1].distance_to(a) > 1.5 or strada[0].distance_to(da) > 2.5:
		metri = da.distance_to(a)
	return metri / Giocatore.VELOCITA


## **I posti in cui si rinasce**: le sei partenze, più i punti dei pavimenti lontani
## dai muri, dagli orli e dalle rampe, presi uno alla volta come il più lontano da
## quelli già presi — così coprono tutte le quote e tutte le ali. Si legge la pianta,
## non la scena (che qui non è ancora finita): una pianta che cambia cambia i posti da
## sola.
func _prepara_le_rinascite() -> void:
	_rinascite.clear()
	var partenze: Array = _pianta["partenze"]
	# A SQUADRE si comincia tutti insieme, ma si rientra sparsi: le partenze non sono posti di rientro.
	for i in partenze.size() if not Mappe.a_squadre(_mappa) else 0:
		_rinascite.append({"dove": _dove_partenza(i), "giro": float(partenze[i]["giro"])})
	# Una mappa a posti li ha scritti nella pianta: quattro per posto, le partenze comprese.
	if _pianta.has("ricomparse"):
		for r: Dictionary in _pianta["ricomparse"]:
			var dove := Vector3(float(r["dove"][0]), float(r["quota"]) + 0.4, float(r["dove"][1]))
			if not _rinascite.any(func(c: Dictionary) -> bool: return dove.is_equal_approx(c["dove"])):
				_rinascite.append({"dove": dove, "giro": float(r["giro"])})
		for r: Array in Mappe.dati(_mappa).get("ricomparse_in_piu", []):
			_rinascite.append({"dove": Vector3(r[0], r[1] + 0.4, r[2]), "giro": float(r[3])})
		return
	# Muri e rampe letti una volta sola, e per ogni pavimento solo quelli alla sua
	# altezza: sul PC la prima stesura costava 50-68 ms in un fotogramma.
	var muri: Array = []
	for m in _pianta["muri"]:
		muri.append([Vector2(float(m["centro"][0]), float(m["centro"][1])),
				Vector2(float(m["misura"][0]), float(m["misura"][1])) * 0.5,
				deg_to_rad(float(m.get("giro", 0.0))), float(m["quota"]),
				float(m["quota"]) + float(m["alto"])])
	var rampe: Array = []
	for r in _pianta["rampe"]:
		rampe.append([_punto(r["da"]), _punto(r["a"]), float(r["larghezza"]) * 0.5,
				minf(float(r["quota_da"]), float(r["quota_a"])),
				maxf(float(r["quota_da"]), float(r["quota_a"]))])
	var candidati: Array[Vector3] = []
	var zone: Array = _pianta["zone"]
	for z in zone.size():
		var quota := float(zone[z]["quota"])
		# Conta un muro che sta all'altezza del corpo (quelli che reggono il pavimento
		# finiscono sotto i piedi), e una rampa che passa da quella quota.
		var muri_qui := muri.filter(func(m: Array) -> bool:
				return m[3] < quota + Giocatore.ALTEZZA_CORPO + 0.2 and m[4] > quota + 0.05)
		var rampe_qui := rampe.filter(func(r: Array) -> bool:
				return r[4] > quota - 0.5 and r[3] < quota + Giocatore.ALTEZZA_CORPO + 0.5)
		for pezzo: PackedVector2Array in _pezzi[z]:
			var minimo := pezzo[0]
			var massimo := pezzo[0]
			for p in pezzo:
				minimo = minimo.min(p)
				massimo = massimo.max(p)
			var x := minimo.x + PASSO_RINASCITE * 0.5
			while x < massimo.x:
				var y := minimo.y + PASSO_RINASCITE * 0.5
				while y < massimo.y:
					if _buon_posto_per_rinascere(Vector2(x, y), pezzo, muri_qui, rampe_qui):
						candidati.append(Vector3(x, quota + 0.4, y))
					y += PASSO_RINASCITE
				x += PASSO_RINASCITE
	var lontananza: Array[float] = []
	for c in candidati:
		var vicino := INF
		for r in _rinascite:
			vicino = minf(vicino, c.distance_to(r["dove"]))
		lontananza.append(vicino)
	while _rinascite.size() < RINASCITE and not candidati.is_empty():
		var migliore := 0
		for i in candidati.size():
			if lontananza[i] > lontananza[migliore]:
				migliore = i
		var preso := candidati[migliore]
		_rinascite.append({"dove": preso, "giro": NAN})
		candidati.remove_at(migliore)
		lontananza.remove_at(migliore)
		for i in candidati.size():
			lontananza[i] = minf(lontananza[i], candidati[i].distance_to(preso))


## `muri`: `[centro, mezze misure, giro, quota, cima]`; `rampe`: `[da, a, mezza
## larghezza, quota bassa, quota alta]` — già scelti per la quota del pavimento.
func _buon_posto_per_rinascere(punto: Vector2, pezzo: PackedVector2Array, muri: Array,
		rampe: Array) -> bool:
	if not Geometry2D.is_point_in_polygon(punto, pezzo):
		return false
	for i in pezzo.size():
		var orlo := Geometry2D.get_closest_point_to_segment(punto, pezzo[i], pezzo[(i + 1) % pezzo.size()])
		if punto.distance_to(orlo) < MARGINE_BORDO:
			return false
	for m: Array in muri:
		var locale: Vector2 = (punto - (m[0] as Vector2)).rotated(m[2])
		if (locale.abs() - (m[1] as Vector2)).max(Vector2.ZERO).length() < MARGINE_MURI:
			return false
	for r: Array in rampe:
		var asse := Geometry2D.get_closest_point_to_segment(punto, r[0], r[1])
		if punto.distance_to(asse) < float(r[2]) + MARGINE_BORDO:
			return false
	return true


## Quanto guarda in giù chi ricompare, in gradi.
const PENDENZA_RICOMPARSA := -4.0


## Verso dove guarda chi ricompare. In gara la sua bandiera, col verso che dà il posto di
## ripartenza; nello scontro e nella PALLA il verso libero, **in tutti e 24 i posti** (tappa
## 12, E1): nelle sei partenze valeva il verso scritto nella pianta, e alla partenza 1 il
## muro stava a un metro dietro la camera (misura E0).
func _verso_alla_ricomparsa(posto: Dictionary) -> float:
	var giro: float = posto["giro"]
	if _gara and not is_nan(giro):
		return giro
	# Si cerca una volta sola per posto: i solidi non cambiano.
	if not posto.has("verso"):
		posto["verso"] = _verso_libero(posto["dove"])
	return posto["verso"]


## Un posto per volta, sotto al conto alla rovescia: cercare il verso costa una decina di millesimi di secondo, in fondo
## alle grotte cento, e così non si paga mai mentre si gioca. Fino al 26/12/2026 si cercavano sotto al primo «FUORI!»: venti
## fotogrammi lunghi di fila, e la nitidezza (`Resa`) li prendeva per una scena che pesa. Lì si finisce quello che manca.
##
## Solo dopo un `FOTOGRAMMA_CORTO`, in secondi: dove la macchina è già in affanno il conto alla rovescia si allungherebbe.
const FOTOGRAMMA_CORTO := 0.04


func _cerca_un_verso() -> void:
	for posto in _rinascite:
		if not posto.has("verso"):
			_verso_alla_ricomparsa(posto)
			return


## Verso dove guarda chi rinasce: dove si vede più lontano, fra ventiquattro direzioni,
## all'altezza degli occhi — **ma solo fra quelle con tutto il braccio della camera libero
## alle spalle** (tappa 12, E1, approvata il 10/11/2026). Senza, in quattro-cinque posti su
## ventiquattro il verso più aperto davanti aveva un muro a uno-due metri dietro: il braccio
## si accorciava sotto i 2,2 m, il personaggio si nascondeva (`Giocatore._aggiorna_camera`) e
## restava il muro a mezzo schermo (misura E0, `tools/misura_braccio.gd`). Dove nessun verso
## ha il braccio intero vince quello con più spazio dietro.
##
## **E solo dove si corre dritto** (`STRADA_DAVANTI`, tappa 20, passo D): si vede lontano anche sopra un muretto o fra due
## blocchi, e di lì non si passa. Se con la camera a posto non si può, vince la strada: da un posto stretto la camera ha
## imparato a guardare lo stesso (tappa 18, passo 7).
func _verso_libero(dove: Vector3) -> float:
	var occhi := dove + Vector3(0, Giocatore.ALTEZZA_OCCHI - 0.4, 0)
	var spazio := get_world_3d().direct_space_state
	var versi: Array[Dictionary] = []
	for k in 24:
		var verso := _davanti(15.0 * k)
		var colpo := spazio.intersect_ray(PhysicsRayQueryParameters3D.create(occhi,
				occhi + verso * 40.0, Strati.SOLIDO))
		var dietro := _braccio_libero(spazio, occhi, verso)
		var intero := dietro >= Giocatore.BRACCIO_TERZA - 0.05
		# Prima quelli che paiono liberi: la corsa a vuoto costa, e lì riesce quasi sempre.
		versi.append({"giro": 15.0 * k, "voto": 25.0 * Strada.pare_libero(self, dove, verso, STRADA_DAVANTI)
				+ (100.0 if intero else dietro)
				+ (0.0 if not intero else 40.0 if colpo.is_empty() else occhi.distance_to(colpo["position"]))
				- (PESO_DEL_PALO if palo_in_mezzo(spazio, occhi, verso) else 0.0)})
	versi.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["voto"] > b["voto"])
	for v in versi:
		if _si_corre(dove, v["giro"]):
			return v["giro"]
	return versi[0]["giro"]


## Quanto braccio della camera c'è alle spalle di chi guarda verso `verso`: la stessa sfera
## che fa scorrere il giocatore, dagli occhi alla spalla destra e poi indietro, alzata di
## quanto alza la camera lo sguardo in giù della ricomparsa.
func _braccio_libero(spazio: PhysicsDirectSpaceState3D, occhi: Vector3, verso: Vector3) -> float:
	var sfera := SphereShape3D.new()
	sfera.radius = Giocatore.RAGGIO_CAMERA
	var domanda := PhysicsShapeQueryParameters3D.new()
	domanda.shape = sfera
	domanda.collision_mask = Strati.SOLIDO
	domanda.exclude = [_giocatore.get_rid()]
	var spalla := verso.cross(Vector3.UP) * Giocatore.SPALLA_TERZA + Vector3.UP * Giocatore.SOPRA_TERZA
	domanda.transform = Transform3D(Basis.IDENTITY, occhi)
	domanda.motion = spalla
	var da := occhi + spalla * spazio.cast_motion(domanda)[0]
	var giu := deg_to_rad(-PENDENZA_RICOMPARSA)
	var indietro := (-verso * cos(giu) + Vector3.UP * sin(giu)) * Giocatore.BRACCIO_TERZA
	domanda.transform = Transform3D(Basis.IDENTITY, da)
	domanda.motion = indietro
	return spazio.cast_motion(domanda)[0] * Giocatore.BRACCIO_TERZA


## **Appena si compare non si ha un palo davanti** (1/01/2027). I pali non spostano la camera da dietro: a una rinascita del PAESE ne copriva uno mezzo personaggio, a un'altra stava sul
## mirino a tre metri. Fra la camera e chi compare, dal personaggio al mirino, e sul mirino nei primi `PALO_DAVANTI` metri. Vale più di quanto lontano si vede, meno della strada.
const PALO_DAVANTI := 5.0
const PESO_DEL_PALO := 60.0


func palo_in_mezzo(spazio: PhysicsDirectSpaceState3D, occhi: Vector3, verso: Vector3) -> bool:
	if sottili.is_empty():
		return false
	# Due cunei dalla camera, nel suo verso (x a destra, −z davanti): uno che tiene chi compare, da mezzo passo a sinistra fino al mirino, e uno stretto sul mirino, fin dove conta. Un'asta
	# larga quattro dita fra due raggi ci passa, in un cuneo no.
	if _cunei.is_empty():
		var lungo := Giocatore.BRACCIO_TERZA + PALO_DAVANTI
		for c: Array in [[-Giocatore.SPALLA_TERZA - 0.4, 0.3, Giocatore.BRACCIO_TERZA], [-0.07 * lungo, 0.07 * lungo, lungo]]:
			var cuneo := ConvexPolygonShape3D.new()
			cuneo.points = [Vector3(c[0], 0.3, -c[2]), Vector3(c[1], 0.3, -c[2]), Vector3(c[0], -0.3, -c[2]), Vector3(c[1], -0.3, -c[2]), Vector3(-0.02, 0, 0), Vector3(0.02, 0, 0)]
			_cunei.append(cuneo)
	var guarda := Basis(verso.cross(Vector3.UP), Vector3.UP, -verso) * Basis(Vector3.RIGHT, deg_to_rad(PENDENZA_RICOMPARSA))
	var domanda := PhysicsShapeQueryParameters3D.new()
	domanda.collision_mask = Strati.SOLIDO
	domanda.transform = Transform3D(guarda, occhi + guarda * Vector3(Giocatore.SPALLA_TERZA, 0, Giocatore.BRACCIO_TERZA) + Vector3.UP * Giocatore.SOPRA_TERZA)
	for cuneo in _cunei:
		domanda.shape = cuneo
		if spazio.intersect_shape(domanda).any(func(u: Dictionary) -> bool: return sottili.has(u["rid"])):
			return true
	return false


static var _cunei: Array[ConvexPolygonShape3D] = []


## Da quel punto si vede quel corpo? Lo stesso raggio con cui l'avversario decide
## se ha la linea libera per sparare, e per lo stesso motivo.
func _in_vista(da: Vector3, chi: Node3D) -> bool:
	var occhi := da + Vector3(0, Giocatore.ALTEZZA_OCCHI - 0.4, 0)
	var petto := chi.global_position + Vector3(0, Avversario.ALTEZZA_PETTO, 0)
	var domanda := PhysicsRayQueryParameters3D.create(occhi, petto, Strati.SOLIDO)
	return get_world_3d().direct_space_state.intersect_ray(domanda).is_empty()


func _applica_regola() -> void:
	var strato := Strati.OSTACOLO if _solo_sponde else Strati.MONDO
	for muro in get_tree().get_nodes_in_group(Muratura.GRUPPO_MURI):
		if muro is CollisionObject3D:
			(muro as CollisionObject3D).collision_layer = strato
	if _bottone_sponde != null:
		_bottone_sponde.text = "SPONDE" if _solo_sponde else "TUTTO"


func _aggiorna_righe() -> void:
	if _comandi == null:
		return
	var visuale := "prima persona" if _giocatore != null and _giocatore.in_prima_persona() else "terza persona"
	if _sfida:
		# La riga alta non ripete la classifica, che sta due dita sotto: dice
		# **quanto manca**, che dalla decisione 19 è un tempo e non dei punti.
		if _finita:
			_comandi.scrivi_alto("FINITA · sei %d° su %d" %
					[posizione_mia(), _concorrenti.size()])
		else:
			_comandi.scrivi_alto("%d° · %s" % [posizione_mia(), tempo_scritto()])
		_comandi.scrivi_basso("%d avversari · %s · %s · %s · dardo %s %d m/s · %d fps" % [
			_concorrenti.size() - 1,
			Avversario.TARATURE[_livello]["nome"],
			String(_pianta["partenze"][_partenza]["nome"]), visuale,
			CANDIDATI[_candidato]["nome"], int(round(Proiettile.velocita)),
			Engine.get_frames_per_second()])
		return
	_comandi.scrivi_alto("%d punti" % _punteggio)
	var migliore := "—" if _migliore == 0 else "%d con %d muri" % [_migliore, _migliore_muri]
	_comandi.scrivi_basso("%s · %s · miglior colpo: %s · %s · dardo %s %d m/s · %d fps" % [
		"rimbalza solo sulle sponde" if _solo_sponde else "rimbalza tutto",
		String(_pianta["partenze"][_partenza]["nome"]), migliore, visuale,
		CANDIDATI[_candidato]["nome"], int(round(Proiettile.velocita)),
		Engine.get_frames_per_second()])


func _cambia_colore() -> void:
	_candidato = (_candidato + 1) % CANDIDATI.size()
	Proiettile.colore_riservato = CANDIDATI[_candidato]["colore"]
	if _giocatore != null:
		_giocatore.aggiorna_colore()
	_comandi.annuncia(String(CANDIDATI[_candidato]["nome"]).to_upper())


func _su_bersaglio_centrato(punti: int, muri: int) -> void:
	_punteggio += punti
	if punti > _migliore:
		_migliore = punti
		_migliore_muri = muri
	_comandi.annuncia(Comandi.annuncio_del_colpo(punti, muri))


## Lo chiama ogni dardo che parte (`Proiettile.lancia`).
func dardo_partito(dardo: Proiettile) -> void:
	dardo.rimbalzato.connect(_su_rimbalzo)
	if dardo.tiratore == _giocatore:
		dardo.rimbalzato.connect(func(_dove: Vector3, _normale: Vector3, _muri: int) -> void: _di_sponda = true)
	# I colpi sparati da ognuno, dal VIA alla fine: per la classifica finale, «7 su 31».
	var riga := _riga_di(dardo.tiratore)
	if riga >= 0 and _sfida and not _finita and _conto <= 0.0:
		_concorrenti[riga]["tiri"] = int(_concorrenti[riga].get("tiri", 0)) + 1


# ------------------------------------------------------------------ gli anelli

func _prepara_gli_anelli() -> void:
	var forma := TorusMesh.new()
	forma.inner_radius = 0.24
	forma.outer_radius = 0.34
	forma.rings = 20
	forma.ring_segments = 5
	for i in ANELLI_IN_RISERVA:
		var anello := MeshInstance3D.new()
		anello.mesh = forma
		var materiale := StandardMaterial3D.new()
		materiale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		materiale.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		materiale.albedo_color = Color(NEON_SPONDA.r, NEON_SPONDA.g, NEON_SPONDA.b, 0.0)
		materiale.disable_receive_shadows = true
		anello.material_override = materiale
		anello.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		anello.visible = false
		add_child(anello)
		_anelli.append(anello)
		_vita_anelli.append(0.0)


func _su_rimbalzo(punto: Vector3, normale: Vector3, _muri: int) -> void:
	var quale := _prossimo_anello
	_prossimo_anello = (_prossimo_anello + 1) % ANELLI_IN_RISERVA
	var anello := _anelli[quale]
	_vita_anelli[quale] = VITA_ANELLO
	anello.visible = true
	anello.scale = Vector3.ONE * 0.5
	anello.rotation = Vector3.ZERO
	anello.global_position = punto + normale * 0.05
	if absf(normale.dot(Vector3.UP)) < 0.999:
		anello.look_at_from_position(anello.global_position, anello.global_position + normale,
				Vector3.UP, true)
		anello.rotate_object_local(Vector3.RIGHT, PI * 0.5)


func _respiro_degli_anelli(delta: float) -> void:
	for i in _anelli.size():
		if _vita_anelli[i] <= 0.0:
			continue
		_vita_anelli[i] -= delta
		var anello := _anelli[i]
		if _vita_anelli[i] <= 0.0:
			anello.visible = false
			continue
		var quanto := 1.0 - _vita_anelli[i] / VITA_ANELLO
		anello.scale = Vector3.ONE * (0.5 + quanto * 2.9)
		var materiale: StandardMaterial3D = anello.material_override
		materiale.albedo_color.a = Disegno.velo(Color(NEON_SPONDA, 0.95 * (1.0 - quanto))).a

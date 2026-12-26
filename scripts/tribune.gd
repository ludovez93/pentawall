class_name Tribune
extends RefCounted

## **Le tribune fuori dal perimetro** (tappa 14, blocco A, 14/11/2026). Dalla diagnosi
## sulla pubblicità di riferimento (`ricerca-grezza/stato-2026-11-14/fable-pubblicita.md`):
## da loro si guarda chi gioca davanti a un mondo pieno, da noi dietro ai personaggi
## c'erano rocce e cielo. Sui due lati dell'arena aperta che si vedono dalla partenza
## (nord e ovest), sopra il muro del perimetro, ci sono:
## - **la fascia dei cartelloni**, tre marchi inventati ripetuti;
## - **cinque file di pubblico**, nelle maglie dei concorrenti;
## - **il tabellone grande** in mezzo alla tribuna, coi primi tre e i loro punti.
##
## Dalla tappa 18 la forma è cotta (`VestitoArena`, parte SPALTI): qui restano **le misure**, che legge chi la modella
## (`tools/esporta_arena.gd`), e quello che si muove giocando — il tifo, i festoni, le scritte. Il pubblico sta in quattro
## pezzi, due per lato, che saltano sfasati: sembra una folla invece di un blocco che si alza.
##
## Niente collisioni: sta tutto oltre il muro, dove non arriva nessuno.

## I lati con la tribuna, in quarti di giro attorno alla verticale: 0 è il nord, 1 l'ovest.
const LATI := [0, 1]
## Dove sta il tabellone lungo ogni lato, in metri dal centro (nel verso del lato).
const TABELLONE_LUNGO := {0: -19.0, 1: 19.0}

const LUNGA := 74.0
const FILE := 5
const PASSO_FILA := 1.3
const GRADINO := 0.7
## La quota del primo gradone: sopra la fascia dei cartelloni.
const PRIMA_FILA := 5.75
## Il filo esterno del perimetro, e quanto ne sta fuori la fascia, e poi il primo gradone.
const BORDO := 40.8
const FASCIA_FUORI := 0.45
const GRADONI_FUORI := 1.1

const CARTELLONE := Vector2(5.0, 1.45)
const PASSO_CARTELLONE := 5.2
const QUOTA_CARTELLONE := 4.2

const TABELLONE := Vector3(13.0, 5.6, 0.9)
const QUOTA_TABELLONE := 6.6

## Quanto dura il tifo in secondi e quanto salta il pubblico.
const TIFO := 1.3
const SALTO := 0.42


## Le misure per chi modella.
static func misure() -> Dictionary:
	return {"lati": LATI, "lunga": LUNGA, "file": FILE, "passo_fila": PASSO_FILA, "gradino": GRADINO, "prima_fila": PRIMA_FILA,
			"fascia": BORDO + FASCIA_FUORI, "gradoni": BORDO + GRADONI_FUORI, "cartellone": [CARTELLONE.x, CARTELLONE.y],
			"passo_cartellone": PASSO_CARTELLONE, "quota_cartellone": QUOTA_CARTELLONE,
			"tabellone": [TABELLONE.x, TABELLONE.y, TABELLONE.z], "quota_tabellone": QUOTA_TABELLONE,
			"tabellone_lungo": LATI.map(func(k: int) -> float: return TABELLONE_LUNGO[k])}


## La faccia dello schermo di un lato: l'origine nel mezzo, +Z verso il campo.
static func schermo(lato: int) -> Transform3D:
	var giro := Basis(Vector3.UP, PI * 0.5 * float(lato))
	return Transform3D(giro, giro * Vector3(TABELLONE_LUNGO[lato], QUOTA_TABELLONE + TABELLONE.y * 0.5,
			-(BORDO + GRADONI_FUORI + PASSO_FILA * 1.5) + TABELLONE.z * 0.5 + 0.03))


## Il filo del festone di un lato, a cui le bandierine sono appese: il pezzo cotto è scritto intorno a lui, e dondola
## girandoci attorno.
static func filo(lato: int) -> Transform3D:
	var giro := Basis(Vector3.UP, PI * 0.5 * float(lato))
	return Transform3D(giro, giro * Vector3(0, PRIMA_FILA + GRADINO * float(FILE) + 1.85,
			-(BORDO + GRADONI_FUORI + PASSO_FILA * float(FILE) - 0.14)))


## Tutto quello che un tabellone può scrivere: le sue righe nascono con questo addosso, così le lettere si fanno preparando
## l'arena e non una alla volta in partita (`LettereVisiera`).
const LETTERE := "0123456789:°. suABCEFGILMNOPQRSTUVZ"


## Scrive i tabelloni: in testa la modalità e il tempo, sotto i primi tre coi punti.
## `righe` è la classifica dell'arena (`nome` e quello che `Comandi.valore_di` ne legge).
## Quello delle mappe a posti (`Vestito`) ha i punti in una colonna sua, `punti`: nelle righe restano i nomi.
static func scrivi(radice: Node, testa: String, righe: Array) -> void:
	if radice == null:
		return
	for tabellone in radice.get_children():
		if not String(tabellone.name).begins_with("tabellone"):
			continue
		_scrivi_riga(tabellone, 0, testa)
		var colonna := tabellone.get_node_or_null("punti") as Label3D
		var punti := PackedStringArray()
		for i in 3:
			var testo := ""
			if i < righe.size():
				testo = "%d  %s" % [i + 1, String(righe[i]["nome"])]
				punti.append(Comandi.valore_di(righe[i]))
				if colonna == null:
					testo += "  " + punti[i]
			_scrivi_riga(tabellone, i + 1, testo)
		if colonna != null and colonna.text != "\n".join(punti):
			colonna.text = "\n".join(punti)


## Il pubblico salta: lo chiama l'arena quando la classifica cambia, e per tutta la festa
## del podio (`durata`, in secondi). Un tifo più corto non accorcia quello che c'è già.
static func tifa(radice: Node, durata := TIFO) -> void:
	if radice != null:
		radice.set_meta("tifo", maxf(float(radice.get_meta("tifo", 0.0)), durata))


## Quello che si muove sulle tribune, a ogni fotogramma: i festoni che dondolano sempre,
## e i quattro gruppi del pubblico che saltano sfasati finché dura il tifo. Sono nodi interi
## che si spostano: nessuno shader, niente da ricalcolare.
static func muovi(radice: Node, tempo: float, delta: float) -> void:
	if radice == null:
		return
	var tifo := maxf(float(radice.get_meta("tifo", 0.0)) - delta, 0.0)
	radice.set_meta("tifo", tifo)
	for figlio in radice.get_children():
		var nome := String(figlio.name)
		if nome.begins_with("festone"):
			(figlio as Node3D).rotation.x = 0.16 * sin(tempo * 1.7 + float(figlio.get_index()))
		elif nome.begins_with("pubblico"):
			var sfasa := float(nome.to_int()) * 2.1
			(figlio as Node3D).position.y = SALTO * minf(tifo / 0.3, 1.0) * absf(sin(tempo * 9.0 + sfasa)) if tifo > 0.0 else 0.0


## Quante figurine ci sono: `spalti` quelli di fuori, `gradinata` quella dentro l'arena. Serve al collaudo.
static func quante(radice: Node, dove: String) -> int:
	return int((radice.get_meta("persone", {}) as Dictionary).get(dove, 0)) if radice != null else 0


# ------------------------------------------------------------------ dentro

static func _scrivi_riga(tabellone: Node, quale: int, testo: String) -> void:
	var riga := tabellone.get_node_or_null("riga_%d" % quale) as Label3D
	if riga != null and riga.text != testo:
		riga.text = testo

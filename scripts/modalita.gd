class_name Modalita
extends RefCounted

## **La modalità della partita** (tappa 11, blocco D, accettate il 05/10/2026). Nel 1999
## erano tre — PointBlast, SpeedBlast, BallBlast — e due giravano nella stessa arena
## (`RICERCA-ORIGINALE.md` § 2). Da noi: SCONTRO, la partita a punti di sempre; GARA,
## sette bandiere in ordine (`Bandiere`); PALLA, sei palle colorate e la dorata da lanciare
## in porta (`Palle`); e dal 30/12/2026 A SQUADRE, sei contro sei (`Squadre`), chiesta da Ludovico.
##
## Si sceglie sulla Home, con la riga sopra GIOCA, e resta salvata sul telefono come
## l'aspetto: chi gioca la gara la ritrova la volta dopo.

## **Quanti per squadra.** Se sul telefono dodici in campo non tengono, si scrive 5: partenze, divise, classifica finale e collaudi seguono da soli.
const PER_SQUADRA := 6
## A SQUADRE vince chi arriva per primo a tanti eliminati, o chi è avanti allo scadere.
const TRAGUARDO := 40

const FILE := "user://modalita.cfg"
const NOMI: Array[String] = ["SCONTRO", "GARA", "PALLA", "A SQUADRE"]
## Come si chiamano nell'indirizzo della pagina, nella sonda e nel file dei consigli già visti.
const CHIAVI: Array[String] = ["scontro", "gara", "palla", "squadre"]
## Che cosa si fa, in una riga: sta sulla Home, sotto alla parola.
const RIGHE: Array[String] = ["Tre minuti: vince chi fa più punti.", "Sette bandiere, in ordine.", "Prendi le palle e fai gol.",
		"Dieci minuti: vince chi arriva a %d, o ne elimina di più." % TRAGUARDO]
const SCONTRO := 0
const GARA := 1
const PALLA := 2
const SQUADRE := 3

static var _scelta := -1


## La modalità in uso: letta una volta dal telefono, poi tenuta in memoria.
static func scelta() -> int:
	if _scelta < 0:
		var cfg := ConfigFile.new()
		_scelta = int(cfg.get_value("modalita", "scelta", SCONTRO)) if cfg.load(FILE) == OK else SCONTRO
		_scelta = clampi(_scelta, 0, NOMI.size() - 1)
	return _scelta


static func scegli(quale: int) -> void:
	_scelta = clampi(quale, 0, NOMI.size() - 1)
	var cfg := ConfigFile.new()
	cfg.set_value("modalita", "scelta", _scelta)
	cfg.save(FILE)


## Si gioca, o si sta per giocare, a squadre.
static func a_squadre() -> bool:
	return scelta() == SQUADRE


static func nome() -> String:
	return NOMI[scelta()]


## I nomi com'è scritta una parola: «Scontro».
static func parole() -> Array[String]:
	var fuori: Array[String] = []
	for n in NOMI:
		fuori.append(Esito.nome(n))
	return fuori

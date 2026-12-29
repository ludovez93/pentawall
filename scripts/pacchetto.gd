class_name Pacchetto
extends RefCounted

## **Le mappe pesanti stanno in un file a parte** (tappa 23, 27/12/2026). Nella pagina il gioco pesa quello che pesava prima;
## il castello sta in pacchetti suoi (due o più, di fila, con una barra sola), che si scaricano quando lo si sceglie, restano sul telefono e si riscaricano solo se cambiano, uno per uno.
##
## Lo scaricamento lo fa la pagina (`pwPacchetti`, in `web/pagina.html`): qui le si chiede a che punto è, e quando il file è
## arrivato lo si aggiunge al gioco (`monta`). Nell'app per iPhone, sul PC e nei collaudi i file ci sono già, e questo non fa niente.

## A che punto è, come lo dice la pagina.
const CERCA := "cerca"        ## sta guardando se è già sul telefono
const MANCA := "manca"        ## è da scaricare
const QUI := "qui"            ## è sul telefono, basta aprirlo
const ARRIVA := "arriva"      ## si sta scaricando
const FERMO := "fermo"        ## non è arrivato: `perche` dice come mai
const PRONTO := "pronto"      ## è accanto al gioco, da montare

## Chi risponde al posto della pagina, nei collaudi: un oggetto con `stato`, `prendi`, `lascia` e `percorso` (i file da montare, divisi da «|»).
static var finta: Object = null
static var _pagina: Object = null


static func _chi() -> Object:
	if finta != null:
		return finta
	if _pagina == null and OS.has_feature("web"):
		_pagina = JavaScriptBridge.get_interface("pwPacchetti")
	return _pagina


## La pagina conosce il pacchetto di questa mappa.
static func c_e(chiave: String) -> bool:
	return _chi() != null and str(_chi().call("percorso", chiave)) != ""


## A che punto è: `[come, MB fatti, MB in tutto, perché è fermo]`.
static func stato(chiave: String) -> Array:
	var detto := str(_chi().call("stato", chiave)).split("|")
	return [detto[0], float(detto[1]), float(detto[2]), detto[3]]


## Scarica, o riprende da dov'era; se è già sul telefono lo apre e basta.
static func prendi(chiave: String) -> void:
	_chi().call("prendi", chiave)


## Non serve più: quello che stava arrivando si butta.
static func lascia(chiave: String) -> void:
	if c_e(chiave):
		_chi().call("lascia", chiave)


## Aggiunge i file al gioco. Quelli che il gioco ha già restano i suoi.
static func monta(chiave: String) -> bool:
	for file in str(_chi().call("percorso", chiave)).split("|"):
		if not ProjectSettings.load_resource_pack(file, false):
			return false
	return Mappe.pronta(chiave)


## **A che punto è il montaggio**, per una mappa a parte: la pagina lo manda alla sonda con la memoria del motore, e se muore lì lo dice alla riapertura.
static func segna(punto: String) -> void:
	if finta == null and c_e(Arena.mappa):
		_pagina.call("segna", Arena.mappa, punto)


## Due parole accanto al nome della mappa, finché non è sul telefono; vuoto se non c'è niente da dire.
static func parola(chiave: String) -> String:
	if Mappe.pronta(chiave) or not c_e(chiave):
		return ""
	var s := stato(chiave)
	match s[0]:
		MANCA:
			return "%d MB da scaricare" % ceili(s[2]) if s[2] > 0.0 else "" # c'è già, ma la volta prima la pagina è morta aprendola: aspetta GIOCA
		ARRIVA:
			return a_che_punto(s)
		FERMO:
			return "scaricamento interrotto"
	return ""


## «scaricati 23 MB su 52».
static func a_che_punto(s: Array) -> String:
	return "scaricati %d MB su %d" % [floori(s[1]), ceili(s[2])]

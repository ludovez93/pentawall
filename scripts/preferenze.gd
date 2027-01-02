class_name Preferenze
extends RefCounted

## **Le impostazioni e i record, in un posto solo** (tappa 20, passo C1, 26/12/2026).
##
## Chi le vuole sapere chiama `leggi("mira")`, chi le cambia `scrivi("mira", 1.3)`: si salvano sul
## telefono e valgono subito. La schermata per cambiarle le chiede qui e non tiene niente di suo.
## Chi mostra qualcosa che dipende da loro guarda `giro`: cresce a ogni cambio, e allora si rifà.
##
## I valori di partenza sono il gioco com'era il giorno prima, tranne la mira (`MIRA_DI_SERIE`).

## Il file. I collaudi ne usano uno loro: girano insieme, e quello del telefono non si tocca.
static var file := "user://preferenze.cfg"

const DI_SERIE := {
	"mira": MIRA_DI_SERIE,       ## quante volte `Comandi.SENSIBILITA`, da MIRA_MINIMA a MIRA_MASSIMA
	"visuale": "dietro",         ## da dove si guarda (tappa 25): «dietro» o «occhi»
	"mano": "destra",            ## la mano che spara: «destra» o «sinistra»
	"bottoni": "normali",        ## «piccoli», «normali», «grandi»
	"sparo": "raffica",          ## tappa 26: «raffica» o «uno» (un colpo alla volta, com'era)
	"aiuto": "normale",          ## l'aiuto alla mira: «spento», «leggero», «normale» (`AIUTI`)
	"vibrazione": true,
	"musica": 1.0,               ## i tre volumi, da 0 a 1
	"effetti": 1.0,
	"voce": 1.0,
	"qualita": "automatica",     ## «automatica», «alta», «leggera» (`Resa`)
	"dettagli": "tutti",         ## nel castello: «tutti» o «pochi» (`AltoLivello`)
	"fluidita": 60,              ## 60 o 30 fotogrammi al secondo
}
## **La velocità di partenza della mira** (tappa 20, «il girare è un po’ lento»). Le guide di Call of Duty Mobile e di PUBG
## Mobile si regolano tutte così: una strisciata del pollice deve girarti di 180°. Alla velocità di prima (1,0) sull'iPhone
## 17 Pro 5 centimetri facevano 105° e il mezzo schermo 152°: non ci si girava mai. Così fanno 142° e 206°.
## Il numero salvato è lo stesso di prima: chi aveva scelto la sua velocità la ritrova.
const MIRA_DI_SERIE := 1.35
const MIRA_MINIMA := 0.4
const MIRA_MASSIMA := 2.8
## Il cursore della mira, da 0 a 1: a metà c'è la velocità di serie, e di qua e di là si arriva alle due estreme.
const MIRA_A_META := 0.5
## Quanto crescono i bottoni in partita.
const MISURE := {"piccoli": 0.86, "normali": 1.0, "grandi": 1.2}

## Quanto conta l'aiuto alla mira (`Giocatore._accompagna`): uno è tutto, com'è sempre stato; a zero non c'è nemmeno il cerchio bianco.
const AIUTI := {"spento": 0.0, "leggero": 0.5, "normale": 1.0}

## I record di ogni modalità. Il tempo è il solo che migliora scendendo; zero vuol dire «ancora niente».
const RECORD := {
	Modalita.SCONTRO: ["punti", "colpi", "eliminazioni"],
	Modalita.GARA: ["tempo", "colpi", "eliminazioni"],
	Modalita.PALLA: ["punti", "gol", "colpi", "eliminazioni"],
	Modalita.SQUADRE: ["colpi", "eliminazioni"],
}

## **Il profilo di chi gioca** (2/01/2027) sta tutto in un blocco solo del file, `[profilo]`: un domani si potrà legare a un account.
const PROFILO := "profilo"
## I punti esperienza di una partita finita: 100, più 5 per ogni colpo a segno, più 50 se si vince.
const A_PARTITA := 100
const A_COLPO := 5
const A_VITTORIA := 50
## Il secondo livello ne vuole 300, ognuno dopo 100 in più, e mai più di 1000: a ogni partita la barra si muove di almeno un decimo.
const PRIMO_LIVELLO := 300
const IN_PIU := 100
const LIVELLO_PIENO := 1000
## Oltre questo il numero salvato è rovinato.
const TROPPI := 1.0e9

## I tre canali del suono, coi nomi delle loro voci qui sopra.
const CANALI := {"musica": &"Musica", "effetti": &"Effetti", "voce": &"Voce"}

static var giro := 0
static var _vibra_qui := -1
static var _cfg: ConfigFile = null


static func leggi(voce: String) -> Variant:
	var valore: Variant = _dati().get_value("impostazioni", voce, DI_SERIE[voce])
	return valore if typeof(valore) == typeof(DI_SERIE[voce]) else DI_SERIE[voce]


static func scrivi(voce: String, valore: Variant) -> void:
	prova(voce, valore)
	_dati().save(file)


## Vale subito ma non si salva: è il dito che sta ancora trascinando un cursore.
static func prova(voce: String, valore: Variant) -> void:
	_dati().set_value("impostazioni", voce, valore)
	applica()


## Quello che non sta in una schermata: volumi e fotogrammi al secondo. Si chiama anche all'apertura.
static func applica() -> void:
	giro += 1
	for voce: String in CANALI:
		var volume := clampf(float(leggi(voce)), 0.0, 1.0)
		var quale := _canale(CANALI[voce])
		AudioServer.set_bus_volume_db(quale, linear_to_db(maxf(volume, 0.0001)))
		AudioServer.set_bus_mute(quale, volume <= 0.0)
	Engine.max_fps = 30 if int(leggi("fluidita")) == 30 else 0


## Il canale con quel nome, che nasce la prima volta che serve.
static func _canale(nome: StringName) -> int:
	var quale := AudioServer.get_bus_index(nome)
	if quale < 0:
		AudioServer.add_bus()
		quale = AudioServer.bus_count - 1
		AudioServer.set_bus_name(quale, nome)
		AudioServer.set_bus_send(quale, &"Master")
	return quale


static func mira() -> float:
	return clampf(float(leggi("mira")), MIRA_MINIMA, MIRA_MASSIMA)


static func mira_dal_cursore(dove: float) -> float:
	return lerpf(MIRA_MINIMA, MIRA_DI_SERIE, dove / MIRA_A_META) if dove < MIRA_A_META \
			else lerpf(MIRA_DI_SERIE, MIRA_MASSIMA, (dove - MIRA_A_META) / (1.0 - MIRA_A_META))


static func cursore_dalla_mira(quanta: float) -> float:
	return inverse_lerp(MIRA_MINIMA, MIRA_DI_SERIE, quanta) * MIRA_A_META if quanta < MIRA_DI_SERIE \
			else MIRA_A_META + inverse_lerp(MIRA_DI_SERIE, MIRA_MASSIMA, quanta) * (1.0 - MIRA_A_META)


static func in_prima_persona() -> bool:
	return String(leggi("visuale")) == "occhi"


## Si spara a raffica (il dardo parte quando il dito scende, e finché si tiene si continua), o un colpo alla volta quando si alza.
static func a_raffica() -> bool:
	return String(leggi("sparo")) != "uno"


static func aiuto() -> float:
	return float(AIUTI.get(String(leggi("aiuto")), 1.0))


static func mancino() -> bool:
	return String(leggi("mano")) == "sinistra"


static func misura_dei_bottoni() -> float:
	return float(MISURE.get(String(leggi("bottoni")), 1.0))


## Se questo telefono sa vibrare da qui: il browser dell'iPhone no, e le impostazioni lo dicono invece di fare finta.
static func si_puo_vibrare() -> bool:
	if _vibra_qui < 0:
		_vibra_qui = 1
		if OS.has_feature("web"):
			_vibra_qui = 1 if bool(JavaScriptBridge.eval("typeof navigator.vibrate === 'function'", true)) else 0
	return _vibra_qui == 1


## Un tocco in mano, se la vibrazione è accesa. Dice se l'ha chiesto al telefono.
static func vibra(millisecondi: int) -> bool:
	if not bool(leggi("vibrazione")):
		return false
	Input.vibrate_handheld(millisecondi)
	return true


# ------------------------------------------------------------------ i record

## Il record di una modalità, o zero se non c'è ancora.
static func record(modo: int, voce: String) -> float:
	return _numero("record_%d" % modo, voce)


## Un numero salvato. Se è rovinato (una parola, un numero negativo o impossibile) vale zero: si riparte puliti.
static func _numero(blocco: String, voce: String) -> float:
	var valore: Variant = _dati().get_value(blocco, voce, 0.0)
	if not (valore is float or valore is int) or not is_finite(float(valore)) or float(valore) < 0.0 or float(valore) > TROPPI:
		return 0.0
	return float(valore)


## Una partita finita: `numeri` ha le voci di `RECORD[modo]` (un tempo a zero vuol dire «non arrivato»).
## Salva quelle migliori e rende com'era prima: `{voce: {"prima": float, "nuovo": bool}}`. Se dice anche se si è vinto
## (`vinta`), la partita va nel profilo, e `profilo` dice l'esperienza: `{"prima": int, "dopo": int}`. Con `sfide` (i numeri di `Sfide.numeri`) e
## `giorno` (quello in cui è cominciata) vanno avanti anche le sfide: il premio è esperienza, e `sfide` dice quali si sono mosse.
static func segna_la_partita(modo: int, numeri: Dictionary) -> Dictionary:
	var esito := {}
	for voce: String in RECORD[modo]:
		var prima := record(modo, voce)
		var adesso := float(numeri.get(voce, 0.0))
		var nuovo := adesso > 0.0 and (prima <= 0.0 or (adesso < prima if voce == "tempo" else adesso > prima))
		if nuovo:
			_dati().set_value("record_%d" % modo, voce, adesso)
		esito[voce] = {"prima": prima, "nuovo": nuovo}
	if numeri.has("vinta"):
		var vinta := bool(numeri["vinta"])
		var era := profilo("esperienza")
		var adesso := era + A_PARTITA + A_COLPO * int(numeri.get("colpi", 0)) + (A_VITTORIA if vinta else 0)
		if numeri.has("sfide"):
			esito["sfide"] = Sfide.segna(String(numeri["giorno"]), numeri["sfide"])
			for s: Dictionary in esito["sfide"]:
				adesso += int(s["premio"]) if s["presa"] else 0
		_dati().set_value(PROFILO, "giocate", profilo("giocate") + 1)
		_dati().set_value(PROFILO, "vinte", profilo("vinte") + (1 if vinta else 0))
		_dati().set_value(PROFILO, "esperienza", adesso)
		esito["profilo"] = {"prima": era, "dopo": adesso}
	_dati().save(file)
	return esito


# ------------------------------------------------------------------ il profilo

## Le partite finite (`giocate`), quelle vinte (`vinte`) e i punti `esperienza`.
static func profilo(voce: String) -> int:
	return int(_numero(PROFILO, voce))


## **Con chi si gioca** (`Corpo.PERSONAGGI`): chi non ha mai scelto, o ha un nome che non c'è più, è «TU», la divisa di sempre.
static func personaggio() -> String:
	var chi: Variant = _dati().get_value(PROFILO, "personaggio", "TU")
	return chi if chi is String and Corpo.PERSONAGGI.has(chi) else "TU"


static func scegli_personaggio(chi: String) -> void:
	_dati().set_value(PROFILO, "personaggio", chi)
	_dati().save(file)


## A che livello si è con tanta esperienza, e quanta parte del livello è già fatta (da 0 a 1).
static func livello(esperienza: int) -> Dictionary:
	var quale := 1
	var serve := PRIMO_LIVELLO
	while serve < LIVELLO_PIENO and esperienza >= serve:
		esperienza -= serve
		quale += 1
		serve = mini(serve + IN_PIU, LIVELLO_PIENO)
	return {"livello": quale + esperienza / serve, "quota": float(esperienza % serve) / serve}


# ------------------------------------------------------------------ i consigli della prima volta

static func visto(consiglio: String) -> bool:
	return bool(_dati().get_value("visti", consiglio, false))


static func segna_visto(consiglio: String) -> void:
	_dati().set_value("visti", consiglio, true)
	_dati().save(file)


## «Ricomincia da capo»: impostazioni, record e consigli come il primo giorno.
static func ricomincia() -> void:
	_cfg = ConfigFile.new()
	_cfg.save(file)
	applica()


## Un altro file (i collaudi), o lo stesso riletto da capo.
static func usa(percorso: String) -> void:
	file = percorso
	_cfg = null


static func _dati() -> ConfigFile:
	if _cfg == null:
		_cfg = ConfigFile.new()
		_cfg.load(file)
	return _cfg

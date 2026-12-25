extends SceneTree

## Attrezzo di lavorazione: cerca **gli scatti**, non i fotogrammi al secondo.
##
## Nasce da un difetto riportato dal telefono il 26/08/2026: *«se faccio fuoco
## tante volte mentre mi muovo c'è qualche scatto dell'immagine»*. Uno scatto non
## si vede nella media — un fotogramma da 200 millisecondi ogni due secondi
## lascia la media quasi ferma e si sente benissimo sotto il pollice. Quindi qui
## si guarda la **coda della distribuzione**: il peggiore, il novantacinquesimo,
## e quanti fotogrammi sfondano le soglie.
##
## Si misura sempre **in coppia** (LEARNED.md 20): con la raffica e senza, nella
## stessa sessione e sulla stessa scena.
##
## Uso:  godot --path . -s tools/misura_scatti.gd -- angolo
##       godot --path . -s tools/misura_scatti.gd -- angolo senza-fuoco
##       godot --path . -s tools/misura_scatti.gd
##       godot --path . -s tools/misura_scatti.gd -- senza-fuoco
##       godot --path . -s tools/misura_scatti.gd -- arena partita
##       godot --path . -s tools/misura_scatti.gd -- arena partita insieme [mappa=piana]
##
## Con `partita` entrano in campo i cinque avversari della tappa 6: è il caso
## vero, e va misurato **insieme** a quello senza, o non si sa di chi è il costo.
##
## Con `insieme` (tappa 18, passo 5) è il caso peggiore: i cinque stanno davanti alla camera, e tutti e
## sei sparano nello stesso fotogramma, ogni mezzo secondo, e si prendono. Uno su tre esce.

const SECONDI := 12.0
const SOGLIA_LISCIO := 0.020   ## 20 ms: sopra, il movimento smette di essere liscio
const SOGLIA_SCATTO := 0.050   ## 50 ms: qui lo scatto si vede a occhio


func _initialize() -> void:
	_lavora()


func _lavora() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var argomenti := OS.get_cmdline_user_args()
	var quale := "poligono"
	for nome in ["angolo", "arena"]:
		if argomenti.has(nome):
			quale = nome
	var col_fuoco := not argomenti.has("senza-fuoco")
	var con_partita := argomenti.has("partita")

	if quale == "arena":
		Arena.mappa = Mappe.da_riga()
	var scena: Node = load("res://scenes/%s.tscn" % quale).instantiate()
	root.add_child(scena)
	for i in 60:
		await process_frame
	var giocatore: Giocatore = scena.call("giocatore")
	var quanti_bot := 0
	if con_partita and scena.has_method("avvia_sfida"):
		scena.call("avvia_sfida")
		# Si aspetta che la partita si sia messa in moto: i primi fotogrammi dopo
		# l'ingresso di cinque corpi sono i più cari di tutti, e misurarli qui
		# vorrebbe dire misurare l'apertura invece della partita.
		for i in 90:
			await process_frame
		quanti_bot = (scena.call("avversari") as Array).size()

	var insieme := argomenti.has("insieme")
	var prossima := 0.0
	if insieme:
		for bot: Avversario in scena.call("avversari"):
			bot.set_physics_process(false)
		scena.set("_prossima_riscelta", INF)

	var tempi := []
	var pezzi := 0
	var colpi := 0
	var picco_al_colpo := 0
	# Non basta sapere **quanti** fotogrammi sono lenti: serve sapere cosa stava
	# succedendo dentro. Un'ipotesi convincente sugli scatti e' gia' stata
	# smentita una volta (gli anelli), e le ipotesi costano piu' della misura.
	var diario := []
	var dardi_prima := 0
	var ultimo := Time.get_ticks_usec()
	var fine := ultimo + int(SECONDI * 1000000.0)
	var da_quando_ha_sparato := 999

	while Time.get_ticks_usec() < fine:
		await process_frame
		var adesso := Time.get_ticks_usec()
		var passo := float(adesso - ultimo) / 1000000.0
		ultimo = adesso
		tempi.append(passo)
		pezzi = maxi(pezzi, RenderingServer.viewport_get_render_info(root.get_viewport_rid(),
				RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
		# Ci si muove sempre: una scena ferma misura la scena più facile, non
		# quella vera — ed è **muovendosi** che il difetto è stato riportato.
		if insieme:
			prossima -= passo
			if prossima <= 0.0:
				prossima = 0.5
				_tutti_insieme(scena, giocatore)
				colpi += 6
				da_quando_ha_sparato = -1
		else:
			giocatore.gira(0.011, 0.0)
			giocatore.velocity.x = 4.0 * sin(float(tempi.size()) * 0.05)
		da_quando_ha_sparato += 1
		if col_fuoco and not insieme and giocatore.spara():
			colpi += 1
			da_quando_ha_sparato = 0
		# Il fotogramma **subito dopo** un colpo è quello in cui nascono le nove
		# risorse nuove del dardo: se gli scatti stanno lì, si vede da qui.
		if da_quando_ha_sparato <= 1 and passo > SOGLIA_SCATTO:
			picco_al_colpo += 1
		var dardi := get_nodes_in_group(Proiettile.GRUPPO).size()
		if passo > SOGLIA_LISCIO:
			diario.append("  %6.1f ms — dardi in volo %d (erano %d), colpo %d fotogrammi fa" % [
				passo * 1000.0, dardi, dardi_prima, da_quando_ha_sparato])
		dardi_prima = dardi

	tempi.sort()
	var somma := 0.0
	for t in tempi:
		somma += t
	var media: float = somma / float(tempi.size())
	var mediana: float = tempi[tempi.size() / 2]
	var novantacinque: float = tempi[int(float(tempi.size()) * 0.95)]
	var peggiore: float = tempi[tempi.size() - 1]
	var sopra_liscio := 0
	var sopra_scatto := 0
	for t in tempi:
		if t > SOGLIA_LISCIO:
			sopra_liscio += 1
		if t > SOGLIA_SCATTO:
			sopra_scatto += 1

	print("scheda: ", RenderingServer.get_video_adapter_name())
	print("scena: %s   fuoco: %s   colpi sparati: %d   avversari in campo: %d" % [
		quale, "a raffica" if col_fuoco else "spento", colpi, quanti_bot])
	print("fotogrammi: %d in %.1f s  (media %.1f al secondo)" % [
		tempi.size(), SECONDI, float(tempi.size()) / SECONDI])
	print("pezzi disegnati, al massimo: ", pezzi)
	print("tempo per fotogramma — mediana %.1f ms, media %.1f ms, 95° %.1f ms, PEGGIORE %.1f ms" % [
		mediana * 1000.0, media * 1000.0, novantacinque * 1000.0, peggiore * 1000.0])
	print("sopra i 20 ms: %d fotogrammi (%.1f%%)   sopra i 50 ms: %d (%.1f%%)" % [
		sopra_liscio, 100.0 * float(sopra_liscio) / float(tempi.size()),
		sopra_scatto, 100.0 * float(sopra_scatto) / float(tempi.size())])
	print("scatti nel fotogramma del colpo o subito dopo: %d su %d colpi" % [picco_al_colpo, colpi])
	if not diario.is_empty():
		print("cosa succedeva nei fotogrammi lenti:")
		for riga in diario:
			print(riga)
	quit(0)


## I sei in fila davanti alla camera, tutti interi tranne chi sta per uscire, e una salva sola.
func _tutti_insieme(arena: Node, tu: Giocatore) -> void:
	var dove := Vector3(-40.0, 0.05, 6.0) if Arena.mappa == "piana" else Vector3(-18.0, 0.05, 0.0)
	var a := deg_to_rad(255.0 if Arena.mappa == "piana" else 270.0)
	var avanti := Vector3(-sin(a), 0, -cos(a))
	var destra := Vector3(cos(a), 0, -sin(a))
	tu.global_position = dove
	tu.ferma()
	tu.punta(rad_to_deg(a), -3.0)
	tu.set("_immunita", 0.0)
	var bot: Array = arena.call("avversari")
	for k in bot.size():
		(bot[k] as Avversario).global_position = dove + avanti * [8.0, 11.0, 14.0, 16.0, 19.0][k] + destra * [0.6, 2.6, -1.8, 4.4, -5.4][k]
		(bot[k] as Avversario).set("_immunita", 0.0)
	tu.set("_ricarica", 0.0)
	tu.spara()
	for k in bot.size():
		var chi := bot[k] as Avversario
		var preda: Node3D = bot[k + 1] if k + 1 < bot.size() else tu
		var da := chi._bocca()
		var esclusi: Array[RID] = [chi.get_rid()]
		Proiettile.lancia(arena, da, (preda.global_position + Vector3(0, 1.0, 0) - da).normalized(), esclusi, chi) \
				.colpito.connect(chi._su_colpo)
		chi.corpo().spara()

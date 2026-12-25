// Quello che il vestito cotto e il suo gemello diradato hanno in comune (tappa 18, `Vestito`).
// La luce è già nel colore del vertice, cotta sul PC. Qui si aggiunge solo il lucido della gomma, che
// cambia girandoci intorno: un filo di cielo sui bordi e il punto di sole. Si calcola sui vertici.
// L'alfa del colore dice quanto è lucido: fino a un terzo il cielo, da lì in su anche il sole.
// In Compatibility si lavora coi colori come si vedono (sRGB), senza passare dal lineare: provato qui il
// 25/12/2026, convertendoli il blu diventava notte.
uniform vec3 verso_il_sole = vec3(-0.359, 0.829, 0.428);
varying vec3 colore;

void vertex() {
	vec3 punto = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 occhio = normalize(CAMERA_POSITION_WORLD - punto);
	float taglio = 1.0 - max(dot(n, occhio), 0.0);
	float cielo = 0.30 * taglio * taglio * taglio * min(COLOR.a * 3.0, 1.0);
	float sole = 0.85 * pow(max(dot(n, normalize(occhio + verso_il_sole)), 0.0), 30.0)
			* max(COLOR.a - 0.334, 0.0) * 1.5;
	// Sotto l'uno: sopra ci va solo il dardo, che fa bagliore.
	colore = mix(COLOR.rgb, vec3(0.80, 0.90, 1.0), cielo);
	colore = min(mix(colore, vec3(1.0, 0.99, 0.95), sole), vec3(0.98));
}

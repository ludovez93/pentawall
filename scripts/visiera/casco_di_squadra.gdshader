// Il casco grande di «FUORI!» coi colori della squadra (tappa 26, pezzo 4): prende la tinta quello che è già colorato, bianchi e gomme restano. Nessuna immagine
// in più. `chiaro`: quanto si schiarisce chi lo porta; sotto zero il casco è nero, e allora si tinge il nero lucido e non le righe chiare.
shader_type canvas_item;
render_mode unshaded;

uniform vec3 squadra = vec3(0.95, 0.30, 0.07);
uniform float chiaro = 1.1;

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float alto = max(t.r, max(t.g, t.b));
	float basso = min(t.r, min(t.g, t.b));
	float vivo = (alto - basso) / max(alto, 0.001);
	float tinto = smoothstep(0.35, 0.60, vivo) * smoothstep(0.06, 0.20, alto);
	float quanto = clamp(alto * chiaro, 0.0, 1.6);
	if (chiaro < 0.0) {
		tinto = smoothstep(0.07, 0.20, alto) * (1.0 - smoothstep(0.50, 0.62, alto)) * smoothstep(-0.02, 0.05, t.b - t.r);
		quanto = clamp(0.42 - chiaro * dot(t.rgb, vec3(0.30, 0.59, 0.11)), 0.0, 1.5);
	}
	vec3 sua = squadra * min(quanto, 1.0) + (1.0 - squadra) * max(quanto - 1.0, 0.0) * 0.8;
	// Il lilla chiaro (la fascia di MOSTO) è troppo pallido per essere tinto e troppo viola per restare: diventa il crema degli altri caschi.
	float lilla = smoothstep(0.04, 0.12, t.b - t.g) * smoothstep(0.30, 0.50, alto);
	vec3 resta = mix(t.rgb, vec3(1.0, 0.93, 0.82) * dot(t.rgb, vec3(0.30, 0.59, 0.11)) * 1.15, lilla);
	COLOR = vec4(mix(resta, sua, tinto), t.a * COLOR.a);
}

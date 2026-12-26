// **Lo stesso colore nei due disegni di Godot** (tappa 22). La pagina web disegna in Compatibility, l'app dell'iPhone in Mobile.
// I nostri shader ragionano coi colori come si vedono (sRGB): in Compatibility si danno così come sono, in Mobile il colore che
// si consegna deve essere lineare, e lì la conversione si fa qui, per ultima. Per la stessa ragione le immagini si leggono senza
// `source_color`, che in Mobile le renderebbe lineari già alla lettura (in Compatibility non fa niente).
// La formula è quella che Compatibility usa dentro di sé (`tonemap_inc.glsl` di 4.7.2). Col bagliore acceso quel giro lo fa due
// volte, e ogni volta scurisce un poco i neri: la seconda riga toglie lo stesso tanto (misurato: 16 della pagina era 22 nell'app).
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
#define COME_SI_VEDE(colore) (colore)
#else
vec3 al_lineare(vec3 c) {
	c = c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878);
	return max(c - 0.0017 * max(1.0 - 14.0 * c, vec3(0.0)), vec3(0.0));
}
#define COME_SI_VEDE(colore) al_lineare(colore)
#endif

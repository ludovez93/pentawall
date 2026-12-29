// L'alone del dardo nel castello grande, dove il bagliore a schermo intero è spento (tappa 24): un quadretto che guarda sempre la camera e **aggiunge** luce.
// Tutti i dardi in volo e i loro scoppi stanno in un disegno solo (`AloneDeiDardi`).
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

varying flat vec3 luce;

void vertex() {
	float largo = length(MODEL_MATRIX[0].xyz);
	luce = COLOR.rgb;
	vec3 centro = MODEL_MATRIX[3].xyz;
	// Un palmo verso chi guarda: contro un muro il quadretto non si taglia a metà.
	centro += normalize(CAMERA_POSITION_WORLD - centro) * min(largo * 0.35, 0.3);
	VERTEX = centro + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * largo;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	float r = max(1.0 - dot(d, d), 0.0);
	// Stretto e vivo in mezzo, largo e tenue attorno, zero sull'orlo.
	ALBEDO = luce * (0.75 * r * r * r * r * r * r + 0.22 * r * r);
}

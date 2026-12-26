shader_type canvas_item;
// Graan dat meewaait. INSTANCE_CUSTOM: frame, 1 voor rechtop en 0 voor plat, plek in cellen.

const float COLUMNS = 8.0;

varying float standing;
varying float gust;

void vertex() {
	standing = INSTANCE_CUSTOM.y;
	vec2 cell = INSTANCE_CUSTOM.zw;
	// Een vierkant in 2D staat op zijn kop.
	float high = UV.y;
	// Vlagen trekken als golven over de akker, met onrust per pol.
	float wave = sin(TIME * 1.3 - cell.x * 0.75 - cell.y * 0.35 + sin(cell.y * 0.6) * 0.8);
	gust = wave * (0.6 + 0.4 * sin(TIME * 0.31 + cell.x * 0.13));
	float flutter = sin(TIME * 4.1 + cell.x * 7.0 + cell.y * 5.0);
	VERTEX.x += (gust * 0.055 + flutter * 0.012 + 0.03) * high * high * standing * sign(MODEL_MATRIX[0].x);
	UV = vec2((UV.x + INSTANCE_CUSTOM.x) / COLUMNS, 1.0 - UV.y);
}

void fragment() {
	vec4 color = texture(TEXTURE, UV);
	// Onderin is het donker tussen de halmen; een vlaag licht de aren op.
	float shade = mix(1.0, smoothstep(0.85, 0.25, UV.y) * 0.55 + 0.52, standing);
	color.rgb *= shade * (1.0 + 0.10 * gust * standing);
	COLOR = color;
}

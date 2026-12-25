shader_type canvas_item;
// Roet en gaten op een beschadigd gebouw. De ruis ligt vast op de afbeelding.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float damage : hint_range(0.0, 1.0) = 0.0;
uniform float shift = 0.0;
uniform bool has_holes = true;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

float random(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233)) + shift * 91.7) * 43758.5453);
}

// Afstand tot de rand van het dichtstbijzijnde granaatgat; negatief is erin.
float shell_holes(vec2 at, float ragged) {
	float nearest = 100.0;
	vec2 tile = floor(at / 124.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 id = tile + vec2(float(x), float(y));
			if (random(id) > damage * 0.9 - 0.12) {
				continue;
			}
			vec2 middle = (id + vec2(random(id + 3.1), random(id + 7.7)) * 0.8 + 0.1) * 124.0;
			float radius = mix(12.0, 38.0, random(id + 5.3)) * (0.7 + 0.5 * damage);
			nearest = min(nearest, length((at - middle) * vec2(1.0, 0.85)) - radius);
		}
	}
	return nearest + ragged * 4.0;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec2 at = UV / TEXTURE_PIXEL_SIZE;
	float broad = (texture(noise, at / 2600.0 + shift).r - 0.5) * 6.0;
	float fine = (texture(noise, at / 1500.0 + shift * 1.7).b - 0.5) * 6.0;
	float level = broad * 0.8 + fine * 0.25;
	// Roet kruipt over het gebouw naarmate het verder kapot is.
	float soot = smoothstep(1.4 - 2.3 * damage, 3.0 - 2.3 * damage, level + 0.9);
	vec3 color = base.rgb * mix(vec3(1.0), vec3(0.42, 0.38, 0.36), soot * min(1.0, damage * 1.5));
	// Gaten met een lichte breukrand en een zwartgeblakerde plek eromheen.
	float hole = has_holes ? shell_holes(at, fine) : 100.0;
	color *= mix(0.55, 1.0, smoothstep(0.0, 26.0, hole));
	color = mix(color, base.rgb * 1.15 + 0.06, smoothstep(5.0, 2.0, abs(hole - 1.5)) * 0.42);
	color = mix(color, vec3(0.07, 0.058, 0.05) * (0.85 + fine * 0.15), smoothstep(0.5, -2.5, hole));
	COLOR = vec4(color, base.a) * tint;
}

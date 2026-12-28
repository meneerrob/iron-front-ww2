shader_type canvas_item;
// Kleurt het terrein. Alle patronen volgen de celruimte, zodat het perspectief
// klopt. Ruistexturen bevatten waarden van -3 tot 3, verdeeld rond 0.

// De grondverf komt uit tools/maps, met zes pixels per cel. Kaarten zonder verf
// krijgen dezelfde kanalen van TerrainLayer, met één pixel per cel.
// paint_a: aarde, weg, water, klif. paint_b: graan, ploegland, strand, kasseien.
// paint_c: afstand tot het midden van de weg, richting van de voren, schaduw, bosgrond.
// paint_d: paadjes naar de voordeur, van grind en van stenen platen, en afstand tot de
// vloedlijn: van zes cellen op het droge (0) tot zes cellen in zee (1). Alfa is omgekeerd
// beton van een vliegveld; daar staat rood voor witte verf.
uniform sampler2D paint_a : filter_linear, repeat_disable;
uniform sampler2D paint_b : filter_linear, repeat_disable;
uniform sampler2D paint_c : filter_linear, repeat_disable;
uniform sampler2D paint_d : filter_linear, repeat_disable;
// paint_e: ondiep water, heide, modder, en omgekeerd in alfa sintels van een fabrieksterrein.
uniform sampler2D paint_e : filter_linear, repeat_disable;
uniform bool has_wilds = false;
uniform bool is_painted = false;
uniform sampler2D noise_soft : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_fine : filter_linear_mipmap, repeat_enable;
uniform vec2 map_size = vec2(64.0);
// 1 voor zee en rivieren, lager voor vijvers en meertjes.
uniform float waves = 1.0;
// Kleur waarin het landschap buiten de kaart verdwijnt.
uniform vec3 haze = vec3(0.3, 0.32, 0.32);
// Hoe diep de rand gespiegeld wordt, in cellen: links, boven, rechts en onder. Langs
// zee is dat weinig, anders ligt er aan de overkant nog een strand.
uniform vec4 mirror = vec4(1000.0);
// Hoeveel sneeuw er ligt, van 0 tot 1.
uniform float snow = 0.0;
// Verkleurd gras, afgevallen blad en stoppels in plaats van graan, van 0 tot 1.
uniform float autumn = 0.0;
// Gelijk aan REACH in outskirts.gd.
const float REACH = 26.0;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

vec3 soft_noise(vec2 uv) {
	return (texture(noise_soft, uv).rgb - 0.5) * 6.0;
}

float fine_noise(vec2 uv) {
	return (texture(noise_fine, uv).r - 0.5) * 6.0;
}

vec3 rgb(float r, float g, float b) {
	return vec3(r, g, b) / 255.0;
}

// Bij één pixel per cel lopen de waarden vloeiend van midden naar midden.
// Buiten de kaart ligt het spiegelbeeld van de rand, dat heen en weer blijft kaatsen.
vec2 fold(vec2 past, vec2 depth) {
	depth = min(depth, map_size);
	return depth - abs(mod(past, 2.0 * depth) - depth);
}

vec2 to_uv(vec2 cell) {
	vec2 last = map_size - 0.5;
	vec2 before = max(-0.5 - cell, 0.0);
	vec2 after = max(cell - last, 0.0);
	cell = clamp(cell, vec2(-0.5), last) + fold(before, mirror.xy) - fold(after, mirror.zw);
	if (!is_painted) {
		vec2 part = fract(cell);
		cell = floor(cell) + part * part * (3.0 - 2.0 * part);
	}
	return (cell + 0.5) / map_size;
}

// Kasseien: rijen stenen met voegen, elke steen iets anders van kleur.
vec3 cobbles(vec2 cell, float grain, float medium) {
	// Afwisselend stukken met stenen langs x en langs y, zoals een stratenmaker legt.
	vec2 block = floor(cell / 2.5);
	vec2 at = (mod(block.x + block.y, 2.0) < 0.5 ? cell : cell.yx) * vec2(5.2, 7.6);
	at.x += 0.5 * mod(floor(at.y), 2.0);
	float tint = fract(sin(dot(floor(at) + block * 17.0, vec2(12.9898, 78.233))) * 43758.5453);
	vec2 stone = abs(fract(at) - 0.5);
	float joint = smoothstep(0.38, 0.5, max(stone.x, stone.y) + (tint - 0.5) * 0.05);
	vec3 color = mix(rgb(126, 120, 106), rgb(154, 146, 128), tint);
	color = mix(color, rgb(112, 108, 92), clamp(medium * 0.3 + 0.2, 0.0, 0.6));
	return mix(color, rgb(92, 86, 68), joint * 0.62) * (1.0 + grain * 0.05);
}

// Paadje van losse stenen platen in grind. Laid is hoeveel platen er liggen.
vec3 path_stones(vec2 cell, vec3 gravel, float grain, float laid) {
	vec2 at = cell * vec2(3.4, 3.4);
	at.x += 0.5 * mod(floor(at.y), 2.0);
	vec2 id = floor(at);
	vec2 jitter = fract(sin(vec2(dot(id, vec2(12.9898, 78.233)), dot(id, vec2(39.346, 11.135)))) * 43758.5453);
	vec2 stone = abs(fract(at) - 0.5 + (jitter - 0.5) * 0.12);
	float slab = 1.0 - smoothstep(0.34, 0.45, length(max(stone - 0.18, 0.0)) + 0.18 + jitter.x * 0.05);
	vec3 color = mix(rgb(150, 144, 128), rgb(182, 174, 152), jitter.y) * (1.0 + grain * 0.05);
	return mix(gravel, color, slab * laid);
}

// Betonplaten van een startbaan, met voegen, oliesporen, rubber en vlekken gras.
vec3 slabs(vec2 cell, float marks, float grain, float medium, float small, float large) {
	vec2 size = vec2(1.75, 1.4);
	vec2 at = (cell + 0.5) / size;
	vec2 id = floor(at);
	float tint = fract(sin(dot(id, vec2(12.9898, 78.233))) * 43758.5453);
	vec3 color = mix(rgb(122, 117, 101), rgb(150, 143, 124), clamp(tint * 0.55 + 0.25 + medium * 0.2, 0.0, 1.0));
	color = mix(color, rgb(96, 92, 76), clamp(large * 0.35 + small * 0.25 + 0.05, 0.0, 0.62));
	float streak = fine_noise(vec2(cell.x / 34.0, cell.y / 2.6));
	color *= 1.0 - 0.3 * clamp(streak * 0.7 - 0.2, 0.0, 1.0);
	color *= 1.0 - 0.32 * smoothstep(1.2, 1.9, small + medium * 0.45);
	vec2 edge = (0.5 - abs(fract(at) - 0.5)) * size;
	float joint = smoothstep(0.04, 0.012, min(edge.x, edge.y) + grain * 0.006);
	color = mix(color, mix(rgb(78, 76, 64), rgb(88, 100, 50), clamp(small * 0.6 + 0.2, 0.0, 1.0)), joint * clamp(0.45 + small * 0.25, 0.15, 0.8));
	float paint = smoothstep(0.4, 0.6, marks) * clamp(0.82 + small * 0.14 + grain * 0.1, 0.0, 1.0);
	color = mix(color, rgb(208, 203, 184), paint * 0.9);
	return color * (1.0 + grain * 0.045);
}

// Sneeuw over de grond: dik op het gras, plat gereden op wegen, geveegd op het beton. Bare
// is van 0 tot 1 hoeveel er al weg is.
vec3 snowed(vec3 ground, float bare, float grain, float medium, float small, float large) {
	vec3 fresh = mix(rgb(208, 222, 246), rgb(236, 243, 255), clamp(0.5 + large * 0.3 + medium * 0.18, 0.0, 1.0));
	// Blauwe luwtes achter golven in het sneeuwdek.
	fresh = mix(fresh, rgb(152, 178, 222), clamp(medium * 0.26 + small * 0.2 - 0.16, 0.0, 0.5));
	fresh *= 1.0 + grain * 0.018;
	float cover = 1.0 - smoothstep(0.3, 0.95, bare + small * 0.13 + medium * 0.08 + grain * 0.035);
	// Halfgesmolten rand: grijs en nat.
	vec3 slush = mix(ground * 0.72, rgb(158, 164, 174), 0.45);
	vec3 color = mix(slush, fresh, smoothstep(0.35, 0.85, cover));
	return mix(ground, color, smoothstep(0.02, 0.4, cover));
}

// Los blad op de grond: in elk vakje hooguit één blaadje. Amount is van 0 tot 1 hoeveel.
vec3 fallen_leaves(vec3 ground, vec2 cell, float amount) {
	for (int i = 0; i < 2; i++) {
		vec2 at = cell * (9.0 + float(i) * 2.7) + float(i) * 5.3;
		vec2 id = floor(at);
		vec3 dice = fract(sin(vec3(dot(id, vec2(12.9898, 78.233)), dot(id, vec2(39.346, 11.135)), dot(id, vec2(73.156, 52.235)))) * 43758.5453);
		vec2 off = fract(at) - 0.5 - (dice.xy - 0.5) * 0.4;
		float turn = dice.y * 6.283;
		off = vec2(off.x * cos(turn) + off.y * sin(turn), (off.y * cos(turn) - off.x * sin(turn)) * 1.7);
		vec3 leaf = mix(rgb(200, 84, 30), rgb(232, 172, 48), dice.x);
		leaf = mix(leaf, rgb(138, 70, 36), step(0.7, dice.y));
		ground = mix(ground, leaf, smoothstep(0.36, 0.26, length(off)) * step(dice.z, amount) * 0.85);
	}
	return ground;
}

void fragment() {
	vec2 cell = vec2(world.x / 64.0 + world.y / 32.0, world.y / 32.0 - world.x / 64.0) * 0.5;

	// Deze shader kleurt elke pixel van het beeld. Elke ruiswaarde kost rekenkracht,
	// dus wordt van iedere meting zoveel mogelijk van de drie kanalen gebruikt.
	vec3 middle = soft_noise(cell / 11.0);
	vec3 near = soft_noise(cell / 6.0);
	float large = soft_noise(cell / 30.0).r;
	float medium = middle.g;
	float small = near.b;
	// Bewegende lucht en golven: r verandert langzaam, g fijner.
	vec2 drift = vec2(TIME * 0.012, TIME * 0.02);
	vec3 air = soft_noise(world / vec2(900.0, 330.0) + drift);
	float grain = fine_noise(cell / 4.3);
	float blades = fine_noise(world / vec2(420.0, 1500.0));

	vec2 wobble = vec2(soft_noise(cell / 26.0).g, soft_noise(cell.yx / 26.0 + 0.3).g) * 1.3;
	wobble += vec2(soft_noise(cell / 9.0).g, soft_noise(cell.yx / 9.0 + 0.6).g) * 0.35;
	vec4 rough = texture(paint_a, to_uv(cell + wobble * 0.16));
	vec4 neat = texture(paint_a, to_uv(cell + wobble * 0.07));
	vec4 lanes = texture(paint_c, to_uv(cell));

	// Gras
	vec3 color = mix(rgb(74, 90, 40), rgb(98, 106, 50), clamp(large * 0.35 + 0.5, 0.0, 1.0));
	color = mix(color, rgb(122, 114, 64), clamp(medium * 0.4 + large * 0.3 - 0.35, 0.0, 1.0));
	color = mix(color, rgb(56, 72, 32), clamp(small * 0.5 - 0.35, 0.0, 1.0));
	color = mix(color, rgb(104, 122, 48), clamp(middle.r * 0.45 - 0.3, 0.0, 0.7));
	color *= 1.0 + grain * 0.05 + blades * 0.06;

	if (autumn > 0.0) {
		// Dorre plekken in vaal gras.
		vec3 faded = mix(color * vec3(1.16, 1.0, 0.86), rgb(132, 112, 66), clamp(0.3 + medium * 0.22 + large * 0.16, 0.05, 0.7));
		color = mix(color, faded * (1.0 + grain * 0.05 + blades * 0.05), autumn);
	}

	// Bosgrond: dode bladeren en naalden, met mos ertussen
	vec3 litter = mix(rgb(84, 68, 44), rgb(62, 52, 34), clamp(medium * 0.5 + 0.5, 0.0, 1.0));
	litter = mix(litter, rgb(66, 78, 36), clamp(small * 0.55 - 0.1, 0.0, 0.75));
	litter = mix(litter, mix(rgb(118, 76, 42), rgb(86, 60, 36), clamp(0.5 + small * 0.4, 0.0, 1.0)), autumn * 0.7);
	litter *= 1.0 + grain * 0.13;
	float woods = smoothstep(0.25, 0.75, lanes.a + small * 0.07);
	color = mix(color, litter, woods * 0.88);
	if (autumn > 0.0) {
		// Het meeste blad ligt in het bos en onder losse bomen; de wind neemt wat mee.
		color = fallen_leaves(color, cell, autumn * clamp(0.035 + 0.5 * woods + 0.8 * lanes.b + 0.035 * medium, 0.0, 0.65));
	}

	// Aarde
	vec3 dirt = mix(rgb(126, 100, 68), rgb(100, 78, 52), clamp(medium * 0.5 + 0.4, 0.0, 1.0));
	dirt *= 1.0 + grain * 0.055 + small * 0.05;
	float is_dirt = clamp((rough.r - 0.5) / 0.35 + 0.5, 0.0, 1.0);
	color = mix(color, dirt, is_dirt * clamp(0.86 + small * 0.25, 0.0, 1.0));
	// Bandenafdrukken: twee schuine rijen blokjes in een zacht spoor.
	vec2 trail = vec2(dot(cell, vec2(0.83, 0.56)), dot(cell, vec2(-0.56, 0.83)) + wobble.x * 0.5);
	float across = abs(fract(trail.y / 5.3) - 0.5) * 5.3;
	float wheel = smoothstep(0.13, 0.09, abs(across - 0.26));
	float tread = 0.55 + 0.45 * step(0.0, sin(trail.x * 58.0 + sign(across - 0.26) * (across - 0.26) * 40.0));
	color *= 1.0 - 0.2 * wheel * tread * is_dirt * clamp(0.5 + medium * 0.6, 0.0, 1.0);

	// Akkers: ploegvoren en rijen graan in de richting van het veld
	vec4 fields = texture(paint_b, to_uv(cell + wobble * 0.05));
	float turn = lanes.g * 3.14159;
	float across_field = dot(cell, vec2(-sin(turn), cos(turn))) + wobble.x * 0.02;
	float furrow = sin(across_field * 25.13);
	vec3 soil = mix(rgb(104, 76, 50), rgb(82, 58, 38), clamp(0.5 + furrow * 0.6, 0.0, 1.0));
	soil *= 1.0 + grain * 0.07 + medium * 0.03;
	color = mix(color, soil, smoothstep(0.42, 0.58, fields.g));
	float row = sin(across_field * 37.7);
	vec3 wheat = mix(rgb(198, 162, 84), rgb(158, 124, 58), clamp(0.5 + row * 0.5, 0.0, 1.0));
	// Sporen van de wagen en plekken waar het graan plat ligt.
	float tram = abs(fract(across_field / 3.4) - 0.5) * 3.4;
	wheat = mix(wheat, rgb(138, 108, 56), smoothstep(0.09, 0.03, abs(tram - 0.24)) * 0.6);
	wheat *= 1.0 + grain * 0.09 + blades * 0.07 + clamp(medium, -1.5, 1.5) * 0.045;
	// Windvlagen trekken als lichte banen over het graan.
	wheat *= 1.0 + 0.07 * clamp(air.r, -1.0, 1.5);
	// Op de kaart staan er halmen op, zie crop_field.gd; daartussen is het donker.
	vec2 inside = min(cell + 0.5, map_size - 0.5 - cell);
	wheat *= mix(1.0, 0.62, smoothstep(0.0, 0.6, min(inside.x, inside.y)) * smoothstep(0.55, 0.65, fields.r));
	// Gemaaid: vale rijen stoppels met de aarde ertussen.
	vec3 mown = mix(rgb(112, 86, 56), rgb(166, 138, 84), clamp(0.5 + row * 0.55, 0.0, 1.0)) * (1.0 + grain * 0.09 + medium * 0.04);
	mown = mix(mown, rgb(104, 80, 54), smoothstep(0.09, 0.03, abs(tram - 0.24)) * 0.6);
	wheat = mix(wheat, mown, autumn);
	float ripe = smoothstep(0.42, 0.58, fields.r);
	color = mix(color, wheat, ripe);
	color *= 1.0 - 0.35 * ripe * (1.0 - smoothstep(0.58, 0.72, fields.r));

	vec4 wilds = vec4(0.0);
	if (has_wilds) {
		wilds = texture(paint_e, to_uv(cell + wobble * 0.22));
		wilds.a = (1.0 - wilds.a) / 0.9;
		// Heide: paarse pollen met donker kruid en geel gras ertussen.
		vec2 clump = cell * 2.6 + vec2(small, medium) * 0.3;
		vec2 spot = floor(clump);
		vec2 dice = fract(sin(vec2(dot(spot, vec2(12.9898, 78.233)), dot(spot, vec2(39.346, 11.135)))) * 43758.5453);
		float tuft = 1.0 - smoothstep(0.16, 0.5, length(fract(clump) - 0.5 - (dice - 0.5) * 0.45) - dice.x * 0.12);
		vec3 bloom = mix(rgb(118, 80, 100), rgb(146, 104, 122), clamp(dice.y + grain * 0.25, 0.0, 1.0));
		vec3 heath = mix(rgb(82, 70, 48), rgb(118, 104, 60), clamp(0.45 + small * 0.4, 0.0, 1.0));
		heath = mix(heath, bloom, tuft * clamp(0.55 + medium * 0.5, 0.05, 0.92));
		heath = mix(heath, rgb(142, 128, 78), smoothstep(0.7, 1.4, medium + small * 0.4) * 0.7);
		heath *= 1.0 + grain * 0.14 + blades * 0.08;
		color = mix(color, heath, smoothstep(0.36, 0.64, wilds.g + small * 0.08));
		// Modder: omgewoeld, nat en vol sporen.
		vec3 mire = mix(rgb(88, 70, 48), rgb(62, 50, 36), clamp(0.5 + medium * 0.4 + small * 0.25, 0.0, 1.0));
		mire *= 1.0 + grain * 0.13 - 0.22 * wheel * tread;
		mire = mix(mire, rgb(122, 128, 120), smoothstep(0.9, 1.25, small + 0.5 * medium) * 0.55);
		color = mix(color, mire, smoothstep(0.38, 0.62, wilds.b + small * 0.1));
		// Sintels en kolengruis, met roestige plekken.
		vec3 cinder = mix(rgb(94, 88, 78), rgb(62, 58, 54), clamp(0.5 + medium * 0.35 + small * 0.3, 0.0, 1.0));
		cinder = mix(cinder, rgb(116, 78, 54), smoothstep(0.7, 1.5, large + small * 0.6) * 0.45);
		cinder *= 1.0 + grain * 0.12 - 0.16 * wheel * tread;
		color = mix(color, cinder, smoothstep(0.38, 0.62, wilds.a + small * 0.1) * 0.94);
	}

	// Strand: droog zand met windribbels, dat in het gras overloopt
	float beach = texture(paint_b, to_uv(cell + wobble * 0.3)).b;
	float dune = sin((cell.x * 0.8 + cell.y * 0.25 + wobble.y * 0.7) * 11.0);
	vec3 dry = mix(rgb(206, 184, 138), rgb(184, 160, 114), clamp(medium * 0.4 + large * 0.2 + 0.4, 0.0, 1.0));
	dry *= 1.0 + dune * 0.03 + grain * 0.055 + small * 0.03;
	// Lage duinen: de kant naar het licht is lichter, de luwte donkerder.
	if (beach > 0.2) {
		float slope = large - soft_noise((cell - vec2(0.9, -0.15)) / 30.0).r;
		dry *= 1.0 + clamp(slope, -1.0, 1.0) * 0.21;
	}
	float is_beach = smoothstep(0.36, 0.62, beach + small * 0.05);
	color = mix(color, dry, is_beach);

	// Gruis aan de voet van de rotsheuvels, met gras ertussen
	vec3 stone = mix(rgb(120, 112, 96), rgb(92, 86, 72), clamp(medium * 0.5 + 0.5, 0.0, 1.0));
	color = mix(color, stone * (1.0 + grain * 0.08), clamp((rough.a - 0.5) / 0.4 + 0.5, 0.0, 1.0) * clamp(0.45 + small * 0.4, 0.0, 0.8));

	// Weg met een vertrapte berm en karrensporen
	float road = clamp((neat.g - 0.5) / 0.22 + 0.5, 0.0, 1.0);
	color = mix(color, mix(color, rgb(104, 92, 60), 0.55), clamp((neat.g - 0.25) / 0.25, 0.0, 1.0) * 0.8);
	vec3 gravel = mix(rgb(138, 120, 92), rgb(112, 96, 72), clamp(medium * 0.4 + 0.4, 0.0, 1.0));
	color = mix(color, gravel * (1.0 + grain * 0.055), road);
	float rut = exp(-pow((lanes.r * 4.0 - 0.42) / 0.075, 2.0));
	float is_paved = clamp((fields.a - 0.5) / 0.3 + 0.5, 0.0, 1.0);
	color *= 1.0 - rut * road * (1.0 - is_paved) * clamp(0.65 + small * 0.25, 0.0, 1.0) * 0.32;
	color = mix(color, cobbles(cell, grain, medium), is_paved * clamp(0.94 + small * 0.12, 0.0, 1.0));

	// Paadjes naar de voordeur: lichter dan de aarde, met een donkere rand in het gras
	vec4 last_paint = texture(paint_d, to_uv(cell));
	float is_concrete = smoothstep(0.4, 0.56, (1.0 - last_paint.a) / 0.9 + small * 0.03);
	vec3 paths = texture(paint_d, to_uv(cell + wobble * 0.05)).rgb;
	paths.r *= 1.0 - smoothstep(0.1, 0.4, 1.0 - last_paint.a);
	float is_path = smoothstep(0.42, 0.62, paths.r + small * 0.04) * (1.0 - is_paved);
	color *= 1.0 - 0.3 * smoothstep(0.1, 0.42, paths.r) * (1.0 - is_path) * (1.0 - is_paved);
	vec3 trodden = mix(rgb(168, 148, 110), rgb(142, 122, 88), clamp(medium * 0.3 + small * 0.3 + 0.4, 0.0, 1.0));
	trodden = path_stones(cell, trodden * (1.0 + grain * 0.09), grain, smoothstep(0.3, 0.6, paths.g));
	color = mix(color, trodden, is_path * 0.9);

	if (is_concrete > 0.0) {
		color = mix(color, slabs(cell, last_paint.r, grain, medium, small, large), is_concrete);
	}

	// Plassen in de laagste plekken van aarde en karrensporen, met een natte rand
	float bare = max(is_dirt * (1.0 - is_beach) * (1.0 - road), road * 0.8) * (1.0 - is_paved) * (1.0 - is_path) * (1.0 - is_concrete);
	float low = middle.b + 0.28 * near.r + 0.5 * rut * road;
	low -= (1.0 - bare) * 4.0;
	color *= 1.0 - 0.3 * smoothstep(0.95, 1.5, low);
	vec3 sky = mix(rgb(96, 98, 88), rgb(158, 172, 176), clamp(0.5 + 0.35 * air.r, 0.0, 1.0));
	color = mix(color, sky, smoothstep(1.5, 1.62, low) * 0.8);

	// Gedempt licht onder bomen en tegen muren
	color *= 1.0 - lanes.b * vec3(0.34, 0.26, 0.34);

	if (snow > 0.0) {
		float worn = 0.05 + 0.35 * is_dirt * (1.0 - road);
		worn = max(worn, road * (0.5 + 0.55 * rut + 0.06 * medium));
		worn = max(worn, is_path * 0.62);
		worn = max(worn, is_paved * 0.66);
		worn = max(worn, is_concrete * (0.72 + 0.12 * large));
		// In het bos valt minder door, en op de ruggen van een akker is de aarde te zien.
		worn = max(worn, smoothstep(0.25, 0.75, lanes.a) * 0.36);
		worn = max(worn, smoothstep(0.42, 0.58, fields.g) * (0.33 + 0.27 * furrow));
		worn += 0.3 * wheel * tread * is_dirt + 0.35 * clamp((rough.a - 0.5) / 0.4 + 0.5, 0.0, 1.0);
		// Langs het water smelt het.
		worn = max(worn, smoothstep(0.1, 0.34, neat.b) * 0.8);
		vec3 white = snowed(color, worn, grain, medium, small, large);
		white *= 1.0 - lanes.b * vec3(0.34, 0.28, 0.2);
		color = mix(color, white, snow);
	}

	if (has_wilds) {
		// Ondiep water: het gras staat er doorheen, en de lucht spiegelt in de diepere plekken.
		float level = wilds.r + small * 0.13 + medium * 0.16 - 0.08;
		float damp = smoothstep(0.2, 0.5, level);
		color = mix(color, color * vec3(0.62, 0.64, 0.56), damp);
		float pool = smoothstep(0.46, 0.6, level);
		vec3 bog = mix(rgb(86, 92, 62), rgb(58, 76, 68), smoothstep(0.55, 1.05, level));
		bog = mix(bog, rgb(148, 164, 164), clamp(0.14 + 0.15 * air.r + 0.08 * air.g, 0.0, 0.4));
		// Sprieten die boven het water uitkomen, dichter naar de kant.
		float sedge = smoothstep(0.7, 1.3, grain * 0.7 + small * 0.5 + blades * 0.5 + (0.75 - level));
		bog = mix(bog, rgb(98, 106, 52), sedge * 0.75);
		color = mix(color, bog, pool * 0.88);
		color = mix(color, rgb(176, 184, 168), exp(-pow((level - 0.5) / 0.018, 2.0)) * 0.28);
	}

	// Oever en water
	float shore = clamp((neat.b - 0.26) / 0.12, 0.0, 1.0);
	vec3 sand = mix(rgb(142, 122, 84), rgb(104, 88, 60), clamp((neat.b - 0.3) / 0.2, 0.0, 1.0));
	// In de winter ligt er een rand gebroken ijs.
	sand = mix(sand, mix(rgb(196, 208, 218), rgb(142, 160, 174), clamp(0.5 + small * 0.4, 0.0, 1.0)), snow * 0.85);
	color = mix(color, sand * (1.0 + grain * 0.05), shore * (1.0 - is_beach));
	// Nat zand langs de vloedlijn
	color = mix(color, rgb(150, 128, 92) * (1.0 + grain * 0.04), smoothstep(0.08, 0.45, neat.b) * is_beach);
	// Golven lopen het strand op en trekken weer terug; het zand erachter blijft nat.
	float tide = (paths.b - 0.5) * 12.0 + near.g * 0.07;
	// Waar de kaart geen branding heeft staat 0. Vlak ernaast telt ook niet mee, anders geeft de
	// overgang tussen twee pixels een dun lijntje schuim.
	float coast = step(0.01, paths.b);
	for (int i = 0; i < 4; i++) {
		vec2 aside = vec2(i < 2 ? 0.2 : -0.2, i % 2 == 0 ? 0.2 : -0.2);
		coast *= step(0.01, texture(paint_d, to_uv(cell + wobble * 0.05 + aside)).b);
	}
	float climb = 0.75 + 0.55 * sin(TIME * 0.55 + large * 1.4 + medium * 0.5);
	float soaked = coast * smoothstep(-2.7, -1.0, tide + small * 0.12);
	color = mix(color, color * vec3(0.66, 0.62, 0.58), soaked * 0.9);
	color = mix(color, rgb(150, 158, 158), soaked * smoothstep(-1.9, -0.4, tide) * 0.22);
	float film = coast * smoothstep(-climb - 0.03, -climb + 0.05, tide);
	color = mix(color, mix(rgb(120, 122, 104), rgb(168, 178, 172), clamp(0.5 + 0.3 * grain, 0.0, 1.0)), film * 0.42);
	float lace = exp(-pow((tide + climb - 0.05) / 0.07, 2.0)) + 0.55 * exp(-pow((tide + climb - 0.42) / 0.16, 2.0)) * smoothstep(0.0, 1.2, small + grain * 0.6);
	color = mix(color, rgb(236, 236, 224), clamp(coast * lace * (0.8 + 0.25 * grain), 0.0, 0.92));
	float ripple = (air.g + 0.6 * soft_noise(world / vec2(500.0, 190.0) - drift * 1.3 + 0.4).g) * waves;
	float swell = air.r * waves;
	float chop = fine_noise(world / vec2(620.0, 210.0) + drift * vec2(-1.5, 0.8)) * waves;
	float deep = clamp((neat.b - 0.5) / 0.45, 0.0, 1.0);
	vec3 water = mix(rgb(104, 108, 78), rgb(52, 84, 82), smoothstep(0.0, 0.42, deep));
	water = mix(water, rgb(30, 60, 72), smoothstep(0.35, 1.0, deep));
	water *= 1.0 + ripple * 0.05 + swell * 0.035 + chop * 0.03;
	// Lucht die in brede banen weerspiegelt, met glinsteringen op de golfkoppen
	water = mix(water, rgb(126, 148, 154), smoothstep(-0.6, 2.4, swell + ripple * 0.5) * 0.26 * smoothstep(0.05, 0.4, deep));
	water = mix(water, rgb(226, 234, 226), smoothstep(2.1, 3.3, ripple + chop * 0.75) * 0.6);
	// Schuim: een rand op de oever en een losse golf die naar de kant loopt
	float edge = neat.b - 0.535 + ripple * 0.008 + sin(TIME * 0.9 + medium * 3.0) * 0.006 * waves;
	float foam = exp(-pow(edge / 0.015, 2.0)) * clamp(0.65 + ripple * 0.4, 0.0, 1.0) * 0.6;
	float roll = fract(TIME * 0.11 + medium * 0.22 + large * 0.15);
	float wave = edge - 0.11 * (1.0 - roll);
	foam += exp(-pow(wave / 0.011, 2.0)) * smoothstep(-0.3, 1.4, chop + ripple * 0.5) * 4.0 * roll * (1.0 - roll) * 0.45 * smoothstep(0.4, 1.0, waves);
	water = mix(water, rgb(208, 212, 196), clamp(foam, 0.0, 0.85));
	// Branding: koppen die naar het strand rollen, breken en een sleep van schuim achterlaten.
	float roller = tide * 0.42 + TIME * 0.13 + large * 0.35 + medium * 0.045;
	float behind = fract(roller);
	float broken = smoothstep(4.6, 1.2, tide + large * 0.7) * smoothstep(-0.2, 0.5, tide);
	float crest = smoothstep(0.0, 0.035, behind) * smoothstep(0.17, 0.05, behind);
	float froth = smoothstep(0.62, 0.05, behind) * smoothstep(0.1, 1.5, small + chop * 0.8 + 0.4 * broken);
	water = mix(water, water * 0.72, coast * waves * broken * smoothstep(0.9, 1.0, behind));
	water = mix(water, rgb(232, 234, 224), clamp(coast * waves * broken * (crest * (0.85 + 0.2 * chop) + froth * 0.6), 0.0, 0.93));
	color = mix(color, water, clamp((neat.b - 0.5) / 0.12 + 0.5, 0.0, 1.0));

	// Buiten de kaart: eerst iets donkerder, dan steeds meer nevel met grillige slierten.
	vec2 past = max(-0.5 - cell, cell - map_size + 0.5);
	float beyond = max(past.x, past.y);
	color *= 1.0 - 0.3 * smoothstep(0.0, 1.4, beyond);
	color = mix(color, haze, smoothstep(1.0, REACH * 0.8, beyond + (large + middle.r * 0.5) * 1.6 * smoothstep(1.0, 6.0, beyond)));

	COLOR = vec4(color, texture(TEXTURE, UV).a);
}

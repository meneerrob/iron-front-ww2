shader_type canvas_item;
// Wolken tussen de camera en de grond, zichtbaar als je helemaal uitzoomt.
// Ze zijn dichterbij dan de grond en schuiven dus sneller voorbij.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec2 view_center;
uniform vec2 view_size = vec2(1920.0, 1080.0);
// Van 0 (niet te zien) tot 1 (helemaal uitgezoomd).
uniform float height = 0.0;
uniform vec3 light : source_color = vec3(1.0);

float soft(vec2 uv) {
	return (texture(noise, uv).r - 0.5) * 6.0;
}

// Grote vormen die bepalen waar een wolk is.
float shape(vec2 at) {
	return soft(at / 7.0) + 0.45 * soft(at / 3.1 + 0.37);
}

// Bolle randen: kleine ruis die alleen aan de rand hapjes neemt.
float detail(vec2 at) {
	float puff = 1.0 - abs(soft(at / 1.25 + 0.61)) * 0.8;
	puff += 0.55 * (1.0 - abs(soft(at / 0.56 + 0.13)) * 0.8);
	return puff + 0.28 * soft(at / 0.24);
}

void fragment() {
	vec2 spread = (UV - 0.5) * vec2(view_size.x / view_size.y, 1.0);
	// Hoger boven de wolken lijken ze kleiner en liggen ze verder uit elkaar.
	vec2 at = spread * mix(1.0, 1.9, height) + view_center / 1250.0;
	at.y *= 1.35;
	at += vec2(TIME * 0.03, TIME * 0.009);

	// In het midden blijft het zicht vrij, langs de randen pakken wolken samen.
	float open = mix(1.75, 0.2, smoothstep(0.1, 0.95, length(spread * vec2(0.85, 1.2))));
	float rough = detail(at);
	float body = shape(at) - open + rough * 0.3;
	float cover = smoothstep(0.05, 1.25, body);

	// De zon staat linksboven: waar de wolk naar die kant dunner wordt, vangt hij licht.
	vec2 sun = vec2(-0.16, -0.2);
	float toward = shape(at + sun) + detail(at + sun * 0.35) * 0.3 - open;
	float lit = clamp(0.5 + (body - toward) * 0.4 + (rough - 0.6) * 0.2 - max(body - 1.0, 0.0) * 0.1, 0.0, 1.0);
	vec3 color = mix(vec3(0.55, 0.6, 0.67), vec3(0.98, 0.965, 0.93), lit) * light;

	// Schaduw op de grond, verschoven van de zon af.
	float shade = smoothstep(0.1, 1.3, shape(at - vec2(0.24, 0.34)) - open + 0.3) * 0.34;

	float cloud = cover * 0.86 * smoothstep(0.0, 0.8, height);
	shade *= height;
	float alpha = 1.0 - (1.0 - cloud) * (1.0 - shade);
	COLOR = vec4(color * cloud / max(alpha, 0.001), alpha);
}

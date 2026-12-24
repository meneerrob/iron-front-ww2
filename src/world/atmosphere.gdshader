shader_type canvas_item;
// Mist en wolkenschaduwen liggen vast op de wereld en drijven langzaam weg.

uniform sampler2D noise : filter_linear, repeat_enable;
uniform vec2 view_origin;
uniform vec2 view_size = vec2(1920.0, 1080.0);
uniform float fog = 0.0;
uniform vec3 fog_color : source_color = vec3(0.8, 0.84, 0.86);
uniform float clouds = 0.0;
uniform float vignette = 0.0;
// Zonnestralen door de mist, van linksboven naar rechtsonder.
uniform float rays = 0.0;

float soft(vec2 uv) {
	return (texture(noise, uv).r - 0.5) * 6.0;
}

void fragment() {
	// Schermhoogte telt dubbel, omdat de grond schuin ligt.
	vec2 world = view_origin + UV * view_size;
	vec2 ground = vec2(world.x, world.y * 2.0);
	vec2 wind = vec2(TIME * 0.0032, TIME * 0.0014);
	float cloud = soft(ground / 5200.0 + wind) + 0.35 * soft(ground / 2100.0 + wind * 1.6);
	float shadow = smoothstep(0.15, 1.35, cloud) * clouds;
	float bank = soft(ground / 3400.0 - wind * 1.8) * 0.6 + soft(ground / 1300.0 - wind * 3.1) * 0.35;
	float mist = fog * clamp(0.5 + bank * 0.42, 0.0, 1.0);
	vec2 edge = UV - 0.5;
	float dark = 1.0 - (1.0 - shadow) * (1.0 - vignette * smoothstep(0.32, 0.78, length(edge * vec2(1.05, 0.95))));
	float alpha = 1.0 - (1.0 - dark) * (1.0 - mist);
	float across = dot(world, vec2(0.86, -0.5));
	float beam = soft(vec2(across / 1900.0, 0.3 + TIME * 0.004)) + 0.6 * soft(vec2(across / 640.0, 0.7 - TIME * 0.006));
	float shine = rays * smoothstep(0.2, 1.9, beam) * clamp(1.05 - UV.y * 0.75, 0.0, 1.0);
	vec3 color = fog_color * mist + vec3(1.0, 0.9, 0.66) * shine * (1.0 - alpha);
	alpha = 1.0 - (1.0 - alpha) * (1.0 - shine * 0.55);
	COLOR = vec4(color / max(alpha, 0.001), alpha);
}

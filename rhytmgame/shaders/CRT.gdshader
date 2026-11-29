shader_type canvas_item;
render_mode unshaded;
// CRT pod styl neonowy: miękkie linie (nie zabijają jasnych kolorów),
// tania poświata (bloom) na jasnych pikselach, lekka aberracja, winieta, migotanie.
// Działa w rendererze Compatibility (przeglądarka / telefon / PC).

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;

// --- Poświata ---
// siła poświaty (0 = wyłączona)
uniform float glow_strength : hint_range(0.0, 4.0) = 1.6;
// od jakiej jasności piksele zaczynają świecić (niżej = świeci więcej)
uniform float glow_threshold : hint_range(0.0, 1.0) = 0.55;
// zasięg poświaty w pikselach
uniform float glow_radius : hint_range(1.0, 12.0) = 4.0;

// --- Linie ---
uniform float scanline_count : hint_range(50.0, 1000.0) = 270.0;
// ciemność linii (jasne neony są przyciemniane słabiej)
uniform float scanline_strength : hint_range(0.0, 1.0) = 0.25;

// --- Reszta ---
// rozszczepienie kolorów (czerwony/niebieski lekko przesunięte)
uniform float aberration : hint_range(0.0, 0.01) = 0.0012;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.35;
uniform float flicker : hint_range(0.0, 0.1) = 0.012;
// powolny jasny pas przesuwający się w dół ekranu
uniform float roll_strength : hint_range(0.0, 0.2) = 0.03;
uniform float roll_speed : hint_range(0.0, 1.0) = 0.12;

const vec2 DIRS[8] = vec2[8](
	vec2(1.0, 0.0), vec2(0.7071, 0.7071), vec2(0.0, 1.0), vec2(-0.7071, 0.7071),
	vec2(-1.0, 0.0), vec2(-0.7071, -0.7071), vec2(0.0, -1.0), vec2(0.7071, -0.7071)
);

vec3 bright_part(vec2 uv) {
	return max(texture(screen_texture, uv).rgb - vec3(glow_threshold), vec3(0.0));
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = SCREEN_PIXEL_SIZE;

	// obraz z lekką aberracją
	vec3 col;
	col.r = texture(screen_texture, uv + vec2(aberration, 0.0)).r;
	col.g = texture(screen_texture, uv).g;
	col.b = texture(screen_texture, uv - vec2(aberration, 0.0)).b;

	// poświata: dwa pierścienie próbek wokół piksela (bliski i daleki)
	vec3 glow = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		glow += bright_part(uv + DIRS[i] * px * glow_radius);
		glow += 0.6 * bright_part(uv + DIRS[i] * px * glow_radius * 2.2);
	}
	glow /= 12.8;
	col += glow * glow_strength;

	// linie: słabiej tłumią jasne piksele, żeby neon dalej świecił
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	float line = 0.5 + 0.5 * sin(uv.y * scanline_count * 6.28318);
	col *= 1.0 - scanline_strength * line * (1.0 - 0.6 * clamp(lum, 0.0, 1.0));

	// powoli przesuwający się pas
	float band = smoothstep(0.0, 0.5, 1.0 - abs(fract(uv.y - TIME * roll_speed) - 0.5) * 2.0);
	col += col * band * roll_strength;

	// winieta
	vec2 v = uv * (1.0 - uv.yx);
	float vig = clamp(pow(v.x * v.y * 15.0, 0.3), 0.0, 1.0);
	col *= mix(1.0, vig, vignette_strength);

	// migotanie
	col *= 1.0 + flicker * sin(TIME * 60.0);

	COLOR = vec4(col, 1.0);
}
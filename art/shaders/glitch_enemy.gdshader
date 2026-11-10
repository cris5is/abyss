shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float chroma = 0.005;       // chromatic aberration, in screen UV (0.006 = about 8 px at 1366 wide)
uniform float max_shift = 0.2;     // metres a band can slide sideways (on screen)
uniform float band_density = 54.0;  // bands per metre of height
uniform float band_chance = 0.22;   // share of the bands displaced at a given moment
uniform float tick_rate =48.0;     // how often the pattern changes

varying float v_shift;

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void vertex() {
	float tick = floor(TIME * tick_rate);
	float band = floor((MODEL_MATRIX * vec4(VERTEX, 1.0)).y * band_density);
	float gate = step(1.0 - band_chance, hash(band + tick * 7.13));
	v_shift = (hash(band * 3.1 + tick) - 0.5) * 2.0 * max_shift * gate * intensity;
	vec3 shift_world = INV_VIEW_MATRIX[0].xyz * v_shift;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(shift_world, 0.0)).xyz;
}

void fragment() {
	// a displaced band shows the screen as it was at its ORIGINAL position (= the model slid sideways)
	float shift_uv = PROJECTION_MATRIX[0][0] * v_shift / -VERTEX.z * 0.5;
	vec2 uv = SCREEN_UV - vec2(shift_uv, 0.0);
	float ca = chroma * intensity;
	ALBEDO = vec3(
		texture(screen_tex, uv + vec2(ca, 0.0)).r,
		texture(screen_tex, uv).g,
		texture(screen_tex, uv - vec2(ca, 0.0)).b);
	ALPHA = intensity;
}
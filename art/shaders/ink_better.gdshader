shader_type canvas_item;
// Uncomment so the ink soaks into the page instead of covering it:
// render_mode blend_mul;

uniform vec4 ink_color : source_color = vec4(0.04, 0.02, 0.01, 1.0);

group_uniforms drops;
uniform float speed = 0.25;
uniform float scale = 20.0;
uniform float hole_threshold : hint_range(0.0, 1.0) = 0.42;
uniform float hole_softness : hint_range(0.0, 0.3) = 0.06;
uniform float hole_ragged : hint_range(0.0, 0.5) = 0.14;  // roughness of the hole edge

group_uniforms bleeding_edge;
uniform float bleed_radius = 5.0;                      // blur radius in pixels
uniform float edge_wobble : hint_range(0.0, 1.0) = 0.6; // how ragged the outline is
uniform float edge_noise_scale = 35.0;
uniform float boil_fps = 8.0;                          // outline jitter speed

group_uniforms page_blend;
uniform float fade_width : hint_range(0.0, 0.5) = 0.18; // how far the fade reaches in
uniform float stroke_amount : hint_range(0.0, 0.5) = 0.18; // how streaky it is
uniform float stroke_scale = 60.0;                     // brush stroke density
uniform float grain_amount : hint_range(0.0, 1.0) = 0.3;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			   mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * vnoise(p);
		p *= 2.0;
		a *= 0.5;
	}
	return v / 0.875;
}

// Soft alpha: average of the neighbours around the pixel
float soft_alpha(sampler2D tex, vec2 pixel_size, vec2 uv) {
	vec2 px = pixel_size * bleed_radius;
	vec2 d = px * 0.7071;
	float a = texture(tex, uv).a * 2.0;
	a += texture(tex, uv + vec2(px.x, 0.0)).a;
	a += texture(tex, uv - vec2(px.x, 0.0)).a;
	a += texture(tex, uv + vec2(0.0, px.y)).a;
	a += texture(tex, uv - vec2(0.0, px.y)).a;
	a += texture(tex, uv + d).a;
	a += texture(tex, uv - d).a;
	a += texture(tex, uv + vec2(d.x, -d.y)).a;
	a += texture(tex, uv + vec2(-d.x, d.y)).a;
	return a / 10.0;
}

void fragment() {
	// 1. Bleeding, wobbling silhouette
	float t = floor(TIME * boil_fps);
	float en = fbm(UV * edge_noise_scale + vec2(t * 1.7, t * 3.1));
	float soft = soft_alpha(TEXTURE, TEXTURE_PIXEL_SIZE, UV);
	float thr = 0.5 + (en - 0.5) * edge_wobble * 1.5;
	float shape = smoothstep(thr - 0.12, thr + 0.12, soft);

	// 2. Ink drops: scrolling noise eats holes in the ink
	vec2 st = UV * scale;
	st.y -= TIME * speed;
	float dn = fbm(st);
	float rag = vnoise(UV * 220.0) - 0.5;                 // fine noise that roughens the edge
	float rag2 = vnoise(UV * 90.0 + 7.0) - 0.5;
	dn += (rag * 0.7 + rag2 * 0.5) * hole_ragged;
	float holes = smoothstep(hole_threshold - hole_softness, hole_threshold + hole_softness, dn);

	// 3. Brush-stroke fade at the frame borders
	// Horizontal streaks for the bottom/top, vertical streaks for the sides
	float h_streak = fbm(vec2(UV.x * 4.0, UV.y * stroke_scale)) - 0.5;
	float v_streak = fbm(vec2(UV.x * stroke_scale, UV.y * 4.0)) - 0.5;
	float fade_y = smoothstep(0.0, fade_width, min(UV.y, 1.0 - UV.y) + h_streak * stroke_amount * 2.0);
	float fade_x = smoothstep(0.0, fade_width, min(UV.x, 1.0 - UV.x) + v_streak * stroke_amount * 2.0);
	float fade = fade_x * fade_y;

	// 4. Uneven ink / paper grain
	float grain = vnoise(UV * 300.0);
	float density = mix(1.0, 0.7 + 0.3 * grain, grain_amount);

	float alpha = shape * holes * fade * density * ink_color.a;
	COLOR = vec4(ink_color.rgb, alpha);
}
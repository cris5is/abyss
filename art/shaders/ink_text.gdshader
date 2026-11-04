shader_type canvas_item;

uniform float speed = 0.25;            // Viteza cu care curg "bortile" pe Y
uniform float scale = 20.0;            // Dimensiunea petelor de cerneală
uniform float hole_threshold : hint_range(0.0, 1.0) = 0.45; // Câtă cerneală mănâncă
uniform vec4 outline_color : source_color = vec4(0.85, 0.65, 0.2, 1.0); // Auriu la hover
uniform bool is_hovered = false;
uniform float outline_thickness : hint_range(0.0, 5.0) = 2.5; // Grosimea outline-ului

// Funcție de zgomot 2D procedural
vec2 random2(vec2 st) {
    st = vec2(dot(st, vec2(127.1, 311.7)),
              dot(st, vec2(269.5, 183.3)));
    return -1.0 + 2.0 * fract(sin(st) * 43758.5453123);
}

float noise2d(vec2 st) {
    vec2 i = floor(st);
    vec2 f = fract(st);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(dot(random2(i + vec2(0.0, 0.0)), f - vec2(0.0, 0.0)),
                   dot(random2(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0)), u.x),
               mix(dot(random2(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0)),
                   dot(random2(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
    float text_alpha = texture(TEXTURE, UV).a;

    // 1. Dacă nu suntem pe forma literei (fundalul)
    if (text_alpha < 0.1) {
        if (is_hovered) {
            vec2 px = TEXTURE_PIXEL_SIZE;
            float max_alpha = 0.0;
            
            // Căutăm pe o rază mai mare în jur bazată pe grosimea setată
            int th = int(outline_thickness);
            for (int x = -th; x <= th; x++) {
                for (int y = -th; y <= th; y++) {
                    if (x == 0 && y == 0) continue;
                    float sample_alpha = texture(TEXTURE, UV + vec2(float(x), float(y)) * px).a;
                    if (sample_alpha > max_alpha) {
                        max_alpha = sample_alpha;
                    }
                }
            }

            // Dacă găsim un pixel de text în raza respectivă, desenăm auriul
            if (max_alpha > 0.1) {
                COLOR = outline_color;
            } else {
                discard;
            }
        } else {
            discard;
        }
    } 
    // 2. Suntem în interiorul literei
    else {
        vec2 st = UV * scale;
        st.y -= TIME * speed;
        
        float n = noise2d(st);
        n = n * 0.5 + 0.5;

        if (n < hole_threshold) {
            discard;
        } else {
            COLOR = vec4(0.0, 0.0, 0.0, text_alpha);
        }
    }
}
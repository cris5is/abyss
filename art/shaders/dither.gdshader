shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

// Numărul de trepte de culoare (cu cât mai mic, cu atât mai retro/în trepte e imaginea)
uniform int color_levels : hint_range(2, 32) = 8;
// Cât de puternic este efectul de dither
uniform float dither_strength : hint_range(0.0, 1.0) = 0.3;

// Matrice Bayer 4x4 centrată între -0.5 și 0.5
float get_bayer_value(vec2 pos) {
    ivec2 p = ivec2(mod(pos, 4.0));
    int x = p.x;
    int y = p.y;
    
    float matrix[16] = float[](
         0.0/16.0,  8.0/16.0,  2.0/16.0, 10.0/16.0,
        12.0/16.0,  4.0/16.0, 14.0/16.0,  6.0/16.0,
         3.0/16.0, 11.0/16.0,  1.0/16.0,  9.0/16.0,
        15.0/16.0,  7.0/16.0, 13.0/16.0,  5.0/16.0
    );
    
    return matrix[y * 4 + x] - 0.5;
}

void fragment() {
    vec3 col = texture(screen_texture, SCREEN_UV).rgb;
    
    // Aplicăm pattern-ul de dithering în funcție de coordonatele pixelului de pe ecran
    float dither = get_bayer_value(FRAGCOORD.xy);
    col += dither * dither_strength;
    
    // Reducerea numărului de culori (Color Quantization)
    col = floor(col * float(color_levels)) / float(color_levels);
    
    COLOR = vec4(col, 1.0);
}
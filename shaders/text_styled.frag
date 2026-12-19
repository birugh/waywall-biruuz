
varying vec2 f_src_pos;

uniform sampler2D u_texture;
uniform highp vec2 u_src_size;

// Konstanta & helper di-inject otomatis dari modules/mirrors.lua:
//   out_color, bg_color (vec4)
//   bg_mode (int: 0 = none, 1 = shadow, 2 = stroke)
//   bg_size (int: ketebalan stroke/offset shadow dalam px)
//   bg_source_color (int: 0 = pakai bg_color, 1 = ikuti warna teks * bg_darken)
//   bg_darken (float: faktor gelap shadow/stroke saat bg_source_color == 1)
//   source_color (int: 0 = pakai out_color, 1 = ikuti warna asli teks)
//   threshold (float)
//   is_target_color(vec3 c) — default 3 warna atau dari spec.target_colors

bool is_text_at(vec2 p) {
    vec3 c = texture2D(u_texture, p / u_src_size).rgb;
    return is_target_color(c);
}

void main() {
    vec2 px = f_src_pos * u_src_size;

    if (is_text_at(px)) {
        vec3 col = (source_color == 1)
            ? texture2D(u_texture, px / u_src_size).rgb
            : out_color.rgb;
        gl_FragColor = vec4(col, 1.0);
        return;
    }

    if (bg_mode == 1) {
        // shadow: satu arah (kanan-bawah 1px dari teks)
        vec2 p = px + vec2(-1.0, -1.0);
        if (is_text_at(p)) {
            vec3 col = (bg_source_color == 1)
                ? texture2D(u_texture, p / u_src_size).rgb * bg_darken
                : bg_color.rgb;
            gl_FragColor = vec4(col, 1.0);
            return;
        }
    }
    else if (bg_mode == 2) {
        // stroke: outline mengelilingi teks dengan ketebalan bg_size px
        for (int ox = -4; ox <= 4; ox++) {
            for (int oy = -4; oy <= 4; oy++) {
                if (ox == 0 && oy == 0) continue;
                if (abs(ox) > bg_size || abs(oy) > bg_size) continue;
                if (ox * ox + oy * oy > bg_size * bg_size + 1) continue;
                vec2 p = px + vec2(float(ox), float(oy));
                if (is_text_at(p)) {
                    vec3 col = (bg_source_color == 1)
                        ? texture2D(u_texture, p / u_src_size).rgb * bg_darken
                        : bg_color.rgb;
                    gl_FragColor = vec4(col, 1.0);
                    return;
                }
            }
        }
    }

    gl_FragColor = vec4(0.0, 0.0, 0.0, 0.0);
}

// vim:ft=glsl

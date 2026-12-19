
varying vec2 f_src_pos;

uniform sampler2D u_texture;
uniform highp vec2 u_src_size;

// Konstanta di-inject otomatis dari modules/mirrors.lua:
//   target_color, out_color, bg_color (vec4)
//   bg_mode (int: 0 = none, 1 = shadow, 2 = stroke)
//   bg_size (int: ketebalan stroke/offset shadow dalam px)
//   bg_source_color (int: 0 = pakai bg_color, 1 = ikuti warna teks * bg_darken)
//   bg_darken (float: faktor gelap shadow/stroke saat bg_source_color == 1)
//   source_color (int: 0 = pakai out_color, 1 = ikuti warna asli teks)
//   src_x, src_y, src_w, src_h, line_h, threshold (float)

bool is_match(vec3 c, vec3 target) {
    return all(lessThan(abs(c - target), vec3(threshold)));
}

bool is_target_at(vec2 p) {
    if (p.x < src_x || p.x >= src_x + src_w || p.y < src_y || p.y >= src_y + src_h) {
        return false;
    }
    vec3 c = texture2D(u_texture, p / u_src_size).rgb;
    return is_match(c, target_color.rgb);
}

void main() {
    vec2 px = f_src_pos * u_src_size;
    float y_in_src = px.y - src_y;

    // Hanya gambar di baris paling atas (posisi tetap di dst)
    if (y_in_src < 0.0 || y_in_src >= line_h) {
        gl_FragColor = vec4(0.0, 0.0, 0.0, 0.0);
        return;
    }

    // Cari baris pertama (y) di dalam src yang mengandung target_color
    float found_y = -1.0;
    for (float dy = 0.0; dy < 256.0; dy += 1.0) {
        if (dy >= src_h) break;
        if (found_y >= 0.0) break;

        float sy = (src_y + dy) / u_src_size.y;
        for (float dx = 0.0; dx < 256.0; dx += 2.0) {
            if (dx >= src_w) break;
            vec3 c = texture2D(u_texture, vec2((src_x + dx) / u_src_size.x, sy)).rgb;
            if (is_match(c, target_color.rgb)) {
                found_y = dy;
                break;
            }
        }
    }

    if (found_y < 0.0) {
        gl_FragColor = vec4(0.0, 0.0, 0.0, 0.0);
        return;
    }

    // Sample dari baris yang ditemukan (-2px margin atas agar teks & stroke/shadow tidak terpotong)
    vec2 sample_px = vec2(px.x, src_y + found_y - 2.0 + y_in_src);

    if (is_target_at(sample_px)) {
        vec3 col = (source_color == 1)
            ? texture2D(u_texture, sample_px / u_src_size).rgb
            : out_color.rgb;
        gl_FragColor = vec4(col, 1.0);
        return;
    }

    if (bg_mode == 1) {
        // shadow: satu arah (kanan-bawah 1px dari teks)
        vec2 p = sample_px + vec2(-1.0, -1.0);
        if (is_target_at(p)) {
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
                vec2 p = sample_px + vec2(float(ox), float(oy));
                if (is_target_at(p)) {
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

attribute vec2 v_src_pos;
attribute vec2 v_dst_pos;

uniform sampler2D u_texture;
uniform vec2 u_src_size;
uniform vec2 u_dst_size;

varying vec2 f_src_pos;
varying float f_found_y;

// Konstanta di-inject otomatis dari modules/mirrors.lua:
//   target_color (vec4)
//   threshold (float)
//   src_x, src_y, src_w, src_h (float)

bool is_match(vec3 c, vec3 target) {
    return all(lessThan(abs(c - target), vec3(threshold)));
}

// Cari baris pertama (y absolut di src) yang mengandung target_color.
// Dihitung di vertex shader (4x per mirror), bukan per piksel.
float find_row_y() {
    for (float dy = 0.0; dy < 256.0; dy += 1.0) {
        if (dy >= src_h) break;
        float sy = (src_y + dy) / u_src_size.y;
        for (float dx = 0.0; dx < 256.0; dx += 2.0) {
            if (dx >= src_w) break;
            vec3 c = texture2DLod(u_texture, vec2((src_x + dx) / u_src_size.x, sy), 0.0).rgb;
            if (is_match(c, target_color.rgb)) {
                return src_y + dy;
            }
        }
    }
    return -1.0;
}

void main() {
    gl_Position.x = 2.0 * (v_dst_pos.x / u_dst_size.x) - 1.0;
    gl_Position.y = 1.0 - 2.0 * (v_dst_pos.y / u_dst_size.y);
    gl_Position.zw = vec2(1.0);

    f_src_pos = v_src_pos / u_src_size;
    f_found_y = find_row_y();
}

// vim:ft=glsl

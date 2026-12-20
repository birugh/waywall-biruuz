# waywall-biruuz

Fork dari [waywall_generic_config](https://github.com/arjuncgore/waywall_generic_config) yang diubah untuk kebutuhan speedrunning pribadi.

> Panduan setup dan konfigurasi lengkap ada di `README-CONFIG.md` (README asli). Di bawah ini cuma perubahan yang dilakukan di sini.

## Perubahan untuk speedrunning

1. Saat remaps dimatikan, thin, wide, dan tall tetap bisa dipakai. Biasanya kalau remaps dimatikan (misalnya pas lagi chat), macro resolusi ikut mati. Di sini nggak. Thin/wide/tall tetap jalan kapan pun, jadi nggak perlu toggle-togglan lagi pas F3 search atau measuring.

2. E-counter dan persen mirror diatur terpisah untuk mode thin dan tall. Posisi e-counter bisa di-set masing-masing buat kondisi thin dan tall. Angka persen juga bisa tampil bersih tanpa background, jadi lebih gampang dibaca pas ngukur.

3. Remap keyboard lengkap untuk crafting cepat. Semua craft penting sudah di-remap biar nggak perlu buka crafting table manual. Tombol toggle remaps dipindah ke `Shift-T`.

4. Ninjabrain Bot sudah disetting. Config Ninjabrain Bot (buat hitung eye) tinggal pakai, nggak perlu set manual lagi.

5. Kalkulator sensitivitas di-bundle. Kalkulator sens mcsr (buat ngitung sens boat eye) ikut dibawa sebagai submodule, jadi tinggal clone langsung kebawa.

6. Toggle F3 lewat `scripts/f3_release_listener.py`. `F24` dikirim pas F3 dilepas tanpa combo, jadi debug menu Minecraft 1.16.1 dan `f3_res` tetap sinkron. Combo yang nggak nge-toggle debug menu dikecualikan lewat `CHORD_KEYS`: `F3+F4` dan combo debug 1.16.1 (`A/B/C/D/F/G/H/I/N/P/Q/T`, `Esc`). Sama kayak Minecraft, combo cuma dihitung kalau tombol combo-nya ditekan pas F3 lagi ditahan; tombol yang sudah ditahan sebelum F3 atau cuma dilepas saat F3 ditahan nggak dihitung chord. Tombol kayak CapsLock di antaranya nggak ngerusak deteksi. Kode di `CHORD_KEYS` itu tombol sebelum remap waywall, jadi isinya tombol fisik yang di-`remaps.lua` jadi combo debug: `X`->A, `D`->B, `P`->C, `C`->D, `N`->F, `V`->G, `1`->H, `Q`->I, `F`->N, `B`->P, `I`->Q. Combo `F3+1/2/3` belum ada di 1.16.1 (baru ada di 1.17), jadi tombol fisik `H`, `8`, `KPPLUS` (yang dilihat game sebagai `1`, `2`, `3`) bukan chord. Contoh: buat F3+H (advanced tooltip) tombol fisiknya `1`; buat chunk border (F3+G) tombol fisiknya `V` atau CapsLock+G (kanata ngirim `V`). Tombol lain (WASD, shift, trigger thin) nggak batalin pengiriman. Habis `F3+F4`, Minecraft 1.16.1 butuh dua kali tekan F3 untuk buka debug menu (bug MC-183776), jadi listener ikut ngelewatin satu tekan F3 biar mirror tetap sinkron. Saat remaps di-toggle off (`Shift-F9`), waywall menulis status ke `~/.cache/waywall/remaps-state` (atomik, ditulis saat load dan tiap toggle), lalu listener memakai daftar chord tombol mentah (`A/B/C/D/F/G/H/I/N/P/Q/T`, `Esc`, `F4`) karena game langsung melihat tombol fisik. Kalau file hilang atau tidak valid, listener pakai status terakhir (default on).

## Instalasi

```bash
git clone --recurse-submodules git@github.com:birugh/waywall-biruuz.git ~/.config/waywall
# atau kalau sudah clone biasa:
git submodule update --init --recursive
```

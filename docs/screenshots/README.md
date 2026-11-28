# Tangkapan layar

Tempat untuk tangkapan layar `'Adatan v2`. Direktori ini sengaja kosong: berkas
gambar diambil dari perangkat sungguhan, bukan hasil render di mesin pengembang.

| Berkas | Isi |
|---|---|
| `today.png` | command center: kartu target + progres, ledger `PAGI` / `SIANG / SORE` / `MALAM` |
| `history.png` | ringkasan bulan, insight titik rawan, kalender, detail hari |
| `settings.png` | target & countdown, notifikasi, backup & restore, data |
| `empty.png` | empty state instalasi baru dengan dua CTA |

Cara mengambil: jalankan `env -u JAVA_HOME flutter run -d <device>` lalu
`adb exec-out screencap -p > docs/screenshots/today.png`.

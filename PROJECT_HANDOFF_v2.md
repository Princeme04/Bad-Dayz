# Project Handoff v2: Godot 2D Survival Platformer ("Bad Dayz")

Pakai file ini di awal chat baru (menggantikan `PROJECT_HANDOFF.md` yang lama). Upload juga:
- `Laporan_GDD_Chapters_1-4.pdf`
- semua script di `res://scripts/` (daftar di bagian 4)

Status per akhir chat ini: **Step 1-8 sudah ditulis. Step 1-4 sudah dites user. Step 5-8 ditulis tetapi BELUM dikonfirmasi lewat playtest user, dan saya (Claude) tidak bisa menjalankan Godot, jadi semuanya belum terverifikasi.** Terakhir, user melaporkan error parse karena 6 file Step 8 belum ada di `res://scripts/` (lihat bagian 8).

---

## 1. Konteks

- **User**: mahasiswa Universitas Muhammadiyah Malang (mata kuliah Pengembangan Game). Membangun game 2D survival-horror platformer di **Godot 4.7.2 stable**, GDScript. **Menulis dalam Bahasa Indonesia** (kadang campur Inggris); balas dalam bahasa yang ia pakai. GDD ditulis dalam Bahasa Indonesia.
- **Game** (GDD Bab 1-4): Finn, teknisi pemeliharaan Apex Corp, kabur dari gedung kantor berzombi lantai demi lantai. Zombi biasa (60 HP) dan Urban Zombie (120 HP, lapis baja, lebih cepat).
- **Pilar desain**: (1) kerapuhan sumber daya, bukan fantasi kekuatan; (2) kelincahan hit-and-run; (3) realisme akustik (suara adalah mekanik); (4) penguatan narasi kontekstual.
- **Skala**: 1 m = 16 px, resolusi dasar 320x180, tile 16x16.
- **Saran lingkup yang sudah diberikan**: vertical slice dulu. Dipotong dari slice: Raider, pistol rakitan, Lantai 4/atap.
- **Pengaturan proyek** (sudah): Rendering Compatibility; viewport 320x180 dengan override window (mis. 1280x720), Stretch Mode `viewport`, Scale Mode `integer`; Default Texture Filter `Nearest`; physics 60 tick; folder `scenes/ scripts/ assets/ resources/`.

## 2. Roadmap dan status

| # | Step | Status |
|---|---|---|
| 1 | Setup + gerak pemain | selesai, dites |
| 2 | Stamina + HP | selesai, dites |
| 3 | Serangan kunci inggris | selesai, dites (sempat terasa lambat -> diperbaiki di Step 4) |
| 4 | Zombi dasar + perbaikan rasa serangan | selesai, dites (user sempat salah nama node `Visual`, sudah diperbaiki) |
| 5 | Sistem akustik + stealth | **ditulis, belum dikonfirmasi** |
| 6 | Looting + inventaris 12 slot | **ditulis, belum dikonfirmasi** |
| 7 | Pedagang + UI barter | **ditulis, belum dikonfirmasi** |
| 8 | Level (3 lantai), pintu, kartu akses, alarm, checkpoint, menang | **ditulis, belum dikonfirmasi; user sedang memperbaiki error parse** |
| 9 | Art + audio (sprite, PointLight2D, bus audio, suara redam) | **BERIKUTNYA** |
| 10 | Polish: fade-to-red saat mati, layar judul, kontrol gamepad lengkap, partikel | belum |

## 3. Keputusan desain yang sudah diambil (di luar / menyimpang dari GDD)

Semua ini harus dicatat kembali ke GDD user bila dipertahankan:
- Timing serangan diubah: windup **0.12** (GDD 0.25), active **0.12** (GDD 0.15), recovery **0.3** (GDD 0.4). Tabel 3.1 perlu diperbarui.
- Telegraph serangan: `Flash` redup saat windup, terang saat aktif; lunge maju 90 px/s; hit-stop 50 ms; pitch suara acak 0.9-1.1.
- **Perban tidak instan**: tahan **H** selama 2 detik, terkunci, batal jika kena pukul (pilar 1 menolak "item regenerasi instan tanpa risiko").
- Item bertumpuk dalam slot (nilai saya): scrap 10, perban 3, suku cadang 5, kartu 1. Barang yang tidak muat jatuh ke lantai (GDD edge case).
- Nilai placeholder (bukan dari GDD): `infection_per_bite` 25, `attack_move_multiplier` 0.3, radius suara ayunan 5 m, sudut kerucut 40 derajat, semua ambang detection, dll. (lihat `balance.gd`, subgroup "Placeholders").
- Upgrade kunci inggris disimpan pada pemain (`wrench_damage_bonus`, `wrench_stagger_bonus`), tidak mengubah `balance.tres`.
- Respawn setelah mati: HP minimal 50%, infeksi maksimal 50% (placeholder).
- Pedagang hanya menjual 3 barang (perban, upgrade kepala kunci inggris, Kartu Lv2); pistol belum ada.

## 4. File dan arsitektur (`res://scripts/`)

| File | class_name | extends | Fungsi |
|---|---|---|---|
| `balance.gd` | Balance | Resource | Semua angka tuning; instance disimpan di `resources/balance.tres` |
| `player.gd` | (tidak ada) | CharacterBody2D | Gerak, stamina, HP, infeksi, serangan, suara, input |
| `zombie.gd` | Zombie | CharacterBody2D | AI + meter deteksi |
| `dummy.gd` | (tidak ada) | CharacterBody2D | Dummy latihan (tidak dipakai di lantai) |
| `hud.gd` | (tidak ada) | CanvasLayer | Bar HP/stamina/infeksi + 12 slot inventaris |
| `camera_shake.gd` | (tidak ada) | Camera2D | Getar kamera saat `hit_landed` |
| `inventory.gd` | Inventory | Node | Slot, `add_item/remove_item/count_of/has_item`, signal `changed` |
| `item_db.gd` | ItemDB | RefCounted | Definisi item: id, nama, stack, warna |
| `pickup.gd` | Pickup | Area2D | Barang jatuh di lantai, diambil otomatis |
| `loot_container.gd` | LootContainer | Node2D | Wadah yang bisa digeledah (menggambar dirinya sendiri) |
| `interactor.gd` | Interactor | Node2D | Aksi tahan-tombol (geledah, dobrak, pakai pintu, perban) |
| `trader.gd` | Trader | Node2D | NPC pedagang, stok terbatas, aturan transaksi |
| `barter_menu.gd` | BarterMenu | CanvasLayer | Jendela barter (mouse / keyboard / gamepad) |
| `door.gd` | Door | StaticBody2D | Pintu macet (dobrak) atau berkartu |
| `exit_door.gd` | ExitDoor | Node2D | Tangga / lift; menang jika `next_scene` kosong |
| `checkpoint_zone.gd` | CheckpointZone | Area2D | Simpan progres di zona aman |
| `alarm_trigger.gd` | AlarmTrigger | Area2D | Alarm gedung Lantai 2 |
| `run_state.gd` | RunState | RefCounted | Progres lintas scene (static vars, tanpa autoload) |
| `end_screen.gd` | EndScreen | CanvasLayer | Layar kemenangan |
| `level.gd` | Level | Node2D | Base class pembuat lantai greybox |
| `floor_1.gd`, `floor_2.gd`, `floor_3.gd` | (tidak ada) | Level | Layout tiap lantai |

### Scene
- `scenes/player.tscn`: `Player` (CharacterBody2D, script player.gd, slot Balance = balance.tres) dengan anak `CollisionShape2D` (10x24), `Visual` (ColorRect), `Camera2D` (camera_shake.gd), `AttackHitbox` (Area2D, layer none, mask 2; anak `CollisionShape2D` 18x16 di (14,0), `Flash` ColorRect), `HitSound` (AudioStreamPlayer, opsional). **Nama node harus persis.** Alpha warna `Flash` disarankan dinaikkan ke ~80%.
- `scenes/zombie.tscn`: `Zombie` (zombie.gd, Layer 2, Mask 1, slot Balance = balance.tres) dengan `CollisionShape2D` (10x24) dan `Visual` (ColorRect, posisi (-5,-12), ukuran (10,24)).
- `scenes/dummy.tscn`, `scenes/test_level.tscn`: lama (TileMapLayer), tidak dipakai lantai baru.
- `scenes/floor_1.tscn`, `floor_2.tscn`, `floor_3.tscn`: masing-masing **satu Node2D + script lantai**; semuanya dibangun runtime. Project Main Scene = `floor_1.tscn`.
- Collision layer: **1 = dunia + pemain + pintu**, **2 = musuh**. Hitbox pemain hanya melihat layer 2. Zombi mask 1. Pickup/Checkpoint/Alarm (Area2D) mask 1. Pemain tembus musuh (mask 1 saja).

### Input (didaftarkan lewat kode di `player._register_inputs`)
`move_left` A/panah kiri, `move_right` D/panah kanan, `jump` Space/W/panah atas, `crouch` Ctrl/C, `sprint` Shift, `attack` X / klik kiri / gamepad X, `interact` **E** / gamepad Y, `use_bandage` **H** / D-pad bawah. Debug (build debug): `K` damage 20, `J` heal 30, `L` infeksi, `O` +10 scrap. Gamepad untuk jump/crouch/sprint belum ada.

### Antarmuka penting
- **Musuh**: harus punya `take_hit(damage, stagger_seconds, from_position)` dan berada di group `"enemies"` (Zombie juga di group `"hearers"`).
- **Pemain** (group `"player"`): signal `hp_changed`, `stamina_changed`, `infection_changed`, `hit_landed`, `damaged`, `died`; API `take_damage`, `heal`, `add_infection`, `cure_infection`, `spend_stamina`, `drain_all_stamina`, `emit_noise(radius_m, gain)`, `is_attacking()`, `apply_wrench_upgrade(dmg, stagger)`; state `hp`, `stamina`, `infection_pct`, `is_dead`, `is_crouching`, `is_sprinting`, `facing`, `inventory`, `movement_locked` (dikunci Interactor), `input_locked` (dikunci menu), `balance`.
- **Suara**: pemain memanggil `get_tree().call_group("hearers", "hear_noise", source, radius_px, gain)`. Langkah kaki: `gain = detection_fill_rate * delta` tiap frame (hanya saat bergerak di lantai; jongkok 0.5 m, jalan 2.5 m, sprint 6 m). Letupan (ayunan, dobrak pintu): `gain = burst_detection_gain` (100 = langsung waspada penuh). Tembok di antara sumber dan zombi (raycast layer 1) meredam radius x0.5.
- **Interactable** (group `"interactables"`): `is_available()`, `can_interact(player)`, `get_hold_time(balance)`, `has_search_noise()`, `get_prompt(player)`, `set_highlight(on)`, `finish(player, interactor)`, properti `size_px`. Dipenuhi oleh LootContainer, Door, ExitDoor. `Interactor` dibuat oleh pemain lewat kode (bersama `Inventory`), tanpa perubahan scene.
- **Zombie AI**: state `PATROL, INVESTIGATE, CHASE, ATTACK, STAGGER, DEAD`. Meter `detection` 0-100: bertambah dari suara (dan dari kerucut pandang, termasuk raycast tembok), turun 15%/detik. >=20 menyelidiki, 100 mengejar, <30 saat mengejar menyerah dan menyelidiki. Serangan punya windup 0.5 detik (tubuh putih = bersiap memukul). Zombi memanjat meja dengan jeda (`zombie_vault_*`). Warna: hijau patroli, kuning pucat menyelidiki, merah mengejar, putih windup, oranye goyah. Ada bar deteksi dan kerucut pandang transparan (`show_cone`).
- **RunState**: `checkpoint(player)` menyimpan HP, infeksi, slot inventaris, bonus kunci inggris; `apply_to(player)` dipanggil di `player._ready`; `died` diset di `_die`; `reset()` saat mulai ulang dari layar kemenangan. Snapshot diambil otomatis saat lantai dimuat, saat memasuki `CheckpointZone`, dan saat pindah lantai lewat `ExitDoor`.
- **Level helpers** (satuan tile; `GROUND=10`, `CEIL=3`, tinggi 12 tile): `solid`, `add_desk(x,w)`, `add_wall`, `add_doorway`, `add_door(x, Door.Kind, card)`, `add_container(x, name, guaranteed_item, count)`, `add_zombie(x, urban, patrol_tiles)`, `add_trader(x)`, `add_exit(x, next_scene, card, label)`, `add_alarm(x0,x1)`, `add_checkpoint(x0,x1)`. Level juga membuat HUD, batas kamera, judul lantai, dan mencetak ringkasan loot yang diharapkan di Output.

### Layout lantai (rangkuman)
- **Lantai 1** (64 tile): ruang generator (3 container, 1 berisi 3 scrap pasti), pintu macet, koridor + 1 zombi (di luar jangkauan 12 m dobrakan), gudang + 1 zombi, tangga ke Lantai 2 tanpa kartu.
- **Lantai 2** (96 tile): labirin bilik (meja 2 tile), 3 zombi + 1 urban, ruang server dengan **Kartu Lv1** (container pasti "Terminal admin"), pintu sekat berkartu Lv1, zona alarm 12 detik di baliknya, tangga ke Lantai 3.
- **Lantai 3** (72 tile): lobi aman (pedagang, checkpoint, tanpa musuh), koridor eksekutif (3 zombi, 1 urban), **lift darurat butuh Kartu Lv2** (beli 20 scrap) = kemenangan.

## 5. Nilai tuning (`balance.gd`) dan perbedaan dari default

Default skrip mengikuti GDD Tabel 3.1-3.5. Ringkasan grup: Player, Stamina, Infection, Wrench (+Exhausted, Feel), Enemies, Acoustics, Looting, Barter, Levels. Nilai penting: HP 100, stamina 100, jalan/crouch/sprint 2.8/1.2/4.8 m/s, sprint 10 stamina/detik, recharge 20/detik setelah 1.0 detik, zombi 60 HP / urban 120 HP, 20 damage per pukulan zombi, kunci inggris 25 damage / 30 stamina / stagger 1.2 detik, loot 1.5 detik (40% scrap 1-3, 30% perban, 20% suku cadang, 10% kosong), barter 5/12/20 scrap, `vendor_safe_distance_m` 5.0.

**Nilai di `balance.tres` milik user bisa berbeda dari default skrip** (resource menimpa default). Dari screenshot terakhir: Crouch 3.0, Walk 7.0, Run 10.0, Sprint Stamina Cost 25 (ada tanda panah reset = diubah manual). Belum jelas apakah disengaja. Karena itu `zombie_speed_m` (2.5) terlalu lambat; saran yang diberikan: `zombie_speed_m` ~5.5 dan `urban_zombie_speed_m` ~7.5 jika kecepatan pemain dipertahankan, dan Sprint Stamina kembali ke 10. Kecepatan pemain juga sempat diset `jump_height_px = 40` (bukan 28 seperti catatan lama).

## 6. Keterbatasan dan masalah yang diketahui

- Step 5-8 belum diverifikasi (lihat atas). Kemungkinan ada bug kecil; minta user kirim screenshot error/Output.
- Mati lalu reload mereset container (loot bisa diulang); status container belum disimpan.
- Pistol (30 scrap), Raider, Lantai 4/atap belum ada.
- **Suku cadang kunci inggris belum punya fungsi.** Usul: bahan peningkatan senjata di pedagang. Belum diputuskan user.
- Placeholder kode: kematian = reload scene setelah 1.5 detik (belum ada fade-to-red), partikel/suara belum ada (`HitSound`, `Success Sound` opsional), gamepad belum lengkap, teks memakai font bawaan ukuran 8 (buram di 320x180).
- Layer musuh: pemain tembus zombi (sengaja, bisa ditinjau).
- **Inkonsistensi GDD**: Bab 4.1.2-4.1.3 bilang Finn mendaki menuju "lobi lantai dasar", sedangkan Bab 3.4 menaruh lobi aman di Lantai 3 (lebih tinggi dari Lantai 1). User perlu menyamakan arah (naik/turun).
- Tabel GDD yang perlu diperbarui jika nilai dipertahankan: 3.1 (timing), 3.3 (placeholder deteksi), 3.5 (nilai baru).

## 7. Pelajaran teknis dari sesi ini (hindari terulang)

- Setelah menambah file dengan `class_name` baru, user **harus reload project** (Project -> Reload Current Project), kalau tidak muncul "Could not resolve class". Pastikan setiap file di daftar bagian 4 benar-benar ada di `res://scripts/`; pesan Claude yang terpotong pernah membuat 6 file tidak terkirim.
- Jangan memakai `:=` pada hasil pemanggilan dinamis (Variant); beri tipe eksplisit.
- Indentasi memakai **tab** (periksa dengan grep sebelum menyerahkan).
- Nama node di scene harus persis sesuai `$Nama` / `get_node` (error umum: `ColorRect` belum diganti nama menjadi `Visual`).
- `balance.tres` yang tersimpan menimpa default; variabel baru otomatis memakai default skrip.

## 8. Posisi terakhir percakapan

User menjalankan game dan mendapat error parse: `Level`, `Door`, `ExitDoor`, `AlarmTrigger`, `CheckpointZone`, `RunState`, `EndScreen` "not declared", yang berantai ke `floor_1/2/3.gd` dan `player.gd`. Penyebab: enam file (`run_state.gd`, `door.gd`, `exit_door.gd`, `checkpoint_zone.gd`, `alarm_trigger.gd`, `end_screen.gd`) belum ada di `res://scripts/`. Solusi yang diberikan: taruh keenam file itu, reload project, lalu cek Debugger. **Belum ada konfirmasi bahwa ini beres.** Langkah pertama di chat baru: tanyakan apakah error sudah hilang dan minta hasil tes checklist Step 8 (atau screenshot error baru).

Checklist tes Step 8 (belum dijalankan user): dobrak pintu macet lalu bunuh 2 zombi di Lantai 1; mati sengaja dengan K dan pastikan progres item terbawa; Lantai 2: ambil Kartu Lv1, buka pintu sekat, alarm berbunyi, lari ke tangga; Lantai 3: beli Kartu Lv2 (O = +10 scrap debug), buka lift, layar kemenangan, E untuk mulai ulang; zombi tidak boleh menembus pintu tertutup.

## 9. Langkah berikutnya (rencana)

1. Konfirmasi dan perbaiki hasil playtest Step 5-8 (prioritas: error, kecepatan, rasa hit-and-run, keseimbangan scrap yang dicetak Output).
2. **Step 9: art dan audio.** Sprite pixel-art (Finn, Trader, Zombie, Urban Zombie; aset sudah ada di GDD Gambar 4.1-4.6), TileSet/TileMapLayer menggantikan solid ColorRect, `PointLight2D` + senter, bus audio dan redaman suara (Bab VII GDD), suara langkah berbasis material, musik.
3. Step 10: polish (fade-to-red, layar judul, kontrol gamepad lengkap, simpan status container, partikel, HUD sesuai Bab VIII).
4. Opsional bila waktu ada: pistol dan peluru, Raider, Lantai 4/atap, fungsi suku cadang kunci inggris.
5. Bantu update GDD (Bab V-VIII) agar sesuai implementasi.

## 10. Cara bekerja dengan user ini

- Jelaskan langkah dengan jelas (user mengikuti di editor Godot): beri nama node persis, jalur menu editor, dan nilai Inspector.
- User sering mengirim screenshot error; periksa nama node, layer, dan lampiran script lebih dulu, lalu cek apakah semua file terbaru benar-benar ada di `res://scripts/`.
- Berikan file lengkap (bukan potongan), pertahankan perubahan langkah sebelumnya, dan sertakan checklist tes serta pertanyaan lanjutan. Selalu gunakan `present_files` untuk file yang dibuat.
- Pertahankan nilai GDD sebagai default; tandai nilai buatan sendiri sebagai placeholder.
- Jangan mengklaim sesuatu sudah dites jika belum dijalankan di Godot.

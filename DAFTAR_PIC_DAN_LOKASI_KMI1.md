# DAFTAR PIC & MAPPING LOKASI MAINTENANCE PLANT 1000 (KMI 1)
**PT Kayu Mebel Indonesia (PWID Maintenance Management System)**  
*Dokumen Pemetaan Unit Kerja, Area Fungsional, dan Penanggung Jawab Teknisi*  
*Update Data: 29 Oktober 2026*

---

## 1. Ringkasan Eksekutif

Dokumen ini memuat daftar resmi pemetaan penanggung jawab teknisi (*Person in Charge* / PIC), anggota regu, nomor identifikasi karyawan (NIK), serta cakupan area fungsional (*Functional Location* / SAP `TPLNR`) di **Plant 1000 (KMI 1)**.

Pemetaan ini menjadi acuan operasional lapangan dan logika otomatisasi sistem untuk:
1. **Routing Laporan Kerusakan (*Direct Routing*)**: Notifikasi kerusakan yang di-submit operator di Plant 1000 otomatis dialirkan ke regu teknisi unit kerja yang bersangkutan.
2. **Open Pool & Klaim Mandiri**: Teknisi hanya dapat melihat dan mengklaim antrian kerusakan pada unit kerjanya sendiri.
3. **Auto-Eskalasi 15 Menit**: Apabila tiket kerusakan dalam pool terbuka tidak diambil teknisi mana pun dalam 15 menit, sistem secara otomatis menerbitkan Work Order dan menugaskan langsung ke **PIC Utama** unit tersebut.

---

## 2. Tabel Matriks PIC & Lokasi KMI 1 (Plant 1000)

| No | Unit / Seksi Kerja | Cakupan Area SAP (`TPLNR` / Kata Kunci) | Penanggung Jawab (PIC) & Anggota | NIK | Peran dalam Sistem |
|:--:|:---|:---|:---|:--:|:---|
| **1** | **SAWMILL & SLICER** | `SAWMILL`, `SLICER`, Area Pengolahan Kayu Gelondong KMI 1 | **Moh. Roji**<br>Buky Ade Firmansyah | `10000015`<br>`10000161` | **PIC Utama (Auto-Eskalasi)**<br>Anggota Teknisi Unit |
| **2** | **PANELING** | `PANELING`, Lini Pemotongan & Pemrosesan Panel Kayu | **Rudy Hadi Purnomo**<br>Sadio | `10000126`<br>`10008894` | **PIC Utama (Auto-Eskalasi)**<br>Anggota Teknisi Unit |
| **3** | **WOOD WORKING (WW)** | `WW`, `WOODWORKING`, Area Mesin Pengolahan Kayu | **Sulianto**<br>Moch. Fuad Firmansyah | `10000063`<br>`10000062` | **PIC Utama (Auto-Eskalasi)**<br>Anggota Teknisi Unit |
| **4** | **SECTION METAL** | `METAL` *(Lintas Plant 1000 & 2000)* | **Annas Ardiansyah**<br>Mochammad Irfan Firdaus | `10000144`<br>`10004994` | **PIC Utama (Auto-Eskalasi)**<br>Anggota Teknisi Unit |
| **5** | **FACTORY OFFICE & UTILITIES** | `OFFICE`, `UTILITY`, `UTILITIES`, `FACTORY` (Plant 1000) | **Rudi Antoni**<br>Moh. Roji<br>Buky Ade Firmansyah | `10000011`<br>`10000015`<br>`10000161` | **PIC Utama (Auto-Eskalasi)**<br>Anggota Pendukung<br>Anggota Pendukung |
| **6** | **MOCKUP, LOBBY & GENERAL** | `MOCKUP`, `MOCK UP`, `GD035`, `LOBBY`, `GENERAL` (KMI 1) | **Muhammad Zaky Kamal** | `10008976` | **PIC Khusus Fasilitas KMI 1** |
| **7** | **FINISH GOOD WAREHOUSE (FWH)** | `FWH`, `WAREHOUSE` | **Kelvin Erlangga** *(beserta regu FWH)* | `10008412` | **PIC Utama Gudang Jadi** |

---

## 3. Rincian Penugasan & Tanggung Jawab Per Seksi

### 3.1. Seksi Sawmill & Slicer
* **PIC Utama**: Moh. Roji (`10000015`)
* **Anggota Regu**: Buky Ade Firmansyah (`10000161`)
* **Lingkup Mesin & Fasilitas**:
  * Mesin Band Saw, Log Carriage, Chainsaw log, pemotong kayu glondongan.
  * Mesin Slicer veneer, rotary lathe, knife grinder / asah pisau sawmill.
  * Jalur hidrolik, sling, dan transfer chain di area Sawmill KMI 1.

### 3.2. Seksi Paneling
* **PIC Utama**: Rudy Hadi Purnomo (`10000126`)
* **Anggota Regu**: Sadio (`10008894`)
* **Lingkup Mesin & Fasilitas**:
  * Mesin multi-rip saw, double end tenoner, cold press / hot press panel.
  * Cross-cut saw, laminating press, dan conveyor pengumpan panel kayu.

### 3.3. Seksi Wood Working (WW)
* **PIC Utama**: Sulianto (`10000063`)
* **Anggota Regu**: Moch. Fuad Firmansyah (`10000062`)
* **Lingkup Mesin & Fasilitas**:
  * Mesin planer 4 sisi (moulder), jointer, spindle shaper, router tangan/meja.
  * Wide belt sander, mesin mortising, tenoning, dan bor multispindle kayu.
  * Sistem blower & ducting pembuangan serbuk kayu (*dust collector*) area WW.

### 3.4. Seksi Metal (Fabrikasi & Perbaikan Logam)
* **PIC Utama**: Annas Ardiansyah (`10000144`)
* **Anggota Regu**: Mochammad Irfan Firdaus (`10004994`)
* **Lingkup Fasilitas**:
  * Fabrikasi dudukan mesin, rak besi, pengelasan struktur baja pabrik KMI 1.
  * Servis mesin bending, las listrik/MIG/TIG, dan modifikasi bracket mekanik.

### 3.5. Seksi Factory Office & Utilities
* **PIC Utama**: Rudi Antoni (`10000011`)
* **Anggota Pendukung**: Moh. Roji (`10000015`), Buky Ade Firmansyah (`10000161`)
* **Lingkup Fasilitas**:
  * Panel distribusi listrik utama (LVMDP/MDP), trafo, genset pabrik KMI 1.
  * Kompresor angin sentral, instalasi pipa angin utama (*air piping ring*).
  * Gedung kantor KMI 1, sistem pendingin (AC), penerangan gedung, dan sanitasi/pompa air.

### 3.6. Fasilitas Khusus: Mockup, Lobby & General Maintenance KMI 1
* **PIC Khusus**: Muhammad Zaky Kamal (`10008976`)
* **Lingkup Fasilitas**:
  * Gedung Mockup Sample KMI 1 (`GD035`), perakitan produk display prototipe.
  * Lobby utama KMI 1, ruang rapat tamu, dan general maintenance KMI 1.

### 3.7. Seksi Finish Good Warehouse (FWH)
* **PIC Utama**: Kelvin Erlangga (`10008412`)
* **Regu FWH**: NIK `10008545`, `10008549`, `10008453`, `10007777`
* **Lingkup Fasilitas**:
  * Gudang penyimpanan barang jadi KMI 1, area staging, loading dock kontainer.

---

## 4. Daftar Personel Teknisi Resmi KMI 1

Berikut daftar teknisi resmi Plant 1000 yang terdata pada sistem evaluasi kinerja KPI & Dashboard Maintenance:

1. **Annas Ardiansyah** — NIK `10000144` *(Section Metal)*
2. **Mochammad Irfan Firdaus** — NIK `10004994` *(Section Metal)*
3. **Sulianto** — NIK `10000063` *(Wood Working)*
4. **Moch. Fuad Firmansyah** — NIK `10000062` *(Wood Working)*
5. **Rudy Hadi Purnomo** — NIK `10000126` *(Paneling)*
6. **Sadio** — NIK `10008894` *(Paneling)*
7. **Moh. Roji** — NIK `10000015` *(Sawmill & Slicer)*
8. **Buky Ade Firmansyah** — NIK `10000161` *(Sawmill & Slicer)*
9. **Rudi Antoni** — NIK `10000011` *(Factory Office & Utilities)*
10. **Muhammad Zaky Kamal** — NIK `10008976` *(Mockup, Lobby & General)*
11. **Kelvin Erlangga** — NIK `10008412` *(Finish Good Warehouse)*

---

## 5. Alur Kerja & Logika Sistem (System Rules)

```mermaid
flowchart TD
    A[Laporan Kerusakan Masuk] --> B{Identifikasi Plant & Floc}
    B -->|Plant 1000 - Sawmill/Slicer| C1[Pool Antrian: Unit Sawmill]
    B -->|Plant 1000 - Paneling| C2[Pool Antrian: Unit Paneling]
    B -->|Plant 1000 - Wood Working| C3[Pool Antrian: Unit WW]
    B -->|Plant 1000 - Metal| C4[Pool Antrian: Unit Metal]
    B -->|Plant 1000 - Office/Utility| C5[Pool Antrian: Office & Utilities]
    B -->|Plant 1000 - Mockup/Lobby/Gen| C6[Pool Antrian: Mockup & Lobby]

    C1 --> D{Klaim Teknis dlm 15 Menit?}
    C2 --> D
    C3 --> D
    C4 --> D
    C5 --> D
    C6 --> D

    D -->|Ya: Diklaim Manual| E[WO Terbit atas Nama Teknisi Pengklaim]
    D -->|Tidak: Melebihi 15 Menit| F[Auto-Eskalasi: WO Diberikan Otomatis ke PIC Utama Unit]
```

1. **Notifikasi Masuk (Push Notification)**:
   Saat operator menginput laporan kerusakan di Plant 1000, push notification web langsung dikirimkan ke perangkat teknisi unit terkait.
2. **Window Bebas Klaim (15 Menit)**:
   Selama 15 menit pertama, siapa pun anggota teknisi dalam unit tersebut berhak mengklik **"Ambil Pekerjaan Ini"**.
3. **Fallback Terikat (Auto-Assign PIC Utama)**:
   Jika 15 menit berlalu tanpa ada yang mengklaim, sistem otomatis menerbitkan Work Order SAP dan mengunci penugasan langsung ke **PIC Utama** unit terkait, lengkap dengan notifikasi peringatan eskalasi.

---
*Dokumen ini dibuat secara otomatis dari konfigurasi modul Z_MAINT_APP.*


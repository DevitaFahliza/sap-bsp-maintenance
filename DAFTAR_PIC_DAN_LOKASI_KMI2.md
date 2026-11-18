# DAFTAR PIC & MAPPING LOKASI MAINTENANCE PLANT 2000 (KMI 2)
**PT Kayu Mebel Indonesia (PWID Maintenance Management System)**  
*Dokumen Pemetaan Unit Kerja, Area Fungsional, dan Penanggung Jawab Teknisi*  
*Update Data: 29 Oktober 2026*

---

## 1. Ringkasan Eksekutif

Dokumen ini memuat daftar resmi pemetaan penanggung jawab teknisi (*Person in Charge* / PIC), anggota regu, nomor identifikasi karyawan (NIK), serta cakupan area fungsional (*Functional Location* / SAP `TPLNR`) di **Plant 2000 (KMI 2)**. 

Pemetaan ini menjadi acuan operasional lapangan dan logika otomatisasi sistem untuk:
1. **Routing Laporan Kerusakan (*Direct Routing*)**: Notifikasi kerusakan dari operator langsung diarahkan ke regu teknisi unit terkait.
2. **Open Pool & Klaim Mandiri**: Teknisi hanya dapat melihat dan mengklaim antrian kerusakan unit kerjanya.
3. **Auto-Eskalasi 15 Menit**: Apabila tiket kerusakan dalam pool tidak diambil teknisi mana pun dalam 15 menit, sistem secara otomatis menerbitkan Work Order dan menugaskan langsung ke **PIC Utama** unit tersebut.

---

## 2. Tabel Matriks PIC & Lokasi KMI 2 (Plant 2000)

| No | Unit / Seksi Kerja | Cakupan Area SAP (`TPLNR` / Kata Kunci) | Penanggung Jawab (PIC) & Anggota | NIK | Peran dalam Sistem |
|:--:|:---|:---|:---|:--:|:---|
| **1** | **CASEGOOD** | `CASEGOOD`, `CG`, `EDGE BANDING`, `MACHINING`, `BED`, `BRUNSWICK`, `SPORT GAME`<br>*(Mencakup 14 Mesin Machining & Lini Edge Banding)* | **Fernanda Syafyuda N. P. (Nanda)**<br>Samsuri<br>Muhammad Syahrul Masgianto<br>Thaufiq Dwi Cahyono (Topik) | `10008123`<br>`10000414`<br>`10008369`<br>`10000778` | **PIC Utama (Auto-Eskalasi)**<br>Anggota Teknisi Unit<br>Anggota Teknisi Unit<br>Anggota Teknisi Unit |
| **2** | **CHAIR** | `CHAIR` | **Slamet Riduwan**<br>Muhammad Nasyeh Aditya | `10000541`<br>`10008311` | **PIC Utama (Auto-Eskalasi)**<br>Anggota Teknisi Unit |
| **3** | **FINISHING & PACKING** | `PAINTING`, `FINISHING`, `PACKING`, `CARTON BOX` | **Eko Haryo Budi Prasetyo**<br>Ajudan Laksamana Y. P. (Judan) | `10000417`<br>`10008627` | **PIC Utama (Auto-Eskalasi)**<br>Anggota Teknisi Unit |
| **4** | **SECTION METAL** | `METAL` *(Lintas Plant 1000 & 2000)* | **Annas Ardiansyah**<br>Mochammad Irfan Firdaus | `10000144`<br>`10004994` | **PIC Utama (Auto-Eskalasi)**<br>Anggota Teknisi Unit |
| **5** | **BUILDING & UTILITIES** | `BUILDING`, `FACTORY`, `OFFICE`, `UTILITY` (Plant 2000) | **Jainul Arifin** | `10000591` | **PIC Utama (Gedung & Utilitas)** |
| **6** | **FINISH GOOD WAREHOUSE (FWH)** | `FWH`, `WAREHOUSE` | **Kelvin Erlangga** *(beserta regu FWH)* | `10008412` | **PIC Utama Gudang Jadi** |

---

## 3. Rincian Penugasan & Tanggung Jawab Per Seksi

### 3.1. Seksi Casegood & Machining
* **PIC Utama**: Fernanda Syafyuda Novarian Pradana (`10008123`)
* **Anggota Regu**:
  * Samsuri (`10000414`)
  * Muhammad Syahrul Masgianto (`10008369`)
  * Thaufiq Dwi Cahyono / Topik (`10000778`)
* **Supervisi Produksi**: Pak Feri (Korline Machining KMI 2)
* **Lingkup Mesin & Fasilitas**:
  * Seluruh mesin CNC Machining (14 unit mesin utama, misal Baccimaster, CNC Shoda, CMS Ares, Heian NC, dsb.).
  * Mesin Edge Banding otomatis, mesin Press Vinita / Hot Press, dan lini penempelan tepi.
  * Area perakitan Casegood, Bedroom set, Brunswick, dan Sport Game.

### 3.2. Seksi Chair
* **PIC Utama**: Slamet Riduwan (`10000541`)
* **Anggota Regu**:
  * Muhammad Nasyeh Aditya (`10008311`)
* **Lingkup Mesin & Fasilitas**:
  * Seluruh lini pembuatan kursi (*chair frame*, *assembly*, sanding kursi, bor duduk, Kitako, Twister, mesin profil kursi).
  * Pemeliharaan preventif vanbelt, timing belt, bearing spindle, dan pneumatic assembly kursi.

### 3.3. Seksi Finishing, Painting & Packing
* **PIC Utama**: Eko Haryo Budi Prasetyo (`10000417`)
* **Anggota Regu**:
  * Ajudan Laksamana Yustiarno Putra / Judan (`10008627`)
* **Lingkup Mesin & Fasilitas**:
  * Spray booth, push-pull exhaust, conveyor finishing, oven drying.
  * Mesin pembuat karton box (*Carton Box Maker*), strapping machine, dan area packing pengiriman.

### 3.4. Seksi Metal
* **PIC Utama**: Annas Ardiansyah (`10000144`)
* **Anggota Regu**:
  * Mochammad Irfan Firdaus (`10004994`)
* **Lingkup Mesin & Fasilitas**:
  * Mesin laser cutting / welding (Laser Gweike, OTC Robot / Welding OTC DT300P, dsb.).
  * Mesin tekuk plat (*bending*), shearing, drilling metal, dan instalasi pipa/stop kontak jalur metal.
  * Catatan: Tim Metal bertugas melayani fabrikasi dan perbaikan komponen metal di KMI 1 maupun KMI 2.

### 3.5. Seksi Building, Factory Office & Utilities
* **PIC Utama**: Jainul Arifin (`10000591`)
* **Lingkup Fasilitas**:
  * Fasilitas gedung pabrik Plant 2000, penerangan area kerja, atap/talang, saluran pembuangan, dan sistem kelistrikan utama gedung.
  * Ruang perkantoran pabrik, pendingin ruangan (AC), kompresor utility, dan fasilitas umum KMI 2.

### 3.6. Seksi Finish Good Warehouse (FWH)
* **PIC Utama**: Kelvin Erlangga (`10008412`)
* **Regu FWH**: NIK `10008545`, `10008549`, `10008453`, `10007777`
* **Lingkup Fasilitas**:
  * Area gudang produk jadi, loading dock, rack warehouse, dan peralatan material handling di area FWH.

---

## 4. Daftar Lengkap 11 Personel Teknisi Resmi KMI 2

Berikut adalah urutan 11 teknisi resmi Plant 2000 yang terdata pada KPI Evaluasi & Performa Maintenance:

1. **Annas Ardiansyah** — NIK `10000144` *(Section Metal)*
2. **Mochammad Irfan Firdaus** — NIK `10004994` *(Section Metal)*
3. **Fernanda Syafyuda Novarian Pradana** — NIK `10008123` *(Casegood)*
4. **Samsuri** — NIK `10000414` *(Casegood)*
5. **Muhammad Syahrul Masgianto** — NIK `10008369` *(Casegood)*
6. **Thaufiq Dwi Cahyono** — NIK `10000778` *(Casegood)*
7. **Slamet Riduwan** — NIK `10000541` *(Chair)*
8. **Muhammad Nasyeh Aditya** — NIK `10008311` *(Chair)*
9. **Eko Haryo Budi Prasetyo** — NIK `10000417` *(Finishing & Packing)*
10. **Ajudan Laksamana Yustiarno Putra** — NIK `10008627` *(Finishing & Packing)*
11. **Jainul Arifin** — NIK `10000591` *(Building & Utilities)*

---

## 5. Alur Kerja & Logika Sistem (System Rules)

```mermaid
flowchart TD
    A[Laporan Kerusakan Masuk] --> B{Identifikasi Plant & Floc}
    B -->|Plant 2000 - Casegood| C1[Pool Antrian: Unit Casegood]
    B -->|Plant 2000 - Chair| C2[Pool Antrian: Unit Chair]
    B -->|Plant 2000 - Finishing/Packing| C3[Pool Antrian: Unit Finishing & Packing]
    B -->|Plant 2000 - Metal| C4[Pool Antrian: Unit Metal]
    B -->|Plant 2000 - Building/Office| C5[Pool Antrian: Building & Utilities]

    C1 --> D{Klaim Teknis dlm 15 Menit?}
    C2 --> D
    C3 --> D
    C4 --> D
    C5 --> D

    D -->|Ya: Diklaim Manual| E[WO Terbit atas Nama Teknisi Pengklaim]
    D -->|Tidak: Melebihi 15 Menit| F[Auto-Eskalasi: WO Diberikan Otomatis ke PIC Utama Unit]
```

1. **Notifikasi Masuk (Push Notification)**:
   Saat operator input laporan kerusakan di Plant 2000, push notification web langsung dikirimkan ke seluruh teknisi yang terdaftar di unit tersebut.
2. **Window Bebas Klaim (15 Menit)**:
   Selama 15 menit pertama, siapa pun anggota teknisi dalam unit tersebut dapat menekan tombol **"Ambil Pekerjaan Ini"**.
3. **Fallback Terikat (Auto-Assign PIC Utama)**:
   Jika tidak ada yang mengambil hingga batas SLA 15 menit habis, sistem langsung menerbitkan Work Order SAP dan mengunci penugasan ke **PIC Utama** unit terkait, disertai notifikasi darurat.

---
*Dokumen ini dibuat secara otomatis dari konfigurasi modul Z_MAINT_APP.*


# 📘 BUKU PANDUAN ONBOARDING KPI ANALYST: MEMAHAMI SISTEM & BISNIS PROSES Z_MAINT_APP (SAP BSP PLANT MAINTENANCE)

> **Selamat Datang di Tim Pemeliharaan Pabrik (Plant Maintenance / PM)!**  
> Dokumen ini disusun khusus untuk rekan-rekan yang baru bergabung sebagai **KPI Analyst**, khususnya yang memiliki latar belakang non-manufaktur (seperti perbankan, perhotelan, atau *customer service*). Panduan ini merangkum seluruh alur sistem, proses bisnis, siklus dokumen SAP, hingga metodologi analisis data dengan analogi yang ramah dan aplikatif.

---

## 📑 DAFTAR ISI
1. [Pengantar & Pergeseran Pola Pikir (Mindset: Dari CS Bank ke Pabrik)](#1-pengantar--pergeseran-pola-pikir)
2. [Kamus Istilah: The Rosetta Stone (Dunia Bank vs Pabrik & SAP)](#2-kamus-istilah-the-rosetta-stone)
3. [Mengenal Aplikasi Z_MAINT_APP](#3-mengenal-aplikasi-z_maint_app)
4. [Struktur Organisasi & Multi-Plant](#4-struktur-organisasi--multi-plant)
5. [5 Peran Pengguna (User Roles) & Tanggung Jawabnya](#5-5-peran-pengguna-user-roles--tanggung-jawabnya)
6. [Tiga Pilar Pemeliharaan Mesin (Jenis Perawatan)](#6-tiga-pilar-pemeliharaan-mesin-jenis-perawatan)
7. [Alur Bisnis End-to-End: Siklus Hidup Tiket & Work Order](#7-alur-bisnis-end-to-end-siklus-hidup-tiket--work-order)
8. [Status Engine & Alur Transisi SAP](#8-status-engine--alur-transisi-sap)
9. [Formula & Metrik Utama yang Wajib Dikuasai KPI Analyst](#9-formula--metrik-utama-yang-wajib-dikuasai-kpi-analyst)
10. [Panduan Membaca Menu Reporting & Viewer Dashboard](#10-panduan-membaca-menu-reporting--viewer-dashboard)
11. [Jebakan Data (Data Traps) & Panduan Investigasi](#11-jebakan-data-data-traps--panduan-investigasi)

---

## 1. Pengantar & Pergeseran Pola Pikir

### Dari "Nasabah Komplain di CS" ke "Mesin Ngadat di Lantai Produksi"

Saat bekerja sebagai Customer Service (CS) di bank, tugas utamanya adalah menjaga kepuasan nasabah, menyelesaikan tiket keluhan (*Service Level Agreement* / SLA), dan memastikan transaksi berjalan lancar tanpa kendala sistem.

Di pabrik manufaktur, peran **KPI Analyst** sebenarnya memiliki fondasi yang identik, hanya saja "objek" dan "lingkungannya" yang berbeda:

```
[DUNIA PERBANKAN]                               [DUNIA PABRIK (PLANT MAINTENANCE)]
------------------                               ----------------------------------
Nasabah datang ke kantor cabang                  Operator mendapati mesin pabrik rusak/mati
CS mencatat nomor tiket keluhan                  Operator/Requester membuat Notifikasi Z1
CS disposisi tiket ke tim teknis/back-office     Admin maintenance membuatkan Work Order (WO)
Petugas IT/Teknisi ATM memperbaiki mesin         Mekanik mendatangi mesin, bawa kunci & perbaiki
CS memantau SLA penyelesaian tiket               KPI Analyst memantau Response Time & MTTR
Manajemen mengukur Uptime jaringan ATM           Manajemen mengukur Availability (%) mesin pabrik
```

### Mengapa Pemeliharaan Mesin Itu Krusial?
Jika mesin di pabrik mati mendadak (*breakdown*):
1. **Operator Menganggur**: Ratusan pekerja lini produksi terhenti menunggu mesin hidup.
2. **Keterlambatan Pengiriman (Delivery)**: Pesanan ekspor mebel/kayu berisiko terlambat sampai ke kontainer buyer.
3. **Biaya Membengkak**: Kerusakan komponen kecil yang terlambat ditangani bisa merusak modul kontrol utama seharga puluhan hingga ratusan juta rupiah.

Oleh karena itu, tugas Anda sebagai **KPI Analyst** adalah menjadi **"Dokter & Detektif Kinerja"**—melihat data, mendeteksi teknisi mana yang sigap, mesin mana yang sering sakit, dan bagian mana yang menghabiskan anggaran.

---

## 2. Kamus Istilah: The Rosetta Stone
*(Kamus Terjemahan Istilah Pabrik & SAP ke Bahasa Layanan Perbankan)*

| Istilah Pabrik / SAP | Padanan di Dunia Perbankan | Penjelasan Sederhana |
| :--- | :--- | :--- |
| **Notification (Z1)** | **Nomor Tiket Keluhan Nasabah** | Laporan awal bahwa ada masalah, belum ada pengerjaan resmi. Berisi deskripsi gejala mesin ngadat. |
| **Work Order (WO)** | **Instruksi Kerja Resmi / Surat Tugas** | Perintah kerja sah dari atasan kepada teknisi untuk turun ke lapangan membawa alat dan suku cadang. |
| **Asset / Equipment** | **Mesin ATM / Mesin EDC / Server Cabang** | Mesin fisik yang beroperasi di lantai produksi (misal: Mesin CNC, Mesin Sawmill, Kompresor). |
| **Work Center (WC)** | **Meja Teller / Pos Customer Service** | Kelompok regu kerja atau grup teknisi yang memiliki keahlian sejenis (misal: Regu Metal, Regu Kayu). |
| **TECO (Technically Completed)** | **Tiket Keluhan Selesai (Closed by Supervisor)** | Status ketika perbaikan fisik sudah selesai, mesin sudah dites dan diserahkan kembali ke operator. |
| **AFRU (Confirmation)** | **Catatan Struk Transaksi Teller** | Pencatatan jam kerja nyata (*actual hours*) berapa menit/jam mekanik memperbaiki mesin tersebut. |
| **Spare Part (Material)** | **Kertas Struk ATM / Pita Printer / Kartu Debit Fisik** | Suku cadang pengganti yang dipasang ke mesin (misal: Bearing, Sensor, Belt, Mata Pisau). |
| **PR & PO (Purchasing)** | **Pengadaan Formulir / Pembelian Inventaris Kantor** | Proses beli barang ke vendor luar jika suku cadang di gudang internal sedang kosong. |
| **Availability (%)** | **Uptime Jaringan ATM Cabang** | Persentase waktu mesin dalam kondisi sehat dan siap digunakan untuk produksi selama shift berjalan. |
| **MTTR (Mean Time to Repair)** | **Turnaround Time (TAT) Penyelesaian Masalah** | Rata-rata durasi waktu yang dibutuhkan teknisi dari mulai membongkar mesin sampai selesai normal kembali. |
| **MTBF (Mean Time Between Failures)** | **Interval Ketahanan Mesin Antar Kerusakan** | Rata-rata jarak waktu mesin hidup lancar sebelum rusak kembali (semakin lama angkanya, semakin bagus). |

---

## 3. Mengenal Aplikasi Z_MAINT_APP

**Z_MAINT_APP** (*SAP Business Server Pages Plant Maintenance*) adalah aplikasi web modern yang dibangun langsung di atas sistem ERP SAP pabrik.

```
       [ Layar Smartphone Mekanik / PC Operator / TV Viewer ]
                                 ▲
                                 │ (HTTP / Web Browser)
                                 ▼
                     [ Z_MAINT_APP (SAP BSP Engine) ]
                                 ▲
                                 │ (Internal Core Memory & RFC)
                                 ▼
                 [ SAP ERP Database Backend (ECC/S4) ]
   (Tabel Data: AUFK, AFVC, AFRU, RESB, COEP + Tabel Custom Z*)
```

### Mengapa Aplikasi Ini Dibuat?
Dahulu, teknisi dan admin harus membuka software SAP GUI hitam-abu-abu yang rumit di komputer kantor, membawa kertas formulir manual ke pabrik, dan mengetik ulang data di sore hari.
Dengan **Z_MAINT_APP**:
- Operator lapor kerusakan langsung foto via ponsel.
- Mekanik menerima notifikasi WhatsApp/Push Notif di HP, klik tombol **"Start Timer"**, dan scan suku cadang pakai kamera AI.
- Manajemen dan Anda (KPI Analyst) dapat memantau pergerakan data secara **real-time detik itu juga**.

---

## 4. Struktur Organisasi & Multi-Plant

Perusahaan memiliki 3 lokasi pabrik (*Plant*). Data operasional dipisahkan berdasarkan kode pabrik:

```
┌────────────────────────────────────────────────────────┐
│                   ACTIVE_PLANT FILTER                  │
├──────────────────┬──────────────────┬──────────────────┤
│    PLANT 1000    │    PLANT 2000    │    PLANT 3000    │
│  KMI 1 - Sidoarjo│  KMI 2 - Sidoarjo│  KMI 3 - Semarang│
│ (Fokus Scorecard │(Evaluasi Global /│(Evaluasi Global /│
│   Teknisi Resmi) │  Performa Umum)  │  Performa Umum)  │
└──────────────────┴──────────────────┴──────────────────┘
```

> [!IMPORTANT]
> **Catatan Analisis untuk KPI Analyst:**  
> Di sistem terdapat *switcher* Plant di bilah navigasi kiri (sidebar).  
> * **KMI 1** memiliki pembagian 9 teknisi resmi ke 5 area (*Metal, Wood Working, Paneling, Sawmill/Slicer, Utilitas*), sehingga modul **KPI Scorecard** berjalan penuh di sini.  
> * **KMI 2 & KMI 3** teknisinya menangani mesin secara silang/umum, sehingga performanya dinilai dari volume Work Order selesai (Tab Performance Global).

---

## 5. 5 Peran Pengguna (User Roles) & Tanggung Jawabnya

Di dalam sistem Z_MAINT_APP, setiap pengguna memiliki tugasnya masing-masing:

```
  [1. REQUESTER] ──(Buat Laporan)──► [2. ADMINISTRATOR] ──(Tugaskan WO)──► [3. MEKANIK]
   (Operator)                            (Supervisor)                         (Teknisi)
                                                                                  │
                                                                         Butuh Spare Part?
                                                                                  │
  [5. VIEWER / KPI ANALYST] ◄──(Pantau Hasil Data)── [4. PURCHASING] ◄────────────┘
     (Monev Kinerja)                                   (Beli Part)
```

1. **REQUESTER (Operator Produksi)**  
   * **Tugas**: Pengguna mesin di lantai pabrik. Ketika mesin macet, bergetar aneh, atau korslet, mereka membuka form `req_create.htm`, foto kondisi mesin, dan mengirim laporan (Notifikasi Z1).  
   * *Analogi*: Nasabah yang menekan tombol darurat atau lapor ke CS.

2. **ADMINISTRATOR (Planner / Supervisor Maintenance)**  
   * **Tugas**: Mengatur lalu lintas penanganan. Meninjau notifikasi masuk, mengubahnya menjadi Work Order resmi (`admin_wo_create.htm`), menunjuk teknisi penanggung jawab, serta melakukan verifikasi akhir saat mesin sudah selesai diperbaiki (**Verifikasi TECO**).  
   * *Analogi*: Supervisor CS / Unit Head yang mendisposisikan tiket dan melakukan supervisi mutu penanganan.

3. **MEKANIK (Technician)**  
   * **Tugas**: Eksekutor di lapangan. Membuka ponsel (`mekanik_wo_process.htm`), klik tombol **"Mulai Kerja"** (timer berjalan), mendiagnosis mesin, jika butuh part scan suku cadang, unggah foto bukti kerja, dan klik **"Ajukan Selesai"**.  
   * *Analogi*: Petugas teller/teknisi yang melayani dan menyelesaikan transaksi.

4. **PURCHASING (Tim Pengadaan Suku Cadang)**  
   * **Tugas**: Jika mekanik butuh suku cadang yang stoknya habis di gudang (*Non-Stock Part*), sistem otomatis mencatat kebutuhan ini. Tim Purchasing memantau status pesanan (PO) ke pemasok luar agar perbaikan tidak mangkrak.  
   * *Analogi*: Bagian logistik kasir yang mengisi ulang brankas uang tunai ATM.

5. **VIEWER / KPI ANALYST (Manajemen & Analis Kinerja)**  
   * **Tugas ANDA**: Membuka halaman `reporting.htm` dan `viewer.htm`. Memantau papan Kanban, mengevaluasi kecepatan kerja teknisi, menghitung biaya pemeliharaan, serta menyajikan laporan evaluasi bulanan kepada direksi pabrik.  
   * *Analogi*: Tim Quality Assurance (QA) & Business Analyst di kantor pusat bank.

---

## 6. Tiga Pilar Pemeliharaan Mesin (Jenis Perawatan)

Saat memeriksa data Work Order di SAP, Anda akan sering melihat kolom **Order Type**. Ada 3 tipe utama:

```
┌────────────────────────────────────────────────────────────────────────┐
│                           ORDER TYPES DI SAP                           │
├─────────────────────┬──────────────────────────┬───────────────────────┤
│    Z001: BREAKDOWN  │    Z002: PREVENTIVE      │    Z004: RELOCATION   │
│  (Perbaikan Darurat)│  (Perawatan Terjadwal)   │  (Pindah Tata Letak)  │
├─────────────────────┼──────────────────────────┼───────────────────────┤
│ Mesin mati tiba-tiba│ Servis berkala ganti oli │ Memindahkan mesin dari│
│ saat produksi jalan.│ & cek baut sesuai jadwal │ Gedung A ke Gedung B  │
│ Harus segera diurus!│ Agar mesin tidak mogok.  │ untuk efisiensi alur. │
└─────────────────────┴──────────────────────────┴───────────────────────┘
```

* **Z001 (Breakdown Maintenance)**:  
  * *Analogi*: Mobil mogok mendadak di jalan tol karena ban meledak. Butuh mobil derek dan montir darurat.  
  * *Target KPI*: Durasi perbaikan (MTTR) harus secepat mungkin agar pabrik tidak rugi.

* **Z002 (Preventive Maintenance / PM)**:  
  * *Analogi*: Servis berkala mobil tiap 10.000 KM (ganti oli, bersihkan saringan udara, cek rem) agar mobil tidak sampai mogok di jalan.  
  * *Target KPI*: Kepatuhan jadwal (PM Compliance) harus $\ge$ 95%. Checklist inspeksi harus diisi lengkap.

* **Z004 (Machine Relocation / Corrective)**:  
  * *Analogi*: Renovasi atau memindahkan posisi meja teller dan mesin ATM untuk menyambut layout baru kantor cabang.

---

## 7. Alur Bisnis End-to-End: Siklus Hidup Tiket & Work Order

Berikut urutan proses dari detik pertama mesin rusak sampai tiket ditutup rapi:

```mermaid
sequenceDiagram
    autonumber
    actor OP as Operator (Requester)
    actor AD as Admin Maintenance
    actor MK as Mekanik (Teknisi)
    actor PU as Purchasing
    actor QA as KPI Analyst / Viewer

    OP->>AD: Lapor Mesin Rusak (Buat Notif Z1 + Foto)
    AD->>MK: Buat Work Order (WO Z001) & Assign Mekanik
    Note over MK: Ponsel Mekanik menerima Push Notification
    MK->>MK: Klik "Start Task" (Timer Mulai Berjalan)
    
    alt Suku Cadang Tersedia
        MK->>MK: Perbaiki Mesin & Ganti Part
    else Butuh Part Tidak Ada di Gudang
        MK->>AD: Set Status "On Hold" (Minta Part Baru)
        AD->>PU: Terbit PR/PO Pembelian Part
        PU-->>MK: Part Datang dari Supplier
        MK->>MK: Klik "Resume" (Lanjut Kerja)
    end

    MK->>MK: Foto Bukti Kerja & Input Kategori Kerusakan
    MK->>AD: Klik "Ajukan Selesai" (Status: WAIT_TECO)
    AD->>AD: Cek Kualitas & Tutup Order (Status: TECO)
    QA->>QA: Data Masuk ke Dashboard (Hitung MTTR, MTBF, Skor)
```

---

## 8. Status Engine & Alur Transisi SAP

Sebagai KPI Analyst, Anda wajib menghafal arti singkatan status sistem berikut ini:

```
[ OPEN ] ──► [ CRTD ] ──► [ REL ] ──► [ IN PROGRESS ] ──► [ ON HOLD ]
(Notif Z1)   (WO Dibuat) (Dirilis)     (Mekanik Kerja)    (Tunggu Part)
                                              │                 │
                                              │◄──(Part Datang)─┘
                                              ▼
                                       [ WAIT TECO ] ──► [ COMPLETED / TECO ]
                                       (Menunggu Admin)  (Sah Ditutup & Selesai)
```

| Kode SAP | Status di Aplikasi | Arti & Apa yang Terjadi |
| :---: | :--- | :--- |
| **`OPEN`** | Open Request | Notifikasi Z1 baru dibuat oleh operator, belum ada Work Order. |
| **`I0001` (CRTD)** | Created | Work Order sudah dibuat di database SAP, tapi belum dirilis. |
| **`I0002` (REL)** | Released | Work Order sudah resmi ditugaskan ke mekanik. Mekanik sudah bisa mulai. |
| **`I0009` (PCNF)** | In Progress | Mekanik sudah menekan tombol **"Start"**. Timer jam kerja aktif berjalan. |
| **`I0012` / `HOLD`** | On Hold | Pengerjaan dijeda sementara (karena menunggu spare part datang atau listrik padam). |
| **`I0010` (CNF)** | Waiting TECO | Mekanik selesai memperbaiki mesin dan submit. Menunggu verifikasi admin. |
| **`I0045` (TECO)** | Completed | Admin sudah memeriksa dan memvalidasi pekerjaan teknisi. Tiket ditutup. |

---

## 9. Formula & Metrik Utama yang Wajib Dikuasai KPI Analyst

Inilah "jantung" tugas Anda. Setiap bulan, Anda akan menilai apakah kinerja tim pemeliharaan sudah prima atau perlu bimbingan:

### 1. Model Skor: Floor to Target Model
Di perbankan, kepuasan nasabah diukur 1-5 bintang. Di Z_MAINT_APP, skor teknisi diukur **0 s/d 100 Poin** menggunakan batas **Target (Nilai 100%)** dan **Floor (Batas Toleransi Kritis = Nilai 0%)**.

```
                [ HIGHER IS BETTER ]                       [ LOWER IS BETTER ]
           (Contoh: Availability, PM)                 (Contoh: Response Time, MTTR)

Nilai Max  ▲ Target (≥ 97%) ──► Skor 100%        Nilai Min  ▲ Target (≤ 10 Menit) ──► Skor 100%
           │                                                │
           │ (Skor Proporsional 1-99%)                      │ (Skor Proporsional 1-99%)
           │                                                │
Nilai Min  ▼ Floor (92%)    ──► Skor 0%          Nilai Max  ▼ Floor (30 Menit)    ──► Skor 0%
```

---

### 2. Ringkasan 8 Indikator KPI Scorecard (Total 100 Poin)

| No | Indikator Kinerja | Sifat Metrik | Target (100%) | Floor (0%) | Bobot | Mengapa Penting? |
| :-: | :--- | :---: | :---: | :---: | :-: | :--- |
| **1** | **Availability Mesin** | *Higher is Better* | $\ge$ 97.0% | 92.0% | **25 Poin** | Persentase kesiapan mesin berproduksi (Analog: ATM tidak offline). |
| **2** | **PM Compliance** | *Higher is Better* | $\ge$ 95.0% | 80.0% | **20 Poin** | Disiplin servis berkala tuntas tepat waktu (Analog: Rutinitas audit cabang). |
| **3** | **MTTR (Mean Time to Repair)** | *Lower is Better* | $\le$ 45 Mnt | 90 Mnt | **15 Poin** | Kecepatan montir membongkar & membetulkan mesin (Analog: Waktu CS layani komplain). |
| **4** | **Response Time** | *Lower is Better* | $\le$ 10 Mnt | 30 Mnt | **10 Poin** | Waktu tunggu dari tiket dibuat hingga mekanik datang (Analog: Antrean teller). |
| **5** | **MTBF (Mean Time Between Failures)** | *Higher is Better* | $\ge$ 250 Jam | 120 Jam | **10 Poin** | Seberapa awet mesin setelah diservis (Analog: Seberapa lama server bank tidak down). |
| **6** | **Repeat Failure Rate** | *Lower is Better* | $\le$ 3.0% | 15.0% | **10 Poin** | Kerusakan terulang di mesin sama $\le$ 7 hari (Analog: Nasabah komplain kasus sama). |
| **7** | **Disiplin Log Data SAP** | *Higher is Better* | $\ge$ 95.0% | 80.0% | **5 Poin** | Kepatuhan mekanik mengisi jam kerja nyata di sistem (Analog: Kepatuhan buku kas). |
| **8** | **Safety & 5S** | *Higher is Better* | 100.0% | 90.0% | **5 Poin** | Kebersihan alat & kepatuhan K3 keselamatan kerja di pabrik. |

---

### 3. Rumus Praktis yang Sering Digunakan

#### A. Menghitung Response Time:
$$\text{Response Time} = \text{Waktu Mulai Kerja (AFRU-ISDD)} - \text{Waktu Laporan Dibuat (QMEL-ERDAT/ERTIM)}$$
*Jika ada selisih > 30 menit, cari tahu apakah teknisi sedang menangani mesin darurat lain.*

#### B. Menghitung MTTR (Mean Time to Repair):
$$\text{MTTR} = \frac{\text{Total Jam Durasi Perbaikan Nyata}}{\text{Jumlah Kejadian Breakdown (Frekuensi)}}$$
*Contoh: Total durasi pengerjaan 180 menit pada 3 mesin breakdown $\rightarrow$ MTTR = 60 menit.*

#### C. Menghitung Availability Mesin (%):
$$\text{Availability} = \frac{\text{Total Jam Kerja Shift} - \text{Total Jam Mati (Downtime)}}{\text{Total Jam Kerja Shift}} \times 100\%$$
*Contoh: Dalam 1 bulan (1 shift = 200 jam), mesin mogok selama 6 jam $\rightarrow$ Availability = $\frac{200 - 6}{200} \times 100\% = 97.0\%$.*

---

## 10. Panduan Membaca Menu Reporting & Viewer Dashboard

Sebagai KPI Analyst, dua menu inilah ruang kerja utama Anda:

### 1. Halaman `reporting.htm` (Pusat Rekapitulasi Data)
* **Tab Operasional**: Berisi daftar seluruh Work Order, nama requester, mekanik yang menangani, durasi pengerjaan, dan tombol ekspor ke Excel/PDF.
* **Tab Finansial**: Memperlihatkan biaya riil pemeliharaan dari modul SAP CO (`COEP`), memisahkan antara **Biaya Spare Part (Material)** dengan **Biaya Upah Kerja (Internal Labor)** dalam rupiah (IDR).
* **Tab Keandalan Mesin (Reliability)**: Grafik dan tren Downtime, MTTR, serta MTBF per mesin per bulan.
* **Tab Kategori Kerusakan**: Diagram pie/batang yang mengelompokkan kerusakan berdasarkan komponen (*Electrical, Mechanic, Pneumatic, Tool Damage, CNC Error, Human Error*).
* **Tab WC Ranking**: Peringkat keandalan antar regu kerja (*Top 5 Best vs Bottom 5 Worst Work Center*).

### 2. Halaman `viewer.htm` (Executive Command Center & TV Live Monitoring)

Halaman **`viewer.htm`** adalah "ruang kontrol utama" (*Command Center*) yang dirancang untuk layar monitor TV pabrik maupun komputer manajemen/KPI Analyst. Halaman ini memiliki beberapa tab strategis:

---

#### 📌 A. Tab RELIABILITY (Keandalan Mesin & Analitik Work Center)
Tab ini berfungsi mendiagnosis kesehatan seluruh mesin pabrik secara menyeluruh.

* **Analogi Perbankan**:  
  Mirip dengan **Sistem Pemantauan ATM Cabang & Profil Risiko Kredit Nasabah**. Di bank, kita memantau mesin ATM mana yang sering kehabisan uang (*downtime*) dan mengelompokkan nasabah berdasarkan profil kelancaran kredit (Lancar, Dalam Pengawasan, Kurang Lancar, Macet).

* **Komponen & Visualisasi Utama di Tab Reliability**:
  1. **4 Kartu KPI Summary**:
     * **Total Work Centers**: Jumlah seluruh stasiun kerja/unit mesin yang terdaftar di plant.
     * **Avg Availability (%)**: Rata-rata persentase kesiapan mesin beroperasi (dihitung berbasis 16 jam shift operasi harian).
     * **Critical WC**: Jumlah mesin yang berstatus gawat / kritis karena sering mogok atau downtime-nya melampaui batas toleransi.
     * **Total Breakdown (BD)**: Akumulasi seluruh insiden kerusakan darurat yang terjadi pada periode filter aktif.
  2. **Dashboard Machine Health per Section**:
     * Menampilkan kartu kesehatan mesin yang dikelompokkan berdasarkan seksi produksi (*Metal, Wood Working, Paneling, Sawmill/Slicer, Utilitas*).
     * *Interaktif*: KPI Analyst bisa mengklik kartu section tertentu untuk langsung memfilter tabel data di bawahnya.
  3. **Top Performance vs Most Breakdowns**:
     * **Top Performance (Highest Availability)**: Daftar mesin "tersehat" yang paling jarang rusak (*Top 5 Best Machines*).
     * **Most Breakdowns (Worst Availability)**: Daftar mesin "bad actor" yang paling sering mogok dan menyita waktu pengerjaan. Dilengkapi tombol **"View All"** untuk membuka modal daftar lengkap seluruh mesin.
  4. **Machine Behavior Matrix (Matriks Perilaku Mesin - 4 Kuadran)**:
     * Mengelompokkan mesin berdasarkan **Frekuensi Kerusakan (X)** dan **Total Durasi Henti/Downtime (Y)**:
       * 🔴 **Kuadran 1: Chronic (Priority)**: Mesin yang **sering rusak DAN perbaikannya lama**. Ini adalah *bad actor* utama yang menjadi prioritas nomor satu audit KPI Analyst!
       * 🟠 **Kuadran 2: Frequent, Brief**: Mesin yang **sering ngadat tapi cepat selesai** (misal: mata pisau tumpul, sensor berdebu, atau reset switch).
       * 🔵 **Kuadran 3: Rare, Long (Sporadic)**: Mesin yang **jarang rusak, namun sekalinya rusak butuh waktu sangat lama** (misal: motor terbakar, gearbox pecah, atau suku cadang langka harus impor).
       * 🟢 **Kuadran 4: Stable (Good)**: Mesin sehat dengan frekuensi kerusakan minim dan downtime rendah.
  5. **Risk Matrix Scatter Plot (Frequency vs Total Downtime)**:
     * Grafik sebaran titik (*scatter plot*) interaktif yang memetakan posisi setiap mesin ke dalam 4 zona risiko: **Critical (Merah)**, **Warning (Kuning)**, **Normal (Biru)**, dan **Good (Hijau)**.
     * Dilengkapi tombol **"PNG"** untuk mengunduh grafik ke dalam format gambar saat Anda membuat materi presentasi manajemen bulanan.
  6. **Breakdown Downtime Categories**:
     * Grafik batang distribusi jam mati mesin berdasarkan kategori teknis (*Electrical, Mechanic, Pneumatic, Tool Damage, CNC Error, Human Error, dll.*).
     * *Fitur Drill-Down*: Klik salah satu batang kategori untuk membuka modal rincian sub-komponen mana yang menjadi biang kerusakan.
  7. **Overall Work Center Performance Recap (Tabel Rekapitulasi Komprehensif)**:
     * Tabel induk yang memuat 10 kolom metrik: *Asset Code, Machine Description, Active Breakdown, Completed Breakdown, Total Breakdown, Downtime, Availability (%), MTTR, MTBF, dan Health Status Badge*.
     * Dilengkapi fitur pencarian cepat (*instant search*) dan klik baris untuk melihat riwayat Work Order dari mesin terkait.

---

#### 📌 B. Tab PERFORMANCE (Produktivitas & Leaderboard Teknisi)
Tab ini berfungsi mengukur kapasitas, beban kerja, dan kecepatan kerja personal masing-masing teknisi.

* **Analogi Perbankan**:  
  Mirip dengan **Papan Peringkat CS / Teller of the Month**. Di bank, supervisor mengukur berapa nasabah yang dilayani per hari, total jam transaksi, dan rata-rata waktu layanan per nasabah (*Average Handling Time / AHT*).

* **Komponen & Visualisasi Utama di Tab Performance**:
  1. **Performance Summary Stats & Leaderboard Table**:
     * Menampilkan total teknisi aktif dan tabel peringkat prestasi kerja.
     * **Peringkat Medali**: Juara 1 (🥇 Emas), Juara 2 (🥈 Perak), Juara 3 (🥉 Perunggu).
     * **Completed WO**: Jumlah tiket perbaikan yang berhasil dituntaskan teknisi.
     * **Total Hours**: Total akumulasi jam kerja riil teknisi yang ditarik dari konfirmasi jam SAP (`AFRU`).
     * **Avg Duration**: Rata-rata waktu yang dihabiskan teknisi untuk menyelesaikan 1 Work Order.
  2. **Grafik Analitik Kinerja**:
     * **WO per Technician (Bar Chart)**: Menunjukkan distribusi volume beban kerja. KPI Analyst bisa melihat apakah terjadi ketimpangan penugasan (misal ada teknisi yang menangani 40 tiket sementara rekan se-regunya hanya 10 tiket).
     * **Avg Duration per Technician (Bar Chart)**: Membandingkan kecepatan penanganan antar teknisi untuk jenis pekerjaan yang setara.
     * **Request Trend (Line Chart)**: Grafik tren garis yang memperlihatkan naik-turunnya volume keluhan mesin harian/mingguan dari pihak produksi.
  3. **Cara Analisis bagi KPI Analyst**:
     * **Beban vs Kecepatan**: Jika Teknisi A memiliki tiket paling banyak tetapi *Avg Duration*-nya tetap stabil, ia memiliki efisiensi tinggi. Namun jika *Avg Duration*-nya melonjak, waspadai risiko kelelahan kerja (*burnout*).
     * **Korelasi dengan KKM KMI 1**: Di Plant KMI 1, data rekapitulasi ini disandingkan dengan **KPI Scorecard (Floor-to-Target 8 Indikator)** untuk menentukan nilai rapor akhir teknisi.

---

#### 📌 C. Tab CNC_SUITE (Wood Furniture CNC - Maintenance Suite)
Tab ini adalah modul analitik khusus untuk armada mesin **CNC (Computer Numerical Control)**.

* **Mengapa Mesin CNC Memiliki Tab Khusus Sendiri?**  
  Di industri manufaktur mebel kayu modern, mesin CNC adalah **"Aset Jantung Mahkota"** pabrik. Mesin ini berharga miliaran rupiah, bekerja dengan presisi komputer tingkat tinggi, dan seluruh lini produksi (pemotongan, ukiran, pengeboran kayu) sangat bergantung padanya. Jika mesin CNC mogok 1 jam saja, kerugiannya jauh lebih masif dibanding mesin manual biasa.
  * *Analogi Perbankan*: Mesin CNC di pabrik ibarat **Server Inti Data Center (Core Banking Server)** atau **Mesin Setor Tarik Tunai Utama (CRM)** di kantor cabang utama. Kendalanya butuh penanganan khusus dengan ruang kontrol terdedikasi (*Dedicated Mission Control Room*).

* **6 Sub-Fitur Canggih di CNC Suite**:
  1. **Live Board**:
     * Papan pemantauan visual status mesin CNC secara *real-time*: *In Operation (Hijau), Breakdown (Merah), PM Terencana (Biru), Hold Part (Kuning), Menunggu TECO (Ungu)*.
     * Dilengkapi kartu metrik status di bagian atas yang langsung memperlihatkan rasio armada CNC yang sedang aktif beroperasi.
  2. **Downtime per WC**:
     * Analisis terperinci durasi henti produksi khusus untuk setiap stasiun kerja CNC, membantu mengidentifikasi mesin CNC mana yang sering menjadi *bottleneck* produksi.
  3. **Performance & Ranking**:
     * Peringkat performa khusus armada CNC berdasarkan Availability, utilisasi jam operasional, dan tingkat gangguan.
  4. **Technician & KPI**:
     * Evaluasi kinerja teknisi spesialis CNC (mekanik yang memiliki sertifikasi atau keahlian pemrograman PLC, kelistrikan servo, dan kalibrasi spindle).
  5. **Call Log (Catatan Panggilan Darurat / Andon)**:
     * Riwayat log panggilan darurat dari operator mesin CNC ketika terjadi kendala teknis saat mesin sedang memotong material kayu, lengkap dengan catatan waktu respons mekanik.
  6. **CNC Catalog (Standarisasi Komponen CNC)**:
     * Ensiklopedia / katalog komponen standar mesin CNC yang terbagi menjadi komponen mekanikal, elektrikal, dan pneumatik (*Spindle Motor, Ball Screw, ATC Tool Gripper, Vacuum Table, Servo Drive Inverter, Linear Guide, Limit Switch*).
     * *Manfaat untuk KPI Analyst*: Memastikan bahwa mekanik tidak sembarangan menulis alasan "mesin rusak", melainkan memilih komponen yang tepat dari katalog standar. Dengan demikian, analisis *Root Cause Analysis (RCA)* Anda menjadi sangat akurat!

---

## 11. Jebakan Data (Data Traps) & Panduan Investigasi

Saat menganalisis data, jangan langsung menarik kesimpulan sebelum memeriksa kemungkinan kendala teknis berikut:

### 1. Jebakan "Teknisi Lupa Klik Tombol Selesai"
* **Gejala Data**: Ada Work Order yang tercatat durasi perbaikannya mencapai 36 jam untuk perbaikan baut kendur.
* **Kenyataan di Lapangan**: Mekanik sudah selesai bekerja di jam ke-1, namun lupa membuka HP untuk klik **"Ajukan Selesai"** hingga keesokan harinya.
* **Tindakan Anda**: Periksa waktu aktual konfirmasi kerja di tabel konfirmasi jam (`AFRU`), lakukan konfirmasi ke supervisor untuk rekonsiliasi data.

### 2. Jebakan "On Hold Spare Part Bukan Salah Mekanik"
* **Gejala Data**: Waktu penyelesaian tiket tampak sangat lama (3 hari).
* **Kenyataan di Lapangan**: Mekanik langsung datang dalam 5 menit, namun suku cadang harus dipesan ke luar kota oleh tim Purchasing.
* **Tindakan Anda**: Pisahkan antara **Durasi Kerja Nyata (Actual Work Time)** dengan **Durasi Tunggu Pengadaan (Pending Part Time)**. Jangan mengurangi skor teknisi atas kendala keterlambatan pihak ketiga.

### 3. Jebakan "Mesin Tua vs Mesin Baru"
* **Gejala Data**: Teknisi di area Sawmill memiliki nilai MTBF lebih rendah dibanding teknisi area Metal.
* **Kenyataan di Lapangan**: Mesin sawmill sudah beroperasi 20 tahun dan menangani kayu gelondongan basah berlumpur, sedangkan mesin metal berada di ruangan ber-AC.
* **Tindakan Anda**: Saat menyajikan presentasi ke manajemen, sertakan faktor usia mesin dan kondisi lingkungan kerja sebagai konteks komparasi yang berkeadilan.

---

### 💡 Rangkuman Sikap Kerja KPI Analyst
1. **Objektif Berbasis Data**: Selalu verifikasi angka di dashboard dengan riwayat transaksi SAP.
2. **Komunikatif**: Jangan ragu turun ke lantai pabrik (Gemba Walk) untuk mengobrol santai dengan mekanik dan operator jika menemukan anomali data.
3. **Solutif**: Laporan KPI bukan untuk mencari-cari kesalahan teknisi, melainkan untuk menemukan solusi agar mesin semakin awet dan seluruh tim bekerja lebih produktif!

*Selamat bertugas, sukses selalu untuk peran barunya!* 🚀

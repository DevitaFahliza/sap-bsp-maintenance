# PANDUAN DAN FORMULASI KPI TEKNISI PEMELIHARAAN (MAINTENANCE SCORECARD)
**Aplikasi Pemeliharaan Mandiri (SAP PM - Z_MAINT_APP)**  
*Dokumen Standar Evaluasi Kinerja & Perhitungan Skor Karyawan Pemeliharaan Mesin*

---

## 1. Ringkasan Eksekutif & Filosofi Penilaian

Sistem evaluasi kinerja teknisi pada aplikasi ini menggunakan metode **Proportional Scoring Framework (Floor-to-Target Model)**. 

Metode ini dirancang untuk:
1. **Adil dan Objektif:** Menghargai setiap persentase peningkatan kinerja teknisi tanpa sistem biner kaku (bukan sekadar lulus/gagal).
2. **Berorientasi Mesin & Operasional:** Menggabungkan kinerja keandalan mesin (*Availability, MTTR, MTBF*) dengan kedisiplinan kerja teknisi (*PM Compliance, Disiplin Log Data, Safety 5S*).
3. **Standar Industri Maintenance:** Mengakui batas toleransi kegagalan terendah (**Floor**) dan sasaran kinerja optimal (**Target**).

---

## 2. Cakupan Implementasi & Pemetaan PIC Mesin Resmi (Fokus KMI 1)

Sistem KPI Scorecard berbasis penugasan mesin saat ini **difokuskan penuh untuk Plant KMI 1**. 

### Alasan Fokus KMI 1:
* **KMI 1** telah memiliki struktur pemetaan (*machine-to-technician assignment*) yang jelas dan resmi per section mesin.
* **KMI 2 dan KMI 3** saat ini **belum memiliki pemetaan mesin ke PIC teknisi tertentu**, di mana penanganan gangguan masih bersifat umum/fleksibel per plant. Oleh karena itu, performa teknisi KMI 2 dan KMI 3 dievaluasi melalui rekapitulasi penyelesaian Work Order pada **Tab Performance**, bukan melalui scorecard mesin binaan.

### Tabel Pemetaan Resmi 9 Teknisi KMI 1 ke 5 Section:

| No | Section / Area Kerja Mesin | Teknisi PIC Resmi | Jumlah PIC | Tanggung Jawab Operasional |
|:--:|:---|:---|:---:|:---|
| **1** | **Metal / Machining** | **Anas & Irfan** | 2 Orang | Seluruh mesin pemotongan, milling, bubut, dan perkakas metal KMI 1. |
| **2** | **Wood Working (WW)** | **Suli & Fuad** | 2 Orang | Mesin-mesin pengolahan kayu, moulding, tenoner, sanding kayu solid. |
| **3** | **Paneling** | **Rudy & Sadio** | 2 Orang | Lini mesin panel, edging, boring, dan pemrosesan lembaran panel. |
| **4** | **Sawmill, Slicer & Utilities** | **Roji & Buky** | 2 Orang | Mesin gergaji gelondongan (sawmill), pemotong veneer (slicer), serta utilitas pabrik. |
| **5** | **Factory Office & Utilities** | **Rudi Antoni** | 1 Orang | Fasilitas pendukung kantor pabrik, kompresor, genset, dan jaringan utilitas umum. |

---

## 3. Matriks Bobot & Indikator KPI (Skala 100 Poin)

Total skor akhir bernilai maksimal **100 Poin**, yang terdiri dari 7 indikator performa riil:

| No | Indikator Kinerja | Tipe Sifat | Bobot | Target (Skor 100%) | Floor (Batas Kritis / 0%) | Satuan | Sumber Data SAP |
|:--:|:---|:---:|:---:|:---:|:---:|:---:|:---|
| **1** | **Availability Mesin** | *Higher is Better* | **20%** (20 Poin) | >= 95.0% | 70.0% | % | Jam Henti Breakdown / Shift |
| **2** | **PM Compliance** | *Higher is Better* | **20%** (20 Poin) | >= 90.0% | 0.0% (Linear) | % | WO Z002 TECO vs Rilis |
| **3** | **Ketuntasan WO (Resolution Rate)** | *Higher is Better* | **15%** (15 Poin) | >= 95.0% | 70.0% | % | WO Selesai TECO / Total WO Ditugaskan |
| **4** | **MTTR (Mean Time to Repair)** | *Lower is Better* | **15%** (15 Poin) | <= 60 Menit | 360 Menit (6 Jam) | Menit | Durasi Aktual Perbaikan AFRU (Cap 6 Jam) |
| **5** | **Response Time (Breakdown Z001)** | *Lower is Better* | **10%** (10 Poin) | <= 15 Menit | 120 Menit (2 Jam) | Menit | Tiket Z001 Dibuat --> Mulai Kerja |
| **6** | **Repeat Failure Rate** | *Lower is Better* | **10%** (10 Poin) | <= 3.0% | 20.0% | % | Gangguan Berulang Mesin Sama <= 7 Hari |
| **7** | **Disiplin Log Data SAP** | *Higher is Better* | **10%** (10 Poin) | >= 95.0% | 50.0% | % | Input Konfirmasi Jam Kerja AFRU |
| | **TOTAL AKUMULASI** | | **100%** | | | | **Maksimal 100 Poin** |

---

## 4. Definisi Konsep Inti: Kenapa Ada "Target" dan "Floor"?

Banyak yang bertanya:  
> *"Pada Response Time, kenapa **Target = 10 Menit** tapi **Floor = 30 Menit**? Bukankah angka 30 lebih besar dari 10, kenapa disebut Floor (Lantai)?"*

Jawabannya terletak pada **sistem penilaian skor rapor kinerja (0% s/d 100%)**:

---

### A. Memahami Dua Karakter Indikator Kinerja

Dalam dunia manajemen performa (*performance appraisal*), indikator terbagi menjadi 2 sifat yang berlawanan:

| Sifat Indikator | Contoh Metrik | Arti Nilai Bagus | Arti "Target" (Skor 100%) | Arti "Floor" (Skor 0%) |
|:---|:---|:---:|:---:|:---:|
| **1. Higher is Better** *(Makin Besar Makin Bagus)* | Availability Mesin, PM Compliance, 5S | Angka makin **tinggi** | Angka **tertinggi** yang dibidik (misal PM: 95%) | Angka **terendah** sebelum dianggap gagal (misal PM: 80%) |
| **2. Lower is Better** *(Makin Cepat / Rendah Makin Bagus)* | Response Time, MTTR, Repeat Failure | Angka makin **kecil** | Waktu **tercepat** yang diharapkan (misal Respon: 10 Menit) | Batas waktu **terlama** yang masih ditoleransi (misal Respon: 30 Menit) |

---

### B. Bedah Kasus Response Time (Target 10 Menit vs Floor 30 Menit)

Kata **"Floor"** artinya adalah **Lantai Dasar Nilai Rapor = 0%**:

* **TARGET (Standar Emas = Skor 100%):**  
  Jika teknisi merespon dalam waktu **<= 10 Menit**, responnya sangat sigap dan berhak mendapat skor sempurna **100% (10 Poin penuh)**.
* **FLOOR (Batas Toleransi Kritis = Skor 0%):**  
  Jika teknisi baru datang setelah **>= 30 Menit**, responnya dianggap sangat lambat / lelet dan nilainya **menyentuh lantai alias 0% (0 Poin)**. Jika lebih lambat dari 30 menit (misal 45 menit), nilainya tetap mentok di 0%.

#### Tabel Simulasi Nilai Waktu Tanggap (Response Time):

| Waktu Aktual Teknisi Merespon | Evaluasi Kecepatan | Rasio Pencapaian | Poin yang Diperoleh (Bobot 10 Poin) |
|:---:|:---|:---:|:---:|
| **<= 10 Menit** | Sangat Cepat (Sesuai Target) | **100%** | **10.0 Poin (Maksimal)** |
| **15 Menit** | Cepat | **75%** | **7.5 Poin** |
| **20 Menit** | Sedang (Tengah-tengah) | **50%** | **5.0 Poin** |
| **25 Menit** | Lambat | **25%** | **2.5 Poin** |
| **>= 30 Menit** | Terlalu Lambat (Menyentuh Floor) | **0%** | **0.0 Poin** |

Rumus Perhitungan: Skor = ((30 - Waktu Nyata) / (30 - 10)) x 100%
*(Misal datang di menit ke-20: \frac{30 - 20}{20} \times 100\% = \frac{10}{20} \times 100\% = 50\%)*

---

### C. Siapa yang Menentukan Nilai Target & Floor Tersebut?

Angka-angka target dan floor yang tertulis di sistem saat ini **bukan angka acak**, melainkan mengacu pada **Standar Praktik Terbaik Industri Manufaktur & Total Productive Maintenance (TPM)**:

1. **Rujukan Awal (Baseline Sistem):**  
   * **Target Respon 10 Menit:** Standar respon lini darurat pabrik modern untuk mencegah bottleneck dan kerugian akumulasi jam kerja operator produksi.
   * **Floor Respon 30 Menit:** Batas kritis sebelum berhentinya mesin mengakibatkan kegagalan output pada shift berjalan.
   * **Availability Target 97% & Floor 92%:** Standar keandalan OEE (*Overall Equipment Effectiveness*) kelas menengah-tinggi manufaktur perkayuan dan fabrikasi mesin.

2. **Otoritas Penetap & Penyesuaian di Lapangan:**  
   Nilai-nilai ini sepenuhnya merupakan kewenangan dari:
   * **Maintenance Manager / Kabag Pemeliharaan:** Menetapkan target teknis realistis berdasarkan ketersediaan alat, suku cadang, dan rasio jumlah teknisi terhadap luas area pabrik.
   * **Plant Manager / Manajemen Pabrik:** Menyelaraskan target KPI teknisi dengan target komitmen pengiriman barang (*Service Level Agreement* / SLA) kepada konsumen.
   * **Supervisor / Kepala Seksi:** Memberikan masukan kondisi mesin riil (misal mesin yang sudah tua/kritis memiliki toleransi berbeda).

> [!NOTE]
> **Fleksibilitas Sistem:**  
> Angka Target dan Floor pada aplikasi ini **dapat disesuaikan (dikalibrasi) kapan saja** sesuai kesepakatan manajemen internal pabrik. Jika manajemen memutuskan target respon adalah 15 menit dan batas toleransi (floor) adalah 45 menit, parameter di sistem dapat langsung diubah sesuai aturan baru.

---

### D. Dari Mana Parameter Waktu Cepat/Lambat Ini Didapatkan?

Data kecepatan dan durasi ini ditarik secara objektif dari transaksi SAP Plant Maintenance:
1. **Response Time (Waktu Tanggap):**  
   Dihitung dari selisih antara **Waktu Pembuatan Work Order** (Tabel SAP `AUFK-ERDAT` & `AUFK-ERFZEIT`) dengan **Waktu Teknisi Memulai Pekerjaan** (Tabel SAP `AFRU-ISDD` & `AFRU-ISDZ`).
2. **MTTR (Durasi Perbaikan Mesin):**  
   Dihitung dari rata-rata jam kerja riil konfirmasi pengerjaan teknisi (Tabel SAP `AFRU` kolom `ISMNW`) dibagi jumlah Work Order selesai.
3. **PM Compliance (Kepatuhan Jadwal Perawatan):**  
   Dihitung dari rasio Work Order tipe Preventive Maintenance (`Z002`) yang berstatus selesai (`TECO` / `IDAT2`) dibanding seluruh jadwal PM yang ditugaskan pada periode tersebut.

---

## 5. Formula & Rumus Perhitungan Matematis

Setiap indikator memiliki rumus konversi nilai aktual menjadi **Rasio Pencapaian (0.0 s/d 1.0)**:

### 1. Kategori "Higher is Better" (Makin Tinggi Makin Bagus)
Berlaku untuk: *Availability, PM Compliance, MTBF, Disiplin Log Data, Safety 5S*.

Rasio = (Nilai Aktual - Floor) / (Target - Floor)

*Aturan Batas (Bounding):*
* Jika Nilai Aktual >= Target --> Rasio = 1.0 (Maksimal 100%)
* Jika Nilai Aktual <= Floor --> Rasio = 0.0 (Nol Poin)

---

### 2. Kategori "Lower is Better" (Makin Rendah / Cepat Makin Bagus)
Berlaku untuk: *MTTR (Durasi Perbaikan), Response Time (Kecepatan Tanggap), Repeat Failure (Angka Kerusakan Berulang)*.

Rasio = (Floor - Nilai Aktual) / (Floor - Target)

*Aturan Batas (Bounding):*
* Jika Nilai Aktual <= Target --> Rasio = 1.0 (Maksimal 100%)
* Jika Nilai Aktual >= Floor --> Rasio = 0.0 (Nol Poin)

---

### 3. Perhitungan Poin per Indikator & Skor Akhir

Poin Indikator = Rasio Pencapaian x Bobot Indikator

Total Skor Akhir = Penjumlahan Poin Semua Indikator (Maksimal 100 Poin)

---

## 6. Simulasi Perhitungan Riil (Studi Kasus Lengkap)

Berikut adalah contoh perhitungan riil untuk teknisi dengan data aktual di lapangan:

### Data Aktual Teknisi:
* **Availability Mesin:** **96.5%** (Target 97%, Floor 92%)
* **PM Compliance:** **98.0%** (Target 95%, Floor 80%)
* **MTTR:** **42 Menit** (Target 45m, Floor 90m)
* **Response Time:** **11 Menit** (Target 10m, Floor 30m)
* **MTBF:** **240 Jam** (Target 250j, Floor 120j)
* **Repeat Failure:** **2.5%** (Target 3%, Floor 15%)
* **Disiplin Log Data:** **97.0%** (Target 95%, Floor 80%)

---

### Langkah Perhitungan Rinci per Indikator:

#### 1. Availability Mesin (Bobot 25 Poin)
* Sifat: *Higher is Better*
* Rasio = (96.5 - 92.0) / (97.0 - 92.0) = 4.5 / 5.0 = 0.90 (90%)
* **Poin = 0.90 \times 25 = \mathbf{22.5\text{ Poin}}**

#### 2. PM Compliance (Bobot 20 Poin)
* Sifat: *Higher is Better*
* Nilai aktual 98% sudah melampaui Target 95% --> Rasio = 1.0 (100%)
* **Poin = 1.0 \times 20 = \mathbf{20.0\text{ Poin}}**

#### 3. MTTR (Bobot 15 Poin)
* Sifat: *Lower is Better*
* Nilai aktual 42 menit lebih cepat dari Target 45 menit --> Rasio = 1.0 (100%)
* **Poin = 1.0 \times 15 = \mathbf{15.0\text{ Poin}}**

#### 4. Response Time (Bobot 10 Poin)
* Sifat: *Lower is Better*
* Rasio = (30 - 11) / (30 - 10) = 19 / 20 = 0.95 (95%)
* **Poin = 0.95 \times 10 = \mathbf{9.5\text{ Poin}}**

#### 5. MTBF (Bobot 10 Poin)
* Sifat: *Higher is Better*
* Rasio = (240 - 120) / (250 - 120) = 120 / 130 = 0.923 (92.3%)
* **Poin = 0.923 \times 10 = \mathbf{9.23\text{ Poin}}**

#### 6. Repeat Failure Rate (Bobot 10 Poin)
* Sifat: *Lower is Better*
* Nilai aktual 2.5% lebih rendah dari Target 3% --> Rasio = 1.0 (100%)
* **Poin = 1.0 \times 10 = \mathbf{10.0\text{ Poin}}**

#### 7. Disiplin Log Data (Bobot 10 Poin)
* Sifat: *Higher is Better*
* Nilai aktual 97% melampaui Target 95% --> Rasio = 1.0 (100%)
* **Poin = 1.0 \times 10 = \mathbf{10.0\text{ Poin}}**

---

### Rekapitulasi Akumulasi Skor:
Total Skor = 22.5 + 20.0 + 15.0 + 9.5 + 9.23 + 10.0 + 10.0 = 96.23 (dibulatkan menjadi 96 Poin)

---

## 7. Standar Klasifikasi & Kategori Prestasi

Berdasarkan total skor akhir yang diperoleh, performa teknisi dikelompokkan ke dalam 3 predikat:

| Rentang Skor | Warna Label | Kategori / Predikat | Keterangan & Tindak Lanjut |
|:---:|:---:|:---|:---|
| **90.0 – 100.0** | **HIJAU** (*Green*) | **Sangat Baik / Unggul** | Kinerja di atas ekspektasi. Mesin sangat andal dan PM tuntas tepat waktu. Berhak mendapat apresiasi bulanan. |
| **75.0 – 89.9** | **KUNING** (*Amber*) | **Baik / Cukup** | Kinerja memenuhi standar dasar operasional, namun terdapat ruang perbaikan (misal MTTR agak lama atau PM tertunda). |
| **< 75.0** | **MERAH** (*Red*) | **Perlu Pembinaan / Kritis** | Kinerja di bawah standar minimal. Diperlukan evaluasi kendala mesin kronis, bimbingan teknis, atau penyesuaian beban kerja. |

---

## 8. Integrasi Data SAP Maintenance (Backend Architecture)

1. **Penugasan Mesin:**
   Teknisi dikaitkan dengan Work Center dan Functional Location mesin CNC di masing-masing Plant (KMI 1: 1000, KMI 2: 2000, KMI 3: 3000).
2. **Penarikan Riwayat Pemeliharaan:**
   * Tabel `VIAUFKS` --> Menyaring nomor Work Order jenis `Z001` (Breakdown), `Z002` (Preventive), `Z004` (Corrective).
   * Tabel `AFVC` --> Menyaring operasi teknisi berdasarkan NIK (`PERNR`).
   * Tabel `AFRU` --> Menghitung aktual durasi perbaikan (`ISMNW`) dalam satuan menit/jam.
   * Tabel `JEST` --> Memvalidasi status Work Order (misal status `I0045` = TECO / Selesai Teknis).
3. **Filter Keamanan Plant:**
   Memastikan data operasional KMI 1, KMI 2, dan KMI 3 terisolasi secara akurat sesuai hak akses dan penugasan riil di lapangan.

---

## 9. Petunjuk Ekspor ke Dokumen PDF

Untuk mencetak atau mengubah dokumen markdown ini menjadi file PDF resmi:
1. **Melalui Visual Studio Code:**
   * Buka file `PANDUAN_RUMUS_KPI_TEKNISI.md`.
   * Tekan `Ctrl + Shift + P` --> Pilih **Markdown PDF: Export (pdf)**.
2. **Melalui Google Chrome / Microsoft Edge:**
   * Buka preview markdown di browser --> Tekan `Ctrl + P` (Print).
   * Pilih Destination: **Save as PDF**.
   * Atur Margin: **Default** atau **Minimum**, dan centang **Background graphics**.

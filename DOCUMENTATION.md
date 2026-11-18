# Dokumentasi Komprehensif Seluk-Beluk Proyek: Z_MAINT_APP (SAP BSP Plant Maintenance Application)

---

## 1. Ikhtisar Proyek (Project Overview)

**Z_MAINT_APP** adalah aplikasi enterprise berbasis web yang dibangun di atas teknologi **SAP Business Server Pages (BSP)**. Aplikasi ini dirancang khusus untuk memodernisasi, mendigitalisasi, dan mengotomasi seluruh siklus manajemen perawatan mesin pabrik (**SAP Plant Maintenance / PM**), mencakup:
* **Corrective / Breakdown Maintenance (Order Type: Z001)**
* **Preventive Maintenance & Inspection Procedures (Order Type: Z002)**
* **Machine Relocation Maintenance (Order Type: Z004)**

Aplikasi ini menjadi jembatan modern antara sistem core SAP ERP backend dengan pengguna operasional di lapangan (Mekanik, Requester, Admin Pabrik, Purchasing, dan Manajemen Eksekutif) dengan antarmuka yang sangat responsif, cepat, dan mobile-friendly.

---

## 2. Arsitektur & Teknologi (Tech Stack)

```
+-----------------------------------------------------------------------------+
|                                 FRONTEND                                    |
|  - HTML5 / Responsive Layout (Desktop & Mobile Tablet)                      |
|  - Styling: Tailwind CSS (Local Bundle)                                     |
|  - Typography & Icons: Plus Jakarta Sans + FontAwesome 6                    |
|  - Components: DataTables, SweetAlert2, Select2, Chart.js                  |
|  - PWA / Notifications: Service Worker (sw.js) + Web Push API               |
|  - AI Vision: Google Gemini Vision Integration (Spare Part Auto-Recognition)|
+-----------------------------------------------------------------------------+
                                      |
                     [HTTP/HTTPS AJAX & Cookie Auth]
                                      |
+-----------------------------------------------------------------------------+
|                             SAP BSP ENGINE                                  |
|  - Server-side ABAP Objects Controller                                     |
|  - Event Handlers: OnInitialization (.abap), OnInputProcessing (.abap)     |
|  - View Templates: layout.htm (Embedded BSP & ABAP Expressions)            |
|  - Session / Cookie Auth: cl_bsp_server_side_cookie (AUTH_COOKIE)           |
+-----------------------------------------------------------------------------+
                                      |
+-----------------------------------------------------------------------------+
|                         SAP BACKEND & DATABASE                              |
|  - Custom Tables: ZUSER_MAINT, ZPM_WO_MAP, ZPM_WO_REC, ZPM_PROC_HDR,        |
|                   ZPM_PROC_DTL, ZPM_PROC_ANS, ZMAINT_WO_BREAKD, ZWO_PHOTO  |
|  - SAP PM Standard: AUFK, VIAUFKS, VIQMEL, AFKO, AFVC, AFRU, RESB, JEST      |
|  - SAP MM/Purchasing: EBAN, EBKN, EKKO, CDHDR                               |
|  - SAP CO/Costing: COEP, Currencies Exchange Rates                          |
|  - SAP HR/Work Centers: CRHD, HRP1000, HRP1001, PA0001, PA0002              |
|  - BAPIs & RFCs: BAPI_ALM_ORDER_MAINTAIN, BAPI_ALM_CONF_CREATE,              |
|                  ZFM_CREATE_ORDER_IW34_KELVIN, ZFM_SEND_PUSH_NOTIF          |
+-----------------------------------------------------------------------------+
```

---

## 3. Matriks Hak Akses & Peran Pengguna (Role-Based Access Control)

Sistem membedakan alur kerja berdasarkan kolom `USER_ROLE` pada tabel `ZUSER_MAINT`:

| Role | Landing Page | Deskripsi & Tanggung Jawab Utama |
| :--- | :--- | :--- |
| **ADMINISTRATOR** | `admin.htm` | Pengendali penuh sistem pabrik: Konversi Request ke Work Order, assign teknisi/Work Center, setting master prosedur PM, konfigurasi jadwal recurrence otomatis, manajemen Work Center regu mekanik, dan user management. |
| **MEKANIK (Technician)** | `mekanik.htm` | Eksekutor lapangan: Menerima task WO, Start/Pause/Hold/Resume timer pengerjaan, scan suku cadang menggunakan AI Camera, input checklist inspeksi dinamis, upload foto dokumentasi, dan mengajukan WO selesai. |
| **REQUESTER** | `requester.htm` | Operator/User produksi: Membuat tiket laporan kerusakan mesin (Notifikasi Z1), melacak status penanganan real-time, dan memonitor riwayat WO terkait. |
| **PURCHASING** | `purchasing_dashboard.htm` | Tim pengadaan: Memonitor seluruh spare part berstatus non-stock (`RESB-POSTP = 'N'`) yang di-request mekanik saat WO On-Hold, tracking Purchase Requisition (PR) ke Purchase Order (PO). |
| **VIEWER / MANAGER** | `viewer.htm` | Manajemen eksekutif: Live monitoring papan Kanban multi-area, performa keandalan (MTTR, MTBF, Availability), kontrol biaya perawatan (COEP actual cost), dan KPI leaderboard teknisi. |

### Multi-Plant Organization Switcher
Sistem mendukung isolasi data antar pabrik dengan cookie `ACTIVE_PLANT`:
* **1000** : KMI 1 - Sidoarjo
* **2000** : KMI 2 - Sidoarjo
* **3000** : KMI 3 - Semarang

---

## 4. Struktur Database & Skema Tabel

### A. Tabel Custom (Z-Tables)

1. **`ZUSER_MAINT`** (Master Data Pengguna)
   * `NIK` (Key) : Nomor Induk Karyawan / ID login.
   * `PASSWORD` : Kredensial login.
   * `NAMA_KARYAWAN` : Nama lengkap pengguna.
   * `USER_ROLE` : ADMINISTRATOR, MEKANIK, REQUESTER, PURCHASING, VIEWER.
   * `AUTH_PLANT` : Daftar plant yang diizinkan (misal: `1000,2000,3000`).

2. **`ZPM_WO_MAP`** (Mapping Work Order ke Prosedur Preventive)
   * `MANDT`, `AUFNR` (Key) : Nomor Work Order SAP.
   * `PROC_ID` : ID Header Prosedur Preventive Maintenance.

3. **`ZPM_WO_REC`** (Konfigurasi Otomasi Recurrence / Pengulangan WO)
   * `AUFNR` (Key) : Nomor Work Order.
   * `REC_TYPE` : DAILY, WEEKLY, MONTHLY BY DATE, MONTHLY BY WEEKDAY, YEARLY.
   * `REC_CONFIG` : JSON aturan siklus (interval, hari, tanggal, dsb).
   * `PARENT_AUFNR` : Nomor WO induk jika dibuat oleh background job otomatisasi.

4. **`ZPM_PROC_HDR`** (Header Prosedur Preventive)
   * `PROC_ID` (Key) : Kode unik prosedur (contoh: `PM-001`).
   * `PROC_NAME` : Nama/judul prosedur perawatan.
   * `ASSET_ID` : ID Equipment (`EQUI-EQUNR`).
   * `PLANT` : Plant pemilik prosedur.
   * `FREQUENCY` : Frekuensi perawatan (Daily/Weekly/Monthly).
   * `STATUS` : ACTIVE / INACTIVE.

5. **`ZPM_PROC_DTL`** (Checklist / Soal Pemeriksaan Dinamis)
   * `PROC_ID`, `TASK_ID` (Key) : Relasi item tugas dalam prosedur.
   * `SEC` : Nama Section / Bagian mesin (contoh: *Kelistrikan*, *Mekanikal*).
   * `TITLE` : Petunjuk / instruksi yang harus diperiksa mekanik.
   * `TYPE` : Tipe input (`inspection_check`, `yes_no_na`, `multiple_choice`, `checklist`, `date`, `amount`, `meter_reading`, `picture`, `signature`, `text`).
   * `REQ` : Wajib diisi (`X` / space).
   * `OPT` : Opsi pilihan (dipisahkan tanda koma).

6. **`ZPM_PROC_ANS`** (Hasil Pengisian Jawaban Checklist oleh Mekanik)
   * `AUFNR`, `PROC_ID`, `ITEM_NO` (Key) : Relasi pengerjaan.
   * `ANSWER` : Nilai/jawaban teknisi.
   * `NOTE` : Catatan tambahan teknisi per item.
   * `IS_FOLLOWUP` : Flag jika ada temuan abnormal yang butuh tindak lanjut.
   * `PHOTO_B64` : Bukti foto temuan berbasis Base64.
   * `UPLOADER`, `TIMESTAMP` : Jejak audit siapa dan kapan diinput.

7. **`ZMAINT_WO_BREAKD`** (Klasifikasi & Root Cause Kerusakan)
   * `AUFNR` (Key) : Nomor Work Order.
   * `PLANNER_GRP` : Planner group kerusakan (11 kategori: *Airmatic, Electrical, Mechanic, Electronic, Electrometer, Pneumatic, Tool Damage, Sensor, Power Interruption, CNC Error, Human Error*).
   * `SUB_KAT` : Sub-kategori / komponen spesifik (berdasarkan katalog terstandarisasi CNC: *Spindle, Ball Screw, ATC Gripper, Vacuum Table, Servo Drive, dll.*).
   * `CATATAN` : Catatan detail perbaikan mekanik (wajib jika memilih opsi *Lainnya*).
   * `NIK_TEKNISI`, `TGL_SUBMIT`, `JAM_SUBMIT`, `CREATED_BY` : Metadata audit jejak submit teknisi.

8. **`ZWO_PHOTO`** (Penyimpanan Foto Dokumentasi Lapangan)
   * `AUFNR`, `POSNR` (Key) : Nomor WO dan urutan foto (Foto 1, Foto 2).
   * `PHOTO_B64` : String Base64 gambar JPEG hasil kompresi.
   * `NOTE` : Keterangan foto.

---

### B. Relasi Tabel Standard SAP

```
 [ VIQMEL ] (Notifikasi Z1)
     │ (aufnr)
     ▼
 [ VIAUFKS / AUFK ] (Work Order Header) ──(aufpl)──► [ AFVC ] (Operasi & Teknisi PERNR)
     │                                                     │
     ├──(objnr)──► [ JEST / TJ02T / TJ30T ] (Status)       ├──► [ AFRU ] (Time Ticket / Hours)
     │                                                     │
     ├──(rsnum)──► [ AFKO ] ──► [ RESB ] (Spare Part)      └──► [ CRHD / HRP* ] (Work Center)
     │                             │ (ebeln)
     │                             ▼
     │                         [ EBAN / EKKO / CDHDR ] (Purchasing PO Tracking)
     │
     └──(objnr)──► [ COEP ] (Controlling Cost: Material & Labor actuals)
```

---

## 5. Rincian Seluruh Modul & Halaman

### A. Modul Autentikasi & Navigasi
1. [`pages/login`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/login)
   * `oninitialization.abap`: Membersihkan sesi lama dan memeriksa parameter redirect URL.
   * `oninputprocessing.abap`: Validasi NIK & password ke `ZUSER_MAINT`, membuat `cl_bsp_server_side_cookie` (`AUTH_COOKIE`), dan mengarahkan pengguna ke dashboard sesuai role.
   * `layout.htm`: Halaman login elegan dengan efek glassmorphism, show/hide password, dan remember me.
2. [`pages/set_plant`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/set_plant)
   * Endpoint helper untuk mengubah cookie `ACTIVE_PLANT` saat berganti organisasi pabrik di sidebar.
3. [`page fragments/header`](file:///d:/BSP%20PM/Z_MAINT_APP/page%20fragments/header) & [`page fragments/sidebar`](file:///d:/BSP%20PM/Z_MAINT_APP/page%20fragments/sidebar)
   * Reusable header & sidebar responsive dengan badge counter WO real-time per plant, info user profil, dan menu dinamis sesuai role.

---

### B. Modul Administrator
1. [`pages/admin`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/admin) (Admin Dashboard)
   * Menampilkan ringkasan metrik status WO (Open Requests, Released, In Progress, On Hold, Waiting TECO, Completed) dan jumlah aset/user aktif.
   * Dilengkapi AJAX counter endpoint (`?action=get_counters&plant=...`) berkecepatan tinggi (< 300ms) menggunakan sorted tables in-memory.
2. [`pages/admin_req_list`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/admin_req_list) & [`pages/admin_req_detail`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/admin_req_detail)
   * Monitoring seluruh notifikasi masuk (Z1) dari operator.
   * Menampilkan preview gambar kerusakan, detail deskripsi, lokasi fungsional, dan tombol aksi untuk membuat Work Order langsung dari request.
3. [`pages/admin_wo_create`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/admin_wo_create)
   * Form pembuatan Work Order SAP terpadu:
     - Memilih tipe order (Z001 Breakdown, Z002 Preventive, Z004 Relocation).
     - Menghubungkan ke Notifikasi Z1 atau Prosedur PM (`ZPM_PROC_HDR`).
     - Menugaskan Teknisi (Mekanik) & Work Center (`CRHD`).
     - Mengatur siklus pengulangan otomatis (`ZPM_WO_REC`).
     - Mengeksekusi BAPI wrapper `ZFM_CREATE_ORDER_IW34_KELVIN` dan auto-release order.
     - Mentrigger Web Push Notification asinkron (`ZFM_SEND_PUSH_NOTIF`) ke ponsel mekanik yang ditugaskan.
4. [`pages/admin_wo_list`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/admin_wo_list) & [`pages/admin_wo_detail`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/admin_wo_detail)
   * Manajemen daftar WO lengkap dengan AJAX Server-Side Engine (`?action=get_data`).
   * Filter cepat berdasarkan Status, Teknisi, Kategori Kerusakan, dan Tipe Pekerjaan.
   * Pada detail WO: menampilkan tab riwayat part, hasil checklist inspeksi PM, foto pengerjaan mekanik, dan tombol Verifikasi Selesai (**Technical Completion / TECO** via `BAPI_ALM_ORDER_MAINTAIN`).
5. [`pages/admin_pm_master`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/admin_pm_master), [`pages/admin_pm_create`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/admin_pm_create), [`pages/admin_pm_detail`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/admin_pm_detail)
   * Pengelolaan Master Prosedur Preventive Maintenance.
   * Form builder checklist interaktif (menambah/mengubah soal inspeksi, section, tipe jawaban, dan requirement).
6. [`pages/admin_wc_list`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/admin_wc_list) & [`pages/admin_wc_edit`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/admin_wc_edit)
   * Konfigurasi Regu Kerja / Work Center (`CRHD`) dan pemetaan penugasan anggota teknisi (`HRP1000`/`HRP1001`/`PA0001`).
7. [`pages/admin_user_list`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/admin_user_list) & [`pages/admin_user_detail`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/admin_user_detail)
   * Manajemen user, penetapan role, dan otorisasi plant.

---

### C. Modul Mekanik (Technician Portal)
1. [`pages/mekanik`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/mekanik) (Dashboard Mekanik)
   * Menampilkan kartu penugasan aktif (Task Hari Ini, In Progress, On Hold, Selesai Hari Ini) dan total jam kerja minggu ini.
2. [`pages/mekanik_task_list`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/mekanik_task_list)
   * Daftar antrean pekerjaan yang ditugaskan ke mekanik login atau regu kerjanya.
   * Tombol aksi cerdas: `Start Task`, `Resume`, `On Hold`, dan navigasi langsung ke lembar kerja.
3. [`pages/mekanik_wo_process`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/mekanik_wo_process) (Lembar Kerja Pengerjaan Mesin)
   * **Timer Tracking**: Mencatat waktu kerja aktual dan mengirim time confirmation (`AFRU`) parsial/final via BAPI.
   * **Request Part & AI Scanner**:
     - Membuka kamera perangkat untuk memindai fisik suku cadang atau label nameplate.
     - Menggunakan Gemini AI Vision untuk mendeteksi nama part dan nomor material (`MATNR`).
     - Auto-suggest pencarian suku cadang langsung ke database SAP (`ERSA`/`FHMI` di Plant 1200) atau via vendor.
     - Menyimpan reservasi part (`RESB`) dan otomatis mengubah status WO menjadi **On Hold**.
   * **On Hold Tanpa Part**: Untuk WO Relocation (Z004) dengan input alasan kendala di lapangan.
   * **Dynamic Checklist Modal**: Menampilkan form inspeksi dinamis preventive (Pass/Fail, Checklist, Nilai Meter, Foto temuan).
   * **Photo Documentation**: Mengunggah foto bukti pengerjaan (dikompresi otomatis di sisi browser ke ~500px JPEG quality 0.3 untuk menghemat bandwidth SAP).
   * **Ajukan Selesai**: Mengirim konfirmasi pengerjaan final (`CNF`), menyimpan klasifikasi kerusakan ke `ZMAINT_WO_BREAKD`, dan mengubah status menjadi **Menunggu Verifikasi Admin (WAIT_TECO)**.

---

### D. Modul Requester (Operator Produksi)
1. [`pages/requester`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/requester) : Dashboard status tiket perbaikan operator.
2. [`pages/req_create`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/req_create) : Formulir pelaporan kerusakan mesin baru (membuat Notifikasi Z1 di `VIQMEL`) lengkap dengan foto kamera, tingkat urgensi (Priority), dan lokasi mesin.
3. [`pages/req_history`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/req_history) & [`pages/req_detail`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/req_detail) : Riwayat notifikasi yang pernah dibuat dan detail status progresnya.
4. [`pages/req_wo_list`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/req_wo_list) & [`pages/req_wo_detail`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/req_wo_detail) : Daftar Work Order yang diturunkan dari request requester terkait.

---

### E. Modul Purchasing
1. [`pages/purchasing_dashboard`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/purchasing_dashboard) : Ringkasan kebutuhan suku cadang non-stock (`POSTP = 'N'`) yang pending diproses.
2. [`pages/purchasing_req_list`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/purchasing_req_list) & [`pages/purchasing_req_detail`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/purchasing_req_detail) : Daftar detail nomor Purchase Requisition (PR), WO referensi, material text, dan tracking Purchase Order (PO) dari tabel `EBAN`/`EKKO`/`CDHDR`.

---

### F. Modul Pelaporan & Monitoring Eksekutif
1. [`pages/reporting`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/reporting)
   * **Tab Operasional**: Breakdown durasi kerja teknisi, durasi tunggu purchasing, nama requester, dan ekspor ke Excel/PDF.
   * **Tab Finansial**: Tracking biaya riil pemeliharaan dari `COEP` (biaya material vs jasa tenaga kerja), dilengkapi fungsi konversi mata uang asing (USD/EUR) ke IDR otomatis via `CONVERT_TO_LOCAL_CURRENCY`.
   * **Tab Keandalan (Reliability)**: Analisis Downtime mesin, perhitungan frekuensi insiden, MTTR (Mean Time to Repair), dan MTBF (Mean Time Between Failures).
   * **Tab Kategori Kerusakan**: Distribusi kerusakan mesin berdasarkan Planner Group (*Airmatic, Electrical, Mechanic, Electronic, Electrometer*).
   * **Tab WC Ranking (Executive Analytics)**: Analitik keandalan Work Center lengkap dengan Availability (%), MTTR/MTBF, Top 5 Best vs Bottom 5 Worst, Risk Matrix Scatter Plot, dan distribusi jenis kerusakan.
2. [`pages/viewer`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/viewer)
   * Papan Kanban live monitoring interaktif multi-area pabrik (Sawmill, Slicer, Metal, Casegood, Finishing, Packing, Warehouse, dsb) yang dirancang untuk layar dashboard TV pabrik / manajemen.

---

### G. Service Worker & Web Push Notifications
1. [`pages/api_save_sub`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/api_save_sub) : Menyimpan endpoint Push Subscription (browser push token) ke database untuk notifikasi mobile.
2. [`pages/sw.js`](file:///d:/BSP%20PM/Z_MAINT_APP/pages/sw.js) : Background service worker yang menangani event `push` dan `notificationclick` pada smartphone teknisi.

---

## 6. Siklus Hidup Status Work Order (Status Engine)

```
 [ REQUEST DIBUAT ] ──► Status: OPEN (Notifikasi Z1 di VIQMEL)
          │
          ▼
 [ ADMIN CREATE WO ] ──► Status: CRTD / REL (Work Order dibuat & di-release)
          │
          ▼
 [ MEKANIK START ] ──► Status: IN PROGRESS (Time Ticket PCNF 'STARTED' / 'RESUMED')
          │
          ├──► Butuh Part / Kendala ──► Status: ON HOLD (PCNF 'HOLD' / MSPT / RESB Part Request)
          │                                  │
          │                                  ▼ (Part Datang / Lanjut Kerja)
          │                                  └──► Kembali ke: IN PROGRESS
          │
          ▼
 [ MEKANIK SELESAI ] ──► Status: WAITING TECO (Time Ticket CNF 'AJUKAN SELESAI' & Catat Kategori)
          │
          ▼
 [ ADMIN VERIFIKASI ] ──► Status: COMPLETED / TECO (BAPI Technical Completion & Closed)
```

Mapping Kode Status SAP:
* `I0001` : CRTD (Created)
* `I0002` : REL (Released)
* `I0009` : PCNF (Partially Confirmed)
* `I0010` / `I0013` : CNF (Confirmed)
* `I0012` : MSPT (Missing Part)
* `I0043` / `E* (HOLD)` : User Status On Hold
* `I0045` : TECO (Technically Completed)
* `I0072` : NOCO (Notification Closed)
* `I0004` : DLFL (Deletion Flag - diabaikan dari pelaporan)

---

## 7. Strategi Optimasi Performa & Stabilitas

1. **Eliminasi Masalah N+1 Query**:
   * Menghindari pemanggilan `SELECT` atau `CALL FUNCTION 'STATUS_TEXT_EDIT'` di dalam perulangan (`LOOP`).
   * Menggunakan pendekatan **Bulk Pre-fetch** dengan `FOR ALL ENTRIES IN` ke tabel `JEST`, `TJ02T`, `TJ30T`, `AFRU`, dan `RESB` lalu memetakannya ke dalam **Sorted Tables** berbasis *Binary Search*.
2. **Sanitasi String Output JSON**:
   * Melakukan replace karakter khusus (`\`, `"`, `CR_LF`, `TAB`, `NEWLINE`) pada deskripsi teks bebas SAP sebelum dikonversi ke JSON agar tidak merusak parsing JavaScript frontend.
3. **Kompresi Gambar di Sisi Klien (Client-Side Image Compression)**:
   * Menggunakan Canvas HTML5 untuk me-resize foto resolusi tinggi kamera HP ke batas maksimum lebar 500px dan kompresi JPEG 0.3 sebelum diubah ke Base64, memangkas payload jaringan dari ~5MB menjadi < 100KB per upload.
4. **Fire-and-Forget Asynchronous Push Notification**:
   * Menggunakan pemanggilan RFC `STARTING NEW TASK` tanpa menunggu balasan (fire-and-forget), memastikan waktu respons klik tombol create WO tetap instan (< 1 detik).

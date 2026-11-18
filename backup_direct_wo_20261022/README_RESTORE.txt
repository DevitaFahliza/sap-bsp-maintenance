================================================================================
FOLDER CADANGAN / BACKUP KODE FITUR DIRECT WORK ORDER DISPATCH
Tanggal Backup: 22 Oktober 2026
================================================================================

Folder ini sengaja dibuat sebagai pengaman cadangan (contingency backup).
Jika terjadi kendala sewaktu testing atau ingin rollback / deploy ulang,
Anda dapat menggunakan file-file di folder ini.

--------------------------------------------------------------------------------
📁 1_KODE_BARU_DIRECT_WO/
--------------------------------------------------------------------------------
Berisi 9 file lengkap dari hasil implementasi terbaru:
- Dispatch langsung dari Operator ke Pool Unit Mesin (req_create).
- Filter broadcast push notification 100% TERIKAT NIK Karyawan (bukan nama).
- Kartu Antrian Pool Breakdown di halaman Mekanik (mekanik_task_list).
- Live Countdown SLA 15 Menit & Tombol "Ambil Pekerjaan Ini" (SweetAlert Loader).
- Engine Auto-Generate WO JIT (ZFM_CREATE_ORDER_IW34_KELVIN) dengan NIK Pengklaim.
- Pencatatan lead time respon T1 - T0 permanen di zwo_chat.
- Auto-escalation 15 menit ke NIK PIC Unit (Anas, Suli, Rudy, Roji, Antoni, Nanda, Slamet, Eko, Jainul).
- Fitur "Oper Tugas" (Re-assignment) antar teknisi di halaman Detail WO.

--------------------------------------------------------------------------------
📁 2_KODE_ORIGINAL_SEBELUM_DIRUBAH/
--------------------------------------------------------------------------------
Berisi file ASLI bersih sebelum fitur Direct WO ini dibuat (diekstrak langsung dari git HEAD):
- Jika Anda ingin MENGEMBALIKAN (ROLLBACK) sistem 100% ke kondisi awal:
  1. Copy folder 'pages' dari '2_KODE_ORIGINAL_SEBELUM_DIRUBAH/' dan overwrite ke project.
  2. Hapus file baru 'pages/mekanik_task_list/oninputprocessing.abap'.

--------------------------------------------------------------------------------
📋 DAFTAR 9 FILE YANG DIBACKUP:
--------------------------------------------------------------------------------
1. pages/req_create/oninputprocessing.abap
2. pages/mekanik_task_list/page attributes.abap
3. pages/mekanik_task_list/oninitialization.abap
4. pages/mekanik_task_list/oninputprocessing.abap  (File Baru)
5. pages/mekanik_task_list/layout.htm
6. pages/mekanik_wo_detail/page attributes.abap
7. pages/mekanik_wo_detail/oninitialization.abap
8. pages/mekanik_wo_detail/oninputprocessing.abap
9. pages/mekanik_wo_detail/layout.htm
================================================================================

FUNCTION zfm_get_mekanik_task.
*"----------------------------------------------------------------------
*"*"Local Interface:
*"  IMPORTING
*"     VALUE(IV_NIK) TYPE  PERNR_D
*"  EXPORTING
*"     VALUE(EV_COUNT) TYPE  INT4
*"     VALUE(EV_PERNR) TYPE  PERNR_D
*"     VALUE(EV_PROGRESS) TYPE  INT4
*"     VALUE(EV_DONE) TYPE  INT4
*"     VALUE(EV_HOURS) TYPE  INT4
*"     VALUE(EV_DONE_ALL) TYPE  INT4
*"  TABLES
*"      ET_TASKS STRUCTURE  VIAUF_AFVC
*"----------------------------------------------------------------------

  DATA: lv_nik_sap TYPE pernr_d.

  CLEAR: ev_count, ev_progress, ev_done, ev_done_all, ev_hours.

  " 1. Siapkan NIK format SAP (pake leading zeros)
  lv_nik_sap = iv_nik.
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING input  = lv_nik_sap
    IMPORTING output = lv_nik_sap.

  ev_pernr = lv_nik_sap.
  REFRESH et_tasks.

  " ====================================================================
  " 2.A QUERY UTAMA: Tarik Tugas Pribadi Dia Sebagai PIC Langsung
  " ====================================================================
  DATA: lt_temp_tasks TYPE STANDARD TABLE OF viauf_afvc.

  SELECT * INTO CORRESPONDING FIELDS OF TABLE @lt_temp_tasks
    FROM afvc
    INNER JOIN afko ON afvc~aufpl = afko~aufpl
    INNER JOIN aufk ON afko~aufnr = aufk~aufnr
    WHERE ( afvc~pernr = @iv_nik OR afvc~pernr = @lv_nik_sap )
      AND aufk~phas3 = ' ' " Belum Closed
      AND aufk~loekz = ' ' " Belum Dihapus
      AND aufk~auart IN ('Z001', 'Z002', 'Z004').

  IF lt_temp_tasks[] IS NOT INITIAL.
    APPEND LINES OF lt_temp_tasks TO et_tasks.
  ENDIF.

  " ====================================================================
  " 2.B JEMBATAN ALAM: Tarik WO Z004 milik anggota Work Center Regunya!
  " ====================================================================
  DATA: lt_om_ids  TYPE TABLE OF hrp1001-objid,
        lv_pattern TYPE string.

  lv_pattern = |%{ lv_nik_sap }%|.

  " LAPIS 1: Cari ID HR milik regu tempat Daniel bernaung
  SELECT objid INTO TABLE @lt_om_ids
    FROM hrp1001
    WHERE otype = 'A'
      AND relat = '008'
      AND sclas = 'P'
      AND sobid LIKE @lv_pattern
      AND begda <= @sy-datum AND endda >= @sy-datum.

  IF lt_om_ids[] IS NOT INITIAL.
    SORT lt_om_ids. DELETE ADJACENT DUPLICATES FROM lt_om_ids.

    " LAPIS 2: Ubah ID HR menjadi teks Short (Dapet string: 'PMKM009')
    DATA: lt_short_wc TYPE TABLE OF crhd-arbpl.
    SELECT short INTO TABLE @lt_short_wc
      FROM hrp1000
      FOR ALL ENTRIES IN @lt_om_ids
      WHERE otype = 'A'
        AND objid = @lt_om_ids-table_line
        AND begda <= @sy-datum AND endda >= @sy-datum.

    IF lt_short_wc[] IS NOT INITIAL.
      SORT lt_short_wc. DELETE ADJACENT DUPLICATES FROM lt_short_wc.

      " LAPIS 3: Terjemahkan 'PMKM009' menjadi ID Logistik murni di CRHD
      DATA: lt_log_ids TYPE TABLE OF crhd-objid.
      SELECT objid INTO TABLE @lt_log_ids
        FROM crhd
        FOR ALL ENTRIES IN @lt_short_wc
        WHERE objty = 'A'
          AND arbpl = @lt_short_wc-table_line.

      IF lt_log_ids[] IS NOT INITIAL.
        SORT lt_log_ids. DELETE ADJACENT DUPLICATES FROM lt_log_ids.

        CLEAR lt_temp_tasks[].
        " LAPIS 4: Pungut semua WO Z004 yang terikat ke ID Logistik tersebut!
        SELECT * INTO CORRESPONDING FIELDS OF TABLE @lt_temp_tasks
          FROM afvc
          INNER JOIN afko ON afvc~aufpl = afko~aufpl
          INNER JOIN aufk ON afko~aufnr = aufk~aufnr
          FOR ALL ENTRIES IN @lt_log_ids
          WHERE afvc~arbid = @lt_log_ids-table_line
            AND aufk~phas3 = ' '
            AND aufk~loekz = ' '
            AND aufk~auart = 'Z004'.

        IF sy-subrc = 0 AND lt_temp_tasks[] IS NOT INITIAL.
          APPEND LINES OF lt_temp_tasks TO et_tasks.
        ENDIF.

      ENDIF.
    ENDIF.
  ENDIF.

  " Bersihkan duplikat (jika dia PIC sekaligus anggota regu tersebut)
  SORT et_tasks BY aufnr DESCENDING.
  DELETE ADJACENT DUPLICATES FROM et_tasks COMPARING aufnr.

  " =====================================================================
  " CATATAN: section penghitungan EV_COUNT/EV_PROGRESS/EV_DONE/EV_DONE_ALL
  " /EV_HOURS sengaja DIHAPUS dari sini (27 Jul 2026) karena caller
  " (mekanik.htm ONINIT) tidak pernah menangkap parameter EXPORTING ini -
  " nilainya cuma dihitung lalu dibuang, padahal makan waktu ~6.7 detik
  " karena SELECT + FM call di dalam LOOP per WO. Penghitungan yang benar
  " sekarang dilakukan di mekanik.htm ONINIT dengan pendekatan batch
  " (JEST + AFRU sekali FOR ALL ENTRIES), jauh lebih cepat.
  " Kalau ada page lain yang butuh EV_* ini, jangan hapus - restore dulu
  " section aslinya.
  " =====================================================================

ENDFUNCTION.
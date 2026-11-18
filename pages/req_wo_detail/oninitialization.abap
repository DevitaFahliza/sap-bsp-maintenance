DATA: lv_secure_nik TYPE string,
      lv_role       TYPE string,
      lv_session    TYPE string,
      lv_nama_login TYPE string,
      ls_user_login TYPE zuser_maint.

lv_session = runtime->session_id.
cl_bsp_server_side_cookie=>get_server_cookie(
  EXPORTING
    name                  = 'AUTH_COOKIE'
    application_name      = runtime->application_name
    application_namespace = runtime->application_namespace
    username              = space
    session_id            = lv_session
    data_name             = 'USER_NIK'
  CHANGING
    data_value            = lv_secure_nik
).

IF lv_secure_nik IS INITIAL.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

SELECT SINGLE * FROM zuser_maint INTO ls_user_login WHERE nik = lv_secure_nik.
lv_role       = ls_user_login-user_role.
lv_nama_login = ls_user_login-nama_karyawan.

IF lv_role <> 'REQUESTER'.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

* =================================================================
* 1. TARIK DATA HEADER WO (Persiapan Tampilan UI)
* =================================================================
DATA: lv_aufnr_clean TYPE aufnr,
      lv_aufnr       TYPE aufnr,
      lv_gewrk       TYPE gewrk,
      lv_aufpl       TYPE co_aufpl.

gv_aufnr = request->get_form_field( 'aufnr' ).
lv_aufnr_clean = gv_aufnr. CONDENSE lv_aufnr_clean NO-GAPS.
lv_aufnr = gv_aufnr. CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_aufnr IMPORTING output = lv_aufnr.

" Tarik Data Master Work Order
SELECT SINGLE ktext equnr tplnr werks ingpr gstrs qmnum
  FROM viaufks
  INTO (gv_ktext, gv_equnr, gv_tplnr, gv_werks, gv_ingpr, gv_gstrs, gv_qmnum)
  WHERE aufnr = lv_aufnr.

" Normalisasi & Default Planner Group agar tidak kosong dan tampil resmi
DATA: lv_pln_code TYPE ingrp,
      lv_pln_inam TYPE innam.

lv_pln_code = gv_ingpr.
CONDENSE lv_pln_code NO-GAPS.

IF lv_pln_code IS INITIAL.
  IF gv_werks = '3000'.
    lv_pln_code = '30'.
  ELSEIF gv_werks = '2000'.
    lv_pln_code = '20'.
  ELSE.
    lv_pln_code = '10'.
  ENDIF.
ENDIF.

CASE lv_pln_code.
  WHEN '10'. gv_ingpr = '10 - MAINTENANCE KMI 1'.
  WHEN '20'. gv_ingpr = '20 - MAINTENANCE KMI 2'.
  WHEN '30'. gv_ingpr = '30 - MAINTENANCE KMI 3'.
  WHEN '11' OR '21' OR '31'. gv_ingpr = |{ lv_pln_code } - Airmatic Breakdown|.
  WHEN '12' OR '22' OR '32'. gv_ingpr = |{ lv_pln_code } - Electrical Breakdown|.
  WHEN '13' OR '23' OR '33'. gv_ingpr = |{ lv_pln_code } - Mechanic Breakdown|.
  WHEN '14' OR '24' OR '34'. gv_ingpr = |{ lv_pln_code } - Electronic Breakdown|.
  WHEN '15' OR '25' OR '35'. gv_ingpr = |{ lv_pln_code } - Electrometer Breakdown|.
  WHEN '16' OR '26' OR '36'. gv_ingpr = |{ lv_pln_code } - Pneumatic Breakdown|.
  WHEN '17' OR '27' OR '37'. gv_ingpr = |{ lv_pln_code } - Tool Damage Breakdown|.
  WHEN '18' OR '28' OR '38'. gv_ingpr = |{ lv_pln_code } - Sensor Breakdown|.
  WHEN OTHERS.
    IF lv_pln_code IS NOT INITIAL.
      SELECT SINGLE innam FROM t024i INTO lv_pln_inam
        WHERE iwerk = gv_werks AND ingrp = lv_pln_code.
      IF sy-subrc = 0 AND lv_pln_inam IS NOT INITIAL.
        gv_ingpr = |{ lv_pln_code } - { lv_pln_inam }|.
      ELSE.
        gv_ingpr = |{ lv_pln_code } - Maintenance|.
      ENDIF.
    ELSE.
      gv_ingpr = '-'.
    ENDIF.
ENDCASE.

IF gv_gstrs IS NOT INITIAL AND gv_gstrs <> '00000000'.
  gv_gstrs_html = |{ gv_gstrs(4) }-{ gv_gstrs+4(2) }-{ gv_gstrs+6(2) }|.
ELSE.
  gv_gstrs_html = ''.
ENDIF.

" Tarik Work Center
SELECT SINGLE gewrk FROM afih INTO lv_gewrk WHERE aufnr = lv_aufnr.
IF sy-subrc = 0 AND lv_gewrk IS NOT INITIAL.
  SELECT SINGLE arbpl FROM crhd INTO gv_arbpl WHERE objty = 'A' AND objid = lv_gewrk.
ENDIF.

SHIFT gv_qmnum LEFT DELETING LEADING '0'.
SHIFT gv_equnr LEFT DELETING LEADING '0'.

" Tarik NIK Teknisi Lapangan (PERNR)
SELECT SINGLE aufpl FROM afko INTO lv_aufpl WHERE aufnr = lv_aufnr.
IF lv_aufpl IS NOT INITIAL.
  SELECT SINGLE pernr FROM afvc INTO gv_pernr WHERE aufpl = lv_aufpl AND vornr = '0010'.
ENDIF.

* =================================================================
* 2. BACA DATA CHAT DARI TABEL ZWO_CHAT
* =================================================================
CLEAR gt_chat.
DATA: lt_chat_db TYPE TABLE OF zwo_chat,
      ls_chat_db TYPE zwo_chat,
      ls_chat_ui TYPE ty_chat,
      lv_sender_trim TYPE string,
      lv_login_trim  TYPE string.

SELECT * FROM zwo_chat INTO TABLE lt_chat_db WHERE aufnr = lv_aufnr ORDER BY timestamp ASCENDING.
LOOP AT lt_chat_db INTO ls_chat_db.
  CLEAR ls_chat_ui.
  ls_chat_ui-aufnr    = ls_chat_db-aufnr.
  ls_chat_ui-sender   = ls_chat_db-sender.
  ls_chat_ui-role     = ls_chat_db-role.
  ls_chat_ui-message  = ls_chat_db-message.
  ls_chat_ui-time_fmt = |{ ls_chat_db-timestamp+6(2) }.{ ls_chat_db-timestamp+4(2) }.{ ls_chat_db-timestamp(4) } { ls_chat_db-timestamp+8(2) }:{ ls_chat_db-timestamp+10(2) }|.

  " Biar chat dari Requester ada di sebelah kanan
  lv_sender_trim = ls_chat_db-sender.
  lv_login_trim  = lv_nama_login.
  CONDENSE lv_sender_trim.
  CONDENSE lv_login_trim.

  IF lv_sender_trim = lv_login_trim.
    ls_chat_ui-is_mine = 'X'.
  ELSE.
    ls_chat_ui-is_mine = ' '.
  ENDIF.
  APPEND ls_chat_ui TO gt_chat.
ENDLOOP.

* =================================================================
* 3. TIMELINE SUPER LENGKAP: BACA STATUS DARI AUFK, JCDS, AFRU, & JEST
* =================================================================
CLEAR gt_history.
DATA: ls_hist       TYPE ty_history,
      lv_erdat      TYPE aufk-erdat,
      lv_erfzeit    TYPE aufk-erfzeit,
      lv_ernam      TYPE aufk-ernam,
      lv_idat2      TYPE aufk-idat2,
      lv_objnr      TYPE aufk-objnr,
      lv_qmnum_sap  TYPE qmnum,
      lv_qmdat      TYPE qmel-qmdat,
      lv_mzeit      TYPE qmel-mzeit,
      lv_qmnam      TYPE qmel-qmnam,
      lv_qmel_ernam TYPE qmel-ernam.

IF gv_qmnum IS NOT INITIAL.
  lv_qmnum_sap = gv_qmnum.
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_qmnum_sap IMPORTING output = lv_qmnum_sap.
  SELECT SINGLE qmdat mzeit qmnam ernam FROM qmel INTO (lv_qmdat, lv_mzeit, lv_qmnam, lv_qmel_ernam) WHERE qmnum = lv_qmnum_sap.
  IF sy-subrc = 0.
    CLEAR ls_hist.
    ls_hist-sort_date   = lv_qmdat.
    ls_hist-sort_time   = lv_mzeit.
    ls_hist-title       = 'Laporan Kerusakan Dibuat'.
    ls_hist-status      = 'Reported'.
    ls_hist-actor       = lv_qmnam.
    ls_hist-note        = 'Laporan kendala mesin berhasil dicatat di sistem SAP.'.
    ls_hist-datetime    = |{ lv_qmdat+6(2) }.{ lv_qmdat+4(2) }.{ lv_qmdat(4) } { lv_mzeit(2) }:{ lv_mzeit+2(2) }|.
    ls_hist-icon        = 'fa-bell'.
    ls_hist-icon_class  = 'text-purple-500'.
    ls_hist-badge_class = 'bg-purple-50 text-purple-600 border-purple-200'.
    APPEND ls_hist TO gt_history.
  ENDIF.
ENDIF.

" Ambil Object Number WO
SELECT SINGLE erdat erfzeit ernam idat2 objnr FROM aufk INTO (lv_erdat, lv_erfzeit, lv_ernam, lv_idat2, lv_objnr) WHERE aufnr = lv_aufnr_clean.

" A. STATUS: CREATED (Dari pembuatan awal)
IF sy-subrc = 0.
  CLEAR ls_hist.
  ls_hist-sort_date   = lv_erdat.
  ls_hist-sort_time   = lv_erfzeit.
  ls_hist-title       = 'Work Order Dibuat'.
  ls_hist-status      = 'Created'.
  ls_hist-actor       = lv_ernam.
  ls_hist-note        = 'Dokumen Work Order berhasil di-generate di sistem SAP.'.
  ls_hist-datetime    = |{ lv_erdat+6(2) }.{ lv_erdat+4(2) }.{ lv_erdat(4) } { lv_erfzeit(2) }:{ lv_erfzeit+2(2) }|.
  ls_hist-icon        = 'fa-file-medical'.
  ls_hist-icon_class  = 'text-slate-500'.
  ls_hist-badge_class = 'bg-slate-100 text-slate-600 border-slate-300'.
  APPEND ls_hist TO gt_history.
ENDIF.

" B. STATUS: RELEASED (Dari JCDS - I0002)
DATA: lv_rel_date TYPE datum, lv_rel_time TYPE uzeit, lv_rel_actor TYPE sy-uname.
SELECT SINGLE udate utime usnam FROM jcds INTO (lv_rel_date, lv_rel_time, lv_rel_actor) WHERE objnr = lv_objnr AND stat = 'I0002' AND inact = space.
IF sy-subrc = 0.
  CLEAR ls_hist.
  ls_hist-sort_date   = lv_rel_date.
  ls_hist-sort_time   = lv_rel_time.
  ls_hist-title       = 'Work Order Dirilis'.
  ls_hist-status      = 'Released'.
  ls_hist-actor       = lv_rel_actor.
  ls_hist-note        = 'Work Order telah di-Release dan siap dieksekusi oleh tim maintenance.'.
  ls_hist-datetime    = |{ lv_rel_date+6(2) }.{ lv_rel_date+4(2) }.{ lv_rel_date(4) } { lv_rel_time(2) }:{ lv_rel_time+2(2) }|.
  ls_hist-icon        = 'fa-rocket'.
  ls_hist-icon_class  = 'text-blue-500'.
  ls_hist-badge_class = 'bg-blue-50 text-blue-600 border-blue-200'.
  APPEND ls_hist TO gt_history.
ENDIF.

" C. STATUS: USER STATUSES (ON HOLD, DLL - Dari JCDS E*)
TYPES: BEGIN OF ty_jcds,
         stat  TYPE jcds-stat,
         udate TYPE jcds-udate,
         utime TYPE jcds-utime,
         usnam TYPE jcds-usnam,
       END OF ty_jcds.
DATA: lt_jcds TYPE TABLE OF ty_jcds,
      ls_jcds TYPE ty_jcds.

SELECT stat udate utime usnam INTO TABLE lt_jcds FROM jcds WHERE objnr = lv_objnr AND stat LIKE 'E%' AND inact = space.

LOOP AT lt_jcds INTO ls_jcds.
  DATA: lv_txt30 TYPE tj30t-txt30.
  SELECT SINGLE txt30 FROM tj30t INTO lv_txt30 WHERE estat = ls_jcds-stat AND spras = sy-langu.
  IF sy-subrc = 0.
    TRANSLATE lv_txt30 TO UPPER CASE.

    IF lv_txt30 CS 'WRITE PLAN' OR lv_txt30 CS 'CALC' OR lv_txt30 IS INITIAL.
      CONTINUE.
    ENDIF.

    CLEAR ls_hist.
    ls_hist-sort_date   = ls_jcds-udate.
    ls_hist-sort_time   = ls_jcds-utime.
    ls_hist-status      = lv_txt30.
    ls_hist-actor       = ls_jcds-usnam.
    ls_hist-datetime    = |{ ls_jcds-udate+6(2) }.{ ls_jcds-udate+4(2) }.{ ls_jcds-udate(4) } { ls_jcds-utime(2) }:{ ls_jcds-utime+2(2) }|.

    IF lv_txt30 CS 'HOLD' OR lv_txt30 CS 'TUNDA'.
       ls_hist-title       = 'Pekerjaan Ditunda'.
       ls_hist-note        = |Pekerjaan dihentikan sementara. Status: { lv_txt30 }|.
       ls_hist-icon        = 'fa-pause-circle'.
       ls_hist-icon_class  = 'text-rose-500'.
       ls_hist-badge_class = 'bg-rose-50 text-rose-600 border-rose-200'.
    ELSE.
       ls_hist-title       = 'Status Diperbarui'.
       ls_hist-note        = |Perubahan status user dari lapangan menjadi: { lv_txt30 }|.
       ls_hist-icon        = 'fa-info-circle'.
       ls_hist-icon_class  = 'text-indigo-500'.
       ls_hist-badge_class = 'bg-indigo-50 text-indigo-600 border-indigo-200'.
    ENDIF.
    APPEND ls_hist TO gt_history.
  ENDIF.
ENDLOOP.

" D. STATUS: RIWAYAT KONFIRMASI (Dari Konfirmasi AFRU)
DATA: lt_afru TYPE TABLE OF afru, ls_afru TYPE afru.
SELECT * FROM afru INTO TABLE lt_afru WHERE aufnr = lv_aufnr_clean AND stokz = space ORDER BY isdd isdz.
LOOP AT lt_afru INTO ls_afru.
  IF ls_afru-iedd IS NOT INITIAL AND ls_afru-iedd <> '00000000'.
    CLEAR ls_hist.
    ls_hist-sort_date   = ls_afru-iedd.
    ls_hist-sort_time   = ls_afru-iedz.
    ls_hist-actor       = ls_afru-ernam.
    ls_hist-datetime    = |{ ls_afru-iedd+6(2) }.{ ls_afru-iedd+4(2) }.{ ls_afru-iedd(4) } { ls_afru-iedz(2) }:{ ls_afru-iedz+2(2) }|.

    DATA: lv_act_work TYPE string.
    lv_act_work = ls_afru-ismnw.
    CONDENSE lv_act_work NO-GAPS.
    IF ls_afru-ismnw > 0.
      ls_hist-duration = |{ lv_act_work } { ls_afru-ismne }|.
    ELSE.
      ls_hist-duration = ''.
    ENDIF.

    DATA: lv_catatan TYPE string.
    lv_catatan = ls_afru-ltxa1.
    TRANSLATE lv_catatan TO UPPER CASE.

    IF lv_catatan CS 'COMPLETED' OR lv_catatan CS 'SELESAI'.
      ls_hist-title       = 'Pengajuan Selesai'.
      ls_hist-status      = 'Pending Review'.
      ls_hist-note        = |Teknisi mengajukan penyelesaian dengan catatan: "{ ls_afru-ltxa1 }"|.
      ls_hist-icon        = 'fa-flag-checkered'.
      ls_hist-icon_class  = 'text-amber-500'.
      ls_hist-badge_class = 'bg-amber-50 text-amber-600 border-amber-200'.

    ELSEIF lv_catatan CS 'HOLD' OR lv_catatan CS 'ON_HOLD' OR lv_catatan CS 'TUNDA'.
      ls_hist-title       = 'Pekerjaan Ditunda'.
      ls_hist-status      = 'On Hold'.
      ls_hist-note        = |Teknisi menunda pengerjaan: "{ ls_afru-ltxa1 }"|.
      ls_hist-icon        = 'fa-pause-circle'.
      ls_hist-icon_class  = 'text-rose-500'.
      ls_hist-badge_class = 'bg-rose-50 text-rose-600 border-rose-200'.

    ELSE.
      ls_hist-title       = 'Dalam Pengerjaan'.
      ls_hist-status      = 'In Progress'.
      IF ls_afru-ltxa1 IS NOT INITIAL.
        ls_hist-note      = |Update pengerjaan teknisi: "{ ls_afru-ltxa1 }"|.
      ELSE.
        ls_hist-note      = 'Teknisi mulai melakukan tindakan perbaikan di lapangan.'.
      ENDIF.
      ls_hist-icon        = 'fa-tools'.
      ls_hist-icon_class  = 'text-blue-500'.
      ls_hist-badge_class = 'bg-blue-50 text-blue-600 border-blue-200'.
    ENDIF.

    APPEND ls_hist TO gt_history.
  ENDIF.
ENDLOOP.

" E. STATUS: TECO / COMPLETED (Verifikasi Ganda)
DATA: lv_jest_teco  TYPE j_status,
      lv_teco_date  TYPE datum,
      lv_teco_time  TYPE uzeit,
      lv_teco_actor TYPE sy-uname.

SELECT SINGLE stat FROM jest INTO lv_jest_teco WHERE objnr = lv_objnr AND stat = 'I0045' AND inact = space.

IF sy-subrc = 0 OR ( lv_idat2 IS NOT INITIAL AND lv_idat2 <> '00000000' ).
  SELECT SINGLE udate utime usnam FROM jcds INTO (lv_teco_date, lv_teco_time, lv_teco_actor) WHERE objnr = lv_objnr AND stat = 'I0045' AND inact = space.
  IF sy-subrc <> 0.
    lv_teco_date  = lv_idat2.
    lv_teco_time  = sy-uzeit.
    lv_teco_actor = 'Admin Maintenance'.

    IF lv_teco_date IS INITIAL OR lv_teco_date = '00000000'.
      lv_teco_date = sy-datum.
    ENDIF.
  ENDIF.

  CLEAR ls_hist.
  ls_hist-sort_date   = '99991231'.
  ls_hist-sort_time   = '235959'.
  ls_hist-title       = 'Pekerjaan Diverifikasi'.
  ls_hist-status      = 'Completed'.
  ls_hist-actor       = lv_teco_actor.
  ls_hist-note        = 'Technical Completion (TECO) disetujui. Work Order resmi ditutup.'.
  ls_hist-datetime    = |{ lv_teco_date+6(2) }.{ lv_teco_date+4(2) }.{ lv_teco_date(4) } { lv_teco_time(2) }:{ lv_teco_time+2(2) }|.
  ls_hist-icon        = 'fa-check-circle'.
  ls_hist-icon_class  = 'text-emerald-500'.
  ls_hist-badge_class = 'bg-emerald-50 text-emerald-600 border-emerald-200'.

  APPEND ls_hist TO gt_history.
ENDIF.

* =================================================================
* 4. REPLACE NAMA BACKGROUND USER (SVC_MAINT / AUTO_EMAIL / BASIS)
* =================================================================
DATA: lv_mekanik_name_hist TYPE string,
      lv_req_name_hist     TYPE string,
      lv_actor_upper       TYPE string,
      lv_real_name         TYPE string,
      lv_clean_qmnam       TYPE string,
      lv_search_pattern    TYPE string,
      lv_word1             TYPE string,
      lv_word2             TYPE string,
      lv_pernr_temp        TYPE p_pernr,
      lv_actor_trim        TYPE string.

" A. Tarik Nama Asli Teknisi dari Master Data
IF gv_pernr IS NOT INITIAL.
  SELECT SINGLE nama_karyawan FROM zuser_maint INTO lv_mekanik_name_hist WHERE nik = gv_pernr.
  IF lv_mekanik_name_hist IS INITIAL.
    lv_pernr_temp = gv_pernr.
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_pernr_temp IMPORTING output = lv_pernr_temp.
    SELECT SINGLE ename FROM pa0001 INTO lv_mekanik_name_hist WHERE pernr = lv_pernr_temp AND endda >= sy-datum AND begda <= sy-datum.
  ENDIF.
ENDIF.

" B. Tarik Nama Asli Requester Full Name (Pelapor Notifikasi)
CLEAR lv_req_name_hist.
IF gv_qmnum IS NOT INITIAL.
  " 1. Cek apakah ERNAM (Creator Notifikasi) adalah NIK user yang terdaftar
  IF lv_qmel_ernam IS NOT INITIAL AND lv_qmel_ernam <> 'SVC_MAINT' AND lv_qmel_ernam <> 'AUTO_EMAIL' AND lv_qmel_ernam <> 'BASIS'.
    SELECT SINGLE nama_karyawan FROM zuser_maint INTO lv_req_name_hist WHERE nik = lv_qmel_ernam.
    IF lv_req_name_hist IS INITIAL.
      lv_pernr_temp = lv_qmel_ernam.
      CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_pernr_temp IMPORTING output = lv_pernr_temp.
      SELECT SINGLE ename FROM pa0001 INTO lv_req_name_hist WHERE pernr = lv_pernr_temp AND endda >= sy-datum AND begda <= sy-datum.
    ENDIF.
  ENDIF.

  " 2. Jika belum ketemu, cek apakah QMNAM adalah angka NIK
  IF lv_req_name_hist IS INITIAL AND lv_qmnam IS NOT INITIAL.
    lv_clean_qmnam = lv_qmnam.
    CONDENSE lv_clean_qmnam.
    IF lv_clean_qmnam CO '0123456789'.
      SELECT SINGLE nama_karyawan FROM zuser_maint INTO lv_req_name_hist WHERE nik = lv_clean_qmnam.
      IF lv_req_name_hist IS INITIAL.
        lv_pernr_temp = lv_clean_qmnam.
        CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_pernr_temp IMPORTING output = lv_pernr_temp.
        SELECT SINGLE ename FROM pa0001 INTO lv_req_name_hist WHERE pernr = lv_pernr_temp AND endda >= sy-datum AND begda <= sy-datum.
      ENDIF.
    ENDIF.
  ENDIF.

  " 3. Jika QMNAM berisi nama terpotong (misal 'Bpk Ragil Ru'), bersihkan sapaan & fuzzy search
  IF lv_req_name_hist IS INITIAL AND lv_qmnam IS NOT INITIAL.
    lv_clean_qmnam = lv_qmnam.
    REPLACE ALL OCCURRENCES OF 'Bpk. '  IN lv_clean_qmnam WITH '' IGNORING CASE.
    REPLACE ALL OCCURRENCES OF 'Bpk '   IN lv_clean_qmnam WITH '' IGNORING CASE.
    REPLACE ALL OCCURRENCES OF 'Bapak ' IN lv_clean_qmnam WITH '' IGNORING CASE.
    REPLACE ALL OCCURRENCES OF 'Ibu '   IN lv_clean_qmnam WITH '' IGNORING CASE.
    REPLACE ALL OCCURRENCES OF 'Pak '   IN lv_clean_qmnam WITH '' IGNORING CASE.
    REPLACE ALL OCCURRENCES OF 'Mas '   IN lv_clean_qmnam WITH '' IGNORING CASE.
    REPLACE ALL OCCURRENCES OF 'Mbak '  IN lv_clean_qmnam WITH '' IGNORING CASE.
    REPLACE ALL OCCURRENCES OF 'Sdr. '  IN lv_clean_qmnam WITH '' IGNORING CASE.
    REPLACE ALL OCCURRENCES OF 'Sdr '   IN lv_clean_qmnam WITH '' IGNORING CASE.
    CONDENSE lv_clean_qmnam.

    IF lv_clean_qmnam IS NOT INITIAL.
      lv_search_pattern = |%{ lv_clean_qmnam }%|.
      SELECT SINGLE nama_karyawan FROM zuser_maint INTO lv_req_name_hist WHERE nama_karyawan LIKE lv_search_pattern.
      IF lv_req_name_hist IS INITIAL.
        SELECT SINGLE ename FROM pa0001 INTO lv_req_name_hist WHERE ename LIKE lv_search_pattern AND endda >= sy-datum AND begda <= sy-datum.
      ENDIF.

      " Jika terpotong di tengah kata kedua (misal 'Ragil Ru'), coba search kata pertama (misal 'Ragil') jika panjang >= 4 huruf
      IF lv_req_name_hist IS INITIAL AND lv_clean_qmnam CS ' '.
        SPLIT lv_clean_qmnam AT ' ' INTO lv_word1 lv_word2.
        IF strlen( lv_word1 ) >= 4.
          lv_search_pattern = |%{ lv_word1 }%|.
          SELECT SINGLE nama_karyawan FROM zuser_maint INTO lv_req_name_hist WHERE nama_karyawan LIKE lv_search_pattern.
          IF lv_req_name_hist IS INITIAL.
            SELECT SINGLE ename FROM pa0001 INTO lv_req_name_hist WHERE ename LIKE lv_search_pattern AND endda >= sy-datum AND begda <= sy-datum.
          ENDIF.
        ENDIF.
      ENDIF.
    ENDIF.
  ENDIF.

  " 4. Fallback jika masih belum ketemu
  IF lv_req_name_hist IS INITIAL.
    IF lv_qmnam IS NOT INITIAL.
      lv_req_name_hist = lv_qmnam.
    ELSE.
      lv_req_name_hist = 'Requester (User SAP)'.
    ENDIF.
  ENDIF.
ENDIF.

" C. Looping Translasi Nama Timeline
LOOP AT gt_history ASSIGNING FIELD-SYMBOL(<fs_hist>).
  " Status 'Reported' khusus milik Requester Notifikasi
  IF <fs_hist>-status = 'Reported'.
    IF lv_req_name_hist IS NOT INITIAL.
      <fs_hist>-actor = lv_req_name_hist.
    ELSE.
      <fs_hist>-actor = 'Requester (User SAP)'.
    ENDIF.
    CONTINUE.
  ENDIF.

  lv_actor_upper = <fs_hist>-actor.
  TRANSLATE lv_actor_upper TO UPPER CASE.

  " 1. Coba cari apakah 'actor' ini adalah NIK asli yg terdaftar di ZUSER_MAINT atau PA0001
  CLEAR lv_real_name.
  SELECT SINGLE nama_karyawan FROM zuser_maint INTO lv_real_name WHERE nik = <fs_hist>-actor.
  IF lv_real_name IS INITIAL.
    lv_actor_trim = <fs_hist>-actor.
    CONDENSE lv_actor_trim.
    IF lv_actor_trim IS NOT INITIAL AND lv_actor_trim CO '0123456789'.
      lv_pernr_temp = lv_actor_trim.
      CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_pernr_temp IMPORTING output = lv_pernr_temp.
      SELECT SINGLE ename FROM pa0001 INTO lv_real_name WHERE pernr = lv_pernr_temp AND endda >= sy-datum AND begda <= sy-datum.
    ENDIF.
  ENDIF.

  IF sy-subrc = 0 AND lv_real_name IS NOT INITIAL.
    " Jika ada di master data, mutlak pakai nama aslinya
    <fs_hist>-actor = lv_real_name.
  ELSE.
    " 2. Jika tidak ada (Berarti ini SVC_MAINT, AUTO_EMAIL, BASIS, atau kosong)
    IF lv_actor_upper = 'SVC_MAINT' OR lv_actor_upper = 'AUTO_EMAIL' OR lv_actor_upper = 'BASIS' OR lv_actor_upper IS INITIAL.

      CASE <fs_hist>-status.
        WHEN 'Created' OR 'Released'.
          " Yang merilis WO pasti Admin
          <fs_hist>-actor = 'Admin Maintenance'.

        WHEN 'Completed'.
          " Penutupan TECO
          <fs_hist>-actor = 'Sistem / Admin'.

        WHEN OTHERS.
          " Status lainnya (In Progress, On Hold, Pending Review) pasti kerjaan Teknisi
          IF lv_mekanik_name_hist IS NOT INITIAL.
            <fs_hist>-actor = lv_mekanik_name_hist.
          ELSEIF gv_pernr IS NOT INITIAL.
            <fs_hist>-actor = |Teknisi ({ gv_pernr })|.
          ELSE.
            <fs_hist>-actor = 'Teknisi Lapangan'.
          ENDIF.
      ENDCASE.

    ENDIF.
  ENDIF.
ENDLOOP.

SORT gt_history BY sort_date DESCENDING sort_time DESCENDING.
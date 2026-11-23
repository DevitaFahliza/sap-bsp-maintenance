* =================================================================
* LOCAL VARIABLE DECLARATION
* =================================================================
DATA: lv_secure_nik TYPE string,
      lv_role       TYPE string,
      lv_nama_login TYPE string,
      lv_session    TYPE string,
      ls_user_login TYPE zuser_maint.
* =================================================================

lv_session = runtime->session_id.
cl_bsp_server_side_cookie=>get_server_cookie(
  EXPORTING name = 'AUTH_COOKIE' application_name = runtime->application_name application_namespace = runtime->application_namespace username = space session_id = lv_session data_name = 'USER_NIK'
  CHANGING data_value = lv_secure_nik ).

IF lv_secure_nik IS INITIAL.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

" FETCH USER DATA SECURELY TO AVOID MIXING CHATS
SELECT SINGLE * FROM zuser_maint INTO ls_user_login WHERE nik = lv_secure_nik.
lv_role       = ls_user_login-user_role.
lv_nama_login = ls_user_login-nama_karyawan.

" OPEN FOR VIEWER
IF lv_role <> 'ADMINISTRATOR' AND lv_role <> 'VIEWER' AND lv_role <> 'Viewer'.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

* =================================================================
* PROCESS DATA
* =================================================================
DATA: lv_aufnr       TYPE aufnr,
      lv_aufnr_clean TYPE aufnr,
      lv_equnr_raw   TYPE equnr,
      lv_gewrk       TYPE gewrk,
      lv_plant       TYPE werks_d,
      lv_planner_grp TYPE ingrp,
      lv_aufpl       TYPE co_aufpl.

gv_aufnr = request->get_form_field( 'aufnr' ).
gv_mode  = request->get_form_field( 'mode' ).

lv_aufnr_clean = gv_aufnr. CONDENSE lv_aufnr_clean NO-GAPS.
lv_aufnr = gv_aufnr. CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_aufnr IMPORTING output = lv_aufnr.

" 1. Fetch WO Header Data (Date & Equipment)
SELECT SINGLE ktext equnr tplnr werks ingpr gstrs qmnum FROM viaufks INTO (gv_ktext, gv_equnr, gv_tplnr, gv_werks, gv_ingpr, gv_gstrs, gv_qmnum) WHERE aufnr = lv_aufnr.

IF gv_gstrs IS NOT INITIAL AND gv_gstrs <> '00000000'.
  gv_gstrs_html = |{ gv_gstrs(4) }-{ gv_gstrs+4(2) }-{ gv_gstrs+6(2) }|.
ELSE.
  gv_gstrs_html = ''.
ENDIF.

" 2. FETCH WORK CENTER FROM AFIH
SELECT SINGLE gewrk FROM afih INTO lv_gewrk WHERE aufnr = lv_aufnr.
IF sy-subrc = 0 AND lv_gewrk IS NOT INITIAL.
  SELECT SINGLE arbpl FROM crhd INTO gv_arbpl WHERE objty = 'A' AND objid = lv_gewrk.
ENDIF.

SHIFT gv_qmnum LEFT DELETING LEADING '0'.
SHIFT gv_equnr LEFT DELETING LEADING '0'.

" Fetch Field Mechanic NIK from Operation
SELECT SINGLE aufpl FROM afko INTO lv_aufpl WHERE aufnr = lv_aufnr.
IF lv_aufpl IS NOT INITIAL.
  SELECT SINGLE pernr FROM afvc INTO gv_pernr WHERE aufpl = lv_aufpl AND vornr = '0010'.
ENDIF.

* =================================================================
* [LOGIC ASLI MILIKMU] FETCH CREW DARI SAP HR & TENTUKAN PIC
* =================================================================
gv_pic_nik = gv_pernr.
SHIFT gv_pic_nik LEFT DELETING LEADING '0'.

CLEAR gv_wc_members_html.
IF gv_arbpl IS NOT INITIAL.

  TYPES: BEGIN OF ty_hr_link,
           arbpl TYPE crhd-arbpl,
           sobid TYPE hrp1001-sobid,
         END OF ty_hr_link.
  TYPES: BEGIN OF ty_emp_name,
           pernr TYPE pa0001-pernr,
           ename TYPE pa0001-ename,
         END OF ty_emp_name.

  DATA: lt_hr_links TYPE TABLE OF ty_hr_link,
        ls_hr_link  TYPE ty_hr_link,
        lt_names    TYPE TABLE OF ty_emp_name,
        ls_name     TYPE ty_emp_name,
        lt_pernr    TYPE TABLE OF pa0001-pernr,
        lv_emp_id   TYPE pa0001-pernr.

  SELECT c~arbpl, h1~sobid INTO TABLE @lt_hr_links
    FROM crhd AS c
    INNER JOIN hrp1000 AS h0 ON h0~otype = 'A' AND h0~short = c~arbpl
    INNER JOIN hrp1001 AS h1 ON h1~otype = 'A' AND h1~objid = h0~objid
    WHERE c~objty = 'A' AND c~arbpl = @gv_arbpl
      AND h1~sclas = 'P'
      AND h0~begda <= @sy-datum AND h0~endda >= @sy-datum
      AND h1~begda <= @sy-datum AND h1~endda >= @sy-datum.

  IF lt_hr_links IS NOT INITIAL.
    LOOP AT lt_hr_links INTO ls_hr_link.
      lv_emp_id = ls_hr_link-sobid(8).
      APPEND lv_emp_id TO lt_pernr.
    ENDLOOP.
    SORT lt_pernr. DELETE ADJACENT DUPLICATES FROM lt_pernr.

    SELECT pernr, ename INTO TABLE @lt_names FROM pa0001
      FOR ALL ENTRIES IN @lt_pernr
      WHERE pernr = @lt_pernr-table_line
        AND begda <= @sy-datum AND endda >= @sy-datum.
    SORT lt_names BY pernr.

    LOOP AT lt_hr_links INTO ls_hr_link.
      lv_emp_id = ls_hr_link-sobid(8).
      READ TABLE lt_names INTO ls_name WITH KEY pernr = lv_emp_id BINARY SEARCH.
      IF sy-subrc = 0.
        DATA: lv_clean_nik  TYPE string,
              lv_clean_name TYPE string.

        lv_clean_nik = lv_emp_id.
        SHIFT lv_clean_nik LEFT DELETING LEADING '0'.

        " PEMBERSIH GELAR BPK / BAPAK KOCAK
        lv_clean_name = ls_name-ename.
        REPLACE ALL OCCURRENCES OF SUBSTRING 'Bpk ' IN lv_clean_name WITH '' IGNORING CASE.
        REPLACE ALL OCCURRENCES OF SUBSTRING 'Bpk.' IN lv_clean_name WITH '' IGNORING CASE.
        REPLACE ALL OCCURRENCES OF SUBSTRING 'Bapak ' IN lv_clean_name WITH '' IGNORING CASE.
        CONDENSE lv_clean_name.

        IF lv_clean_nik = gv_pic_nik AND gv_pic_nik IS NOT INITIAL.
          gv_wc_members_html = gv_wc_members_html &&
            | <div class="px-3 py-1.5 bg-emerald-50 border border-emerald-300 text-emerald-900 rounded-lg flex items-center gap-2 shadow-xs shrink-0 font-bold text-xs">| &&
            |   <i class="fas fa-user-check text-emerald-600"></i>| &&
            |   <span>{ lv_clean_name } ({ lv_clean_nik })</span>| &&
            |   <span class="bg-emerald-600 text-white text-[9px] px-1.5 py-0.5 rounded-full uppercase tracking-wider font-extrabold ml-1">Duty PIC</span>| &&
            | </div>|.
        ELSE.
          gv_wc_members_html = gv_wc_members_html &&
            | <div class="px-2.5 py-1.5 bg-white border border-slate-200 text-slate-700 rounded-lg flex items-center gap-1.5 shadow-2xs shrink-0 font-semibold text-xs">| &&
            |   <i class="fas fa-user text-slate-400 text-[10px]"></i>| &&
            |   <span>{ lv_clean_name } ({ lv_clean_nik })</span>| &&
            | </div>|.
        ENDIF.
      ENDIF.
    ENDLOOP.
  ENDIF.
ENDIF.

IF gv_wc_members_html IS INITIAL.
  gv_wc_members_html = '<span class="text-slate-400 italic text-xs py-1">No personnel assigned to this Work Center.</span>'.
ENDIF.

* =================================================================
* 3. SUPER COMPLETE TIMELINE: READ STATUS FROM JCDS & AFRU
* =================================================================
CLEAR gt_history.
DATA: ls_hist TYPE ty_history.
DATA: lv_erdat TYPE aufk-erdat, lv_erfzeit TYPE aufk-erfzeit, lv_ernam TYPE aufk-ernam, lv_idat2 TYPE aufk-idat2, lv_objnr TYPE aufk-objnr.

DATA: lv_qmnum_sap  TYPE qmnum,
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
    ls_hist-title       = 'Notification Created'.
    ls_hist-status      = 'Reported'.
    ls_hist-actor       = lv_qmnam.
    ls_hist-note        = 'Initial breakdown request / report successfully recorded in the system.'.
    ls_hist-datetime    = |{ lv_qmdat+6(2) }.{ lv_qmdat+4(2) }.{ lv_qmdat(4) } { lv_mzeit(2) }:{ lv_mzeit+2(2) }|.
    ls_hist-icon        = 'fa-bell'.
    ls_hist-icon_class  = 'text-purple-500'.
    ls_hist-badge_class = 'bg-purple-50 text-purple-600 border-purple-200'.
    APPEND ls_hist TO gt_history.
  ENDIF.
ENDIF.

SELECT SINGLE erdat erfzeit ernam idat2 objnr FROM aufk INTO (lv_erdat, lv_erfzeit, lv_ernam, lv_idat2, lv_objnr) WHERE aufnr = lv_aufnr_clean.

IF sy-subrc = 0.
  ls_hist-sort_date   = lv_erdat.
  ls_hist-sort_time   = lv_erfzeit.
  ls_hist-title       = 'Work Order Created'.
  ls_hist-status      = 'Created'.
  ls_hist-actor       = lv_ernam.
  ls_hist-note        = 'Work Order document successfully generated in SAP system.'.
  ls_hist-datetime    = |{ lv_erdat+6(2) }.{ lv_erdat+4(2) }.{ lv_erdat(4) } { lv_erfzeit(2) }:{ lv_erfzeit+2(2) }|.
  ls_hist-icon        = 'fa-file-medical'.
  ls_hist-icon_class  = 'text-slate-500'.
  ls_hist-badge_class = 'bg-slate-100 text-slate-600 border-slate-300'.
  APPEND ls_hist TO gt_history.
ENDIF.

DATA: lv_rel_date TYPE datum, lv_rel_time TYPE uzeit, lv_rel_actor TYPE sy-uname.
SELECT SINGLE udate utime usnam FROM jcds INTO (lv_rel_date, lv_rel_time, lv_rel_actor) WHERE objnr = lv_objnr AND stat = 'I0002' AND inact = space.
IF sy-subrc = 0.
  CLEAR ls_hist.
  ls_hist-sort_date   = lv_rel_date.
  ls_hist-sort_time   = lv_rel_time.
  ls_hist-title       = 'Work Order Released'.
  ls_hist-status      = 'Released'.
  ls_hist-actor       = lv_rel_actor.
  ls_hist-note        = 'Work Order has been released and is ready to be executed by the maintenance team.'.
  ls_hist-datetime    = |{ lv_rel_date+6(2) }.{ lv_rel_date+4(2) }.{ lv_rel_date(4) } { lv_rel_time(2) }:{ lv_rel_time+2(2) }|.
  ls_hist-icon        = 'fa-rocket'.
  ls_hist-icon_class  = 'text-blue-500'.
  ls_hist-badge_class = 'bg-blue-50 text-blue-600 border-blue-200'.
  APPEND ls_hist TO gt_history.
ENDIF.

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
       ls_hist-title       = 'Job Delayed'.
       ls_hist-note        = |Job temporarily stopped. Status: { lv_txt30 }|.
       ls_hist-icon        = 'fa-pause-circle'.
       ls_hist-icon_class  = 'text-rose-500'.
       ls_hist-badge_class = 'bg-rose-50 text-rose-600 border-rose-200'.
    ELSE.
       ls_hist-title       = 'Status Updated'.
       ls_hist-note        = |User status change from the field to: { lv_txt30 }|.
       ls_hist-icon        = 'fa-info-circle'.
       ls_hist-icon_class  = 'text-indigo-500'.
       ls_hist-badge_class = 'bg-indigo-50 text-indigo-600 border-indigo-200'.
    ENDIF.
    APPEND ls_hist TO gt_history.
  ENDIF.
ENDLOOP.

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

    IF ls_afru-aueru = 'X' OR lv_catatan CS 'COMPLETED' OR lv_catatan CS 'SELESAI'.
      ls_hist-title       = 'Completion Request'.
      ls_hist-status      = 'Pending Review'.
      ls_hist-note        =
        |Mechanic requested completion with note: "{ ls_afru-ltxa1 }"|.
      ls_hist-icon        = 'fa-flag-checkered'.
      ls_hist-icon_class  = 'text-amber-500'.
      ls_hist-badge_class = 'bg-amber-50 text-amber-600 border-amber-200'.
    ELSEIF lv_catatan CS 'HOLD' OR lv_catatan CS 'ON_HOLD'
        OR lv_catatan CS 'TUNDA' OR lv_catatan CS 'MENUNGGU'
        OR lv_catatan CS 'TUNGGU' OR lv_catatan CS 'SPAREPART'
        OR lv_catatan CS 'SPARE PART' OR lv_catatan CS 'SPARE'
        OR lv_catatan CS 'PENDING'.
      ls_hist-title       = 'On Hold'.
      ls_hist-status      = 'On Hold'.
      IF ls_afru-ltxa1 IS NOT INITIAL.
        ls_hist-note      = |Mechanic work update: "{ ls_afru-ltxa1 }"|.
      ELSE.
        ls_hist-note      = 'Mechanic delayed work (On Hold).'.
      ENDIF.
      ls_hist-icon        = 'fa-pause-circle'.
      ls_hist-icon_class  = 'text-amber-500'.
      ls_hist-badge_class = 'bg-amber-50 text-amber-700 border-amber-200'.
    ELSE.
      ls_hist-title       = 'In Progress'.
      ls_hist-status      = 'In Progress'.
      IF ls_afru-ltxa1 IS NOT INITIAL.
        ls_hist-note      = |Mechanic work update: "{ ls_afru-ltxa1 }"|.
      ELSE.
        ls_hist-note      =
          'Mechanic started repair actions in the field.'.
      ENDIF.
      ls_hist-icon        = 'fa-tools'.
      ls_hist-icon_class  = 'text-blue-500'.
      ls_hist-badge_class = 'bg-blue-50 text-blue-600 border-blue-200'.
    ENDIF.

    APPEND ls_hist TO gt_history.
  ENDIF.
ENDLOOP.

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
    lv_teco_actor = 'Maintenance Admin'.
    IF lv_teco_date IS INITIAL OR lv_teco_date = '00000000'. lv_teco_date = sy-datum. ENDIF.
  ENDIF.

  CLEAR ls_hist.
  ls_hist-sort_date   = '99991231'.
  ls_hist-sort_time   = '235959'.
  ls_hist-title       = 'Job Verified'.
  ls_hist-status      = 'Completed'.
  ls_hist-actor       = lv_teco_actor.
  ls_hist-note        = 'Technical Completion (TECO) approved. Work Order officially closed.'.
  ls_hist-datetime    = |{ lv_teco_date+6(2) }.{ lv_teco_date+4(2) }.{ lv_teco_date(4) } { lv_teco_time(2) }:{ lv_teco_time+2(2) }|.
  ls_hist-icon        = 'fa-check-circle'.
  ls_hist-icon_class  = 'text-emerald-500'.
  ls_hist-badge_class = 'bg-emerald-50 text-emerald-600 border-emerald-200'.
  APPEND ls_hist TO gt_history.
ENDIF.

* =================================================================
* 4. REPLACE BACKGROUND USER NAME (SVC_MAINT / AUTO_EMAIL / BASIS)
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

" A. Fetch Actual Mechanic Name from Master Data
IF gv_pernr IS NOT INITIAL.
  SELECT SINGLE nama_karyawan FROM zuser_maint INTO lv_mekanik_name_hist WHERE nik = gv_pernr.
  IF lv_mekanik_name_hist IS INITIAL.
    lv_pernr_temp = gv_pernr.
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_pernr_temp IMPORTING output = lv_pernr_temp.
    SELECT SINGLE ename FROM pa0001 INTO lv_mekanik_name_hist WHERE pernr = lv_pernr_temp AND endda >= sy-datum AND begda <= sy-datum.
  ENDIF.
ENDIF.

" B. Fetch Actual Requester Full Name (Notification Reporter)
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
      lv_req_name_hist = 'Requester (SAP User)'.
    ENDIF.
  ENDIF.
ENDIF.

" C. Timeline Name Translation Looping
LOOP AT gt_history ASSIGNING FIELD-SYMBOL(<fs_hist>).
  " Status 'Reported' khusus milik Requester Notifikasi
  IF <fs_hist>-status = 'Reported'.
    IF lv_req_name_hist IS NOT INITIAL.
      <fs_hist>-actor = lv_req_name_hist.
    ELSE.
      <fs_hist>-actor = 'Requester (SAP User)'.
    ENDIF.
    CONTINUE.
  ENDIF.

  lv_actor_upper = <fs_hist>-actor.
  TRANSLATE lv_actor_upper TO UPPER CASE.

  " 1. Try to find if this 'actor' is an actual NIK registered in ZUSER_MAINT or PA0001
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

  IF lv_real_name IS NOT INITIAL.
    " If exists in master data, absolutely use the actual name
    <fs_hist>-actor = lv_real_name.
  ELSE.
    " 2. If it doesn't exist (Means it's SVC_MAINT, AUTO_EMAIL, BASIS, or empty)
    IF lv_actor_upper = 'SVC_MAINT' OR lv_actor_upper = 'AUTO_EMAIL' OR lv_actor_upper = 'BASIS' OR lv_actor_upper IS INITIAL.

      CASE <fs_hist>-status.
        WHEN 'Created' OR 'Released'.
          " The one who releases WO must be Admin
          <fs_hist>-actor = 'Maintenance Admin'.

        WHEN 'Completed'.
          " TECO Closure
          <fs_hist>-actor = 'System / Admin'.

        WHEN OTHERS.
          " Other statuses (In Progress, On Hold, Pending Review) must be Mechanic's job
          IF lv_mekanik_name_hist IS NOT INITIAL.
            <fs_hist>-actor = lv_mekanik_name_hist.
          ELSEIF gv_pernr IS NOT INITIAL.
            <fs_hist>-actor = |Mechanic ({ gv_pernr })|.
          ELSE.
            <fs_hist>-actor = 'Field Mechanic'.
          ENDIF.
      ENDCASE.

    ENDIF.
  ENDIF.
ENDLOOP.

SORT gt_history BY sort_date DESCENDING sort_time DESCENDING.

* =================================================================
* 4. READ CHAT DATA FROM ZWO_CHAT TABLE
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
  ls_chat_ui-aufnr   = ls_chat_db-aufnr.
  ls_chat_ui-sender  = ls_chat_db-sender.
  ls_chat_ui-role    = ls_chat_db-role.
  ls_chat_ui-message = ls_chat_db-message.
  ls_chat_ui-time_fmt = |{ ls_chat_db-timestamp+6(2) }.{ ls_chat_db-timestamp+4(2) }.{ ls_chat_db-timestamp(4) } { ls_chat_db-timestamp+8(2) }:{ ls_chat_db-timestamp+10(2) }|.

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
* 5. READ PROCEDURE RESULTS & CHECKLIST DATA (PREVENTIVE Z002)
* =================================================================
CLEAR: gv_proc_name, gt_proc_results.
DATA: lv_proc_id_admin TYPE char10.

SELECT SINGLE proc_id INTO lv_proc_id_admin FROM zpm_wo_map WHERE aufnr = lv_aufnr.

IF lv_proc_id_admin IS NOT INITIAL.
  SELECT SINGLE proc_name INTO gv_proc_name FROM zpm_proc_hdr WHERE proc_id = lv_proc_id_admin.

  DATA: lt_proc_dtl_admin TYPE TABLE OF zpm_proc_dtl,
        ls_proc_dtl_admin TYPE zpm_proc_dtl,
        ls_proc_ans_admin TYPE zpm_proc_ans,
        ls_proc_res       TYPE ty_proc_result,
        lv_last_section   TYPE string VALUE '',
        lv_cur_section_nm TYPE string.

  " Sort by section first, then task_id
  SELECT * INTO TABLE lt_proc_dtl_admin FROM zpm_proc_dtl
    WHERE proc_id = lv_proc_id_admin
    ORDER BY section_nm ASCENDING task_id ASCENDING.

  DATA: lv_sec_idx TYPE i VALUE 0.

  LOOP AT lt_proc_dtl_admin INTO ls_proc_dtl_admin.
    CLEAR: ls_proc_ans_admin, ls_proc_res.

    " If section is empty, default to 'General Steps'
    IF ls_proc_dtl_admin-section_nm IS INITIAL.
      lv_cur_section_nm = 'General Steps'.
    ELSE.
      lv_cur_section_nm = ls_proc_dtl_admin-section_nm.
    ENDIF.

    ls_proc_res-section_nm = lv_cur_section_nm.
    ls_proc_res-task_label = ls_proc_dtl_admin-task_label.
    ls_proc_res-task_type  = ls_proc_dtl_admin-task_type.
    ls_proc_res-options    = ls_proc_dtl_admin-options.

    " Accordion Grouping Logic (is_first_in_section)
    IF lv_cur_section_nm <> lv_last_section.
      ls_proc_res-is_first_in_section = abap_true.
      lv_last_section = lv_cur_section_nm.
      lv_sec_idx = lv_sec_idx + 1.

      DATA: lv_count_in_sec TYPE i VALUE 0,
            ls_dtl_count    TYPE zpm_proc_dtl,
            lv_sec_compare  TYPE string.

      LOOP AT lt_proc_dtl_admin INTO ls_dtl_count.
        IF ls_dtl_count-section_nm IS INITIAL.
          lv_sec_compare = 'General Steps'.
        ELSE.
          lv_sec_compare = ls_dtl_count-section_nm.
        ENDIF.

        IF lv_sec_compare = lv_cur_section_nm.
          lv_count_in_sec = lv_count_in_sec + 1.
        ENDIF.
      ENDLOOP.
      ls_proc_res-section_count = lv_count_in_sec.
    ELSE.
      ls_proc_res-is_first_in_section = abap_false.
    ENDIF.

    ls_proc_res-section_idx = lv_sec_idx.

    " Fetch answer from mechanic (if any)
    SELECT SINGLE * INTO ls_proc_ans_admin FROM zpm_proc_ans
      WHERE aufnr   = lv_aufnr
        AND proc_id = lv_proc_id_admin
        AND item_no = ls_proc_dtl_admin-task_id.

    IF sy-subrc = 0 AND ls_proc_ans_admin-answer IS NOT INITIAL.
      ls_proc_res-answer_raw  = ls_proc_ans_admin-answer.
      ls_proc_res-uploader    = ls_proc_ans_admin-uploader.
      ls_proc_res-timestamp   = ls_proc_ans_admin-timestamp.

      " === NEW FIELD MAPPING ===
      ls_proc_res-answer      = ls_proc_ans_admin-answer.
      ls_proc_res-note        = ls_proc_ans_admin-note.
      ls_proc_res-photo_b64   = ls_proc_ans_admin-photo_b64.
      ls_proc_res-is_followup = ls_proc_ans_admin-is_followup.
    ELSE.
      ls_proc_res-answer      = '-'.
      ls_proc_res-answer_raw  = ''.
    ENDIF.

    APPEND ls_proc_res TO gt_proc_results.
  ENDLOOP.
ENDIF.

* =================================================================
* 6. READ PREVENTIVE AUTOMATION RECURRENCE CYCLE DETAILS
* =================================================================
DATA: lv_json_rec     TYPE string,
      lv_temp_rec     TYPE string,
      lv_upper_type   TYPE string,
      lv_days_rec     TYPE string,
      lv_date_rec     TYPE string,
      lv_order_rec    TYPE string,
      lv_day_rec      TYPE string,
      gv_rec_interval TYPE string.

CLEAR: gv_has_rec, gv_rec_interval, gv_rec_details, gs_wo_rec.

SELECT SINGLE * FROM zpm_wo_rec INTO gs_wo_rec WHERE aufnr = lv_aufnr_clean.
IF sy-subrc = 0.
  gv_has_rec = 'X'.
  lv_json_rec = gs_wo_rec-rec_config.

  IF lv_json_rec CS '"interval"'.
    FIND REGEX '"interval"\s*:\s*(\d+)' IN lv_json_rec SUBMATCHES lv_temp_rec.
    IF sy-subrc = 0.
      gv_rec_interval = lv_temp_rec.
    ENDIF.
  ENDIF.

  IF gv_rec_interval IS INITIAL.
    gv_rec_interval = '1'.
  ENDIF.

  CONDENSE gv_rec_interval NO-GAPS.

  lv_upper_type = gs_wo_rec-rec_type.
  TRANSLATE lv_upper_type TO UPPER CASE.

  " =========================================================================
  " JURUS PENERJEMAH ANGKA HARI MENJADI NAMA HARI INDONESIA + FIX SPASI
  " =========================================================================
  IF lv_upper_type = 'DAILY'.
    CONCATENATE 'Setiap' gv_rec_interval 'Hari sekali' INTO gv_rec_details SEPARATED BY space.

  ELSEIF lv_upper_type = 'WEEKLY'.
    IF lv_json_rec CS '"days"'.
      FIND REGEX '"days"\s*:\s*\[([^\]]+)\]' IN lv_json_rec SUBMATCHES lv_days_rec.
      REPLACE ALL OCCURRENCES OF '"' IN lv_days_rec WITH ''.

      " Ganti kode angka penanggalan internal SAP menjadi nama hari text
      REPLACE ALL OCCURRENCES OF '1' IN lv_days_rec WITH 'Senin'.
      REPLACE ALL OCCURRENCES OF '2' IN lv_days_rec WITH 'Selasa'.
      REPLACE ALL OCCURRENCES OF '3' IN lv_days_rec WITH 'Rabu'.
      REPLACE ALL OCCURRENCES OF '4' IN lv_days_rec WITH 'Kamis'.
      REPLACE ALL OCCURRENCES OF '5' IN lv_days_rec WITH 'Jumat'.
      REPLACE ALL OCCURRENCES OF '6' IN lv_days_rec WITH 'Sabtu'.
      REPLACE ALL OCCURRENCES OF '7' IN lv_days_rec WITH 'Minggu'.
      REPLACE ALL OCCURRENCES OF '0' IN lv_days_rec WITH 'Minggu'.
      CONDENSE lv_days_rec.
    ENDIF.

    IF lv_days_rec IS NOT INITIAL.
      CONCATENATE 'Setiap' gv_rec_interval 'Minggu pada hari:' lv_days_rec INTO gv_rec_details SEPARATED BY space.
    ELSE.
      CONCATENATE 'Setiap' gv_rec_interval 'Minggu sekali' INTO gv_rec_details SEPARATED BY space.
    ENDIF.

  ELSEIF lv_upper_type = 'MONTHLY BY DATE'.
    IF lv_json_rec CS '"date"'.
      FIND REGEX '"date"\s*:\s*"?([^",}]+)"?' IN lv_json_rec SUBMATCHES lv_date_rec.
      REPLACE ALL OCCURRENCES OF '"' IN lv_date_rec WITH ''.
      CONDENSE lv_date_rec NO-GAPS.
    ENDIF.
    CONCATENATE 'Setiap' gv_rec_interval 'Bulan pada Tanggal:' lv_date_rec INTO gv_rec_details SEPARATED BY space.

  ELSEIF lv_upper_type = 'MONTHLY BY WEEKDAY'.
    IF lv_json_rec CS '"order"'.
      FIND REGEX '"order"\s*:\s*"?([^",}]+)"?' IN lv_json_rec SUBMATCHES lv_order_rec.
      REPLACE ALL OCCURRENCES OF '"' IN lv_order_rec WITH ''.
      CONDENSE lv_order_rec NO-GAPS.
    ENDIF.
    IF lv_json_rec CS '"day"'.
      FIND REGEX '"day"\s*:\s*"?([^",}]+)"?' IN lv_json_rec SUBMATCHES lv_day_rec.
      REPLACE ALL OCCURRENCES OF '"' IN lv_day_rec WITH ''.
      TRANSLATE lv_day_rec TO UPPER CASE.
      CASE lv_day_rec.
        WHEN 'MONDAY'.    lv_day_rec = 'Senin'.
        WHEN 'TUESDAY'.   lv_day_rec = 'Selasa'.
        WHEN 'WEDNESDAY'. lv_day_rec = 'Rabu'.
        WHEN 'THURSDAY'.  lv_day_rec = 'Kamis'.
        WHEN 'FRIDAY'.    lv_day_rec = 'Jumat'.
        WHEN 'SATURDAY'.  lv_day_rec = 'Sabtu'.
        WHEN 'SUNDAY'.    lv_day_rec = 'Minggu'.
      ENDCASE.
    ENDIF.
    CONCATENATE 'Setiap' gv_rec_interval 'Bulan pada hari' lv_day_rec 'ke-' lv_order_rec INTO gv_rec_details SEPARATED BY space.

  ELSEIF lv_upper_type = 'YEARLY'.
    CONCATENATE 'Setiap' gv_rec_interval 'Tahun sekali' INTO gv_rec_details SEPARATED BY space.
  ELSE.
    gv_rec_details = gs_wo_rec-rec_type.
  ENDIF.
ENDIF.

* =================================================================

* =================================================================
* 6. FETCH PURCHASE REQUISITION (PR) & PO TRACKING DATA FOR THIS WO
* =================================================================
CLEAR: gv_has_pr, gv_pr_card_html, gv_pr_num.

TYPES: BEGIN OF ty_wo_pr_comp,
         rspos TYPE resb-rspos,
         matnr TYPE resb-matnr,
         potx1 TYPE resb-potx1,
         bdmng TYPE resb-bdmng,
         meins TYPE resb-meins,
         saknr TYPE resb-saknr,
         banfn TYPE resb-banfn,
         bnfpo TYPE resb-bnfpo,
       END OF ty_wo_pr_comp.
DATA: lt_wo_pr_comp TYPE TABLE OF ty_wo_pr_comp,
      ls_wo_pr_comp TYPE ty_wo_pr_comp.

" 1. Cari komponen / spare part dari RESB
SELECT rspos, matnr, potx1, bdmng, meins, saknr, banfn, bnfpo
  FROM resb
  INTO CORRESPONDING FIELDS OF TABLE @lt_wo_pr_comp
  WHERE aufnr = @lv_aufnr_clean
    AND xloek = @space.

" 2. Jika di RESB banfn masih kosong atau tidak ada komponen, cek EBKN
IF lt_wo_pr_comp IS INITIAL.
  TYPES: BEGIN OF ty_wo_ebkn_item,
           banfn TYPE ebkn-banfn,
           bnfpo TYPE ebkn-bnfpo,
         END OF ty_wo_ebkn_item.
  DATA: lt_wo_ebkn_list TYPE TABLE OF ty_wo_ebkn_item,
        ls_wo_ebkn_item TYPE ty_wo_ebkn_item.

  SELECT banfn, bnfpo
    FROM ebkn
    INTO CORRESPONDING FIELDS OF TABLE @lt_wo_ebkn_list
    WHERE aufnr = @lv_aufnr_clean
      AND loekz = @space.

  LOOP AT lt_wo_ebkn_list INTO ls_wo_ebkn_item.
    CLEAR ls_wo_pr_comp.
    ls_wo_pr_comp-banfn = ls_wo_ebkn_item-banfn.
    ls_wo_pr_comp-bnfpo = ls_wo_ebkn_item-bnfpo.
    APPEND ls_wo_pr_comp TO lt_wo_pr_comp.
  ENDLOOP.
ELSE.
  " Lengkapi banfn yang mungkin kosong dari EBKN
  LOOP AT lt_wo_pr_comp ASSIGNING FIELD-SYMBOL(<fs_pr_c>).
    IF <fs_pr_c>-banfn IS INITIAL.
      SELECT SINGLE banfn, bnfpo
        FROM ebkn
        INTO (@<fs_pr_c>-banfn, @<fs_pr_c>-bnfpo)
        WHERE aufnr = @lv_aufnr_clean
          AND loekz = @space.
    ENDIF.
  ENDLOOP.
ENDIF.

" Hapus baris yang sama sekali tidak memiliki PR
DELETE lt_wo_pr_comp WHERE banfn IS INITIAL.

IF lt_wo_pr_comp IS NOT INITIAL.
  gv_has_pr = 'X'.

  READ TABLE lt_wo_pr_comp INTO ls_wo_pr_comp INDEX 1.

  DATA: lv_pr_clean TYPE string,
        lv_pr_item_clean TYPE string.
  lv_pr_clean = ls_wo_pr_comp-banfn.
  SHIFT lv_pr_clean LEFT DELETING LEADING '0'.
  gv_pr_num = lv_pr_clean.

  lv_pr_item_clean = ls_wo_pr_comp-bnfpo.
  SHIFT lv_pr_item_clean LEFT DELETING LEADING '0'.

  " Ambil detail dari EBAN
  DATA: lv_pr_txz01 TYPE eban-txz01,
        lv_pr_menge TYPE eban-menge,
        lv_pr_meins TYPE eban-meins,
        lv_pr_badat TYPE eban-badat,
        lv_pr_preis TYPE eban-preis,
        lv_pr_waers TYPE eban-waers,
        lv_pr_ebeln TYPE eban-ebeln,
        lv_pr_ebelp TYPE eban-ebelp,
        lv_pr_ernam TYPE eban-ernam.

  CLEAR: lv_pr_txz01, lv_pr_menge, lv_pr_meins, lv_pr_badat,
         lv_pr_preis, lv_pr_waers, lv_pr_ebeln, lv_pr_ebelp,
         lv_pr_ernam.

  SELECT SINGLE txz01, menge, meins, badat, preis, waers, ebeln,
                ebelp, ernam
    FROM eban
    INTO (@lv_pr_txz01, @lv_pr_menge, @lv_pr_meins, @lv_pr_badat,
          @lv_pr_preis, @lv_pr_waers, @lv_pr_ebeln, @lv_pr_ebelp,
          @lv_pr_ernam)
    WHERE banfn = @ls_wo_pr_comp-banfn
      AND bnfpo = @ls_wo_pr_comp-bnfpo.

  IF lv_pr_txz01 IS INITIAL.
    lv_pr_txz01 = ls_wo_pr_comp-potx1.
  ENDIF.
  IF lv_pr_menge <= 0.
    lv_pr_menge = ls_wo_pr_comp-bdmng.
  ENDIF.
  IF lv_pr_meins IS INITIAL.
    lv_pr_meins = ls_wo_pr_comp-meins.
  ENDIF.

  " Format Qty & Unit
  DATA: lv_qty_str TYPE string.
  lv_qty_str = lv_pr_menge.
  CONDENSE lv_qty_str NO-GAPS.
  IF lv_qty_str CS '.' OR lv_qty_str CS ','.
    SHIFT lv_qty_str RIGHT DELETING TRAILING '0'.
    SHIFT lv_qty_str RIGHT DELETING TRAILING '.'.
    SHIFT lv_qty_str RIGHT DELETING TRAILING ','.
    CONDENSE lv_qty_str NO-GAPS.
  ENDIF.

  CALL FUNCTION 'CONVERSION_EXIT_CUNIT_OUTPUT'
    EXPORTING input  = lv_pr_meins
    IMPORTING output = lv_pr_meins
    EXCEPTIONS OTHERS = 1.

  DATA: lv_pr_date_disp TYPE string.
  IF lv_pr_badat IS NOT INITIAL AND lv_pr_badat <> '00000000'.
    lv_pr_date_disp =
      |{ lv_pr_badat+6(2) }.{ lv_pr_badat+4(2) }.{ lv_pr_badat(4) }|.
  ELSE.
    lv_pr_date_disp = '-'.
  ENDIF.

  " Fetch Foto Dokumentasi & Catatan dari ZWO_PHOTO
  DATA: lt_pr_photos     TYPE TABLE OF zwo_photo,
        ls_pr_photo      TYPE zwo_photo,
        lv_pr_photo_1    TYPE string,
        lv_pr_photo_2    TYPE string,
        lv_pr_photo_note TYPE string.

  CLEAR: lt_pr_photos, ls_pr_photo, lv_pr_photo_1, lv_pr_photo_2,
         lv_pr_photo_note.

  " 1. Cari via aufnr dan rspos komponen
  SELECT * FROM zwo_photo
    INTO TABLE lt_pr_photos
    WHERE aufnr = lv_aufnr
      AND rspos = ls_wo_pr_comp-rspos.

  IF lt_pr_photos IS INITIAL AND lv_aufnr_clean <> lv_aufnr.
    SELECT * FROM zwo_photo
      INTO TABLE lt_pr_photos
      WHERE aufnr = lv_aufnr_clean
        AND rspos = ls_wo_pr_comp-rspos.
  ENDIF.

  " 2. Fallback: cari foto pada WO jika rspos tidak spesifik
  IF lt_pr_photos IS INITIAL.
    SELECT * FROM zwo_photo
      INTO TABLE lt_pr_photos
      WHERE aufnr = lv_aufnr.
    IF lt_pr_photos IS INITIAL AND lv_aufnr_clean <> lv_aufnr.
      SELECT * FROM zwo_photo
        INTO TABLE lt_pr_photos
        WHERE aufnr = lv_aufnr_clean.
    ENDIF.
  ENDIF.

  " 3. Fallback: cek ke nomor notifikasi jika linked
  IF lt_pr_photos IS INITIAL AND gv_qmnum IS NOT INITIAL.
    SELECT * FROM zwo_photo
      INTO TABLE lt_pr_photos
      WHERE aufnr = gv_qmnum.
  ENDIF.

  DELETE lt_pr_photos WHERE photo_b64 IS INITIAL.

  LOOP AT lt_pr_photos INTO ls_pr_photo.
    IF ls_pr_photo-photo_id = '01' OR ls_pr_photo-photo_id IS INITIAL.
      IF lv_pr_photo_1 IS INITIAL.
        lv_pr_photo_1 = ls_pr_photo-photo_b64.
        IF ls_pr_photo-photo_note IS NOT INITIAL.
          lv_pr_photo_note = ls_pr_photo-photo_note.
        ENDIF.
      ELSEIF lv_pr_photo_2 IS INITIAL.
        lv_pr_photo_2 = ls_pr_photo-photo_b64.
      ENDIF.
    ELSEIF ls_pr_photo-photo_id = '02'.
      lv_pr_photo_2 = ls_pr_photo-photo_b64.
      IF lv_pr_photo_note IS INITIAL
        AND ls_pr_photo-photo_note IS NOT INITIAL.
        lv_pr_photo_note = ls_pr_photo-photo_note.
      ENDIF.
    ENDIF.
  ENDLOOP.

  DATA: lv_pr_photos_html TYPE string.
  CLEAR lv_pr_photos_html.

  IF lv_pr_photo_1 IS NOT INITIAL OR lv_pr_photo_2 IS NOT INITIAL.
    lv_pr_photos_html =
      |<div class="mt-3 pt-3 border-t border-slate-200/70">| &&
      |  <div class="flex items-center justify-between mb-2">| &&
      |    <span class="text-[10px] font-extrabold text-slate-600 | &&
      |uppercase tracking-wider flex items-center gap-1.5">| &&
      |      <i class="fas fa-camera text-blue-600"></i>| &&
      |Foto Fisik Spare Part</span>| &&
      |    <span class="text-[9px] text-slate-400 font-medium">| &&
      |Klik perbesar</span>| &&
      |  </div>| &&
      |  <div class="grid grid-cols-2 gap-2">|.

    IF lv_pr_photo_1 IS NOT INITIAL.
      lv_pr_photos_html = lv_pr_photos_html &&
        |    <div class="relative group rounded-xl overflow-hidden | &&
        |border border-slate-200 bg-slate-100 shadow-2xs aspect-video | &&
        |cursor-pointer" onclick="openImagePreview(this.querySelector| &&
        |('img').src)">| &&
        |      <img src="data:image/jpeg;base64,{ lv_pr_photo_1 }" | &&
        |class="w-full h-full object-cover group-hover:scale-105 | &&
        |transition-transform duration-200" alt="Foto Spare Part 1">| &&
        |      <div class="absolute inset-0 bg-black/20 opacity-0 | &&
        |group-hover:opacity-100 transition-opacity flex items-center | &&
        |justify-center text-white text-[11px] font-bold gap-1">| &&
        |        <i class="fas fa-search-plus text-xs"></i>| &&
        |      </div>| &&
        |    </div>|.
    ENDIF.

    IF lv_pr_photo_2 IS NOT INITIAL.
      lv_pr_photos_html = lv_pr_photos_html &&
        |    <div class="relative group rounded-xl overflow-hidden | &&
        |border border-slate-200 bg-slate-100 shadow-2xs aspect-video | &&
        |cursor-pointer" onclick="openImagePreview(this.querySelector| &&
        |('img').src)">| &&
        |      <img src="data:image/jpeg;base64,{ lv_pr_photo_2 }" | &&
        |class="w-full h-full object-cover group-hover:scale-105 | &&
        |transition-transform duration-200" alt="Foto Spare Part 2">| &&
        |      <div class="absolute inset-0 bg-black/20 opacity-0 | &&
        |group-hover:opacity-100 transition-opacity flex items-center | &&
        |justify-center text-white text-[11px] font-bold gap-1">| &&
        |        <i class="fas fa-search-plus text-xs"></i>| &&
        |      </div>| &&
        |    </div>|.
    ENDIF.

    lv_pr_photos_html = lv_pr_photos_html && |  </div>|.

    IF lv_pr_photo_note IS NOT INITIAL.
      DATA: lv_esc_note TYPE string.
      lv_esc_note = lv_pr_photo_note.
      REPLACE ALL OCCURRENCES OF `'` IN lv_esc_note WITH `&#39;`.
      REPLACE ALL OCCURRENCES OF `"` IN lv_esc_note WITH `&quot;`.
      CONDENSE lv_esc_note.

      lv_pr_photos_html = lv_pr_photos_html &&
        |  <div class="mt-2 p-2 bg-amber-50/80 border | &&
        |border-amber-200/70 rounded-lg text-[10px] text-amber-900 | &&
        |leading-snug">| &&
        |    <span class="font-bold mr-1"><i class="fas | &&
        |fa-comment-dots text-amber-600 mr-1"></i>Catatan:</span>| &&
        |{ lv_esc_note }| &&
        |  </div>|.
    ENDIF.

    lv_pr_photos_html = lv_pr_photos_html && |</div>|.
  ENDIF.

  " Ambil Detail PO jika sudah terbentuk di EBAN
  DATA: lv_po_clean     TYPE string,
        lv_po_date      TYPE ekko-aedat,
        lv_po_date_disp TYPE string,
        lv_po_buyer     TYPE ekko-ernam,
        lv_po_lifnr     TYPE ekko-lifnr,
        lv_po_vendor    TYPE string.

  CLEAR: lv_po_clean, lv_po_date, lv_po_date_disp, lv_po_buyer,
         lv_po_lifnr, lv_po_vendor.

  IF lv_pr_ebeln IS NOT INITIAL.
    lv_po_clean = lv_pr_ebeln.
    SHIFT lv_po_clean LEFT DELETING LEADING '0'.

    SELECT SINGLE aedat, ernam, lifnr
      FROM ekko
      INTO (@lv_po_date, @lv_po_buyer, @lv_po_lifnr)
      WHERE ebeln = @lv_pr_ebeln.

    IF lv_po_date IS NOT INITIAL AND lv_po_date <> '00000000'.
      lv_po_date_disp =
        |{ lv_po_date+6(2) }.{ lv_po_date+4(2) }.{ lv_po_date(4) }|.
    ELSE.
      lv_po_date_disp = '-'.
    ENDIF.

    IF lv_po_lifnr IS NOT INITIAL.
      SELECT SINGLE name1 FROM lfa1 INTO @lv_po_vendor
        WHERE lifnr = @lv_po_lifnr.
    ENDIF.
    IF lv_po_vendor IS INITIAL.
      lv_po_vendor = lv_po_lifnr.
      SHIFT lv_po_vendor LEFT DELETING LEADING '0'.
    ENDIF.
  ENDIF.

  " Cek Penerimaan Barang (Goods Receipt / GR di EKBE)
  DATA: lv_gr_belnr      TYPE ekbe-belnr,
        lv_gr_budat      TYPE ekbe-budat,
        lv_gr_budat_disp TYPE string,
        lv_gr_bwart      TYPE ekbe-bwart,
        lv_gr_clean      TYPE string.

  CLEAR: lv_gr_belnr, lv_gr_budat, lv_gr_budat_disp,
         lv_gr_bwart, lv_gr_clean.

  IF lv_pr_ebeln IS NOT INITIAL.
    SELECT SINGLE belnr, budat, bwart
      FROM ekbe
      INTO (@lv_gr_belnr, @lv_gr_budat, @lv_gr_bwart)
      WHERE ebeln = @lv_pr_ebeln
        AND vgabe = '1'.

    IF lv_gr_belnr IS NOT INITIAL.
      lv_gr_clean = lv_gr_belnr.
      SHIFT lv_gr_clean LEFT DELETING LEADING '0'.
      IF lv_gr_budat IS NOT INITIAL AND lv_gr_budat <> '00000000'.
        lv_gr_budat_disp =
          |{ lv_gr_budat+6(2) }.{ lv_gr_budat+4(2) }.{ lv_gr_budat(4) }|.
      ELSE.
        lv_gr_budat_disp = '-'.
      ENDIF.
    ENDIF.
  ENDIF.

  DATA: lv_stage_badge TYPE string,
        lv_step1_icon  TYPE string,
        lv_step1_cls   TYPE string,
        lv_step2_icon  TYPE string,
        lv_step2_cls   TYPE string,
        lv_step2_title TYPE string,
        lv_step2_desc  TYPE string,
        lv_step3_icon  TYPE string,
        lv_step3_cls   TYPE string,
        lv_step3_title TYPE string,
        lv_step3_desc  TYPE string.

  lv_step1_icon = 'fa-check'.
  lv_step1_cls  = 'bg-emerald-500 text-white shadow-xs'.

  IF lv_gr_belnr IS NOT INITIAL.
    lv_stage_badge =
      |<span class="px-2.5 py-1 rounded-full text-[10px] font-black | &&
      |bg-emerald-100 text-emerald-800 border border-emerald-300 | &&
      |flex items-center gap-1 shadow-2xs">| &&
      |<i class="fas fa-check-double text-[9px]"></i>| &&
      |BARANG DITERIMA</span>|.

    lv_step2_icon  = 'fa-check'.
    lv_step2_cls   = 'bg-emerald-500 text-white shadow-xs'.
    lv_step2_title = 'PO Diterbitkan ke Vendor'.
    lv_step2_desc  = |PO #{ lv_po_clean } &bull; { lv_po_vendor }|.

    lv_step3_icon  = 'fa-box-open'.
    lv_step3_cls   = 'bg-emerald-500 text-white shadow-xs'.
    lv_step3_title = 'Barang Diterima di Gudang (GR)'.
    lv_step3_desc  =
      |MatDoc #{ lv_gr_clean } (Mvt { lv_gr_bwart }) &bull; | &&
      |Tgl: { lv_gr_budat_disp }|.

  ELSEIF lv_pr_ebeln IS NOT INITIAL.
    lv_stage_badge =
      |<span class="px-2.5 py-1 rounded-full text-[10px] font-black | &&
      |bg-blue-100 text-blue-800 border border-blue-300 | &&
      |flex items-center gap-1 shadow-2xs">| &&
      |<i class="fas fa-file-contract text-[9px]"></i>| &&
      |PO DITERBITKAN</span>|.

    lv_step2_icon  = 'fa-check'.
    lv_step2_cls   = 'bg-emerald-500 text-white shadow-xs'.
    lv_step2_title = 'PO Diterbitkan ke Vendor'.
    lv_step2_desc  = |PO #{ lv_po_clean } &bull; { lv_po_vendor }|.

    lv_step3_icon  = 'fa-truck-fast'.
    lv_step3_cls   = 'bg-blue-500 text-white shadow-xs animate-pulse'.
    lv_step3_title = 'Menunggu Pengiriman / GR'.
    lv_step3_desc  =
      'PO terbit, menunggu fisik barang tiba di gudang.'.

  ELSE.
    lv_stage_badge =
      |<span class="px-2.5 py-1 rounded-full text-[10px] font-black | &&
      |bg-amber-100 text-amber-800 border border-amber-300 | &&
      |flex items-center gap-1 shadow-2xs">| &&
      |<span class="w-1.5 h-1.5 rounded-full bg-amber-500 | &&
      |animate-pulse"></span>MENUNGGU PO</span>|.

    lv_step2_icon  = 'fa-hourglass-half'.
    lv_step2_cls   = 'bg-amber-500 text-white shadow-xs animate-pulse'.
    lv_step2_title = 'Menunggu Pembuatan PO'.
    lv_step2_desc  =
      'PR dalam review / proses penawaran oleh Purchasing.'.

    lv_step3_icon  = 'fa-clock'.
    lv_step3_cls   = 'bg-slate-200 text-slate-400'.
    lv_step3_title = 'Penerimaan Barang di Gudang'.
    lv_step3_desc  = 'Menunggu penerbitan PO terlebih dahulu.'.
  ENDIF.

  DATA: lv_esc_potx1 TYPE string.
  lv_esc_potx1 = lv_pr_txz01.
  REPLACE ALL OCCURRENCES OF `'` IN lv_esc_potx1 WITH `&#39;`.
  REPLACE ALL OCCURRENCES OF `"` IN lv_esc_potx1 WITH `&quot;`.
  CONDENSE lv_esc_potx1.

  DATA: lv_rspos_clean TYPE string.
  lv_rspos_clean = ls_wo_pr_comp-rspos.
  CONDENSE lv_rspos_clean NO-GAPS.

  DATA: lv_pr_po_block TYPE string.
  IF lv_po_clean IS NOT INITIAL.
    lv_pr_po_block =
      |<div class="p-3 bg-blue-50/70 border border-blue-200/80 | &&
      |rounded-xl mb-3">| &&
      |  <div class="flex items-center justify-between text-xs | &&
      |font-bold text-blue-900 mb-1">| &&
      |    <span><i class="fas fa-file-contract text-blue-600 mr-1.5">| &&
      |</i>PO #{ lv_po_clean }</span>| &&
      |    <span class="text-[11px] font-mono text-blue-700">| &&
      |{ lv_po_date_disp }</span>| &&
      |  </div>| &&
      |  <p class="text-[11px] font-semibold text-slate-700 truncate">| &&
      |    <i class="fas fa-building text-slate-400 mr-1 text-[10px]">| &&
      |</i>{ lv_po_vendor }| &&
      |  </p>| &&
      |</div>|.
  ENDIF.

  gv_pr_card_html =
    |<div class="bg-white border border-slate-200/90 rounded-2xl | &&
    |shadow-2xs overflow-hidden flex flex-col h-full">| &&
    |  <div class="h-1.5 w-full bg-gradient-to-r from-amber-500 | &&
    |via-teal-500 to-blue-500"></div>| &&
    |  <div class="p-5 flex-1 flex flex-col justify-between space-y-4">| &&
    |    <div>| &&
    |      <div class="flex items-center justify-between gap-2 | &&
    |border-b border-slate-100 pb-3 mb-3 flex-wrap">| &&
    |        <div class="flex items-center gap-2">| &&
    |          <div class="w-8 h-8 rounded-lg bg-amber-500 text-white | &&
    |flex items-center justify-center text-sm shadow-xs">| &&
    |            <i class="fas fa-cart-shopping"></i>| &&
    |          </div>| &&
    |          <div>| &&
    |            <h4 class="text-xs font-black text-slate-800 | &&
    |uppercase tracking-wide">Detail PR & Pengadaan</h4>| &&
    |            <p class="text-[10px] text-slate-500 font-medium">| &&
    |Tracking Status Spare Part</p>| &&
    |          </div>| &&
    |        </div>| &&
    |        { lv_stage_badge }| &&
    |      </div>| &&
    |      <div class="p-3.5 bg-slate-50 border border-slate-200/70 | &&
    |rounded-xl mb-3">| &&
    |        <div class="flex items-start justify-between gap-2 | &&
    |mb-1.5">| &&
    |          <span class="px-2 py-0.5 rounded-md text-[10px] | &&
    |font-black bg-white border border-slate-200 text-blue-700 | &&
    |font-mono">PR #{ lv_pr_clean }</span>| &&
    |          <span class="text-[11px] font-black text-slate-800 | &&
    |bg-amber-100/70 text-amber-900 border border-amber-200/80 | &&
    |px-2 py-0.5 rounded-md">| &&
    |{ lv_qty_str } { lv_pr_meins }</span>| &&
    |        </div>| &&
    |        <h5 class="text-xs font-black text-slate-800 | &&
    |leading-snug mb-1.5">{ lv_esc_potx1 }</h5>| &&
    |        <div class="flex items-center justify-between text-[10px] | &&
    |text-slate-500 pt-1.5 border-t border-slate-200/60 flex-wrap | &&
    |gap-1">| &&
    |          <span><i class="far fa-calendar mr-1 text-slate-400">| &&
    |</i>Tgl PR: <strong>{ lv_pr_date_disp }</strong></span>| &&
    |          <span class="text-slate-400 font-medium font-mono">| &&
    |Item #{ lv_pr_item_clean }</span>| &&
    |        </div>| &&
    |        { lv_pr_photos_html }| &&
    |      </div>| &&
    |      { lv_pr_po_block }| &&
    |      <div class="relative pl-5 border-l-2 border-slate-200 | &&
    |space-y-4 ml-3 my-2">| &&
    |        <div class="relative">| &&
    |          <div class="absolute -left-[27px] w-5 h-5 rounded-full | &&
    |flex items-center justify-center text-[9px] { lv_step1_cls }">| &&
    |            <i class="fas { lv_step1_icon }"></i>| &&
    |          </div>| &&
    |          <div>| &&
    |            <div class="flex items-center justify-between">| &&
    |              <p class="text-xs font-extrabold text-slate-800">| &&
    |1. PR Diajukan</p>| &&
    |              <span class="text-[10px] font-bold text-slate-400">| &&
    |{ lv_pr_date_disp }</span>| &&
    |            </div>| &&
    |            <p class="text-[11px] text-slate-600 mt-0.5">| &&
    |PR #{ lv_pr_clean } diajukan untuk kebutuhan spare part ini.</p>| &&
    |          </div>| &&
    |        </div>| &&
    |        <div class="relative">| &&
    |          <div class="absolute -left-[27px] w-5 h-5 rounded-full | &&
    |flex items-center justify-center text-[9px] { lv_step2_cls }">| &&
    |            <i class="fas { lv_step2_icon }"></i>| &&
    |          </div>| &&
    |          <div>| &&
    |            <div class="flex items-center justify-between">| &&
    |              <p class="text-xs font-extrabold text-slate-800">| &&
    |2. { lv_step2_title }</p>| &&
    |              <span class="text-[10px] font-bold text-slate-400">| &&
    |{ lv_po_date_disp }</span>| &&
    |            </div>| &&
    |            <p class="text-[11px] text-slate-600 mt-0.5">| &&
    |{ lv_step2_desc }</p>| &&
    |          </div>| &&
    |        </div>| &&
    |        <div class="relative">| &&
    |          <div class="absolute -left-[27px] w-5 h-5 rounded-full | &&
    |flex items-center justify-center text-[9px] { lv_step3_cls }">| &&
    |            <i class="fas { lv_step3_icon }"></i>| &&
    |          </div>| &&
    |          <div>| &&
    |            <div class="flex items-center justify-between">| &&
    |              <p class="text-xs font-extrabold text-slate-800">| &&
    |3. { lv_step3_title }</p>| &&
    |              <span class="text-[10px] font-bold text-slate-400">| &&
    |{ lv_gr_budat_disp }</span>| &&
    |            </div>| &&
    |            <p class="text-[11px] text-slate-600 mt-0.5">| &&
    |{ lv_step3_desc }</p>| &&
    |          </div>| &&
    |        </div>| &&
    |      </div>| &&
    |    </div>| &&
    |  </div>| &&
    |</div>|.
ENDIF.
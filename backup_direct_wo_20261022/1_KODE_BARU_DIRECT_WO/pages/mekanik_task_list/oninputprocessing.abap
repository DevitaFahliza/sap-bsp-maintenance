* =================================================================
* ONINPUTPROCESSING (CLAIM POOL TASK -> AUTO GENERATE WORK ORDER)
* =================================================================
DATA: lv_event        TYPE string,
      lv_claim_qmnum  TYPE qmnum,
      lv_check_aufnr  TYPE aufnr,
      ls_viqmel       TYPE viqmel,
      lv_plant        TYPE werks_d,
      lv_planner_grp  TYPE ingrp,
      lv_ppsid        TYPE crhd-objid,
      lv_work_center  TYPE arbpl,
      lv_order_no     TYPE aufnr,
      lt_ret_claim    TYPE TABLE OF bapiret2,
      ls_ret_claim    TYPE bapiret2,
      lv_days_diff    TYPE i,
      lv_secs_diff    TYPE i,
      lv_duration_m   TYPE i,
      ls_chat_audit   TYPE zwo_chat,
      lv_caller_nm    TYPE string,
      lv_secure_nik   TYPE string,
      lv_session      TYPE string,
      lv_fm_debug     TYPE string,
      lv_cookie_pl    TYPE string,
      lv_claim_short_txt TYPE string,
      lv_claim_auart     TYPE aufart,
      lv_claim_mekanik   TYPE char10,
      lv_claim_prio      TYPE bapi_alm_order_headers_i-priority.

lv_event = request->get_form_field( 'OnInputProcessing' ).
IF lv_event IS INITIAL.
  lv_event = request->get_form_field( 'event' ).
ENDIF.

IF lv_event = 'claim_pool_task'.

  " 1. Ambil NIK User dari session cookie
  lv_session = runtime->session_id.
  cl_bsp_server_side_cookie=>get_server_cookie(
    EXPORTING name = 'AUTH_COOKIE'
              application_name = runtime->application_name
              application_namespace = runtime->application_namespace
              username = space session_id = lv_session
              data_name = 'USER_NIK'
    CHANGING data_value = lv_secure_nik
  ).

  IF lv_secure_nik IS INITIAL.
    request->get_cookie( EXPORTING name = 'PERM_AUTH'
                         IMPORTING value = lv_secure_nik ).
  ENDIF.

  IF lv_secure_nik IS INITIAL.
    navigation->goto_page( 'login.htm' ).
    RETURN.
  ENDIF.

  lv_claim_qmnum = request->get_form_field( 'qmnum' ).
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING input  = lv_claim_qmnum
    IMPORTING output = lv_claim_qmnum.

  " 2. ATOMIC LOCK / ANTI-RACE CONDITION:
  " Pastikan belum diambil oleh teknisi lain di detik yang sama
  SELECT SINGLE aufnr FROM qmel INTO @lv_check_aufnr
    WHERE qmnum = @lv_claim_qmnum.

  IF lv_check_aufnr IS NOT INITIAL.
    gv_message =
      '⚠️ Maaf, tugas ini baru saja diambil oleh rekan teknisi lain!'.
    RETURN.
  ENDIF.

  " 3. TARIK DETAIL NOTIFIKASI
  SELECT SINGLE * FROM viqmel INTO @ls_viqmel
    WHERE qmnum = @lv_claim_qmnum.

  IF sy-subrc <> 0.
    gv_message = '⚠️ Data notifikasi kerusakan tidak ditemukan.'.
    RETURN.
  ENDIF.

  " Cek apakah notifikasi sudah di-complete / di-close (Status I0072 - NOCO / I0076 - DLFL)
  SELECT SINGLE stat FROM jest INTO @DATA(lv_notif_stat)
    WHERE objnr = @ls_viqmel-objnr
      AND ( stat = 'I0072' OR stat = 'I0076' )
      AND inact = @space.
  IF sy-subrc = 0.
    gv_message = '⚠️ Notifikasi ini sudah diselesaikan/ditutup di SAP (NOCO), sehingga tidak dapat dibuatkan Work Order.'.
    RETURN.
  ENDIF.

  " 4. OTOMATIS MENGISI SEMUA 10 PARAMETER RESMI SAP
  " a. Plant & Planner Group
  IF ls_viqmel-iwerk IS NOT INITIAL.
    lv_plant = ls_viqmel-iwerk.
  ELSEIF ls_viqmel-swerk IS NOT INITIAL.
    lv_plant = ls_viqmel-swerk.
  ELSE.
    CLEAR lv_cookie_pl.
    request->get_cookie( EXPORTING name = 'ACTIVE_PLANT'
                         IMPORTING value = lv_cookie_pl ).
    IF lv_cookie_pl IS NOT INITIAL.
      lv_plant = lv_cookie_pl.
    ENDIF.
  ENDIF.
  IF lv_plant IS INITIAL. lv_plant = '1000'. ENDIF.

  " Validasi Unit: Hanya teknisi unit yang bersangkutan yang boleh klaim
  DATA: lv_claim_my_unit TYPE string, lv_claim_n_unit TYPE string,
        lv_claim_floc_u  TYPE string, lv_c_my_nik TYPE string.
  lv_c_my_nik = lv_secure_nik. CONDENSE lv_c_my_nik NO-GAPS.

  IF lv_c_my_nik = '10008412' OR lv_c_my_nik = '10008545'
      OR lv_c_my_nik = '10008549' OR lv_c_my_nik = '10008453'
      OR lv_c_my_nik = '10007777'.
    lv_claim_my_unit = 'FWH'.
  ELSEIF lv_plant = '1000'.
    IF lv_c_my_nik = '10000144' OR lv_c_my_nik = '10004994'.
      lv_claim_my_unit = 'METAL'.
    ELSEIF lv_c_my_nik = '10000063' OR lv_c_my_nik = '10000062'.
      lv_claim_my_unit = 'WW'.
    ELSEIF lv_c_my_nik = '10000126' OR lv_c_my_nik = '10008894'.
      lv_claim_my_unit = 'PANELING'.
    ELSEIF lv_c_my_nik = '10000015' OR lv_c_my_nik = '10000161'.
      lv_claim_my_unit = 'SAWMILL'.
    ELSEIF lv_c_my_nik = '10000011'.
      lv_claim_my_unit = 'OFFICE'.
    ENDIF.
  ELSEIF lv_plant = '2000'.
    IF lv_c_my_nik = '10000144' OR lv_c_my_nik = '10004994'.
      lv_claim_my_unit = 'METAL'.
    ELSEIF lv_c_my_nik = '10008123' OR lv_c_my_nik = '10000414'
        OR lv_c_my_nik = '10008369' OR lv_c_my_nik = '10000778'.
      lv_claim_my_unit = 'CASEGOOD'.
    ELSEIF lv_c_my_nik = '10000541' OR lv_c_my_nik = '10008311'.
      lv_claim_my_unit = 'CHAIR'.
    ELSEIF lv_c_my_nik = '10000417' OR lv_c_my_nik = '10008627'.
      lv_claim_my_unit = 'PAINTING'.
    ELSEIF lv_c_my_nik = '10000591'.
      lv_claim_my_unit = 'BUILDING'.
    ENDIF.
  ENDIF.

  lv_claim_floc_u = ls_viqmel-tplnr. TRANSLATE lv_claim_floc_u TO UPPER CASE.
  IF lv_claim_floc_u CS 'WAREHOUSE' OR lv_claim_floc_u CS 'FWH'.
    lv_claim_n_unit = 'FWH'.
  ELSEIF lv_plant = '1000' OR lv_claim_floc_u CS '1-'.
    IF lv_claim_floc_u CS 'METAL'. lv_claim_n_unit = 'METAL'.
    ELSEIF lv_claim_floc_u CS 'SAWMILL' OR lv_claim_floc_u CS 'SLICER'.
      lv_claim_n_unit = 'SAWMILL'.
    ELSEIF lv_claim_floc_u CS 'PANELING'. lv_claim_n_unit = 'PANELING'.
    ELSEIF lv_claim_floc_u CS 'OFFICE' OR lv_claim_floc_u CS 'UTILITY'
        OR lv_claim_floc_u CS 'UTILITIES' OR lv_claim_floc_u CS 'FACTORY'.
      lv_claim_n_unit = 'OFFICE'.
    ELSE. lv_claim_n_unit = 'WW'.
    ENDIF.
  ELSEIF lv_plant = '2000' OR lv_claim_floc_u CS '2-'.
    IF lv_claim_floc_u CS 'METAL'. lv_claim_n_unit = 'METAL'.
    ELSEIF lv_claim_floc_u CS 'CHAIR'. lv_claim_n_unit = 'CHAIR'.
    ELSEIF lv_claim_floc_u CS 'EDGE BANDING' OR lv_claim_floc_u CS 'PAINTING'
        OR lv_claim_floc_u CS 'FINISHING' OR lv_claim_floc_u CS 'CARTON'
        OR lv_claim_floc_u CS 'KARTON' OR lv_claim_floc_u CS 'PACKING'.
      lv_claim_n_unit = 'PAINTING'.
    ELSEIF lv_claim_floc_u CS 'CASEGOOD' OR lv_claim_floc_u CS 'CG '
        OR lv_claim_floc_u CS 'BED' OR lv_claim_floc_u CS 'BRUNSWICK'
        OR lv_claim_floc_u CS 'SPORT GAME'.
      lv_claim_n_unit = 'CASEGOOD'.
    ELSE. lv_claim_n_unit = 'BUILDING'.
    ENDIF.
  ENDIF.

  IF lv_claim_my_unit IS NOT INITIAL AND lv_claim_n_unit IS NOT INITIAL
      AND lv_claim_my_unit <> lv_claim_n_unit.
    gv_message = '⚠️ Maaf, tugas ini adalah milik unit lain dan tidak dapat Anda klaim.'.
    RETURN.
  ENDIF.

  " b. Work Center dari Master Equipment
  IF ls_viqmel-equnr IS NOT INITIAL.
    DATA: lv_v_plant TYPE werks_d, lv_v_pln TYPE ingrp.
    SELECT SINGLE iwerk ingrp ppsid INTO (lv_v_plant, lv_v_pln, lv_ppsid)
      FROM v_equi WHERE equnr = ls_viqmel-equnr AND datbi = '99991231'.

    IF lv_v_plant IS NOT INITIAL. lv_plant = lv_v_plant. ENDIF.
    IF lv_v_pln IS NOT INITIAL. lv_planner_grp = lv_v_pln. ENDIF.

    IF lv_ppsid IS NOT INITIAL AND lv_ppsid <> '00000000'.
      SELECT SINGLE arbpl INTO lv_work_center
        FROM crhd WHERE objty = 'A' AND objid = lv_ppsid.
    ENDIF.
  ENDIF.

  IF lv_plant IS INITIAL. lv_plant = '1000'. ENDIF.

  IF lv_planner_grp IS INITIAL.
    IF lv_plant = '3000'. lv_planner_grp = '30'.
    ELSEIF lv_plant = '2000'. lv_planner_grp = '20'.
    ELSE. lv_planner_grp = '10'.
    ENDIF.
  ENDIF.

  " Fallback Work Center Breakdown jika kosong
  IF lv_work_center IS INITIAL.
    IF lv_plant = '1000'. lv_work_center = 'PMKM002'.
    ELSEIF lv_plant = '2000'. lv_work_center = 'PMKM004'.
    ELSE. lv_work_center = 'PMKM006'.
    ENDIF.
  ENDIF.

  lv_claim_short_txt = ls_viqmel-qmtxt.
  lv_claim_auart     = 'Z001'.
  lv_claim_mekanik   = lv_secure_nik.
  CLEAR lv_claim_prio.
  IF ls_viqmel-priok IS NOT INITIAL AND ls_viqmel-priok <> '3' AND lv_claim_auart = 'Z004'.
    lv_claim_prio = ls_viqmel-priok.
  ENDIF.

  " 5. GENERATE WORK ORDER DENGAN NIK TEKNISI SEBAGAI PIC
  CALL FUNCTION 'ZFM_CREATE_ORDER_IW34_KELVIN'
    EXPORTING
      iv_notif_no      = lv_claim_qmnum
      iv_equipment     = ls_viqmel-equnr
      iv_order_type    = lv_claim_auart
      iv_short_text    = lv_claim_short_txt
      iv_plant         = lv_plant
      iv_work_center   = lv_work_center
      iv_start_date    = sy-datum
      iv_start_time    = sy-uzeit
      iv_planner_group = lv_planner_grp
      iv_mekanik       = lv_claim_mekanik
      iv_lokasi        = ls_viqmel-tplnr
      iv_priority      = lv_claim_prio
    IMPORTING
      ev_order_no      = lv_order_no
      ev_debug_time    = lv_fm_debug
    TABLES
      et_return        = lt_ret_claim.

  READ TABLE lt_ret_claim INTO ls_ret_claim WITH KEY type = 'E'.

  IF sy-subrc = 0 OR lv_order_no IS INITIAL OR lv_order_no(1) = '%'.
    gv_message =
      |⚠️ Gagal generate Work Order! Pesan SAP: { ls_ret_claim-message }|.
    RETURN.
  ENDIF.

  " 6. HITUNG DURASI LEAD TIME RESPON (T1 - T0)
  DATA: lv_n_date TYPE dats, lv_n_time TYPE uzeit.
  lv_n_date = ls_viqmel-erdat.
  IF lv_n_date IS INITIAL. lv_n_date = ls_viqmel-qmdat. ENDIF.
  lv_n_time = ls_viqmel-erzeit.
  IF lv_n_time IS INITIAL. lv_n_time = ls_viqmel-mzeit. ENDIF.

  lv_days_diff = sy-datum - lv_n_date.
  lv_secs_diff = ( lv_days_diff * 86400 ) + ( sy-uzeit - lv_n_time ).
  IF lv_secs_diff < 0. lv_secs_diff = 0. ENDIF.
  lv_duration_m = lv_secs_diff / 60.

  " 7. AUDIT TRAIL LOG KE ZWO_CHAT
  SELECT SINGLE nama_karyawan FROM zuser_maint
    INTO @lv_caller_nm WHERE nik = @lv_secure_nik.
  IF lv_caller_nm IS INITIAL. lv_caller_nm = lv_secure_nik. ENDIF.

  ls_chat_audit-mandt     = sy-mandt.
  ls_chat_audit-aufnr     = lv_order_no.
  ls_chat_audit-timestamp = sy-datum && sy-uzeit.
  ls_chat_audit-sender    = 'SYSTEM'.
  ls_chat_audit-role      = 'SYSTEM'.
  ls_chat_audit-message   =
    |[DISPATCH CEPAT] Tugas diambil oleh { lv_caller_nm } ({ lv_secure_nik }). | &&
    |Durasi respon: { lv_duration_m } menit.|.
  MODIFY zwo_chat FROM ls_chat_audit.
  COMMIT WORK AND WAIT.

  " 8. DIRECT REDIRECT KE DETAIL WORK ORDER TEKNISI
  navigation->set_parameter( name = 'aufnr' value = lv_order_no ).
  navigation->goto_page( 'mekanik_wo_detail.htm' ).
  RETURN.

ENDIF.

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

" 1. Ambil NIK User dari session cookie atau URL / Form parameter
lv_session = runtime->session_id.
cl_bsp_server_side_cookie=>get_server_cookie(
  EXPORTING name                  = 'AUTH_COOKIE'
            application_name      = runtime->application_name
            application_namespace = runtime->application_namespace
            username              = space
            session_id            = lv_session
            data_name             = 'USER_NIK'
  CHANGING  data_value            = lv_secure_nik
).

IF lv_secure_nik IS INITIAL.
  request->get_cookie( EXPORTING name = 'PERM_AUTH'
                       IMPORTING value = lv_secure_nik ).
ENDIF.

IF lv_secure_nik IS INITIAL.
  lv_secure_nik = request->get_form_field( 'nik' ).
ENDIF.

IF lv_secure_nik IS INITIAL.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

IF lv_event = 'claim_pool_task'.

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

  IF lv_c_my_nik = '10008976'.
    lv_claim_my_unit = 'MOCKUP'.
  ELSEIF lv_c_my_nik = '10008412' OR lv_c_my_nik = '10008545'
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

  DATA: lv_cl_eq_invnr TYPE invnr,
        lv_cl_eq_ktx   TYPE string.
  CLEAR: lv_cl_eq_invnr, lv_cl_eq_ktx.
  IF ls_viqmel-equnr IS NOT INITIAL.
    SELECT SINGLE invnr eqktx FROM v_equi
      INTO (lv_cl_eq_invnr, lv_cl_eq_ktx)
      WHERE equnr = ls_viqmel-equnr AND datbi = '99991231'.
  ENDIF.

  CONCATENATE ls_viqmel-tplnr lv_cl_eq_invnr lv_cl_eq_ktx ls_viqmel-qmtxt
    INTO lv_claim_floc_u SEPARATED BY space.
  TRANSLATE lv_claim_floc_u TO UPPER CASE.

  IF lv_claim_floc_u CS 'MOCKUP' OR lv_claim_floc_u CS 'MOCK UP' OR lv_claim_floc_u CS 'GD035'.
    lv_claim_n_unit = 'MOCKUP'.
  ELSEIF lv_claim_floc_u CS 'LOBBY'.
    lv_claim_n_unit = 'LOBBY'.
  ELSEIF ( lv_plant = '1000' OR lv_claim_floc_u CS '1-' ) AND lv_claim_floc_u CS 'GENERAL'.
    lv_claim_n_unit = 'GENERAL'.
  ELSEIF lv_claim_floc_u CS 'WAREHOUSE' OR lv_claim_floc_u CS 'FWH'.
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
    ELSEIF lv_claim_floc_u CS 'PAINTING' OR lv_claim_floc_u CS 'FINISHING'
        OR lv_claim_floc_u CS 'CARTON' OR lv_claim_floc_u CS 'KARTON' OR lv_claim_floc_u CS 'PACKING'.
      lv_claim_n_unit = 'PAINTING'.
    ELSEIF lv_claim_floc_u CS 'BUILDING' OR lv_claim_floc_u CS 'OFFICE'
        OR lv_claim_floc_u CS 'UTILITY' OR lv_claim_floc_u CS 'UTILITIES'
        OR lv_claim_floc_u CS 'GENERAL'.
      lv_claim_n_unit = 'BUILDING'.
    ELSE.
      " Rule Mas Deni: 'Wes liyane masuk casegood'
      lv_claim_n_unit = 'CASEGOOD'.
    ENDIF.
  ENDIF.

  " Guard Otorisasi Plant Teknisi
  DATA: lv_c_auth_pl TYPE string, lt_c_auth_pls TYPE TABLE OF string.
  SELECT SINGLE auth_plant FROM zuser_maint
    INTO @lv_c_auth_pl WHERE nik = @lv_c_my_nik.
  IF lv_c_auth_pl IS NOT INITIAL.
    REPLACE ALL OCCURRENCES OF ` ` IN lv_c_auth_pl WITH ``.
    SPLIT lv_c_auth_pl AT ',' INTO TABLE lt_c_auth_pls.
    READ TABLE lt_c_auth_pls TRANSPORTING NO FIELDS
      WITH KEY table_line = lv_plant.
    IF sy-subrc <> 0.
      gv_message = '⚠️ Anda tidak memiliki otorisasi untuk mengklaim pekerjaan di Plant ini.'.
      RETURN.
    ENDIF.
  ENDIF.

  IF lv_c_my_nik = '10008976'.
    IF lv_claim_n_unit <> 'MOCKUP' AND lv_claim_n_unit <> 'LOBBY' AND lv_claim_n_unit <> 'GENERAL'.
      gv_message = '⚠️ Maaf, tugas ini adalah milik unit lain dan tidak dapat Anda klaim.'.
      RETURN.
    ENDIF.
  ELSEIF lv_claim_my_unit IS INITIAL OR lv_claim_n_unit IS INITIAL
      OR lv_claim_my_unit <> lv_claim_n_unit.
    gv_message = '⚠️ Maaf, tugas ini adalah milik unit lain dan tidak dapat Anda klaim.'.
    RETURN.
  ENDIF.

  " b. Work Center dari Master Equipment (GEWRK Maintenance, BUKAN PPSID Produksi!)
  IF ls_viqmel-equnr IS NOT INITIAL.
    DATA: lv_v_plant TYPE werks_d, lv_v_pln TYPE ingrp, lv_v_gewrk TYPE gewrk.
    SELECT SINGLE iwerk ingrp gewrk INTO (lv_v_plant, lv_v_pln, lv_v_gewrk)
      FROM v_equi WHERE equnr = ls_viqmel-equnr AND datbi = '99991231'.

    IF lv_v_plant IS NOT INITIAL. lv_plant = lv_v_plant. ENDIF.
    IF lv_v_pln IS NOT INITIAL. lv_planner_grp = lv_v_pln. ENDIF.

    IF lv_v_gewrk IS NOT INITIAL AND lv_v_gewrk <> '00000000'.
      SELECT SINGLE arbpl INTO lv_work_center
        FROM crhd WHERE objty = 'A' AND objid = lv_v_gewrk.
    ENDIF.
  ENDIF.

  IF lv_plant IS INITIAL. lv_plant = '1000'. ENDIF.

  IF lv_planner_grp IS INITIAL.
    IF lv_plant = '3000'. lv_planner_grp = '30'.
    ELSEIF lv_plant = '2000'. lv_planner_grp = '20'.
    ELSE. lv_planner_grp = '10'.
    ENDIF.
  ENDIF.

  " KUNCI UTAMA: Work Center Maintenance HARUS PMKM, bukan Work Center Produksi
  IF lv_work_center IS INITIAL OR NOT ( lv_work_center CP 'PMKM*' ).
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

  " AUTO-RELEASE: Pastikan WO hasil klaim langsung berstatus RELEASED (I0002)
  DATA: lv_clm_objnr TYPE jsto-objnr,
        lv_clm_rel   TYPE jest-stat.
  lv_clm_objnr = 'OR' && lv_order_no.
  SELECT SINGLE stat FROM jest INTO lv_clm_rel
    WHERE objnr = lv_clm_objnr AND stat = 'I0002' AND inact = space.
  IF sy-subrc <> 0 OR lv_clm_rel IS INITIAL.
    DATA: lt_clm_rel_m TYPE TABLE OF bapi_alm_order_method,
          ls_clm_rel_m TYPE bapi_alm_order_method,
          lt_clm_rel_h TYPE TABLE OF bapi_alm_order_headers_i,
          ls_clm_rel_h TYPE bapi_alm_order_headers_i,
          lt_clm_rel_r TYPE TABLE OF bapiret2.

    CLEAR: lt_clm_rel_m, lt_clm_rel_h, lt_clm_rel_r.
    ls_clm_rel_m-refnumber  = '000001'.
    ls_clm_rel_m-objecttype = 'HEADER'.
    ls_clm_rel_m-method     = 'RELEASE'.
    ls_clm_rel_m-objectkey  = lv_order_no.
    APPEND ls_clm_rel_m TO lt_clm_rel_m.

    ls_clm_rel_m-refnumber  = '000001'.
    ls_clm_rel_m-objecttype = ''.
    ls_clm_rel_m-method     = 'SAVE'.
    ls_clm_rel_m-objectkey  = lv_order_no.
    APPEND ls_clm_rel_m TO lt_clm_rel_m.

    ls_clm_rel_h-orderid = lv_order_no.
    APPEND ls_clm_rel_h TO lt_clm_rel_h.

    CALL FUNCTION 'BAPI_ALM_ORDER_MAINTAIN'
      TABLES
        it_methods = lt_clm_rel_m
        it_header  = lt_clm_rel_h
        return     = lt_clm_rel_r.
    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.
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

* =================================================================
* EVENT: REASSIGN / OPER TUGAS DARI MEKANIK TASK LIST
* =================================================================
ELSEIF lv_event = 'reassign_task'.
    DATA: lv_reass_target_nik TYPE string,
          lv_reass_note       TYPE string,
          lv_reass_aufnr_raw  TYPE string,
          lv_reass_aufnr      TYPE aufnr,
          lt_reass_methods    TYPE TABLE OF bapi_alm_order_method,
          ls_reass_method     TYPE bapi_alm_order_method,
          lt_reass_operation  TYPE TABLE OF bapi_alm_order_operation,
          ls_reass_operation  TYPE bapi_alm_order_operation,
          lt_reass_op_up      TYPE TABLE OF bapi_alm_order_operation_up,
          ls_reass_op_up      TYPE bapi_alm_order_operation_up,
          lt_reass_ret        TYPE TABLE OF bapiret2,
          ls_reass_ret        TYPE bapiret2,
          lv_reass_target_nm  TYPE string,
          lv_reass_source_nm  TYPE string,
          ls_reass_chat       TYPE zwo_chat,
          lv_reass_sub_end    TYPE string,
          lv_reass_sub_p256dh TYPE string,
          lv_reass_sub_auth   TYPE string,
          lv_reass_nik_8      TYPE pernr_d,
          lv_reass_wo_c       TYPE string.

    lv_reass_target_nik = request->get_form_field( 'target_nik' ).
    lv_reass_note       = request->get_form_field( 'reassign_note' ).
    lv_reass_aufnr_raw  = request->get_form_field( 'target_aufnr' ).

    IF lv_reass_target_nik IS INITIAL.
      gv_message = 'Silakan pilih rekan teknisi tujuan handover.'.
      navigation->set_parameter( name = 'nik' value = lv_secure_nik ).
      navigation->set_parameter( name = 'msg' value = gv_message ).
      navigation->goto_page( 'mekanik_task_list.htm' ).
      RETURN.
    ENDIF.
    IF lv_reass_aufnr_raw IS INITIAL.
      gv_message = 'Nomor Work Order tidak valid.'.
      navigation->set_parameter( name = 'nik' value = lv_secure_nik ).
      navigation->set_parameter( name = 'msg' value = gv_message ).
      navigation->goto_page( 'mekanik_task_list.htm' ).
      RETURN.
    ENDIF.

    lv_reass_aufnr = lv_reass_aufnr_raw.
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
      EXPORTING input  = lv_reass_aufnr
      IMPORTING output = lv_reass_aufnr.

    lv_reass_nik_8 = lv_reass_target_nik.
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
      EXPORTING input  = lv_reass_nik_8
      IMPORTING output = lv_reass_nik_8.

    " Ganti Personil Operasi 0010 di SAP ALM
    CLEAR ls_reass_method.
    ls_reass_method-refnumber  = '000001'.
    ls_reass_method-objecttype = 'OPERATION'.
    ls_reass_method-method     = 'CHANGE'.
    ls_reass_method-objectkey  = lv_reass_aufnr && '0010'.
    APPEND ls_reass_method TO lt_reass_methods.

    CLEAR ls_reass_method.
    ls_reass_method-refnumber  = '000001'.
    ls_reass_method-objecttype = ''.
    ls_reass_method-method     = 'SAVE'.
    ls_reass_method-objectkey  = lv_reass_aufnr.
    APPEND ls_reass_method TO lt_reass_methods.

    CLEAR ls_reass_operation.
    ls_reass_operation-activity = '0010'.
    ls_reass_operation-pers_no  = lv_reass_nik_8.
    APPEND ls_reass_operation TO lt_reass_operation.

    CLEAR ls_reass_op_up.
    ls_reass_op_up-activity = '0010'.
    ls_reass_op_up-pers_no  = 'X'.
    APPEND ls_reass_op_up TO lt_reass_op_up.

    CALL FUNCTION 'BAPI_ALM_ORDER_MAINTAIN'
      TABLES
        it_methods      = lt_reass_methods
        it_operation    = lt_reass_operation
        it_operation_up = lt_reass_op_up
        return          = lt_reass_ret.

    READ TABLE lt_reass_ret INTO ls_reass_ret WITH KEY type = 'E'.
    IF sy-subrc = 0.
      gv_message = |Gagal mengalihkan tugas! Pesan SAP: { ls_reass_ret-message }|.
      navigation->set_parameter( name = 'nik' value = lv_secure_nik ).
      navigation->set_parameter( name = 'msg' value = gv_message ).
      navigation->goto_page( 'mekanik_task_list.htm' ).
      RETURN.
    ELSE.
      CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.

      SELECT SINGLE nama_karyawan FROM zuser_maint
        INTO lv_reass_source_nm WHERE nik = lv_secure_nik.
      IF lv_reass_source_nm IS INITIAL. lv_reass_source_nm = lv_secure_nik. ENDIF.

      SELECT SINGLE nama_karyawan sub_endpoint sub_p256dh sub_auth
        FROM zuser_maint
        INTO ( lv_reass_target_nm, lv_reass_sub_end,
               lv_reass_sub_p256dh, lv_reass_sub_auth )
        WHERE nik = lv_reass_target_nik.
      IF lv_reass_target_nm IS INITIAL. lv_reass_target_nm = lv_reass_target_nik. ENDIF.

      " Catat ke History Chat
      ls_reass_chat-mandt     = sy-mandt.
      ls_reass_chat-aufnr     = lv_reass_aufnr.
      ls_reass_chat-timestamp = sy-datum && sy-uzeit.
      ls_reass_chat-sender    = lv_reass_source_nm.
      ls_reass_chat-role      = 'MEKANIK'.
      IF lv_reass_note IS NOT INITIAL.
        ls_reass_chat-message =
          |[HANDOVER] Tugas dialihkan oleh { lv_reass_source_nm } ke | &&
          |{ lv_reass_target_nm }. Alasan: { lv_reass_note }|.
      ELSE.
        ls_reass_chat-message =
          |[HANDOVER] Tugas dialihkan oleh { lv_reass_source_nm } ke { lv_reass_target_nm }.|.
      ENDIF.

      INSERT zwo_chat FROM ls_reass_chat.
      COMMIT WORK AND WAIT.

      lv_reass_wo_c = lv_reass_aufnr.
      SHIFT lv_reass_wo_c LEFT DELETING LEADING '0'.

      " Push Notifikasi ke Rekan Teknisi Penerima (Non-blocking)
      IF lv_reass_sub_end IS NOT INITIAL.
        DATA: lo_reass_http TYPE REF TO if_http_client,
              lv_reass_json TYPE string,
              lv_reass_body TYPE string.

        IF lv_reass_note IS NOT INITIAL.
          lv_reass_body = |Tugas dialihkan dari { lv_reass_source_nm }: "{ lv_reass_note }"|.
        ELSE.
          lv_reass_body = |Tugas dialihkan dari { lv_reass_source_nm }. Buka tugas sekarang!|.
        ENDIF.

        CONCATENATE
          `{`
          `"endpoint":"` lv_reass_sub_end `",`
          `"p256dh":"` lv_reass_sub_p256dh `",`
          `"auth":"` lv_reass_sub_auth `",`
          `"title":"Pelimpahan Tugas WO #` lv_reass_wo_c `",`
          `"body":"` lv_reass_body `",`
          `"url":"mekanik_wo_detail.htm?aufnr=` lv_reass_aufnr `"`
          `}` INTO lv_reass_json.

        CALL METHOD cl_http_client=>create_by_url
          EXPORTING url = 'http://192.168.254.167:3000/kirim-notif'
          IMPORTING client = lo_reass_http
          EXCEPTIONS OTHERS = 1.

        IF sy-subrc = 0 AND lo_reass_http IS BOUND.
          lo_reass_http->request->set_method( 'POST' ).
          lo_reass_http->request->set_content_type( 'application/json' ).
          lo_reass_http->request->set_cdata( lv_reass_json ).
          CALL METHOD lo_reass_http->send EXPORTING timeout = 1 EXCEPTIONS OTHERS = 1.
          lo_reass_http->close( ).
        ENDIF.
      ENDIF.

      gv_message =
        |BERHASIL! Work Order #{ lv_reass_wo_c } telah berhasil dialihkan ke { lv_reass_target_nm }.|.
      navigation->set_parameter( name = 'nik' value = lv_secure_nik ).
      navigation->set_parameter( name = 'msg' value = gv_message ).
      navigation->goto_page( 'mekanik_task_list.htm' ).
      RETURN.
    ENDIF.

  ENDIF.

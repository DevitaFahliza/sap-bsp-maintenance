*----------------------------------------------------------------------*
* BSP Event Handler: OnInitialization (100% BULLETPROOF CLIENT-SIDE)
*----------------------------------------------------------------------*

" =======================================================
" TYPE DEFINITIONS (ALL AT TOP LEVEL - ABAP REQUIREMENT)
" =======================================================
TYPES: BEGIN OF ty_objnr,
         objnr TYPE j_objnr,
       END OF ty_objnr.

TYPES: BEGIN OF ty_aufnr_key,
         aufnr TYPE aufnr,
       END OF ty_aufnr_key.

TYPES: BEGIN OF ty_equnr_key,
         equnr TYPE equnr,
       END OF ty_equnr_key.

TYPES: BEGIN OF ty_adm_esc,
         qmnum  TYPE viqmel-qmnum,
         qmtxt  TYPE viqmel-qmtxt,
         equnr  TYPE viqmel-equnr,
         tplnr  TYPE viqmel-tplnr,
         iwerk  TYPE viqmel-iwerk,
         priok  TYPE viqmel-priok,
         qmdat  TYPE viqmel-qmdat,
         mzeit  TYPE viqmel-mzeit,
         erdat  TYPE viqmel-erdat,
         erzeit TYPE viqmel-erzeit,
         objnr  TYPE viqmel-objnr,
       END OF ty_adm_esc.

" =======================================================
" 1. AUTHENTICATION & AUTHORIZATION PROTECTION
" =======================================================
DATA: lv_secure_nik TYPE string,
      lv_role       TYPE string,
      lv_session    TYPE string.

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

SELECT SINGLE user_role INTO @lv_user_role FROM zuser_maint WHERE nik = @lv_secure_nik.
IF lv_user_role <> 'ADMINISTRATOR' AND lv_user_role <> 'VIEWER' AND lv_user_role <> 'Viewer'.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

* =================================================================
* CATCH ?fm= FROM URL, SET gv_message, THEN CLEAN REDIRECT
* =================================================================
DATA: lv_fm TYPE string.
lv_fm = request->get_form_field( 'fm' ).
IF lv_fm IS NOT INITIAL.
  IF lv_fm(3) = 'OK~'.
    gv_message = lv_fm+3.
  ELSE.
    gv_message = |FAILED! { lv_fm+4 }|.
  ENDIF.
ENDIF.

* =================================================================
* READ ACTIVE PLANT FROM BROWSER COOKIE
* =================================================================
DATA: lv_active_plant TYPE string.
request->get_cookie( EXPORTING name = 'ACTIVE_PLANT' IMPORTING value = lv_active_plant ).

IF lv_active_plant IS INITIAL.
  DATA: lv_auth_plant TYPE string, lt_plants TYPE TABLE OF string.
  SELECT SINGLE auth_plant INTO @lv_auth_plant FROM zuser_maint WHERE nik = @lv_secure_nik.
  IF sy-subrc = 0 AND lv_auth_plant IS NOT INITIAL.
    REPLACE ALL OCCURRENCES OF ` ` IN lv_auth_plant WITH ``.
    SPLIT lv_auth_plant AT ',' INTO TABLE lt_plants.
    READ TABLE lt_plants INTO lv_active_plant INDEX 1.
  ENDIF.
ENDIF.

CLEAR gv_is_ajax.

* =================================================================
* INTERCEPTOR AJAX & DATA FETCH
* =================================================================
DATA: lv_action TYPE string.
lv_action = request->get_form_field( 'action' ).

DATA: lv_start_val  TYPE string,
      lv_end_val    TYPE string,
      lv_sap_start  TYPE datum,
      lv_sap_end    TYPE datum,
      lv_temp_start TYPE string,
      lv_temp_end   TYPE string,
      lv_start_year TYPE datum.

lv_start_val = request->get_form_field( 'filter_start' ).
lv_end_val   = request->get_form_field( 'filter_end' ).

  IF lv_start_val IS NOT INITIAL AND lv_end_val IS NOT INITIAL.
    lv_temp_start = lv_start_val.
    lv_temp_end   = lv_end_val.
    REPLACE ALL OCCURRENCES OF '-' IN lv_temp_start WITH ''.
    REPLACE ALL OCCURRENCES OF '-' IN lv_temp_end WITH ''.
    lv_sap_start = lv_temp_start.
    lv_sap_end   = lv_temp_end.
  ENDIF.

  " =================================================================
  " FAST AUTO-ESCALATION SWEEPER (>15 MENIT FALLBACK KE PIC UNIT)
  " =================================================================
  DATA: lt_adm_esc       TYPE TABLE OF ty_adm_esc,
        ls_adm_esc       TYPE ty_adm_esc,
        lv_adm_dlim      TYPE dats,
        lv_adm_el_sec    TYPE i,
        lv_adm_n_date    TYPE dats,
        lv_adm_n_time    TYPE uzeit,
        lv_adm_floc_u    TYPE string,
        lv_adm_unit      TYPE string,
        lv_adm_pic_nik   TYPE zuser_maint-nik,
        lv_adm_pic_nm    TYPE string,
        lv_adm_esc_cnt   TYPE i,
        lv_adm_wc        TYPE arbpl,
        lv_adm_pln       TYPE ingrp,
        lv_adm_aufnr     TYPE aufnr,
        lt_adm_ret       TYPE TABLE OF bapiret2,
        ls_adm_chat      TYPE zwo_chat,
        lt_adm_noco      TYPE TABLE OF ty_objnr,
        lv_adm_short_txt TYPE string,
        lv_adm_auart     TYPE aufart,
        lv_adm_mekanik   TYPE char10.

  lv_adm_dlim = sy-datum - 7.
  SELECT qmnum, qmtxt, equnr, tplnr, iwerk, priok, qmdat, mzeit, erdat, erzeit, objnr
    FROM viqmel
    INTO TABLE @lt_adm_esc
    UP TO 20 ROWS
    WHERE qmart = 'Z1'
      AND aufnr = @space
      AND erdat >= @lv_adm_dlim
    ORDER BY erdat ASCENDING, erzeit ASCENDING.

  IF lt_adm_esc IS NOT INITIAL.
    SELECT objnr FROM jest INTO TABLE @lt_adm_noco
      FOR ALL ENTRIES IN @lt_adm_esc
      WHERE objnr = @lt_adm_esc-objnr
        AND ( stat = 'I0072' OR stat = 'I0076' )
        AND inact = @space.
    IF lt_adm_noco IS NOT INITIAL.
      SORT lt_adm_noco BY objnr.
      LOOP AT lt_adm_noco INTO DATA(ls_anc).
        DELETE lt_adm_esc WHERE objnr = ls_anc-objnr.
      ENDLOOP.
    ENDIF.

    LOOP AT lt_adm_esc INTO ls_adm_esc.
      IF lv_adm_esc_cnt >= 5.
        EXIT.
      ENDIF.

      " Resolve plant & floc jika initial
      DATA: lv_adm_eq_invnr TYPE invnr,
            lv_adm_eq_ktx   TYPE string.
      CLEAR: lv_adm_eq_invnr, lv_adm_eq_ktx.
      IF ls_adm_esc-equnr IS NOT INITIAL.
        SELECT SINGLE tplnr, iwerk, invnr, eqktx FROM v_equi
          INTO ( @ls_adm_esc-tplnr, @ls_adm_esc-iwerk,
                 @lv_adm_eq_invnr, @lv_adm_eq_ktx )
          WHERE equnr = @ls_adm_esc-equnr AND datbi = '99991231'.
      ENDIF.

      DATA: lv_it_plant TYPE werks_d.
      CLEAR lv_it_plant.
      IF ls_adm_esc-iwerk IS NOT INITIAL.
        lv_it_plant = ls_adm_esc-iwerk.
      ELSEIF ls_adm_esc-tplnr CS '1-'. lv_it_plant = '1000'.
      ELSEIF ls_adm_esc-tplnr CS '2-'. lv_it_plant = '2000'.
      ELSE. lv_it_plant = lv_active_plant.
      ENDIF.

      IF lv_it_plant <> lv_active_plant.
        CONTINUE.
      ENDIF.

      " Hitung durasi antrian (detik)
      lv_adm_n_date = ls_adm_esc-erdat.
      IF lv_adm_n_date IS INITIAL. lv_adm_n_date = ls_adm_esc-qmdat. ENDIF.
      lv_adm_n_time = ls_adm_esc-erzeit.
      IF lv_adm_n_time IS INITIAL. lv_adm_n_time = ls_adm_esc-mzeit. ENDIF.
      lv_adm_el_sec = ( sy-datum - lv_adm_n_date ) * 86400 + ( sy-uzeit - lv_adm_n_time ).
      IF lv_adm_el_sec < 900.
        " Masih dalam 15 menit
        CONTINUE.
      ENDIF.

      " Tentukan Unit Kerusakan (Cek Floc + Master Equipment GD035/MOCKUP)
      CONCATENATE ls_adm_esc-tplnr lv_adm_eq_invnr lv_adm_eq_ktx ls_adm_esc-qmtxt
        INTO lv_adm_floc_u SEPARATED BY space.
      TRANSLATE lv_adm_floc_u TO UPPER CASE.
      CLEAR: lv_adm_unit, lv_adm_pic_nik, lv_adm_pic_nm.

      IF lv_adm_floc_u CS 'MOCKUP' OR lv_adm_floc_u CS 'MOCK UP' OR lv_adm_floc_u CS 'GD035'.
        lv_adm_unit = 'MOCKUP'.
      ELSEIF lv_adm_floc_u CS 'LOBBY'.
        lv_adm_unit = 'LOBBY'.
      ELSEIF ( lv_it_plant = '1000' OR lv_adm_floc_u CS '1-' ) AND lv_adm_floc_u CS 'GENERAL'.
        lv_adm_unit = 'GENERAL'.
      ELSEIF lv_adm_floc_u CS 'FWH' OR lv_adm_floc_u CS 'FG WAREHOUSE'
          OR lv_adm_floc_u CS 'GUDANG JADI' OR lv_adm_floc_u CS 'GD. JADI'
          OR lv_adm_floc_u CS 'GD JADI'.
        lv_adm_unit = 'FWH'.
      ELSEIF lv_it_plant = '1000' OR lv_adm_floc_u CS '1-'.
        IF lv_adm_floc_u CS 'METAL'.
          lv_adm_unit = 'METAL'.
        ELSEIF lv_adm_floc_u CS 'SAWMILL' OR lv_adm_floc_u CS 'SLICER'.
          lv_adm_unit = 'SAWMILL'.
        ELSEIF lv_adm_floc_u CS 'PANELING'.
          lv_adm_unit = 'PANELING'.
        ELSEIF lv_adm_floc_u CS 'OFFICE' OR lv_adm_floc_u CS 'UTILITY'
            OR lv_adm_floc_u CS 'UTILITIES' OR lv_adm_floc_u CS 'FACTORY'.
          lv_adm_unit = 'OFFICE'.
        ELSE.
          lv_adm_unit = 'WW'.
        ENDIF.
      ELSEIF lv_it_plant = '2000' OR lv_adm_floc_u CS '2-'.
        IF lv_adm_floc_u CS 'METAL'.
          lv_adm_unit = 'METAL'.
        ELSEIF lv_adm_floc_u CS 'CHAIR'.
          lv_adm_unit = 'CHAIR'.
        ELSEIF lv_adm_floc_u CS 'PAINTING' OR lv_adm_floc_u CS 'FINISHING'
            OR lv_adm_floc_u CS 'CARTON' OR lv_adm_floc_u CS 'KARTON' OR lv_adm_floc_u CS 'PACKING'.
          lv_adm_unit = 'PAINTING'.
        ELSEIF lv_adm_floc_u CS 'BUILDING' OR lv_adm_floc_u CS 'OFFICE'
            OR lv_adm_floc_u CS 'UTILITY' OR lv_adm_floc_u CS 'UTILITIES'
            OR lv_adm_floc_u CS 'GENERAL'.
          lv_adm_unit = 'BUILDING'.
        ELSE.
          lv_adm_unit = 'CASEGOOD'.
        ENDIF.
      ELSE.
        lv_adm_unit = 'GENERAL'.
      ENDIF.

      " Tentukan PIC Unit
      IF lv_adm_unit = 'MOCKUP' OR lv_adm_unit = 'LOBBY' OR lv_adm_unit = 'GENERAL'.
        lv_adm_pic_nik = '10008976'. lv_adm_pic_nm = 'Muhammad Zaky Kamal'.
      ELSEIF lv_adm_unit = 'FWH'.
        lv_adm_pic_nik = '10008412'. lv_adm_pic_nm = 'Kelvin Erlangga'.
      ELSEIF lv_it_plant = '1000'.
        IF lv_adm_unit = 'METAL'.
          lv_adm_pic_nik = '10000144'. lv_adm_pic_nm = 'Annas Ardiansyah'.
        ELSEIF lv_adm_unit = 'WW'.
          lv_adm_pic_nik = '10000063'. lv_adm_pic_nm = 'Sulianto'.
        ELSEIF lv_adm_unit = 'PANELING'.
          lv_adm_pic_nik = '10000126'. lv_adm_pic_nm = 'Rudy Hadi Purnomo'.
        ELSEIF lv_adm_unit = 'SAWMILL'.
          lv_adm_pic_nik = '10000015'. lv_adm_pic_nm = 'Moh. Roji'.
        ELSEIF lv_adm_unit = 'OFFICE'.
          lv_adm_pic_nik = '10000011'. lv_adm_pic_nm = 'Rudi Antoni'.
        ENDIF.
      ELSEIF lv_it_plant = '2000'.
        IF lv_adm_unit = 'METAL'.
          lv_adm_pic_nik = '10000144'. lv_adm_pic_nm = 'Annas Ardiansyah'.
        ELSEIF lv_adm_unit = 'CASEGOOD'.
          lv_adm_pic_nik = '10008123'. lv_adm_pic_nm = 'Fernanda Syafyuda'.
        ELSEIF lv_adm_unit = 'CHAIR'.
          lv_adm_pic_nik = '10000541'. lv_adm_pic_nm = 'Slamet Ridwan'.
        ELSEIF lv_adm_unit = 'PAINTING'.
          lv_adm_pic_nik = '10000417'. lv_adm_pic_nm = 'Eko Haryo Budi P'.
        ELSEIF lv_adm_unit = 'BUILDING'.
          lv_adm_pic_nik = '10000591'. lv_adm_pic_nm = 'Jainul Arifin'.
        ENDIF.
      ENDIF.

      IF lv_adm_pic_nik IS INITIAL.
        CONTINUE.
      ENDIF.

      " Work Center Maintenance & Planner Group
      IF lv_it_plant = '3000'. lv_adm_pln = '30'. lv_adm_wc = 'PMKM006'.
      ELSEIF lv_it_plant = '2000'. lv_adm_pln = '20'. lv_adm_wc = 'PMKM004'.
      ELSE. lv_adm_pln = '10'. lv_adm_wc = 'PMKM002'.
      ENDIF.

      lv_adm_short_txt = ls_adm_esc-qmtxt.
      lv_adm_auart     = 'Z001'.
      lv_adm_mekanik   = lv_adm_pic_nik.

      CLEAR: lv_adm_aufnr, lt_adm_ret.
      CALL FUNCTION 'ZFM_CREATE_ORDER_IW34_KELVIN'
        EXPORTING
          iv_notif_no      = ls_adm_esc-qmnum
          iv_equipment     = ls_adm_esc-equnr
          iv_order_type    = lv_adm_auart
          iv_short_text    = lv_adm_short_txt
          iv_plant         = lv_it_plant
          iv_work_center   = lv_adm_wc
          iv_start_date    = sy-datum
          iv_start_time    = sy-uzeit
          iv_planner_group = lv_adm_pln
          iv_mekanik       = lv_adm_mekanik
          iv_lokasi        = ls_adm_esc-tplnr
        IMPORTING
          ev_order_no      = lv_adm_aufnr
        TABLES
          et_return        = lt_adm_ret.

      IF lv_adm_aufnr IS NOT INITIAL AND lv_adm_aufnr(1) <> '%'.
        lv_adm_esc_cnt = lv_adm_esc_cnt + 1.

        " AUTO-RELEASE: Pastikan WO eskalasi langsung berstatus RELEASED (I0002)
        DATA: lv_adme_objnr TYPE jsto-objnr,
              lv_adme_rel   TYPE jest-stat.
        lv_adme_objnr = 'OR' && lv_adm_aufnr.
        SELECT SINGLE stat FROM jest INTO lv_adme_rel
          WHERE objnr = lv_adme_objnr AND stat = 'I0002' AND inact = space.
        IF sy-subrc <> 0 OR lv_adme_rel IS INITIAL.
          DATA: lt_adme_rel_m TYPE TABLE OF bapi_alm_order_method,
                ls_adme_rel_m TYPE bapi_alm_order_method,
                lt_adme_rel_h TYPE TABLE OF bapi_alm_order_headers_i,
                ls_adme_rel_h TYPE bapi_alm_order_headers_i,
                lt_adme_rel_r TYPE TABLE OF bapiret2.

          CLEAR: lt_adme_rel_m, lt_adme_rel_h, lt_adme_rel_r.
          ls_adme_rel_m-refnumber  = '000001'.
          ls_adme_rel_m-objecttype = 'HEADER'.
          ls_adme_rel_m-method     = 'RELEASE'.
          ls_adme_rel_m-objectkey  = lv_adm_aufnr.
          APPEND ls_adme_rel_m TO lt_adme_rel_m.

          ls_adme_rel_m-refnumber  = '000001'.
          ls_adme_rel_m-objecttype = ''.
          ls_adme_rel_m-method     = 'SAVE'.
          ls_adme_rel_m-objectkey  = lv_adm_aufnr.
          APPEND ls_adme_rel_m TO lt_adme_rel_m.

          ls_adme_rel_h-orderid = lv_adm_aufnr.
          APPEND ls_adme_rel_h TO lt_adme_rel_h.

          CALL FUNCTION 'BAPI_ALM_ORDER_MAINTAIN'
            TABLES
              it_methods = lt_adme_rel_m
              it_header  = lt_adme_rel_h
              return     = lt_adme_rel_r.
          CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.
        ENDIF.

        ls_adm_chat-mandt     = sy-mandt.
        ls_adm_chat-aufnr     = lv_adm_aufnr.
        ls_adm_chat-timestamp = sy-datum && sy-uzeit.
        ls_adm_chat-sender    = 'SYSTEM'.
        ls_adm_chat-role      = 'SYSTEM'.
        ls_adm_chat-message   =
          |[ESKALASI 15 MENIT] Tidak ada klaim dlm 15 mnt. | &&
          |WO dialihkan ke PIC: { lv_adm_pic_nm } ({ lv_adm_pic_nik }).|.
        MODIFY zwo_chat FROM ls_adm_chat.
        COMMIT WORK.
      ENDIF.
    ENDLOOP.
  ENDIF.

  CLEAR gt_qmel.

  IF lv_sap_start IS NOT INITIAL AND lv_sap_end IS NOT INITIAL.
    SELECT * FROM viqmel INTO TABLE gt_qmel
      WHERE qmart = 'Z1'
        AND iwerk = lv_active_plant
        AND qmdat BETWEEN lv_sap_start AND lv_sap_end
      ORDER BY qmnum DESCENDING.
  ELSE.
    lv_start_year = sy-datum(4) && '0101'.

    SELECT * FROM viqmel INTO TABLE gt_qmel UP TO 300 ROWS
      WHERE qmart = 'Z1'
        AND iwerk = lv_active_plant
        AND qmdat >= lv_start_year
      ORDER BY qmnum DESCENDING.
  ENDIF.

IF lv_action = 'get_data'.
  gv_is_ajax = 'X'.

  " Collect Keys
  DATA: lt_objnr_notif TYPE TABLE OF ty_objnr,
        lt_aufnr_wo    TYPE TABLE OF ty_aufnr_key,
        lt_equnr_keys  TYPE TABLE OF ty_equnr_key.

  DATA: gs_qmel_collect LIKE LINE OF gt_qmel.

  LOOP AT gt_qmel INTO gs_qmel_collect.
    IF gs_qmel_collect-objnr IS NOT INITIAL.
      APPEND VALUE #( objnr = gs_qmel_collect-objnr ) TO lt_objnr_notif.
    ENDIF.
    IF gs_qmel_collect-aufnr IS NOT INITIAL.
      APPEND VALUE #( aufnr = gs_qmel_collect-aufnr ) TO lt_aufnr_wo.
    ENDIF.
    IF gs_qmel_collect-equnr IS NOT INITIAL.
      APPEND VALUE #( equnr = gs_qmel_collect-equnr ) TO lt_equnr_keys.
    ENDIF.
  ENDLOOP.

  SORT lt_objnr_notif BY objnr. DELETE ADJACENT DUPLICATES FROM lt_objnr_notif.
  SORT lt_aufnr_wo BY aufnr.    DELETE ADJACENT DUPLICATES FROM lt_aufnr_wo.
  SORT lt_equnr_keys BY equnr.  DELETE ADJACENT DUPLICATES FROM lt_equnr_keys.

  TYPES: BEGIN OF ty_json_jest, objnr TYPE j_objnr, stat TYPE j_status, END OF ty_json_jest.
  TYPES: BEGIN OF ty_json_aufk, aufnr TYPE aufnr, objnr TYPE aufk-objnr, END OF ty_json_aufk.
  TYPES: BEGIN OF ty_json_equi, equnr TYPE equnr, invnr TYPE equi-invnr, END OF ty_json_equi.
  TYPES: BEGIN OF ty_json_eqkt, equnr TYPE equnr, eqktx TYPE eqkt-eqktx, END OF ty_json_eqkt.

  DATA: lt_j_notif TYPE TABLE OF ty_json_jest,
        lt_j_wo    TYPE TABLE OF ty_json_jest,
        lt_a_db    TYPE TABLE OF ty_json_aufk,
        lt_e_db    TYPE TABLE OF ty_json_equi,
        lt_ek_db   TYPE TABLE OF ty_json_eqkt.

  IF lt_objnr_notif IS NOT INITIAL.
    SELECT objnr, stat FROM jest INTO TABLE @lt_j_notif
      FOR ALL ENTRIES IN @lt_objnr_notif
      WHERE objnr = @lt_objnr_notif-objnr AND stat = 'I0072' AND inact = @space.
  ENDIF.

  IF lt_aufnr_wo IS NOT INITIAL.
    SELECT aufnr, objnr FROM aufk INTO TABLE @lt_a_db
      FOR ALL ENTRIES IN @lt_aufnr_wo
      WHERE aufnr = @lt_aufnr_wo-aufnr.
  ENDIF.

  IF lt_a_db IS NOT INITIAL.
    SELECT objnr, stat FROM jest INTO TABLE @lt_j_wo
      FOR ALL ENTRIES IN @lt_a_db
      WHERE objnr = @lt_a_db-objnr AND stat = 'I0045' AND inact = @space.
  ENDIF.

  IF lt_equnr_keys IS NOT INITIAL.
    SELECT equnr, invnr FROM equi INTO TABLE @lt_e_db
      FOR ALL ENTRIES IN @lt_equnr_keys
      WHERE equnr = @lt_equnr_keys-equnr.

    SELECT equnr, eqktx FROM eqkt INTO TABLE @lt_ek_db
      FOR ALL ENTRIES IN @lt_equnr_keys
      WHERE equnr = @lt_equnr_keys-equnr AND spras = @sy-langu.
  ENDIF.

  " SECURITY FIX: Menggunakan NON-UNIQUE KEY agar aman 100% dari potensi duplicate key crash
  DATA: lt_j_notif_idx TYPE SORTED TABLE OF ty_json_jest WITH NON-UNIQUE KEY objnr,
        lt_a_idx       TYPE SORTED TABLE OF ty_json_aufk WITH NON-UNIQUE KEY aufnr,
        lt_j_wo_idx    TYPE SORTED TABLE OF ty_json_jest WITH NON-UNIQUE KEY objnr,
        lt_e_idx       TYPE SORTED TABLE OF ty_json_equi WITH NON-UNIQUE KEY equnr,
        lt_ek_idx      TYPE SORTED TABLE OF ty_json_eqkt WITH NON-UNIQUE KEY equnr.

  lt_j_notif_idx = lt_j_notif.
  lt_a_idx       = lt_a_db.
  lt_j_wo_idx    = lt_j_wo.
  lt_e_idx       = lt_e_db.
  lt_ek_idx      = lt_ek_db.

  DATA: lv_qmnum_disp    TYPE string,
        lv_equnr_disp    TYPE string,
        lv_aufnr_disp    TYPE string,
        lv_aufnr_raw     TYPE string,
        lv_invnr         TYPE equi-invnr,
        lv_eqktx         TYPE eqkt-eqktx,
        lv_tplnr_disp    TYPE string,
        lv_kategori      TYPE string,
        lv_state_ui      TYPE string,
        lv_wo_state_ui   TYPE string,
        lv_is_closed     TYPE abap_bool,
        lv_row_json      TYPE string,
        lt_json_rows     TYPE TABLE OF string,
        lv_final_json    TYPE string.

  DATA: ls_a_cache  TYPE ty_json_aufk,
        ls_e_cache  TYPE ty_json_equi,
        ls_ek_cache TYPE ty_json_eqkt.

  LOOP AT gt_qmel INTO gs_qmel.
    lv_is_closed   = abap_false.
    lv_wo_state_ui = ''.

    READ TABLE lt_j_notif_idx TRANSPORTING NO FIELDS WITH KEY objnr = gs_qmel-objnr.
    IF sy-subrc = 0.
      lv_is_closed = abap_true.
    ELSEIF gs_qmel-aufnr IS NOT INITIAL.
      READ TABLE lt_a_idx INTO ls_a_cache WITH KEY aufnr = gs_qmel-aufnr.
      IF sy-subrc = 0.
        READ TABLE lt_j_wo_idx TRANSPORTING NO FIELDS WITH KEY objnr = ls_a_cache-objnr.
        IF sy-subrc = 0.
          lv_is_closed = abap_true.
        ENDIF.
      ENDIF.
    ENDIF.

    IF lv_is_closed = abap_true.
      lv_state_ui    = 'TECO'.
      lv_wo_state_ui = 'TECO'.
    ELSEIF gs_qmel-aufnr IS INITIAL.
      lv_state_ui    = 'OPEN'.
      lv_wo_state_ui = ''.
    ELSE.
      lv_state_ui = 'PROCESSED'.
      lv_wo_state_ui = 'OUTSTANDING'.
    ENDIF.

    lv_qmnum_disp = gs_qmel-qmnum. SHIFT lv_qmnum_disp LEFT DELETING LEADING '0'.
    lv_equnr_disp = gs_qmel-equnr. SHIFT lv_equnr_disp LEFT DELETING LEADING '0'.
    lv_aufnr_raw  = gs_qmel-aufnr.
    lv_aufnr_disp = gs_qmel-aufnr. SHIFT lv_aufnr_disp LEFT DELETING LEADING '0'.

    CLEAR: lv_invnr, lv_eqktx.
    IF gs_qmel-equnr IS NOT INITIAL.
      READ TABLE lt_e_idx INTO ls_e_cache WITH KEY equnr = gs_qmel-equnr.
      IF sy-subrc = 0. lv_invnr = ls_e_cache-invnr. ENDIF.
      READ TABLE lt_ek_idx INTO ls_ek_cache WITH KEY equnr = gs_qmel-equnr.
      IF sy-subrc = 0. lv_eqktx = ls_ek_cache-eqktx. ENDIF.
    ENDIF.

    " ============================================================
    " REVISI UTAMA: SANITASI STRING DARI KARAKTER ENTER / TAB / BACKSLASH
    " ============================================================
    REPLACE ALL OCCURRENCES OF `\` IN gs_qmel-qmtxt WITH `\\`.
    REPLACE ALL OCCURRENCES OF `"` IN gs_qmel-qmtxt WITH `\"`.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN gs_qmel-qmtxt WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN gs_qmel-qmtxt WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>horizontal_tab IN gs_qmel-qmtxt WITH ` `.

    REPLACE ALL OCCURRENCES OF `\` IN lv_eqktx WITH `\\`.
    REPLACE ALL OCCURRENCES OF `"` IN lv_eqktx WITH `\"`.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN lv_eqktx WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_eqktx WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>horizontal_tab IN lv_eqktx WITH ` `.

    IF gs_qmel-tplnr IS NOT INITIAL AND gs_qmel-equnr IS INITIAL.
      lv_kategori = 'GEDUNG'.
    ELSE.
      lv_kategori = 'MESIN'.
    ENDIF.

    lv_tplnr_disp = gs_qmel-tplnr.
    REPLACE ALL OCCURRENCES OF `\` IN lv_tplnr_disp WITH `\\`.
    REPLACE ALL OCCURRENCES OF `"` IN lv_tplnr_disp WITH `\"`.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN lv_tplnr_disp WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_tplnr_disp WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>horizontal_tab IN lv_tplnr_disp WITH ` `.

    " Gunakan CONCATENATE murni demi stabilitas performa memori core SAP
    CONCATENATE '{'
      '"qmnum":"' gs_qmel-qmnum '",'
      '"qmnum_disp":"' lv_qmnum_disp '",'
      '"qmtxt":"' gs_qmel-qmtxt '",'
      '"qmdat_disp":"' gs_qmel-qmdat+6(2) '.' gs_qmel-qmdat+4(2) '.' gs_qmel-qmdat(4) '",'
      '"mzeit_disp":"' gs_qmel-mzeit(2) ':' gs_qmel-mzeit+2(2) '",'
      '"invnr":"' lv_invnr '",'
      '"eqktx":"' lv_eqktx '",'
      '"equnr_disp":"' lv_equnr_disp '",'
      '"tplnr":"' lv_tplnr_disp '",'
      '"kategori":"' lv_kategori '",'
      '"priok":"' gs_qmel-priok '",'
      '"state_ui":"' lv_state_ui '",'
      '"wo_state_ui":"' lv_wo_state_ui '",'
      '"aufnr_disp":"' lv_aufnr_disp '",'
      '"aufnr_raw":"' lv_aufnr_raw '"'
    '}' INTO lv_row_json.

    APPEND lv_row_json TO lt_json_rows.
  ENDLOOP.

  DATA: lv_line_tmp TYPE string.
  lv_final_json = '['.
  LOOP AT lt_json_rows INTO lv_line_tmp.
    IF sy-tabix = 1.
      lv_final_json = lv_final_json && lv_line_tmp.
    ELSE.
      lv_final_json = lv_final_json && ',' && lv_line_tmp.
    ENDIF.
  ENDLOOP.
  lv_final_json = lv_final_json && ']'.

  response->set_header_field( name = 'Content-Type' value = 'application/json' ).
  response->set_cdata( data = lv_final_json ).
  RETURN.
ENDIF.

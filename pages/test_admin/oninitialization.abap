*----------------------------------------------------------------------*
* BSP Event Handler: OnInitialization (HIGH SPEED & NO SYNTAX ERROR)
* Page: test_admin.htm (ringkasan Mesin vs Fasilitas Gedung)
*----------------------------------------------------------------------*

" =======================================================
" TYPE DEFINITIONS
" =======================================================
TYPES: BEGIN OF ty_objnr,
         objnr TYPE j_objnr,
       END OF ty_objnr.

TYPES: BEGIN OF ty_aufnr_key,
         aufnr TYPE aufnr,
       END OF ty_aufnr_key.

TYPES: BEGIN OF ty_rsnum_key,
         rsnum TYPE rsnum,
       END OF ty_rsnum_key.

TYPES: BEGIN OF ty_aufnr_rsnum_map,
         aufnr TYPE aufnr,
         rsnum TYPE rsnum,
       END OF ty_aufnr_rsnum_map.

TYPES: BEGIN OF ty_aufpl_key,
         aufpl TYPE viaufks-aufpl,
       END OF ty_aufpl_key.

TYPES: BEGIN OF ty_qmel_min,
         qmnum TYPE qmnum,
         objnr TYPE j_objnr,
         aufnr TYPE aufnr,
         equnr TYPE equnr,
         tplnr TYPE tplnr,
       END OF ty_qmel_min.

TYPES: BEGIN OF ty_aufk_min,
         aufnr TYPE aufnr,
         objnr TYPE j_objnr,
         aufpl TYPE viaufks-aufpl,
         idat2 TYPE viaufks-idat2,
         ktext TYPE viaufks-ktext,
         equnr TYPE equnr,
         tplnr TYPE tplnr,
       END OF ty_aufk_min.

TYPES: BEGIN OF ty_stat_txt,
         objnr TYPE j_objnr,
         txt04 TYPE tj02t-txt04,
       END OF ty_stat_txt.

TYPES: BEGIN OF ty_status_map,
         objnr     TYPE j_objnr,
         sys_text  TYPE string,
         user_text TYPE string,
       END OF ty_status_map.

" =======================================================
" 1. AUTHENTICATION & AUTHORIZATION
" =======================================================
DATA: lv_secure_nik TYPE string,
      lv_role        TYPE string,
      lv_session     TYPE string,
      lv_user_role   TYPE string.

lv_session = runtime->session_id.

cl_bsp_server_side_cookie=>get_server_cookie(
  EXPORTING
    name                    = 'AUTH_COOKIE'
    application_name        = runtime->application_name
    application_namespace   = runtime->application_namespace
    username                = space
    session_id              = lv_session
    data_name               = 'USER_NIK'
  CHANGING
    data_value              = lv_secure_nik
).

IF lv_secure_nik IS INITIAL.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

SELECT SINGLE user_role FROM zuser_maint INTO @lv_role
  WHERE nik = @lv_secure_nik.

IF lv_role <> 'ADMINISTRATOR' AND lv_role <> 'VIEWER' AND lv_role <> 'Viewer'.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

lv_user_role = lv_role.

" =======================================================
" 2. READ ACTIVE PLANT (PRIORITAS DARI URL PARAMETER AJAX, LALU COOKIE)
" =======================================================
DATA: lv_active_plant TYPE string.
lv_active_plant = request->get_form_field( 'plant' ).

IF lv_active_plant IS INITIAL.
  request->get_cookie( EXPORTING name = 'ACTIVE_PLANT' IMPORTING value = lv_active_plant ).
ENDIF.

IF lv_active_plant IS INITIAL.
  DATA: lv_auth_plant_default TYPE string,
        lt_plants             TYPE TABLE OF string.
  SELECT SINGLE auth_plant FROM zuser_maint INTO @lv_auth_plant_default
    WHERE nik = @lv_secure_nik.
  REPLACE ALL OCCURRENCES OF ` ` IN lv_auth_plant_default WITH ``.
  SPLIT lv_auth_plant_default AT ',' INTO TABLE lt_plants.
  READ TABLE lt_plants INTO lv_active_plant INDEX 1.
ENDIF.

CLEAR gv_is_ajax.

" =======================================================
" INTERCEPTOR AJAX
" =======================================================
DATA: lv_action TYPE string,
      lv_json   TYPE string.

lv_action = request->get_form_field( 'action' ).

IF lv_action = 'get_counters'.
  gv_is_ajax = 'X'.

  DATA: lv_start_year TYPE datum.
  lv_start_year = sy-datum(4) && '0101'.

  " -------------------------------------------------------
  " 1. USERS & ASSETS COUNTER
  " -------------------------------------------------------
  DATA: lv_count_usr    TYPE i,
        lv_count_ast    TYPE i,
        lv_plant_filter TYPE string.

  lv_plant_filter = '%' && lv_active_plant && '%'.

  SELECT COUNT( * ) FROM zuser_maint INTO @lv_count_usr
    WHERE auth_plant LIKE @lv_plant_filter.
  gv_user_count = lv_count_usr.

  SELECT COUNT( * ) FROM iloa INTO @lv_count_ast
    WHERE swerk = @lv_active_plant.
  gv_asset_count = lv_count_ast.

  " -------------------------------------------------------
  " 2. NOTIFICATION COUNTER
  " -------------------------------------------------------
  DATA: lt_qmel     TYPE TABLE OF ty_qmel_min,
        ls_qmel_min TYPE ty_qmel_min.

  DATA: lv_req_open TYPE i VALUE 0,
        lv_req_wo   TYPE i VALUE 0,
        lv_req_noco TYPE i VALUE 0.

  " Hitungan khusus Fasilitas Gedung (Functional Location tanpa Equipment)
  DATA: lv_req_open_g TYPE i VALUE 0,
        lv_req_wo_g   TYPE i VALUE 0,
        lv_req_noco_g TYPE i VALUE 0,
        lv_is_gedung  TYPE abap_bool.

  " FIX: Menggunakan viqmel karena kolom iwerk terdefinisi di view ini
  SELECT qmnum, objnr, aufnr, equnr, tplnr FROM viqmel
    INTO CORRESPONDING FIELDS OF TABLE @lt_qmel
    UP TO 500 ROWS
    WHERE qmart = 'Z1'
      AND iwerk = @lv_active_plant
      AND qmdat >= @lv_start_year
    ORDER BY qmnum DESCENDING.

  gv_req_count = lines( lt_qmel ).

  IF lt_qmel IS NOT INITIAL.

    DATA: lt_notif_objnr TYPE TABLE OF ty_objnr.
    LOOP AT lt_qmel INTO ls_qmel_min.
      APPEND VALUE #( objnr = ls_qmel_min-objnr ) TO lt_notif_objnr.
    ENDLOOP.

    DATA: lt_jest_notif TYPE SORTED TABLE OF jest
            WITH NON-UNIQUE KEY objnr stat.

    SELECT objnr, stat FROM jest
      INTO CORRESPONDING FIELDS OF TABLE @lt_jest_notif
      FOR ALL ENTRIES IN @lt_notif_objnr
      WHERE objnr = @lt_notif_objnr-objnr
        AND inact = @space
        AND ( stat = 'I0072' OR stat = 'I0045' ).

    DATA: lt_notif_i0072 TYPE SORTED TABLE OF j_objnr
            WITH UNIQUE DEFAULT KEY.

    LOOP AT lt_jest_notif INTO DATA(ls_jn) WHERE stat = 'I0072'.
      INSERT ls_jn-objnr INTO TABLE lt_notif_i0072.
    ENDLOOP.

    DATA: lt_wo_keys TYPE TABLE OF ty_aufnr_key.
    LOOP AT lt_qmel INTO ls_qmel_min WHERE aufnr IS NOT INITIAL.
      APPEND VALUE #( aufnr = ls_qmel_min-aufnr ) TO lt_wo_keys.
    ENDLOOP.

    DATA: lt_teco_aufnr TYPE SORTED TABLE OF aufnr
            WITH UNIQUE DEFAULT KEY.

    IF lt_wo_keys IS NOT INITIAL.
      DATA: lt_aufk_teco TYPE TABLE OF ty_aufnr_key.

      SELECT a~aufnr FROM aufk AS a
        INNER JOIN jest AS b ON a~objnr = b~objnr
        INTO CORRESPONDING FIELDS OF TABLE @lt_aufk_teco
        FOR ALL ENTRIES IN @lt_wo_keys
        WHERE a~aufnr = @lt_wo_keys-aufnr
          AND b~stat  = 'I0045'
          AND b~inact = @space.

      LOOP AT lt_aufk_teco INTO DATA(ls_ateco).
        INSERT ls_ateco-aufnr INTO TABLE lt_teco_aufnr.
      ENDLOOP.

    ENDIF.

    LOOP AT lt_qmel INTO ls_qmel_min.
      lv_is_gedung = abap_false.
      IF ls_qmel_min-equnr IS INITIAL AND ls_qmel_min-tplnr IS NOT INITIAL.
        lv_is_gedung = abap_true.
      ENDIF.

      READ TABLE lt_notif_i0072 TRANSPORTING NO FIELDS
        WITH TABLE KEY table_line = ls_qmel_min-objnr.
      IF sy-subrc = 0.
        lv_req_noco = lv_req_noco + 1.
        IF lv_is_gedung = abap_true. lv_req_noco_g = lv_req_noco_g + 1. ENDIF.
      ELSEIF ls_qmel_min-aufnr IS NOT INITIAL.
        READ TABLE lt_teco_aufnr TRANSPORTING NO FIELDS
          WITH TABLE KEY table_line = ls_qmel_min-aufnr.
        IF sy-subrc = 0.
          lv_req_noco = lv_req_noco + 1.
          IF lv_is_gedung = abap_true. lv_req_noco_g = lv_req_noco_g + 1. ENDIF.
        ELSE.
          lv_req_wo = lv_req_wo + 1.
          IF lv_is_gedung = abap_true. lv_req_wo_g = lv_req_wo_g + 1. ENDIF.
        ENDIF.
      ELSE.
        lv_req_open = lv_req_open + 1.
        IF lv_is_gedung = abap_true. lv_req_open_g = lv_req_open_g + 1. ENDIF.
      ENDIF.
    ENDLOOP.

  ENDIF.

  gv_req_open_count = lv_req_open.
  gv_req_wo_count   = lv_req_wo.
  gv_req_noco_count = lv_req_noco.

  " -------------------------------------------------------
  " 3. WORK ORDER ACCURATE & ULTRA FAST CLASSIFICATION
  " -------------------------------------------------------
  DATA: lt_aufk      TYPE TABLE OF ty_aufk_min,
        ls_aufk_min  TYPE ty_aufk_min.

  DATA: lv_wo_rel    TYPE i VALUE 0,
        lv_wo_prog   TYPE i VALUE 0,
        lv_wo_hold   TYPE i VALUE 0,
        lv_wo_wait   TYPE i VALUE 0,
        lv_wo_teco   TYPE i VALUE 0,
        lv_valid_wos TYPE i VALUE 0.

  DATA: lv_wo_rel_g  TYPE i VALUE 0,
        lv_wo_prog_g TYPE i VALUE 0,
        lv_wo_hold_g TYPE i VALUE 0,
        lv_wo_wait_g TYPE i VALUE 0,
        lv_wo_teco_g TYPE i VALUE 0,
        lv_wo_is_g   TYPE abap_bool.

  SELECT aufnr, objnr, aufpl, idat2, ktext, equnr, tplnr FROM viaufks
    INTO CORRESPONDING FIELDS OF TABLE @lt_aufk
    UP TO 500 ROWS
    WHERE ( auart = 'Z001' OR auart = 'Z002' OR auart = 'Z004' )
      AND werks = @lv_active_plant
      AND erdat >= @lv_start_year
    ORDER BY erdat DESCENDING, aufnr DESCENDING.

  IF lt_aufk IS NOT INITIAL.

    " Cek assignment teknisi di afvc
    DATA: lt_aufpl_keys TYPE TABLE OF ty_aufpl_key,
          lt_afvc_valid TYPE SORTED TABLE OF ty_aufpl_key-aufpl
            WITH UNIQUE DEFAULT KEY.

    LOOP AT lt_aufk INTO ls_aufk_min WHERE aufpl IS NOT INITIAL.
      APPEND VALUE #( aufpl = ls_aufk_min-aufpl ) TO lt_aufpl_keys.
    ENDLOOP.

    IF lt_aufpl_keys IS NOT INITIAL.
      SELECT DISTINCT aufpl FROM afvc
        INTO TABLE @lt_afvc_valid
        FOR ALL ENTRIES IN @lt_aufpl_keys
        WHERE aufpl = @lt_aufpl_keys-aufpl
          AND pernr <> @space
          AND pernr <> '00000000'.
    ENDIF.

    " Ambil data spare part dari afko
    DATA: lt_wo_aufnr_keys TYPE TABLE OF ty_aufnr_key.
    LOOP AT lt_aufk INTO ls_aufk_min.
      APPEND VALUE #( aufnr = ls_aufk_min-aufnr ) TO lt_wo_aufnr_keys.
    ENDLOOP.

    DATA: lt_afko_data TYPE TABLE OF afko.
    SELECT rsnum, aufnr FROM afko
      INTO CORRESPONDING FIELDS OF TABLE @lt_afko_data
      FOR ALL ENTRIES IN @lt_wo_aufnr_keys
      WHERE aufnr = @lt_wo_aufnr_keys-aufnr.

    DATA: lt_rsnum_keys TYPE TABLE OF ty_rsnum_key.
    LOOP AT lt_afko_data INTO DATA(ls_afk) WHERE rsnum IS NOT INITIAL.
      APPEND VALUE #( rsnum = ls_afk-rsnum ) TO lt_rsnum_keys.
    ENDLOOP.

    DATA: lt_has_part TYPE SORTED TABLE OF rsnum WITH UNIQUE DEFAULT KEY.
    IF lt_rsnum_keys IS NOT INITIAL.
      SELECT DISTINCT rsnum FROM resb INTO TABLE @lt_has_part
        FOR ALL ENTRIES IN @lt_rsnum_keys
        WHERE rsnum = @lt_rsnum_keys-rsnum.
    ENDIF.

    DATA: lt_aufnr_rsnum_map TYPE SORTED TABLE OF ty_aufnr_rsnum_map
            WITH UNIQUE KEY aufnr.
    LOOP AT lt_afko_data INTO DATA(ls_afko).
      INSERT VALUE #( aufnr = ls_afko-aufnr rsnum = ls_afko-rsnum )
        INTO TABLE lt_aufnr_rsnum_map.
    ENDLOOP.

    " AMBIL DATA PENGAJUAN SELESAI DARI ZMAINT_WO_BREAKD & AFRU
    TYPES: BEGIN OF ty_afru_sub_min,
             aufnr TYPE afru-aufnr,
             aueru TYPE afru-aueru,
             ltxa1 TYPE afru-ltxa1,
           END OF ty_afru_sub_min.
    DATA: lt_afru_sub     TYPE HASHED TABLE OF ty_afru_sub_min WITH UNIQUE KEY aufnr,
          lt_afru_sub_raw TYPE TABLE OF ty_afru_sub_min,
          ls_afru_s_raw   TYPE ty_afru_sub_min,
          lt_breakd_sub   TYPE HASHED TABLE OF ty_aufnr_key WITH UNIQUE KEY aufnr.

    IF lt_wo_aufnr_keys IS NOT INITIAL.
      SELECT aufnr FROM zmaint_wo_breakd INTO TABLE @lt_breakd_sub
        FOR ALL ENTRIES IN @lt_wo_aufnr_keys
        WHERE aufnr = @lt_wo_aufnr_keys-aufnr.

      SELECT aufnr, aueru, ltxa1 FROM afru INTO TABLE @lt_afru_sub_raw
        FOR ALL ENTRIES IN @lt_wo_aufnr_keys
        WHERE aufnr = @lt_wo_aufnr_keys-aufnr AND stokz = @space.
      SORT lt_afru_sub_raw BY aufnr.
      LOOP AT lt_afru_sub_raw INTO ls_afru_s_raw.
        INSERT ls_afru_s_raw INTO TABLE lt_afru_sub.
      ENDLOOP.
    ENDIF.

    " BULK FETCH STATUS TEXT
    DATA: lt_sys_txt    TYPE TABLE OF ty_stat_txt,
          lt_usr_txt    TYPE TABLE OF ty_stat_txt,
          lt_status_map TYPE SORTED TABLE OF ty_status_map WITH UNIQUE KEY objnr,
          lt_wo_objnr   TYPE TABLE OF ty_objnr.

    LOOP AT lt_aufk INTO ls_aufk_min.
      APPEND VALUE #( objnr = ls_aufk_min-objnr ) TO lt_wo_objnr.
    ENDLOOP.

    DATA: lv_langu_stat TYPE spras.
    lv_langu_stat = sy-langu.
    IF lv_langu_stat <> 'E' AND lv_langu_stat <> 'D'.
      lv_langu_stat = 'E'.
    ENDIF.

    IF lt_wo_objnr IS NOT INITIAL.

      SELECT j~objnr, t~txt04
        FROM jest AS j
        INNER JOIN tj02t AS t ON t~istat = j~stat AND t~spras = @lv_langu_stat
        INTO TABLE @lt_sys_txt
        FOR ALL ENTRIES IN @lt_wo_objnr
        WHERE j~objnr = @lt_wo_objnr-objnr
          AND j~inact = @space
          AND j~stat LIKE 'I%'.

      SELECT j~objnr, tt~txt04
        FROM jest AS j
        INNER JOIN jsto AS o ON o~objnr = j~objnr
        INNER JOIN tj30t AS tt ON tt~stsma = o~stsma AND tt~estat = j~stat
                              AND tt~spras = @lv_langu_stat
        INTO TABLE @lt_usr_txt
        FOR ALL ENTRIES IN @lt_wo_objnr
        WHERE j~objnr = @lt_wo_objnr-objnr
          AND j~inact = @space
          AND j~stat LIKE 'E%'.

      DATA: ls_map_row TYPE ty_status_map.

      LOOP AT lt_sys_txt INTO DATA(ls_s).
        READ TABLE lt_status_map INTO ls_map_row WITH KEY objnr = ls_s-objnr.
        IF sy-subrc = 0.
          ls_map_row-sys_text = ls_map_row-sys_text && ' ' && ls_s-txt04.
          MODIFY TABLE lt_status_map FROM ls_map_row.
        ELSE.
          CLEAR ls_map_row.
          ls_map_row-objnr    = ls_s-objnr.
          ls_map_row-sys_text = ls_s-txt04.
          INSERT ls_map_row INTO TABLE lt_status_map.
        ENDIF.
      ENDLOOP.

      LOOP AT lt_usr_txt INTO DATA(ls_u).
        READ TABLE lt_status_map INTO ls_map_row WITH KEY objnr = ls_u-objnr.
        IF sy-subrc = 0.
          ls_map_row-user_text = ls_map_row-user_text && ' ' && ls_u-txt04.
          MODIFY TABLE lt_status_map FROM ls_map_row.
        ELSE.
          CLEAR ls_map_row.
          ls_map_row-objnr     = ls_u-objnr.
          ls_map_row-user_text = ls_u-txt04.
          INSERT ls_map_row INTO TABLE lt_status_map.
        ENDIF.
      ENDLOOP.

    ENDIF.

    " Loop klasifikasi status WO
    DATA: lv_sys_status  TYPE string,
          lv_user_status TYPE string,
          lv_ktext_upper TYPE string,
          lv_has_part    TYPE c,
          ls_map_tmp     TYPE ty_aufnr_rsnum_map.

    LOOP AT lt_aufk INTO ls_aufk_min.

      READ TABLE lt_afvc_valid TRANSPORTING NO FIELDS
        WITH TABLE KEY table_line = ls_aufk_min-aufpl.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.

      CLEAR: lv_sys_status, lv_user_status.
      READ TABLE lt_status_map INTO DATA(ls_sm) WITH KEY objnr = ls_aufk_min-objnr.
      IF sy-subrc = 0.
        lv_sys_status  = ls_sm-sys_text.
        lv_user_status = ls_sm-user_text.
      ENDIF.

      lv_ktext_upper = ls_aufk_min-ktext.
      TRANSLATE lv_ktext_upper TO UPPER CASE.

      IF lv_ktext_upper CS 'BOLEH' OR lv_sys_status CS 'DLFL'.
        CONTINUE.
      ENDIF.

      lv_valid_wos = lv_valid_wos + 1.

      lv_wo_is_g = abap_false.
      IF ls_aufk_min-equnr IS INITIAL AND ls_aufk_min-tplnr IS NOT INITIAL.
        lv_wo_is_g = abap_true.
      ENDIF.

      CLEAR lv_has_part.
      READ TABLE lt_aufnr_rsnum_map INTO ls_map_tmp
        WITH TABLE KEY aufnr = ls_aufk_min-aufnr.
      IF sy-subrc = 0 AND ls_map_tmp-rsnum IS NOT INITIAL.
        READ TABLE lt_has_part TRANSPORTING NO FIELDS
          WITH TABLE KEY table_line = ls_map_tmp-rsnum.
        IF sy-subrc = 0.
          lv_has_part = 'X'.
        ENDIF.
      ENDIF.

      DATA: lv_is_sub_dash TYPE abap_bool.
      lv_is_sub_dash = abap_false.

      READ TABLE lt_breakd_sub TRANSPORTING NO FIELDS
        WITH TABLE KEY aufnr = ls_aufk_min-aufnr.
      IF sy-subrc = 0.
        lv_is_sub_dash = abap_true.
      ELSE.
        READ TABLE lt_afru_sub INTO DATA(ls_asub)
          WITH TABLE KEY aufnr = ls_aufk_min-aufnr.
        IF sy-subrc = 0.
          DATA(lv_asub_note) = ls_asub-ltxa1.
          TRANSLATE lv_asub_note TO UPPER CASE.
          IF ls_asub-aueru = 'X' OR lv_asub_note CS 'SELESAI' OR lv_asub_note CS 'COMPLETED'.
            lv_is_sub_dash = abap_true.
          ENDIF.
        ENDIF.
      ENDIF.

      IF ls_aufk_min-idat2 IS NOT INITIAL
         AND ls_aufk_min-idat2 <> '00000000'.
        lv_wo_teco = lv_wo_teco + 1.
        IF lv_wo_is_g = abap_true. lv_wo_teco_g = lv_wo_teco_g + 1. ENDIF.
      ELSEIF lv_sys_status CS 'TECO'.
        lv_wo_teco = lv_wo_teco + 1.
        IF lv_wo_is_g = abap_true. lv_wo_teco_g = lv_wo_teco_g + 1. ENDIF.
      ELSEIF ( lv_sys_status CS 'CNF' AND NOT lv_sys_status CS 'PCNF' )
             OR lv_is_sub_dash = abap_true.
        lv_wo_wait = lv_wo_wait + 1.
        IF lv_wo_is_g = abap_true. lv_wo_wait_g = lv_wo_wait_g + 1. ENDIF.
      ELSEIF lv_asub_note CS 'RESUMED' OR lv_asub_note CS 'STARTED'.
        lv_wo_prog = lv_wo_prog + 1.
        IF lv_wo_is_g = abap_true. lv_wo_prog_g = lv_wo_prog_g + 1. ENDIF.
      ELSEIF lv_user_status CS 'HOLD' OR lv_sys_status CS 'MSPT' OR lv_has_part = 'X'.
        lv_wo_hold = lv_wo_hold + 1.
        IF lv_wo_is_g = abap_true. lv_wo_hold_g = lv_wo_hold_g + 1. ENDIF.
      ELSEIF lv_sys_status CS 'PCNF' OR lv_user_status CS 'PROG'.
        lv_wo_prog = lv_wo_prog + 1.
        IF lv_wo_is_g = abap_true. lv_wo_prog_g = lv_wo_prog_g + 1. ENDIF.
      ELSE.
        lv_wo_rel = lv_wo_rel + 1.
        IF lv_wo_is_g = abap_true. lv_wo_rel_g = lv_wo_rel_g + 1. ENDIF.
      ENDIF.

    ENDLOOP.

  ENDIF.

  gv_wo_count      = lv_valid_wos.
  gv_wo_rel_count  = lv_wo_rel.
  gv_wo_prog_count = lv_wo_prog.
  gv_wo_hold_count = lv_wo_hold.
  gv_wo_wait_count = lv_wo_wait.
  gv_wo_teco_count = lv_wo_teco.

  " -------------------------------------------------------
  " 4. JSON RESPONSE BUILDER
  " -------------------------------------------------------
  DATA: lv_req_open_str   TYPE string,
        lv_wo_rel_str     TYPE string,
        lv_wo_prog_str    TYPE string,
        lv_wo_hold_str    TYPE string,
        lv_wo_wait_str    TYPE string,
        lv_wo_teco_str    TYPE string,
        lv_req_wo_str     TYPE string,
        lv_req_noco_str   TYPE string,
        lv_user_count_str TYPE string,
        lv_asset_count_str TYPE string.

  lv_req_open_str   = gv_req_open_count.
  lv_wo_rel_str     = gv_wo_rel_count.
  lv_wo_prog_str    = gv_wo_prog_count.
  lv_wo_hold_str    = gv_wo_hold_count.
  lv_wo_wait_str    = gv_wo_wait_count.
  lv_wo_teco_str    = gv_wo_teco_count.
  lv_req_wo_str     = gv_req_wo_count.
  lv_req_noco_str   = gv_req_noco_count.
  lv_user_count_str = gv_user_count.
  lv_asset_count_str = gv_asset_count.

  CONDENSE: lv_req_open_str, lv_wo_rel_str, lv_wo_prog_str, lv_wo_hold_str,
            lv_wo_wait_str, lv_wo_teco_str, lv_req_wo_str, lv_req_noco_str,
            lv_user_count_str, lv_asset_count_str.

  " Angka khusus Fasilitas Gedung
  DATA: lv_g_json TYPE string.
  lv_g_json = |"req_open_g":"{ lv_req_open_g }","req_wo_g":"{ lv_req_wo_g }",| &&
              |"req_noco_g":"{ lv_req_noco_g }","wo_rel_g":"{ lv_wo_rel_g }",| &&
              |"wo_prog_g":"{ lv_wo_prog_g }","wo_hold_g":"{ lv_wo_hold_g }",| &&
              |"wo_wait_g":"{ lv_wo_wait_g }","wo_teco_g":"{ lv_wo_teco_g }",|.

  CONCATENATE '{'
    lv_g_json
    '"req_open":"'    lv_req_open_str '",'
    '"wo_rel":"'      lv_wo_rel_str '",'
    '"wo_prog":"'     lv_wo_prog_str '",'
    '"wo_hold":"'     lv_wo_hold_str '",'
    '"wo_wait":"'     lv_wo_wait_str '",'
    '"wo_teco":"'     lv_wo_teco_str '",'
    '"req_wo":"'      lv_req_wo_str '",'
    '"req_noco":"'    lv_req_noco_str '",'
    '"user_count":"'  lv_user_count_str '",'
    '"asset_count":"' lv_asset_count_str '"'
  '}' INTO lv_json.

  response->set_header_field( name = 'Content-Type' value = 'application/json' ).
  response->set_cdata( data = lv_json ).

  RETURN.
ENDIF.
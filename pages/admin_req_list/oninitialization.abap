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
* INTERCEPTOR AJAX: DATA FETCH
* =================================================================
DATA: lv_action TYPE string.
lv_action = request->get_form_field( 'action' ).

IF lv_action = 'get_data'.
  gv_is_ajax = 'X'.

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
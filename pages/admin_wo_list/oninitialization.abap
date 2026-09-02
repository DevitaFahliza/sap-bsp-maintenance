*----------------------------------------------------------------------*
* BSP Event Handler: OnInitialization (ULTRA FAST BULK STATUS FETCH)
*----------------------------------------------------------------------*
TYPES: BEGIN OF ty_objnr,
         objnr TYPE j_objnr,
       END OF ty_objnr.

TYPES: BEGIN OF ty_aufnr_key,
         aufnr TYPE aufnr,
       END OF ty_aufnr_key.

TYPES: BEGIN OF ty_equnr_key,
         equnr TYPE equnr,
       END OF ty_equnr_key.

TYPES: BEGIN OF ty_aufpl_key,
         aufpl TYPE afvc-aufpl,
       END OF ty_aufpl_key.

TYPES: BEGIN OF ty_aufk_sec,
         aufnr   TYPE aufnr,
         erfzeit TYPE aufk-erfzeit,
       END OF ty_aufk_sec.

TYPES: BEGIN OF ty_equi_sec,
         equnr TYPE equnr,
         invnr TYPE equi-invnr,
       END OF ty_equi_sec.

TYPES: BEGIN OF ty_eqkt_sec,
         equnr TYPE equnr,
         eqktx TYPE eqkt-eqktx,
       END OF ty_eqkt_sec.

TYPES: BEGIN OF ty_afvc_sec,
         aufpl TYPE afvc-aufpl,
         pernr TYPE afvc-pernr,
       END OF ty_afvc_sec.

TYPES: BEGIN OF ty_afko_sec,
         aufnr TYPE aufnr,
         rsnum TYPE afko-rsnum,
       END OF ty_afko_sec.

TYPES: BEGIN OF ty_resb_sec,
         rsnum TYPE resb-rsnum,
         rspos TYPE resb-rspos,
       END OF ty_resb_sec.

TYPES: BEGIN OF ty_pa0002,
         pernr TYPE pa0002-pernr,
         cname TYPE pa0002-cname,
       END OF ty_pa0002.

TYPES: BEGIN OF ty_stat_txt,
         objnr TYPE j_objnr,
         txt04 TYPE tj02t-txt04,
       END OF ty_stat_txt.

TYPES: BEGIN OF ty_status_map,
         objnr     TYPE j_objnr,
         sys_text  TYPE string,
         user_text TYPE string,
       END OF ty_status_map.

* =======================================================
* 1. AUTHENTICATION & AUTHORIZATION PROTECTION
* =======================================================
DATA: lv_secure_nik TYPE string,
      lv_role        TYPE string,
      lv_session     TYPE string.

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

SELECT SINGLE user_role FROM zuser_maint INTO @lv_role WHERE nik = @lv_secure_nik.
IF lv_role <> 'ADMINISTRATOR' AND lv_role <> 'VIEWER' AND lv_role <> 'Viewer'.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

lv_user_role = lv_role.

* =================================================================
* READ ACTIVE PLANT (PRIORITAS DARI URL PARAMETER AJAX, LALU COOKIE)
* =================================================================
DATA: lv_active_plant TYPE string.
lv_active_plant = request->get_form_field( 'plant' ).

IF lv_active_plant IS INITIAL.
  request->get_cookie( EXPORTING name = 'ACTIVE_PLANT' IMPORTING value = lv_active_plant ).
ENDIF.

IF lv_active_plant IS INITIAL.
  DATA: lv_auth_plant TYPE string, lt_plants TYPE TABLE OF string.
  SELECT SINGLE auth_plant FROM zuser_maint INTO @lv_auth_plant WHERE nik = @lv_secure_nik.
  IF sy-subrc = 0 AND lv_auth_plant IS NOT INITIAL.
    REPLACE ALL OCCURRENCES OF ` ` IN lv_auth_plant WITH ``.
    SPLIT lv_auth_plant AT ',' INTO TABLE lt_plants.
    READ TABLE lt_plants INTO lv_active_plant INDEX 1.
  ENDIF.
ENDIF.

CLEAR gv_is_ajax.

* =================================================================
* INTERCEPTOR AJAX: DATA PULLING & CACHE ENGINE
* =================================================================
DATA: lv_action TYPE string.
lv_action = request->get_form_field( 'action' ).

IF lv_action = 'get_data'.
  gv_is_ajax = 'X'.

  DATA: lv_search_pattern TYPE string,
        lv_start_val      TYPE string,
        lv_end_val        TYPE string,
        lv_sap_start      TYPE datum,
        lv_sap_end        TYPE datum,
        lv_temp_start     TYPE string,
        lv_temp_end       TYPE string,
        lv_start_year     TYPE datum.

  lv_start_year = sy-datum(4) && '0101'.
  lv_start_val    = request->get_form_field( 'filter_start' ).
  lv_end_val      = request->get_form_field( 'filter_end' ).
  gv_search_query = request->get_form_field( 'server_search' ).

  IF lv_start_val IS NOT INITIAL AND lv_end_val IS NOT INITIAL.
    lv_temp_start = lv_start_val.
    lv_temp_end   = lv_end_val.
    REPLACE ALL OCCURRENCES OF '-' IN lv_temp_start WITH ''.
    REPLACE ALL OCCURRENCES OF '-' IN lv_temp_end WITH ''.
    lv_sap_start = lv_temp_start.
    lv_sap_end   = lv_temp_end.
  ENDIF.

  CLEAR gt_wo.

  IF gv_search_query IS NOT INITIAL.
    lv_search_pattern = '%' && gv_search_query && '%'.
    TRANSLATE lv_search_pattern TO UPPER CASE.

    IF lv_sap_start IS NOT INITIAL AND lv_sap_end IS NOT INITIAL.
      SELECT * FROM viaufks AS a INTO TABLE @gt_wo UP TO 500 ROWS
        WHERE a~auart IN ('Z001', 'Z002', 'Z004')
          AND a~werks = @lv_active_plant
          AND a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
          AND EXISTS ( SELECT 1 FROM afvc AS b WHERE b~aufpl = a~aufpl AND b~pernr <> @space AND b~pernr <> '00000000' )
          AND ( a~aufnr LIKE @lv_search_pattern OR a~ktext LIKE @lv_search_pattern OR a~equnr LIKE @lv_search_pattern )
        ORDER BY a~erdat DESCENDING, a~aufnr DESCENDING.
    ELSE.
      SELECT * FROM viaufks AS a INTO TABLE @gt_wo UP TO 500 ROWS
        WHERE a~auart IN ('Z001', 'Z002', 'Z004')
          AND a~werks = @lv_active_plant
          AND a~erdat >= @lv_start_year
          AND EXISTS ( SELECT 1 FROM afvc AS b WHERE b~aufpl = a~aufpl AND b~pernr <> @space AND b~pernr <> '00000000' )
          AND ( a~aufnr LIKE @lv_search_pattern OR a~ktext LIKE @lv_search_pattern OR a~equnr LIKE @lv_search_pattern )
        ORDER BY a~erdat DESCENDING, a~aufnr DESCENDING.
    ENDIF.
  ELSE.
    IF lv_sap_start IS NOT INITIAL AND lv_sap_end IS NOT INITIAL.
      SELECT * FROM viaufks AS a INTO TABLE @gt_wo UP TO 500 ROWS
        WHERE a~auart IN ('Z001', 'Z002', 'Z004')
          AND a~werks = @lv_active_plant
          AND a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
          AND EXISTS ( SELECT 1 FROM afvc AS b WHERE b~aufpl = a~aufpl AND b~pernr <> @space AND b~pernr <> '00000000' )
        ORDER BY a~erdat DESCENDING, a~aufnr DESCENDING.
    ELSE.
      SELECT * FROM viaufks AS a INTO TABLE @gt_wo UP TO 500 ROWS
        WHERE a~auart IN ('Z001', 'Z002', 'Z004')
          AND a~werks = @lv_active_plant
          AND a~erdat >= @lv_start_year
          AND EXISTS ( SELECT 1 FROM afvc AS b WHERE b~aufpl = a~aufpl AND b~pernr <> @space AND b~pernr <> '00000000' )
        ORDER BY a~erdat DESCENDING, a~aufnr DESCENDING.
    ENDIF.
  ENDIF.

  " ============================================================
  " EKSEKUSI DATA CACHE ENGINE
  " ============================================================
  DATA: lt_aufnr_keys TYPE TABLE OF ty_aufnr_key,
        lt_equnr_keys TYPE TABLE OF ty_equnr_key,
        lt_aufpl_keys TYPE TABLE OF ty_aufpl_key,
        lt_objnr_all  TYPE TABLE OF ty_objnr.

  DATA: gs_wo_k LIKE LINE OF gt_wo.
  LOOP AT gt_wo INTO gs_wo_k.
    APPEND VALUE #( aufnr = gs_wo_k-aufnr ) TO lt_aufnr_keys.
    APPEND VALUE #( aufpl = gs_wo_k-aufpl ) TO lt_aufpl_keys.
    APPEND VALUE #( objnr = gs_wo_k-objnr ) TO lt_objnr_all.
    IF gs_wo_k-equnr IS NOT INITIAL.
      APPEND VALUE #( equnr = gs_wo_k-equnr ) TO lt_equnr_keys.
    ENDIF.
  ENDLOOP.

  SORT lt_aufnr_keys BY aufnr. DELETE ADJACENT DUPLICATES FROM lt_aufnr_keys.
  SORT lt_aufpl_keys BY aufpl. DELETE ADJACENT DUPLICATES FROM lt_aufpl_keys.
  SORT lt_equnr_keys BY equnr. DELETE ADJACENT DUPLICATES FROM lt_equnr_keys.
  SORT lt_objnr_all BY objnr. DELETE ADJACENT DUPLICATES FROM lt_objnr_all.

  DATA: lt_aufk_db TYPE TABLE OF ty_aufk_sec,
        lt_equi_db TYPE TABLE OF ty_equi_sec,
        lt_eqkt_db TYPE TABLE OF ty_eqkt_sec,
        lt_afvc_db TYPE TABLE OF ty_afvc_sec,
        lt_afko_db TYPE TABLE OF ty_afko_sec,
        lt_resb_db TYPE TABLE OF ty_resb_sec,
        lt_pa_db   TYPE TABLE OF ty_pa0002.

  IF lt_aufnr_keys IS NOT INITIAL.
    SELECT aufnr, erfzeit FROM aufk INTO CORRESPONDING FIELDS OF TABLE @lt_aufk_db
      FOR ALL ENTRIES IN @lt_aufnr_keys WHERE aufnr = @lt_aufnr_keys-aufnr.
    SELECT aufnr, rsnum FROM afko INTO CORRESPONDING FIELDS OF TABLE @lt_afko_db
      FOR ALL ENTRIES IN @lt_aufnr_keys WHERE aufnr = @lt_aufnr_keys-aufnr.
  ENDIF.

  IF lt_equnr_keys IS NOT INITIAL.
    SELECT equnr, invnr FROM equi INTO CORRESPONDING FIELDS OF TABLE @lt_equi_db
      FOR ALL ENTRIES IN @lt_equnr_keys WHERE equnr = @lt_equnr_keys-equnr.
    SELECT equnr, eqktx FROM eqkt INTO CORRESPONDING FIELDS OF TABLE @lt_eqkt_db
      FOR ALL ENTRIES IN @lt_equnr_keys WHERE equnr = @lt_equnr_keys-equnr AND spras = @sy-langu.
  ENDIF.

  IF lt_aufpl_keys IS NOT INITIAL.
    SELECT aufpl, pernr FROM afvc INTO CORRESPONDING FIELDS OF TABLE @lt_afvc_db
      FOR ALL ENTRIES IN @lt_aufpl_keys WHERE aufpl = @lt_aufpl_keys-aufpl AND pernr <> @space AND pernr <> '00000000'.
  ENDIF.

  IF lt_afko_db IS NOT INITIAL.
    SELECT rsnum, rspos FROM resb INTO CORRESPONDING FIELDS OF TABLE @lt_resb_db
      FOR ALL ENTRIES IN @lt_afko_db WHERE rsnum = @lt_afko_db-rsnum.
  ENDIF.

  DATA: lt_pa_keys TYPE TABLE OF ty_pa0002,
        ls_afvc_t  TYPE ty_afvc_sec.
  LOOP AT lt_afvc_db INTO ls_afvc_t.
    APPEND VALUE #( pernr = ls_afvc_t-pernr ) TO lt_pa_keys.
  ENDLOOP.
  SORT lt_pa_keys BY pernr. DELETE ADJACENT DUPLICATES FROM lt_pa_keys.

  IF lt_pa_keys IS NOT INITIAL.
    SELECT pernr, cname FROM pa0002 INTO CORRESPONDING FIELDS OF TABLE @lt_pa_db
      FOR ALL ENTRIES IN @lt_pa_keys
      WHERE pernr = @lt_pa_keys-pernr AND begda <= @sy-datum AND endda >= @sy-datum.
  ENDIF.

  " BULK FETCH STATUS TEXT (GANTIKAN CALL FUNCTION STATUS_TEXT_EDIT KILAT 100x LIPAT)
  DATA: lt_sys_txt    TYPE TABLE OF ty_stat_txt,
        lt_usr_txt    TYPE TABLE OF ty_stat_txt,
        lt_status_map TYPE SORTED TABLE OF ty_status_map WITH UNIQUE KEY objnr.

  IF lt_objnr_all IS NOT INITIAL.
    SELECT j~objnr, t~txt04
      FROM jest AS j
      INNER JOIN tj02t AS t ON t~istat = j~stat AND t~spras = @sy-langu
      INTO TABLE @lt_sys_txt
      FOR ALL ENTRIES IN @lt_objnr_all
      WHERE j~objnr = @lt_objnr_all-objnr
        AND j~inact = @space
        AND j~stat LIKE 'I%'.

    SELECT j~objnr, tt~txt04
      FROM jest AS j
      INNER JOIN jsto AS o ON o~objnr = j~objnr
      INNER JOIN tj30t AS tt ON tt~stsma = o~stsma AND tt~estat = j~stat AND tt~spras = @sy-langu
      INTO TABLE @lt_usr_txt
      FOR ALL ENTRIES IN @lt_objnr_all
      WHERE j~objnr = @lt_objnr_all-objnr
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

  DATA: lt_idx_aufk TYPE SORTED TABLE OF ty_aufk_sec WITH UNIQUE KEY aufnr,
        lt_idx_equi TYPE SORTED TABLE OF ty_equi_sec WITH UNIQUE KEY equnr,
        lt_idx_eqkt TYPE SORTED TABLE OF ty_eqkt_sec WITH UNIQUE KEY equnr,
        lt_idx_afko TYPE SORTED TABLE OF ty_afko_sec WITH UNIQUE KEY aufnr,
        lt_idx_resb TYPE SORTED TABLE OF ty_resb_sec WITH NON-UNIQUE KEY rsnum,
        lt_idx_afvc TYPE SORTED TABLE OF ty_afvc_sec WITH NON-UNIQUE KEY aufpl,
        lt_idx_pa   TYPE SORTED TABLE OF ty_pa0002 WITH UNIQUE KEY pernr.

  lt_idx_aufk = lt_aufk_db.
  lt_idx_equi = lt_equi_db.
  lt_idx_eqkt = lt_eqkt_db.
  lt_idx_afko = lt_afko_db.
  lt_idx_resb = lt_resb_db.
  lt_idx_afvc = lt_afvc_db.
  lt_idx_pa   = lt_pa_db.

  DATA: lv_qmnum_clean    TYPE string,
        lv_equnr_clean    TYPE string,
        lv_invnr          TYPE equi-invnr,
        lv_eqktx          TYPE eqkt-eqktx,
        lv_aufnr_clean    TYPE string,
        lv_objnr          TYPE j_objnr,
        lv_sys_status     TYPE string,
        lv_user_status    TYPE string,
        lv_frontend_state TYPE string,
        lv_wo_time        TYPE aufk-erfzeit,
        lv_ktext_upper    TYPE string,
        lv_pernr_check    TYPE afvc-pernr,
        lv_mekanik_list   TYPE string,
        lv_tipe_teks      TYPE string,
        lv_tipe_color     TYPE string,
        lv_tipe_icon      TYPE string,
        lv_kategori       TYPE string,
        lv_row_json       TYPE string,
        lt_json_rows      TYPE TABLE OF string,
        lv_data_final     TYPE string,
        lv_tech_final     TYPE string,
        lv_json_output    TYPE string.

  TYPES: BEGIN OF ty_valid_tech, pernr TYPE afvc-pernr, END OF ty_valid_tech.
  DATA: lt_valid_techs TYPE SORTED TABLE OF ty_valid_tech WITH UNIQUE KEY pernr,
        ls_vt_row      TYPE ty_valid_tech,
        lt_json_tech   TYPE TABLE OF string,
        lv_tech_json   TYPE string,
        lv_t_name      TYPE string,
        lv_t_line      TYPE string.

  LOOP AT gt_wo ASSIGNING FIELD-SYMBOL(<fs_wo>).
    lv_ktext_upper = <fs_wo>-ktext.
    TRANSLATE lv_ktext_upper TO UPPER CASE.

    lv_aufnr_clean = <fs_wo>-aufnr.
    CONDENSE lv_aufnr_clean NO-GAPS.

    lv_objnr = <fs_wo>-objnr.

    CLEAR: lv_sys_status, lv_user_status.
    READ TABLE lt_status_map INTO DATA(ls_sm) WITH KEY objnr = lv_objnr.
    IF sy-subrc = 0.
      lv_sys_status  = ls_sm-sys_text.
      lv_user_status = ls_sm-user_text.
    ENDIF.

    IF lv_ktext_upper CS 'BOLEH' OR lv_sys_status CS 'DLFL'.
      <fs_wo>-aufnr = '##DELETE##'.
      CONTINUE.
    ENDIF.

    READ TABLE lt_idx_afvc TRANSPORTING NO FIELDS WITH KEY aufpl = <fs_wo>-aufpl.
    IF sy-subrc <> 0.
      <fs_wo>-aufnr = '##DELETE##'.
      CONTINUE.
    ENDIF.

    CLEAR: lv_wo_time, lv_invnr, lv_eqktx.
    READ TABLE lt_idx_aufk INTO DATA(ls_aufk_c) WITH KEY aufnr = <fs_wo>-aufnr.
    IF sy-subrc = 0. lv_wo_time = ls_aufk_c-erfzeit. ENDIF.

    READ TABLE lt_idx_equi INTO DATA(ls_equi_c) WITH KEY equnr = <fs_wo>-equnr.
    IF sy-subrc = 0. lv_invnr = ls_equi_c-invnr. ENDIF.

    READ TABLE lt_idx_eqkt INTO DATA(ls_eqkt_c) WITH KEY equnr = <fs_wo>-equnr.
    IF sy-subrc = 0. lv_eqktx = ls_eqkt_c-eqktx. ENDIF.

    lv_qmnum_clean = <fs_wo>-qmnum. SHIFT lv_qmnum_clean LEFT DELETING LEADING '0'.
    lv_equnr_clean = <fs_wo>-equnr. SHIFT lv_equnr_clean LEFT DELETING LEADING '0'.

    IF <fs_wo>-auart = 'Z002'.
      lv_tipe_teks  = 'Preventive'.
      lv_tipe_color = 'bg-emerald-50 text-emerald-600 border-emerald-200'.
      lv_tipe_icon  = 'fa-clipboard-check'.
    ELSEIF <fs_wo>-auart = 'Z004'.
      lv_tipe_teks  = 'Relocation'.
      lv_tipe_color = 'bg-indigo-50 text-indigo-600 border-indigo-200'.
      lv_tipe_icon  = 'fa-people-carry'.
    ELSE.
      lv_tipe_teks  = 'Breakdown'.
      lv_tipe_color = 'bg-rose-50 text-rose-600 border-rose-200'.
      lv_tipe_icon  = 'fa-tools'.
    ENDIF.

    CASE <fs_wo>-ingpr.
      WHEN '11' OR '21' OR '31'. lv_kategori = 'Airmatic Breakdown'.
      WHEN '12' OR '22' OR '32'. lv_kategori = 'Electrical Breakdown'.
      WHEN '13' OR '23' OR '33'. lv_kategori = 'Mechanic Breakdown'.
      WHEN '14' OR '24' OR '34'. lv_kategori = 'Electronic Breakdown'.
      WHEN '15' OR '25' OR '35'. lv_kategori = 'Electrometer Breakdown'.
      WHEN OTHERS.               lv_kategori = 'Others'.
    ENDCASE.

    CLEAR lv_mekanik_list.
    LOOP AT lt_idx_afvc INTO DATA(ls_afvc_row) WHERE aufpl = <fs_wo>-aufpl.
      lv_mekanik_list = lv_mekanik_list && ls_afvc_row-pernr && ','.
      INSERT VALUE #( pernr = ls_afvc_row-pernr ) INTO TABLE lt_valid_techs.
    ENDLOOP.

    DATA(lv_has_part_adm) = SPACE.
    READ TABLE lt_idx_afko INTO DATA(ls_afko_c) WITH KEY aufnr = lv_aufnr_clean.
    IF sy-subrc = 0 AND ls_afko_c-rsnum IS NOT INITIAL.
      READ TABLE lt_idx_resb TRANSPORTING NO FIELDS WITH KEY rsnum = ls_afko_c-rsnum.
      IF sy-subrc = 0. lv_has_part_adm = 'X'. ENDIF.
    ENDIF.

    IF <fs_wo>-idat2 IS NOT INITIAL AND <fs_wo>-idat2 <> '00000000'.
      lv_frontend_state = 'TECO'.
    ELSEIF lv_sys_status CS 'TECO'.
      lv_frontend_state = 'TECO'.
    ELSEIF lv_sys_status CS 'CNF' AND NOT lv_sys_status CS 'PCNF'.
      lv_frontend_state = 'MENUNGGU_TECO'.
    ELSEIF lv_user_status CS 'HOLD' OR lv_sys_status CS 'MSPT' OR lv_has_part_adm = 'X'.
      lv_frontend_state = 'HOLD'.
    ELSEIF lv_sys_status CS 'PCNF' OR lv_user_status CS 'PROG'.
      lv_frontend_state = 'PROGRESS'.
    ELSE.
      lv_frontend_state = 'RELEASED'.
    ENDIF.

    REPLACE ALL OCCURRENCES OF `\` IN <fs_wo>-ktext WITH `\\`.
    REPLACE ALL OCCURRENCES OF `"` IN <fs_wo>-ktext WITH `\"`.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN <fs_wo>-ktext WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN <fs_wo>-ktext WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>horizontal_tab IN <fs_wo>-ktext WITH ` `.

    REPLACE ALL OCCURRENCES OF `\` IN lv_eqktx WITH `\\`.
    REPLACE ALL OCCURRENCES OF `"` IN lv_eqktx WITH `\"`.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN lv_eqktx WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_eqktx WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>horizontal_tab IN lv_eqktx WITH ` `.

    lv_row_json = |\{| &&
                  |"aufnr":"{ <fs_wo>-aufnr }",| &&
                  |"aufnr_clean":"{ lv_aufnr_clean }",| &&
                  |"ktext":"{ <fs_wo>-ktext }",| &&
                  |"erdat_disp":"{ <fs_wo>-erdat+6(2) }.{ <fs_wo>-erdat+4(2) }.{ <fs_wo>-erdat(4) }",| &&
                  |"erfzeit_disp":"{ lv_wo_time(2) }:{ lv_wo_time+2(2) }",| &&
                  |"tipe_teks":"{ lv_tipe_teks }",| &&
                  |"tipe_color":"{ lv_tipe_color }",| &&
                  |"tipe_icon":"{ lv_tipe_icon }",| &&
                  |"kategori":"{ lv_kategori }",| &&
                  |"qmnum_clean":"{ lv_qmnum_clean }",| &&
                  |"invnr":"{ lv_invnr }",| &&
                  |"eqktx":"{ lv_eqktx }",| &&
                  |"equnr_clean":"{ lv_equnr_clean }",| &&
                  |"frontend_state":"{ lv_frontend_state }",| &&
                  |"mekanik_list":"{ lv_mekanik_list }"| &&
                  |\}|.
    APPEND lv_row_json TO lt_json_rows.
  ENDLOOP.

  DATA: lv_d_line TYPE string.
  lv_data_final = '['.
  LOOP AT lt_json_rows INTO lv_d_line.
    IF sy-tabix = 1.
      lv_data_final = lv_data_final && lv_d_line.
    ELSE.
      lv_data_final = lv_data_final && ',' && lv_d_line.
    ENDIF.
  ENDLOOP.
  lv_data_final = lv_data_final && ']'.

  LOOP AT lt_valid_techs INTO ls_vt_row.
    CLEAR lv_t_name.
    READ TABLE lt_idx_pa INTO DATA(ls_pa_c) WITH KEY pernr = ls_vt_row-pernr.
    IF sy-subrc = 0. lv_t_name = ls_pa_c-cname. ELSE. lv_t_name = ls_vt_row-pernr. ENDIF.
    REPLACE ALL OCCURRENCES OF `"` IN lv_t_name WITH `\"`.

    lv_tech_json = |\{"id":"{ ls_vt_row-pernr }","name":"{ lv_t_name }"\}|.
    APPEND lv_tech_json TO lt_json_tech.
  ENDLOOP.

  lv_tech_final = '['.
  LOOP AT lt_json_tech INTO lv_t_line.
    IF sy-tabix = 1.
      lv_tech_final = lv_tech_final && lv_t_line.
    ELSE.
      lv_tech_final = lv_tech_final && ',' && lv_t_line.
    ENDIF.
  ENDLOOP.
  lv_tech_final = lv_tech_final && ']'.

  CONCATENATE '{"technicians":' lv_tech_final ',"data":' lv_data_final '}' INTO lv_json_output.

  response->set_header_field( name = 'Content-Type' value = 'application/json' ).
  response->set_cdata( data = lv_json_output ).
  RETURN.
ENDIF.
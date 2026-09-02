*----------------------------------------------------------------------*
* BSP Event Handler: OnInitialization (HIGH SPEED & DUMP-PROOF ENGINE)
*----------------------------------------------------------------------*
TYPES: BEGIN OF ty_objnr,
         objnr TYPE j_objnr,
       END OF ty_objnr.

TYPES: BEGIN OF ty_aufnr_key,
         aufnr TYPE aufnr,
       END OF ty_aufnr_key.

TYPES: BEGIN OF ty_rsnum_key,
         rsnum TYPE rsnum,
       END OF ty_rsnum_key.

TYPES: BEGIN OF ty_stat_txt,
         objnr TYPE j_objnr,
         txt04 TYPE tj02t-txt04,
       END OF ty_stat_txt.

TYPES: BEGIN OF ty_status_map,
         objnr     TYPE j_objnr,
         sys_text  TYPE string,
         user_text TYPE string,
       END OF ty_status_map.

TYPES: BEGIN OF ty_last_conf,
         aufnr TYPE aufnr,
         ltxa1 TYPE afru-ltxa1,
       END OF ty_last_conf.

TYPES: BEGIN OF ty_po_map,
         aufnr TYPE aufnr,
         ebeln TYPE eban-ebeln,
         aedat TYPE ekko-aedat,
       END OF ty_po_map.

* =================================================================
* PROTEKSI AUTHENTICATION & AUTHORIZATION
* =================================================================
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
IF lv_role <> 'ADMINISTRATOR' AND lv_role <> 'MEKANIK' AND lv_role <> 'VIEWER' AND lv_role <> 'Viewer'.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

gv_role  = lv_role.
gv_pernr = lv_secure_nik.

* =================================================================
* BACA ACTIVE PLANT & PREPARE RANGE TABLE
* =================================================================
DATA: lv_active_plant TYPE string.
request->get_cookie( EXPORTING name = 'ACTIVE_PLANT' IMPORTING value = lv_active_plant ).

IF lv_active_plant IS INITIAL.
  DATA: lv_auth_plant TYPE string, lt_plants TYPE TABLE OF string.
  SELECT SINGLE auth_plant FROM zuser_maint INTO @lv_auth_plant WHERE nik = @lv_secure_nik.
  IF sy-subrc = 0 AND lv_auth_plant IS NOT INITIAL.
    REPLACE ALL OCCURRENCES OF ` ` IN lv_auth_plant WITH ``.
    SPLIT lv_auth_plant AT ',' INTO TABLE lt_plants.
    READ TABLE lt_plants INTO lv_active_plant INDEX 1.
  ENDIF.
ENDIF.

DATA: lr_werks TYPE RANGE OF werks_d,
      ls_werks LIKE LINE OF lr_werks.

CLEAR ls_werks.
ls_werks-sign   = 'I'.
ls_werks-option = 'EQ'.
ls_werks-low    = lv_active_plant.
APPEND ls_werks TO lr_werks.

* =================================================================
* TANGKAP TAB AKTIF & PROTEKSI AKSES
* =================================================================
DATA: lv_req_tab TYPE string.
lv_req_tab = request->get_form_field( 'tab' ).

IF lv_role = 'MEKANIK'.
  gv_tab = 'OPERASIONAL'.
ELSE.
  IF lv_req_tab IS INITIAL.
    gv_tab = 'OPERASIONAL'.
  ELSE.
    gv_tab = lv_req_tab.
  ENDIF.
ENDIF.

* =================================================================
* TANGKAP FILTER INPUT DARI HTML
* =================================================================
DATA: lv_req_mekanik TYPE string,
      lv_req_status  TYPE string,
      lv_req_start   TYPE string,
      lv_req_end     TYPE string,
      lv_sap_start   TYPE d,
      lv_sap_end     TYPE d.

lv_req_mekanik = request->get_form_field( 'filter_mekanik' ).
lv_req_status  = request->get_form_field( 'filter_status' ).
lv_req_start   = request->get_form_field( 'filter_start' ).
lv_req_end     = request->get_form_field( 'filter_end' ).

IF lv_req_start IS INITIAL OR lv_req_end IS INITIAL.
  lv_sap_end   = sy-datum.
  lv_sap_start = sy-datum - 30.
  gv_start_date = |{ lv_sap_start(4) }-{ lv_sap_start+4(2) }-{ lv_sap_start+6(2) }|.
  gv_end_date   = |{ lv_sap_end(4) }-{ lv_sap_end+4(2) }-{ lv_sap_end+6(2) }|.
ELSE.
  gv_start_date = lv_req_start.
  gv_end_date   = lv_req_end.

  DATA: lv_temp_start TYPE string, lv_temp_end TYPE string.
  lv_temp_start = lv_req_start. REPLACE ALL OCCURRENCES OF '-' IN lv_temp_start WITH ''.
  lv_temp_end   = lv_req_end.   REPLACE ALL OCCURRENCES OF '-' IN lv_temp_end WITH ''.

  lv_sap_start = lv_temp_start.
  lv_sap_end   = lv_temp_end.
ENDIF.

IF lv_req_mekanik IS INITIAL. lv_req_mekanik = 'ALL'. ENDIF.
IF lv_req_status IS INITIAL. lv_req_status = 'ALL'. ENDIF.

IF lv_role = 'MEKANIK'.
  lv_req_mekanik = lv_secure_nik.
ENDIF.

gv_filter_status = lv_req_status.

* =================================================================
* BUILD DROPDOWN MEKANIK (DIFILTER BERDASARKAN ACTIVE PLANT)
* =================================================================
CLEAR gv_dropdown_mekanik.
IF lv_role = 'ADMINISTRATOR' OR lv_role = 'VIEWER' OR lv_role = 'Viewer'.
  TYPES: BEGIN OF ty_mek,
           nik TYPE zuser_maint-nik,
           nama TYPE zuser_maint-nama_karyawan,
           auth_plant TYPE zuser_maint-auth_plant,
         END OF ty_mek.
  DATA: lt_mek TYPE TABLE OF ty_mek, ls_mek TYPE ty_mek.
  DATA: lt_mek_plants TYPE TABLE OF string, lv_mek_plant TYPE string, lv_keep_mek TYPE c.

  SELECT nik nama_karyawan auth_plant INTO TABLE lt_mek FROM zuser_maint WHERE user_role = 'MEKANIK' ORDER BY nama_karyawan.

  LOOP AT lt_mek INTO ls_mek.
    CLEAR lv_keep_mek.
    IF ls_mek-auth_plant IS NOT INITIAL.
      REPLACE ALL OCCURRENCES OF ` ` IN ls_mek-auth_plant WITH ``.
      SPLIT ls_mek-auth_plant AT ',' INTO TABLE lt_mek_plants.
      LOOP AT lt_mek_plants INTO lv_mek_plant.
        IF lv_mek_plant IN lr_werks.
          lv_keep_mek = 'X'.
          EXIT.
        ENDIF.
      ENDLOOP.
    ENDIF.

    IF lv_keep_mek = 'X'.
      IF ls_mek-nik = lv_req_mekanik.
        gv_dropdown_mekanik = gv_dropdown_mekanik && |<option value="{ ls_mek-nik }" selected>{ ls_mek-nama }</option>|.
      ELSE.
        gv_dropdown_mekanik = gv_dropdown_mekanik && |<option value="{ ls_mek-nik }">{ ls_mek-nama }</option>|.
      ENDIF.
    ENDIF.
  ENDLOOP.
ENDIF.

* =================================================================
* PERCABANGAN LOGIKA BERDASARKAN TAB
* =================================================================
IF gv_tab = 'OPERASIONAL'.

  CLEAR: gv_total_wo_created, gv_total_wo, gv_total_jam, gv_avg_durasi, gt_report,
         gv_type_preventive, gv_type_corrective,
         gv_status_released, gv_status_progress, gv_status_hold, gv_status_wait_teco, gv_status_completed,
         gv_priority_high, gv_priority_medium, gv_priority_low,
         gv_total_purch_jam, gv_total_wo_purch, gv_avg_purch.

  TYPES: BEGIN OF ty_base_wo,
           aufnr TYPE viaufks-aufnr, auart TYPE viaufks-auart, priok TYPE viaufks-priok,
           erdat TYPE viaufks-erdat, ktext TYPE viaufks-ktext, objnr TYPE viaufks-objnr,
           idat2 TYPE viaufks-idat2, qmnum TYPE viaufks-qmnum, pernr TYPE zuser_maint-nik,
           op_objnr TYPE j_objnr, status_code TYPE string, has_part TYPE char1,
         END OF ty_base_wo.
  DATA: lt_base_wo TYPE TABLE OF ty_base_wo.

  IF lv_req_mekanik = 'ALL'.
    SELECT a~aufnr a~auart a~priok a~erdat a~ktext a~objnr a~idat2 a~qmnum b~pernr b~objnr AS op_objnr INTO TABLE lt_base_wo
      FROM viaufks AS a
      INNER JOIN afvc AS b ON a~aufpl = b~aufpl
      WHERE a~erdat BETWEEN lv_sap_start AND lv_sap_end
        AND a~auart IN ('Z001', 'Z002')
        AND a~equnr <> space
        AND a~werks IN lr_werks
        AND b~pernr <> space AND b~pernr <> '00000000'.
  ELSE.
    SELECT a~aufnr a~auart a~priok a~erdat a~ktext a~objnr a~idat2 a~qmnum b~pernr b~objnr AS op_objnr INTO TABLE lt_base_wo
      FROM viaufks AS a
      INNER JOIN afvc AS b ON a~aufpl = b~aufpl
      WHERE a~erdat BETWEEN lv_sap_start AND lv_sap_end
        AND a~auart IN ('Z001', 'Z002')
        AND a~equnr <> space
        AND a~werks IN lr_werks
        AND b~pernr = lv_req_mekanik.
  ENDIF.

  SORT lt_base_wo BY aufnr ASCENDING.
  DELETE ADJACENT DUPLICATES FROM lt_base_wo COMPARING aufnr.

  IF lt_base_wo IS NOT INITIAL.

    " 1. BULK STATUS FETCH (NON-UNIQUE KEY UNTUK AMAN DARI CRASH)
    DATA: lt_wo_objnr_list TYPE TABLE OF ty_objnr,
          lt_sys_txt        TYPE TABLE OF ty_stat_txt,
          lt_usr_txt        TYPE TABLE OF ty_stat_txt,
          lt_status_map     TYPE SORTED TABLE OF ty_status_map WITH NON-UNIQUE KEY objnr.

    LOOP AT lt_base_wo ASSIGNING FIELD-SYMBOL(<fs_bw>).
      APPEND VALUE #( objnr = <fs_bw>-objnr ) TO lt_wo_objnr_list.
    ENDLOOP.
    SORT lt_wo_objnr_list BY objnr. DELETE ADJACENT DUPLICATES FROM lt_wo_objnr_list.

    SELECT j~objnr, t~txt04 FROM jest AS j
      INNER JOIN tj02t AS t ON t~istat = j~stat AND t~spras = @sy-langu
      INTO TABLE @lt_sys_txt
      FOR ALL ENTRIES IN @lt_wo_objnr_list
      WHERE j~objnr = @lt_wo_objnr_list-objnr AND j~inact = @space AND j~stat LIKE 'I%'.

    SELECT j~objnr, tt~txt04 FROM jest AS j
      INNER JOIN jsto AS o ON o~objnr = j~objnr
      INNER JOIN tj30t AS tt ON tt~stsma = o~stsma AND tt~estat = j~stat AND tt~spras = @sy-langu
      INTO TABLE @lt_usr_txt
      FOR ALL ENTRIES IN @lt_wo_objnr_list
      WHERE j~objnr = @lt_wo_objnr_list-objnr AND j~inact = @space AND j~stat LIKE 'E%'.

    DATA: ls_map_row TYPE ty_status_map.
    LOOP AT lt_sys_txt INTO DATA(ls_st).
      READ TABLE lt_status_map ASSIGNING FIELD-SYMBOL(<fs_smap>) WITH KEY objnr = ls_st-objnr BINARY SEARCH.
      IF sy-subrc = 0.
        <fs_smap>-sys_text = <fs_smap>-sys_text && ' ' && ls_st-txt04.
      ELSE.
        CLEAR ls_map_row. ls_map_row-objnr = ls_st-objnr. ls_map_row-sys_text = ls_st-txt04.
        INSERT ls_map_row INTO TABLE lt_status_map.
      ENDIF.
    ENDLOOP.

    LOOP AT lt_usr_txt INTO DATA(ls_ut).
      READ TABLE lt_status_map ASSIGNING <fs_smap> WITH KEY objnr = ls_ut-objnr BINARY SEARCH.
      IF sy-subrc = 0.
        <fs_smap>-user_text = <fs_smap>-user_text && ' ' && ls_ut-txt04.
      ELSE.
        CLEAR ls_map_row. ls_map_row-objnr = ls_ut-objnr. ls_map_row-user_text = ls_ut-txt04.
        INSERT ls_map_row INTO TABLE lt_status_map.
      ENDIF.
    ENDLOOP.

    " 2. BULK CONFIRMATION TEXTS (AFRU)
    TYPES: BEGIN OF ty_afru_raw, aufnr TYPE afru-aufnr, ltxa1 TYPE afru-ltxa1, rueck TYPE afru-rueck, rmzhl TYPE afru-rmzhl, END OF ty_afru_raw.
    DATA: lt_afru_raw TYPE TABLE OF ty_afru_raw, lt_last_conf TYPE SORTED TABLE OF ty_last_conf WITH NON-UNIQUE KEY aufnr.

    SELECT aufnr, ltxa1, rueck, rmzhl FROM afru INTO TABLE @lt_afru_raw
      FOR ALL ENTRIES IN @lt_base_wo WHERE aufnr = @lt_base_wo-aufnr AND stokz = @space.

    SORT lt_afru_raw BY aufnr ASCENDING rueck DESCENDING rmzhl DESCENDING.
    LOOP AT lt_afru_raw INTO DATA(ls_araw).
      READ TABLE lt_last_conf TRANSPORTING NO FIELDS WITH KEY aufnr = ls_araw-aufnr BINARY SEARCH.
      IF sy-subrc <> 0.
        INSERT VALUE #( aufnr = ls_araw-aufnr ltxa1 = ls_araw-ltxa1 ) INTO TABLE lt_last_conf.
      ENDIF.
    ENDLOOP.

    " 3. BULK SPARE PARTS (AFKO / RESB)
    TYPES: BEGIN OF ty_part_flag, aufnr TYPE aufnr, has_part TYPE char1, is_purchasing TYPE char1, END OF ty_part_flag.
    DATA: lt_part_flag TYPE SORTED TABLE OF ty_part_flag WITH NON-UNIQUE KEY aufnr.

    TYPES: BEGIN OF ty_afko_min, aufnr TYPE afko-aufnr, rsnum TYPE afko-rsnum, END OF ty_afko_min.
    DATA: lt_afko_min TYPE TABLE OF ty_afko_min, lt_resb_min TYPE TABLE OF resb.

    SELECT aufnr, rsnum FROM afko INTO TABLE @lt_afko_min
      FOR ALL ENTRIES IN @lt_base_wo WHERE aufnr = @lt_base_wo-aufnr AND rsnum <> '0000000000'.

    IF lt_afko_min IS NOT INITIAL.
      SORT lt_afko_min BY aufnr.
      DELETE ADJACENT DUPLICATES FROM lt_afko_min COMPARING aufnr.

      SELECT rsnum, postp FROM resb INTO CORRESPONDING FIELDS OF TABLE @lt_resb_min
        FOR ALL ENTRIES IN @lt_afko_min WHERE rsnum = @lt_afko_min-rsnum.

      SORT lt_resb_min BY rsnum.
      LOOP AT lt_afko_min INTO DATA(ls_amin).
        DATA: lv_hp TYPE char1 VALUE ' ', lv_pur TYPE char1 VALUE ' '.
        READ TABLE lt_resb_min TRANSPORTING NO FIELDS WITH KEY rsnum = ls_amin-rsnum BINARY SEARCH.
        IF sy-subrc = 0.
          lv_hp = 'X'.
          READ TABLE lt_resb_min TRANSPORTING NO FIELDS WITH KEY rsnum = ls_amin-rsnum postp = 'N' BINARY SEARCH.
          IF sy-subrc = 0. lv_pur = 'X'. ENDIF.
        ENDIF.

        READ TABLE lt_part_flag TRANSPORTING NO FIELDS WITH KEY aufnr = ls_amin-aufnr BINARY SEARCH.
        IF sy-subrc <> 0.
          INSERT VALUE #( aufnr = ls_amin-aufnr has_part = lv_hp is_purchasing = lv_pur ) INTO TABLE lt_part_flag.
        ENDIF.
      ENDLOOP.
    ENDIF.

    " 4. EVALUASI STATUS IN-MEMORY
    DATA: lv_sys_status     TYPE string,
          lv_user_status    TYPE string,
          lv_last_conf_text TYPE afru-ltxa1,
          lv_ktext_upper    TYPE string.

    LOOP AT lt_base_wo ASSIGNING FIELD-SYMBOL(<fs_base>).
      CLEAR: lv_sys_status, lv_user_status, lv_last_conf_text, lv_ktext_upper.

      READ TABLE lt_status_map INTO DATA(ls_smap) WITH KEY objnr = <fs_base>-objnr BINARY SEARCH.
      IF sy-subrc = 0.
        lv_sys_status  = ls_smap-sys_text.
        lv_user_status = ls_smap-user_text.
      ENDIF.

      lv_ktext_upper = <fs_base>-ktext.
      TRANSLATE lv_ktext_upper TO UPPER CASE.

      IF lv_ktext_upper CS 'TEST' OR lv_ktext_upper CS 'COBA' OR lv_sys_status CS 'DLFL'.
        <fs_base>-status_code = 'IGNORE_DELETE'.
        CONTINUE.
      ENDIF.

      READ TABLE lt_last_conf INTO DATA(ls_lconf) WITH KEY aufnr = <fs_base>-aufnr BINARY SEARCH.
      IF sy-subrc = 0. lv_last_conf_text = ls_lconf-ltxa1. ENDIF.

      READ TABLE lt_part_flag INTO DATA(ls_pflag) WITH KEY aufnr = <fs_base>-aufnr BINARY SEARCH.
      IF sy-subrc = 0 AND ls_pflag-has_part = 'X'.
        <fs_base>-has_part = 'X'.
      ENDIF.

      IF <fs_base>-idat2 IS NOT INITIAL AND <fs_base>-idat2 <> '00000000'.
        <fs_base>-status_code = 'COMPLETED'.
      ELSEIF lv_sys_status CS 'TECO'.
        <fs_base>-status_code = 'COMPLETED'.
      ELSEIF lv_sys_status CS 'CNF' AND NOT lv_sys_status CS 'PCNF'.
        <fs_base>-status_code = 'WAIT_TECO'.
      ELSEIF lv_sys_status CS 'PCNF'.
        IF lv_last_conf_text = 'STARTED' OR lv_last_conf_text = 'RESUMED'.
          <fs_base>-status_code = 'PROGRESS'.
        ELSE.
          <fs_base>-status_code = 'HOLD'.
        ENDIF.
      ELSE.
        IF lv_user_status CS 'HOLD' OR lv_sys_status CS 'MSPT' OR <fs_base>-has_part = 'X'.
          <fs_base>-status_code = 'HOLD'.
        ELSE.
          <fs_base>-status_code = 'RELEASED'.
        ENDIF.
      ENDIF.
    ENDLOOP.

    DELETE lt_base_wo WHERE status_code = 'IGNORE_DELETE'.

    IF gv_filter_status = 'OUTSTANDING'.
      DELETE lt_base_wo WHERE status_code = 'COMPLETED'.
    ELSEIF gv_filter_status <> 'ALL'.
      DELETE lt_base_wo WHERE status_code <> gv_filter_status.
    ENDIF.

    gv_total_wo_created = lines( lt_base_wo ).

    " KALKULASI DATA CHART
    LOOP AT lt_base_wo ASSIGNING <fs_base>.
      IF <fs_base>-auart = 'Z001'.
        gv_type_corrective = gv_type_corrective + 1.
      ELSE.
        gv_type_preventive = gv_type_preventive + 1.
      ENDIF.

      IF <fs_base>-priok = '1' OR <fs_base>-priok = '2'.
        gv_priority_high = gv_priority_high + 1.
      ELSEIF <fs_base>-priok = '4'.
        gv_priority_low = gv_priority_low + 1.
      ELSE.
        gv_priority_medium = gv_priority_medium + 1.
      ENDIF.

      CASE <fs_base>-status_code.
        WHEN 'COMPLETED'. gv_status_completed = gv_status_completed + 1.
        WHEN 'WAIT_TECO'. gv_status_wait_teco = gv_status_wait_teco + 1.
        WHEN 'HOLD'.      gv_status_hold = gv_status_hold + 1.
        WHEN 'PROGRESS'.  gv_status_progress = gv_status_progress + 1.
        WHEN OTHERS.      gv_status_released = gv_status_released + 1.
      ENDCASE.
    ENDLOOP.

    " 5. FETCH DURASI ACTUAL DARI AFRU
    TYPES: BEGIN OF ty_afru,
             aufnr TYPE afru-aufnr, pernr TYPE afru-pernr, isdd TYPE afru-isdd, isdz TYPE afru-isdz,
             iedd  TYPE afru-iedd, iedz TYPE afru-iedz,
             ismnw TYPE afru-ismnw, ismnu TYPE afru-ismnu,
             idaur TYPE afru-idaur, idaue TYPE afru-idaue,
           END OF ty_afru.
    DATA: lt_afru TYPE TABLE OF ty_afru, ls_afru TYPE ty_afru.

    TYPES: BEGIN OF ty_wo_agg,
             aufnr        TYPE aufnr,
             start_date   TYPE datum,
             start_time   TYPE uzeit,
             end_date     TYPE datum,
             end_time     TYPE uzeit,
             total_mnt    TYPE f,
             total_mnt_wo TYPE f,
           END OF ty_wo_agg.
    DATA: lt_wo_agg TYPE SORTED TABLE OF ty_wo_agg WITH NON-UNIQUE KEY aufnr,
          ls_wo_agg TYPE ty_wo_agg.

    SELECT aufnr pernr isdd isdz iedd iedz ismnw ismnu idaur idaue INTO TABLE lt_afru
      FROM afru
      FOR ALL ENTRIES IN lt_base_wo
      WHERE aufnr = lt_base_wo-aufnr AND stokz = space AND pernr <> space AND pernr <> '00000000'.

    SORT lt_afru BY aufnr isdd ASCENDING isdz ASCENDING.

    LOOP AT lt_afru INTO ls_afru.
      READ TABLE lt_wo_agg ASSIGNING FIELD-SYMBOL(<fs_agg>) WITH KEY aufnr = ls_afru-aufnr BINARY SEARCH.
      IF sy-subrc = 0.
        IF ls_afru-iedd > <fs_agg>-end_date OR ( ls_afru-iedd = <fs_agg>-end_date AND ls_afru-iedz > <fs_agg>-end_time ).
          <fs_agg>-end_date = ls_afru-iedd. <fs_agg>-end_time = ls_afru-iedz.
        ENDIF.
      ELSE.
        CLEAR ls_wo_agg.
        ls_wo_agg-aufnr = ls_afru-aufnr.
        ls_wo_agg-start_date = ls_afru-isdd. ls_wo_agg-start_time = ls_afru-isdz.
        ls_wo_agg-end_date = ls_afru-iedd. ls_wo_agg-end_time = ls_afru-iedz.
        ls_wo_agg-total_mnt = 0. ls_wo_agg-total_mnt_wo = 0.
        INSERT ls_wo_agg INTO TABLE lt_wo_agg ASSIGNING <fs_agg>.
      ENDIF.

      DATA: lv_mnt TYPE f.
      IF ls_afru-ismnu = 'MIN'. lv_mnt = ls_afru-ismnw.
      ELSEIF ls_afru-ismnu = 'HR' OR ls_afru-ismnu = 'H'. lv_mnt = ls_afru-ismnw * 60.
      ELSE. lv_mnt = ls_afru-ismnw. ENDIF.

      DATA: lv_mnt_wo TYPE f.
      IF ls_afru-idaue = 'MIN'. lv_mnt_wo = ls_afru-idaur.
      ELSEIF ls_afru-idaue = 'HR' OR ls_afru-idaue = 'H'. lv_mnt_wo = ls_afru-idaur * 60.
      ELSE. lv_mnt_wo = ls_afru-idaur. ENDIF.

      <fs_agg>-total_mnt = <fs_agg>-total_mnt + lv_mnt.
      <fs_agg>-total_mnt_wo = <fs_agg>-total_mnt_wo + lv_mnt_wo.
    ENDLOOP.

    " 6. PREPARE PO & PURCHASING DATA (SAFE DEDUPLICATED CDHDR FETCH)
    TYPES: BEGIN OF ty_po_data, aufnr TYPE aufnr, ebeln TYPE eban-ebeln, aedat TYPE ekko-aedat, END OF ty_po_data.
    DATA: lt_po_data TYPE TABLE OF ty_po_data, lt_po_sorted TYPE SORTED TABLE OF ty_po_data WITH NON-UNIQUE KEY aufnr aedat.

    SELECT k~aufnr a~ebeln b~aedat INTO TABLE lt_po_data
      FROM ebkn AS k
      INNER JOIN eban AS a ON a~banfn = k~banfn AND a~bnfpo = k~bnfpo
      INNER JOIN ekko AS b ON a~ebeln = b~ebeln
      FOR ALL ENTRIES IN lt_base_wo
      WHERE k~aufnr = lt_base_wo-aufnr AND a~ebeln <> space.

    lt_po_sorted = lt_po_data.

    TYPES: BEGIN OF ty_cdhdr_min, objectid TYPE cdhdr-objectid, utime TYPE cdhdr-utime, END OF ty_cdhdr_min.
    DATA: lt_cdhdr_raw TYPE TABLE OF ty_cdhdr_min,
          lt_cdhdr_min TYPE SORTED TABLE OF ty_cdhdr_min WITH NON-UNIQUE KEY objectid.

    TYPES: BEGIN OF ty_cdhdr_key, objectid TYPE cdhdr-objectid, END OF ty_cdhdr_key.
    DATA: lt_cdhdr_keys TYPE TABLE OF ty_cdhdr_key.

    IF lt_po_data IS NOT INITIAL.
      LOOP AT lt_po_data INTO DATA(ls_p_map).
        APPEND VALUE #( objectid = ls_p_map-ebeln ) TO lt_cdhdr_keys.
      ENDLOOP.
      SORT lt_cdhdr_keys BY objectid.
      DELETE ADJACENT DUPLICATES FROM lt_cdhdr_keys.

      IF lt_cdhdr_keys IS NOT INITIAL.
        SELECT objectid, utime FROM cdhdr INTO TABLE @lt_cdhdr_raw
          FOR ALL ENTRIES IN @lt_cdhdr_keys
          WHERE objectclas = 'EINKBELEG' AND objectid = @lt_cdhdr_keys-objectid.

        SORT lt_cdhdr_raw BY objectid ASCENDING utime DESCENDING.
        DELETE ADJACENT DUPLICATES FROM lt_cdhdr_raw COMPARING objectid.
        lt_cdhdr_min = lt_cdhdr_raw.
      ENDIF.
    ENDIF.

    " 7. PREPARE REQUESTER NAMES (QMEL BATCH)
    TYPES: BEGIN OF ty_qmel_req, qmnum TYPE qmel-qmnum, qmnam TYPE qmel-qmnam, END OF ty_qmel_req.
    DATA: lt_qmel_req TYPE SORTED TABLE OF ty_qmel_req WITH NON-UNIQUE KEY qmnum.

    SELECT qmnum, qmnam FROM qmel INTO TABLE @lt_qmel_req
      FOR ALL ENTRIES IN @lt_base_wo WHERE qmnum = @lt_base_wo-qmnum AND qmnum <> '000000000000'.

    TYPES: BEGIN OF ty_zuser, nik TYPE zuser_maint-nik, nama_karyawan TYPE zuser_maint-nama_karyawan, END OF ty_zuser.
    DATA: lt_zuser TYPE TABLE OF ty_zuser, ls_zuser TYPE ty_zuser.
    SELECT nik nama_karyawan INTO TABLE lt_zuser FROM zuser_maint.
    SORT lt_zuser BY nik.

    " 8. FINALIZE TABEL REPORT
    DATA: lv_total_mnt_int TYPE i, lv_jam_int TYPE i, lv_mnt_sisa TYPE i.
    DATA: lv_diff_days TYPE i, lv_diff_secs TYPE i, lv_total_mnt_wo_int TYPE i, lv_jam_wo_int TYPE i, lv_mnt_wo_sisa TYPE i.

    LOOP AT lt_base_wo ASSIGNING <fs_base>.
      CLEAR gs_report.
      gs_report-aufnr = <fs_base>-aufnr.
      SHIFT gs_report-aufnr LEFT DELETING LEADING '0'.
      gs_report-ktext = <fs_base>-ktext.

      CASE <fs_base>-status_code.
        WHEN 'COMPLETED'. gs_report-status_teks = 'Selesai'.
        WHEN 'WAIT_TECO'. gs_report-status_teks = 'Pengajuan Selesai'.
        WHEN 'HOLD'.      gs_report-status_teks = 'On Hold'.
        WHEN 'PROGRESS'.  gs_report-status_teks = 'In Progress'.
        WHEN OTHERS.      gs_report-status_teks = 'Released'.
      ENDCASE.

      gs_report-nik = <fs_base>-pernr.
      READ TABLE lt_zuser INTO ls_zuser WITH KEY nik = <fs_base>-pernr BINARY SEARCH.
      IF sy-subrc = 0. gs_report-nama_teknisi = ls_zuser-nama_karyawan. ELSE. gs_report-nama_teknisi = gv_pernr. ENDIF.

      READ TABLE lt_wo_agg INTO ls_wo_agg WITH KEY aufnr = <fs_base>-aufnr BINARY SEARCH.
      IF sy-subrc = 0.
        IF ls_wo_agg-start_date IS NOT INITIAL AND ls_wo_agg-start_date <> '00000000'.
          gs_report-start_time = |{ ls_wo_agg-start_date+6(2) }.{ ls_wo_agg-start_date+4(2) }.{ ls_wo_agg-start_date(4) } { ls_wo_agg-start_time(2) }:{ ls_wo_agg-start_time+2(2) }|.
        ELSE. gs_report-start_time = '-'. ENDIF.

        IF ls_wo_agg-end_date IS NOT INITIAL AND ls_wo_agg-end_date <> '00000000'.
          gs_report-end_time = |{ ls_wo_agg-end_date+6(2) }.{ ls_wo_agg-end_date+4(2) }.{ ls_wo_agg-end_date(4) } { ls_wo_agg-end_time(2) }:{ ls_wo_agg-end_time+2(2) }|.
        ELSE. gs_report-end_time = '-'. ENDIF.

        IF ls_wo_agg-start_date IS NOT INITIAL AND ls_wo_agg-end_date IS NOT INITIAL AND ls_wo_agg-end_date <> '00000000'.
           lv_diff_days = ls_wo_agg-end_date - ls_wo_agg-start_date.
           lv_diff_secs = ( lv_diff_days * 86400 ) + ls_wo_agg-end_time - ls_wo_agg-start_time.
           IF lv_diff_secs > 0. lv_total_mnt_wo_int = lv_diff_secs / 60. ELSE. lv_total_mnt_wo_int = 0. ENDIF.
        ELSE.
           lv_total_mnt_wo_int = 0.
        ENDIF.

        lv_total_mnt_int = ls_wo_agg-total_mnt.
        gs_report-durasi_jam = ls_wo_agg-total_mnt / 60.
      ELSE.
        gs_report-start_time = '-'. gs_report-end_time = '-'.
        lv_total_mnt_int = 0. lv_total_mnt_wo_int = 0. gs_report-durasi_jam = 0.
      ENDIF.

      lv_jam_int = lv_total_mnt_int DIV 60.
      lv_mnt_sisa = lv_total_mnt_int MOD 60.
      IF lv_jam_int > 0 AND lv_mnt_sisa > 0. gs_report-durasi_teks = |{ lv_jam_int } Jam { lv_mnt_sisa } Mnt|.
      ELSEIF lv_jam_int > 0. gs_report-durasi_teks = |{ lv_jam_int } Jam|.
      ELSEIF lv_mnt_sisa > 0. gs_report-durasi_teks = |{ lv_mnt_sisa } Mnt|.
      ELSE. gs_report-durasi_teks = '0 Mnt'. ENDIF.

      lv_jam_wo_int = lv_total_mnt_wo_int DIV 60.
      lv_mnt_wo_sisa = lv_total_mnt_wo_int MOD 60.
      IF lv_jam_wo_int > 0 AND lv_mnt_wo_sisa > 0. gs_report-durasi_wo_teks = |{ lv_jam_wo_int } Jam { lv_mnt_wo_sisa } Mnt|.
      ELSEIF lv_jam_wo_int > 0. gs_report-durasi_wo_teks = |{ lv_jam_wo_int } Jam|.
      ELSEIF lv_mnt_wo_sisa > 0. gs_report-durasi_wo_teks = |{ lv_mnt_wo_sisa } Mnt|.
      ELSE. gs_report-durasi_wo_teks = '0 Mnt'. ENDIF.

      " KALKULASI DURASI PURCHASING IN-MEMORY
      READ TABLE lt_part_flag INTO ls_pflag WITH KEY aufnr = <fs_base>-aufnr BINARY SEARCH.
      IF sy-subrc = 0 AND ls_pflag-has_part = 'X'.
        IF ls_pflag-is_purchasing = 'X'.
          DATA: lv_hold_date TYPE datum, lv_hold_time TYPE uzeit,
                lv_cut_date  TYPE datum, lv_cut_time  TYPE uzeit,
                lv_purch_mnt TYPE i.

          CLEAR: lv_hold_date, lv_hold_time, lv_cut_date, lv_cut_time, lv_purch_mnt.

          READ TABLE lt_afru INTO ls_afru WITH KEY aufnr = <fs_base>-aufnr.
          IF sy-subrc = 0.
            lv_hold_date = ls_afru-iedd. lv_hold_time = ls_afru-iedz.
          ENDIF.

          DATA: lt_single_po TYPE TABLE OF ty_po_data.
          LOOP AT lt_po_sorted INTO DATA(ls_ps) WHERE aufnr = <fs_base>-aufnr.
            APPEND ls_ps TO lt_single_po.
          ENDLOOP.

          IF lt_single_po IS NOT INITIAL.
            SORT lt_single_po BY aedat DESCENDING.
            READ TABLE lt_single_po INTO DATA(ls_p_top) INDEX 1.
            lv_cut_date = ls_p_top-aedat.

            DATA: lv_obj_find TYPE cdhdr-objectid.
            lv_obj_find = ls_p_top-ebeln.
            READ TABLE lt_cdhdr_min INTO DATA(ls_cd) WITH KEY objectid = lv_obj_find BINARY SEARCH.
            IF sy-subrc = 0 AND ls_cd-utime IS NOT INITIAL.
              lv_cut_time = ls_cd-utime.
            ELSE.
              lv_cut_time = '120000'.
            ENDIF.
          ELSE.
            lv_cut_date = sy-datum. lv_cut_time = sy-uzeit.
          ENDIF.

          IF lv_hold_date IS NOT INITIAL AND lv_hold_date <> '00000000'.
            IF lv_cut_date >= lv_hold_date.
               DATA: lv_purch_days TYPE i, lv_purch_secs TYPE i.
               lv_purch_days = lv_cut_date - lv_hold_date.
               lv_purch_secs = ( lv_purch_days * 86400 ) + lv_cut_time - lv_hold_time.
               IF lv_purch_secs > 0. lv_purch_mnt = lv_purch_secs / 60. ENDIF.
            ENDIF.
          ENDIF.

          DATA: lv_jam_purch_int TYPE i, lv_mnt_purch_sisa TYPE i.
          gs_report-durasi_purch_jam = lv_purch_mnt / 60.

          lv_jam_purch_int = lv_purch_mnt DIV 60.
          lv_mnt_purch_sisa = lv_purch_mnt MOD 60.

          IF lv_jam_purch_int > 0 AND lv_mnt_purch_sisa > 0.
            gs_report-durasi_purch_teks = |{ lv_jam_purch_int } Jam { lv_mnt_purch_sisa } Mnt|.
          ELSEIF lv_jam_purch_int > 0.
            gs_report-durasi_purch_teks = |{ lv_jam_purch_int } Jam|.
          ELSEIF lv_mnt_purch_sisa > 0.
            gs_report-durasi_purch_teks = |{ lv_mnt_purch_sisa } Mnt|.
          ELSE.
            gs_report-durasi_purch_teks = '0 Mnt'.
          ENDIF.

          gv_total_purch_jam = gv_total_purch_jam + gs_report-durasi_purch_jam.
          gv_total_wo_purch = gv_total_wo_purch + 1.
        ELSE.
          gs_report-durasi_purch_teks = 'STOCK'. gs_report-durasi_purch_jam = 0.
        ENDIF.
      ELSE.
        gs_report-durasi_purch_teks = '-'. gs_report-durasi_purch_jam = 0.
      ENDIF.

      " CARI NAMA REQUESTER (IN-MEMORY)
      DATA: lv_req_name TYPE string, lv_search_name TYPE string.
      CLEAR: lv_req_name, lv_search_name.

      READ TABLE lt_qmel_req INTO DATA(ls_qreq) WITH KEY qmnum = <fs_base>-qmnum BINARY SEARCH.
      IF sy-subrc = 0 AND ls_qreq-qmnam IS NOT INITIAL.
        lv_search_name = ls_qreq-qmnam.
        REPLACE FIRST OCCURRENCE OF 'Bpk. ' IN lv_search_name WITH ''.
        REPLACE FIRST OCCURRENCE OF 'Bpk '  IN lv_search_name WITH ''.
        REPLACE FIRST OCCURRENCE OF 'Bapak ' IN lv_search_name WITH ''.
        REPLACE FIRST OCCURRENCE OF 'Ibu '   IN lv_search_name WITH ''.
        REPLACE FIRST OCCURRENCE OF 'Sdr '   IN lv_search_name WITH ''.
        REPLACE FIRST OCCURRENCE OF 'BPK. ' IN lv_search_name WITH ''.
        REPLACE FIRST OCCURRENCE OF 'BPK '  IN lv_search_name WITH ''.
        REPLACE FIRST OCCURRENCE OF 'BAPAK ' IN lv_search_name WITH ''.
        REPLACE FIRST OCCURRENCE OF 'IBU '   IN lv_search_name WITH ''.
        REPLACE FIRST OCCURRENCE OF 'SDR '   IN lv_search_name WITH ''.
        CONDENSE lv_search_name.

        LOOP AT lt_zuser INTO DATA(ls_u_match).
          IF ls_u_match-nama_karyawan CS lv_search_name.
            lv_req_name = ls_u_match-nama_karyawan.
            EXIT.
          ENDIF.
        ENDLOOP.
        IF lv_req_name IS INITIAL. lv_req_name = lv_search_name. ENDIF.
      ENDIF.

      IF lv_req_name IS INITIAL. lv_req_name = '-'. ENDIF.
      gs_report-nama_requester = lv_req_name.
      APPEND gs_report TO gt_report.
      gv_total_jam = gv_total_jam + gs_report-durasi_jam.
    ENDLOOP.

  ENDIF.

  gv_total_wo = gv_status_completed.
  IF gv_total_wo_created > 0.
    gv_avg_durasi = gv_total_jam / gv_total_wo_created.
  ELSE.
    gv_avg_durasi = 0.
  ENDIF.

  IF gv_total_wo_purch > 0.
    gv_avg_purch = gv_total_purch_jam / gv_total_wo_purch.
  ELSE.
    gv_avg_purch = 0.
  ENDIF.

ELSEIF gv_tab = 'FINANSIAL'.

  CLEAR: gv_total_cost, gv_total_mat, gv_total_jasa, gv_chart_mat, gv_chart_jasa, gv_cost_table_html.

  TYPES: BEGIN OF ty_base_wo_fin,
           aufnr TYPE viaufks-aufnr,
           objnr TYPE viaufks-objnr,
           ktext TYPE viaufks-ktext,
           pernr TYPE zuser_maint-nik,
           erdat TYPE viaufks-erdat,
         END OF ty_base_wo_fin.
  DATA: lt_base_wo_fin TYPE TABLE OF ty_base_wo_fin.

  IF lv_req_mekanik = 'ALL'.
    SELECT a~aufnr, a~objnr, a~ktext,
           CASE WHEN b~pernr IS NOT NULL AND b~pernr <> '00000000' AND b~pernr <> ' '
                THEN b~pernr ELSE a~ernam END AS pernr,
           a~erdat INTO TABLE @lt_base_wo_fin
      FROM viaufks AS a
      LEFT OUTER JOIN afvc AS b ON a~aufpl = b~aufpl
      WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
        AND a~auart IN ('Z001', 'Z002')
        AND a~equnr <> ' '
        AND a~werks IN @lr_werks.
  ELSE.
    SELECT a~aufnr, a~objnr, a~ktext,
           CASE WHEN b~pernr IS NOT NULL AND b~pernr <> '00000000' AND b~pernr <> ' '
                THEN b~pernr ELSE a~ernam END AS pernr,
           a~erdat INTO TABLE @lt_base_wo_fin
      FROM viaufks AS a
      LEFT OUTER JOIN afvc AS b ON a~aufpl = b~aufpl
      WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
        AND a~auart IN ('Z001', 'Z002')
        AND a~equnr <> ' '
        AND a~werks IN @lr_werks
        AND ( ( b~pernr IS NOT NULL AND b~pernr = @lv_req_mekanik ) OR a~ernam = @lv_req_mekanik ).
  ENDIF.

  SORT lt_base_wo_fin BY aufnr ASCENDING.
  DELETE ADJACENT DUPLICATES FROM lt_base_wo_fin COMPARING aufnr.
  DELETE lt_base_wo_fin WHERE pernr = 'KMI-U146' OR pernr = 'KMI-U147'.

  IF lt_base_wo_fin[] IS NOT INITIAL.

    DATA: lt_fin_objnr TYPE TABLE OF ty_objnr, lt_fin_sys_txt TYPE TABLE OF ty_stat_txt,
          lt_fin_smap TYPE SORTED TABLE OF ty_status_map WITH NON-UNIQUE KEY objnr.

    LOOP AT lt_base_wo_fin ASSIGNING FIELD-SYMBOL(<fs_fobj>).
      APPEND VALUE #( objnr = <fs_fobj>-objnr ) TO lt_fin_objnr.
    ENDLOOP.
    SORT lt_fin_objnr BY objnr. DELETE ADJACENT DUPLICATES FROM lt_fin_objnr.

    SELECT j~objnr, t~txt04 FROM jest AS j
      INNER JOIN tj02t AS t ON t~istat = j~stat AND t~spras = @sy-langu
      INTO TABLE @lt_fin_sys_txt
      FOR ALL ENTRIES IN @lt_fin_objnr
      WHERE j~objnr = @lt_fin_objnr-objnr AND j~inact = @space AND j~stat LIKE 'I%'.

    LOOP AT lt_fin_sys_txt INTO DATA(ls_fst).
      READ TABLE lt_fin_smap ASSIGNING <fs_smap> WITH KEY objnr = ls_fst-objnr BINARY SEARCH.
      IF sy-subrc = 0.
        <fs_smap>-sys_text = <fs_smap>-sys_text && ' ' && ls_fst-txt04.
      ELSE.
        CLEAR ls_map_row. ls_map_row-objnr = ls_fst-objnr. ls_map_row-sys_text = ls_fst-txt04.
        INSERT ls_map_row INTO TABLE lt_fin_smap.
      ENDIF.
    ENDLOOP.

    TYPES: BEGIN OF ty_coep, objnr TYPE coep-objnr, vrgng TYPE coep-vrgng, twaer TYPE coep-twaer, wtgbtr TYPE coep-wtgbtr, END OF ty_coep.
    DATA: lt_coep TYPE TABLE OF ty_coep, ls_coep TYPE ty_coep.

    SELECT objnr, vrgng, twaer, wtgbtr INTO TABLE @lt_coep
      FROM coep FOR ALL ENTRIES IN @lt_base_wo_fin WHERE objnr = @lt_base_wo_fin-objnr.
    SORT lt_coep BY objnr.

    TYPES: BEGIN OF ty_zuser_fin, nik TYPE zuser_maint-nik, nama_karyawan TYPE zuser_maint-nama_karyawan, END OF ty_zuser_fin.
    DATA: lt_zuser_fin TYPE TABLE OF ty_zuser_fin, ls_zuser_fin TYPE ty_zuser_fin.
    SELECT nik nama_karyawan INTO TABLE lt_zuser_fin FROM zuser_maint FOR ALL ENTRIES IN lt_base_wo_fin WHERE nik = lt_base_wo_fin-pernr.
    SORT lt_zuser_fin BY nik.

    TYPES: BEGIN OF ty_afru_fin, aufnr TYPE afru-aufnr, ismnw TYPE afru-ismnw, ismnu TYPE afru-ismnu, END OF ty_afru_fin.
    DATA: lt_afru_fin TYPE TABLE OF ty_afru_fin, ls_afru_fin TYPE ty_afru_fin.
    SELECT aufnr ismnw ismnu INTO TABLE lt_afru_fin FROM afru FOR ALL ENTRIES IN lt_base_wo_fin WHERE aufnr = lt_base_wo_fin-aufnr AND stokz = space AND pernr <> space.
    SORT lt_afru_fin BY aufnr.

    DATA: lv_tot_all TYPE f, lv_tot_mat TYPE f, lv_tot_jasa TYPE f,
          lv_wo_tot TYPE f, lv_wo_mat TYPE f, lv_wo_jasa TYPE f,
          lv_val_idr TYPE f, lv_total_mnt_fin TYPE f.

    DATA: lv_str_wo_tot TYPE string, lv_str_wo_mat TYPE string, lv_str_wo_jasa TYPE string.
    DATA: lv_nama_tek TYPE string, lv_aufnr_clean TYPE string.

    DATA: lv_rate_usd TYPE f VALUE '0.081241',
          lv_1_usd    TYPE f VALUE 1,
          lv_kurs_idr TYPE f, lv_rate_idr TYPE f.

    DATA: lv_final_mat  TYPE p DECIMALS 0, lv_final_jasa TYPE p DECIMALS 0,
          lv_final_tot  TYPE p DECIMALS 0, lv_final_kurs TYPE p DECIMALS 0, lv_str_kurs TYPE string.

    DATA: lv_ktext_fin TYPE string, lv_sys_status_fin TYPE string.

    LOOP AT lt_base_wo_fin ASSIGNING FIELD-SYMBOL(<fs_wo_fin>).
      CLEAR: lv_wo_tot, lv_wo_mat, lv_wo_jasa, lv_total_mnt_fin, lv_kurs_idr, lv_rate_idr, lv_ktext_fin, lv_sys_status_fin.

      READ TABLE lt_fin_smap INTO DATA(ls_fmap) WITH KEY objnr = <fs_wo_fin>-objnr BINARY SEARCH.
      IF sy-subrc = 0. lv_sys_status_fin = ls_fmap-sys_text. ENDIF.

      lv_ktext_fin = <fs_wo_fin>-ktext.
      TRANSLATE lv_ktext_fin TO UPPER CASE.

      IF lv_ktext_fin CS 'TEST' OR lv_ktext_fin CS 'COBA' OR lv_sys_status_fin CS 'DLFL'.
         CLEAR <fs_wo_fin>-aufnr.
         CONTINUE.
      ENDIF.

      CALL FUNCTION 'CONVERT_TO_LOCAL_CURRENCY'
        EXPORTING
          client           = sy-mandt
          date             = <fs_wo_fin>-erdat
          foreign_amount   = lv_1_usd
          foreign_currency = 'USD'
          local_currency   = 'IDR'
          type_of_rate     = 'M'
        IMPORTING
          local_amount     = lv_kurs_idr
        EXCEPTIONS OTHERS = 6.

      IF sy-subrc = 0. lv_kurs_idr = lv_kurs_idr * 100. ELSE. lv_kurs_idr = 16200. ENDIF.
      lv_rate_idr = lv_kurs_idr * lv_rate_usd.

      DATA: lv_conv_amt TYPE p DECIMALS 2.

      LOOP AT lt_coep INTO ls_coep WHERE objnr = <fs_wo_fin>-objnr.
        IF ls_coep-twaer CS 'ID'.
          lv_val_idr = ls_coep-wtgbtr * 100.
        ELSE.
          CLEAR lv_conv_amt.
          CALL FUNCTION 'CONVERT_TO_LOCAL_CURRENCY'
            EXPORTING
              client           = sy-mandt
              date             = <fs_wo_fin>-erdat
              foreign_amount   = ls_coep-wtgbtr
              foreign_currency = ls_coep-twaer
              local_currency   = 'IDR'
              type_of_rate     = 'M'
            IMPORTING
              local_amount     = lv_conv_amt
            EXCEPTIONS OTHERS = 6.
          IF sy-subrc = 0. lv_val_idr = lv_conv_amt * 100. ELSE. lv_val_idr = ls_coep-wtgbtr * 16200. ENDIF.
        ENDIF.
        lv_wo_tot = lv_wo_tot + lv_val_idr.
      ENDLOOP.

      LOOP AT lt_afru_fin INTO ls_afru_fin WHERE aufnr = <fs_wo_fin>-aufnr.
        IF ls_afru_fin-ismnu = 'MIN'. lv_total_mnt_fin = lv_total_mnt_fin + ls_afru_fin-ismnw.
        ELSEIF ls_afru_fin-ismnu = 'HR' OR ls_afru_fin-ismnu = 'H'. lv_total_mnt_fin = lv_total_mnt_fin + ( ls_afru_fin-ismnw * 60 ).
        ELSE. lv_total_mnt_fin = lv_total_mnt_fin + ls_afru_fin-ismnw. ENDIF.
      ENDLOOP.

      lv_wo_jasa = lv_total_mnt_fin * lv_rate_idr.
      lv_wo_mat = lv_wo_tot - lv_wo_jasa.
      IF lv_wo_mat < 0. lv_wo_mat = 0. lv_wo_jasa = lv_wo_tot. ENDIF.

      lv_tot_mat  = lv_tot_mat + lv_wo_mat.
      lv_tot_jasa = lv_tot_jasa + lv_wo_jasa.
      lv_tot_all  = lv_tot_all + lv_wo_tot.

      lv_aufnr_clean = <fs_wo_fin>-aufnr. SHIFT lv_aufnr_clean LEFT DELETING LEADING '0'.
      READ TABLE lt_zuser_fin INTO ls_zuser_fin WITH KEY nik = <fs_wo_fin>-pernr BINARY SEARCH.
      IF sy-subrc = 0. lv_nama_tek = ls_zuser_fin-nama_karyawan. ELSE. lv_nama_tek = <fs_wo_fin>-pernr. ENDIF.

      lv_final_mat = lv_wo_mat. lv_final_jasa = lv_wo_jasa. lv_final_tot = lv_wo_tot. lv_final_kurs = lv_kurs_idr.
      lv_str_wo_mat = |{ lv_final_mat }|. lv_str_wo_jasa = |{ lv_final_jasa }|. lv_str_wo_tot = |{ lv_final_tot }|. lv_str_kurs = |{ lv_final_kurs }|.

      gv_cost_table_html = gv_cost_table_html && |<tr>| &&
        |<td class="font-extrabold text-slate-700">#{ lv_aufnr_clean }</td>| &&
        |<td class="text-slate-600 truncate max-w-xs">{ <fs_wo_fin>-ktext }</td>| &&
        |<td class="font-bold text-slate-700">{ lv_nama_tek }</td>| &&
        |<td class="text-slate-500 font-semibold format-rupiah">{ lv_str_kurs }</td>| &&
        |<td class="text-orange-600 font-semibold format-rupiah">{ lv_str_wo_mat }</td>| &&
        |<td class="text-purple-600 font-semibold format-rupiah">{ lv_str_wo_jasa }</td>| &&
        |<td class="text-blue-700 font-extrabold format-rupiah bg-blue-50/50">{ lv_str_wo_tot }</td>| &&
        |</tr>|.
    ENDLOOP.

    DELETE lt_base_wo_fin WHERE aufnr IS INITIAL.

    DATA: lv_final_all_mat  TYPE p DECIMALS 0, lv_final_all_jasa TYPE p DECIMALS 0, lv_final_all_tot  TYPE p DECIMALS 0.
    lv_final_all_mat  = lv_tot_mat. lv_final_all_jasa = lv_tot_jasa. lv_final_all_tot  = lv_tot_all.

    gv_chart_mat  = |{ lv_final_all_mat }|. gv_chart_jasa = |{ lv_final_all_jasa }|.
    gv_total_mat  = |{ lv_final_all_mat }|. gv_total_jasa = |{ lv_final_all_jasa }|. gv_total_cost = |{ lv_final_all_tot }|.
  ENDIF.

ELSEIF gv_tab = 'KEANDALAN'.

  CLEAR: gv_rel_tot_bd, gv_rel_avg_mttr, gv_rel_top_actor, gv_rel_chart_lbl, gv_rel_chart_dat, gv_rel_table_html.

  TYPES: BEGIN OF ty_qmel_down, qmnum TYPE viqmel-qmnum, equnr TYPE viqmel-equnr, ausvn TYPE viqmel-ausvn, auztv TYPE viqmel-auztv, ausbs TYPE viqmel-ausbs, auztb TYPE viqmel-auztb, qmdat TYPE viqmel-qmdat, END OF ty_qmel_down.
  DATA: lt_qmel TYPE TABLE OF ty_qmel_down, ls_qmel TYPE ty_qmel_down.

  SELECT qmnum equnr ausvn auztv ausbs auztb qmdat INTO TABLE lt_qmel
    FROM viqmel WHERE qmdat BETWEEN lv_sap_start AND lv_sap_end AND equnr <> space AND iwerk IN lr_werks.

  TYPES: BEGIN OF ty_rel_agg, equnr TYPE equnr, eqktx TYPE eqkt-eqktx, freq TYPE i, total_down TYPE f, mttr TYPE f, END OF ty_rel_agg.
  DATA: lt_rel_agg TYPE SORTED TABLE OF ty_rel_agg WITH NON-UNIQUE KEY equnr, ls_rel_agg TYPE ty_rel_agg.

  DATA: lv_down_jam TYPE f, lv_total_all_down TYPE f, lv_total_insiden TYPE i,
        lv_start_date TYPE datum, lv_start_time TYPE uzeit, lv_end_date TYPE datum, lv_end_time TYPE uzeit,
        lv_diff_days_rel TYPE i, lv_diff_secs_rel TYPE i.

  LOOP AT lt_qmel INTO ls_qmel.
    CLEAR: lv_diff_days_rel, lv_diff_secs_rel, lv_down_jam.

    IF ls_qmel-ausvn IS INITIAL OR ls_qmel-ausvn = '00000000'.
      lv_start_date = ls_qmel-qmdat. lv_start_time = '000000'.
    ELSE.
      lv_start_date = ls_qmel-ausvn. lv_start_time = ls_qmel-auztv.
    ENDIF.

    IF ls_qmel-ausbs IS INITIAL OR ls_qmel-ausbs = '00000000'.
      lv_end_date = sy-datum. lv_end_time = sy-uzeit.
    ELSE.
      lv_end_date = ls_qmel-ausbs. lv_end_time = ls_qmel-auztb.
    ENDIF.

    lv_diff_days_rel = lv_end_date - lv_start_date.
    lv_diff_secs_rel = ( lv_diff_days_rel * 86400 ) + lv_end_time - lv_start_time.

    IF lv_diff_secs_rel > 0. lv_down_jam = lv_diff_secs_rel / 3600. ELSE. lv_down_jam = 2. ENDIF.

    READ TABLE lt_rel_agg ASSIGNING FIELD-SYMBOL(<fs_rel>) WITH KEY equnr = ls_qmel-equnr BINARY SEARCH.
    IF sy-subrc <> 0.
      CLEAR ls_rel_agg. ls_rel_agg-equnr = ls_qmel-equnr. ls_rel_agg-freq = 1. ls_rel_agg-total_down = lv_down_jam.
      INSERT ls_rel_agg INTO TABLE lt_rel_agg ASSIGNING <fs_rel>.
    ELSE.
      <fs_rel>-freq = <fs_rel>-freq + 1. <fs_rel>-total_down = <fs_rel>-total_down + lv_down_jam.
    ENDIF.

    lv_total_all_down = lv_total_all_down + lv_down_jam.
    lv_total_insiden  = lv_total_insiden + 1.
  ENDLOOP.

  DATA: lt_rel_final TYPE STANDARD TABLE OF ty_rel_agg.

  TYPES: BEGIN OF ty_eqkt_min, equnr TYPE eqkt-equnr, eqktx TYPE eqkt-eqktx, END OF ty_eqkt_min.
  DATA: lt_eqkt_min TYPE SORTED TABLE OF ty_eqkt_min WITH NON-UNIQUE KEY equnr.

  IF lt_rel_agg IS NOT INITIAL.
    SELECT equnr, eqktx FROM eqkt INTO TABLE @lt_eqkt_min
      FOR ALL ENTRIES IN @lt_qmel WHERE equnr = @lt_qmel-equnr AND spras = @sy-langu.
  ENDIF.

  LOOP AT lt_rel_agg ASSIGNING <fs_rel>.
    READ TABLE lt_eqkt_min INTO DATA(ls_eq) WITH KEY equnr = <fs_rel>-equnr BINARY SEARCH.
    IF sy-subrc = 0. <fs_rel>-eqktx = ls_eq-eqktx. ELSE. <fs_rel>-eqktx = 'Tanpa Nama Aset'. ENDIF.
    <fs_rel>-mttr = <fs_rel>-total_down / <fs_rel>-freq.
    APPEND <fs_rel> TO lt_rel_final.
  ENDLOOP.

  SORT lt_rel_final BY freq DESCENDING total_down DESCENDING.

  DATA: lv_loop_idx TYPE i VALUE 0, lv_clean_eq TYPE string,
        lv_str_freq TYPE string, lv_str_down TYPE string,
        lv_str_mttr TYPE string, lv_js_name  TYPE string.

  gv_rel_tot_bd = |{ lv_total_insiden }|.

  IF lv_total_insiden > 0.
    DATA: lv_avg_f TYPE f. lv_avg_f = lv_total_all_down / lv_total_insiden.
    DATA: lv_avg_p TYPE p DECIMALS 1. lv_avg_p = lv_avg_f.
    gv_rel_avg_mttr = |{ lv_avg_p }|.
  ELSE.
    gv_rel_avg_mttr = '0.0'. gv_rel_top_actor = 'Aman'.
  ENDIF.

  LOOP AT lt_rel_final INTO ls_rel_agg.
    lv_loop_idx = lv_loop_idx + 1.
    IF lv_loop_idx = 1. gv_rel_top_actor = ls_rel_agg-eqktx. ENDIF.

    lv_clean_eq = ls_rel_agg-equnr. SHIFT lv_clean_eq LEFT DELETING LEADING '0'.
    lv_str_freq = |{ ls_rel_agg-freq }|.

    DATA: lv_down_p TYPE p DECIMALS 1, lv_mttr_p TYPE p DECIMALS 1.
    lv_down_p = ls_rel_agg-total_down. lv_mttr_p = ls_rel_agg-mttr.
    lv_str_down = |{ lv_down_p }|. lv_str_mttr = |{ lv_mttr_p }|.

    gv_rel_table_html = gv_rel_table_html && |<tr>| &&
        |<td class="font-bold text-slate-700">{ lv_clean_eq }</td>| &&
        |<td class="text-slate-600 truncate max-w-xs">{ ls_rel_agg-eqktx }</td>| &&
        |<td class="text-center font-extrabold text-rose-500">{ lv_str_freq }</td>| &&
        |<td class="text-center font-semibold text-slate-500">{ lv_str_down }</td>| &&
        |<td class="text-center font-extrabold text-indigo-700 bg-indigo-50/50">{ lv_str_mttr }</td>| &&
        |</tr>|.

    IF lv_loop_idx <= 10.
      lv_js_name = ls_rel_agg-eqktx. REPLACE ALL OCCURRENCES OF `'` IN lv_js_name WITH ` `.
      IF gv_rel_chart_lbl IS INITIAL.
        gv_rel_chart_lbl = |'{ lv_js_name }'|. gv_rel_chart_dat = lv_str_freq.
      ELSE.
        gv_rel_chart_lbl = gv_rel_chart_lbl && |, '{ lv_js_name }'|. gv_rel_chart_dat = gv_rel_chart_dat && |, { lv_str_freq }|.
      ENDIF.
    ENDIF.
  ENDLOOP.

ELSEIF gv_tab = 'KATEGORI'.

  CLEAR: gv_kat_table_html, gv_kat_chart_lbl, gv_kat_chart_dat, gv_kat_tot_insiden.

  TYPES: BEGIN OF ty_kat_base, aufnr TYPE viaufks-aufnr, ingpr TYPE viaufks-ingpr, objnr TYPE viaufks-objnr, END OF ty_kat_base.
  DATA: lt_kat_wo TYPE TABLE OF ty_kat_base.

  SELECT a~aufnr a~ingpr a~objnr INTO TABLE lt_kat_wo
    FROM viaufks AS a WHERE a~erdat BETWEEN lv_sap_start AND lv_sap_end AND a~auart = 'Z001' AND a~equnr <> space AND a~werks IN lr_werks.

  IF lt_kat_wo IS NOT INITIAL.
    DATA: lt_kat_objnr TYPE TABLE OF ty_objnr, lt_kat_sys_txt TYPE TABLE OF ty_stat_txt,
          lt_kat_smap  TYPE SORTED TABLE OF ty_status_map WITH NON-UNIQUE KEY objnr.

    LOOP AT lt_kat_wo ASSIGNING FIELD-SYMBOL(<fs_kwo>).
      APPEND VALUE #( objnr = <fs_kwo>-objnr ) TO lt_kat_objnr.
    ENDLOOP.
    SORT lt_kat_objnr BY objnr. DELETE ADJACENT DUPLICATES FROM lt_kat_objnr.

    SELECT j~objnr, t~txt04 FROM jest AS j
      INNER JOIN tj02t AS t ON t~istat = j~stat AND t~spras = @sy-langu
      INTO TABLE @lt_kat_sys_txt FOR ALL ENTRIES IN @lt_kat_objnr
      WHERE j~objnr = @lt_kat_objnr-objnr AND j~inact = @space AND j~stat LIKE 'I%'.

    LOOP AT lt_kat_sys_txt INTO DATA(ls_kst).
      READ TABLE lt_kat_smap ASSIGNING <fs_smap> WITH KEY objnr = ls_kst-objnr BINARY SEARCH.
      IF sy-subrc = 0.
        <fs_smap>-sys_text = <fs_smap>-sys_text && ' ' && ls_kst-txt04.
      ELSE.
        CLEAR ls_map_row. ls_map_row-objnr = ls_kst-objnr. ls_map_row-sys_text = ls_kst-txt04. INSERT ls_map_row INTO TABLE lt_kat_smap.
      ENDIF.
    ENDLOOP.

    TYPES: BEGIN OF ty_kat_agg, ingpr TYPE ingrp, kategori TYPE string, total TYPE i, selesai TYPE i, proses TYPE i, END OF ty_kat_agg.
    DATA: lt_kat_agg TYPE TABLE OF ty_kat_agg, ls_kat_agg TYPE ty_kat_agg.

    LOOP AT lt_kat_wo ASSIGNING FIELD-SYMBOL(<fs_kat>).
      CLEAR ls_kat_agg. ls_kat_agg-ingpr = <fs_kat>-ingpr.

      CASE <fs_kat>-ingpr.
        WHEN '11' OR '21' OR '31'. ls_kat_agg-kategori = 'Airmatic Breakdown'.
        WHEN '12' OR '22' OR '32'. ls_kat_agg-kategori = 'Electrical Breakdown'.
        WHEN '13' OR '23' OR '33'. ls_kat_agg-kategori = 'Mechanic Breakdown'.
        WHEN '14' OR '24' OR '34'. ls_kat_agg-kategori = 'Electronic Breakdown'.
        WHEN '15' OR '25' OR '35'. ls_kat_agg-kategori = 'Electrometer Breakdown'.
        WHEN OTHERS.               ls_kat_agg-kategori = 'Lainnya'.
      ENDCASE.

      DATA: lv_sys_status_kat TYPE string. CLEAR lv_sys_status_kat.
      READ TABLE lt_kat_smap INTO DATA(ls_ksm) WITH KEY objnr = <fs_kat>-objnr BINARY SEARCH.
      IF sy-subrc = 0. lv_sys_status_kat = ls_ksm-sys_text. ENDIF.

      READ TABLE lt_kat_agg ASSIGNING FIELD-SYMBOL(<fs_agg_kat>) WITH KEY kategori = ls_kat_agg-kategori.
      IF sy-subrc <> 0.
        ls_kat_agg-total = 1.
        IF lv_sys_status_kat CS 'TECO'. ls_kat_agg-selesai = 1. ELSE. ls_kat_agg-proses = 1. ENDIF.
        APPEND ls_kat_agg TO lt_kat_agg.
      ELSE.
        <fs_agg_kat>-total = <fs_agg_kat>-total + 1.
        IF lv_sys_status_kat CS 'TECO'. <fs_agg_kat>-selesai = <fs_agg_kat>-selesai + 1. ELSE. <fs_agg_kat>-proses = <fs_agg_kat>-proses + 1. ENDIF.
      ENDIF.

      gv_kat_tot_insiden = gv_kat_tot_insiden + 1.
    ENDLOOP.

    SORT lt_kat_agg BY total DESCENDING.

    LOOP AT lt_kat_agg INTO ls_kat_agg.
      gv_kat_table_html = gv_kat_table_html && |<tr>| &&
        |<td class="font-extrabold text-slate-700">{ ls_kat_agg-kategori }</td>| &&
        |<td class="text-center font-bold text-slate-600">{ ls_kat_agg-total }</td>| &&
        |<td class="text-center font-bold text-emerald-600">{ ls_kat_agg-selesai }</td>| &&
        |<td class="text-center font-bold text-blue-600">{ ls_kat_agg-proses }</td>| &&
        |</tr>|.

      IF gv_kat_chart_lbl IS INITIAL.
        gv_kat_chart_lbl = |'{ ls_kat_agg-kategori }'|. gv_kat_chart_dat = |{ ls_kat_agg-total }|.
      ELSE.
        gv_kat_chart_lbl = gv_kat_chart_lbl && |, '{ ls_kat_agg-kategori }'|. gv_kat_chart_dat = gv_kat_chart_dat && |, { ls_kat_agg-total }|.
      ENDIF.
    ENDLOOP.
  ENDIF.
ENDIF.
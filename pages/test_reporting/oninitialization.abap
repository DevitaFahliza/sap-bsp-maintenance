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

" GEDUNG: filter jenis objek (ALL / MESIN / GEDUNG)
DATA: lv_req_objek TYPE string.
lv_req_objek = request->get_form_field( 'filter_objek' ).
TRANSLATE lv_req_objek TO UPPER CASE.
IF lv_req_objek <> 'MESIN' AND lv_req_objek <> 'GEDUNG'.
  lv_req_objek = 'ALL'.
ENDIF.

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
    DATA(lv_rep_mek_chk) = ls_mek-nama.
    TRANSLATE lv_rep_mek_chk TO UPPER CASE.
    IF lv_rep_mek_chk CS 'KELVIN ERLANGGA'
       OR lv_rep_mek_chk CS 'MOHAMMAD SHOLEH'
       OR lv_rep_mek_chk CS 'AHMAD RIDHO'
       OR lv_rep_mek_chk CS 'DANIEL KURNIA'
       OR lv_rep_mek_chk CS 'DAVID RIZALDY'.
      CONTINUE.
    ENDIF.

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
           op_objnr TYPE j_objnr, equnr TYPE viaufks-equnr, tplnr TYPE viaufks-tplnr,
           status_code TYPE string, has_part TYPE char1,
         END OF ty_base_wo.
  DATA: lt_base_wo TYPE TABLE OF ty_base_wo.

  IF lv_req_mekanik = 'ALL'.
    SELECT a~aufnr a~auart a~priok a~erdat a~ktext a~objnr a~idat2 a~qmnum b~pernr b~objnr AS op_objnr a~equnr a~tplnr
      INTO TABLE lt_base_wo
      FROM viaufks AS a
      INNER JOIN afvc AS b ON a~aufpl = b~aufpl
      WHERE a~erdat BETWEEN lv_sap_start AND lv_sap_end
        AND a~auart IN ('Z001', 'Z002')
        AND ( a~equnr <> space OR a~tplnr <> space )
        AND a~werks IN lr_werks
        AND b~pernr <> space AND b~pernr <> '00000000'.
  ELSE.
    SELECT a~aufnr a~auart a~priok a~erdat a~ktext a~objnr a~idat2 a~qmnum b~pernr b~objnr AS op_objnr a~equnr a~tplnr
      INTO TABLE lt_base_wo
      FROM viaufks AS a
      INNER JOIN afvc AS b ON a~aufpl = b~aufpl
      WHERE a~erdat BETWEEN lv_sap_start AND lv_sap_end
        AND a~auart IN ('Z001', 'Z002')
        AND ( a~equnr <> space OR a~tplnr <> space )
        AND a~werks IN lr_werks
        AND b~pernr = lv_req_mekanik.
  ENDIF.

  SORT lt_base_wo BY aufnr ASCENDING.
  DELETE ADJACENT DUPLICATES FROM lt_base_wo COMPARING aufnr.

  " GEDUNG: terapkan filter jenis objek
  IF lv_req_objek = 'MESIN'.
    DELETE lt_base_wo WHERE equnr IS INITIAL.
  ELSEIF lv_req_objek = 'GEDUNG'.
    DELETE lt_base_wo WHERE equnr IS NOT INITIAL.
  ENDIF.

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
    TYPES: BEGIN OF ty_part_flag,
             aufnr         TYPE aufnr,
             has_part      TYPE char1,
             is_purchasing TYPE char1,
           END OF ty_part_flag.
    DATA: lt_part_flag TYPE SORTED TABLE OF ty_part_flag WITH UNIQUE KEY aufnr.

    TYPES: BEGIN OF ty_afko_min,
             aufnr TYPE afko-aufnr,
             rsnum TYPE afko-rsnum,
           END OF ty_afko_min.
    DATA: lt_afko_min TYPE TABLE OF ty_afko_min.

    TYPES: BEGIN OF ty_resb_item,
             rsnum TYPE resb-rsnum,
             postp TYPE resb-postp,
             banfn TYPE resb-banfn,
           END OF ty_resb_item.
    DATA: lt_resb_items TYPE SORTED TABLE OF ty_resb_item WITH NON-UNIQUE KEY rsnum.

    SELECT aufnr, rsnum FROM afko INTO TABLE @lt_afko_min
      FOR ALL ENTRIES IN @lt_base_wo WHERE aufnr = @lt_base_wo-aufnr AND rsnum <> '0000000000'.

    IF lt_afko_min IS NOT INITIAL.
      SORT lt_afko_min BY aufnr.
      DELETE ADJACENT DUPLICATES FROM lt_afko_min COMPARING aufnr.

      SELECT rsnum, postp, banfn FROM resb INTO TABLE @lt_resb_items
        FOR ALL ENTRIES IN @lt_afko_min
        WHERE rsnum = @lt_afko_min-rsnum AND xloek = @space.

      DATA: lv_hp  TYPE char1,
            lv_pur TYPE char1.

      LOOP AT lt_afko_min INTO DATA(ls_amin).
        CLEAR: lv_hp, lv_pur.

        LOOP AT lt_resb_items INTO DATA(ls_ri) WHERE rsnum = ls_amin-rsnum.
          lv_hp = 'X'.
          IF ls_ri-postp = 'N' OR ls_ri-banfn IS NOT INITIAL.
            lv_pur = 'X'.
          ENDIF.
        ENDLOOP.

        INSERT VALUE #( aufnr = ls_amin-aufnr has_part = lv_hp is_purchasing = lv_pur )
          INTO TABLE lt_part_flag.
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

      READ TABLE lt_part_flag INTO DATA(ls_pflag) WITH KEY aufnr = <fs_base>-aufnr.
      IF sy-subrc = 0 AND ls_pflag-has_part = 'X'.
        <fs_base>-has_part = 'X'.
      ENDIF.

      DATA(lv_rep_sys_pad) = | { lv_sys_status } |.
      IF <fs_base>-idat2 IS NOT INITIAL AND <fs_base>-idat2 <> '00000000'.
        <fs_base>-status_code = 'COMPLETED'.
      ELSEIF lv_rep_sys_pad CS ' TECO '.
        <fs_base>-status_code = 'COMPLETED'.
      ELSEIF lv_rep_sys_pad CS ' CNF '.
        <fs_base>-status_code = 'WAIT_TECO'.
      ELSEIF lv_rep_sys_pad CS ' PCNF '.
        IF lv_last_conf_text = 'STARTED' OR lv_last_conf_text = 'RESUMED'.
          <fs_base>-status_code = 'PROGRESS'.
        ELSE.
          <fs_base>-status_code = 'HOLD'.
        ENDIF.
      ELSE.
        IF lv_user_status CS 'HOLD' OR lv_sys_status CS 'MSPT'.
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

    " PENGAMAN: jika data kosong setelah filter, lewati SELECT FOR ALL ENTRIES
    " (FOR ALL ENTRIES dengan tabel kosong akan membaca seluruh isi tabel dan membuat halaman hang)
    IF lt_base_wo IS NOT INITIAL.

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
    DATA: lt_po_data   TYPE TABLE OF ty_po_data,
          lt_po_sorted TYPE SORTED TABLE OF ty_po_data WITH NON-UNIQUE KEY aufnr aedat.

    SELECT k~aufnr a~ebeln b~aedat INTO TABLE lt_po_data
      FROM ebkn AS k
      INNER JOIN eban AS a ON a~banfn = k~banfn AND a~bnfpo = k~bnfpo
      INNER JOIN ekko AS b ON a~ebeln = b~ebeln
      FOR ALL ENTRIES IN lt_base_wo
      WHERE k~aufnr = lt_base_wo-aufnr AND a~ebeln <> space.

    lt_po_sorted = lt_po_data.

    TYPES: BEGIN OF ty_ebkn_pr, aufnr TYPE aufnr, banfn TYPE banfn, END OF ty_ebkn_pr.
    DATA: lt_ebkn_pr TYPE SORTED TABLE OF ty_ebkn_pr WITH NON-UNIQUE KEY aufnr.

    SELECT aufnr, banfn FROM ebkn INTO TABLE @lt_ebkn_pr
      FOR ALL ENTRIES IN @lt_base_wo
      WHERE aufnr = @lt_base_wo-aufnr AND loekz = @space AND banfn <> @space.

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
      IF <fs_base>-equnr IS INITIAL AND <fs_base>-tplnr IS NOT INITIAL.
        gs_report-objek = 'GEDUNG'.
      ELSE.
        gs_report-objek = 'MESIN'.
      ENDIF.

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
      IF lv_jam_wo_int > 0 AND lv_mnt_wo_sisa > 0.
        gs_report-durasi_wo_teks = |{ lv_jam_wo_int } Jam { lv_mnt_wo_sisa } Mnt|.
      ELSEIF lv_jam_wo_int > 0. gs_report-durasi_wo_teks = |{ lv_jam_wo_int } Jam|.
      ELSEIF lv_mnt_wo_sisa > 0. gs_report-durasi_wo_teks = |{ lv_mnt_wo_sisa } Mnt|.
      ELSE. gs_report-durasi_wo_teks = '0 Mnt'. ENDIF.

      " KALKULASI DURASI PURCHASING IN-MEMORY
      DATA: lv_is_pr_order TYPE abap_bool VALUE abap_false.

      READ TABLE lt_po_sorted TRANSPORTING NO FIELDS WITH KEY aufnr = <fs_base>-aufnr.
      IF sy-subrc = 0.
        lv_is_pr_order = abap_true.
      ELSE.
        READ TABLE lt_ebkn_pr TRANSPORTING NO FIELDS WITH KEY aufnr = <fs_base>-aufnr.
        IF sy-subrc = 0.
          lv_is_pr_order = abap_true.
        ELSE.
          READ TABLE lt_part_flag INTO ls_pflag WITH KEY aufnr = <fs_base>-aufnr.
          IF sy-subrc = 0 AND ls_pflag-is_purchasing = 'X'.
            lv_is_pr_order = abap_true.
          ENDIF.
        ENDIF.
      ENDIF.

      IF lv_is_pr_order = abap_true.
        DATA: lv_hold_date TYPE datum, lv_hold_time TYPE uzeit,
              lv_cut_date  TYPE datum, lv_cut_time  TYPE uzeit,
              lv_purch_mnt TYPE i.

        CLEAR: lv_hold_date, lv_hold_time, lv_cut_date, lv_cut_time, lv_purch_mnt.

        " Mulai tunggu part dihitung dari waktu mulai pengerjaan / WO dibuat
        READ TABLE lt_afru INTO ls_afru WITH KEY aufnr = <fs_base>-aufnr.
        IF sy-subrc = 0 AND ls_afru-isdd IS NOT INITIAL AND ls_afru-isdd <> '00000000'.
          lv_hold_date = ls_afru-isdd. lv_hold_time = ls_afru-isdz.
        ELSE.
          lv_hold_date = <fs_base>-erdat. lv_hold_time = '080000'.
        ENDIF.

        DATA: lt_single_po TYPE TABLE OF ty_po_data.
        CLEAR lt_single_po.
        LOOP AT lt_po_sorted INTO DATA(ls_ps) WHERE aufnr = <fs_base>-aufnr.
          APPEND ls_ps TO lt_single_po.
        ENDLOOP.

        IF lt_single_po IS NOT INITIAL.
          " Jika ada PO terbit, cut off adalah tanggal PO dibuat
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

        ELSEIF <fs_base>-status_code = 'HOLD'.
          " Jika ada PR tapi belum ada PO dan saat ini MASIH ON HOLD: sedang menunggu PR/PO
          READ TABLE lt_afru INTO ls_afru WITH KEY aufnr = <fs_base>-aufnr.
          IF sy-subrc = 0 AND ls_afru-iedd IS NOT INITIAL AND ls_afru-iedd <> '00000000'.
            lv_hold_date = ls_afru-iedd. lv_hold_time = ls_afru-iedz.
          ELSE.
            lv_hold_date = <fs_base>-erdat. lv_hold_time = '080000'.
          ENDIF.
          lv_cut_date = sy-datum. lv_cut_time = sy-uzeit.
          IF lv_hold_date IS NOT INITIAL AND lv_hold_date <> '00000000'.
            IF lv_cut_date >= lv_hold_date.
               DATA: lv_pdays_hold TYPE i, lv_psecs_hold TYPE i.
               lv_pdays_hold = lv_cut_date - lv_hold_date.
               lv_psecs_hold = ( lv_pdays_hold * 86400 ) + lv_cut_time - lv_hold_time.
               IF lv_psecs_hold > 0. lv_purch_mnt = lv_psecs_hold / 60. ENDIF.
            ENDIF.
          ENDIF.

          DATA: lv_j_ph TYPE i, lv_m_ph TYPE i.
          gs_report-durasi_purch_jam = lv_purch_mnt / 60.
          lv_j_ph = lv_purch_mnt DIV 60.
          lv_m_ph = lv_purch_mnt MOD 60.

          IF lv_j_ph > 0 AND lv_m_ph > 0.
            gs_report-durasi_purch_teks = |{ lv_j_ph } Jam { lv_m_ph } Mnt|.
          ELSEIF lv_j_ph > 0.
            gs_report-durasi_purch_teks = |{ lv_j_ph } Jam|.
          ELSEIF lv_m_ph > 0.
            gs_report-durasi_purch_teks = |{ lv_m_ph } Mnt|.
          ELSE.
            gs_report-durasi_purch_teks = '0 Mnt'.
          ENDIF.

          gv_total_purch_jam = gv_total_purch_jam + gs_report-durasi_purch_jam.
          gv_total_wo_purch = gv_total_wo_purch + 1.

        ELSE.
          " Ada PR tapi tidak terbit PO hingga WO selesai
          gs_report-durasi_purch_teks = 'NO_PR'.
          gs_report-durasi_purch_jam = 0.
        ENDIF.
      ELSE.
        " Tidak ada permintaan PR untuk WO ini
        gs_report-durasi_purch_teks = 'NO_PR'.
        gs_report-durasi_purch_jam = 0.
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

  CLEAR: gv_total_cost, gv_total_mat, gv_total_jasa,
         gv_chart_mat, gv_chart_jasa, gv_cost_table_html.

  TYPES: BEGIN OF ty_base_wo_fin,
           aufnr TYPE viaufks-aufnr,
           objnr TYPE viaufks-objnr,
           ktext TYPE viaufks-ktext,
           pernr TYPE zuser_maint-nik,
           erdat TYPE viaufks-erdat,
           equnr TYPE viaufks-equnr,
         END OF ty_base_wo_fin.
  DATA: lt_base_wo_fin TYPE TABLE OF ty_base_wo_fin.

  IF lv_req_mekanik = 'ALL'.
    SELECT a~aufnr, a~objnr, a~ktext,
           CASE WHEN b~pernr IS NOT NULL
                    AND b~pernr <> '00000000' AND b~pernr <> ' '
                THEN b~pernr ELSE a~ernam END AS pernr,
           a~erdat, a~equnr INTO TABLE @lt_base_wo_fin
      FROM viaufks AS a
      LEFT OUTER JOIN afvc AS b ON a~aufpl = b~aufpl
      WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
        AND a~auart IN ('Z001', 'Z002')
        AND ( a~equnr <> ' ' OR a~tplnr <> ' ' )
        AND a~werks IN @lr_werks.
  ELSE.
    SELECT a~aufnr, a~objnr, a~ktext,
           CASE WHEN b~pernr IS NOT NULL
                    AND b~pernr <> '00000000' AND b~pernr <> ' '
                THEN b~pernr ELSE a~ernam END AS pernr,
           a~erdat, a~equnr INTO TABLE @lt_base_wo_fin
      FROM viaufks AS a
      LEFT OUTER JOIN afvc AS b ON a~aufpl = b~aufpl
      WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
        AND a~auart IN ('Z001', 'Z002')
        AND ( a~equnr <> ' ' OR a~tplnr <> ' ' )
        AND a~werks IN @lr_werks
        AND ( ( b~pernr IS NOT NULL AND b~pernr = @lv_req_mekanik )
             OR a~ernam = @lv_req_mekanik ).
  ENDIF.

  SORT lt_base_wo_fin BY aufnr ASCENDING.
  DELETE ADJACENT DUPLICATES FROM lt_base_wo_fin COMPARING aufnr.
  DELETE lt_base_wo_fin WHERE pernr = 'KMI-U146' OR pernr = 'KMI-U147'.

  " GEDUNG: terapkan filter jenis objek
  IF lv_req_objek = 'MESIN'.
    DELETE lt_base_wo_fin WHERE equnr IS INITIAL.
  ELSEIF lv_req_objek = 'GEDUNG'.
    DELETE lt_base_wo_fin WHERE equnr IS NOT INITIAL.
  ENDIF.

  IF lt_base_wo_fin[] IS NOT INITIAL.

    DATA: lt_fin_objnr TYPE TABLE OF ty_objnr,
          lt_fin_sys_txt TYPE TABLE OF ty_stat_txt,
          lt_fin_smap TYPE SORTED TABLE OF ty_status_map
            WITH NON-UNIQUE KEY objnr.

    LOOP AT lt_base_wo_fin ASSIGNING FIELD-SYMBOL(<fs_fobj>).
      APPEND VALUE #( objnr = <fs_fobj>-objnr ) TO lt_fin_objnr.
    ENDLOOP.
    SORT lt_fin_objnr BY objnr.
    DELETE ADJACENT DUPLICATES FROM lt_fin_objnr.

    SELECT j~objnr, t~txt04 FROM jest AS j
      INNER JOIN tj02t AS t ON t~istat = j~stat AND t~spras = @sy-langu
      INTO TABLE @lt_fin_sys_txt
      FOR ALL ENTRIES IN @lt_fin_objnr
      WHERE j~objnr = @lt_fin_objnr-objnr
        AND j~inact = @space AND j~stat LIKE 'I%'.

    LOOP AT lt_fin_sys_txt INTO DATA(ls_fst).
      READ TABLE lt_fin_smap ASSIGNING <fs_smap>
        WITH KEY objnr = ls_fst-objnr BINARY SEARCH.
      IF sy-subrc = 0.
        <fs_smap>-sys_text = <fs_smap>-sys_text && ' ' && ls_fst-txt04.
      ELSE.
        CLEAR ls_map_row.
        ls_map_row-objnr = ls_fst-objnr.
        ls_map_row-sys_text = ls_fst-txt04.
        INSERT ls_map_row INTO TABLE lt_fin_smap.
      ENDIF.
    ENDLOOP.

    TYPES: BEGIN OF ty_coep,
             objnr  TYPE coep-objnr,
             vrgng  TYPE coep-vrgng,
             twaer  TYPE coep-twaer,
             wtgbtr TYPE coep-wtgbtr,
             wkgbtr TYPE coep-wkgbtr,
           END OF ty_coep.
    DATA: lt_coep TYPE TABLE OF ty_coep,
          ls_coep TYPE ty_coep.

    SELECT objnr, vrgng, twaer, wtgbtr, wkgbtr
      FROM coep
      FOR ALL ENTRIES IN @lt_base_wo_fin
      WHERE objnr = @lt_base_wo_fin-objnr
        AND wrttp = '04'
      INTO TABLE @lt_coep.
    SORT lt_coep BY objnr.

    TYPES: BEGIN OF ty_zuser_fin,
             nik TYPE zuser_maint-nik,
             nama_karyawan TYPE zuser_maint-nama_karyawan,
           END OF ty_zuser_fin.
    DATA: lt_zuser_fin TYPE TABLE OF ty_zuser_fin,
          ls_zuser_fin TYPE ty_zuser_fin.
    SELECT nik, nama_karyawan FROM zuser_maint
      FOR ALL ENTRIES IN @lt_base_wo_fin
      WHERE nik = @lt_base_wo_fin-pernr
      INTO TABLE @lt_zuser_fin.
    SORT lt_zuser_fin BY nik.

    DATA: lv_tot_all TYPE f, lv_tot_mat TYPE f, lv_tot_jasa TYPE f,
          lv_wo_tot TYPE f, lv_wo_mat TYPE f, lv_wo_jasa TYPE f,
          lv_val_idr TYPE f.

    DATA: lv_str_wo_tot TYPE string, lv_str_wo_mat TYPE string,
          lv_str_wo_jasa TYPE string.
    DATA: lv_nama_tek TYPE string, lv_aufnr_clean TYPE string.

    DATA: lv_1_usd    TYPE f VALUE 1,
          lv_kurs_idr TYPE f.

    DATA: lv_final_mat  TYPE p DECIMALS 0,
          lv_final_jasa TYPE p DECIMALS 0,
          lv_final_tot  TYPE p DECIMALS 0,
          lv_final_kurs TYPE p DECIMALS 0,
          lv_str_kurs   TYPE string.

    DATA: lv_ktext_fin TYPE string, lv_sys_status_fin TYPE string.

    LOOP AT lt_base_wo_fin ASSIGNING FIELD-SYMBOL(<fs_wo_fin>).
      CLEAR: lv_wo_tot, lv_wo_mat, lv_wo_jasa,
             lv_kurs_idr, lv_ktext_fin, lv_sys_status_fin.

      READ TABLE lt_fin_smap INTO DATA(ls_fmap)
        WITH KEY objnr = <fs_wo_fin>-objnr BINARY SEARCH.
      IF sy-subrc = 0. lv_sys_status_fin = ls_fmap-sys_text. ENDIF.

      lv_ktext_fin = <fs_wo_fin>-ktext.
      TRANSLATE lv_ktext_fin TO UPPER CASE.

      IF lv_ktext_fin CS 'TEST' OR lv_ktext_fin CS 'COBA'
         OR lv_sys_status_fin CS 'DLFL'.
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

      IF sy-subrc = 0 AND lv_kurs_idr > 0.
        lv_kurs_idr = lv_kurs_idr * 100.
      ELSE.
        lv_kurs_idr = 16200.
      ENDIF.

      DATA: lv_coep_mat  TYPE f,
            lv_coep_jasa TYPE f.
      CLEAR: lv_coep_mat, lv_coep_jasa.

      " Ambil Biaya Aktual Riil dari SAP COEP
      LOOP AT lt_coep INTO ls_coep WHERE objnr = <fs_wo_fin>-objnr.
        CLEAR lv_val_idr.

        IF ls_coep-twaer CS 'ID'.
          IF ls_coep-wtgbtr <> 0.
            lv_val_idr = ls_coep-wtgbtr * 100.
          ELSE.
            lv_val_idr = ls_coep-wkgbtr * 100.
          ENDIF.
        ELSE.
          IF ls_coep-wtgbtr <> 0.
            lv_val_idr = ls_coep-wtgbtr * lv_kurs_idr.
          ELSE.
            lv_val_idr = ls_coep-wkgbtr * lv_kurs_idr.
          ENDIF.
        ENDIF.

        " Di SAP Controlling:
        " RKL = Internal Labor Allocation (Jasa)
        " KAMV = Overhead Jasa
        " COIN = Material Issue (MIGO 261 / Sparepart)
        IF ls_coep-vrgng = 'RKL' OR ls_coep-vrgng = 'KAMV'.
          lv_coep_jasa = lv_coep_jasa + lv_val_idr.
        ELSE.
          lv_coep_mat = lv_coep_mat + lv_val_idr.
        ENDIF.
      ENDLOOP.

      lv_wo_mat  = lv_coep_mat.
      lv_wo_jasa = lv_coep_jasa.
      lv_wo_tot  = lv_wo_mat + lv_wo_jasa.

      lv_tot_mat  = lv_tot_mat + lv_wo_mat.
      lv_tot_jasa = lv_tot_jasa + lv_wo_jasa.
      lv_tot_all  = lv_tot_all + lv_wo_tot.

      lv_aufnr_clean = <fs_wo_fin>-aufnr.
      SHIFT lv_aufnr_clean LEFT DELETING LEADING '0'.
      READ TABLE lt_zuser_fin INTO ls_zuser_fin
        WITH KEY nik = <fs_wo_fin>-pernr BINARY SEARCH.
      IF sy-subrc = 0.
        lv_nama_tek = ls_zuser_fin-nama_karyawan.
      ELSE.
        lv_nama_tek = <fs_wo_fin>-pernr.
      ENDIF.

      lv_final_mat  = lv_wo_mat.
      lv_final_jasa = lv_wo_jasa.
      lv_final_tot  = lv_wo_tot.
      lv_final_kurs = lv_kurs_idr.

      lv_str_wo_mat  = |{ lv_final_mat }|.
      lv_str_wo_jasa = |{ lv_final_jasa }|.
      lv_str_wo_tot  = |{ lv_final_tot }|.
      lv_str_kurs    = |{ lv_final_kurs }|.

      gv_cost_table_html = gv_cost_table_html &&
        |<tr class="hover:bg-blue-50/30 transition-colors">| &&
        |<td class="py-2.5 px-3.5 font-bold text-slate-800 | &&
        |whitespace-nowrap">#{ lv_aufnr_clean }| &&
        COND string( WHEN <fs_wo_fin>-equnr IS INITIAL
                     THEN |<span class="ml-1.5 px-1.5 py-0.5 rounded text-[10px] font-extrabold | &&
                          |bg-teal-50 text-teal-700 border border-teal-200">GEDUNG</span>|
                     ELSE |<span class="ml-1.5 px-1.5 py-0.5 rounded text-[10px] font-extrabold | &&
                          |bg-blue-50 text-blue-700 border border-blue-200">MESIN</span>| ) &&
        |</td>| &&
        |<td class="py-2.5 px-3.5 text-slate-700 font-medium | &&
        |max-w-[200px] truncate" title="{ <fs_wo_fin>-ktext }">| &&
        |{ <fs_wo_fin>-ktext }</td>| &&
        |<td class="py-2.5 px-3.5 text-slate-600 font-semibold | &&
        |max-w-[130px] truncate whitespace-nowrap" | &&
        |title="{ lv_nama_tek }">{ lv_nama_tek }</td>| &&
        |<td class="py-2.5 px-3.5 text-right text-slate-500 | &&
        |font-semibold whitespace-nowrap format-rupiah">| &&
        |{ lv_str_kurs }</td>| &&
        |<td class="py-2.5 px-3.5 text-right text-orange-600 | &&
        |font-bold whitespace-nowrap format-rupiah">| &&
        |{ lv_str_wo_mat }</td>| &&
        |<td class="py-2.5 px-3.5 text-right text-purple-600 | &&
        |font-bold whitespace-nowrap format-rupiah">| &&
        |{ lv_str_wo_jasa }</td>| &&
        |<td class="py-2.5 px-3.5 text-right text-blue-900 | &&
        |font-black whitespace-nowrap bg-blue-50/40 format-rupiah">| &&
        |{ lv_str_wo_tot }</td>| &&
        |</tr>|.
    ENDLOOP.

    DELETE lt_base_wo_fin WHERE aufnr IS INITIAL.

    DATA: lv_final_all_mat  TYPE p DECIMALS 0,
          lv_final_all_jasa TYPE p DECIMALS 0,
          lv_final_all_tot  TYPE p DECIMALS 0.
    lv_final_all_mat  = lv_tot_mat.
    lv_final_all_jasa = lv_tot_jasa.
    lv_final_all_tot  = lv_tot_all.

    gv_chart_mat  = |{ lv_final_all_mat }|.
    gv_chart_jasa = |{ lv_final_all_jasa }|.
    gv_total_mat  = |{ lv_final_all_mat }|.
    gv_total_jasa = |{ lv_final_all_jasa }|.
    gv_total_cost = |{ lv_final_all_tot }|.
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
        WHEN '11' OR '21' OR '31'.
          ls_kat_agg-kategori = 'Airmatic Breakdown'.
        WHEN '12' OR '22' OR '32'.
          ls_kat_agg-kategori = 'Electrical Breakdown'.
        WHEN '13' OR '23' OR '33'.
          ls_kat_agg-kategori = 'Mechanic Breakdown'.
        WHEN '14' OR '24' OR '34'.
          ls_kat_agg-kategori = 'Electronic Breakdown'.
        WHEN '15' OR '25' OR '35'.
          ls_kat_agg-kategori = 'Electrometer Breakdown'.
        WHEN '16' OR '26' OR '36'.
          ls_kat_agg-kategori = 'Pneumatic Breakdown'.
        WHEN '17' OR '27' OR '37'.
          ls_kat_agg-kategori = 'Tool Damage Breakdown'.
        WHEN '18' OR '28' OR '38'.
          ls_kat_agg-kategori = 'Sensor Breakdown'.
        WHEN '19' OR '29' OR '39'.
          ls_kat_agg-kategori = 'Power Interruption'.
        WHEN '1A' OR '2A' OR '3A'.
          ls_kat_agg-kategori = 'CNC Error'.
        WHEN '1B' OR '2B' OR '3B'.
          ls_kat_agg-kategori = 'Human Error'.
        WHEN OTHERS.
          ls_kat_agg-kategori = 'Lainnya'.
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

ELSEIF gv_tab = 'WC_PERFORMANCE'.

  CLEAR: gv_wc_tot_wc, gv_wc_avg_avail, gv_wc_crit_count, gv_wc_tot_bd,
         gv_wc_risk_crit, gv_wc_risk_warn, gv_wc_risk_norm, gv_wc_risk_good,
         gv_wc_top5_html, gv_wc_worst5_html, gv_wc_scatter_json, gv_wc_dist_html, gv_wc_table_html.

  DATA: lv_wc_diff_days TYPE i.
  lv_wc_diff_days = lv_sap_end - lv_sap_start + 1.
  IF lv_wc_diff_days <= 0. lv_wc_diff_days = 30. ENDIF.
  DATA: lv_wc_planned_hours TYPE f.
  lv_wc_planned_hours = lv_wc_diff_days * 24.

  " 1. Master Mesin Pabrik dari V_EQUI (Hanya Mesin Produksi)
  TYPES: BEGIN OF ty_wc_master,
           equnr TYPE equnr,
           arbpl TYPE string,
           ktext TYPE string,
           werks TYPE werks_d,
         END OF ty_wc_master.
  DATA: lt_wc_master TYPE TABLE OF ty_wc_master,
        ls_wc_master TYPE ty_wc_master.

  TYPES: BEGIN OF ty_equi_rec,
           equnr TYPE equnr,
           eqktx TYPE ktx01,
           ppsid TYPE crhd-objid,
           invnr TYPE equi-invnr,
           iwerk TYPE iwerk,
         END OF ty_equi_rec.
  DATA: lt_equi_raw TYPE TABLE OF ty_equi_rec.

  SELECT a~equnr, b~eqktx, a~ppsid, c~invnr, a~iwerk
    FROM v_equi AS a
    LEFT OUTER JOIN eqkt AS b ON a~equnr = b~equnr AND b~spras = @sy-langu
    LEFT OUTER JOIN equi AS c ON a~equnr = c~equnr
    WHERE a~datbi = '99991231'
      AND a~iwerk IN @lr_werks
    INTO TABLE @lt_equi_raw.

  LOOP AT lt_equi_raw INTO DATA(ls_eq_item).
    DATA: lv_chk_txt TYPE string, lv_chk_code TYPE string, lv_eq_clean TYPE string.
    lv_chk_txt = ls_eq_item-eqktx. TRANSLATE lv_chk_txt TO UPPER CASE.
    lv_chk_code = ls_eq_item-invnr. TRANSLATE lv_chk_code TO UPPER CASE.
    lv_eq_clean = ls_eq_item-equnr. SHIFT lv_eq_clean LEFT DELETING LEADING '0'.

    " 1. Filter Kode Perkakas Kecil, Spraygun, Gudang, & Tim Teknisi
    IF lv_chk_code CP 'TPM*' OR lv_chk_code CP 'TK*' OR lv_chk_code CP '3GT*'
       OR lv_chk_code CP '3ST*' OR lv_chk_code CP 'SG*' OR lv_chk_code CP '3MF*'
       OR lv_chk_code CP 'MF*' OR lv_chk_code CP 'GD*' OR lv_chk_code CP 'PM*'
       OR lv_chk_code CP '100017*' OR lv_eq_clean CP '100017*'.
      CONTINUE.
    ENDIF.

    " 2. Filter Aset Non-Aktif / Not Use / Scrap & Aset Tanpa Nama (Hanya Angka)
    IF ls_eq_item-eqktx IS INITIAL OR ls_eq_item-eqktx CO '0123456789 '
       OR ls_eq_item-eqktx = ls_eq_item-equnr OR ls_eq_item-eqktx = lv_eq_clean.
      CONTINUE.
    ENDIF.

    IF lv_chk_txt CS 'NOT USE' OR lv_chk_txt CS 'NOT IN USE' OR lv_chk_txt CS 'NOTUSED'
       OR lv_chk_txt CS 'SCRAP' OR lv_chk_txt CS 'RUSAK' OR lv_chk_txt CS 'TIDAK DIPAKAI'
       OR lv_chk_txt CS 'AFKIR' OR lv_chk_txt CS 'BEKAS' OR lv_chk_txt CS 'DISMANTLE'.
      CONTINUE.
    ENDIF.

    " 3. Filter Perkakas Kecil (Air Duster, Sketmat, Spray Gun, Tembak Paku) & Akun Departemen
    IF lv_chk_txt CS 'AIR DUSTER' OR lv_chk_txt CS 'DUSTER' OR lv_chk_txt CS 'SKETMAT'
       OR lv_chk_txt CS 'SIGMAT' OR lv_chk_txt CS 'CALIPER' OR lv_chk_txt CS 'SPRAY GUN'
       OR lv_chk_txt CS 'SPRAYGUN' OR lv_chk_txt CS 'TEMBAK PAKU' OR lv_chk_txt CS 'STAPLER'
       OR lv_chk_txt CS 'PLANING KMI' OR lv_chk_txt CS 'ROUTER KMI' OR lv_chk_txt CS 'SAWING KMI'.
      CONTINUE.
    ENDIF.

    DATA: lv_disp_code TYPE string.
    IF ls_eq_item-invnr IS NOT INITIAL.
      lv_disp_code = ls_eq_item-invnr.
    ELSE.
      lv_disp_code = lv_eq_clean.
    ENDIF.

    CLEAR ls_wc_master.
    ls_wc_master-equnr = ls_eq_item-equnr.
    ls_wc_master-arbpl = lv_disp_code.
    ls_wc_master-ktext = ls_eq_item-eqktx.
    ls_wc_master-werks = ls_eq_item-iwerk.
    APPEND ls_wc_master TO lt_wc_master.
  ENDLOOP.

  SORT lt_wc_master BY equnr ASCENDING.
  DELETE ADJACENT DUPLICATES FROM lt_wc_master COMPARING equnr.

  " 2. Tarik Data Breakdown per Equipment dari VIQMEL & AFRU (Work Order Actual Confirmation Time)
  TYPES: BEGIN OF ty_wc_eq_afru_r,
           equnr     TYPE viaufks-equnr,
           total_jam TYPE f,
         END OF ty_wc_eq_afru_r.
  DATA: lt_wc_eq_afru_r TYPE HASHED TABLE OF ty_wc_eq_afru_r WITH UNIQUE KEY equnr,
        ls_wc_eq_afru_r TYPE ty_wc_eq_afru_r.

  TYPES: BEGIN OF ty_wc_raw_wo_r,
           aufnr TYPE viaufks-aufnr,
           equnr TYPE viaufks-equnr,
           qmnum TYPE viaufks-qmnum,
         END OF ty_wc_raw_wo_r.
  DATA: lt_wc_raw_wo_r TYPE TABLE OF ty_wc_raw_wo_r.

  SELECT aufnr, equnr, qmnum
    FROM viaufks
    WHERE werks IN @lr_werks
      AND erdat BETWEEN @lv_sap_start AND @lv_sap_end
      AND equnr <> @space
    INTO TABLE @lt_wc_raw_wo_r.

  IF lt_wc_raw_wo_r[] IS NOT INITIAL.
    TYPES: BEGIN OF ty_wc_raw_afru_r,
             aufnr TYPE afru-aufnr,
             ismnw TYPE afru-ismnw,
             ismnu TYPE afru-ismnu,
           END OF ty_wc_raw_afru_r.
    DATA: lt_wc_raw_afru_r TYPE TABLE OF ty_wc_raw_afru_r.

    SELECT aufnr, ismnw, ismnu
      FROM afru
      FOR ALL ENTRIES IN @lt_wc_raw_wo_r
      WHERE aufnr = @lt_wc_raw_wo_r-aufnr
        AND stokz = @space
      INTO TABLE @lt_wc_raw_afru_r.

    TYPES: BEGIN OF ty_wo_jam_map,
             aufnr TYPE aufnr,
             hours TYPE f,
           END OF ty_wo_jam_map.
    DATA: lt_wo_jam_map TYPE HASHED TABLE OF ty_wo_jam_map WITH UNIQUE KEY aufnr,
          ls_wo_jam_map TYPE ty_wo_jam_map.

    " 2a. Pre-aggregate hours from lt_wc_raw_afru_r in single pass O(M)
    LOOP AT lt_wc_raw_afru_r INTO DATA(ls_rafru_r).
      DATA: lv_jsingle_r TYPE f.
      IF ls_rafru_r-ismnu = 'MIN'.
        lv_jsingle_r = ls_rafru_r-ismnw / 60.
      ELSEIF ls_rafru_r-ismnu = 'HR' OR ls_rafru_r-ismnu = 'H'.
        lv_jsingle_r = ls_rafru_r-ismnw.
      ELSE.
        lv_jsingle_r = ls_rafru_r-ismnw / 60.
      ENDIF.

      READ TABLE lt_wo_jam_map ASSIGNING FIELD-SYMBOL(<fs_wjm>)
        WITH TABLE KEY aufnr = ls_rafru_r-aufnr.
      IF sy-subrc = 0.
        <fs_wjm>-hours = <fs_wjm>-hours + lv_jsingle_r.
      ELSE.
        CLEAR ls_wo_jam_map.
        ls_wo_jam_map-aufnr = ls_rafru_r-aufnr.
        ls_wo_jam_map-hours = lv_jsingle_r.
        INSERT ls_wo_jam_map INTO TABLE lt_wo_jam_map.
      ENDIF.
    ENDLOOP.

    " 2b. Map hours to equipment lt_wc_eq_afru_r in single pass O(N)
    LOOP AT lt_wc_raw_wo_r INTO DATA(ls_rwo_r).
      READ TABLE lt_wo_jam_map INTO ls_wo_jam_map
        WITH TABLE KEY aufnr = ls_rwo_r-aufnr.
      IF sy-subrc = 0 AND ls_wo_jam_map-hours > 0.
        READ TABLE lt_wc_eq_afru_r ASSIGNING FIELD-SYMBOL(<fs_wea_r>)
          WITH TABLE KEY equnr = ls_rwo_r-equnr.
        IF sy-subrc = 0.
          <fs_wea_r>-total_jam = <fs_wea_r>-total_jam + ls_wo_jam_map-hours.
        ELSE.
          CLEAR ls_wc_eq_afru_r.
          ls_wc_eq_afru_r-equnr = ls_rwo_r-equnr.
          ls_wc_eq_afru_r-total_jam = ls_wo_jam_map-hours.
          INSERT ls_wc_eq_afru_r INTO TABLE lt_wc_eq_afru_r.
        ENDIF.
      ENDIF.
    ENDLOOP.
  ENDIF.

  TYPES: BEGIN OF ty_qmel_down_wc,
           qmnum TYPE viqmel-qmnum,
           aufnr TYPE viqmel-aufnr,
           equnr TYPE viqmel-equnr,
           qmtxt TYPE viqmel-qmtxt,
           ingrp TYPE viqmel-ingrp,
           ausvn TYPE viqmel-ausvn,
           auztv TYPE viqmel-auztv,
           ausbs TYPE viqmel-ausbs,
           auztb TYPE viqmel-auztb,
           qmdat TYPE viqmel-qmdat,
         END OF ty_qmel_down_wc.
  DATA: lt_qmel_wc TYPE TABLE OF ty_qmel_down_wc, ls_qmel_wc TYPE ty_qmel_down_wc.

  SELECT qmnum, aufnr, equnr, qmtxt, ingrp, ausvn, auztv, ausbs, auztb, qmdat
    FROM viqmel
    WHERE qmdat BETWEEN @lv_sap_start AND @lv_sap_end
      AND equnr <> @space
      AND iwerk IN @lr_werks
    INTO TABLE @lt_qmel_wc.

  TYPES: BEGIN OF ty_bd_agg_wc,
           equnr    TYPE equnr,
           freq     TYPE i,
           downtime TYPE f,
           ingrp    TYPE ingrp,
           ktext    TYPE string,
         END OF ty_bd_agg_wc.
  DATA: lt_bd_agg_wc TYPE SORTED TABLE OF ty_bd_agg_wc WITH UNIQUE KEY equnr,
        ls_bd_agg_wc TYPE ty_bd_agg_wc.

  LOOP AT lt_qmel_wc INTO ls_qmel_wc.
    READ TABLE lt_wc_master TRANSPORTING NO FIELDS WITH KEY equnr = ls_qmel_wc-equnr BINARY SEARCH.
    IF sy-subrc <> 0.
      CONTINUE.
    ENDIF.

    DATA: lv_notif_dur_jam_r TYPE f VALUE 0.
    IF ls_qmel_wc-ausbs IS NOT INITIAL AND ls_qmel_wc-ausbs <> '00000000'
       AND ls_qmel_wc-ausvn IS NOT INITIAL AND ls_qmel_wc-ausvn <> '00000000'.
      DATA: lv_s_diff_r TYPE i.
      lv_s_diff_r = ( ( ls_qmel_wc-ausbs - ls_qmel_wc-ausvn ) * 86400 ) + ls_qmel_wc-auztb - ls_qmel_wc-auztv.
      IF lv_s_diff_r > 0.
        lv_notif_dur_jam_r = lv_s_diff_r / 3600.
      ENDIF.
    ENDIF.

    READ TABLE lt_bd_agg_wc ASSIGNING FIELD-SYMBOL(<fs_wc_bd_agg>) WITH KEY equnr = ls_qmel_wc-equnr.
    IF sy-subrc <> 0.
      CLEAR ls_bd_agg_wc.
      ls_bd_agg_wc-equnr = ls_qmel_wc-equnr.
      ls_bd_agg_wc-freq = 1.
      ls_bd_agg_wc-downtime = lv_notif_dur_jam_r.
      ls_bd_agg_wc-ingrp = ls_qmel_wc-ingrp.
      ls_bd_agg_wc-ktext = ls_qmel_wc-qmtxt.
      INSERT ls_bd_agg_wc INTO TABLE lt_bd_agg_wc ASSIGNING <fs_wc_bd_agg>.
    ELSE.
      <fs_wc_bd_agg>-freq = <fs_wc_bd_agg>-freq + 1.
      <fs_wc_bd_agg>-downtime = <fs_wc_bd_agg>-downtime + lv_notif_dur_jam_r.
    ENDIF.
  ENDLOOP.

  " Sinkronisasi Downtime dengan Jam Kerja Nyata dari AFRU (IW43)
  LOOP AT lt_bd_agg_wc ASSIGNING <fs_wc_bd_agg>.
    READ TABLE lt_wc_eq_afru_r INTO ls_wc_eq_afru_r WITH TABLE KEY equnr = <fs_wc_bd_agg>-equnr.
    IF sy-subrc = 0 AND ls_wc_eq_afru_r-total_jam > 0.
      <fs_wc_bd_agg>-downtime = ls_wc_eq_afru_r-total_jam.
    ELSEIF <fs_wc_bd_agg>-downtime <= 0.
      <fs_wc_bd_agg>-downtime = <fs_wc_bd_agg>-freq * '1.0'.
    ENDIF.
    IF <fs_wc_bd_agg>-downtime > lv_wc_planned_hours.
      <fs_wc_bd_agg>-downtime = lv_wc_planned_hours.
    ENDIF.
  ENDLOOP.

  " 3. Hitung Agregasi Metrik Performa per Work Center / Mesin
  TYPES: BEGIN OF ty_wc_stat,
           equnr       TYPE equnr,
           arbpl       TYPE string,
           ktext       TYPE string,
           bd_count    TYPE i,
           downtime    TYPE f,
           avail_pct   TYPE f,
           mttr        TYPE f,
           mtbf        TYPE f,
           health      TYPE string,
           badge_class TYPE string,
         END OF ty_wc_stat.
  DATA: lt_wc_stat TYPE TABLE OF ty_wc_stat,
        ls_wc_stat TYPE ty_wc_stat.

  DATA: lv_sum_avail TYPE f VALUE 0,
        lv_total_wc_count TYPE i VALUE 0.

  gv_wc_tot_bd = 0.

  LOOP AT lt_wc_master INTO ls_wc_master.
    CLEAR ls_wc_stat.
    ls_wc_stat-equnr = ls_wc_master-equnr.
    ls_wc_stat-arbpl = ls_wc_master-arbpl.
    ls_wc_stat-ktext = ls_wc_master-ktext.

    READ TABLE lt_bd_agg_wc INTO ls_bd_agg_wc WITH KEY equnr = ls_wc_master-equnr.
    IF sy-subrc = 0.
      ls_wc_stat-bd_count = ls_bd_agg_wc-freq.
      ls_wc_stat-downtime = ls_bd_agg_wc-downtime.
      gv_wc_tot_bd = gv_wc_tot_bd + ls_bd_agg_wc-freq.
    ELSE.
      ls_wc_stat-bd_count = 0.
      ls_wc_stat-downtime = 0.
    ENDIF.

    IF ls_wc_stat-downtime > lv_wc_planned_hours. ls_wc_stat-downtime = lv_wc_planned_hours. ENDIF.

    ls_wc_stat-avail_pct = ( ( lv_wc_planned_hours - ls_wc_stat-downtime ) / lv_wc_planned_hours ) * 100.
    IF ls_wc_stat-avail_pct < 0. ls_wc_stat-avail_pct = 0. ENDIF.
    IF ls_wc_stat-avail_pct > 100. ls_wc_stat-avail_pct = 100. ENDIF.

    IF ls_wc_stat-bd_count > 0.
      ls_wc_stat-mttr = ls_wc_stat-downtime / ls_wc_stat-bd_count.
      ls_wc_stat-mtbf = ( lv_wc_planned_hours - ls_wc_stat-downtime ) / ls_wc_stat-bd_count.
    ELSE.
      ls_wc_stat-mttr = 0.
      ls_wc_stat-mtbf = lv_wc_planned_hours.
    ENDIF.

    IF ls_wc_stat-avail_pct < '95.0' OR ls_wc_stat-bd_count >= 4 OR ls_wc_stat-downtime >= 30.
      ls_wc_stat-health = 'Critical'.
      ls_wc_stat-badge_class = 'bg-rose-50 text-rose-700 border border-rose-200'.
      gv_wc_risk_crit = gv_wc_risk_crit + 1.
      gv_wc_crit_count = gv_wc_crit_count + 1.
    ELSEIF ls_wc_stat-avail_pct < '98.0' OR ls_wc_stat-bd_count >= 2 OR ls_wc_stat-downtime >= 10.
      ls_wc_stat-health = 'Warning'.
      ls_wc_stat-badge_class = 'bg-amber-50 text-amber-700 border border-amber-200'.
      gv_wc_risk_warn = gv_wc_risk_warn + 1.
    ELSEIF ls_wc_stat-bd_count = 1 OR ls_wc_stat-downtime > 0.
      ls_wc_stat-health = 'Normal'.
      ls_wc_stat-badge_class = 'bg-blue-50 text-blue-700 border border-blue-200'.
      gv_wc_risk_norm = gv_wc_risk_norm + 1.
    ELSE.
      ls_wc_stat-health = 'Good'.
      ls_wc_stat-badge_class = 'bg-emerald-50 text-emerald-700 border border-emerald-200'.
      gv_wc_risk_good = gv_wc_risk_good + 1.
    ENDIF.

    lv_sum_avail = lv_sum_avail + ls_wc_stat-avail_pct.
    lv_total_wc_count = lv_total_wc_count + 1.

    APPEND ls_wc_stat TO lt_wc_stat.
  ENDLOOP.

  gv_wc_tot_wc = lv_total_wc_count.

  IF lv_total_wc_count > 0.
    DATA: lv_overall_avail_p TYPE p DECIMALS 1.
    lv_overall_avail_p = lv_sum_avail / lv_total_wc_count.
    gv_wc_avg_avail = |{ lv_overall_avail_p }|.
  ELSE.
    gv_wc_avg_avail = '100.0'.
  ENDIF.

  " 4. Panel Top Performance (Highest Availability)
  DATA: lt_wc_top TYPE TABLE OF ty_wc_stat.
  lt_wc_top = lt_wc_stat.
  SORT lt_wc_top BY avail_pct DESCENDING bd_count ASCENDING ktext ASCENDING.
  gv_wc_top_count = lines( lt_wc_top ).

  CLEAR: gv_wc_top5_html, gv_wc_top_all_html.
  DATA: lv_rk_idx TYPE i VALUE 0.
  LOOP AT lt_wc_top INTO ls_wc_stat.
    lv_rk_idx = lv_rk_idx + 1.
    DATA: lv_av_str TYPE string, lv_p_av TYPE p DECIMALS 1.
    lv_p_av = ls_wc_stat-avail_pct. lv_av_str = |{ lv_p_av }%|.

    DATA: lv_top_item_html TYPE string.
    lv_top_item_html =
      |<div class="rank-modal-item flex items-center justify-between p-3 rounded-xl bg-emerald-50/40 | &&
      |border border-emerald-100 hover:border-emerald-300 hover:bg-emerald-50/80 transition-all" | &&
      |data-name="{ ls_wc_stat-ktext }" data-code="{ ls_wc_stat-arbpl }">| &&
      |  <div class="flex items-center gap-3 min-w-0">| &&
      |    <span class="w-7 h-7 rounded-full bg-emerald-600 text-white text-xs font-extrabold | &&
      |                 flex items-center justify-center shrink-0 shadow-sm">{ lv_rk_idx }</span>| &&
      |    <div class="min-w-0">| &&
      |      <p class="text-xs font-bold text-slate-800 truncate">{ ls_wc_stat-ktext }</p>| &&
      |      <p class="text-[11px] text-slate-500 font-mono">{ ls_wc_stat-arbpl }</p>| &&
      |    </div>| &&
      |  </div>| &&
      |  <div class="text-right shrink-0 ml-2">| &&
      |    <span class="text-xs font-extrabold text-emerald-600">{ lv_av_str }</span>| &&
      |    <p class="text-[10px] text-slate-400 font-medium">{ ls_wc_stat-bd_count }x BD &middot; Aman</p>| &&
      |  </div>| &&
      |</div>|.

    IF lv_rk_idx <= 5.
      gv_wc_top5_html = gv_wc_top5_html && lv_top_item_html.
    ENDIF.
    gv_wc_top_all_html = gv_wc_top_all_html && lv_top_item_html.
  ENDLOOP.

  " 5. Panel Breakdown Terbanyak (Sortir Berdasarkan Frekuensi Breakdown & Total Jam)
  DATA: lt_wc_worst TYPE TABLE OF ty_wc_stat.
  lt_wc_worst = lt_wc_stat.
  DELETE lt_wc_worst WHERE bd_count = 0.
  SORT lt_wc_worst BY bd_count DESCENDING downtime DESCENDING avail_pct ASCENDING.
  gv_wc_worst_count = lines( lt_wc_worst ).

  CLEAR: gv_wc_worst5_html, gv_wc_worst_all_html.
  IF lt_wc_worst IS INITIAL.
    gv_wc_worst5_html =
      |<div class="p-6 text-center text-xs font-bold text-slate-400 bg-slate-50 rounded-xl | &&
      |border border-slate-100 flex flex-col items-center justify-center gap-1.5">| &&
      |  <i class="fas fa-circle-check text-emerald-500 text-xl"></i>| &&
      |  <span>Pabrik dalam kondisi prima, tidak ada insiden breakdown pada periode ini!</span>| &&
      |</div>|.
    gv_wc_worst_all_html = gv_wc_worst5_html.
  ELSE.
    lv_rk_idx = 0.
    LOOP AT lt_wc_worst INTO ls_wc_stat.
      lv_rk_idx = lv_rk_idx + 1.
      lv_p_av = ls_wc_stat-avail_pct. lv_av_str = |{ lv_p_av }%|.

      DATA: lv_down_total_mnt TYPE i,
            lv_d_jam_int      TYPE i,
            lv_d_mnt_int      TYPE i,
            lv_down_jam_txt   TYPE string.

      lv_down_total_mnt = ls_wc_stat-downtime * 60.
      lv_d_jam_int = lv_down_total_mnt DIV 60.
      lv_d_mnt_int = lv_down_total_mnt MOD 60.

      IF lv_d_jam_int > 0 AND lv_d_mnt_int > 0.
        lv_down_jam_txt = |{ lv_d_jam_int }j { lv_d_mnt_int }m|.
      ELSEIF lv_d_jam_int > 0.
        lv_down_jam_txt = |{ lv_d_jam_int }j 0m|.
      ELSEIF lv_d_mnt_int > 0.
        lv_down_jam_txt = |0j { lv_d_mnt_int }m|.
      ELSE.
        lv_down_jam_txt = |0j 0m|.
      ENDIF.

      DATA: lv_worst_item_html TYPE string.
      lv_worst_item_html =
        |<div class="rank-modal-item flex items-center justify-between p-3 rounded-xl bg-rose-50/40 | &&
        |border border-rose-100 hover:border-rose-300 hover:bg-rose-50/80 transition-all" | &&
        |data-name="{ ls_wc_stat-ktext }" data-code="{ ls_wc_stat-arbpl }">| &&
        |  <div class="flex items-center gap-3 min-w-0">| &&
        |    <span class="w-7 h-7 rounded-full bg-rose-600 text-white text-xs font-extrabold | &&
        |                 flex items-center justify-center shrink-0 shadow-sm">{ lv_rk_idx }</span>| &&
        |    <div class="min-w-0">| &&
        |      <p class="text-xs font-bold text-slate-800 truncate">{ ls_wc_stat-ktext }</p>| &&
        |      <p class="text-[11px] text-slate-500 font-mono">{ ls_wc_stat-arbpl }</p>| &&
        |    </div>| &&
        |  </div>| &&
        |  <div class="text-right shrink-0 ml-2">| &&
        |    <span class="text-sm font-black text-rose-600">{ ls_wc_stat-bd_count }x</span>| &&
        |    <p class="text-[11px] text-slate-500 font-semibold">{ lv_down_jam_txt } <span class="text-slate-300">&middot;</span> av { lv_av_str }</p>| &&
        |  </div>| &&
        |</div>|.

      IF lv_rk_idx <= 5.
        gv_wc_worst5_html = gv_wc_worst5_html && lv_worst_item_html.
      ENDIF.
      gv_wc_worst_all_html = gv_wc_worst_all_html && lv_worst_item_html.
    ENDLOOP.
  ENDIF.

  " 6. Scatter Plot JSON Data
  CLEAR gv_wc_scatter_json.
  LOOP AT lt_wc_stat INTO ls_wc_stat.
    DATA: lv_js_item TYPE string, lv_clean_nm TYPE string, lv_p_down_sc TYPE p DECIMALS 1.
    lv_clean_nm = ls_wc_stat-ktext. REPLACE ALL OCCURRENCES OF `'` IN lv_clean_nm WITH ` `.
    lv_p_down_sc = ls_wc_stat-downtime.
    lv_js_item = |\{ x: { ls_wc_stat-bd_count }, y: { lv_p_down_sc }, name: '{ lv_clean_nm }', code: '{ ls_wc_stat-arbpl }', health: '{ ls_wc_stat-health }' \}|.
    IF gv_wc_scatter_json IS INITIAL.
      gv_wc_scatter_json = lv_js_item.
    ELSE.
      gv_wc_scatter_json = gv_wc_scatter_json && |, | && lv_js_item.
    ENDIF.
  ENDLOOP.

  " 7. Kategori Gangguan Downtime
  TYPES: BEGIN OF ty_dist_cat,
           name TYPE string,
           color TYPE string,
           count TYPE i,
           down TYPE f,
         END OF ty_dist_cat.
  DATA: lt_dist_cat TYPE TABLE OF ty_dist_cat,
        ls_dist_cat TYPE ty_dist_cat.

  lt_dist_cat = VALUE #(
    ( name = 'Mechanical Failure'    color = '#0284c7' count = 0 down = 0 )
    ( name = 'Electrical'            color = '#db2777' count = 0 down = 0 )
    ( name = 'Tool Damage / Pahat'   color = '#64748b' count = 0 down = 0 )
    ( name = 'Hydraulic / Pneumatic' color = '#2563eb' count = 0 down = 0 )
    ( name = 'Operator / Human Error' color = '#9333ea' count = 0 down = 0 )
    ( name = 'Software / CNC Error'  color = '#ca8a04' count = 0 down = 0 )
    ( name = 'Sensor / Encoder'      color = '#ea580c' count = 0 down = 0 )
    ( name = 'Power Interruption'    color = '#dc2626' count = 0 down = 0 )
  ).

  LOOP AT lt_bd_agg_wc INTO DATA(ls_agg_item).
    DATA: lv_cat_idx TYPE i.
    CASE ls_agg_item-ingrp.
      WHEN '11' OR '21' OR '31'. lv_cat_idx = 4.
      WHEN '12' OR '22' OR '32'. lv_cat_idx = 2.
      WHEN '13' OR '23' OR '33'. lv_cat_idx = 1.
      WHEN '14' OR '24' OR '34'. lv_cat_idx = 6.
      WHEN '15' OR '25' OR '35'. lv_cat_idx = 7.
      WHEN OTHERS.
        IF ls_agg_item-ktext CS 'TOOL' OR ls_agg_item-ktext CS 'PAHAT' OR ls_agg_item-ktext CS 'PISAU'.
          lv_cat_idx = 3.
        ELSEIF ls_agg_item-ktext CS 'OPERATOR' OR ls_agg_item-ktext CS 'HUMAN' OR ls_agg_item-ktext CS 'SALAH'.
          lv_cat_idx = 5.
        ELSEIF ls_agg_item-ktext CS 'LISTRIK' OR ls_agg_item-ktext CS 'POWER' OR ls_agg_item-ktext CS 'PLN'.
          lv_cat_idx = 8.
        ELSE.
          lv_cat_idx = 1.
        ENDIF.
    ENDCASE.

    READ TABLE lt_dist_cat ASSIGNING FIELD-SYMBOL(<fs_wc_dist>) INDEX lv_cat_idx.
    IF sy-subrc = 0.
      <fs_wc_dist>-count = <fs_wc_dist>-count + ls_agg_item-freq.
      <fs_wc_dist>-down = <fs_wc_dist>-down + ls_agg_item-downtime.
    ENDIF.
  ENDLOOP.

  " Urutkan kategori dari durasi downtime tertinggi ke terendah
  SORT lt_dist_cat BY down DESCENDING count DESCENDING.

  DATA: lv_max_dist_down TYPE f VALUE 1.
  LOOP AT lt_dist_cat INTO ls_dist_cat.
    IF ls_dist_cat-down > lv_max_dist_down. lv_max_dist_down = ls_dist_cat-down. ENDIF.
  ENDLOOP.

  LOOP AT lt_dist_cat INTO ls_dist_cat.
    DATA: lv_dist_bar_pct TYPE p DECIMALS 0.
    IF lv_max_dist_down > 0.
      lv_dist_bar_pct = ( ls_dist_cat-down / lv_max_dist_down ) * 100.
    ELSE.
      lv_dist_bar_pct = 5.
    ENDIF.
    IF lv_dist_bar_pct < 4. lv_dist_bar_pct = 4. ENDIF.

    DATA: lv_d_down_p TYPE p DECIMALS 1.
    lv_d_down_p = ls_dist_cat-down.

    gv_wc_dist_html = gv_wc_dist_html &&
      |<div class="flex items-center gap-3">| &&
      |  <div class="w-36 text-xs font-bold text-slate-600 truncate text-right shrink-0">{ ls_dist_cat-name }</div>| &&
      |  <div class="flex-1 bg-slate-100 rounded-full h-3 overflow-hidden border border-slate-200">| &&
      |    <div class="h-full rounded-full transition-all duration-500" style="width: { lv_dist_bar_pct }%; background-color: { ls_dist_cat-color };"></div>| &&
      |  </div>| &&
      |  <div class="w-24 text-xs font-extrabold text-slate-700 text-right shrink-0 font-mono">{ lv_d_down_p } Jam <span class="text-[10px] text-slate-400 font-normal">({ ls_dist_cat-count })</span></div>| &&
      |</div>|.
  ENDLOOP.

  " 8. Rekapitulasi Tabel Lengkap
  DATA: lt_wc_table TYPE TABLE OF ty_wc_stat.
  lt_wc_table = lt_wc_stat.
  SORT lt_wc_table BY bd_count DESCENDING downtime DESCENDING avail_pct ASCENDING.

  LOOP AT lt_wc_table INTO ls_wc_stat.
    DATA: lv_t_avail_p TYPE p DECIMALS 1,
          lv_t_down_p  TYPE p DECIMALS 1,
          lv_t_mttr_p  TYPE p DECIMALS 1,
          lv_t_mtbf_p  TYPE p DECIMALS 0.

    lv_t_avail_p = ls_wc_stat-avail_pct.
    lv_t_down_p  = ls_wc_stat-downtime.
    lv_t_mttr_p  = ls_wc_stat-mttr.
    lv_t_mtbf_p  = ls_wc_stat-mtbf.

    DATA: lv_avail_color TYPE string.
    IF ls_wc_stat-avail_pct >= '98.0'.
      lv_avail_color = 'text-emerald-600 font-extrabold'.
    ELSEIF ls_wc_stat-avail_pct >= '95.0'.
      lv_avail_color = 'text-amber-600 font-extrabold'.
    ELSE.
      lv_avail_color = 'text-rose-600 font-extrabold'.
    ENDIF.

    gv_wc_table_html = gv_wc_table_html &&
      |<tr>| &&
      |  <td>| &&
      |    <div class="font-bold text-slate-800 text-sm">{ ls_wc_stat-ktext }</div>| &&
      |    <div class="text-xs text-slate-400 font-mono">{ ls_wc_stat-arbpl }</div>| &&
      |  </td>| &&
      |  <td class="text-center { lv_avail_color }" data-order="{ lv_t_avail_p }">{ lv_t_avail_p }%</td>| &&
      |  <td class="text-center font-bold text-slate-700" data-order="{ ls_wc_stat-bd_count }">{ ls_wc_stat-bd_count }</td>| &&
      |  <td class="text-center font-bold text-slate-500 font-mono" data-order="{ lv_t_down_p }">{ lv_t_down_p } Jam</td>| &&
      |  <td class="text-center font-bold text-indigo-700 bg-indigo-50/50 font-mono" data-order="{ lv_t_mttr_p }">{ lv_t_mttr_p } Jam</td>| &&
      |  <td class="text-center font-bold text-slate-500 font-mono" data-order="{ lv_t_mtbf_p }">{ lv_t_mtbf_p } Jam</td>| &&
      |  <td class="text-center">| &&
      |    <span class="px-2.5 py-1 rounded-full text-[11px] font-extrabold { ls_wc_stat-badge_class }">{ ls_wc_stat-health }</span>| &&
      |  </td>| &&
      |</tr>|.
  ENDLOOP.

ENDIF.
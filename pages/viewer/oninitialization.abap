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

SELECT SINGLE user_role FROM zuser_maint WHERE nik = @lv_secure_nik INTO @lv_role.

IF lv_role <> 'ADMINISTRATOR' AND lv_role <> 'MEKANIK' AND lv_role <> 'VIEWER' AND lv_role <> 'Viewer'.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

gv_role  = lv_role.
gv_pernr = lv_secure_nik.

* =================================================================
* BACA ACTIVE PLANT & PREPARE RANGE TABLE
* =================================================================
DATA: lv_active_plant TYPE string,
      lv_disp_plant   TYPE string,
      lr_werks TYPE RANGE OF werks_d,
      ls_werks LIKE LINE OF lr_werks.

request->get_cookie( EXPORTING name = 'ACTIVE_PLANT' IMPORTING value = lv_active_plant ).

IF lv_active_plant IS INITIAL.
  lv_active_plant = '2000'.
ENDIF.

lv_disp_plant = lv_active_plant.

CLEAR: lr_werks, ls_werks.
ls_werks-sign   = 'I'.
ls_werks-option = 'EQ'.
ls_werks-low = '1000'. APPEND ls_werks TO lr_werks.
ls_werks-low = '2000'. APPEND ls_werks TO lr_werks.
ls_werks-low = '3000'. APPEND ls_werks TO lr_werks.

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
DATA: lv_req_kategori   TYPE string,
      lv_req_ordertype  TYPE string.
lv_req_kategori  = request->get_form_field( 'filter_kategori' ).
lv_req_ordertype = request->get_form_field( 'filter_ordertype' ).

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
IF lv_req_kategori IS INITIAL. lv_req_kategori = 'ALL'. ENDIF.
IF lv_req_ordertype IS INITIAL. lv_req_ordertype = 'ALL'. ENDIF.

IF lv_role = 'MEKANIK'.
  lv_req_mekanik = lv_secure_nik.
ENDIF.

gv_filter_status = lv_req_status.

* =================================================================
* BUILD DROPDOWN MEKANIK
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

  SELECT nik, nama_karyawan, auth_plant FROM zuser_maint WHERE user_role = 'MEKANIK' ORDER BY nama_karyawan INTO TABLE @lt_mek.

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
* SAFE DEFAULTS CHART VARIABLES
* =================================================================
IF gv_rel_chart_lbl IS INITIAL. gv_rel_chart_lbl = '[]'. ENDIF.
IF gv_rel_chart_dat IS INITIAL. gv_rel_chart_dat = '[]'. ENDIF.
IF gv_kat_chart_lbl IS INITIAL. gv_kat_chart_lbl = '[]'. ENDIF.
IF gv_kat_chart_dat IS INITIAL. gv_kat_chart_dat = '[]'. ENDIF.
IF gv_pm_chart_lbl IS INITIAL. gv_pm_chart_lbl = '[]'. ENDIF.
IF gv_pm_chart_dat IS INITIAL. gv_pm_chart_dat = '[]'. ENDIF.
IF gv_perf_chart_lbl IS INITIAL. gv_perf_chart_lbl = '[]'. ENDIF.
IF gv_perf_chart_dat IS INITIAL. gv_perf_chart_dat = '[]'. ENDIF.
IF gv_perf_dur_chart_dat IS INITIAL. gv_perf_dur_chart_dat = '[]'. ENDIF.
IF gv_perf_req_chart_lbl IS INITIAL. gv_perf_req_chart_lbl = '[]'. ENDIF.
IF gv_perf_req_chart_dat IS INITIAL. gv_perf_req_chart_dat = '[]'. ENDIF.
IF gv_chart_mat IS INITIAL. gv_chart_mat = '0'. ENDIF.
IF gv_chart_jasa IS INITIAL. gv_chart_jasa = '0'. ENDIF.

* =================================================================
* PERCABANGAN LOGIKA BERDASARKAN TAB
* =================================================================

IF gv_tab = 'DASHBOARD' OR gv_tab = 'OPERASIONAL' OR gv_tab = 'WORKORDER'.
  CLEAR: gv_total_wo_created, gv_total_wo, gv_total_jam, gv_avg_durasi, gt_report,
         gv_type_preventive, gv_type_corrective, gv_type_relocation,
         gv_status_released, gv_status_progress, gv_status_hold, gv_status_wait_teco, gv_status_completed,
         gv_priority_high, gv_priority_medium, gv_priority_low,
         gv_total_purch_jam, gv_total_wo_purch, gv_avg_purch.

  TYPES: BEGIN OF ty_base_wo,
           aufnr TYPE viaufks-aufnr, auart TYPE viaufks-auart, priok TYPE viaufks-priok,
           erdat TYPE viaufks-erdat, ktext TYPE viaufks-ktext, objnr TYPE viaufks-objnr,
           idat2 TYPE viaufks-idat2, qmnum TYPE viaufks-qmnum, ingpr TYPE viaufks-ingpr,
           gewrk TYPE viaufks-gewrk, tplnr TYPE viaufks-tplnr,
           pernr TYPE zuser_maint-nik,
           op_objnr TYPE j_objnr, status_code TYPE string, has_part TYPE char1,
           kanban_area TYPE string,
           rsnum TYPE rsnum,
         END OF ty_base_wo.
  DATA: lt_base_wo TYPE TABLE OF ty_base_wo.

  IF lv_req_mekanik = 'ALL'.
    SELECT a~aufnr, a~auart, a~priok, a~erdat, a~ktext, a~objnr, a~idat2,
        a~qmnum, a~ingpr, a~gewrk, a~tplnr, b~pernr, b~objnr
   FROM viaufks AS a
   INNER JOIN afvc AS b ON a~aufpl = b~aufpl
   WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
     AND ( a~auart = 'Z001' OR a~auart = 'Z002' OR a~auart = 'Z004' )
     AND a~equnr <> @space
     AND b~pernr <> @space AND b~pernr <> '00000000'
   INTO TABLE @lt_base_wo.
  ELSE.
    SELECT a~aufnr, a~auart, a~priok, a~erdat, a~ktext, a~objnr, a~idat2, a~qmnum, a~ingpr, a~gewrk, a~tplnr, b~pernr, b~objnr
      FROM viaufks AS a
      INNER JOIN afvc AS b ON a~aufpl = b~aufpl
      WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
        AND ( a~auart = 'Z001' OR a~auart = 'Z002' OR a~auart = 'Z004' )
        AND a~equnr <> @space
        AND a~werks IN @lr_werks
        AND b~pernr = @lv_req_mekanik
      INTO TABLE @lt_base_wo.
  ENDIF.

  DATA: lv_last_conf_text TYPE afru-ltxa1,
        lv_ktext_upper    TYPE string.

  " ============================================================
  " FAST PRE-FETCH SYSTEM & USER STATUSES
  " ============================================================
  TYPES: BEGIN OF ty_jest_fast,
           objnr TYPE jest-objnr,
           stat  TYPE jest-stat,
         END OF ty_jest_fast.
  DATA: lt_jest_fast TYPE HASHED TABLE OF ty_jest_fast WITH UNIQUE KEY objnr stat.

  IF lt_base_wo[] IS NOT INITIAL.
    SELECT objnr, stat FROM jest
      FOR ALL ENTRIES IN @lt_base_wo
      WHERE objnr = @lt_base_wo-objnr AND inact = @space
      INTO TABLE @lt_jest_fast.
  ENDIF.

  TYPES: BEGIN OF ty_tj30t_hold,
           estat TYPE tj30t-estat,
         END OF ty_tj30t_hold.
  DATA: lt_tj30t_hold TYPE HASHED TABLE OF ty_tj30t_hold WITH UNIQUE KEY estat.

  SELECT estat FROM tj30t
    INTO TABLE @lt_tj30t_hold
    WHERE ( txt30 = 'HOLD' OR txt04 = 'HOLD' ) AND spras = @sy-langu.

  " ============================================================
  " BULK PRE-FETCH AFRU & RESB
  " ============================================================
  TYPES: BEGIN OF ty_afru_conf,
           aufnr TYPE afru-aufnr,
           rueck TYPE afru-rueck,
           rmzhl TYPE afru-rmzhl,
           ltxa1 TYPE afru-ltxa1,
         END OF ty_afru_conf.
  DATA: lt_afru_conf_bulk TYPE TABLE OF ty_afru_conf,
        ls_afru_conf_b    TYPE ty_afru_conf.

  TYPES: BEGIN OF ty_afru_last,
           aufnr TYPE afru-aufnr,
           ltxa1 TYPE afru-ltxa1,
         END OF ty_afru_last.
  DATA: lt_afru_last TYPE HASHED TABLE OF ty_afru_last WITH UNIQUE KEY aufnr,
        ls_afru_last  TYPE ty_afru_last.

  IF lt_base_wo[] IS NOT INITIAL.
    SELECT aufnr, rueck, rmzhl, ltxa1 FROM afru
      FOR ALL ENTRIES IN @lt_base_wo
      WHERE aufnr = @lt_base_wo-aufnr AND stokz = @space
      INTO TABLE @lt_afru_conf_bulk.

    SORT lt_afru_conf_bulk BY aufnr ASCENDING rueck DESCENDING rmzhl DESCENDING.

    LOOP AT lt_afru_conf_bulk INTO ls_afru_conf_b.
      READ TABLE lt_afru_last TRANSPORTING NO FIELDS WITH TABLE KEY aufnr = ls_afru_conf_b-aufnr.
      IF sy-subrc <> 0.
        ls_afru_last-aufnr = ls_afru_conf_b-aufnr.
        ls_afru_last-ltxa1 = ls_afru_conf_b-ltxa1.
        INSERT ls_afru_last INTO TABLE lt_afru_last.
      ENDIF.
    ENDLOOP.
  ENDIF.

  TYPES: BEGIN OF ty_afko_bulk,
           aufnr TYPE afko-aufnr,
           rsnum TYPE afko-rsnum,
         END OF ty_afko_bulk.
  DATA: lt_afko_bulk  TYPE HASHED TABLE OF ty_afko_bulk WITH UNIQUE KEY aufnr,
        ls_afko_bulk  TYPE ty_afko_bulk,
        lt_resb_rsnum TYPE SORTED TABLE OF rsnum WITH UNIQUE KEY table_line,
        lt_resb_has   TYPE SORTED TABLE OF rsnum WITH UNIQUE KEY table_line.

  IF lt_base_wo[] IS NOT INITIAL.
    SELECT aufnr, rsnum FROM afko
      FOR ALL ENTRIES IN @lt_base_wo
      WHERE aufnr = @lt_base_wo-aufnr
      INTO TABLE @lt_afko_bulk.

    LOOP AT lt_afko_bulk INTO ls_afko_bulk WHERE rsnum IS NOT INITIAL.
      INSERT ls_afko_bulk-rsnum INTO TABLE lt_resb_rsnum.
    ENDLOOP.

    IF lt_resb_rsnum[] IS NOT INITIAL.
      SELECT rsnum FROM resb
        FOR ALL ENTRIES IN @lt_resb_rsnum
        WHERE rsnum = @lt_resb_rsnum-table_line
        INTO TABLE @DATA(lt_resb_raw).
      LOOP AT lt_resb_raw INTO DATA(ls_resb_raw).
        INSERT ls_resb_raw-rsnum INTO TABLE lt_resb_has.
      ENDLOOP.
    ENDIF.
  ENDIF.

  " ============================================================
  " LOOP AT BASE WO - EVALUASI STATUS CEPAT IN-MEMORY
  " ============================================================
  LOOP AT lt_base_wo ASSIGNING FIELD-SYMBOL(<fs_base>).
    CLEAR: lv_last_conf_text, lv_ktext_upper.

    lv_ktext_upper = <fs_base>-ktext.
    TRANSLATE lv_ktext_upper TO UPPER CASE.

    READ TABLE lt_jest_fast TRANSPORTING NO FIELDS WITH TABLE KEY objnr = <fs_base>-objnr stat = 'I0013'.
    IF sy-subrc = 0 OR lv_ktext_upper CS 'TEST' OR lv_ktext_upper CS 'COBA' OR lv_ktext_upper CS 'BUATAN KELVIN' OR lv_ktext_upper CS 'RELOCATION'.
       <fs_base>-status_code = 'IGNORE_DELETE'.
       CONTINUE.
    ENDIF.

    READ TABLE lt_afru_last INTO ls_afru_last WITH TABLE KEY aufnr = <fs_base>-aufnr.
    IF sy-subrc = 0.
      lv_last_conf_text = ls_afru_last-ltxa1.
    ENDIF.

    READ TABLE lt_afko_bulk INTO DATA(ls_afko_r) WITH TABLE KEY aufnr = <fs_base>-aufnr.
    IF sy-subrc = 0 AND ls_afko_r-rsnum IS NOT INITIAL.
      <fs_base>-rsnum = ls_afko_r-rsnum.
      READ TABLE lt_resb_has TRANSPORTING NO FIELDS WITH TABLE KEY table_line = ls_afko_r-rsnum.
      IF sy-subrc = 0.
        <fs_base>-has_part = 'X'.
      ENDIF.
    ENDIF.

    " Evaluasi Status In-Memory pakai XSDBOOL (no string warning)
    READ TABLE lt_jest_fast TRANSPORTING NO FIELDS WITH TABLE KEY objnr = <fs_base>-objnr stat = 'I0045'.
    DATA(lv_is_teco) = xsdbool( sy-subrc = 0 ).

    IF <fs_base>-idat2 IS NOT INITIAL AND <fs_base>-idat2 <> '00000000' OR lv_is_teco = abap_true.
      <fs_base>-status_code = 'COMPLETED'.
    ELSE.
      READ TABLE lt_jest_fast TRANSPORTING NO FIELDS WITH TABLE KEY objnr = <fs_base>-objnr stat = 'I0010'.
      DATA(lv_is_cnf) = xsdbool( sy-subrc = 0 ).

      READ TABLE lt_jest_fast TRANSPORTING NO FIELDS WITH TABLE KEY objnr = <fs_base>-objnr stat = 'I0009'.
      DATA(lv_is_pcnf) = xsdbool( sy-subrc = 0 ).

      IF lv_is_cnf = abap_true AND lv_is_pcnf = abap_false.
        <fs_base>-status_code = 'WAIT_TECO'.
      ELSEIF lv_is_pcnf = abap_true.
        IF lv_last_conf_text = 'STARTED' OR lv_last_conf_text = 'RESUMED'.
          <fs_base>-status_code = 'PROGRESS'.
        ELSE.
          <fs_base>-status_code = 'HOLD'.
        ENDIF.
      ELSE.
        READ TABLE lt_jest_fast TRANSPORTING NO FIELDS WITH TABLE KEY objnr = <fs_base>-objnr stat = 'I0083'.
        DATA(lv_is_mspt) = xsdbool( sy-subrc = 0 ).

        DATA(lv_is_user_hold) = abap_false.
        IF lt_tj30t_hold[] IS NOT INITIAL.
          LOOP AT lt_tj30t_hold INTO DATA(ls_thold).
            READ TABLE lt_jest_fast TRANSPORTING NO FIELDS WITH TABLE KEY objnr = <fs_base>-objnr stat = ls_thold-estat.
            IF sy-subrc = 0.
              lv_is_user_hold = abap_true.
              EXIT.
            ENDIF.
          ENDLOOP.
        ENDIF.

        IF lv_is_user_hold = abap_true OR lv_is_mspt = abap_true OR <fs_base>-has_part = 'X'.
          <fs_base>-status_code = 'HOLD'.
        ELSE.
          <fs_base>-status_code = 'RELEASED'.
        ENDIF.
      ENDIF.
    ENDIF.
  ENDLOOP.

  " ======================================================================
  " KANBAN AREA MAPPING
  " ======================================================================
  LOOP AT lt_base_wo ASSIGNING <fs_base>.
    DATA: lv_tplnr_upper TYPE string,
          lv_is_plant1   TYPE abap_bool,
          lv_is_plant2   TYPE abap_bool,
          lv_is_plant3   TYPE abap_bool.
    lv_tplnr_upper = <fs_base>-tplnr.
    TRANSLATE lv_tplnr_upper TO UPPER CASE.

    lv_is_plant1 = abap_false.
    lv_is_plant2 = abap_false.
    lv_is_plant3 = abap_false.
    IF lv_tplnr_upper CS '1-'. lv_is_plant1 = abap_true. ENDIF.
    IF lv_tplnr_upper CS '2-'. lv_is_plant2 = abap_true. ENDIF.
    IF lv_tplnr_upper CS '3-'. lv_is_plant3 = abap_true. ENDIF.

    IF lv_is_plant1 = abap_true.
      IF lv_tplnr_upper CS 'SAWMILL' OR lv_tplnr_upper CS 'SLICER'.
        <fs_base>-kanban_area = 'sawmill'.
      ELSEIF lv_tplnr_upper CS 'PANELING'.
        <fs_base>-kanban_area = 'paneling'.
      ELSE.
        <fs_base>-kanban_area = 'WW'.
      ENDIF.

    ELSEIF lv_is_plant2 = abap_true.
      IF lv_tplnr_upper CS 'METAL'.
        <fs_base>-kanban_area = 'metal'.
      ELSEIF lv_tplnr_upper CS 'CHAIR'.
        <fs_base>-kanban_area = 'chair'.
      ELSEIF lv_tplnr_upper CS 'EDGE BANDING' OR lv_tplnr_upper CS 'PAINTING'.
        <fs_base>-kanban_area = 'finishing'.
      ELSEIF lv_tplnr_upper CS 'WAREHOUSE'.
        <fs_base>-kanban_area = 'finish good warehouse'.
      ELSEIF lv_tplnr_upper CS 'CARTON BOX' OR lv_tplnr_upper CS 'PACKING'.
        <fs_base>-kanban_area = 'packing'.
      ELSEIF lv_tplnr_upper CS 'CG MACHINING' OR lv_tplnr_upper CS 'CG ASSEMBLING'
          OR lv_tplnr_upper CS 'CG DRAWER' OR lv_tplnr_upper CS 'BED N DINNING'
          OR lv_tplnr_upper CS 'BED DINNING' OR lv_tplnr_upper CS 'BRUNSWICK'
          OR lv_tplnr_upper CS 'CASEGOOD'.
        <fs_base>-kanban_area = 'casegood'.
      ELSE. " FIX BARIS 432: ELSE. (Bukan ELSE;)
        <fs_base>-kanban_area = 'factory office'.
      ENDIF.

    ELSEIF lv_is_plant3 = abap_true.
      IF lv_tplnr_upper CS 'METAL ACCECORIES' OR lv_tplnr_upper CS 'METAL ACCESORIES'
          OR lv_tplnr_upper CS 'METAL CUT N BEND' OR lv_tplnr_upper CS 'METAL FURNITURE'.
        <fs_base>-kanban_area = 'metal'.
      ELSEIF lv_tplnr_upper CS 'CASEGOOD' OR lv_tplnr_upper CS 'SPORT GAME'.
        <fs_base>-kanban_area = 'casegood'.
      ELSEIF lv_tplnr_upper CS 'WOOD WORKING'.
        <fs_base>-kanban_area = 'WW'.
      ELSEIF lv_tplnr_upper CS 'BOX PACKAGING'.
        <fs_base>-kanban_area = 'packing'.
      ELSEIF lv_tplnr_upper CS 'WAREHOUSE'.
        <fs_base>-kanban_area = 'finish good warehouse'.
      ELSE.
        <fs_base>-kanban_area = 'factory office'.
      ENDIF.

    ELSE.
      <fs_base>-kanban_area = 'factory office'.
    ENDIF.
  ENDLOOP.

  SORT lt_base_wo BY aufnr status_code ASCENDING.
  DELETE ADJACENT DUPLICATES FROM lt_base_wo COMPARING aufnr.
  DELETE lt_base_wo WHERE status_code = 'IGNORE_DELETE'.

  gv_total_wo_created = lines( lt_base_wo ).

  IF lv_active_plant = '1000'.
    DELETE lt_base_wo WHERE tplnr NP '*1-*'.
  ELSEIF lv_active_plant = '2000'.
    DELETE lt_base_wo WHERE tplnr NP '*2-*'.
  ELSEIF lv_active_plant = '3000'.
    DELETE lt_base_wo WHERE tplnr NP '*3-*'.
  ENDIF.
  gv_total_wo_created = lines( lt_base_wo ).

  LOOP AT lt_base_wo TRANSPORTING NO FIELDS WHERE status_code = 'COMPLETED'.
    ADD 1 TO gv_total_wo.
  ENDLOOP.

  IF gv_filter_status = 'OUTSTANDING'.
    DELETE lt_base_wo WHERE status_code = 'COMPLETED'.
  ELSEIF gv_filter_status <> 'ALL'.
    DELETE lt_base_wo WHERE status_code <> gv_filter_status.
  ENDIF.

  LOOP AT lt_base_wo ASSIGNING <fs_base>.
    IF <fs_base>-auart = 'Z001'.
      gv_type_corrective = gv_type_corrective + 1.
    ELSEIF <fs_base>-auart = 'Z004'.
      gv_type_relocation = gv_type_relocation + 1.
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

  " Map ARBPL
  TYPES: BEGIN OF ty_arbpl_map,
           gewrk TYPE viaufks-gewrk,
           arbpl TYPE crhd-arbpl,
         END OF ty_arbpl_map.

  DATA: lt_unique_gewrk TYPE TABLE OF viaufks-gewrk,
        lt_arbpl_map     TYPE HASHED TABLE OF ty_arbpl_map WITH UNIQUE KEY gewrk,
        ls_arbpl_map     TYPE ty_arbpl_map.

  LOOP AT lt_base_wo INTO DATA(ls_wo_base2).
    IF ls_wo_base2-gewrk IS NOT INITIAL.
      COLLECT ls_wo_base2-gewrk INTO lt_unique_gewrk.
    ENDIF.
  ENDLOOP.

  IF lt_unique_gewrk[] IS NOT INITIAL.
    SELECT objid, arbpl INTO TABLE @DATA(lt_crhd_arbpl)
      FROM crhd
      FOR ALL ENTRIES IN @lt_unique_gewrk
      WHERE objty = 'A' AND objid = @lt_unique_gewrk-table_line.

    IF lt_crhd_arbpl IS NOT INITIAL.
      LOOP AT lt_crhd_arbpl INTO DATA(ls_crhd).
        ls_arbpl_map-gewrk = ls_crhd-objid.
        ls_arbpl_map-arbpl = ls_crhd-arbpl.
        INSERT ls_arbpl_map INTO TABLE lt_arbpl_map.
      ENDLOOP.
    ENDIF.
  ENDIF.

  " WORK CENTER CREW
  TYPES: BEGIN OF ty_hr_link,
           arbpl TYPE crhd-arbpl,
           sobid TYPE hrp1001-sobid,
         END OF ty_hr_link.
  TYPES: BEGIN OF ty_emp_name,
           pernr TYPE pa0001-pernr,
           ename TYPE pa0001-ename,
         END OF ty_emp_name.

  DATA: lt_hr_links   TYPE TABLE OF ty_hr_link,
        ls_hr_link    TYPE ty_hr_link,
        lt_names      TYPE TABLE OF ty_emp_name,
        ls_name       TYPE ty_emp_name,
        lt_pernr      TYPE TABLE OF pa0001-pernr,
        lv_emp_id     TYPE pa0001-pernr.

  DATA: lt_unique_arbpl TYPE TABLE OF crhd-arbpl.
  LOOP AT lt_arbpl_map INTO ls_arbpl_map WHERE arbpl IS NOT INITIAL.
    COLLECT ls_arbpl_map-arbpl INTO lt_unique_arbpl.
  ENDLOOP.

  IF lt_unique_arbpl[] IS NOT INITIAL.
    SELECT c~arbpl, h1~sobid INTO TABLE @lt_hr_links
      FROM crhd AS c
      INNER JOIN hrp1000 AS h0 ON h0~otype = 'A' AND h0~short = c~arbpl
      INNER JOIN hrp1001 AS h1 ON h1~otype = 'A' AND h1~objid = h0~objid
      FOR ALL ENTRIES IN @lt_unique_arbpl
      WHERE c~objty = 'A' AND c~arbpl = @lt_unique_arbpl-table_line
        AND h1~sclas = 'P'
        AND h0~begda <= @sy-datum AND h0~endda >= @sy-datum
        AND h1~begda <= @sy-datum AND h1~endda >= @sy-datum.
  ENDIF.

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
  ENDIF.

  TYPES: BEGIN OF ty_wc_html,
           arbpl TYPE crhd-arbpl,
           html  TYPE string,
         END OF ty_wc_html.

  DATA: lt_wc_members_html TYPE HASHED TABLE OF ty_wc_html WITH UNIQUE KEY arbpl,
        ls_wc_html        TYPE ty_wc_html,
        lv_cur_arbpl      TYPE crhd-arbpl,
        lv_wc_html_buf    TYPE string,
        lv_is_first_pic   TYPE abap_bool.

  IF lt_hr_links IS NOT INITIAL.
    SORT lt_hr_links BY arbpl.
    CLEAR: lv_cur_arbpl, lv_wc_html_buf.

    LOOP AT lt_hr_links INTO ls_hr_link.
      lv_emp_id = ls_hr_link-sobid(8).
      READ TABLE lt_names INTO ls_name WITH KEY pernr = lv_emp_id BINARY SEARCH.
      IF sy-subrc = 0.
        DATA: lv_clean_nik  TYPE string,
              lv_clean_name TYPE string.

        lv_clean_nik = lv_emp_id. SHIFT lv_clean_nik LEFT DELETING LEADING '0'.
        lv_clean_name = ls_name-ename.
        REPLACE ALL OCCURRENCES OF SUBSTRING 'Bpk ' IN lv_clean_name WITH '' IGNORING CASE.
        REPLACE ALL OCCURRENCES OF SUBSTRING 'Bpk.' IN lv_clean_name WITH '' IGNORING CASE.
        REPLACE ALL OCCURRENCES OF SUBSTRING 'Bapak ' IN lv_clean_name WITH '' IGNORING CASE.
        CONDENSE lv_clean_name.

        IF ls_hr_link-arbpl <> lv_cur_arbpl.
          IF lv_cur_arbpl IS NOT INITIAL AND lv_wc_html_buf IS NOT INITIAL.
            CLEAR ls_wc_html.
            ls_wc_html-arbpl = lv_cur_arbpl.
            ls_wc_html-html  = lv_wc_html_buf.
            INSERT ls_wc_html INTO TABLE lt_wc_members_html.
          ENDIF.
          lv_cur_arbpl   = ls_hr_link-arbpl.
          CLEAR lv_wc_html_buf.
          lv_is_first_pic = abap_true.
        ENDIF.

        IF lv_is_first_pic = abap_true.
          lv_wc_html_buf = lv_wc_html_buf && |<span class="bg-white border border-slate-300 rounded-md px-2 py-1 text-xs font-medium text-slate-700 inline-flex items-center gap-1 mr-1 mb-1"><i class="fas fa-user text-slate-400"></i><span>{ lv_clean_name
}</span><span class="bg-emerald-600 text-white text-[9px] px-1.5 py-0.5 rounded-full uppercase tracking-wider font-extrabold ml-1">Duty PIC</span></span>|.
          lv_is_first_pic = abap_false.
        ELSE.
          lv_wc_html_buf = lv_wc_html_buf && |<span class="bg-white border border-slate-300 rounded-md px-2 py-1 text-xs font-medium text-slate-700 inline-flex items-center gap-1 mr-1 mb-1"><i class="fas fa-user text-slate-400"></i><span>{ lv_clean_name
}</span></span>|.
        ENDIF.
      ENDIF.
    ENDLOOP.

    IF lv_cur_arbpl IS NOT INITIAL AND lv_wc_html_buf IS NOT INITIAL.
      CLEAR ls_wc_html.
      ls_wc_html-arbpl = lv_cur_arbpl.
      ls_wc_html-html  = lv_wc_html_buf.
      INSERT ls_wc_html INTO TABLE lt_wc_members_html.
    ENDIF.
  ENDIF.

  TYPES: BEGIN OF ty_afru,
           aufnr TYPE afru-aufnr, pernr TYPE afru-pernr, isdd TYPE afru-isdd, isdz TYPE afru-isdz,
           iedd  TYPE afru-iedd, iedz TYPE afru-iedz,
           ismnw TYPE afru-ismnw, ismnu TYPE afru-ismnu,
           idaur TYPE afru-idaur, idaue TYPE afru-idaue,
         END OF ty_afru.
  DATA: lt_afru TYPE TABLE OF ty_afru, ls_afru TYPE ty_afru.

  TYPES: BEGIN OF ty_wo_agg,
           aufnr TYPE aufnr, start_date TYPE datum, start_time TYPE uzeit,
           end_date TYPE datum, end_time TYPE uzeit,
           total_mnt TYPE f, total_mnt_wo TYPE f,
         END OF ty_wo_agg.
  DATA: lt_wo_agg TYPE HASHED TABLE OF ty_wo_agg WITH UNIQUE KEY aufnr,
        ls_wo_agg TYPE ty_wo_agg.

  IF lt_base_wo[] IS NOT INITIAL.
    SELECT aufnr, pernr, isdd, isdz, iedd, iedz, ismnw, ismnu, idaur, idaue
      FROM afru
      FOR ALL ENTRIES IN @lt_base_wo
      WHERE aufnr = @lt_base_wo-aufnr
        AND stokz = @space
        AND pernr <> @space AND pernr <> '00000000'
      INTO TABLE @lt_afru.
  ENDIF.

  SORT lt_afru BY aufnr isdd ASCENDING isdz ASCENDING.

  LOOP AT lt_afru INTO ls_afru.
    READ TABLE lt_wo_agg ASSIGNING FIELD-SYMBOL(<fs_agg>) WITH TABLE KEY aufnr = ls_afru-aufnr.
    IF sy-subrc <> 0.
      CLEAR ls_wo_agg.
      ls_wo_agg-aufnr = ls_afru-aufnr.
      ls_wo_agg-start_date = ls_afru-isdd. ls_wo_agg-start_time = ls_afru-isdz.
      ls_wo_agg-end_date = ls_afru-iedd. ls_wo_agg-end_time = ls_afru-iedz.
      ls_wo_agg-total_mnt = 0.
      ls_wo_agg-total_mnt_wo = 0.
      INSERT ls_wo_agg INTO TABLE lt_wo_agg ASSIGNING <fs_agg>.
    ELSE.
      IF ls_afru-iedd > <fs_agg>-end_date OR ( ls_afru-iedd = <fs_agg>-end_date AND ls_afru-iedz > <fs_agg>-end_time ).
        <fs_agg>-end_date = ls_afru-iedd.
        <fs_agg>-end_time = ls_afru-iedz.
      ENDIF.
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

  TYPES: BEGIN OF ty_zuser, nik TYPE zuser_maint-nik, nama_karyawan TYPE zuser_maint-nama_karyawan, END OF ty_zuser.
  DATA: lt_zuser TYPE TABLE OF ty_zuser, ls_zuser TYPE ty_zuser.

  IF lt_base_wo[] IS NOT INITIAL.
    SELECT nik, nama_karyawan FROM zuser_maint FOR ALL ENTRIES IN @lt_base_wo WHERE nik = @lt_base_wo-pernr INTO TABLE @lt_zuser.
    SORT lt_zuser BY nik.
  ENDIF.

  DATA: lt_zuser_all TYPE TABLE OF ty_zuser.
  SELECT nik, nama_karyawan FROM zuser_maint INTO TABLE @lt_zuser_all.

  DATA: lv_total_mnt_int TYPE i, lv_jam_int TYPE i, lv_mnt_sisa TYPE i.
  DATA: lv_diff_days TYPE i, lv_diff_secs TYPE i, lv_total_mnt_wo_int TYPE i.

  " FIX PO PRE-FETCH (Hapus GROUP BY & gantikan dengan SORT/DELETE DUPLICATES)
  TYPES: BEGIN OF ty_po_fast,
           aufnr TYPE ebkn-aufnr,
           aedat TYPE ekko-aedat,
         END OF ty_po_fast.
  DATA: lt_po_fast TYPE HASHED TABLE OF ty_po_fast WITH UNIQUE KEY aufnr,
        ls_po_fast TYPE ty_po_fast.

  IF lt_base_wo[] IS NOT INITIAL.
    TYPES: BEGIN OF ty_po_raw,
             aufnr TYPE ebkn-aufnr,
             aedat TYPE ekko-aedat,
           END OF ty_po_raw.
    DATA: lt_po_raw TYPE TABLE OF ty_po_raw,
          ls_po_raw TYPE ty_po_raw.

    SELECT k~aufnr, b~aedat
      FROM ebkn AS k
      INNER JOIN eban AS a ON a~banfn = k~banfn AND a~bnfpo = k~bnfpo
      INNER JOIN ekko AS b ON a~ebeln = b~ebeln
      FOR ALL ENTRIES IN @lt_base_wo
      WHERE k~aufnr = @lt_base_wo-aufnr AND a~ebeln <> @space
      INTO TABLE @lt_po_raw.

    IF lt_po_raw[] IS NOT INITIAL.
      SORT lt_po_raw BY aufnr ASCENDING aedat DESCENDING.
      DELETE ADJACENT DUPLICATES FROM lt_po_raw COMPARING aufnr.

      LOOP AT lt_po_raw INTO ls_po_raw.
        ls_po_fast-aufnr = ls_po_raw-aufnr.
        ls_po_fast-aedat = ls_po_raw-aedat.
        INSERT ls_po_fast INTO TABLE lt_po_fast.
      ENDLOOP.
    ENDIF.
  ENDIF.

  LOOP AT lt_base_wo ASSIGNING <fs_base>.
    CLEAR gs_report.
    gs_report-aufnr = <fs_base>-aufnr.
    SHIFT gs_report-aufnr LEFT DELETING LEADING '0'.
    gs_report-auart = <fs_base>-auart.
    gs_report-ingpr = <fs_base>-ingpr.
    gs_report-ktext = <fs_base>-ktext.

    CLEAR ls_arbpl_map.
    IF <fs_base>-gewrk IS NOT INITIAL.
      READ TABLE lt_arbpl_map INTO ls_arbpl_map WITH TABLE KEY gewrk = <fs_base>-gewrk.
      IF sy-subrc = 0.
        gs_report-arbpl = ls_arbpl_map-arbpl.
        gs_report-gewrk = <fs_base>-gewrk.
      ENDIF.
    ENDIF.

    IF gs_report-auart = 'Z004' AND gs_report-arbpl IS NOT INITIAL.
      READ TABLE lt_wc_members_html INTO DATA(lv_wc_html_str) WITH TABLE KEY arbpl = gs_report-arbpl.
      IF sy-subrc = 0.
        gs_report-wc_members_html = lv_wc_html_str-html.
      ENDIF.
    ENDIF.

    CASE <fs_base>-status_code.
      WHEN 'COMPLETED'. gs_report-status_teks = 'Completed'.
      WHEN 'WAIT_TECO'. gs_report-status_teks = 'Awaiting TECO'.
      WHEN 'HOLD'.      gs_report-status_teks = 'On Hold'.
      WHEN 'PROGRESS'.  gs_report-status_teks = 'In Progress'.
      WHEN OTHERS.      gs_report-status_teks = 'Released'.
    ENDCASE.

    gs_report-nik = <fs_base>-pernr.
    READ TABLE lt_zuser INTO ls_zuser WITH KEY nik = <fs_base>-pernr BINARY SEARCH.
    IF sy-subrc = 0. gs_report-nama_teknisi = ls_zuser-nama_karyawan. ELSE. gs_report-nama_teknisi = gs_report-nik. ENDIF.

    READ TABLE lt_wo_agg INTO ls_wo_agg WITH KEY aufnr = <fs_base>-aufnr.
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
         IF lv_diff_secs > 0.
           lv_total_mnt_wo_int = lv_diff_secs / 60.
         ELSE.
           lv_total_mnt_wo_int = 0.
         ENDIF.
      ELSE.
         lv_total_mnt_wo_int = 0.
      ENDIF.

      lv_total_mnt_int = ls_wo_agg-total_mnt.
      gs_report-durasi_jam = ls_wo_agg-total_mnt / 60.
    ELSE.
      gs_report-start_time = '-'.
      gs_report-end_time = '-'.
      lv_total_mnt_int = 0.
      lv_total_mnt_wo_int = 0.
      gs_report-durasi_jam = 0.
    ENDIF.

    lv_jam_int = lv_total_mnt_int DIV 60.
    lv_mnt_sisa = lv_total_mnt_int MOD 60.
    IF lv_jam_int > 0 AND lv_mnt_sisa > 0.
      gs_report-durasi_teks = |{ lv_jam_int } Hrs { lv_mnt_sisa } Mins|.
    ELSEIF lv_jam_int > 0.
      gs_report-durasi_teks = |{ lv_jam_int } Hrs|.
    ELSEIF lv_mnt_sisa > 0.
      gs_report-durasi_teks = |{ lv_mnt_sisa } Mins|.
    ELSE.
      gs_report-durasi_teks = '0 Mins'.
    ENDIF.

    IF <fs_base>-has_part = 'X'.
      DATA: lv_hold_date TYPE datum, lv_hold_time TYPE uzeit,
            lv_cut_date  TYPE datum, lv_cut_time  TYPE uzeit,
            lv_purch_mnt TYPE i.
      CLEAR: lv_hold_date, lv_hold_time, lv_cut_date, lv_cut_time, lv_purch_mnt.

      READ TABLE lt_afru INTO ls_afru WITH KEY aufnr = <fs_base>-aufnr.
      IF sy-subrc = 0.
        lv_hold_date = ls_afru-iedd.
        lv_hold_time = ls_afru-iedz.
      ENDIF.

      READ TABLE lt_po_fast INTO ls_po_fast WITH TABLE KEY aufnr = <fs_base>-aufnr.
      IF sy-subrc = 0 AND ls_po_fast-aedat IS NOT INITIAL.
        lv_cut_date = ls_po_fast-aedat.
        lv_cut_time = '120000'.
      ELSE.
        lv_cut_date = sy-datum.
        lv_cut_time = sy-uzeit.
      ENDIF.

      IF lv_hold_date IS NOT INITIAL AND lv_hold_date <> '00000000'.
        IF lv_cut_date >= lv_hold_date.
           DATA: lv_purch_days TYPE i, lv_purch_secs TYPE i.
           lv_purch_days = lv_cut_date - lv_hold_date.
           lv_purch_secs = ( lv_purch_days * 86400 ) + lv_cut_time - lv_hold_time.
           IF lv_purch_secs > 0.
             lv_purch_mnt = lv_purch_secs / 60.
           ENDIF.
        ENDIF.
      ENDIF.

      DATA: lv_jam_purch_int TYPE i, lv_mnt_purch_sisa TYPE i.
      gs_report-durasi_purch_jam = lv_purch_mnt / 60.

      lv_jam_purch_int = lv_purch_mnt DIV 60.
      lv_mnt_purch_sisa = lv_purch_mnt MOD 60.

      IF lv_jam_purch_int > 0 AND lv_mnt_purch_sisa > 0.
        gs_report-durasi_purch_teks = |{ lv_jam_purch_int } Hrs { lv_mnt_purch_sisa } Mins|.
      ELSEIF lv_jam_purch_int > 0.
        gs_report-durasi_purch_teks = |{ lv_jam_purch_int } Hrs|.
      ELSEIF lv_mnt_purch_sisa > 0.
        gs_report-durasi_purch_teks = |{ lv_mnt_purch_sisa } Mins|.
      ELSE.
        gs_report-durasi_purch_teks = '0 Mins'.
      ENDIF.

      gv_total_purch_jam = gv_total_purch_jam + gs_report-durasi_purch_jam.
      gv_total_wo_purch = gv_total_wo_purch + 1.
    ELSE.
      gs_report-durasi_purch_teks = '-'.
      gs_report-durasi_purch_jam = 0.
    ENDIF.

    " --- CARI NAMA REQUESTER ---
    DATA: lv_req_name TYPE string,
          lv_search_name TYPE string.

    CLEAR: lv_req_name, lv_search_name.

    IF <fs_base>-qmnum IS NOT INITIAL.
      SELECT SINGLE qmnam FROM qmel WHERE qmnum = @<fs_base>-qmnum INTO @lv_search_name.
      IF sy-subrc = 0 AND lv_search_name IS NOT INITIAL.
        REPLACE FIRST OCCURRENCE OF 'Bpk. ' IN lv_search_name WITH ''.
        REPLACE FIRST OCCURRENCE OF 'Bpk '  IN lv_search_name WITH ''.
        REPLACE FIRST OCCURRENCE OF 'Bapak ' IN lv_search_name WITH ''.
        REPLACE FIRST OCCURRENCE OF 'BPK. ' IN lv_search_name WITH ''.
        REPLACE FIRST OCCURRENCE OF 'BPK '  IN lv_search_name WITH ''.
        CONDENSE lv_search_name.

        LOOP AT lt_zuser_all INTO DATA(ls_zuser_scan) WHERE nama_karyawan CP |{ lv_search_name }*|.
          lv_req_name = ls_zuser_scan-nama_karyawan.
          EXIT.
        ENDLOOP.

        IF lv_req_name IS INITIAL.
          lv_req_name = lv_search_name.
        ENDIF.
      ENDIF.
    ENDIF.

    IF lv_req_name IS INITIAL. lv_req_name = '-'. ENDIF.
    gs_report-nama_requester = lv_req_name.
    gs_report-tplnr = <fs_base>-tplnr.
    gs_report-kanban_area = <fs_base>-kanban_area.
    APPEND gs_report TO gt_report.
    gv_total_jam = gv_total_jam + gs_report-durasi_jam.
  ENDLOOP.

  DATA: lt_report_sorted LIKE gt_report.
  LOOP AT gt_report INTO gs_report WHERE status_teks <> 'Completed'.
    APPEND gs_report TO lt_report_sorted.
  ENDLOOP.
  LOOP AT gt_report INTO gs_report WHERE status_teks = 'Completed'.
    APPEND gs_report TO lt_report_sorted.
  ENDLOOP.
  gt_report = lt_report_sorted.

  IF gv_tab = 'DASHBOARD' OR gv_tab = 'OPERASIONAL'.
    DELETE gt_report WHERE status_teks = 'Completed'.
  ENDIF.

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
  CLEAR: gv_total_cost, gv_total_mat, gv_total_jasa, gv_cost_table_html.

  TYPES: BEGIN OF ty_base_wo_fin,
           aufnr TYPE viaufks-aufnr,
           objnr TYPE viaufks-objnr,
           ktext TYPE viaufks-ktext,
           pernr TYPE zuser_maint-nik,
           erdat TYPE viaufks-erdat,
         END OF ty_base_wo_fin.
  DATA: lt_base_wo_fin TYPE TABLE OF ty_base_wo_fin.

  IF lv_req_mekanik = 'ALL'.
    SELECT a~aufnr, a~objnr, a~ktext, b~pernr, a~erdat
      FROM viaufks AS a
      INNER JOIN afvc AS b ON a~aufpl = b~aufpl
      WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
        AND ( a~auart = 'Z001' OR a~auart = 'Z002' OR a~auart = 'Z004' )
        AND a~equnr <> @space
        AND a~werks IN @lr_werks
        AND b~pernr <> @space AND b~pernr <> '00000000'
      INTO TABLE @lt_base_wo_fin.
  ELSE.
    SELECT a~aufnr, a~objnr, a~ktext, b~pernr, a~erdat
      FROM viaufks AS a
      INNER JOIN afvc AS b ON a~aufpl = b~aufpl
      WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
        AND ( a~auart = 'Z001' OR a~auart = 'Z002' OR a~auart = 'Z004' )
        AND a~equnr <> @space
        AND a~werks IN @lr_werks
        AND b~pernr = @lv_req_mekanik
      INTO TABLE @lt_base_wo_fin.
  ENDIF.

  SORT lt_base_wo_fin BY aufnr ASCENDING.
  DELETE ADJACENT DUPLICATES FROM lt_base_wo_fin COMPARING aufnr.

  IF lt_base_wo_fin[] IS NOT INITIAL.
    TYPES: BEGIN OF ty_coep,
             objnr  TYPE coep-objnr,
             vrgng  TYPE coep-vrgng,
             twaer  TYPE coep-twaer,
             wtgbtr TYPE coep-wtgbtr,
           END OF ty_coep.
    DATA: lt_coep TYPE TABLE OF ty_coep, ls_coep TYPE ty_coep.

    SELECT objnr, vrgng, twaer, wtgbtr
      FROM coep
      FOR ALL ENTRIES IN @lt_base_wo_fin
      WHERE objnr = @lt_base_wo_fin-objnr
        AND wrttp = '04'
      INTO TABLE @lt_coep.

    SORT lt_coep BY objnr.

    TYPES: BEGIN OF ty_zuser_fin, nik TYPE zuser_maint-nik, nama_karyawan TYPE zuser_maint-nama_karyawan, END OF ty_zuser_fin.
    DATA: lt_zuser_fin TYPE TABLE OF ty_zuser_fin, ls_zuser_fin TYPE ty_zuser_fin.
    SELECT nik, nama_karyawan FROM zuser_maint FOR ALL ENTRIES IN @lt_base_wo_fin WHERE nik = @lt_base_wo_fin-pernr INTO TABLE @lt_zuser_fin.
    SORT lt_zuser_fin BY nik.

    TYPES: BEGIN OF ty_afru_fin,
             aufnr TYPE afru-aufnr,
             ismnw TYPE afru-ismnw,
             ismnu TYPE afru-ismnu,
           END OF ty_afru_fin.
    DATA: lt_afru_fin TYPE TABLE OF ty_afru_fin,
          ls_afru_fin TYPE ty_afru_fin.

    SELECT aufnr, ismnw, ismnu FROM afru
      FOR ALL ENTRIES IN @lt_base_wo_fin
      WHERE aufnr = @lt_base_wo_fin-aufnr AND stokz = @space AND pernr <> @space
      INTO TABLE @lt_afru_fin.

    DATA: lv_tot_all TYPE f, lv_tot_mat TYPE f, lv_tot_jasa TYPE f,
          lv_wo_tot TYPE f, lv_wo_mat TYPE f, lv_wo_jasa TYPE f,
          lv_val_idr TYPE f, lv_total_mnt_fin TYPE f.

    DATA: lv_str_wo_tot TYPE string, lv_str_wo_mat TYPE string, lv_str_wo_jasa TYPE string.
    DATA: lv_nama_tek TYPE string, lv_aufnr_clean TYPE string.

    DATA: lv_rate_usd TYPE f VALUE '0.081241',
          lv_kurs_idr TYPE f VALUE 16200,
          lv_rate_idr TYPE f.

    lv_rate_idr = lv_kurs_idr * lv_rate_usd.

    DATA: lv_final_mat  TYPE p DECIMALS 0,
          lv_final_jasa TYPE p DECIMALS 0,
          lv_final_tot  TYPE p DECIMALS 0,
          lv_final_kurs TYPE p DECIMALS 0.
    DATA: lv_str_kurs TYPE string.

    DATA: lv_ktext_fin TYPE string.

    LOOP AT lt_base_wo_fin ASSIGNING FIELD-SYMBOL(<fs_wo_fin>).
      CLEAR: lv_wo_tot, lv_wo_mat, lv_wo_jasa, lv_total_mnt_fin, lv_ktext_fin.

      lv_ktext_fin = <fs_wo_fin>-ktext.
      TRANSLATE lv_ktext_fin TO UPPER CASE.

      IF lv_ktext_fin CS 'TEST' OR lv_ktext_fin CS 'COBA'.
         CLEAR <fs_wo_fin>-aufnr.
         CONTINUE.
      ENDIF.

      LOOP AT lt_coep INTO ls_coep WHERE objnr = <fs_wo_fin>-objnr.
        IF ls_coep-twaer CS 'ID'. lv_val_idr = ls_coep-wtgbtr * 100. ELSE. lv_val_idr = ls_coep-wtgbtr. ENDIF.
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

      gv_cost_table_html = gv_cost_table_html && |<tr class="hover:bg-slate-50 transition-colors">| &&
        |<td class="font-extrabold text-slate-700">#{ lv_aufnr_clean }</td>| &&
        |<td class="text-slate-600 truncate max-w-xs">{ <fs_wo_fin>-ktext }</td>| &&
        |<td class="font-bold text-slate-700">{ lv_nama_tek }</td>| &&
        |<td class="text-slate-500 font-semibold format-rupiah">{ lv_str_kurs }</td>| &&
        |<td class="text-orange-600 font-semibold format-rupiah">{ lv_str_wo_mat }</td>| &&
        |<td class="text-purple-600 font-semibold format-rupiah">{ lv_str_wo_jasa }</td>| &&
        |<td class="text-slate-800 font-extrabold format-rupiah bg-slate-100/50">{ lv_str_wo_tot }</td>| &&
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

ELSEIF gv_tab = 'RELIABILITY'.
  CLEAR: gv_rel_tot_bd, gv_rel_avg_mttr, gv_rel_top_actor, gv_rel_table_html.

  TYPES: BEGIN OF ty_qmel_down,
           qmnum TYPE viqmel-qmnum,
           equnr TYPE viqmel-equnr,
           ausvn TYPE viqmel-ausvn,
           auztv TYPE viqmel-auztv,
           ausbs TYPE viqmel-ausbs,
           auztb TYPE viqmel-auztb,
           qmdat TYPE viqmel-qmdat,
         END OF ty_qmel_down.
  DATA: lt_qmel TYPE TABLE OF ty_qmel_down,
        ls_qmel TYPE ty_qmel_down.

  SELECT qmnum, equnr, ausvn, auztv, ausbs, auztb, qmdat
    FROM viqmel
    WHERE qmdat BETWEEN @lv_sap_start AND @lv_sap_end
      AND equnr <> @space
      AND iwerk IN @lr_werks
    INTO TABLE @lt_qmel.

  TYPES: BEGIN OF ty_rel_agg,
           equnr      TYPE equnr,
           eqktx      TYPE eqkt-eqktx,
           freq       TYPE i,
           total_down TYPE f,
           mttr       TYPE f,
         END OF ty_rel_agg.
  DATA: lt_rel_agg TYPE HASHED TABLE OF ty_rel_agg WITH UNIQUE KEY equnr,
        ls_rel_agg TYPE ty_rel_agg.

  DATA: lv_down_jam       TYPE f,
        lv_total_all_down TYPE f,
        lv_total_insiden  TYPE i,
        lv_start_date_rel TYPE datum,
        lv_start_time_rel TYPE uzeit,
        lv_end_date_rel   TYPE datum,
        lv_end_time_rel   TYPE uzeit,
        lv_diff_days_rel TYPE i,
        lv_diff_secs_rel TYPE i.

  LOOP AT lt_qmel INTO ls_qmel.
    CLEAR: lv_diff_days_rel, lv_diff_secs_rel, lv_down_jam.

    IF ls_qmel-ausvn IS INITIAL OR ls_qmel-ausvn = '00000000'.
      lv_start_date_rel = ls_qmel-qmdat.
      lv_start_time_rel = '000000'.
    ELSE.
      lv_start_date_rel = ls_qmel-ausvn.
      lv_start_time_rel = ls_qmel-auztv.
    ENDIF.

    IF ls_qmel-ausbs IS INITIAL OR ls_qmel-ausbs = '00000000'.
      lv_end_date_rel = sy-datum.
      lv_end_time_rel = sy-uzeit.
    ELSE.
      lv_end_date_rel = ls_qmel-ausbs.
      lv_end_time_rel = ls_qmel-auztb.
    ENDIF.

    lv_diff_days_rel = lv_end_date_rel - lv_start_date_rel.
    lv_diff_secs_rel = ( lv_diff_days_rel * 86400 ) + lv_end_time_rel - lv_start_time_rel.

    IF lv_diff_secs_rel > 0.
      lv_down_jam = lv_diff_secs_rel / 3600.
    ELSE.
      lv_down_jam = 2.
    ENDIF.

    READ TABLE lt_rel_agg ASSIGNING FIELD-SYMBOL(<fs_rel>) WITH TABLE KEY equnr = ls_qmel-equnr.
    IF sy-subrc <> 0.
      CLEAR ls_rel_agg.
      ls_rel_agg-equnr      = ls_qmel-equnr.
      ls_rel_agg-freq       = 1.
      ls_rel_agg-total_down = lv_down_jam.
      INSERT ls_rel_agg INTO TABLE lt_rel_agg ASSIGNING <fs_rel>.
    ELSE.
      <fs_rel>-freq       = <fs_rel>-freq + 1.
      <fs_rel>-total_down = <fs_rel>-total_down + lv_down_jam.
    ENDIF.

    lv_total_all_down = lv_total_all_down + lv_down_jam.
    lv_total_insiden  = lv_total_insiden + 1.
  ENDLOOP.

  IF lt_rel_agg[] IS NOT INITIAL.
    TYPES: BEGIN OF ty_eqkt_rel,
             equnr TYPE eqkt-equnr,
             eqktx TYPE eqkt-eqktx,
           END OF ty_eqkt_rel.
    DATA: lt_eqkt_rel TYPE HASHED TABLE OF ty_eqkt_rel WITH UNIQUE KEY equnr,
          ls_eqkt_rel TYPE ty_eqkt_rel.

    SELECT equnr, eqktx FROM eqkt
      FOR ALL ENTRIES IN @lt_rel_agg
      WHERE equnr = @lt_rel_agg-equnr AND spras = @sy-langu
      INTO TABLE @DATA(lt_eqkt_raw).

    LOOP AT lt_eqkt_raw INTO DATA(ls_er).
      ls_eqkt_rel-equnr = ls_er-equnr.
      ls_eqkt_rel-eqktx = ls_er-eqktx.
      INSERT ls_eqkt_rel INTO TABLE lt_eqkt_rel.
    ENDLOOP.
  ENDIF.

  DATA: lt_rel_final TYPE STANDARD TABLE OF ty_rel_agg.
  LOOP AT lt_rel_agg ASSIGNING <fs_rel>.
    READ TABLE lt_eqkt_rel INTO ls_eqkt_rel WITH TABLE KEY equnr = <fs_rel>-equnr.
    IF sy-subrc = 0 AND ls_eqkt_rel-eqktx IS NOT INITIAL.
      <fs_rel>-eqktx = ls_eqkt_rel-eqktx.
    ELSE.
      <fs_rel>-eqktx = 'No Asset Name'.
    ENDIF.
    <fs_rel>-mttr = <fs_rel>-total_down / <fs_rel>-freq.
    APPEND <fs_rel> TO lt_rel_final.
  ENDLOOP.

  SORT lt_rel_final BY freq DESCENDING total_down DESCENDING.

  DATA: lv_loop_idx TYPE i VALUE 0,
        lv_clean_eq TYPE string,
        lv_str_freq TYPE string,
        lv_str_down TYPE string,
        lv_str_mttr TYPE string,
        lv_js_name  TYPE string.

  gv_rel_tot_bd = |{ lv_total_insiden }|.

  IF lv_total_insiden > 0.
    DATA: lv_avg_f TYPE f.
    lv_avg_f = lv_total_all_down / lv_total_insiden.
    DATA: lv_avg_p TYPE p DECIMALS 1. lv_avg_p = lv_avg_f.
    gv_rel_avg_mttr = |{ lv_avg_p }|.
  ELSE.
    gv_rel_avg_mttr = '0.0'.
    gv_rel_top_actor = 'Safe'.
  ENDIF.

  LOOP AT lt_rel_final INTO ls_rel_agg.
    lv_clean_eq = ls_rel_agg-equnr. SHIFT lv_clean_eq LEFT DELETING LEADING '0'.

    lv_js_name = ls_rel_agg-eqktx.
    TRANSLATE lv_js_name TO LOWER CASE.
    IF lv_js_name CS 'router' OR lv_js_name CS 'sawing' OR lv_js_name CS 'planing'.
      CONTINUE.
    ENDIF.

    lv_loop_idx = lv_loop_idx + 1.
    IF lv_loop_idx = 1.
      gv_rel_top_actor = ls_rel_agg-eqktx.
    ENDIF.

    lv_str_freq = |{ ls_rel_agg-freq }|.

    DATA: lv_down_p TYPE p DECIMALS 1, lv_mttr_p TYPE p DECIMALS 1.
    lv_down_p = ls_rel_agg-total_down.
    lv_mttr_p = ls_rel_agg-mttr.
    lv_str_down = |{ lv_down_p }|.
    lv_str_mttr = |{ lv_mttr_p }|.

    gv_rel_table_html = gv_rel_table_html && |<tr class="hover:bg-slate-50 transition-colors">| &&
        |<td class="font-bold text-slate-700">{ lv_clean_eq }</td>| &&
        |<td class="text-slate-600 truncate max-w-xs">{ ls_rel_agg-eqktx }</td>| &&
        |<td class="text-center font-extrabold text-rose-500">{ lv_str_freq }</td>| &&
        |<td class="text-center font-semibold text-slate-500">{ lv_str_down }</td>| &&
        |<td class="text-center font-extrabold text-indigo-700 bg-indigo-50/50">{ lv_str_mttr }</td>| &&
        |</tr>|.

    IF lv_loop_idx <= 10.
      lv_js_name = ls_rel_agg-eqktx.
      REPLACE ALL OCCURRENCES OF `'` IN lv_js_name WITH ` `.
      REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN lv_js_name WITH ` `.
      REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_js_name WITH ` `.
      CONDENSE lv_js_name.

      IF gv_rel_chart_lbl IS INITIAL.
        gv_rel_chart_lbl = |'{ lv_js_name }'|.
        gv_rel_chart_dat = lv_str_freq.
      ELSE.
        gv_rel_chart_lbl = gv_rel_chart_lbl && |, '{ lv_js_name }'|.
        gv_rel_chart_dat = gv_rel_chart_dat && |, { lv_str_freq }|.
      ENDIF.
    ENDIF.
  ENDLOOP.

  IF gv_rel_chart_lbl IS NOT INITIAL.
    gv_rel_chart_lbl = |[ { gv_rel_chart_lbl } ]|.
    gv_rel_chart_dat = |[ { gv_rel_chart_dat } ]|.
  ENDIF.

  " CATEGORY SECTION
  CLEAR: gv_kat_table_html, gv_kat_tot_insiden.

  TYPES: BEGIN OF ty_kat_base,
           aufnr TYPE viaufks-aufnr,
           ingpr TYPE viaufks-ingpr,
           objnr TYPE viaufks-objnr,
         END OF ty_kat_base.
  DATA: lt_kat_wo TYPE TABLE OF ty_kat_base.

  SELECT a~aufnr, a~ingpr, a~objnr
    FROM viaufks AS a
    WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
      AND a~auart = 'Z001'
      AND a~equnr <> @space
      AND a~werks IN @lr_werks
    INTO TABLE @lt_kat_wo.

  TYPES: BEGIN OF ty_kat_agg,
           ingpr    TYPE ingrp,
           kategori TYPE string,
           total    TYPE i,
           selesai  TYPE i,
           proses   TYPE i,
         END OF ty_kat_agg.
  DATA: lt_kat_agg TYPE TABLE OF ty_kat_agg,
        ls_kat_agg TYPE ty_kat_agg.

  IF lt_kat_wo[] IS NOT INITIAL.
    SELECT objnr, stat FROM jest
      FOR ALL ENTRIES IN @lt_kat_wo
      WHERE objnr = @lt_kat_wo-objnr AND stat = 'I0045' AND inact = @space
      INTO TABLE @DATA(lt_kat_teco).
    SORT lt_kat_teco BY objnr.
  ENDIF.

  LOOP AT lt_kat_wo ASSIGNING FIELD-SYMBOL(<fs_kat>).
    CLEAR ls_kat_agg.
    ls_kat_agg-ingpr = <fs_kat>-ingpr.

    CASE <fs_kat>-ingpr.
      WHEN '11' OR '21' OR '31'. ls_kat_agg-kategori = 'Airmatic Breakdown'.
      WHEN '12' OR '22' OR '32'. ls_kat_agg-kategori = 'Electrical Breakdown'.
      WHEN '13' OR '23' OR '33'. ls_kat_agg-kategori = 'Mechanic Breakdown'.
      WHEN '14' OR '24' OR '34'. ls_kat_agg-kategori = 'Electronic Breakdown'.
      WHEN '15' OR '25' OR '35'. ls_kat_agg-kategori = 'Electrometer Breakdown'.
      WHEN OTHERS.               ls_kat_agg-kategori = 'Others'.
    ENDCASE.

    READ TABLE lt_kat_teco TRANSPORTING NO FIELDS WITH KEY objnr = <fs_kat>-objnr BINARY SEARCH.
    DATA(lv_is_kat_teco) = xsdbool( sy-subrc = 0 ).

    READ TABLE lt_kat_agg ASSIGNING FIELD-SYMBOL(<fs_agg_kat>) WITH KEY kategori = ls_kat_agg-kategori.
    IF sy-subrc <> 0.
      ls_kat_agg-total = 1.
      IF lv_is_kat_teco = abap_true. ls_kat_agg-selesai = 1. ELSE. ls_kat_agg-proses = 1. ENDIF.
      APPEND ls_kat_agg TO lt_kat_agg.
    ELSE.
      <fs_agg_kat>-total = <fs_agg_kat>-total + 1.
      IF lv_is_kat_teco = abap_true. <fs_agg_kat>-selesai = <fs_agg_kat>-selesai + 1. ELSE. <fs_agg_kat>-proses = <fs_agg_kat>-proses + 1. ENDIF.
    ENDIF.

    gv_kat_tot_insiden = gv_kat_tot_insiden + 1.
  ENDLOOP.

  SORT lt_kat_agg BY total DESCENDING.

  LOOP AT lt_kat_agg INTO ls_kat_agg.
    DATA: lv_link_kat TYPE string.
    lv_link_kat = ls_kat_agg-kategori.
    REPLACE ALL OCCURRENCES OF ` ` IN lv_link_kat WITH `%20`.

    gv_kat_table_html = gv_kat_table_html && |<tr class="hover:bg-slate-50 transition-colors">| &&
      |<td class="font-extrabold text-slate-700">| &&
      |  <a href="viewer.htm?tab=DASHBOARD&search={ lv_link_kat }" class="text-slate-700 hover:text-blue-600 transition-colors block w-full"><i class="fas fa-external-link-square-alt mr-1.5 text-blue-400"></i> { ls_kat_agg-kategori }</a>| &&
      |</td>| &&
      |<td class="text-center font-bold text-slate-600">| &&
      |  <a href="viewer.htm?tab=DASHBOARD&search={ lv_link_kat }" class="hover:text-blue-600 hover:underline block w-full">{ ls_kat_agg-total }</a>| &&
      |</td>| &&
      |<td class="text-center font-bold text-emerald-600">| &&
      |  <a href="viewer.htm?tab=DASHBOARD&search={ lv_link_kat }" class="hover:text-emerald-800 hover:underline block w-full">{ ls_kat_agg-selesai }</a>| &&
      |</td>| &&
      |<td class="text-center font-bold text-blue-600">| &&
      |  <a href="viewer.htm?tab=DASHBOARD&search={ lv_link_kat }" class="hover:text-blue-800 hover:underline block w-full">{ ls_kat_agg-proses }</a>| &&
      |</tr>|.

    IF gv_kat_chart_lbl IS INITIAL.
      gv_kat_chart_lbl = |'{ ls_kat_agg-kategori }'|.
      gv_kat_chart_dat = |{ ls_kat_agg-total }|.
    ELSE.
      gv_kat_chart_lbl = gv_kat_chart_lbl && |, '{ ls_kat_agg-kategori }'|.
      gv_kat_chart_dat = gv_kat_chart_dat && |, { ls_kat_agg-total }|.
    ENDIF.
  ENDLOOP.

  IF gv_kat_chart_lbl IS NOT INITIAL.
    gv_kat_chart_lbl = |[ { gv_kat_chart_lbl } ]|.
    gv_kat_chart_dat = |[ { gv_kat_chart_dat } ]|.
  ENDIF.

ELSEIF gv_tab = 'PROCEDURE'.
  CLEAR: gv_pm_total_proc, gv_pm_active_proc, gv_pm_total_wo,
         gv_pm_compliance_pct, gv_pm_overdue_count,
         gv_pm_table_html, gv_pm_overdue_table_html.

  TYPES: BEGIN OF ty_pm_proc,
           proc_id   TYPE zpm_proc_hdr-proc_id,
           proc_name TYPE zpm_proc_hdr-proc_name,
           asset_id  TYPE zpm_proc_hdr-asset_id,
           proc_type TYPE zpm_proc_hdr-proc_type,
           frequency TYPE zpm_proc_hdr-frequency,
           status    TYPE zpm_proc_hdr-status,
           plant     TYPE zpm_proc_hdr-plant,
           eqktx     TYPE eqkt-eqktx,
         END OF ty_pm_proc.
  DATA: lt_pm_proc TYPE TABLE OF ty_pm_proc,
        ls_pm_proc TYPE ty_pm_proc.

  SELECT proc_id, proc_name, asset_id, proc_type, frequency, status, plant
    FROM zpm_proc_hdr
    WHERE plant IN @lr_werks
    INTO TABLE @lt_pm_proc.

  gv_pm_total_proc = lines( lt_pm_proc ).

  IF lt_pm_proc[] IS NOT INITIAL.
    TYPES: BEGIN OF ty_pm_eqkt, equnr TYPE eqkt-equnr, eqktx TYPE eqkt-eqktx, END OF ty_pm_eqkt.
    DATA: lt_pm_eqkt TYPE HASHED TABLE OF ty_pm_eqkt WITH UNIQUE KEY equnr,
          ls_pm_eqkt TYPE ty_pm_eqkt.

    SELECT equnr, eqktx FROM eqkt
      FOR ALL ENTRIES IN @lt_pm_proc
      WHERE equnr = @lt_pm_proc-asset_id AND spras = @sy-langu
      INTO TABLE @DATA(lt_pmeq_raw).

    LOOP AT lt_pmeq_raw INTO DATA(ls_pmeq).
      ls_pm_eqkt-equnr = ls_pmeq-equnr.
      ls_pm_eqkt-eqktx = ls_pmeq-eqktx.
      INSERT ls_pm_eqkt INTO TABLE lt_pm_eqkt.
    ENDLOOP.

    LOOP AT lt_pm_proc ASSIGNING FIELD-SYMBOL(<fs_pm>).
      READ TABLE lt_pm_eqkt INTO ls_pm_eqkt WITH TABLE KEY equnr = <fs_pm>-asset_id.
      IF sy-subrc = 0. <fs_pm>-eqktx = ls_pm_eqkt-eqktx. ELSE. <fs_pm>-eqktx = '-'. ENDIF.
    ENDLOOP.
  ENDIF.

  DATA: lt_pm_map TYPE SORTED TABLE OF zpm_wo_map WITH UNIQUE KEY aufnr.
  SELECT * FROM zpm_wo_map INTO TABLE @lt_pm_map.
  gv_pm_total_wo = lines( lt_pm_map ).

  LOOP AT lt_pm_proc INTO ls_pm_proc.
    IF ls_pm_proc-status = 'ACTIVE' OR ls_pm_proc-status IS INITIAL.
      gv_pm_active_proc = gv_pm_active_proc + 1.
    ENDIF.
  ENDLOOP.

  DATA: lv_proc_asset TYPE string, lv_js_proc TYPE string, lv_map_count TYPE i.
  LOOP AT lt_pm_proc INTO ls_pm_proc.
    lv_proc_asset = ls_pm_proc-asset_id. SHIFT lv_proc_asset LEFT DELETING LEADING '0'.

    lv_map_count = 0.
    LOOP AT lt_pm_map TRANSPORTING NO FIELDS WHERE proc_id = ls_pm_proc-proc_id.
      lv_map_count = lv_map_count + 1.
    ENDLOOP.

    DATA: lv_status_badge TYPE string.
    IF ls_pm_proc-status = 'ACTIVE' OR ls_pm_proc-status IS INITIAL.
      lv_status_badge = '<span class="px-1.5 py-0.5 rounded text-[9px] font-bold bg-emerald-50 text-emerald-600 border border-emerald-200">Active</span>'.
    ELSE.
      lv_status_badge = '<span class="px-1.5 py-0.5 rounded text-[9px] font-bold bg-slate-100 text-slate-500 border border-slate-200">Inactive</span>'.
    ENDIF.

    gv_pm_table_html = gv_pm_table_html &&
      |<tr class="hover:bg-slate-50 transition-colors">| &&
      |<td class="font-bold text-slate-700">{ ls_pm_proc-proc_id }</td>| &&
      |<td class="text-slate-600 truncate max-w-xs">{ ls_pm_proc-proc_name }</td>| &&
      |<td class="text-slate-500">{ lv_proc_asset }</td>| &&
      |<td class="text-slate-500 truncate max-w-[120px]">{ ls_pm_proc-eqktx }</td>| &&
      |<td class="text-center">{ lv_status_badge }</td>| &&
      |<td class="text-center font-bold text-slate-600">{ ls_pm_proc-frequency }</td>| &&
      |<td class="text-center font-extrabold text-blue-600">{ lv_map_count }</td>| &&
      |</tr>|.

    lv_js_proc = ls_pm_proc-frequency.
    IF lv_js_proc IS INITIAL. lv_js_proc = 'Unknown'. ENDIF.
    REPLACE ALL OCCURRENCES OF `'` IN lv_js_proc WITH ` `.
    CONDENSE lv_js_proc.

    IF gv_pm_chart_lbl IS INITIAL.
      gv_pm_chart_lbl = |'{ lv_js_proc }'|.
      gv_pm_chart_dat = '1'.
    ELSEIF NOT gv_pm_chart_lbl CS |'{ lv_js_proc }'|.
      gv_pm_chart_lbl = gv_pm_chart_lbl && |, '{ lv_js_proc }'|.
      gv_pm_chart_dat = gv_pm_chart_dat && |, 1|.
    ENDIF.
  ENDLOOP.

  IF gv_pm_chart_lbl IS NOT INITIAL.
    gv_pm_chart_lbl = |[ { gv_pm_chart_lbl } ]|.
    gv_pm_chart_dat = |[ { gv_pm_chart_dat } ]|.
  ENDIF.

  IF gv_pm_total_wo > 0.
    DATA: lv_total_all_tasks TYPE i, lv_total_filled TYPE i.

    LOOP AT lt_pm_map INTO DATA(ls_map_entry).
      DATA: lv_cnt_dtl TYPE i, lv_cnt_ans TYPE i.
      SELECT COUNT( * ) FROM zpm_proc_dtl WHERE proc_id = @ls_map_entry-proc_id INTO @lv_cnt_dtl.
      SELECT COUNT( * ) FROM zpm_proc_ans WHERE aufnr = @ls_map_entry-aufnr AND proc_id = @ls_map_entry-proc_id AND answer IS NOT INITIAL INTO @lv_cnt_ans.

      lv_total_all_tasks = lv_total_all_tasks + lv_cnt_dtl.
      lv_total_filled = lv_total_filled + lv_cnt_ans.
    ENDLOOP.

    IF lv_total_all_tasks > 0.
      DATA: lv_comply_pct TYPE p DECIMALS 1.
      lv_comply_pct = ( lv_total_filled * 100 ) / lv_total_all_tasks.
      gv_pm_compliance_pct = |{ lv_comply_pct }%|.
    ELSE.
      gv_pm_compliance_pct = 'N/A'.
    ENDIF.
  ELSE.
    gv_pm_compliance_pct = 'N/A'.
  ENDIF.

  gv_pm_overdue_count = 0.
  DATA: lv_last_wo_date TYPE datum.
  LOOP AT lt_pm_proc INTO ls_pm_proc WHERE ( status = 'ACTIVE' OR status IS INITIAL ).
    CLEAR lv_last_wo_date.
    SELECT a~erdat FROM viaufks AS a
      INNER JOIN zpm_wo_map AS m ON m~aufnr = a~aufnr
      WHERE m~proc_id = @ls_pm_proc-proc_id
      ORDER BY a~erdat DESCENDING
      INTO @lv_last_wo_date UP TO 1 ROWS.
    ENDSELECT.

    IF lv_last_wo_date IS INITIAL OR lv_last_wo_date = '00000000'.
      gv_pm_overdue_count = gv_pm_overdue_count + 1.
    ELSE.
      DATA: lv_days_gap TYPE i.
      lv_days_gap = sy-datum - lv_last_wo_date.

      IF ls_pm_proc-frequency CS 'Daily' OR ls_pm_proc-frequency CS 'Harian'.
        IF lv_days_gap > 2. gv_pm_overdue_count = gv_pm_overdue_count + 1. ENDIF.
      ELSEIF ls_pm_proc-frequency CS 'Weekly' OR ls_pm_proc-frequency CS 'Mingguan'.
        IF lv_days_gap > 10. gv_pm_overdue_count = gv_pm_overdue_count + 1. ENDIF.
      ELSEIF ls_pm_proc-frequency CS 'Monthly' OR ls_pm_proc-frequency CS 'Bulanan'.
        IF lv_days_gap > 35. gv_pm_overdue_count = gv_pm_overdue_count + 1. ENDIF.
      ENDIF.
    ENDIF.

    IF gv_pm_overdue_count > 0 AND gv_pm_overdue_count <= 20.
      DATA: lv_od_asset TYPE string, lv_od_days TYPE string, lv_od_date TYPE string.
      lv_od_asset = ls_pm_proc-asset_id. SHIFT lv_od_asset LEFT DELETING LEADING '0'.

      IF lv_last_wo_date IS INITIAL OR lv_last_wo_date = '00000000'.
        lv_od_days = 'Never'.
        lv_od_date = '-'.
      ELSE.
        lv_days_gap = sy-datum - lv_last_wo_date.
        lv_od_days = |{ lv_days_gap } days|.
        lv_od_date = |{ lv_last_wo_date+6(2) }.{ lv_last_wo_date+4(2) }.{ lv_last_wo_date(4) }|.
      ENDIF.

      gv_pm_overdue_table_html = gv_pm_overdue_table_html &&
        |<tr class="hover:bg-rose-50 transition-colors">| &&
        |<td class="font-bold text-slate-700">{ ls_pm_proc-proc_id }</td>| &&
        |<td class="text-slate-600 truncate max-w-xs">{ ls_pm_proc-proc_name }</td>| &&
        |<td class="text-slate-500">{ lv_od_asset }</td>| &&
        |<td class="text-slate-500 truncate max-w-[120px]">{ ls_pm_proc-eqktx }</td>| &&
        |<td class="text-center font-bold text-slate-600">{ ls_pm_proc-frequency }</td>| &&
        |<td class="text-center font-semibold text-slate-400">{ lv_od_date }</td>| &&
        |<td class="text-center font-extrabold text-rose-500">{ lv_od_days }</td>| &&
        |</tr>|.
    ENDIF.
  ENDLOOP.

ELSEIF gv_tab = 'PERFORMANCE'.
  CLEAR: gv_perf_table_html, gv_perf_total_tek.

  TYPES: BEGIN OF ty_perf_tek,
           nik TYPE zuser_maint-nik,
           nama TYPE zuser_maint-nama_karyawan,
           total_wo TYPE i,
           completed_wo TYPE i,
           total_mnt TYPE f,
         END OF ty_perf_tek.
  DATA: lt_perf_tek TYPE HASHED TABLE OF ty_perf_tek WITH UNIQUE KEY nik,
        ls_perf_tek TYPE ty_perf_tek.

  TYPES: BEGIN OF ty_perf_wo,
           aufnr TYPE viaufks-aufnr,
           pernr TYPE zuser_maint-nik,
           objnr TYPE viaufks-objnr,
           auart TYPE viaufks-auart,
           ktext TYPE viaufks-ktext,
         END OF ty_perf_wo.
  DATA: lt_perf_wo TYPE TABLE OF ty_perf_wo.

  IF lv_req_mekanik = 'ALL'.
    SELECT a~aufnr, b~pernr, a~objnr, a~auart, a~ktext
      FROM viaufks AS a
      INNER JOIN afvc AS b ON a~aufpl = b~aufpl
      WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
        AND ( a~auart = 'Z001' OR a~auart = 'Z002' OR a~auart = 'Z004' )
        AND a~equnr <> @space
        AND a~werks IN @lr_werks
        AND b~pernr <> @space AND b~pernr <> '00000000'
      INTO TABLE @lt_perf_wo.
  ELSE.
    SELECT a~aufnr, b~pernr, a~objnr, a~auart, a~ktext
      FROM viaufks AS a
      INNER JOIN afvc AS b ON a~aufpl = b~aufpl
      WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
        AND ( a~auart = 'Z001' OR a~auart = 'Z002' OR a~auart = 'Z004' )
        AND a~equnr <> @space
        AND a~werks IN @lr_werks
        AND b~pernr = @lv_req_mekanik
      INTO TABLE @lt_perf_wo.
  ENDIF.

  SORT lt_perf_wo BY aufnr.
  DELETE ADJACENT DUPLICATES FROM lt_perf_wo COMPARING aufnr.

  IF lt_perf_wo[] IS NOT INITIAL.
    TYPES: BEGIN OF ty_perf_afru,
             aufnr TYPE afru-aufnr,
             ismnw TYPE afru-ismnw,
             ismnu TYPE afru-ismnu,
           END OF ty_perf_afru.
    DATA: lt_perf_afru TYPE TABLE OF ty_perf_afru,
          ls_perf_afru TYPE ty_perf_afru.

    SELECT aufnr, ismnw, ismnu FROM afru
      FOR ALL ENTRIES IN @lt_perf_wo
      WHERE aufnr = @lt_perf_wo-aufnr AND stokz = @space
      INTO TABLE @lt_perf_afru.

    TYPES: BEGIN OF ty_perf_user,
             nik TYPE zuser_maint-nik,
             nama TYPE zuser_maint-nama_karyawan,
           END OF ty_perf_user.
    DATA: lt_perf_user TYPE TABLE OF ty_perf_user.
    SELECT nik, nama_karyawan FROM zuser_maint
      FOR ALL ENTRIES IN @lt_perf_wo
      WHERE nik = @lt_perf_wo-pernr
      INTO TABLE @lt_perf_user.
    SORT lt_perf_user BY nik.

    SELECT objnr, stat FROM jest
      FOR ALL ENTRIES IN @lt_perf_wo
      WHERE objnr = @lt_perf_wo-objnr AND stat = 'I0045' AND inact = @space
      INTO TABLE @DATA(lt_perf_teco).
    SORT lt_perf_teco BY objnr.

    DATA: lv_perf_mnt TYPE f.

    LOOP AT lt_perf_wo ASSIGNING FIELD-SYMBOL(<fs_pwo>).
      CLEAR: lv_perf_mnt.

      READ TABLE lt_perf_tek ASSIGNING FIELD-SYMBOL(<fs_ptek>) WITH TABLE KEY nik = <fs_pwo>-pernr.
      IF sy-subrc <> 0.
        CLEAR ls_perf_tek.
        ls_perf_tek-nik = <fs_pwo>-pernr.
        READ TABLE lt_perf_user INTO DATA(ls_pu) WITH KEY nik = <fs_pwo>-pernr BINARY SEARCH.
        IF sy-subrc = 0. ls_perf_tek-nama = ls_pu-nama. ELSE. ls_perf_tek-nama = <fs_pwo>-pernr. ENDIF.
        ls_perf_tek-total_wo = 1.
        ls_perf_tek-total_mnt = 0.
        INSERT ls_perf_tek INTO TABLE lt_perf_tek ASSIGNING <fs_ptek>.
      ELSE.
        <fs_ptek>-total_wo = <fs_ptek>-total_wo + 1.
      ENDIF.

      READ TABLE lt_perf_teco TRANSPORTING NO FIELDS WITH KEY objnr = <fs_pwo>-objnr BINARY SEARCH.
      IF sy-subrc = 0.
        <fs_ptek>-completed_wo = <fs_ptek>-completed_wo + 1.
      ENDIF.

      LOOP AT lt_perf_afru INTO ls_perf_afru WHERE aufnr = <fs_pwo>-aufnr.
        IF ls_perf_afru-ismnu = 'MIN'. lv_perf_mnt = ls_perf_afru-ismnw.
        ELSEIF ls_perf_afru-ismnu = 'HR' OR ls_perf_afru-ismnu = 'H'. lv_perf_mnt = ls_perf_afru-ismnw * 60.
        ELSE. lv_perf_mnt = ls_perf_afru-ismnw. ENDIF.
        <fs_ptek>-total_mnt = <fs_ptek>-total_mnt + lv_perf_mnt.
      ENDLOOP.
    ENDLOOP.
  ENDIF.

  gv_perf_total_tek = lines( lt_perf_tek ).

  DATA: lt_perf_sorted TYPE STANDARD TABLE OF ty_perf_tek.
  LOOP AT lt_perf_tek ASSIGNING <fs_ptek>.
    APPEND <fs_ptek> TO lt_perf_sorted.
  ENDLOOP.
  SORT lt_perf_sorted BY total_wo DESCENDING total_mnt ASCENDING.

  DATA: lv_perf_rank TYPE i,
        lv_perf_dur TYPE p DECIMALS 1,
        lv_perf_pct TYPE p DECIMALS 1,
        lv_perf_js TYPE string.

  LOOP AT lt_perf_sorted INTO ls_perf_tek.
    lv_perf_rank = lv_perf_rank + 1.

    IF ls_perf_tek-total_wo > 0.
      lv_perf_dur = ( ls_perf_tek-total_mnt / 60 ) / ls_perf_tek-total_wo.
    ELSE.
      lv_perf_dur = 0.
    ENDIF.

    IF ls_perf_tek-total_wo > 0.
      lv_perf_pct = ( ls_perf_tek-completed_wo * 100 ) / ls_perf_tek-total_wo.
    ELSE.
      lv_perf_pct = 0.
    ENDIF.

    DATA: lv_rank_badge TYPE string.
    IF lv_perf_rank = 1.
      lv_rank_badge = '<span class="inline-flex items-center justify-center w-5 h-5 rounded-full bg-amber-400 text-white text-[9px] font-extrabold shadow-sm">1</span>'.
    ELSEIF lv_perf_rank = 2.
      lv_rank_badge = '<span class="inline-flex items-center justify-center w-5 h-5 rounded-full bg-slate-300 text-white text-[9px] font-extrabold shadow-sm">2</span>'.
    ELSEIF lv_perf_rank = 3.
      lv_rank_badge = '<span class="inline-flex items-center justify-center w-5 h-5 rounded-full bg-orange-400 text-white text-[9px] font-extrabold shadow-sm">3</span>'.
    ELSE.
      lv_rank_badge = |<span class="text-slate-400 font-bold text-xs">{ lv_perf_rank }</span>|.
    ENDIF.

    DATA: lv_perf_total_hrs TYPE p DECIMALS 1.
    lv_perf_total_hrs = ls_perf_tek-total_mnt / 60.

    gv_perf_table_html = gv_perf_table_html &&
      |<tr class="hover:bg-slate-50 transition-colors">| &&
      |<td class="text-center">{ lv_rank_badge }</td>| &&
      |<td class="font-bold text-slate-700">{ ls_perf_tek-nama }</td>| &&
      |<td class="text-center font-extrabold text-blue-600">{ ls_perf_tek-completed_wo }</td>| &&
      |<td class="text-center font-bold text-emerald-600">{ lv_perf_total_hrs }</td>| &&
      |<td class="text-center font-extrabold text-indigo-700 bg-indigo-50/50">{ lv_perf_dur }</td>| &&
      |</tr>|.

    IF lv_perf_rank <= 10.
      lv_perf_js = ls_perf_tek-nama.
      REPLACE ALL OCCURRENCES OF `'` IN lv_perf_js WITH ` `.
      CONDENSE lv_perf_js.

      IF gv_perf_chart_lbl IS INITIAL.
        gv_perf_chart_lbl = |'{ lv_perf_js }'|.
        gv_perf_chart_dat = |{ ls_perf_tek-total_wo }|.
        gv_perf_dur_chart_dat = |{ lv_perf_dur }|.
      ELSE.
        gv_perf_chart_lbl = gv_perf_chart_lbl && |, '{ lv_perf_js }'|.
        gv_perf_chart_dat = gv_perf_chart_dat && |, { ls_perf_tek-total_wo }|.
        gv_perf_dur_chart_dat = gv_perf_dur_chart_dat && |, { lv_perf_dur }|.
      ENDIF.
    ENDIF.
  ENDLOOP.

  IF gv_perf_chart_lbl IS NOT INITIAL.
    gv_perf_chart_lbl = |[ { gv_perf_chart_lbl } ]|.
    gv_perf_chart_dat = |[ { gv_perf_chart_dat } ]|.
    gv_perf_dur_chart_dat = |[ { gv_perf_dur_chart_dat } ]|.
  ENDIF.

  TYPES: BEGIN OF ty_trend,
           year  TYPE i,
           month TYPE i,
           count TYPE i,
         END OF ty_trend.
  DATA: lt_trend TYPE HASHED TABLE OF ty_trend WITH UNIQUE KEY year month,
        ls_trend TYPE ty_trend.

  DATA: lv_trend_year TYPE i, lv_trend_month TYPE i.
  SELECT qmdat FROM viqmel
    WHERE qmdat BETWEEN @lv_sap_start AND @lv_sap_end
      AND equnr <> @space
      AND iwerk IN @lr_werks
    INTO TABLE @DATA(lt_trend_dates).

  LOOP AT lt_trend_dates ASSIGNING FIELD-SYMBOL(<fs_td>).
    lv_trend_year = <fs_td>-qmdat(4).
    lv_trend_month = <fs_td>-qmdat+4(2).

    READ TABLE lt_trend ASSIGNING FIELD-SYMBOL(<fs_tr>) WITH TABLE KEY year = lv_trend_year month = lv_trend_month.
    IF sy-subrc <> 0.
      CLEAR ls_trend.
      ls_trend-year = lv_trend_year.
      ls_trend-month = lv_trend_month.
      ls_trend-count = 1.
      INSERT ls_trend INTO TABLE lt_trend ASSIGNING <fs_tr>.
    ELSE.
      <fs_tr>-count = <fs_tr>-count + 1.
    ENDIF.
  ENDLOOP.

  DATA: lt_trend_sorted TYPE STANDARD TABLE OF ty_trend.
  LOOP AT lt_trend ASSIGNING <fs_tr>.
    APPEND <fs_tr> TO lt_trend_sorted.
  ENDLOOP.
  SORT lt_trend_sorted BY year ASCENDING month ASCENDING.

  DATA: lv_month_name TYPE string, lv_trend_js TYPE string.
  DATA: lt_month_names TYPE TABLE OF string.
  lt_month_names = VALUE #( ( |Jan| ) ( |Feb| ) ( |Mar| ) ( |Apr| ) ( |May| ) ( |Jun| )
                             ( |Jul| ) ( |Aug| ) ( |Sep| ) ( |Oct| ) ( |Nov| ) ( |Dec| ) ).

  LOOP AT lt_trend_sorted INTO ls_trend.
    DATA: lv_month_idx TYPE i.
    lv_month_idx = ls_trend-month.
    READ TABLE lt_month_names INTO lv_month_name INDEX lv_month_idx.
    IF sy-subrc <> 0. lv_month_name = |M{ ls_trend-month }|. ENDIF.

    lv_trend_js = lv_month_name && | { ls_trend-year }|.
    REPLACE ALL OCCURRENCES OF `'` IN lv_trend_js WITH ` `.
    CONDENSE lv_trend_js.

    IF gv_perf_req_chart_lbl IS INITIAL.
      gv_perf_req_chart_lbl = |'{ lv_trend_js }'|.
      gv_perf_req_chart_dat = |{ ls_trend-count }|.
    ELSE.
      gv_perf_req_chart_lbl = gv_perf_req_chart_lbl && |, '{ lv_trend_js }'|.
      gv_perf_req_chart_dat = gv_perf_req_chart_dat && |, { ls_trend-count }|.
    ENDIF.
  ENDLOOP.

  IF gv_perf_req_chart_lbl IS NOT INITIAL.
    gv_perf_req_chart_lbl = |[ { gv_perf_req_chart_lbl } ]|.
    gv_perf_req_chart_dat = |[ { gv_perf_req_chart_dat } ]|.
  ENDIF.

ELSEIF gv_tab = 'REQUEST'.
  CLEAR: gv_req_html, gv_req_count, gv_req_open_html, gv_req_progress_html, gv_req_completed_html,
         lv_req_open_cnt, lv_req_progress_cnt, lv_req_completed_cnt, gv_req_log_map.

  DATA: lt_req TYPE TABLE OF viqmel,
        ls_req TYPE viqmel.

  SELECT * FROM viqmel
    WHERE qmart = 'Z1'
      AND iwerk IN @lr_werks
      AND qmdat >= @( sy-datum - 180 )
    ORDER BY qmnum DESCENDING
    INTO TABLE @lt_req.

  gv_req_count = lines( lt_req ).

  IF lt_req[] IS NOT INITIAL.
    SELECT objnr, stat FROM jest
      FOR ALL ENTRIES IN @lt_req
      WHERE objnr = @lt_req-objnr AND stat = 'I0072' AND inact = @space
      INTO TABLE @DATA(lt_req_noco).
    SORT lt_req_noco BY objnr.

    SELECT aufnr, objnr FROM aufk
      FOR ALL ENTRIES IN @lt_req
      WHERE aufnr = @lt_req-aufnr
      INTO TABLE @DATA(lt_req_aufk).
    SORT lt_req_aufk BY aufnr.

    IF lt_req_aufk[] IS NOT INITIAL.
      SELECT objnr, stat FROM jest
        FOR ALL ENTRIES IN @lt_req_aufk
        WHERE objnr = @lt_req_aufk-objnr AND stat = 'I0045' AND inact = @space
        INTO TABLE @DATA(lt_req_teco).
      SORT lt_req_teco BY objnr.
    ENDIF.

    SELECT equnr, eqktx FROM eqkt
      FOR ALL ENTRIES IN @lt_req
      WHERE equnr = @lt_req-equnr AND spras = 'E'
      INTO TABLE @DATA(lt_req_eqkt).
    SORT lt_req_eqkt BY equnr.

    " FIX NO ORDER BY IN FOR ALL ENTRIES
    DATA: lt_req_jcds_bulk TYPE TABLE OF jcds.
    SELECT * FROM jcds
      FOR ALL ENTRIES IN @lt_req
      WHERE objnr = @lt_req-objnr AND inact = @space
      INTO TABLE @lt_req_jcds_bulk.

    SORT lt_req_jcds_bulk BY objnr ASCENDING udate ASCENDING utime ASCENDING.
  ENDIF.

  DATA: lv_req_no TYPE i,
        lv_req_pri TYPE string,
        lv_req_pri_cls TYPE string,
        lv_req_state TYPE string,
        lv_req_loc TYPE string,
        lv_req_date TYPE string,
        lv_req_is_closed TYPE abap_bool,
        lv_req_dot_cls TYPE string,
        lv_req_card TYPE string,
        lv_req_qmnum TYPE string,
        lv_log_html TYPE string,
        lv_log_date TYPE string,
        lv_log_title TYPE string,
        lv_log_note TYPE string,
        lv_log_icon TYPE string,
        lv_log_icon_cls TYPE string,
        lv_log_badge_cls TYPE string,
        lv_log_status TYPE string,
        lv_log_actor TYPE string,
        lv_log_lines TYPE TABLE OF string,
        lv_log_line TYPE string,
        lv_log_idx TYPE i,
        ls_rj TYPE jcds.

  LOOP AT lt_req INTO ls_req.
    lv_req_no = lv_req_no + 1.

    lv_req_is_closed = abap_false.

    READ TABLE lt_req_noco TRANSPORTING NO FIELDS WITH KEY objnr = ls_req-objnr BINARY SEARCH.
    IF sy-subrc = 0.
      lv_req_is_closed = abap_true.
    ELSEIF ls_req-aufnr IS NOT INITIAL.
      READ TABLE lt_req_aufk INTO DATA(ls_raufk) WITH KEY aufnr = ls_req-aufnr BINARY SEARCH.
      IF sy-subrc = 0.
        READ TABLE lt_req_teco TRANSPORTING NO FIELDS WITH KEY objnr = ls_raufk-objnr BINARY SEARCH.
        IF sy-subrc = 0.
          lv_req_is_closed = abap_true.
        ENDIF.
      ENDIF.
    ENDIF.

    IF lv_req_is_closed = abap_true.
      lv_req_state = 'Completed'.
      lv_req_dot_cls = 'bg-emerald-500'.
    ELSEIF ls_req-aufnr IS INITIAL.
      lv_req_state = 'Open'.
      lv_req_dot_cls = 'bg-amber-500'.
    ELSE.
      lv_req_state = 'In Progress'.
      lv_req_dot_cls = 'bg-blue-500'.
    ENDIF.

    CASE ls_req-priok.
      WHEN '1'.  lv_req_pri = 'Very High'. lv_req_pri_cls = 'text-rose-600'.
      WHEN '2'.  lv_req_pri = 'High'.      lv_req_pri_cls = 'text-orange-600'.
      WHEN '3'.  lv_req_pri = 'Medium'.    lv_req_pri_cls = 'text-amber-600'.
      WHEN '4'.  lv_req_pri = 'Low'.       lv_req_pri_cls = 'text-emerald-600'.
      WHEN OTHERS. lv_req_pri = '-'.        lv_req_pri_cls = 'text-slate-500'.
    ENDCASE.

    CLEAR lv_req_loc.
    IF ls_req-equnr IS NOT INITIAL.
      READ TABLE lt_req_eqkt INTO DATA(ls_reqk) WITH KEY equnr = ls_req-equnr BINARY SEARCH.
      IF sy-subrc = 0.
        lv_req_loc = ls_reqk-eqktx.
      ENDIF.
    ENDIF.
    IF lv_req_loc IS INITIAL. lv_req_loc = ls_req-tplnr. ENDIF.
    IF lv_req_loc IS INITIAL. lv_req_loc = '-'. ENDIF.

    " Build Status Log
    CLEAR: lv_log_html.
    lv_log_date = |{ ls_req-qmdat+6(2) }.{ ls_req-qmdat+4(2) }.{ ls_req-qmdat(4) } { ls_req-mzeit+0(2) }:{ ls_req-mzeit+2(2) }|.
    lv_log_actor = ls_req-qmnam.

    IF lv_log_actor IS NOT INITIAL.
      READ TABLE lt_zuser_all INTO DATA(ls_zu_actor) WITH KEY nik = lv_log_actor.
      IF sy-subrc = 0. lv_log_actor = ls_zu_actor-nama_karyawan. ENDIF.
    ENDIF.
    IF lv_log_actor IS INITIAL. lv_log_actor = 'Requester'. ENDIF.

    lv_log_html =
      |<div class="relative">| &&
        |<div class="absolute -left-[45px] bg-white w-8 h-8 rounded-full border border-slate-200 shadow-sm flex items-center justify-center text-purple-500">| &&
          |<i class="fas fa-bell text-[13px]"></i>| &&
        |</div>| &&
        |<div class="bg-white border border-slate-200 rounded-xl p-4 sm:p-5 shadow-sm hover:shadow-md transition-shadow relative">| &&
          |<div class="flex flex-wrap items-center justify-between gap-2 mb-3">| &&
            |<div class="flex items-center gap-2.5">| &&
              |<h4 class="font-bold text-slate-800 text-sm">Notification Created</h4>| &&
              |<span class="text-[10px] font-bold px-2.5 py-0.5 rounded uppercase tracking-wide border bg-purple-50 text-purple-600 border-purple-200">Reported</span>| &&
            |</div>| &&
          |</div>| &&
          |<p class="text-[13px] text-slate-600 leading-relaxed mb-4 break-words">Initial breakdown request recorded.</p>| &&
          |<div class="flex items-center justify-between pt-3 border-t border-slate-100/80">| &&
            |<div class="flex items-center gap-2 text-[11px] text-slate-500 font-bold">| &&
              |<i class="fas fa-user-circle text-slate-300 text-sm"></i> By: <span class="text-slate-700">{ lv_log_actor }</span>| &&
            |</div>| &&
            |<span class="text-[11px] font-bold text-slate-400"><i class="far fa-clock mr-1"></i> { lv_log_date }</span>| &&
          |</div>| &&
        |</div>| &&
      |</div>|.

    LOOP AT lt_req_jcds_bulk INTO ls_rj WHERE objnr = ls_req-objnr.
      CLEAR: lv_log_date, lv_log_title, lv_log_note, lv_log_icon, lv_log_icon_cls, lv_log_badge_cls, lv_log_status, lv_log_actor.
      lv_log_date = |{ ls_rj-udate+6(2) }.{ ls_rj-udate+4(2) }.{ ls_rj-udate(4) } { ls_rj-utime+0(2) }:{ ls_rj-utime+2(2) }|.
      lv_log_actor = ls_rj-usnam.

      CASE ls_rj-stat.
        WHEN 'I0010'. CONTINUE.
        WHEN 'I0068'.
          lv_log_title = 'In Process'. lv_log_status = 'In Progress'.
          lv_log_note = 'Request is being processed.'.
          lv_log_icon = 'fa-tools'. lv_log_icon_cls = 'text-blue-500'.
          lv_log_badge_cls = 'bg-blue-50 text-blue-600 border-blue-200'.
        WHEN 'I0072'.
          lv_log_title = 'Notification Closed'. lv_log_status = 'Completed'.
          lv_log_note = 'Notification closed (NOCO).'.
          lv_log_icon = 'fa-check-circle'. lv_log_icon_cls = 'text-emerald-500'.
          lv_log_badge_cls = 'bg-emerald-50 text-emerald-600 border-emerald-200'.
        WHEN OTHERS. CONTINUE.
      ENDCASE.

      IF lv_log_actor IS NOT INITIAL.
        READ TABLE lt_zuser_all INTO ls_zu_actor WITH KEY nik = lv_log_actor.
        IF sy-subrc = 0. lv_log_actor = ls_zu_actor-nama_karyawan. ENDIF.
      ENDIF.

      lv_log_html = lv_log_html &&
        |<div class="relative">| &&
          |<div class="absolute -left-[45px] bg-white w-8 h-8 rounded-full border border-slate-200 shadow-sm flex items-center justify-center { lv_log_icon_cls }">| &&
            |<i class="fas { lv_log_icon } text-[13px]"></i>| &&
          |</div>| &&
          |<div class="bg-white border border-slate-200 rounded-xl p-4 sm:p-5 shadow-sm hover:shadow-md transition-shadow relative">| &&
            |<div class="flex flex-wrap items-center justify-between gap-2 mb-3">| &&
              |<div class="flex items-center gap-2.5">| &&
                |<h4 class="font-bold text-slate-800 text-sm">{ lv_log_title }</h4>| &&
                |<span class="text-[10px] font-bold px-2.5 py-0.5 rounded uppercase tracking-wide border { lv_log_badge_cls }">{ lv_log_status }</span>| &&
              |</div>| &&
            |</div>| &&
            |<p class="text-[13px] text-slate-600 leading-relaxed mb-4 break-words">{ lv_log_note }</p>| &&
            |<div class="flex items-center justify-between pt-3 border-t border-slate-100/80">| &&
              |<div class="flex items-center gap-2 text-[11px] text-slate-500 font-bold">| &&
                |<i class="fas fa-user-circle text-slate-300 text-sm"></i> By: <span class="text-slate-700">{ lv_log_actor }</span>| &&
              |</div>| &&
              |<span class="text-[11px] font-bold text-slate-400"><i class="far fa-clock mr-1"></i> { lv_log_date }</span>| &&
            |</div>| &&
          |</div>| &&
        |</div>|.
    ENDLOOP.

    lv_req_qmnum = ls_req-qmnum. SHIFT lv_req_qmnum LEFT DELETING LEADING '0'.

    IF lv_log_html IS NOT INITIAL.
      REPLACE ALL OCCURRENCES OF `'` IN lv_log_html WITH `\'`.
      REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN lv_log_html WITH ``.
      IF gv_req_log_map IS NOT INITIAL. gv_req_log_map = gv_req_log_map && |,|. ENDIF.
      gv_req_log_map = gv_req_log_map && |'{ lv_req_qmnum }':'{ lv_log_html }'|.
    ENDIF.

    lv_req_date = |{ ls_req-qmdat+6(2) }.{ ls_req-qmdat+4(2) }.{ ls_req-qmdat(4) }|.

    CLEAR lv_req_card.
    lv_req_card =
      |<div class="req-card bg-white border border-slate-200 rounded-lg p-2.5 shadow-sm hover:shadow hover:border-slate-300 transition-all cursor-pointer"| &&
      | data-qmnum="{ lv_req_qmnum }"| &&
      | data-qmnum-raw="{ ls_req-qmnum }"| &&
      | data-qmtxt="{ ls_req-qmtxt }"| &&
      | data-status="{ lv_req_state }"| &&
      | data-priok="{ ls_req-priok }"| &&
      | data-date="{ lv_req_date }"| &&
      | data-loc="{ lv_req_loc }"| &&
      | data-aufnr="{ ls_req-aufnr }"| &&
      | onclick="openReqSidebar(this)">| &&
      |<div class="flex justify-between items-start mb-1.5">| &&
        |<span class="text-[11px] font-extrabold text-slate-800">#{ lv_req_qmnum }</span>| &&
        |<div class="w-2 h-2 rounded-full { lv_req_dot_cls } mt-0.5"></div>| &&
      |</div>| &&
      |<p class="text-xs font-bold text-slate-800 leading-snug line-clamp-2 mb-2 min-h-[2rem]">{ ls_req-qmtxt }</p>| &&
      |<div class="flex justify-between items-end pt-2 border-t border-slate-100">| &&
        |<div>| &&
          |<p class="text-[8px] font-extrabold text-slate-400 uppercase tracking-wide">Location</p>| &&
          |<p class="text-[10px] font-bold text-slate-700 truncate max-w-[100px]">{ lv_req_loc }</p>| &&
        |</div>| &&
        |<div class="text-right">| &&
          |<p class="text-[8px] font-semibold text-slate-400">{ lv_req_date }</p>| &&
          |<p class="text-[10px] font-extrabold { lv_req_pri_cls }">{ lv_req_pri }</p>| &&
        |</div>| &&
      |</div>| &&
      |</div>|.

    IF lv_req_state = 'Open'.
      lv_req_open_cnt = lv_req_open_cnt + 1.
      gv_req_open_html = gv_req_open_html && lv_req_card.
    ELSEIF lv_req_state = 'In Progress'.
      lv_req_progress_cnt = lv_req_progress_cnt + 1.
      gv_req_progress_html = gv_req_progress_html && lv_req_card.
    ELSE.
      lv_req_completed_cnt = lv_req_completed_cnt + 1.
      gv_req_completed_html = gv_req_completed_html && lv_req_card.
    ENDIF.
  ENDLOOP.

ELSEIF gv_tab = 'EXECUTIVE'.
  CLEAR: gv_exec_mtbf, gv_exec_availability, gv_exec_response_time,
         gv_exec_pm_compliance, gv_exec_kpi_html, gv_exec_comparison_html.

  DATA: lv_exec_total TYPE i, lv_exec_completed TYPE i, lv_exec_outstanding TYPE i.
  DATA: lv_exec_total_hrs TYPE f.

  SELECT a~aufnr, a~objnr, b~pernr
    FROM viaufks AS a
    INNER JOIN afvc AS b ON a~aufpl = b~aufpl
    WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
      AND ( a~auart = 'Z001' OR a~auart = 'Z002' OR a~auart = 'Z004' )
      AND a~equnr <> @space
      AND a~werks IN @lr_werks
      AND b~pernr <> @space AND b~pernr <> '00000000'
    INTO TABLE @DATA(lt_exec_wo).

  SORT lt_exec_wo BY aufnr.
  DELETE ADJACENT DUPLICATES FROM lt_exec_wo COMPARING aufnr.

  lv_exec_total = lines( lt_exec_wo ).

  IF lt_exec_wo[] IS NOT INITIAL.
    SELECT objnr, stat FROM jest
      FOR ALL ENTRIES IN @lt_exec_wo
      WHERE objnr = @lt_exec_wo-objnr AND stat = 'I0045' AND inact = @space
      INTO TABLE @DATA(lt_exec_teco).
    SORT lt_exec_teco BY objnr.
  ENDIF.

  LOOP AT lt_exec_wo ASSIGNING FIELD-SYMBOL(<fs_ewo>).
    READ TABLE lt_exec_teco TRANSPORTING NO FIELDS WITH KEY objnr = <fs_ewo>-objnr BINARY SEARCH.
    IF sy-subrc = 0.
      lv_exec_completed = lv_exec_completed + 1.
    ENDIF.
  ENDLOOP.

  lv_exec_outstanding = lv_exec_total - lv_exec_completed.

  IF lt_exec_wo[] IS NOT INITIAL.
    SELECT ismnw, ismnu FROM afru
      FOR ALL ENTRIES IN @lt_exec_wo
      WHERE aufnr = @lt_exec_wo-aufnr AND stokz = @space AND pernr <> @space
      INTO TABLE @DATA(lt_exec_afru).

    DATA: lv_e_mnt TYPE f.
    LOOP AT lt_exec_afru INTO DATA(ls_ea).
      IF ls_ea-ismnu = 'MIN'. lv_e_mnt = ls_ea-ismnw.
      ELSEIF ls_ea-ismnu = 'HR' OR ls_ea-ismnu = 'H'. lv_e_mnt = ls_ea-ismnw * 60.
      ELSE. lv_e_mnt = ls_ea-ismnw. ENDIF.
      lv_exec_total_hrs = lv_exec_total_hrs + lv_e_mnt.
    ENDLOOP.
  ENDIF.

  DATA: lv_exec_hrs_display TYPE p DECIMALS 1.
  lv_exec_hrs_display = lv_exec_total_hrs / 60.

  DATA: lv_exec_avg_dur TYPE p DECIMALS 1.
  IF lv_exec_total > 0.
    lv_exec_avg_dur = lv_exec_total_hrs / 60 / lv_exec_total.
  ELSE.
    lv_exec_avg_dur = 0.
  ENDIF.

  DATA: lv_exec_total_bd TYPE i, lv_exec_total_down_hrs TYPE f.
  SELECT qmnum, equnr, ausvn, auztv, ausbs, auztb, qmdat
    FROM viqmel
    WHERE qmdat BETWEEN @lv_sap_start AND @lv_sap_end
      AND equnr <> @space
      AND iwerk IN @lr_werks
    INTO TABLE @DATA(lt_exec_qmel).

  DATA: lv_ed_start TYPE datum, lv_ed_start_t TYPE uzeit,
        lv_ed_end TYPE datum, lv_ed_end_t TYPE uzeit,
        lv_ed_diff TYPE i, lv_ed_secs TYPE i, lv_ed_down TYPE f.

  LOOP AT lt_exec_qmel INTO DATA(ls_eq).
    CLEAR: lv_ed_diff, lv_ed_secs, lv_ed_down.

    IF ls_eq-ausvn IS INITIAL OR ls_eq-ausvn = '00000000'.
      lv_ed_start = ls_eq-qmdat. lv_ed_start_t = '000000'.
    ELSE.
      lv_ed_start = ls_eq-ausvn. lv_ed_start_t = ls_eq-auztv.
    ENDIF.

    IF ls_eq-ausbs IS INITIAL OR ls_eq-ausbs = '00000000'.
      lv_ed_end = sy-datum. lv_ed_end_t = sy-uzeit.
    ELSE.
      lv_ed_end = ls_eq-ausbs. lv_ed_end_t = ls_eq-auztb.
    ENDIF.

    lv_ed_diff = lv_ed_end - lv_ed_start.
    lv_ed_secs = ( lv_ed_diff * 86400 ) + lv_ed_end_t - lv_ed_start_t.
    IF lv_ed_secs > 0.
      lv_ed_down = lv_ed_secs / 3600.
    ELSE.
      lv_ed_down = 2.
    ENDIF.

    lv_exec_total_bd = lv_exec_total_bd + 1.
    lv_exec_total_down_hrs = lv_exec_total_down_hrs + lv_ed_down.
  ENDLOOP.

  DATA: lv_exec_mtbf_val TYPE p DECIMALS 1,
        lv_exec_avail_val TYPE p DECIMALS 1,
        lv_exec_period_hrs TYPE f.

  lv_exec_period_hrs = ( lv_sap_end - lv_sap_start + 1 ) * 24.

  IF lv_exec_total_bd > 0.
    lv_exec_mtbf_val = lv_exec_period_hrs / lv_exec_total_bd.
    IF lv_exec_period_hrs > 0.
      lv_exec_avail_val = ( ( lv_exec_period_hrs - lv_exec_total_down_hrs ) / lv_exec_period_hrs ) * 100.
    ELSE.
      lv_exec_avail_val = 100.
    ENDIF.
  ELSE.
    lv_exec_mtbf_val = 999.
    lv_exec_avail_val = 100.
  ENDIF.

  IF lv_exec_avail_val > 100. lv_exec_avail_val = 100. ENDIF.
  IF lv_exec_mtbf_val > 999. lv_exec_mtbf_val = 999. ENDIF.

  gv_exec_mtbf = |{ lv_exec_mtbf_val }|.
  gv_exec_availability = |{ lv_exec_avail_val }|.

  " Avg Response Time (FIX: NO GROUP BY)
  DATA: lv_exec_resp_total TYPE i, lv_exec_resp_cnt TYPE i,
        lv_resp_diff TYPE i.

  IF lt_exec_qmel[] IS NOT INITIAL.
    TYPES: BEGIN OF ty_qwd,
             qmnum TYPE viaufks-qmnum,
             erdat TYPE viaufks-erdat,
           END OF ty_qwd.
    DATA: lt_qmel_wo_dates TYPE TABLE OF ty_qwd,
          ls_qwd           TYPE ty_qwd.

    SELECT qmnum, erdat FROM viaufks
      FOR ALL ENTRIES IN @lt_exec_qmel
      WHERE qmnum = @lt_exec_qmel-qmnum AND werks IN @lr_werks
      INTO TABLE @lt_qmel_wo_dates.

    IF lt_qmel_wo_dates[] IS NOT INITIAL.
      SORT lt_qmel_wo_dates BY qmnum ASCENDING erdat ASCENDING.
      DELETE ADJACENT DUPLICATES FROM lt_qmel_wo_dates COMPARING qmnum.
    ENDIF.

    LOOP AT lt_exec_qmel INTO ls_eq.
      READ TABLE lt_qmel_wo_dates INTO ls_qwd WITH KEY qmnum = ls_eq-qmnum BINARY SEARCH.
      IF sy-subrc = 0 AND ls_qwd-erdat IS NOT INITIAL AND ls_qwd-erdat <> '00000000'.
        lv_resp_diff = ls_qwd-erdat - ls_eq-qmdat.
        IF lv_resp_diff >= 0.
          lv_exec_resp_total = lv_exec_resp_total + lv_resp_diff.
          lv_exec_resp_cnt = lv_exec_resp_cnt + 1.
        ENDIF.
      ENDIF.
    ENDLOOP.
  ENDIF.

  DATA: lv_exec_resp_val TYPE p DECIMALS 1.
  IF lv_exec_resp_cnt > 0.
    lv_exec_resp_val = ( lv_exec_resp_total * 24 ) / lv_exec_resp_cnt.
    gv_exec_response_time = |{ lv_exec_resp_val }|.
  ELSE.
    gv_exec_response_time = 'N/A'.
  ENDIF.

  DATA: lv_exec_pm_total TYPE i, lv_exec_pm_map TYPE i.
  SELECT COUNT( * ) FROM zpm_proc_hdr WHERE plant IN @lr_werks INTO @lv_exec_pm_total.
  SELECT COUNT( * ) FROM zpm_wo_map INTO @lv_exec_pm_map.

  IF lv_exec_pm_map > 0 AND lv_exec_pm_total > 0.
    DATA: lv_exec_pm_pct TYPE p DECIMALS 1.
    lv_exec_pm_pct = ( lv_exec_pm_map * 100 ) / lv_exec_pm_total.
    IF lv_exec_pm_pct > 100. lv_exec_pm_pct = 100. ENDIF.
    gv_exec_pm_compliance = |{ lv_exec_pm_pct }%|.
  ELSE.
    gv_exec_pm_compliance = 'N/A'.
  ENDIF.

  gv_exec_kpi_html = ''.

  gv_exec_kpi_html = gv_exec_kpi_html &&
    |<div class="bg-blue-50 rounded-lg border border-blue-100 p-3 text-center">| &&
    |<p class="text-2xl font-extrabold text-blue-600">{ lv_exec_total }</p>| &&
    |<p class="text-[9px] font-bold text-blue-400 uppercase tracking-wide mt-1">Total WO</p>| &&
    |</div>|.

  gv_exec_kpi_html = gv_exec_kpi_html &&
    |<div class="bg-emerald-50 rounded-lg border border-emerald-100 p-3 text-center">| &&
    |<p class="text-2xl font-extrabold text-emerald-600">{ lv_exec_completed }</p>| &&
    |<p class="text-[9px] font-bold text-emerald-400 uppercase tracking-wide mt-1">Completed</p>| &&
    |</div>|.

  gv_exec_kpi_html = gv_exec_kpi_html &&
    |<div class="bg-amber-50 rounded-lg border border-amber-100 p-3 text-center">| &&
    |<p class="text-2xl font-extrabold text-amber-600">{ lv_exec_outstanding }</p>| &&
    |<p class="text-[9px] font-bold text-amber-400 uppercase tracking-wide mt-1">Open</p>| &&
    |</div>|.

  gv_exec_kpi_html = gv_exec_kpi_html &&
    |<div class="bg-rose-50 rounded-lg border border-rose-100 p-3 text-center">| &&
    |<p class="text-2xl font-extrabold text-rose-600">{ lv_exec_total_bd }</p>| &&
    |<p class="text-[9px] font-bold text-rose-400 uppercase tracking-wide mt-1">Breakdowns</p>| &&
    |</div>|.

  gv_exec_kpi_html = gv_exec_kpi_html &&
    |<div class="bg-indigo-50 rounded-lg border border-indigo-100 p-3 text-center">| &&
    |<p class="text-2xl font-extrabold text-indigo-600">{ lv_exec_mtbf_val }</p>| &&
    |<p class="text-[9px] font-bold text-indigo-400 uppercase tracking-wide mt-1">Uptime (hrs)</p>| &&
    |</div>|.

  DATA: lv_avail_color TYPE string, lv_avail_bg TYPE string.
  IF lv_exec_avail_val >= 95.
    lv_avail_color = 'text-emerald-600'. lv_avail_bg = 'bg-emerald-50 border-emerald-100'.
  ELSEIF lv_exec_avail_val >= 85.
    lv_avail_color = 'text-amber-600'. lv_avail_bg = 'bg-amber-50 border-amber-100'.
  ELSE.
    lv_avail_color = 'text-rose-600'. lv_avail_bg = 'bg-rose-50 border-rose-100'.
  ENDIF.

  gv_exec_kpi_html = gv_exec_kpi_html &&
    |<div class="{ lv_avail_bg } rounded-lg border p-3 text-center">| &&
    |<p class="text-2xl font-extrabold { lv_avail_color }">{ lv_exec_avail_val }%</p>| &&
    |<p class="text-[9px] font-bold text-slate-400 uppercase tracking-wide mt-1">Uptime %</p>| &&
    |</div>|.

  gv_exec_kpi_html = gv_exec_kpi_html &&
    |<div class="bg-purple-50 rounded-lg border border-purple-100 p-3 text-center">| &&
    |<p class="text-2xl font-extrabold text-purple-600">{ gv_exec_response_time }</p>| &&
    |<p class="text-[9px] font-bold text-purple-400 uppercase tracking-wide mt-1">Avg Response (hrs)</p>| &&
    |</div>|.

  gv_exec_kpi_html = gv_exec_kpi_html &&
    |<div class="bg-cyan-50 rounded-lg border border-cyan-100 p-3 text-center">| &&
    |<p class="text-2xl font-extrabold text-cyan-600">{ gv_exec_pm_compliance }</p>| &&
    |<p class="text-[9px] font-bold text-cyan-400 uppercase tracking-wide mt-1">PM Coverage</p>| &&
    |</div>|.

  " PERIOD COMPARISON
  DATA: lv_prev_start TYPE d, lv_prev_end TYPE d.
  DATA: lv_prev_total TYPE i, lv_prev_completed TYPE i, lv_prev_bd TYPE i.

  lv_prev_start = lv_sap_start - ( lv_sap_end - lv_sap_start + 1 ).
  lv_prev_end = lv_sap_start - 1.

  SELECT COUNT( DISTINCT a~aufnr )
    FROM viaufks AS a
    INNER JOIN afvc AS b ON a~aufpl = b~aufpl
    WHERE a~erdat BETWEEN @lv_prev_start AND @lv_prev_end
      AND ( a~auart = 'Z001' OR a~auart = 'Z002' OR a~auart = 'Z004' )
      AND a~equnr <> @space
      AND a~werks IN @lr_werks
      AND b~pernr <> @space AND b~pernr <> '00000000'
    INTO @lv_prev_total.

  SELECT COUNT( DISTINCT a~aufnr )
    FROM viaufks AS a
    INNER JOIN afvc AS b ON a~aufpl = b~aufpl
    WHERE a~erdat BETWEEN @lv_prev_start AND @lv_prev_end
      AND ( a~auart = 'Z001' OR a~auart = 'Z002' OR a~auart = 'Z004' )
      AND a~equnr <> @space
      AND a~werks IN @lr_werks
      AND b~pernr <> @space AND b~pernr <> '00000000'
      AND a~objnr IN ( SELECT objnr FROM jest WHERE stat = 'I0046' AND inact = @space )
    INTO @lv_prev_completed.

  SELECT COUNT( * ) FROM viqmel
    WHERE qmdat BETWEEN @lv_prev_start AND @lv_prev_end
      AND equnr <> @space
      AND iwerk IN @lr_werks
    INTO @lv_prev_bd.

  DATA: lv_chg_total TYPE p DECIMALS 1, lv_chg_completed TYPE p DECIMALS 1,
        lv_chg_bd TYPE p DECIMALS 1,
        lv_chg_total_cls TYPE string, lv_chg_comp_cls TYPE string, lv_chg_bd_cls TYPE string.

  IF lv_prev_total > 0.
    lv_chg_total = ( ( lv_exec_total - lv_prev_total ) * 100 ) / lv_prev_total.
  ELSEIF lv_exec_total > 0.
    lv_chg_total = 100.
  ELSE.
    lv_chg_total = 0.
  ENDIF.

  IF lv_prev_completed > 0.
    lv_chg_completed = ( ( lv_exec_completed - lv_prev_completed ) * 100 ) / lv_prev_completed.
  ELSEIF lv_exec_completed > 0.
    lv_chg_completed = 100.
  ELSE.
    lv_chg_completed = 0.
  ENDIF.

  IF lv_prev_bd > 0.
    lv_chg_bd = ( ( lv_exec_total_bd - lv_prev_bd ) * 100 ) / lv_prev_bd.
  ELSEIF lv_exec_total_bd > 0.
    lv_chg_bd = 100.
  ELSE.
    lv_chg_bd = 0.
  ENDIF.

  IF lv_chg_total > 0. lv_chg_total_cls = 'text-rose-600'.
  ELSEIF lv_chg_total < 0. lv_chg_total_cls = 'text-emerald-600'.
  ELSE. lv_chg_total_cls = 'text-slate-500'. ENDIF.

  IF lv_chg_completed > 0. lv_chg_comp_cls = 'text-emerald-600'.
  ELSEIF lv_chg_completed < 0. lv_chg_comp_cls = 'text-rose-600'.
  ELSE. lv_chg_comp_cls = 'text-slate-500'. ENDIF.

  IF lv_chg_bd > 0. lv_chg_bd_cls = 'text-rose-600'.
  ELSEIF lv_chg_bd < 0. lv_chg_bd_cls = 'text-emerald-600'.
  ELSE. lv_chg_bd_cls = 'text-slate-500'. ENDIF.

  DATA: lv_prev_start_disp TYPE string, lv_prev_end_disp TYPE string.
  lv_prev_start_disp = |{ lv_prev_start+6(2) }.{ lv_prev_start+4(2) }.{ lv_prev_start(4) }|.
  lv_prev_end_disp = |{ lv_prev_end+6(2) }.{ lv_prev_end+4(2) }.{ lv_prev_end(4) }|.

  gv_exec_comparison_html =
    |<tr class="border-b border-slate-100">| &&
    |<td class="font-bold text-slate-700 py-2.5">Total WO</td>| &&
    |<td class="text-center text-slate-500">{ lv_prev_total }</td>| &&
    |<td class="text-center font-bold text-slate-700">{ lv_exec_total }</td>| &&
    |<td class="text-center font-bold { lv_chg_total_cls }">{ lv_chg_total }%</td>| &&
    |</tr>| &&
    |<tr class="border-b border-slate-100">| &&
    |<td class="font-bold text-slate-700 py-2.5">Completed</td>| &&
    |<td class="text-center text-slate-500">{ lv_prev_completed }</td>| &&
    |<td class="text-center font-bold text-emerald-600">{ lv_exec_completed }</td>| &&
    |<td class="text-center font-bold { lv_chg_comp_cls }">{ lv_chg_completed }%</td>| &&
    |</tr>| &&
    |<tr class="border-b border-slate-100">| &&
    |<td class="font-bold text-slate-700 py-2.5">Breakdowns</td>| &&
    |<td class="text-center text-slate-500">{ lv_prev_bd }</td>| &&
    |<td class="text-center font-bold text-rose-600">{ lv_exec_total_bd }</td>| &&
    |<td class="text-center font-bold { lv_chg_bd_cls }">{ lv_chg_bd }%</td>| &&
    |</tr>| &&
    |<tr>| &&
    |<td class="font-bold text-slate-700 py-2.5">Work Hours</td>| &&
    |<td class="text-center text-slate-500">-</td>| &&
    |<td class="text-center font-bold text-blue-600">{ lv_exec_hrs_display }</td>| &&
    |<td class="text-center text-slate-400">-</td>| &&
    |</tr>|.
ENDIF.
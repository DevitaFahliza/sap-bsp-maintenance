* =================================================================
* PROTEKSI AUTHENTICATION & AUTHORIZATION
* =================================================================
DATA: lv_secure_nik    TYPE string,
      lv_role          TYPE string,
      lv_session       TYPE string,
      lv_viewer_action TYPE string.

lv_viewer_action = request->get_form_field( 'action' ).
IF lv_viewer_action = 'logout'.
  lv_session = runtime->session_id.
  cl_bsp_server_side_cookie=>delete_server_cookie(
    EXPORTING
      name                  = 'AUTH_COOKIE'
      application_name      = runtime->application_name
      application_namespace = runtime->application_namespace
      username              = space
      session_id            = lv_session
  ).
  response->delete_cookie( name = 'LOGIN_NIK' path = '/' ).
  response->delete_cookie( name = 'PERM_AUTH' path = '/' ).
  response->delete_cookie( name = 'LOGIN_NIK' path = '/sap/bc/bsp/sap/z_maint_app' ).
  response->delete_cookie( name = 'PERM_AUTH' path = '/sap/bc/bsp/sap/z_maint_app' ).
  response->delete_cookie( name = 'LOGIN_NIK' ).
  response->delete_cookie( name = 'PERM_AUTH' ).
  navigation->goto_page( 'login.htm?action=logout' ).
  RETURN.
ENDIF.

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

IF lv_role <> 'ADMINISTRATOR' AND lv_role <> 'MEKANIK' AND lv_role <> 'VIEWER'
   AND lv_role <> 'Viewer' AND lv_role <> 'KORLINE' AND lv_role <> 'Korline'.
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

DATA: lv_url_plant TYPE string.
lv_url_plant = request->get_form_field( 'plant' ).
IF lv_url_plant IS NOT INITIAL AND ( lv_url_plant = '1000' OR lv_url_plant = '2000' OR lv_url_plant = '3000' ).
  lv_active_plant = lv_url_plant.
ENDIF.

IF lv_active_plant IS INITIAL.
  lv_active_plant = '2000'.
ENDIF.

" KORLINE dikunci ke Plant 2000 (KMI 2 Machining)
IF lv_role = 'KORLINE' OR lv_role = 'Korline'.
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
* AJAX HANDLER: EXPORT WORK ORDER PDF DATA (VIEWER & KORLINE)
* =================================================================
IF lv_viewer_action = 'get_wo_pdf_data'.
  DATA: lv_pdf_type    TYPE string,
        lv_pdf_start   TYPE string,
        lv_pdf_end     TYPE string,
        lv_pdf_months  TYPE string,
        lv_pdf_status  TYPE string,
        lv_pdf_unit    TYPE string,
        lv_target_p    TYPE werks_d,
        lv_sap_p_start TYPE datum,
        lv_sap_p_end   TYPE datum.

  lv_pdf_type   = request->get_form_field( 'wo_type' ).
  lv_pdf_start  = request->get_form_field( 'start_date' ).
  lv_pdf_end    = request->get_form_field( 'end_date' ).
  lv_pdf_months = request->get_form_field( 'months' ).
  lv_pdf_status = request->get_form_field( 'status' ).
  lv_pdf_unit   = request->get_form_field( 'unit' ).

  IF lv_pdf_type IS INITIAL.   lv_pdf_type = 'ALL'.   ENDIF.
  IF lv_pdf_status IS INITIAL. lv_pdf_status = 'ALL'. ENDIF.
  IF lv_pdf_unit IS INITIAL.   lv_pdf_unit = 'ALL'.   ENDIF.
  TRANSLATE lv_pdf_unit TO LOWER CASE.

  " Force Korline ke Plant 2000
  IF lv_role = 'KORLINE' OR lv_role = 'Korline'.
    lv_target_p = '2000'.
  ELSE.
    DATA: lv_req_p TYPE string.
    lv_req_p = request->get_form_field( 'plant' ).
    IF lv_req_p IS NOT INITIAL AND ( lv_req_p = '1000' OR lv_req_p = '2000' OR lv_req_p = '3000' ).
      lv_target_p = lv_req_p.
    ELSE.
      lv_target_p = lv_active_plant.
    ENDIF.
  ENDIF.

  " Konversi Rentang Tanggal SAP
  REPLACE ALL OCCURRENCES OF '-' IN lv_pdf_start WITH ''.
  REPLACE ALL OCCURRENCES OF '-' IN lv_pdf_end   WITH ''.

  IF lv_pdf_end IS INITIAL OR strlen( lv_pdf_end ) < 8.
    lv_sap_p_end = sy-datum.
  ELSE.
    lv_sap_p_end = lv_pdf_end(8).
  ENDIF.

  IF lv_pdf_start IS NOT INITIAL AND strlen( lv_pdf_start ) >= 8.
    lv_sap_p_start = lv_pdf_start(8).
  ELSE.
    DATA: lv_m_cnt TYPE i, lv_sub_d TYPE i.
    IF lv_pdf_months IS NOT INITIAL AND lv_pdf_months CO '0123456789'.
      lv_m_cnt = lv_pdf_months.
      IF lv_m_cnt <= 0. lv_m_cnt = 1. ENDIF.
      lv_sub_d = lv_m_cnt * 30.
      lv_sap_p_start = lv_sap_p_end - lv_sub_d.
    ELSE.
      lv_sap_p_start = lv_sap_p_end - 30.
    ENDIF.
  ENDIF.

  " Filter Range Order Types (Z001 Breakdown / Z002 Preventive / Z004)
  DATA: lr_p_auart TYPE RANGE OF auart,
        ls_p_auart LIKE LINE OF lr_p_auart.
  ls_p_auart-sign   = 'I'.
  ls_p_auart-option = 'EQ'.

  IF lv_pdf_type = 'Z001'.
    ls_p_auart-low = 'Z001'. APPEND ls_p_auart TO lr_p_auart.
  ELSEIF lv_pdf_type = 'Z002'.
    ls_p_auart-low = 'Z002'. APPEND ls_p_auart TO lr_p_auart.
  ELSE.
    ls_p_auart-low = 'Z001'. APPEND ls_p_auart TO lr_p_auart.
    ls_p_auart-low = 'Z002'. APPEND ls_p_auart TO lr_p_auart.
    ls_p_auart-low = 'Z004'. APPEND ls_p_auart TO lr_p_auart.
  ENDIF.

  TYPES: BEGIN OF ty_p_wo,
           aufnr TYPE viaufks-aufnr,
           auart TYPE viaufks-auart,
           priok TYPE viaufks-priok,
           erdat TYPE viaufks-erdat,
           ktext TYPE viaufks-ktext,
           objnr TYPE viaufks-objnr,
           idat2 TYPE viaufks-idat2,
           qmnum TYPE viaufks-qmnum,
           tplnr TYPE viaufks-tplnr,
           equnr TYPE viaufks-equnr,
           pernr TYPE afvc-pernr,
         END OF ty_p_wo.
  DATA: lt_p_wo TYPE TABLE OF ty_p_wo.

  SELECT a~aufnr, a~auart, a~priok, a~erdat, a~ktext, a~objnr, a~idat2,
         a~qmnum, a~tplnr, a~equnr, b~pernr
    FROM viaufks AS a
    INNER JOIN afvc AS b ON a~aufpl = b~aufpl
    WHERE a~erdat BETWEEN @lv_sap_p_start AND @lv_sap_p_end
      AND a~auart IN @lr_p_auart
      AND a~werks = @lv_target_p
      AND b~pernr <> @space AND b~pernr <> '00000000'
    INTO TABLE @lt_p_wo.

  SORT lt_p_wo BY aufnr ASCENDING.
  DELETE ADJACENT DUPLICATES FROM lt_p_wo COMPARING aufnr.

  " Proteksi Role Korline (Pak Feri): Filter Khusus 14 Mesin Machining
  IF lv_role = 'KORLINE' OR lv_role = 'Korline'.
    DATA: lr_kor_pdf TYPE RANGE OF equnr,
          ls_kor_pdf LIKE LINE OF lr_kor_pdf,
          lt_kor_raw_p TYPE TABLE OF equnr.

    SELECT equnr FROM equi
      WHERE invnr IN ( 'MT.0088', 'MT.0089', 'MT.0090', 'MT.0133', 'MT.0092',
                       'MT.0093', 'MT.0094', 'MT.0095', 'MT.0096', 'MT.0097',
                       'MT.0098', 'MT.0099', '0759', 'MT.0102', '.0759' )
         OR invnr LIKE '%0759%'
         OR equnr = '10074593'
      INTO TABLE @lt_kor_raw_p.

    ls_kor_pdf-sign   = 'I'.
    ls_kor_pdf-option = 'EQ'.
    ls_kor_pdf-low    = '10074593'.
    APPEND ls_kor_pdf TO lr_kor_pdf.

    LOOP AT lt_kor_raw_p INTO DATA(ls_pdf_krp).
      ls_kor_pdf-low = ls_pdf_krp.
      APPEND ls_kor_pdf TO lr_kor_pdf.
    ENDLOOP.
    SORT lr_kor_pdf BY low.
    DELETE ADJACENT DUPLICATES FROM lr_kor_pdf COMPARING low.
    DELETE lt_p_wo WHERE equnr NOT IN lr_kor_pdf.
  ENDIF.

  " Abaikan WO dummy / uji coba
  DATA: lv_kt_up TYPE string.
  LOOP AT lt_p_wo ASSIGNING FIELD-SYMBOL(<fs_pdf_item>).
    lv_kt_up = <fs_pdf_item>-ktext.
    TRANSLATE lv_kt_up TO UPPER CASE.
    IF lv_kt_up CS 'TEST' OR lv_kt_up CS 'COBA'
       OR lv_kt_up CS 'BUATAN KELVIN' OR lv_kt_up CS 'RELOCATION'.
      <fs_pdf_item>-auart = 'IGN'.
    ENDIF.
  ENDLOOP.
  DELETE lt_p_wo WHERE auart = 'IGN'.

  " Status Mapping via JEST, TJ02T & TJ30T
  TYPES: BEGIN OF ty_pj,
           objnr TYPE jest-objnr,
           stat  TYPE jest-stat,
         END OF ty_pj.
  DATA: lt_p_jest TYPE HASHED TABLE OF ty_pj WITH UNIQUE KEY objnr stat.

  TYPES: BEGIN OF ty_p_stat_txt,
           objnr TYPE j_objnr,
           txt04 TYPE tj02t-txt04,
         END OF ty_p_stat_txt.

  TYPES: BEGIN OF ty_p_smap,
           objnr     TYPE j_objnr,
           sys_text  TYPE string,
           user_text TYPE string,
         END OF ty_p_smap.
  DATA: lt_p_sys_txt TYPE TABLE OF ty_p_stat_txt,
        lt_p_usr_txt TYPE TABLE OF ty_p_stat_txt,
        lt_p_smap    TYPE HASHED TABLE OF ty_p_smap WITH UNIQUE KEY objnr,
        ls_p_smap    TYPE ty_p_smap.

  IF lt_p_wo[] IS NOT INITIAL.
    SELECT objnr, stat FROM jest
      FOR ALL ENTRIES IN @lt_p_wo
      WHERE objnr = @lt_p_wo-objnr AND inact = @space
      INTO TABLE @lt_p_jest.

    " Hapus WO berstatus deletion flag (I0013)
    LOOP AT lt_p_wo ASSIGNING <fs_pdf_item>.
      READ TABLE lt_p_jest TRANSPORTING NO FIELDS
        WITH TABLE KEY objnr = <fs_pdf_item>-objnr stat = 'I0013'.
      IF sy-subrc = 0.
        <fs_pdf_item>-auart = 'DEL'.
      ENDIF.
    ENDLOOP.
    DELETE lt_p_wo WHERE auart = 'DEL'.

    IF lt_p_wo[] IS NOT INITIAL.
      SELECT j~objnr, t~txt04
        FROM jest AS j
        INNER JOIN tj02t AS t ON t~istat = j~stat AND t~spras = @sy-langu
        INTO TABLE @lt_p_sys_txt
        FOR ALL ENTRIES IN @lt_p_wo
        WHERE j~objnr = @lt_p_wo-objnr AND j~inact = @space AND j~stat LIKE 'I%'.

      SELECT j~objnr, tt~txt04
        FROM jest AS j
        INNER JOIN jsto AS o ON o~objnr = j~objnr
        INNER JOIN tj30t AS tt ON tt~stsma = o~stsma AND tt~estat = j~stat AND tt~spras = @sy-langu
        INTO TABLE @lt_p_usr_txt
        FOR ALL ENTRIES IN @lt_p_wo
        WHERE j~objnr = @lt_p_wo-objnr AND j~inact = @space AND j~stat LIKE 'E%'.

      LOOP AT lt_p_sys_txt INTO DATA(ls_pdf_s).
        READ TABLE lt_p_smap INTO ls_p_smap WITH TABLE KEY objnr = ls_pdf_s-objnr.
        IF sy-subrc = 0.
          ls_p_smap-sys_text = ls_p_smap-sys_text && ' ' && ls_pdf_s-txt04.
          MODIFY TABLE lt_p_smap FROM ls_p_smap.
        ELSE.
          CLEAR ls_p_smap.
          ls_p_smap-objnr    = ls_pdf_s-objnr.
          ls_p_smap-sys_text = ls_pdf_s-txt04.
          INSERT ls_p_smap INTO TABLE lt_p_smap.
        ENDIF.
      ENDLOOP.

      LOOP AT lt_p_usr_txt INTO DATA(ls_pdf_u).
        READ TABLE lt_p_smap INTO ls_p_smap WITH TABLE KEY objnr = ls_pdf_u-objnr.
        IF sy-subrc = 0.
          ls_p_smap-user_text = ls_p_smap-user_text && ' ' && ls_pdf_u-txt04.
          MODIFY TABLE lt_p_smap FROM ls_p_smap.
        ELSE.
          CLEAR ls_p_smap.
          ls_p_smap-objnr     = ls_pdf_u-objnr.
          ls_p_smap-user_text = ls_pdf_u-txt04.
          INSERT ls_p_smap INTO TABLE lt_p_smap.
        ENDIF.
      ENDLOOP.
    ENDIF.
  ENDIF.

  " Master Equipment (invnr) & Master Deskripsi (eqkt)
  TYPES: BEGIN OF ty_p_eq,
           equnr TYPE equi-equnr,
           invnr TYPE equi-invnr,
         END OF ty_p_eq.
  DATA: lt_p_equi TYPE HASHED TABLE OF ty_p_eq WITH UNIQUE KEY equnr,
        ls_p_equi TYPE ty_p_eq.

  TYPES: BEGIN OF ty_p_eqkt,
           equnr TYPE eqkt-equnr,
           eqktx TYPE eqkt-eqktx,
         END OF ty_p_eqkt.
  DATA: lt_p_eqkt TYPE HASHED TABLE OF ty_p_eqkt WITH UNIQUE KEY equnr,
        ls_p_eqkt TYPE ty_p_eqkt.

  IF lt_p_wo[] IS NOT INITIAL.
    SELECT equnr, invnr FROM equi
      FOR ALL ENTRIES IN @lt_p_wo
      WHERE equnr = @lt_p_wo-equnr AND equnr <> @space
      INTO TABLE @DATA(lt_pdf_raw_eq).
    LOOP AT lt_pdf_raw_eq INTO DATA(ls_pdf_pre).
      ls_p_equi-equnr = ls_pdf_pre-equnr.
      ls_p_equi-invnr = ls_pdf_pre-invnr.
      INSERT ls_p_equi INTO TABLE lt_p_equi.
    ENDLOOP.

    SELECT equnr, eqktx FROM eqkt
      FOR ALL ENTRIES IN @lt_p_wo
      WHERE equnr = @lt_p_wo-equnr AND spras = @sy-langu
      INTO TABLE @DATA(lt_pdf_raw_ekt).
    LOOP AT lt_pdf_raw_ekt INTO DATA(ls_pdf_prk).
      ls_p_eqkt-equnr = ls_pdf_prk-equnr.
      ls_p_eqkt-eqktx = ls_pdf_prk-eqktx.
      INSERT ls_p_eqkt INTO TABLE lt_p_eqkt.
    ENDLOOP.

    TYPES: BEGIN OF ty_p_tplnr,
             equnr TYPE v_equi-equnr,
             tplnr TYPE v_equi-tplnr,
           END OF ty_p_tplnr.
    DATA: lt_p_tplnr TYPE HASHED TABLE OF ty_p_tplnr WITH UNIQUE KEY equnr,
          ls_p_tplnr TYPE ty_p_tplnr.

    SELECT equnr, tplnr FROM v_equi
      FOR ALL ENTRIES IN @lt_p_wo
      WHERE equnr = @lt_p_wo-equnr AND equnr <> @space AND datbi = '99991231'
      INTO TABLE @DATA(lt_pdf_raw_tp).
    LOOP AT lt_pdf_raw_tp INTO DATA(ls_pdf_tp).
      ls_p_tplnr-equnr = ls_pdf_tp-equnr.
      ls_p_tplnr-tplnr = ls_pdf_tp-tplnr.
      INSERT ls_p_tplnr INTO TABLE lt_p_tplnr.
    ENDLOOP.
  ENDIF.

  " Master User Teknisi
  TYPES: BEGIN OF ty_p_usr,
           nik           TYPE zuser_maint-nik,
           nama_karyawan TYPE zuser_maint-nama_karyawan,
         END OF ty_p_usr.
  DATA: lt_p_usr TYPE HASHED TABLE OF ty_p_usr WITH UNIQUE KEY nik,
        ls_p_usr TYPE ty_p_usr.

  SELECT nik, nama_karyawan FROM zuser_maint INTO TABLE @DATA(lt_pdf_raw_usr).
  LOOP AT lt_pdf_raw_usr INTO DATA(ls_pdf_ru).
    ls_p_usr-nik = ls_pdf_ru-nik.
    ls_p_usr-nama_karyawan = ls_pdf_ru-nama_karyawan.
    INSERT ls_p_usr INTO TABLE lt_p_usr.
  ENDLOOP.

  " Master Notifikasi Requester
  TYPES: BEGIN OF ty_p_qm,
           qmnum TYPE qmel-qmnum,
           qmnam TYPE qmel-qmnam,
           qmdat TYPE qmel-qmdat,
           mzeit TYPE qmel-mzeit,
         END OF ty_p_qm.
  DATA: lt_p_qm TYPE HASHED TABLE OF ty_p_qm WITH UNIQUE KEY qmnum,
        ls_p_qm TYPE ty_p_qm.

  IF lt_p_wo[] IS NOT INITIAL.
    SELECT qmnum, qmnam, qmdat, mzeit FROM qmel
      FOR ALL ENTRIES IN @lt_p_wo
      WHERE qmnum = @lt_p_wo-qmnum AND qmnum <> @space
      INTO TABLE @DATA(lt_pdf_raw_qm).
    LOOP AT lt_pdf_raw_qm INTO DATA(ls_pdf_rqm).
      ls_p_qm-qmnum = ls_pdf_rqm-qmnum.
      ls_p_qm-qmnam = ls_pdf_rqm-qmnam.
      ls_p_qm-qmdat = ls_pdf_rqm-qmdat.
      ls_p_qm-mzeit = ls_pdf_rqm-mzeit.
      INSERT ls_p_qm INTO TABLE lt_p_qm.
    ENDLOOP.
  ENDIF.

  " Susun Data JSON Tiap Baris
  DATA: lt_json_items  TYPE TABLE OF string,
        lv_j_item      TYPE string,
        lv_total_cnt   TYPE i VALUE 0,
        lv_stat_code   TYPE string,
        lv_stat_desc   TYPE string,
        lv_tipe_desc   TYPE string,
        lv_priok_desc  TYPE string,
        lv_invnr_val   TYPE string,
        lv_eqktx_val   TYPE string,
        lv_teknisi_val TYPE string,
        lv_req_val     TYPE string,
        lv_erdat_d     TYPE string,
        lv_idat2_d     TYPE string,
        lv_ktext_esc   TYPE string,
        lv_aufnr_c     TYPE string.

  LOOP AT lt_p_wo INTO DATA(ls_pdf_wo).
    " Fallback TPLNR jika kosong
    DATA: lv_cur_tplnr TYPE viaufks-tplnr.
    lv_cur_tplnr = ls_pdf_wo-tplnr.
    IF lv_cur_tplnr IS INITIAL AND ls_pdf_wo-equnr IS NOT INITIAL.
      READ TABLE lt_p_tplnr INTO ls_p_tplnr WITH TABLE KEY equnr = ls_pdf_wo-equnr.
      IF sy-subrc = 0.
        lv_cur_tplnr = ls_p_tplnr-tplnr.
      ENDIF.
    ENDIF.

    " Pemetaan Unit / Kanban Area
    DATA: lv_tp_upper TYPE string,
          lv_area_cd  TYPE string,
          lv_area_nm  TYPE string.
    lv_tp_upper = lv_cur_tplnr.
    TRANSLATE lv_tp_upper TO UPPER CASE.

    IF lv_target_p = '1000' OR lv_tp_upper CS '1-'.
      IF lv_tp_upper CS 'METAL'.
        lv_area_cd = 'metal'. lv_area_nm = 'Metal'.
      ELSEIF lv_tp_upper CS 'SAWMILL' OR lv_tp_upper CS 'SLICER'.
        lv_area_cd = 'sawmill'. lv_area_nm = 'Sawmill'.
      ELSEIF lv_tp_upper CS 'PANELING'.
        lv_area_cd = 'paneling'. lv_area_nm = 'Paneling'.
      ELSEIF lv_tp_upper CS 'OFFICE' OR lv_tp_upper CS 'UTILITY'
          OR lv_tp_upper CS 'UTILITIES' OR lv_tp_upper CS 'FACTORY'.
        lv_area_cd = 'office'. lv_area_nm = 'Office'.
      ELSE.
        lv_area_cd = 'ww'. lv_area_nm = 'WW'.
      ENDIF.
    ELSEIF lv_target_p = '2000' OR lv_tp_upper CS '2-'.
      IF lv_tp_upper CS 'METAL'.
        lv_area_cd = 'metal'. lv_area_nm = 'Metal'.
      ELSEIF lv_tp_upper CS 'CHAIR'.
        lv_area_cd = 'chair'. lv_area_nm = 'Chair'.
      ELSEIF lv_tp_upper CS 'EDGE BANDING' OR lv_tp_upper CS 'PAINTING'
          OR lv_tp_upper CS 'FINISHING'.
        lv_area_cd = 'finishing'. lv_area_nm = 'Finishing'.
      ELSEIF lv_tp_upper CS 'WAREHOUSE'.
        lv_area_cd = 'fwh'. lv_area_nm = 'FWH'.
      ELSEIF lv_tp_upper CS 'CARTON BOX' OR lv_tp_upper CS 'PACKING'.
        lv_area_cd = 'packing'. lv_area_nm = 'Packing'.
      ELSEIF lv_tp_upper CS 'CG MACHINING' OR lv_tp_upper CS 'CG ASSEMBLING'
          OR lv_tp_upper CS 'CG DRAWER' OR lv_tp_upper CS 'BED N DINNING'
          OR lv_tp_upper CS 'BED DINNING' OR lv_tp_upper CS 'BRUNSWICK'
          OR lv_tp_upper CS 'CASEGOOD' OR lv_tp_upper CS 'MACHINING'.
        lv_area_cd = 'casegood'. lv_area_nm = 'Casegood'.
      ELSE.
        lv_area_cd = 'office'. lv_area_nm = 'Office'.
      ENDIF.
    ELSEIF lv_target_p = '3000' OR lv_tp_upper CS '3-'.
      IF lv_tp_upper CS 'METAL'.
        lv_area_cd = 'metal'. lv_area_nm = 'Metal'.
      ELSEIF lv_tp_upper CS 'CASEGOOD' OR lv_tp_upper CS 'SPORT GAME'.
        lv_area_cd = 'casegood'. lv_area_nm = 'Casegood'.
      ELSEIF lv_tp_upper CS 'WOOD WORKING' OR lv_tp_upper CS 'WW'.
        lv_area_cd = 'ww'. lv_area_nm = 'WW'.
      ELSEIF lv_tp_upper CS 'BOX PACKAGING' OR lv_tp_upper CS 'PACKING'.
        lv_area_cd = 'packing'. lv_area_nm = 'Packing'.
      ELSEIF lv_tp_upper CS 'WAREHOUSE'.
        lv_area_cd = 'fwh'. lv_area_nm = 'FWH'.
      ELSE.
        lv_area_cd = 'office'. lv_area_nm = 'Office'.
      ENDIF.
    ELSE.
      lv_area_cd = 'office'. lv_area_nm = 'Office'.
    ENDIF.

    " Filter Unit yang Dipilih (hanya untuk Viewer/Admin, Korline sudah strictly difilter 14 mesinnya)
    IF ( lv_role <> 'KORLINE' AND lv_role <> 'Korline' )
       AND lv_pdf_unit IS NOT INITIAL AND lv_pdf_unit <> 'ALL'.
      IF NOT lv_pdf_unit CS lv_area_cd.
        CONTINUE.
      ENDIF.
    ENDIF.

    CLEAR: lv_stat_code, lv_stat_desc, ls_p_smap.
    READ TABLE lt_p_smap INTO ls_p_smap WITH TABLE KEY objnr = ls_pdf_wo-objnr.

    IF ls_pdf_wo-idat2 IS NOT INITIAL AND ls_pdf_wo-idat2 <> '00000000'.
      lv_stat_code = 'COMPLETED'.
      lv_stat_desc = 'Completed'.
    ELSEIF ls_p_smap-sys_text CS 'TECO'.
      lv_stat_code = 'COMPLETED'.
      lv_stat_desc = 'Completed'.
    ELSEIF ls_p_smap-sys_text CS 'CNF' AND NOT ls_p_smap-sys_text CS 'PCNF'.
      lv_stat_code = 'WAIT_TECO'.
      lv_stat_desc = 'Awaiting TECO'.
    ELSEIF ls_p_smap-user_text CS 'HOLD' OR ls_p_smap-sys_text CS 'MSPT'.
      lv_stat_code = 'HOLD'.
      lv_stat_desc = 'On Hold'.
    ELSEIF ls_p_smap-sys_text CS 'PCNF' OR ls_p_smap-user_text CS 'PROG'.
      lv_stat_code = 'PROGRESS'.
      lv_stat_desc = 'In Progress'.
    ELSE.
      lv_stat_code = 'RELEASED'.
      lv_stat_desc = 'Released'.
    ENDIF.

    " Filter Status
    IF lv_pdf_status = 'COMPLETED' AND lv_stat_code <> 'COMPLETED'.
      CONTINUE.
    ELSEIF lv_pdf_status = 'OUTSTANDING' AND lv_stat_code = 'COMPLETED'.
      CONTINUE.
    ENDIF.

    lv_total_cnt = lv_total_cnt + 1.

    " Deskripsi Tipe
    CASE ls_pdf_wo-auart.
      WHEN 'Z001'. lv_tipe_desc = 'Breakdown'.
      WHEN 'Z002'. lv_tipe_desc = 'Preventive'.
      WHEN 'Z004'. lv_tipe_desc = 'Relocation'.
      WHEN OTHERS. lv_tipe_desc = ls_pdf_wo-auart.
    ENDCASE.

    " Deskripsi Prioritas
    CASE ls_pdf_wo-priok.
      WHEN '1'. lv_priok_desc = 'High'.
      WHEN '2'. lv_priok_desc = 'Medium'.
      WHEN '3'. lv_priok_desc = 'Low'.
      WHEN OTHERS. lv_priok_desc = 'Normal'.
    ENDCASE.

    " Mesin & Deskripsi
    CLEAR: lv_invnr_val, lv_eqktx_val.
    IF ls_pdf_wo-equnr IS NOT INITIAL.
      READ TABLE lt_p_equi INTO ls_p_equi WITH TABLE KEY equnr = ls_pdf_wo-equnr.
      IF sy-subrc = 0. lv_invnr_val = ls_p_equi-invnr. ENDIF.
      READ TABLE lt_p_eqkt INTO ls_p_eqkt WITH TABLE KEY equnr = ls_pdf_wo-equnr.
      IF sy-subrc = 0. lv_eqktx_val = ls_p_eqkt-eqktx. ENDIF.
    ENDIF.

    " Nama Teknisi
    CLEAR lv_teknisi_val.
    IF ls_pdf_wo-pernr IS NOT INITIAL.
      READ TABLE lt_p_usr INTO ls_p_usr WITH TABLE KEY nik = ls_pdf_wo-pernr.
      IF sy-subrc = 0 AND ls_p_usr-nama_karyawan IS NOT INITIAL.
        lv_teknisi_val = ls_p_usr-nama_karyawan.
      ELSE.
        lv_teknisi_val = ls_pdf_wo-pernr.
      ENDIF.
    ELSE.
      lv_teknisi_val = '-'.
    ENDIF.

    " Requester
    CLEAR lv_req_val.
    IF ls_pdf_wo-qmnum IS NOT INITIAL.
      READ TABLE lt_p_qm INTO ls_p_qm WITH TABLE KEY qmnum = ls_pdf_wo-qmnum.
      IF sy-subrc = 0 AND ls_p_qm-qmnam IS NOT INITIAL.
        lv_req_val = ls_p_qm-qmnam.
      ENDIF.
    ENDIF.
    IF lv_req_val IS INITIAL. lv_req_val = '-'. ENDIF.

    " Tanggal Format DD.MM.YYYY
    IF ls_pdf_wo-erdat IS NOT INITIAL AND ls_pdf_wo-erdat <> '00000000'.
      lv_erdat_d = |{ ls_pdf_wo-erdat+6(2) }.{ ls_pdf_wo-erdat+4(2) }.{ ls_pdf_wo-erdat(4) }|.
    ELSE.
      lv_erdat_d = '-'.
    ENDIF.

    IF ls_pdf_wo-idat2 IS NOT INITIAL AND ls_pdf_wo-idat2 <> '00000000'.
      lv_idat2_d = |{ ls_pdf_wo-idat2+6(2) }.{ ls_pdf_wo-idat2+4(2) }.{ ls_pdf_wo-idat2(4) }|.
    ELSE.
      lv_idat2_d = '-'.
    ENDIF.

    lv_aufnr_c = ls_pdf_wo-aufnr.
    SHIFT lv_aufnr_c LEFT DELETING LEADING '0'.

    " Escape Karakter JSON
    lv_ktext_esc = ls_pdf_wo-ktext.
    REPLACE ALL OCCURRENCES OF `\\` IN lv_ktext_esc WITH `\\\\`.
    REPLACE ALL OCCURRENCES OF `\"` IN lv_ktext_esc WITH `\\\"`.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN lv_ktext_esc WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_ktext_esc WITH ` `.

    REPLACE ALL OCCURRENCES OF `\\` IN lv_eqktx_val WITH `\\\\`.
    REPLACE ALL OCCURRENCES OF `\"` IN lv_eqktx_val WITH `\\\"`.
    REPLACE ALL OCCURRENCES OF `\\` IN lv_teknisi_val WITH `\\\\`.
    REPLACE ALL OCCURRENCES OF `\"` IN lv_teknisi_val WITH `\\\"`.
    REPLACE ALL OCCURRENCES OF `\\` IN lv_req_val WITH `\\\\`.
    REPLACE ALL OCCURRENCES OF `\"` IN lv_req_val WITH `\\\"`.

    lv_j_item = |\{"aufnr":"{ lv_aufnr_c }",| &&
                |"auart":"{ ls_pdf_wo-auart }",| &&
                |"tipe_desc":"{ lv_tipe_desc }",| &&
                |"unit":"{ lv_area_nm }",| &&
                |"area":"{ lv_area_cd }",| &&
                |"priok":"{ ls_pdf_wo-priok }",| &&
                |"priok_desc":"{ lv_priok_desc }",| &&
                |"ktext":"{ lv_ktext_esc }",| &&
                |"equnr":"{ ls_pdf_wo-equnr }",| &&
                |"invnr":"{ lv_invnr_val }",| &&
                |"eqktx":"{ lv_eqktx_val }",| &&
                |"tplnr":"{ lv_cur_tplnr }",| &&
                |"teknisi":"{ lv_teknisi_val }",| &&
                |"requester":"{ lv_req_val }",| &&
                |"erdat_disp":"{ lv_erdat_d }",| &&
                |"idat2_disp":"{ lv_idat2_d }",| &&
                |"status_code":"{ lv_stat_code }",| &&
                |"status_desc":"{ lv_stat_desc }"\}|.
    APPEND lv_j_item TO lt_json_items.
  ENDLOOP.

  DATA: lv_items_str TYPE string,
        lv_it_line   TYPE string,
        lv_p_out     TYPE string,
        lv_disp_s_d  TYPE string,
        lv_disp_e_d  TYPE string.

  lv_disp_s_d = |{ lv_sap_p_start+6(2) }.{ lv_sap_p_start+4(2) }.{ lv_sap_p_start(4) }|.
  lv_disp_e_d = |{ lv_sap_p_end+6(2) }.{ lv_sap_p_end+4(2) }.{ lv_sap_p_end(4) }|.

  lv_items_str = '['.
  LOOP AT lt_json_items INTO lv_it_line.
    IF sy-tabix = 1.
      lv_items_str = lv_items_str && lv_it_line.
    ELSE.
      lv_items_str = lv_items_str && ',' && lv_it_line.
    ENDIF.
  ENDLOOP.
  lv_items_str = lv_items_str && ']'.

  lv_p_out = |\{"success":true,"role":"{ lv_role }","plant":"{ lv_target_p }",| &&
             |"total":{ lv_total_cnt },| &&
             |"filter_type":"{ lv_pdf_type }",| &&
             |"filter_status":"{ lv_pdf_status }",| &&
             |"filter_unit":"{ lv_pdf_unit }",| &&
             |"start_date":"{ lv_disp_s_d }",| &&
             |"end_date":"{ lv_disp_e_d }",| &&
             |"data":{ lv_items_str }\}|.

  response->set_header_field( name = 'Content-Type' value = 'application/json' ).
  response->set_cdata( data = lv_p_out ).
  navigation->response_complete( ).
  RETURN.
ENDIF.

* =================================================================
DATA: lv_req_tab TYPE string.
lv_req_tab = request->get_form_field( 'tab' ).

IF lv_role = 'MEKANIK'.
  gv_tab = 'OPERASIONAL'.
ELSEIF lv_role = 'KORLINE' OR lv_role = 'Korline'.
  " Korline dilarang membuka tab Financial, Reliability, dan Performance (KPI)
  IF lv_req_tab = 'FINANSIAL' OR lv_req_tab = 'RELIABILITY' OR lv_req_tab = 'PERFORMANCE'.
    gv_tab = 'OPERASIONAL'.
  ELSEIF lv_req_tab IS INITIAL.
    gv_tab = 'OPERASIONAL'.
  ELSE.
    gv_tab = lv_req_tab.
  ENDIF.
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
  lv_sap_start = |{ sy-datum(4) }0101|.
  gv_start_date = |{ sy-datum(4) }-01-01|.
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

" GEDUNG: filter jenis objek (ALL / MESIN / GEDUNG), bawaan ALL = perilaku lama
DATA: lv_req_objek TYPE string.
lv_req_objek = request->get_form_field( 'filter_objek' ).
TRANSLATE lv_req_objek TO UPPER CASE.
IF lv_req_objek <> 'MESIN' AND lv_req_objek <> 'GEDUNG'.
  lv_req_objek = 'ALL'.
ENDIF.
gv_filter_objek = lv_req_objek.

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
    DATA(lv_mek_nm_chk) = ls_mek-nama.
    TRANSLATE lv_mek_nm_chk TO UPPER CASE.
    IF lv_mek_nm_chk CS 'KELVIN ERLANGGA'
       OR lv_mek_nm_chk CS 'MOHAMMAD SHOLEH'
       OR lv_mek_nm_chk CS 'AHMAD RIDHO'
       OR lv_mek_nm_chk CS 'DANIEL KURNIA'
       OR lv_mek_nm_chk CS 'DAVID RIZALDY'.
      CONTINUE.
    ENDIF.

    IF lv_active_plant <> '1000' AND
       ( lv_mek_nm_chk CS 'ANNAS ARDIANSYAH' OR lv_mek_nm_chk CS 'IRFAN FIRDAUS' ).
      CONTINUE.
    ENDIF.

    CLEAR lv_keep_mek.
    IF lv_active_plant = '1000' AND
       ( lv_mek_nm_chk CS 'ANNAS ARDIANSYAH' OR lv_mek_nm_chk CS 'IRFAN FIRDAUS' ).
      lv_keep_mek = 'X'.
    ELSEIF ls_mek-auth_plant IS NOT INITIAL.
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
IF gv_wc_scatter_json IS INITIAL. gv_wc_scatter_json = '[]'. ENDIF.
IF gv_perf_wo_json IS INITIAL. gv_perf_wo_json = '{}'. ENDIF.
IF gv_eq_wo_json IS INITIAL. gv_eq_wo_json = '{}'. ENDIF.
IF gv_proc_wo_json IS INITIAL. gv_proc_wo_json = '{}'. ENDIF.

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
           aufnr       TYPE viaufks-aufnr,
           auart       TYPE viaufks-auart,
           priok       TYPE viaufks-priok,
           erdat       TYPE viaufks-erdat,
           ktext       TYPE viaufks-ktext,
           objnr       TYPE viaufks-objnr,
           idat2       TYPE viaufks-idat2,
           qmnum       TYPE viaufks-qmnum,
           ingpr       TYPE viaufks-ingpr,
           gewrk       TYPE viaufks-gewrk,
           tplnr       TYPE viaufks-tplnr,
           pernr       TYPE zuser_maint-nik,
           op_objnr    TYPE j_objnr,
           equnr       TYPE viaufks-equnr,
           gstrs       TYPE viaufks-gstrs,
           gstrp       TYPE viaufks-gstrp,
           status_code TYPE string,
           has_part    TYPE char1,
           kanban_area TYPE string,
           rsnum       TYPE rsnum,
         END OF ty_base_wo.
  DATA: lt_base_wo TYPE TABLE OF ty_base_wo.

  IF lv_req_mekanik = 'ALL'.
    SELECT a~aufnr, a~auart, a~priok, a~erdat, a~ktext, a~objnr, a~idat2,
        a~qmnum, a~ingpr, a~gewrk, a~tplnr, b~pernr, b~objnr,
        a~equnr, a~gstrs, a~gstrp
   FROM viaufks AS a
   INNER JOIN afvc AS b ON a~aufpl = b~aufpl
   WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
     AND ( a~auart = 'Z001' OR a~auart = 'Z002' OR a~auart = 'Z004' )
     AND a~werks = @lv_active_plant
     AND b~pernr <> @space AND b~pernr <> '00000000'
   INTO TABLE @lt_base_wo.
  ELSE.
    SELECT a~aufnr, a~auart, a~priok, a~erdat, a~ktext, a~objnr, a~idat2, a~qmnum, a~ingpr, a~gewrk, a~tplnr, b~pernr, b~objnr,
        a~equnr, a~gstrs, a~gstrp
      FROM viaufks AS a
      INNER JOIN afvc AS b ON a~aufpl = b~aufpl
      WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
        AND ( a~auart = 'Z001' OR a~auart = 'Z002' OR a~auart = 'Z004' )
        AND a~werks = @lv_active_plant
        AND b~pernr = @lv_req_mekanik
      INTO TABLE @lt_base_wo.
  ENDIF.

  " ============================================================
  " KHUSUS KORLINE (PAK FERI MACHINING): FILTER HANYA 14 MESIN MACHINING
  " ============================================================
  IF lv_role = 'KORLINE' OR lv_role = 'Korline'.
    DATA: lr_kor_eq TYPE RANGE OF equnr,
          ls_kor_eq LIKE LINE OF lr_kor_eq.
    DATA: lt_kor_raw TYPE TABLE OF equnr.

    SELECT equnr FROM equi
      WHERE invnr IN ( 'MT.0088', 'MT.0089', 'MT.0090', 'MT.0133', 'MT.0092',
                       'MT.0093', 'MT.0094', 'MT.0095', 'MT.0096', 'MT.0097',
                       'MT.0098', 'MT.0099', '0759', 'MT.0102', '.0759' )
         OR invnr LIKE '%0759%'
         OR equnr = '10074593'
      INTO TABLE @lt_kor_raw.

    ls_kor_eq-sign   = 'I'.
    ls_kor_eq-option = 'EQ'.
    ls_kor_eq-low    = '10074593'.
    APPEND ls_kor_eq TO lr_kor_eq.

    LOOP AT lt_kor_raw INTO DATA(ls_kraw).
      ls_kor_eq-low = ls_kraw.
      APPEND ls_kor_eq TO lr_kor_eq.
    ENDLOOP.

    SORT lr_kor_eq BY low.
    DELETE ADJACENT DUPLICATES FROM lr_kor_eq COMPARING low.

    DELETE lt_base_wo WHERE equnr NOT IN lr_kor_eq.
  ENDIF.

  DATA: lv_last_conf_text TYPE afru-ltxa1,
        lv_ktext_upper    TYPE string.

  " ============================================================
  " FAST PRE-FETCH SYSTEM & USER STATUSES (TJ02T & TJ30T PERSIS ADMIN_WO_LIST)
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

  TYPES: BEGIN OF ty_stat_txt,
           objnr TYPE j_objnr,
           txt04 TYPE tj02t-txt04,
         END OF ty_stat_txt.

  TYPES: BEGIN OF ty_status_map,
           objnr     TYPE j_objnr,
           sys_text  TYPE string,
           user_text TYPE string,
         END OF ty_status_map.

  DATA: lt_sys_txt    TYPE TABLE OF ty_stat_txt,
        lt_usr_txt    TYPE TABLE OF ty_stat_txt,
        lt_status_map TYPE HASHED TABLE OF ty_status_map WITH UNIQUE KEY objnr,
        ls_map_row    TYPE ty_status_map.

  IF lt_base_wo[] IS NOT INITIAL.
    SELECT j~objnr, t~txt04
      FROM jest AS j
      INNER JOIN tj02t AS t ON t~istat = j~stat AND t~spras = @sy-langu
      INTO TABLE @lt_sys_txt
      FOR ALL ENTRIES IN @lt_base_wo
      WHERE j~objnr = @lt_base_wo-objnr
        AND j~inact = @space
        AND j~stat LIKE 'I%'.

    SELECT j~objnr, tt~txt04
      FROM jest AS j
      INNER JOIN jsto AS o ON o~objnr = j~objnr
      INNER JOIN tj30t AS tt ON tt~stsma = o~stsma AND tt~estat = j~stat AND tt~spras = @sy-langu
      INTO TABLE @lt_usr_txt
      FOR ALL ENTRIES IN @lt_base_wo
      WHERE j~objnr = @lt_base_wo-objnr
        AND j~inact = @space
        AND j~stat LIKE 'E%'.

    LOOP AT lt_sys_txt INTO DATA(ls_s_stat).
      READ TABLE lt_status_map INTO ls_map_row WITH TABLE KEY objnr = ls_s_stat-objnr.
      IF sy-subrc = 0.
        ls_map_row-sys_text = ls_map_row-sys_text && ' ' && ls_s_stat-txt04.
        MODIFY TABLE lt_status_map FROM ls_map_row.
      ELSE.
        CLEAR ls_map_row.
        ls_map_row-objnr    = ls_s_stat-objnr.
        ls_map_row-sys_text = ls_s_stat-txt04.
        INSERT ls_map_row INTO TABLE lt_status_map.
      ENDIF.
    ENDLOOP.

    LOOP AT lt_usr_txt INTO DATA(ls_u_stat).
      READ TABLE lt_status_map INTO ls_map_row WITH TABLE KEY objnr = ls_u_stat-objnr.
      IF sy-subrc = 0.
        ls_map_row-user_text = ls_map_row-user_text && ' ' && ls_u_stat-txt04.
        MODIFY TABLE lt_status_map FROM ls_map_row.
      ELSE.
        CLEAR ls_map_row.
        ls_map_row-objnr     = ls_u_stat-objnr.
        ls_map_row-user_text = ls_u_stat-txt04.
        INSERT ls_map_row INTO TABLE lt_status_map.
      ENDIF.
    ENDLOOP.
  ENDIF.

  " Pre-fetch Master Equipment & Deskripsi untuk Base WO
  TYPES: BEGIN OF ty_equi_base,
           equnr TYPE equi-equnr,
           invnr TYPE equi-invnr,
           tplnr TYPE v_equi-tplnr,
         END OF ty_equi_base.
  DATA: lt_equi_base TYPE HASHED TABLE OF ty_equi_base WITH UNIQUE KEY equnr,
        ls_equi_base TYPE ty_equi_base.

  TYPES: BEGIN OF ty_eqkt_base,
           equnr TYPE eqkt-equnr,
           eqktx TYPE eqkt-eqktx,
         END OF ty_eqkt_base.
  DATA: lt_eqkt_base TYPE HASHED TABLE OF ty_eqkt_base WITH UNIQUE KEY equnr,
        ls_eqkt_base TYPE ty_eqkt_base.

  TYPES: BEGIN OF ty_raw_equi,
           equnr TYPE equi-equnr,
           invnr TYPE equi-invnr,
         END OF ty_raw_equi.
  DATA: lt_raw_equi TYPE TABLE OF ty_raw_equi.

  TYPES: BEGIN OF ty_raw_tplnr,
           equnr TYPE v_equi-equnr,
           tplnr TYPE v_equi-tplnr,
         END OF ty_raw_tplnr.
  DATA: lt_raw_tplnr TYPE TABLE OF ty_raw_tplnr.

  IF lt_base_wo[] IS NOT INITIAL.
    SELECT equnr, invnr FROM equi
      FOR ALL ENTRIES IN @lt_base_wo
      WHERE equnr = @lt_base_wo-equnr AND equnr <> @space
      INTO TABLE @lt_raw_equi.

    LOOP AT lt_raw_equi INTO DATA(ls_raw_eq).
      CLEAR ls_equi_base.
      ls_equi_base-equnr = ls_raw_eq-equnr.
      ls_equi_base-invnr = ls_raw_eq-invnr.
      INSERT ls_equi_base INTO TABLE lt_equi_base.
    ENDLOOP.

    SELECT equnr, tplnr FROM v_equi
      FOR ALL ENTRIES IN @lt_base_wo
      WHERE equnr = @lt_base_wo-equnr AND equnr <> @space AND datbi = '99991231'
      INTO TABLE @lt_raw_tplnr.

    LOOP AT lt_raw_tplnr INTO DATA(ls_raw_tp).
      READ TABLE lt_equi_base INTO ls_equi_base WITH TABLE KEY equnr = ls_raw_tp-equnr.
      IF sy-subrc = 0.
        ls_equi_base-tplnr = ls_raw_tp-tplnr.
        MODIFY TABLE lt_equi_base FROM ls_equi_base.
      ELSE.
        CLEAR ls_equi_base.
        ls_equi_base-equnr = ls_raw_tp-equnr.
        ls_equi_base-tplnr = ls_raw_tp-tplnr.
        INSERT ls_equi_base INTO TABLE lt_equi_base.
      ENDIF.
    ENDLOOP.

    SELECT equnr, eqktx FROM eqkt
      FOR ALL ENTRIES IN @lt_base_wo
      WHERE equnr = @lt_base_wo-equnr AND spras = @sy-langu
      INTO TABLE @DATA(lt_eqkt_b_raw).
    LOOP AT lt_eqkt_b_raw INTO DATA(ls_ekt).
      ls_eqkt_base-equnr = ls_ekt-equnr.
      ls_eqkt_base-eqktx = ls_ekt-eqktx.
      INSERT ls_eqkt_base INTO TABLE lt_eqkt_base.
    ENDLOOP.
  ENDIF.

  " ============================================================
  " BULK PRE-FETCH AFRU & RESB
  " ============================================================
  TYPES: BEGIN OF ty_afru_conf,
           aufnr TYPE afru-aufnr,
           rueck TYPE afru-rueck,
           rmzhl TYPE afru-rmzhl,
           aueru TYPE afru-aueru,
           ltxa1 TYPE afru-ltxa1,
         END OF ty_afru_conf.
  DATA: lt_afru_conf_bulk TYPE TABLE OF ty_afru_conf,
        ls_afru_conf_b    TYPE ty_afru_conf.

  TYPES: BEGIN OF ty_afru_last,
           aufnr TYPE afru-aufnr,
           aueru TYPE afru-aueru,
           ltxa1 TYPE afru-ltxa1,
         END OF ty_afru_last.
  DATA: lt_afru_last TYPE HASHED TABLE OF ty_afru_last WITH UNIQUE KEY aufnr,
        ls_afru_last  TYPE ty_afru_last.

  TYPES: BEGIN OF ty_bd_sub,
           aufnr TYPE zmaint_wo_breakd-aufnr,
         END OF ty_bd_sub.
  DATA: lt_breakd_sub TYPE HASHED TABLE OF ty_bd_sub WITH UNIQUE KEY aufnr.

  IF lt_base_wo[] IS NOT INITIAL.
    SELECT aufnr, rueck, rmzhl, aueru, ltxa1 FROM afru
      FOR ALL ENTRIES IN @lt_base_wo
      WHERE aufnr = @lt_base_wo-aufnr AND stokz = @space
      INTO TABLE @lt_afru_conf_bulk.

    SORT lt_afru_conf_bulk BY aufnr ASCENDING rueck DESCENDING rmzhl DESCENDING.

    LOOP AT lt_afru_conf_bulk INTO ls_afru_conf_b.
      READ TABLE lt_afru_last TRANSPORTING NO FIELDS WITH TABLE KEY aufnr = ls_afru_conf_b-aufnr.
      IF sy-subrc <> 0.
        ls_afru_last-aufnr = ls_afru_conf_b-aufnr.
        ls_afru_last-aueru = ls_afru_conf_b-aueru.
        ls_afru_last-ltxa1 = ls_afru_conf_b-ltxa1.
        INSERT ls_afru_last INTO TABLE lt_afru_last.
      ENDIF.
    ENDLOOP.

    SELECT aufnr FROM zmaint_wo_breakd
      FOR ALL ENTRIES IN @lt_base_wo
      WHERE aufnr = @lt_base_wo-aufnr
      INTO TABLE @lt_breakd_sub.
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

    " Fallback TPLNR dari master equipment jika TPLNR pada WO kosong
    IF <fs_base>-tplnr IS INITIAL AND <fs_base>-equnr IS NOT INITIAL.
      READ TABLE lt_equi_base INTO ls_equi_base WITH TABLE KEY equnr = <fs_base>-equnr.
      IF sy-subrc = 0 AND ls_equi_base-tplnr IS NOT INITIAL.
        <fs_base>-tplnr = ls_equi_base-tplnr.
      ENDIF.
    ENDIF.

    " Evaluasi Preventive (Z002):
    " Abaikan jika tanggal rencana mulai masih di masa depan (> sy-datum, belum waktunya mulai)
    " TETAPI jika tanggal jadwalnya sudah tiba (<= sy-datum), JANGAN di-hide!
    DATA: lv_eff_plan_date_b TYPE d.
    lv_eff_plan_date_b = <fs_base>-gstrs.
    IF lv_eff_plan_date_b IS INITIAL OR lv_eff_plan_date_b = '00000000'.
      lv_eff_plan_date_b = <fs_base>-gstrp.
    ENDIF.

    IF <fs_base>-auart = 'Z002' AND lv_eff_plan_date_b IS NOT INITIAL AND lv_eff_plan_date_b > sy-datum.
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

    " Evaluasi Status Persis 100% Mengikuti Standar admin_wo_list via TJ02T & TJ30T
    DATA: lv_b_sys_status  TYPE string,
          lv_b_user_status TYPE string.
    CLEAR: lv_b_sys_status, lv_b_user_status.

    READ TABLE lt_status_map INTO ls_map_row WITH TABLE KEY objnr = <fs_base>-objnr.
    IF sy-subrc = 0.
      lv_b_sys_status  = ls_map_row-sys_text.
      lv_b_user_status = ls_map_row-user_text.
    ENDIF.

    DATA: lv_b_auf_cl TYPE string.
    lv_b_auf_cl = <fs_base>-aufnr.
    SHIFT lv_b_auf_cl LEFT DELETING LEADING '0'.

    DATA: lv_is_submitted_b TYPE abap_bool.
    lv_is_submitted_b = abap_false.

    READ TABLE lt_breakd_sub TRANSPORTING NO FIELDS WITH TABLE KEY aufnr = <fs_base>-aufnr.
    IF sy-subrc = 0.
      lv_is_submitted_b = abap_true.
    ELSE.
      READ TABLE lt_breakd_sub TRANSPORTING NO FIELDS WITH TABLE KEY aufnr = lv_b_auf_cl.
      IF sy-subrc = 0.
        lv_is_submitted_b = abap_true.
      ENDIF.
    ENDIF.

    IF lv_is_submitted_b = abap_false.
      READ TABLE lt_afru_last INTO ls_afru_last WITH TABLE KEY aufnr = <fs_base>-aufnr.
      IF sy-subrc <> 0.
        READ TABLE lt_afru_last INTO ls_afru_last WITH TABLE KEY aufnr = lv_b_auf_cl.
      ENDIF.
      IF sy-subrc = 0.
        DATA(lv_last_conf_u) = ls_afru_last-ltxa1.
        TRANSLATE lv_last_conf_u TO UPPER CASE.
        IF ls_afru_last-aueru = 'X' OR lv_last_conf_u CS 'SELESAI' OR lv_last_conf_u CS 'COMPLETED'.
          lv_is_submitted_b = abap_true.
        ENDIF.
      ENDIF.
    ENDIF.

    IF <fs_base>-idat2 IS NOT INITIAL AND <fs_base>-idat2 <> '00000000'.
      <fs_base>-status_code = 'COMPLETED'.
    ELSEIF lv_b_sys_status CS 'TECO'.
      <fs_base>-status_code = 'COMPLETED'.
    ELSEIF ( lv_b_sys_status CS 'CNF' AND NOT lv_b_sys_status CS 'PCNF' ) OR lv_is_submitted_b = abap_true.
      <fs_base>-status_code = 'WAIT_TECO'.
    ELSEIF lv_b_user_status CS 'HOLD' OR lv_b_sys_status CS 'MSPT' OR <fs_base>-has_part = 'X'.
      <fs_base>-status_code = 'HOLD'.
    ELSEIF lv_b_sys_status CS 'PCNF' OR lv_b_user_status CS 'PROG'.
      <fs_base>-status_code = 'PROGRESS'.
    ELSE.
      IF lv_last_conf_text = 'STARTED' OR lv_last_conf_text = 'RESUMED'.
        <fs_base>-status_code = 'PROGRESS'.
      ELSE.
        <fs_base>-status_code = 'RELEASED'.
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
      IF lv_tplnr_upper CS 'METAL'.
        <fs_base>-kanban_area = 'metal'.
      ELSEIF lv_tplnr_upper CS 'SAWMILL' OR lv_tplnr_upper CS 'SLICER'.
        <fs_base>-kanban_area = 'sawmill'.
      ELSEIF lv_tplnr_upper CS 'PANELING'.
        <fs_base>-kanban_area = 'paneling'.
      ELSEIF lv_tplnr_upper CS 'OFFICE' OR lv_tplnr_upper CS 'UTILITY'
          OR lv_tplnr_upper CS 'UTILITIES' OR lv_tplnr_upper CS 'FACTORY'.
        <fs_base>-kanban_area = 'factory office'.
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
  UNASSIGN <fs_base>.

  SORT lt_base_wo BY aufnr status_code ASCENDING.
  DELETE ADJACENT DUPLICATES FROM lt_base_wo COMPARING aufnr.
  DELETE lt_base_wo WHERE status_code = 'IGNORE_DELETE'.

  gv_total_wo_created = lines( lt_base_wo ).

  IF lv_active_plant = '1000'.
    DELETE lt_base_wo WHERE tplnr IS NOT INITIAL AND tplnr NP '*1-*'.
  ELSEIF lv_active_plant = '2000'.
    DELETE lt_base_wo WHERE tplnr IS NOT INITIAL AND tplnr NP '*2-*'.
  ELSEIF lv_active_plant = '3000'.
    DELETE lt_base_wo WHERE tplnr IS NOT INITIAL AND tplnr NP '*3-*'.
  ENDIF.

  " GEDUNG: filter jenis objek (WO gedung = tanpa equipment, ada lokasi fungsional)
  IF lv_req_objek = 'GEDUNG'.
    DELETE lt_base_wo WHERE equnr IS NOT INITIAL OR tplnr IS INITIAL.
  ELSEIF lv_req_objek = 'MESIN'.
    DELETE lt_base_wo WHERE equnr IS INITIAL AND tplnr IS NOT INITIAL.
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

  TYPES: BEGIN OF ty_qmel_req,
           qmnum TYPE qmel-qmnum,
           qmnam TYPE qmel-qmnam,
           qmdat TYPE qmel-qmdat,
           mzeit TYPE qmel-mzeit,
         END OF ty_qmel_req.
  DATA: lt_qmel_req TYPE HASHED TABLE OF ty_qmel_req WITH UNIQUE KEY qmnum,
        ls_qmel_req TYPE ty_qmel_req.

  IF lt_base_wo[] IS NOT INITIAL.
    SELECT qmnum, qmnam, qmdat, mzeit FROM qmel
      FOR ALL ENTRIES IN @lt_base_wo
      WHERE qmnum = @lt_base_wo-qmnum
      INTO TABLE @lt_qmel_req.
  ENDIF.

  " GEDUNG: nama area lokasi fungsional untuk WO gedung (IFLOTX)
  TYPES: BEGIN OF ty_gdg_txt,
           tplnr TYPE iflotx-tplnr,
           pltxt TYPE iflotx-pltxt,
         END OF ty_gdg_txt.
  DATA: lt_gdg_key TYPE TABLE OF ty_gdg_txt,
        lt_gdg_txt TYPE SORTED TABLE OF ty_gdg_txt WITH NON-UNIQUE KEY tplnr,
        ls_gdg_txt TYPE ty_gdg_txt.
  LOOP AT lt_base_wo INTO DATA(ls_gdg_base) WHERE equnr IS INITIAL AND tplnr IS NOT INITIAL.
    APPEND VALUE #( tplnr = ls_gdg_base-tplnr ) TO lt_gdg_key.
  ENDLOOP.
  SORT lt_gdg_key BY tplnr.
  DELETE ADJACENT DUPLICATES FROM lt_gdg_key COMPARING tplnr.
  IF lt_gdg_key IS NOT INITIAL.
    SELECT tplnr, pltxt FROM iflotx
      FOR ALL ENTRIES IN @lt_gdg_key
      WHERE tplnr = @lt_gdg_key-tplnr AND spras = @sy-langu
      INTO TABLE @lt_gdg_txt.
  ENDIF.

  LOOP AT lt_base_wo ASSIGNING <fs_base>.
    CLEAR gs_report.
    gs_report-aufnr = <fs_base>-aufnr.
    SHIFT gs_report-aufnr LEFT DELETING LEADING '0'.
    gs_report-auart = <fs_base>-auart.
    gs_report-ingpr = <fs_base>-ingpr.
    gs_report-ktext = <fs_base>-ktext.

    gs_report-equnr = <fs_base>-equnr.
    SHIFT gs_report-equnr LEFT DELETING LEADING '0'.
    READ TABLE lt_equi_base INTO ls_equi_base WITH TABLE KEY equnr = <fs_base>-equnr.
    IF sy-subrc = 0.
      gs_report-invnr = ls_equi_base-invnr.
    ENDIF.
    READ TABLE lt_eqkt_base INTO ls_eqkt_base WITH TABLE KEY equnr = <fs_base>-equnr.
    IF sy-subrc = 0.
      gs_report-eqktx = ls_eqkt_base-eqktx.
    ELSE.
      gs_report-eqktx = '-'.
    ENDIF.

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
      WHEN 'HOLD'.
        READ TABLE lt_afru_last INTO ls_afru_last WITH TABLE KEY aufnr = <fs_base>-aufnr.
        IF sy-subrc = 0 AND ( ls_afru_last-ltxa1 CS 'HOLD-RUN' OR ls_afru_last-ltxa1 CS 'MESIN JALAN' ).
          gs_report-status_teks = 'On Hold (Running)'.
        ELSE.
          gs_report-status_teks = 'On Hold (Stopped)'.
        ENDIF.
      WHEN 'PROGRESS'.  gs_report-status_teks = 'In Progress'.
      WHEN OTHERS.      gs_report-status_teks = 'Released'.
    ENDCASE.

    gs_report-nik = <fs_base>-pernr.
    READ TABLE lt_zuser INTO ls_zuser WITH KEY nik = <fs_base>-pernr BINARY SEARCH.
    IF sy-subrc = 0. gs_report-nama_teknisi = ls_zuser-nama_karyawan. ELSE. gs_report-nama_teknisi = gs_report-nik. ENDIF.
    IF lv_is_plant1 = abap_true AND ( gs_report-nama_teknisi IS INITIAL OR gs_report-nama_teknisi = '-' OR gs_report-nama_teknisi = gs_report-nik ).
      CASE <fs_base>-kanban_area.
        WHEN 'metal'.          gs_report-nama_teknisi = 'Anas / Irfan'.
        WHEN 'WW'.             gs_report-nama_teknisi = 'Suli / Fuad'.
        WHEN 'paneling'.       gs_report-nama_teknisi = 'Rudy / Sadio'.
        WHEN 'sawmill'.        gs_report-nama_teknisi = 'Roji / Buky'.
        WHEN 'factory office'. gs_report-nama_teknisi = 'Roji / Buky / Rudi A.'.
      ENDCASE.
    ELSEIF lv_is_plant2 = abap_true AND ( gs_report-nama_teknisi IS INITIAL OR gs_report-nama_teknisi = '-' OR gs_report-nama_teknisi = gs_report-nik ).
      CASE <fs_base>-kanban_area.
        WHEN 'metal'.          gs_report-nama_teknisi = 'Anas / Irfan'.
        WHEN 'chair'.          gs_report-nama_teknisi = 'Slamet / Nasyeh'.
        WHEN 'finishing'.      gs_report-nama_teknisi = 'Eko / Judan'.
        WHEN 'packing'.        gs_report-nama_teknisi = 'Eko / Judan'.
        WHEN 'casegood'.       gs_report-nama_teknisi = 'Samsuri / Nanda / Syahrul / Topik'.
        WHEN 'factory office'. gs_report-nama_teknisi = 'Jainul'.
        WHEN 'finish good warehouse'. gs_report-nama_teknisi = 'Eko / Judan'.
      ENDCASE.
    ENDIF.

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
      IF sy-subrc = 0 AND ls_afru-iedd IS NOT INITIAL
         AND ls_afru-iedd <> '00000000'.
        lv_hold_date = ls_afru-iedd.
        lv_hold_time = ls_afru-iedz.
      ELSE.
        lv_hold_date = <fs_base>-erdat.
        lv_hold_time = '080000'.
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
        gs_report-durasi_purch_teks =
          |{ lv_jam_purch_int } Hrs { lv_mnt_purch_sisa } Mins|.
      ELSEIF lv_jam_purch_int > 0.
        gs_report-durasi_purch_teks = |{ lv_jam_purch_int } Hrs|.
      ELSEIF lv_mnt_purch_sisa > 0.
        gs_report-durasi_purch_teks = |{ lv_mnt_purch_sisa } Mins|.
      ELSE.
        gs_report-durasi_purch_teks = '0 Mins'.
      ENDIF.

      IF gs_report-durasi_purch_jam > 0.
        gv_total_purch_jam = gv_total_purch_jam +
                             gs_report-durasi_purch_jam.
        gv_total_wo_purch = gv_total_wo_purch + 1.
      ENDIF.
    ELSE.
      gs_report-durasi_purch_teks = '-'.
      gs_report-durasi_purch_jam = 0.
    ENDIF.

    " --- CARI NAMA REQUESTER ---
    DATA: lv_req_name TYPE string,
          lv_search_name TYPE string,
          lv_nt_d TYPE string,
          lv_nt_t TYPE string.

    CLEAR: lv_req_name, lv_search_name, lv_nt_d, lv_nt_t, ls_qmel_req.

    IF <fs_base>-qmnum IS NOT INITIAL.
      READ TABLE lt_qmel_req INTO ls_qmel_req WITH TABLE KEY qmnum = <fs_base>-qmnum.
      IF sy-subrc = 0 AND ls_qmel_req-qmnam IS NOT INITIAL.
        lv_search_name = ls_qmel_req-qmnam.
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

    IF ls_qmel_req-qmdat IS NOT INITIAL AND ls_qmel_req-qmdat <> '00000000'.
      lv_nt_d = |{ ls_qmel_req-qmdat+6(2) }.{ ls_qmel_req-qmdat+4(2) }.{ ls_qmel_req-qmdat(4) }|.
      IF ls_qmel_req-mzeit IS NOT INITIAL.
        lv_nt_t = |{ ls_qmel_req-mzeit(2) }:{ ls_qmel_req-mzeit+2(2) }|.
      ELSE.
        lv_nt_t = '00:00'.
      ENDIF.
      gs_report-notif_time = |{ lv_nt_d } { lv_nt_t }|.
    ELSEIF gs_report-start_time IS NOT INITIAL AND gs_report-start_time <> '-'.
      gs_report-notif_time = gs_report-start_time.
    ELSE.
      gs_report-notif_time = '-'.
    ENDIF.

    gs_report-tplnr = <fs_base>-tplnr.
    gs_report-kanban_area = <fs_base>-kanban_area.

    " GEDUNG: jenis objek & nama area
    IF <fs_base>-equnr IS INITIAL AND <fs_base>-tplnr IS NOT INITIAL.
      gs_report-objek = 'GEDUNG'.
      READ TABLE lt_gdg_txt INTO ls_gdg_txt WITH TABLE KEY tplnr = <fs_base>-tplnr.
      IF sy-subrc = 0.
        gs_report-lokasi = ls_gdg_txt-pltxt.
      ENDIF.
    ELSE.
      gs_report-objek = 'MESIN'.
    ENDIF.

    APPEND gs_report TO gt_report.
    gv_total_jam = gv_total_jam + gs_report-durasi_jam.
  ENDLOOP.

  " Sort Urutan Prioritas Status: Progress & Released di Paling Atas, lalu Hold, TECO, dan Done / Completed di Bawah
  DATA: lt_report_sorted LIKE gt_report,
        lt_grp_progress  LIKE gt_report,
        lt_grp_released  LIKE gt_report,
        lt_grp_hold      LIKE gt_report,
        lt_grp_teco      LIKE gt_report,
        lt_grp_other     LIKE gt_report.

  LOOP AT gt_report INTO gs_report.
    CASE gs_report-status_teks.
      WHEN 'In Progress'.
        APPEND gs_report TO lt_grp_progress.
      WHEN 'Released'.
        APPEND gs_report TO lt_grp_released.
      WHEN 'On Hold' OR 'On Hold (Running)' OR 'On Hold (Stopped)'.
        APPEND gs_report TO lt_grp_hold.
      WHEN 'Awaiting TECO'.
        APPEND gs_report TO lt_grp_teco.
      WHEN OTHERS.
        APPEND gs_report TO lt_grp_other.
    ENDCASE.
  ENDLOOP.

  SORT lt_grp_progress BY aufnr DESCENDING.
  SORT lt_grp_released BY aufnr DESCENDING.
  SORT lt_grp_hold     BY aufnr DESCENDING.
  SORT lt_grp_teco     BY aufnr DESCENDING.
  SORT lt_grp_other    BY aufnr DESCENDING.

  APPEND LINES OF lt_grp_progress TO lt_report_sorted.
  APPEND LINES OF lt_grp_released TO lt_report_sorted.
  APPEND LINES OF lt_grp_hold     TO lt_report_sorted.
  APPEND LINES OF lt_grp_teco     TO lt_report_sorted.
  APPEND LINES OF lt_grp_other    TO lt_report_sorted.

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
        AND a~werks = @lv_active_plant
        AND b~pernr <> @space AND b~pernr <> '00000000'
      INTO TABLE @lt_base_wo_fin.
  ELSE.
    SELECT a~aufnr, a~objnr, a~ktext, b~pernr, a~erdat
      FROM viaufks AS a
      INNER JOIN afvc AS b ON a~aufpl = b~aufpl
      WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
        AND ( a~auart = 'Z001' OR a~auart = 'Z002' OR a~auart = 'Z004' )
        AND a~equnr <> @space
        AND a~werks = @lv_active_plant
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
          lv_kurs_idr TYPE f VALUE 16200.

    DATA: lv_final_mat  TYPE p DECIMALS 0,
          lv_final_jasa TYPE p DECIMALS 0,
          lv_final_tot  TYPE p DECIMALS 0,
          lv_final_kurs TYPE p DECIMALS 0.
    DATA: lv_str_kurs TYPE string.

    DATA: lv_ktext_fin TYPE string.

    LOOP AT lt_base_wo_fin ASSIGNING FIELD-SYMBOL(<fs_wo_fin>).
      CLEAR: lv_wo_tot, lv_wo_mat, lv_wo_jasa,
             lv_kurs_idr, lv_ktext_fin.

      lv_ktext_fin = <fs_wo_fin>-ktext.
      TRANSLATE lv_ktext_fin TO UPPER CASE.

      IF lv_ktext_fin CS 'TEST' OR lv_ktext_fin CS 'COBA'.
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
        |whitespace-nowrap">#{ lv_aufnr_clean }</td>| &&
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

ELSEIF gv_tab = 'RELIABILITY'.

  CLEAR: gv_wc_tot_wc, gv_wc_avg_avail, gv_wc_crit_count, gv_wc_tot_bd,
         gv_wc_risk_crit, gv_wc_risk_warn, gv_wc_risk_norm, gv_wc_risk_good,
         gv_wc_quad_chronic, gv_wc_quad_frequent, gv_wc_quad_sporadic, gv_wc_quad_stable,
         gv_wc_top5_html, gv_wc_worst5_html, gv_wc_scatter_json, gv_wc_dist_html, gv_wc_table_html.

  DATA: lv_wc_diff_days TYPE i.
  lv_wc_diff_days = lv_sap_end - lv_sap_start + 1.
  IF lv_wc_diff_days <= 0. lv_wc_diff_days = 30. ENDIF.
  " Basis Jam Operasional Pabrik KMI: 2 Shift = 16 Jam / Hari Kerja
  DATA: lv_wc_planned_hours TYPE f.
  lv_wc_planned_hours = lv_wc_diff_days * 16.

  " 1. Master Mesin Pabrik dari V_EQUI (Hanya Mesin Produksi)
  TYPES: BEGIN OF ty_wc_master,
           equnr   TYPE equnr,
           arbpl   TYPE string,
           ktext   TYPE string,
           werks   TYPE werks_d,
           tplnr   TYPE tplnr,
           section TYPE string,
           seckey  TYPE string,
         END OF ty_wc_master.
  DATA: lt_wc_master TYPE TABLE OF ty_wc_master,
        ls_wc_master TYPE ty_wc_master.

  TYPES: BEGIN OF ty_equi_rec,
           equnr TYPE equnr,
           eqktx TYPE ktx01,
           ppsid TYPE crhd-objid,
           invnr TYPE equi-invnr,
           iwerk TYPE iwerk,
           tplnr TYPE tplnr,
         END OF ty_equi_rec.
  DATA: lt_equi_raw TYPE TABLE OF ty_equi_rec.

  SELECT a~equnr, b~eqktx, a~ppsid, c~invnr, a~iwerk, a~tplnr
    FROM v_equi AS a
    LEFT OUTER JOIN eqkt AS b ON a~equnr = b~equnr AND b~spras = @sy-langu
    LEFT OUTER JOIN equi AS c ON a~equnr = c~equnr
    WHERE a~datbi = '99991231'
      AND a~iwerk = @lv_active_plant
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

    DATA: lv_m_floc_u TYPE string, lv_m_txt_u TYPE string.
    DATA: lv_sec_name TYPE string, lv_sec_key TYPE string.
    lv_m_floc_u = ls_eq_item-tplnr. TRANSLATE lv_m_floc_u TO UPPER CASE.
    lv_m_txt_u = ls_eq_item-eqktx. TRANSLATE lv_m_txt_u TO UPPER CASE.

    IF lv_active_plant = '1000'.
      IF lv_m_floc_u CS 'OFFICE' OR lv_m_floc_u CS 'UTIL'
         OR lv_m_floc_u CS 'GENSET' OR lv_m_floc_u CS 'KOMPRESOR'
         OR lv_m_txt_u CS 'GENSET' OR lv_m_txt_u CS 'KOMPRESOR'
         OR lv_m_txt_u CS 'COMPRESSOR' OR lv_m_txt_u CS 'BOILER'
         OR lv_m_txt_u CS 'DUST COLLECTOR' OR lv_m_txt_u CS 'CHILLER'
         OR lv_m_txt_u CS 'TRAFO' OR lv_m_txt_u CS 'TRANSFORMATOR'
         OR lv_m_txt_u CS 'POMPA' OR lv_m_txt_u CS 'PUMP'
         OR lv_m_txt_u CS 'HYDRANT' OR lv_m_txt_u CS 'PANEL LISTRIK'
         OR lv_m_txt_u CS 'KELISTRIKAN' OR lv_m_txt_u CS 'OFFICE'
         OR lv_m_txt_u CS 'KANTOR' OR lv_m_txt_u CS 'BLOWER'
         OR lv_m_txt_u CS 'EXHAUST' OR lv_m_txt_u CS 'FORKLIFT'.
        lv_sec_name = 'Factory Office & Util'. lv_sec_key = 'OFFICE'.
      ELSEIF lv_m_floc_u CS 'PANEL' OR lv_m_floc_u CS 'PLYWOOD'
             OR lv_m_txt_u CS 'PANEL' OR lv_m_txt_u CS 'BEAM SAW'
             OR lv_m_txt_u CS 'EDGE BAND' OR lv_m_txt_u CS 'EDGING'
             OR lv_m_txt_u CS 'BORING' OR lv_m_txt_u CS 'VACUUM PRESS'
             OR lv_m_txt_u CS 'HOT PRESS' OR lv_m_txt_u CS 'LAMINAT'
             OR lv_m_txt_u CS 'GLUE SPREADER'.
        lv_sec_name = 'Section Paneling'. lv_sec_key = 'PANEL'.
      ELSEIF lv_m_floc_u CS 'SAWMILL' OR lv_m_floc_u CS 'SLICER'
             OR lv_m_txt_u CS 'SAWMILL' OR lv_m_txt_u CS 'SLICER'
             OR lv_m_txt_u CS 'BAND SAWMILL' OR lv_m_txt_u CS 'ROTARY'
             OR lv_m_txt_u CS 'CARRIAGE' OR lv_m_txt_u CS 'DEBARKER'.
        lv_sec_name = 'Sawmill & Slicer'. lv_sec_key = 'SAWMILL'.
      ELSE.
        lv_sec_name = 'Wood Working (WW)'. lv_sec_key = 'WW'.
      ENDIF.
    ELSE.
      IF lv_m_floc_u CS 'METAL' OR lv_m_txt_u CS 'METAL'
         OR lv_m_txt_u CS 'BUBUT' OR lv_m_txt_u CS 'MILLING'
         OR lv_m_txt_u CS 'LATHE' OR lv_m_txt_u CS 'LAS'
         OR lv_m_txt_u CS 'WELD' OR lv_m_txt_u CS 'GRIND'
         OR lv_m_txt_u CS 'GERINDA' OR lv_m_txt_u CS 'BENDING'
         OR lv_m_txt_u CS 'TEKUK' OR lv_m_txt_u CS 'SHEARING'
         OR lv_m_txt_u CS 'BOR DUDUK' OR lv_m_txt_u CS 'DRILL'.
        lv_sec_name = 'Section Metal'. lv_sec_key = 'METAL'.
      ELSEIF lv_m_floc_u CS 'CHAIR' OR lv_m_txt_u CS 'CHAIR'.
        lv_sec_name = 'Chair Section'. lv_sec_key = 'CHAIR'.
      ELSEIF lv_m_floc_u CS 'FINISHING' OR lv_m_floc_u CS 'SPRAY'
             OR lv_m_floc_u CS 'CAT' OR lv_m_floc_u CS 'PAINT'.
        lv_sec_name = 'Finishing Section'. lv_sec_key = 'FINISHING'.
      ELSEIF lv_m_floc_u CS 'CARTON' OR lv_m_floc_u CS 'PACKING'
             OR lv_m_floc_u CS 'BOX'.
        lv_sec_name = 'Carton Box & Packing'. lv_sec_key = 'CARTON'.
      ELSEIF lv_m_floc_u CS 'OFFICE' OR lv_m_floc_u CS 'UTIL'
             OR lv_m_floc_u CS 'GENSET' OR lv_m_floc_u CS 'KOMPRESOR'.
        lv_sec_name = 'Office & Utilities'. lv_sec_key = 'OFFICE'.
      ELSE.
        lv_sec_name = 'Casegood Section'. lv_sec_key = 'CASEGOOD'.
      ENDIF.
    ENDIF.

    CLEAR ls_wc_master.
    ls_wc_master-equnr   = ls_eq_item-equnr.
    ls_wc_master-arbpl   = lv_disp_code.
    ls_wc_master-ktext   = ls_eq_item-eqktx.
    ls_wc_master-werks   = ls_eq_item-iwerk.
    ls_wc_master-tplnr   = ls_eq_item-tplnr.
    ls_wc_master-section = lv_sec_name.
    ls_wc_master-seckey  = lv_sec_key.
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
           auart TYPE viaufks-auart,
           equnr TYPE viaufks-equnr,
           qmnum TYPE viaufks-qmnum,
           ingpr TYPE viaufks-ingpr,
           ktext TYPE viaufks-ktext,
           erdat TYPE viaufks-erdat,
           idat2 TYPE viaufks-idat2,
           aufpl TYPE viaufks-aufpl,
           ernam TYPE viaufks-ernam,
         END OF ty_wc_raw_wo_r.
  DATA: lt_wc_raw_wo_r TYPE TABLE OF ty_wc_raw_wo_r.

  SELECT aufnr, auart, equnr, qmnum, ingpr, ktext, erdat, idat2, aufpl,
         ernam
    FROM viaufks
    WHERE werks = @lv_active_plant
      AND erdat BETWEEN @lv_sap_start AND @lv_sap_end
      AND equnr <> @space
    INTO TABLE @lt_wc_raw_wo_r.

  " Filter data testing/dummy (Testing, Coba, Trial, Kelvin, David)
  DELETE lt_wc_raw_wo_r WHERE ktext CS 'TEST'
                           OR ktext CS 'COBA'
                           OR ktext CS 'TRIAL'
                           OR ktext CS 'BUATAN'
                           OR ernam CS 'DAVID'
                           OR ernam CS 'KELVIN'.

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
           ernam TYPE viqmel-ernam,
         END OF ty_qmel_down_wc.
  DATA: lt_qmel_wc TYPE TABLE OF ty_qmel_down_wc,
        ls_qmel_wc TYPE ty_qmel_down_wc.

  SELECT qmnum, aufnr, equnr, qmtxt, ingrp, ausvn, auztv,
         ausbs, auztb, qmdat, ernam
    FROM viqmel
    WHERE qmdat BETWEEN @lv_sap_start AND @lv_sap_end
      AND equnr <> @space
      AND iwerk = @lv_active_plant
    INTO TABLE @lt_qmel_wc.

  " Filter notifikasi testing/dummy
  DELETE lt_qmel_wc WHERE qmtxt CS 'TEST'
                       OR qmtxt CS 'COBA'
                       OR qmtxt CS 'TRIAL'
                       OR qmtxt CS 'BUATAN'
                       OR ernam CS 'DAVID'
                       OR ernam CS 'KELVIN'.

  IF lt_qmel_wc[] IS NOT INITIAL.
    TYPES: BEGIN OF ty_miss_aufnr_r,
             aufnr TYPE aufnr,
           END OF ty_miss_aufnr_r.
    DATA: lt_miss_aufnr_r TYPE TABLE OF ty_miss_aufnr_r.
    LOOP AT lt_qmel_wc INTO DATA(ls_qm_chk_r) WHERE aufnr IS NOT INITIAL.
      READ TABLE lt_wc_raw_wo_r TRANSPORTING NO FIELDS
        WITH KEY aufnr = ls_qm_chk_r-aufnr.
      IF sy-subrc <> 0.
        APPEND VALUE #( aufnr = ls_qm_chk_r-aufnr ) TO lt_miss_aufnr_r.
      ENDIF.
    ENDLOOP.
    SORT lt_miss_aufnr_r BY aufnr.
    DELETE ADJACENT DUPLICATES FROM lt_miss_aufnr_r COMPARING aufnr.
    IF lt_miss_aufnr_r[] IS NOT INITIAL.
      SELECT aufnr, auart, equnr, qmnum, ingpr, ktext, erdat, idat2,
             aufpl, ernam
        FROM viaufks
        FOR ALL ENTRIES IN @lt_miss_aufnr_r
        WHERE aufnr = @lt_miss_aufnr_r-aufnr
        APPENDING TABLE @lt_wc_raw_wo_r.

      DELETE lt_wc_raw_wo_r WHERE ktext CS 'TEST'
                               OR ktext CS 'COBA'
                               OR ktext CS 'TRIAL'
                               OR ktext CS 'BUATAN'
                               OR ernam CS 'DAVID'
                               OR ernam CS 'KELVIN'.
    ENDIF.
  ENDIF.

  TYPES: BEGIN OF ty_zmaint_bd,
           aufnr       TYPE aufnr,
           planner_grp TYPE ingrp,
           sub_kat     TYPE char40,
           catatan     TYPE char100,
         END OF ty_zmaint_bd.
  DATA: lt_zmaint_bd TYPE HASHED TABLE OF ty_zmaint_bd
        WITH UNIQUE KEY aufnr.

  IF lt_wc_raw_wo_r[] IS NOT INITIAL.
    SELECT aufnr, planner_grp, sub_kat, catatan
      FROM zmaint_wo_breakd
      FOR ALL ENTRIES IN @lt_wc_raw_wo_r
      WHERE aufnr = @lt_wc_raw_wo_r-aufnr
      INTO TABLE @lt_zmaint_bd.
  ENDIF.

  TYPES: BEGIN OF ty_wc_wo_hours,
           aufnr TYPE aufnr,
           hours TYPE f,
         END OF ty_wc_wo_hours.
  DATA: lt_wc_wo_hours TYPE HASHED TABLE OF ty_wc_wo_hours WITH UNIQUE KEY aufnr,
        ls_wc_wo_hours TYPE ty_wc_wo_hours.

  IF lt_wc_raw_wo_r[] IS NOT INITIAL.
    TYPES: BEGIN OF ty_wc_raw_afru_r,
             aufnr TYPE afru-aufnr,
             pernr TYPE afru-pernr,
             ismnw TYPE afru-ismnw,
             ismnu TYPE afru-ismnu,
           END OF ty_wc_raw_afru_r.
    DATA: lt_wc_raw_afru_r TYPE TABLE OF ty_wc_raw_afru_r.

    SELECT aufnr, pernr, ismnw, ismnu
      FROM afru
      FOR ALL ENTRIES IN @lt_wc_raw_wo_r
      WHERE aufnr = @lt_wc_raw_wo_r-aufnr
        AND stokz = @space
      INTO TABLE @lt_wc_raw_afru_r.

    " 2a. Pre-aggregate hours from lt_wc_raw_afru_r into lt_wc_wo_hours in single pass O(M)
    LOOP AT lt_wc_raw_afru_r INTO DATA(ls_rafru_r).
      DATA: lv_jam_single_r TYPE f.
      IF ls_rafru_r-ismnu = 'MIN'.
        lv_jam_single_r = ls_rafru_r-ismnw / 60.
      ELSEIF ls_rafru_r-ismnu = 'HR' OR ls_rafru_r-ismnu = 'H'.
        lv_jam_single_r = ls_rafru_r-ismnw.
      ELSE.
        lv_jam_single_r = ls_rafru_r-ismnw / 60.
      ENDIF.

      READ TABLE lt_wc_wo_hours ASSIGNING FIELD-SYMBOL(<fs_uwh>)
        WITH TABLE KEY aufnr = ls_rafru_r-aufnr.
      IF sy-subrc = 0.
        <fs_uwh>-hours = <fs_uwh>-hours + lv_jam_single_r.
      ELSE.
        CLEAR ls_wc_wo_hours.
        ls_wc_wo_hours-aufnr = ls_rafru_r-aufnr.
        ls_wc_wo_hours-hours = lv_jam_single_r.
        INSERT ls_wc_wo_hours INTO TABLE lt_wc_wo_hours.
      ENDIF.
    ENDLOOP.

    " 2b. Map hours to equipment lt_wc_eq_afru_r in single pass O(N)
    LOOP AT lt_wc_raw_wo_r INTO DATA(ls_rwo_r).
      READ TABLE lt_wc_wo_hours INTO ls_wc_wo_hours
        WITH TABLE KEY aufnr = ls_rwo_r-aufnr.
      IF sy-subrc = 0 AND ls_wc_wo_hours-hours > 0.
        READ TABLE lt_wc_eq_afru_r ASSIGNING FIELD-SYMBOL(<fs_wea_r>)
          WITH TABLE KEY equnr = ls_rwo_r-equnr.
        IF sy-subrc = 0.
          <fs_wea_r>-total_jam = <fs_wea_r>-total_jam + ls_wc_wo_hours-hours.
        ELSE.
          CLEAR ls_wc_eq_afru_r.
          ls_wc_eq_afru_r-equnr = ls_rwo_r-equnr.
          ls_wc_eq_afru_r-total_jam = ls_wc_wo_hours-hours.
          INSERT ls_wc_eq_afru_r INTO TABLE lt_wc_eq_afru_r.
        ENDIF.
      ENDIF.
    ENDLOOP.

    TYPES: BEGIN OF ty_afvc_tech_r,
             aufpl TYPE afvc-aufpl,
             pernr TYPE afvc-pernr,
           END OF ty_afvc_tech_r.
    DATA: lt_afvc_tech_r TYPE TABLE OF ty_afvc_tech_r,
          ls_afvc_tech_r TYPE ty_afvc_tech_r.

    SELECT aufpl, pernr
      FROM afvc
      FOR ALL ENTRIES IN @lt_wc_raw_wo_r
      WHERE aufpl = @lt_wc_raw_wo_r-aufpl
        AND pernr <> @space AND pernr <> '00000000'
      INTO TABLE @lt_afvc_tech_r.

    TYPES: BEGIN OF ty_zuser_rel,
             nik           TYPE zuser_maint-nik,
             nama_karyawan TYPE zuser_maint-nama_karyawan,
           END OF ty_zuser_rel.
    DATA: lt_zuser_rel TYPE HASHED TABLE OF ty_zuser_rel
                       WITH UNIQUE KEY nik,
          ls_zuser_rel TYPE ty_zuser_rel.

    SELECT nik, nama_karyawan FROM zuser_maint
      INTO TABLE @lt_zuser_rel.

    " Identifikasi NIK dummy teknisi (Kelvin Erlangga / David Rizaldy)
    DATA: lr_dum_nik TYPE RANGE OF zuser_maint-nik,
          ls_dum_nik LIKE LINE OF lr_dum_nik.
    LOOP AT lt_zuser_rel INTO ls_zuser_rel.
      DATA(lv_dnm_chk) = ls_zuser_rel-nama_karyawan.
      TRANSLATE lv_dnm_chk TO UPPER CASE.
      IF lv_dnm_chk CS 'KELVIN' OR lv_dnm_chk CS 'DAVID RIZALDY'
         OR lv_dnm_chk CS 'DANIEL KURNIA'.
        ls_dum_nik-sign = 'I'. ls_dum_nik-option = 'EQ'.
        ls_dum_nik-low = ls_zuser_rel-nik.
        APPEND ls_dum_nik TO lr_dum_nik.
      ENDIF.
    ENDLOOP.

    " Hapus konfirmasi dan operasi teknisi dummy dari pool WO
    IF lr_dum_nik IS NOT INITIAL.
      LOOP AT lt_wc_raw_afru_r INTO DATA(ls_d_afru)
        WHERE pernr IN lr_dum_nik.
        DELETE lt_wc_raw_wo_r WHERE aufnr = ls_d_afru-aufnr.
        DELETE lt_qmel_wc WHERE aufnr = ls_d_afru-aufnr.
        DELETE lt_wc_wo_hours WHERE aufnr = ls_d_afru-aufnr.
      ENDLOOP.
      LOOP AT lt_afvc_tech_r INTO DATA(ls_d_afvc)
        WHERE pernr IN lr_dum_nik.
        READ TABLE lt_wc_raw_wo_r INTO DATA(ls_d_rwo)
          WITH KEY aufpl = ls_d_afvc-aufpl.
        IF sy-subrc = 0.
          DELETE lt_wc_raw_wo_r WHERE aufnr = ls_d_rwo-aufnr.
          DELETE lt_qmel_wc WHERE aufnr = ls_d_rwo-aufnr.
          DELETE lt_wc_wo_hours WHERE aufnr = ls_d_rwo-aufnr.
        ENDIF.
      ENDLOOP.
    ENDIF.

    TYPES: BEGIN OF ty_wc_wo_tech,
             aufnr TYPE aufnr,
             name  TYPE string,
           END OF ty_wc_wo_tech.
    DATA: lt_wc_wo_tech TYPE HASHED TABLE OF ty_wc_wo_tech
                        WITH UNIQUE KEY aufnr,
          ls_wc_wo_tech TYPE ty_wc_wo_tech.

    " First pass: collect from AFRU confirmations in single pass O(M)
    LOOP AT lt_wc_raw_afru_r INTO DATA(ls_rafru_t)
      WHERE pernr <> space AND pernr <> '00000000'.
      READ TABLE lt_wc_wo_tech TRANSPORTING NO FIELDS
        WITH TABLE KEY aufnr = ls_rafru_t-aufnr.
      IF sy-subrc <> 0.
        READ TABLE lt_zuser_rel INTO ls_zuser_rel
          WITH TABLE KEY nik = ls_rafru_t-pernr.
        IF sy-subrc = 0 AND ls_zuser_rel-nama_karyawan IS NOT INITIAL.
          CLEAR ls_wc_wo_tech.
          ls_wc_wo_tech-aufnr = ls_rafru_t-aufnr.
          ls_wc_wo_tech-name  = ls_zuser_rel-nama_karyawan.
          INSERT ls_wc_wo_tech INTO TABLE lt_wc_wo_tech.
        ENDIF.
      ENDIF.
    ENDLOOP.

    " Second pass: collect from AFVC operations in single pass O(K)
    IF lt_afvc_tech_r IS NOT INITIAL.
      TYPES: BEGIN OF ty_aufpl_tech,
               aufpl TYPE afvc-aufpl,
               name  TYPE string,
             END OF ty_aufpl_tech.
      DATA: lt_aufpl_tech TYPE HASHED TABLE OF ty_aufpl_tech
                          WITH UNIQUE KEY aufpl.
      LOOP AT lt_afvc_tech_r INTO DATA(ls_afvc_t)
        WHERE pernr <> space AND pernr <> '00000000'.
        READ TABLE lt_aufpl_tech TRANSPORTING NO FIELDS
          WITH TABLE KEY aufpl = ls_afvc_t-aufpl.
        IF sy-subrc <> 0.
          READ TABLE lt_zuser_rel INTO ls_zuser_rel
            WITH TABLE KEY nik = ls_afvc_t-pernr.
          IF sy-subrc = 0 AND ls_zuser_rel-nama_karyawan IS NOT INITIAL.
            INSERT VALUE #( aufpl = ls_afvc_t-aufpl
                            name  = ls_zuser_rel-nama_karyawan )
              INTO TABLE lt_aufpl_tech.
          ENDIF.
        ENDIF.
      ENDLOOP.

      LOOP AT lt_wc_raw_wo_r INTO DATA(ls_wtech_wo)
        WHERE aufpl IS NOT INITIAL.
        READ TABLE lt_wc_wo_tech TRANSPORTING NO FIELDS
          WITH TABLE KEY aufnr = ls_wtech_wo-aufnr.
        IF sy-subrc <> 0.
          READ TABLE lt_aufpl_tech INTO DATA(ls_atech)
            WITH TABLE KEY aufpl = ls_wtech_wo-aufpl.
          IF sy-subrc = 0.
            INSERT VALUE #( aufnr = ls_wtech_wo-aufnr
                            name  = ls_atech-name )
              INTO TABLE lt_wc_wo_tech.
          ENDIF.
        ENDIF.
      ENDLOOP.
    ENDIF.
  ENDIF.

  " Identifikasi Breakdown yang Sedang AKTIF / OPEN (idat2 masih kosong)
  TYPES: BEGIN OF ty_wc_act_bd_r,
           equnr TYPE equnr,
           count TYPE i,
         END OF ty_wc_act_bd_r.
  DATA: lt_wc_act_bd_r TYPE HASHED TABLE OF ty_wc_act_bd_r
                        WITH UNIQUE KEY equnr,
        ls_wc_act_bd_r TYPE ty_wc_act_bd_r.

  LOOP AT lt_wc_raw_wo_r INTO DATA(ls_raw_act).
    IF ls_raw_act-idat2 IS INITIAL OR ls_raw_act-idat2 = '00000000'.
      READ TABLE lt_wc_act_bd_r ASSIGNING FIELD-SYMBOL(<fs_act_r>)
        WITH TABLE KEY equnr = ls_raw_act-equnr.
      IF sy-subrc = 0.
        <fs_act_r>-count = <fs_act_r>-count + 1.
      ELSE.
        CLEAR ls_wc_act_bd_r.
        ls_wc_act_bd_r-equnr = ls_raw_act-equnr.
        ls_wc_act_bd_r-count = 1.
        INSERT ls_wc_act_bd_r INTO TABLE lt_wc_act_bd_r.
      ENDIF.
    ENDIF.
  ENDLOOP.

  LOOP AT lt_qmel_wc INTO DATA(ls_act_qm) WHERE aufnr IS INITIAL.
    IF ls_act_qm-ausbs IS INITIAL OR ls_act_qm-ausbs = '00000000'.
      READ TABLE lt_wc_act_bd_r ASSIGNING <fs_act_r>
        WITH TABLE KEY equnr = ls_act_qm-equnr.
      IF sy-subrc = 0.
        <fs_act_r>-count = <fs_act_r>-count + 1.
      ELSE.
        CLEAR ls_wc_act_bd_r.
        ls_wc_act_bd_r-equnr = ls_act_qm-equnr.
        ls_wc_act_bd_r-count = 1.
        INSERT ls_wc_act_bd_r INTO TABLE lt_wc_act_bd_r.
      ENDIF.
    ENDIF.
  ENDLOOP.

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
    READ TABLE lt_wc_master TRANSPORTING NO FIELDS
      WITH KEY equnr = ls_qmel_wc-equnr BINARY SEARCH.
    IF sy-subrc <> 0.
      CONTINUE.
    ENDIF.

    DATA(lv_qm_chk_u) = ls_qmel_wc-qmtxt.
    TRANSLATE lv_qm_chk_u TO UPPER CASE.
    IF lv_qm_chk_u CS 'TEST' OR lv_qm_chk_u CS 'COBA'
       OR lv_qm_chk_u CS 'TRIAL' OR lv_qm_chk_u CS 'BUATAN'
       OR ls_qmel_wc-ernam CS 'DAVID' OR ls_qmel_wc-ernam CS 'KELVIN'.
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
           act_bd      TYPE i,
           downtime    TYPE f,
           avail_pct   TYPE f,
           mttr        TYPE f,
           mtbf        TYPE f,
           health      TYPE string,
           badge_class TYPE string,
           quadrant    TYPE string,
           section     TYPE string,
           seckey      TYPE string,
         END OF ty_wc_stat.
  DATA: lt_wc_stat TYPE TABLE OF ty_wc_stat,
        ls_wc_stat TYPE ty_wc_stat.

  DATA: lv_sum_avail TYPE f VALUE 0,
        lv_total_wc_count TYPE i VALUE 0.

  gv_wc_tot_bd = 0.

  LOOP AT lt_wc_master INTO ls_wc_master.
    CLEAR ls_wc_stat.
    ls_wc_stat-equnr   = ls_wc_master-equnr.
    ls_wc_stat-arbpl   = ls_wc_master-arbpl.
    ls_wc_stat-ktext   = ls_wc_master-ktext.
    ls_wc_stat-section = ls_wc_master-section.
    ls_wc_stat-seckey  = ls_wc_master-seckey.

    READ TABLE lt_bd_agg_wc INTO ls_bd_agg_wc WITH KEY equnr = ls_wc_master-equnr.
    IF sy-subrc = 0.
      ls_wc_stat-bd_count = ls_bd_agg_wc-freq.
      ls_wc_stat-downtime = ls_bd_agg_wc-downtime.
      gv_wc_tot_bd = gv_wc_tot_bd + ls_bd_agg_wc-freq.
    ELSE.
      ls_wc_stat-bd_count = 0.
      ls_wc_stat-downtime = 0.
    ENDIF.

    READ TABLE lt_wc_act_bd_r INTO ls_wc_act_bd_r
      WITH TABLE KEY equnr = ls_wc_master-equnr.
    IF sy-subrc = 0.
      ls_wc_stat-act_bd = ls_wc_act_bd_r-count.
    ELSE.
      ls_wc_stat-act_bd = 0.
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

    " Klasifikasi 4 Kuadran Perilaku Mesin (Frequency vs Downtime)
    " Threshold: Sering >= 3x breakdown, Lama >= 15 Jam downtime
    IF ls_wc_stat-bd_count >= 3 AND ls_wc_stat-downtime >= 15.
      ls_wc_stat-quadrant = 'CHRONIC'.
      gv_wc_quad_chronic = gv_wc_quad_chronic + 1.
    ELSEIF ls_wc_stat-bd_count >= 3 AND ls_wc_stat-downtime < 15.
      ls_wc_stat-quadrant = 'FREQUENT'.
      gv_wc_quad_frequent = gv_wc_quad_frequent + 1.
    ELSEIF ls_wc_stat-bd_count < 3 AND ls_wc_stat-downtime >= 15.
      ls_wc_stat-quadrant = 'SPORADIC'.
      gv_wc_quad_sporadic = gv_wc_quad_sporadic + 1.
    ELSE.
      ls_wc_stat-quadrant = 'STABLE'.
      gv_wc_quad_stable = gv_wc_quad_stable + 1.
    ENDIF.

    lv_sum_avail = lv_sum_avail + ls_wc_stat-avail_pct.
    lv_total_wc_count = lv_total_wc_count + 1.

    APPEND ls_wc_stat TO lt_wc_stat.
  ENDLOOP.

  gv_wc_tot_wc = lv_total_wc_count.

  " Hitung Availability Riil: Fokus ke Unit yang Mengalami Insiden Breakdown
  DATA: lv_sum_avail_bd TYPE f VALUE 0,
        lv_cnt_avail_bd TYPE i VALUE 0.

  LOOP AT lt_wc_stat INTO ls_wc_stat.
    IF ls_wc_stat-bd_count > 0.
      lv_sum_avail_bd = lv_sum_avail_bd + ls_wc_stat-avail_pct.
      lv_cnt_avail_bd = lv_cnt_avail_bd + 1.
    ENDIF.
  ENDLOOP.

  IF lv_cnt_avail_bd > 0.
    DATA: lv_bd_avail_p TYPE p DECIMALS 1.
    lv_bd_avail_p = lv_sum_avail_bd / lv_cnt_avail_bd.
    gv_wc_avg_avail = |{ lv_bd_avail_p }|.
  ELSEIF lv_total_wc_count > 0.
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

      DATA: lv_esc_ktext TYPE string.
      CLEAR lv_eq_clean.
      lv_esc_ktext = ls_wc_stat-ktext.
      REPLACE ALL OCCURRENCES OF `'` IN lv_esc_ktext WITH ` `.
      REPLACE ALL OCCURRENCES OF `"` IN lv_esc_ktext WITH ` `.
      REPLACE ALL OCCURRENCES OF `\` IN lv_esc_ktext WITH ` `.
      CONDENSE lv_esc_ktext.

      lv_eq_clean = ls_wc_stat-equnr.
      SHIFT lv_eq_clean LEFT DELETING LEADING '0'.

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
        |  <div class="text-right shrink-0 ml-2 flex flex-col items-end gap-1.5">| &&
        |<button type="button" | &&
        |onclick="openEquipmentWoModal('{ lv_eq_clean }', '{ lv_esc_ktext }', '{ ls_wc_stat-arbpl }', { ls_wc_stat-bd_count })" | &&
        |title="Buka rincian { ls_wc_stat-bd_count } insiden breakdown mesin { ls_wc_stat-arbpl }" | &&
        |class="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-xl | &&
        |bg-rose-600 hover:bg-rose-700 active:scale-95 text-white font-black text-xs | &&
        |shadow-xs hover:shadow-md transition-all cursor-pointer group">| &&
        |      <span class="font-mono">{ ls_wc_stat-bd_count }x</span>| &&
        |      <span class="text-[10px] font-bold opacity-90 border-l border-white/30 pl-1.5">Lihat WO</span>| &&
        |      <i class="fas fa-chevron-right text-[8px] group-hover:translate-x-0.5 transition-transform"></i>| &&
        |    </button>| &&
        |    <p class="text-[11px] text-slate-500 font-semibold">{ lv_down_jam_txt } | &&
        |      <span class="text-slate-300">&middot;</span> av { lv_av_str }</p>| &&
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
    DATA: lv_js_item TYPE string, lv_clean_nm TYPE string, lv_p_down_sc TYPE p DECIMALS 1,
          lv_p_down_str TYPE string.
    lv_clean_nm = ls_wc_stat-ktext.
    REPLACE ALL OCCURRENCES OF `'` IN lv_clean_nm WITH ` `.
    REPLACE ALL OCCURRENCES OF `"` IN lv_clean_nm WITH ` `.
    CONDENSE lv_clean_nm.
    lv_p_down_sc  = ls_wc_stat-downtime.
    lv_p_down_str = |{ lv_p_down_sc NUMBER = RAW }|.
    lv_js_item = |\{ x: { ls_wc_stat-bd_count }, y: { lv_p_down_str }, name: '{ lv_clean_nm }', code: '{ ls_wc_stat-arbpl }', health: '{ ls_wc_stat-health }', quadrant: '{ ls_wc_stat-quadrant }' \}|.
    IF gv_wc_scatter_json IS INITIAL.
      gv_wc_scatter_json = lv_js_item.
    ELSE.
      gv_wc_scatter_json = gv_wc_scatter_json && |, | && lv_js_item.
    ENDIF.
  ENDLOOP.

  " 7. Kategori Gangguan Downtime & Sub-Kategori Kerusakan
  TYPES: BEGIN OF ty_dist_cat,
           id    TYPE i,
           name  TYPE string,
           color TYPE string,
           icon  TYPE string,
           count TYPE i,
           down  TYPE f,
         END OF ty_dist_cat.
  DATA: lt_dist_cat TYPE TABLE OF ty_dist_cat,
        ls_dist_cat TYPE ty_dist_cat.

  lt_dist_cat = VALUE #(
    ( id = 1  name = 'Mechanical Failure'     color = '#0284c7' icon = 'fa-cogs'                count = 0 down = 0 )
    ( id = 2  name = 'Electrical'             color = '#db2777' icon = 'fa-bolt'                count = 0 down = 0 )
    ( id = 3  name = 'Tool Damage / Pahat'    color = '#64748b' icon = 'fa-cut'                 count = 0 down = 0 )
    ( id = 4  name = 'Hydraulic / Pneumatic'  color = '#2563eb' icon = 'fa-wind'                count = 0 down = 0 )
    ( id = 5  name = 'Operator / Human Error' color = '#9333ea' icon = 'fa-user-xmark'          count = 0 down = 0 )
    ( id = 6  name = 'Software / CNC Error'   color = '#ca8a04' icon = 'fa-microchip'           count = 0 down = 0 )
    ( id = 7  name = 'Sensor / Encoder'       color = '#ea580c' icon = 'fa-satellite-dish'      count = 0 down = 0 )
    ( id = 8  name = 'Power Interruption'     color = '#dc2626' icon = 'fa-plug-circle-xmark'   count = 0 down = 0 )
    ( id = 9  name = 'Airmatic'               color = '#06b6d4' icon = 'fa-gauge-high'          count = 0 down = 0 )
    ( id = 10 name = 'Electronic'             color = '#8b5cf6' icon = 'fa-server'              count = 0 down = 0 )
    ( id = 11 name = 'Electrometer'           color = '#f97316' icon = 'fa-temperature-arrow-up' count = 0 down = 0 )
  ).

  TYPES: BEGIN OF ty_dist_sub_cat,
           cat_id   TYPE i,
           sub_name TYPE string,
           count    TYPE i,
           down     TYPE f,
         END OF ty_dist_sub_cat.
  DATA: lt_dist_sub_cat TYPE TABLE OF ty_dist_sub_cat.

  " Proses seluruh insiden breakdown dari notifikasi (VIQMEL) yang terhubung ke Work Order & AFRU
  TYPES: BEGIN OF ty_processed_aufnr,
           aufnr TYPE aufnr,
         END OF ty_processed_aufnr.
  DATA: lt_processed_aufnr TYPE HASHED TABLE OF ty_processed_aufnr WITH UNIQUE KEY aufnr.

  TYPES: BEGIN OF ty_eq_wo_item,
           equnr     TYPE string,
           json_item TYPE string,
         END OF ty_eq_wo_item.
  DATA: lt_eq_wo_items TYPE TABLE OF ty_eq_wo_item.

  LOOP AT lt_qmel_wc INTO DATA(ls_qmel_item).
    READ TABLE lt_wc_master TRANSPORTING NO FIELDS WITH KEY equnr = ls_qmel_item-equnr BINARY SEARCH.
    IF sy-subrc <> 0.
      CONTINUE.
    ENDIF.

    " 1. Cari AUFNR jika belum tercatat di notifikasi
    DATA: lv_cur_aufnr TYPE aufnr.
    CLEAR lv_cur_aufnr.
    lv_cur_aufnr = ls_qmel_item-aufnr.
    IF lv_cur_aufnr IS INITIAL AND ls_qmel_item-qmnum IS NOT INITIAL.
      READ TABLE lt_wc_raw_wo_r INTO DATA(ls_rwo_match) WITH KEY qmnum = ls_qmel_item-qmnum.
      IF sy-subrc = 0.
        lv_cur_aufnr = ls_rwo_match-aufnr.
      ENDIF.
    ENDIF.

    IF lv_cur_aufnr IS NOT INITIAL.
      INSERT VALUE #( aufnr = lv_cur_aufnr ) INTO TABLE lt_processed_aufnr.
    ENDIF.

    " 2. Dapatkan durasi downtime nyata
    DATA: lv_item_down TYPE f VALUE 0.
    IF lv_cur_aufnr IS NOT INITIAL.
      READ TABLE lt_wc_wo_hours INTO DATA(ls_woh_row) WITH TABLE KEY aufnr = lv_cur_aufnr.
      IF sy-subrc = 0 AND ls_woh_row-hours > 0.
        lv_item_down = ls_woh_row-hours.
      ENDIF.
    ENDIF.

    IF lv_item_down <= 0.
      IF ls_qmel_item-ausbs IS NOT INITIAL AND ls_qmel_item-ausbs <> '00000000'
         AND ls_qmel_item-ausvn IS NOT INITIAL AND ls_qmel_item-ausvn <> '00000000'.
        DATA: lv_q_diff_sec TYPE i.
        lv_q_diff_sec = ( ( ls_qmel_item-ausbs - ls_qmel_item-ausvn ) * 86400 ) + ls_qmel_item-auztb - ls_qmel_item-auztv.
        IF lv_q_diff_sec > 0.
          lv_item_down = lv_q_diff_sec / 3600.
        ENDIF.
      ENDIF.
    ENDIF.

    IF lv_item_down <= 0.
      lv_item_down = '1.0'.
    ENDIF.

    " 3. Tentukan kategori teknis breakdown dari berbagai sumber
    DATA: lv_resolved_cat TYPE ingrp.
    CLEAR lv_resolved_cat.

    " A. Dari ZMAINT_WO_BREAKD (kategori pengerjaan mekanik)
    IF lv_cur_aufnr IS NOT INITIAL.
      READ TABLE lt_zmaint_bd INTO DATA(ls_zbd_row) WITH TABLE KEY aufnr = lv_cur_aufnr.
      IF sy-subrc = 0 AND ls_zbd_row-planner_grp IS NOT INITIAL.
        lv_resolved_cat = ls_zbd_row-planner_grp.
      ENDIF.
    ENDIF.

    " B. Dari VIAUFKS-INGPR (planner group work order)
    IF lv_resolved_cat IS INITIAL AND lv_cur_aufnr IS NOT INITIAL.
      READ TABLE lt_wc_raw_wo_r INTO DATA(ls_rwo_cat) WITH KEY aufnr = lv_cur_aufnr.
      IF sy-subrc = 0 AND ls_rwo_cat-ingpr IS NOT INITIAL.
        lv_resolved_cat = ls_rwo_cat-ingpr.
      ENDIF.
    ENDIF.

    " C. Dari VIQMEL-INGRP (planner group notifikasi)
    IF lv_resolved_cat IS INITIAL AND ls_qmel_item-ingrp IS NOT INITIAL.
      lv_resolved_cat = ls_qmel_item-ingrp.
    ENDIF.

    " 4. Mapping Planner Group ke Kategori Diagram
    DATA: lv_cat_idx TYPE i.
    CASE lv_resolved_cat.
      WHEN '11' OR '21' OR '31'. lv_cat_idx = 9.   " Airmatic
      WHEN '12' OR '22' OR '32'. lv_cat_idx = 2.   " Electrical
      WHEN '13' OR '23' OR '33'. lv_cat_idx = 1.   " Mechanical Failure
      WHEN '14' OR '24' OR '34'. lv_cat_idx = 10.  " Electronic
      WHEN '15' OR '25' OR '35'. lv_cat_idx = 11.  " Electrometer
      WHEN '16' OR '26' OR '36'. lv_cat_idx = 4.   " Pneumatic / Hydr
      WHEN '17' OR '27' OR '37'. lv_cat_idx = 3.   " Tool Damage / Pahat
      WHEN '18' OR '28' OR '38'. lv_cat_idx = 7.   " Sensor / Encoder
      WHEN '19' OR '29' OR '39'. lv_cat_idx = 8.   " Power Interruption
      WHEN '1A' OR '2A' OR '3A'. lv_cat_idx = 6.   " Software / CNC
      WHEN '1B' OR '2B' OR '3B'. lv_cat_idx = 5.   " Human Error
      WHEN OTHERS.
        DATA: lv_txt_search TYPE string.
        lv_txt_search = ls_qmel_item-qmtxt.
        IF lv_txt_search IS INITIAL AND lv_cur_aufnr IS NOT INITIAL.
          READ TABLE lt_wc_raw_wo_r INTO ls_rwo_cat WITH KEY aufnr = lv_cur_aufnr.
          IF sy-subrc = 0. lv_txt_search = ls_rwo_cat-ktext. ENDIF.
        ENDIF.
        TRANSLATE lv_txt_search TO UPPER CASE.

        IF lv_txt_search CS 'TOOL' OR lv_txt_search CS 'PAHAT' OR lv_txt_search CS 'PISAU'.
          lv_cat_idx = 3.  " Tool Damage / Pahat
        ELSEIF lv_txt_search CS 'OPERATOR' OR lv_txt_search CS 'HUMAN' OR lv_txt_search CS 'SALAH'.
          lv_cat_idx = 5.  " Operator / Human Error
        ELSEIF lv_txt_search CS 'LISTRIK' OR lv_txt_search CS 'POWER' OR lv_txt_search CS 'PLN'.
          lv_cat_idx = 8.  " Power Interruption
        ELSEIF lv_txt_search CS 'HYDRAULIC' OR lv_txt_search CS 'PNEUMATIC' OR lv_txt_search CS 'ANGIN'.
          lv_cat_idx = 4.  " Hydraulic / Pneumatic
        ELSEIF lv_txt_search CS 'SOFTWARE' OR lv_txt_search CS 'CNC' OR lv_txt_search CS 'PROGRAM'.
          lv_cat_idx = 6.  " Software / CNC Error
        ELSEIF lv_txt_search CS 'SENSOR' OR lv_txt_search CS 'ENCODER' OR lv_txt_search CS 'PROXIMITY'.
          lv_cat_idx = 7.  " Sensor / Encoder
        ELSEIF lv_txt_search CS 'AIRMATIC' OR lv_txt_search CS 'AIR MATIC'.
          lv_cat_idx = 9.  " Airmatic
        ELSEIF lv_txt_search CS 'ELECTRONIC' OR lv_txt_search CS 'ELEKTRONIK'.
          lv_cat_idx = 10. " Electronic
        ELSEIF lv_txt_search CS 'ELECTROMETER' OR lv_txt_search CS 'ELEKTROMETER'.
          lv_cat_idx = 11. " Electrometer
        ELSE.
          lv_cat_idx = 1.  " Mechanical Failure
        ENDIF.
    ENDCASE.

    READ TABLE lt_dist_cat ASSIGNING FIELD-SYMBOL(<fs_wc_dist>) INDEX lv_cat_idx.
    IF sy-subrc = 0.
      <fs_wc_dist>-count = <fs_wc_dist>-count + 1.
      <fs_wc_dist>-down  = <fs_wc_dist>-down + lv_item_down.
    ENDIF.

    " Simpan rincian data breakdown untuk modal
    DATA: lv_eq_aufnr_clean TYPE string, lv_eq_qmnum_clean TYPE string,
          lv_eq_txt TYPE string, lv_eq_date TYPE string,
          lv_eq_dur_p TYPE p DECIMALS 1, lv_eq_key TYPE string,
          lv_eq_is_act TYPE i VALUE 0.

    lv_eq_aufnr_clean = lv_cur_aufnr.
    SHIFT lv_eq_aufnr_clean LEFT DELETING LEADING '0'.
    lv_eq_qmnum_clean = ls_qmel_item-qmnum.
    SHIFT lv_eq_qmnum_clean LEFT DELETING LEADING '0'.
    lv_eq_key = ls_qmel_item-equnr.
    SHIFT lv_eq_key LEFT DELETING LEADING '0'.

    CLEAR: lv_eq_txt, lv_eq_is_act.
    IF lv_cur_aufnr IS NOT INITIAL.
      READ TABLE lt_wc_raw_wo_r INTO DATA(ls_rwo_desc)
        WITH KEY aufnr = lv_cur_aufnr.
      IF sy-subrc = 0.
        IF ls_rwo_desc-ktext IS NOT INITIAL.
          lv_eq_txt = ls_rwo_desc-ktext.
        ENDIF.
        IF ls_rwo_desc-idat2 IS INITIAL
           OR ls_rwo_desc-idat2 = '00000000'.
          lv_eq_is_act = 1.
        ELSE.
          lv_eq_is_act = 0.
        ENDIF.
      ELSE.
        CLEAR ls_rwo_desc.
        IF ls_qmel_item-ausbs IS INITIAL
           OR ls_qmel_item-ausbs = '00000000'.
          lv_eq_is_act = 1.
        ELSE.
          lv_eq_is_act = 0.
        ENDIF.
      ENDIF.
    ELSE.
      CLEAR ls_rwo_desc.
      IF ls_qmel_item-ausbs IS INITIAL
         OR ls_qmel_item-ausbs = '00000000'.
        lv_eq_is_act = 1.
      ELSE.
        lv_eq_is_act = 0.
      ENDIF.
    ENDIF.
    IF lv_eq_txt IS INITIAL.
      lv_eq_txt = ls_qmel_item-qmtxt.
    ENDIF.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN lv_eq_txt WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_eq_txt WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>horizontal_tab IN lv_eq_txt WITH ` `.
    REPLACE ALL OCCURRENCES OF `'` IN lv_eq_txt WITH ` `.
    REPLACE ALL OCCURRENCES OF `"` IN lv_eq_txt WITH ` `.
    REPLACE ALL OCCURRENCES OF `\` IN lv_eq_txt WITH ` `.
    CONDENSE lv_eq_txt.

    DATA(lv_eq_txt_chk) = lv_eq_txt.
    TRANSLATE lv_eq_txt_chk TO UPPER CASE.
    IF lv_eq_txt_chk CS 'TEST' OR lv_eq_txt_chk CS 'COBA'
       OR lv_eq_txt_chk CS 'TRIAL' OR lv_eq_txt_chk CS 'BUATAN'.
      CONTINUE.
    ENDIF.

    IF ls_qmel_item-qmdat IS NOT INITIAL
       AND ls_qmel_item-qmdat <> '00000000'.
      lv_eq_date =
        |{ ls_qmel_item-qmdat+6(2) }.{ ls_qmel_item-qmdat+4(2) }.{ ls_qmel_item-qmdat(4) }|.
    ELSEIF ls_rwo_desc-erdat IS NOT INITIAL
       AND ls_rwo_desc-erdat <> '00000000'.
      lv_eq_date =
        |{ ls_rwo_desc-erdat+6(2) }.{ ls_rwo_desc-erdat+4(2) }.{ ls_rwo_desc-erdat(4) }|.
    ELSE.
      lv_eq_date = '-'.
    ENDIF.

    lv_eq_dur_p = lv_item_down.

    READ TABLE lt_dist_cat INTO DATA(ls_cat_matched) INDEX lv_cat_idx.
    DATA: lv_cat_matched_name TYPE string.
    IF sy-subrc = 0.
      lv_cat_matched_name = ls_cat_matched-name.
    ELSE.
      lv_cat_matched_name = 'Breakdown'.
    ENDIF.

    DATA: lv_eq_tek_name TYPE string.
    CLEAR lv_eq_tek_name.
    IF lv_cur_aufnr IS NOT INITIAL.
      READ TABLE lt_wc_wo_tech INTO ls_wc_wo_tech
        WITH TABLE KEY aufnr = lv_cur_aufnr.
      IF sy-subrc = 0.
        lv_eq_tek_name = ls_wc_wo_tech-name.
      ENDIF.
    ENDIF.
    IF lv_eq_tek_name IS INITIAL.
      lv_eq_tek_name = '-'.
    ENDIF.
    DATA(lv_tek_u_chk) = lv_eq_tek_name.
    TRANSLATE lv_tek_u_chk TO UPPER CASE.
    IF lv_tek_u_chk CS 'KELVIN' OR lv_tek_u_chk CS 'DAVID'.
      CONTINUE.
    ENDIF.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN lv_eq_tek_name WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_eq_tek_name WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>horizontal_tab IN lv_eq_tek_name WITH ` `.
    REPLACE ALL OCCURRENCES OF `'` IN lv_eq_tek_name WITH ` `.
    REPLACE ALL OCCURRENCES OF `"` IN lv_eq_tek_name WITH ` `.
    REPLACE ALL OCCURRENCES OF `\` IN lv_eq_tek_name WITH ` `.
    CONDENSE lv_eq_tek_name.

    DATA: lv_sub_kat_clean TYPE string, lv_cat_clean TYPE string.
    CLEAR: lv_sub_kat_clean, lv_cat_clean.
    IF lv_cur_aufnr IS NOT INITIAL.
      lv_sub_kat_clean = ls_zbd_row-sub_kat.
      lv_cat_clean     = ls_zbd_row-catatan.
      REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN lv_sub_kat_clean WITH ` `.
      REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_sub_kat_clean WITH ` `.
      REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>horizontal_tab IN lv_sub_kat_clean WITH ` `.
      REPLACE ALL OCCURRENCES OF `'` IN lv_sub_kat_clean WITH ` `.
      REPLACE ALL OCCURRENCES OF `"` IN lv_sub_kat_clean WITH ` `.
      REPLACE ALL OCCURRENCES OF `\` IN lv_sub_kat_clean WITH ` `.
      REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN lv_cat_clean WITH ` `.
      REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_cat_clean WITH ` `.
      REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>horizontal_tab IN lv_cat_clean WITH ` `.
      REPLACE ALL OCCURRENCES OF `'` IN lv_cat_clean WITH ` `.
      REPLACE ALL OCCURRENCES OF `"` IN lv_cat_clean WITH ` `.
      REPLACE ALL OCCURRENCES OF `\` IN lv_cat_clean WITH ` `.
      CONDENSE lv_sub_kat_clean.
      CONDENSE lv_cat_clean.
    ENDIF.

    " Fallback pemecahan sub-kategori spesifik jika belum terisi di ZMAINT_WO_BREAKD
    IF lv_sub_kat_clean IS INITIAL.
      CLEAR lv_ktext_upper.
      lv_ktext_upper = lv_eq_txt.
      TRANSLATE lv_ktext_upper TO UPPER CASE.
      CASE lv_cat_idx.
        WHEN 1. " Mechanical
          IF lv_ktext_upper CS 'SPINDLE' OR lv_ktext_upper CS 'BEARING'.
            lv_sub_kat_clean = 'SPDL-02 - Spindle Bearing Aus / Macet'.
          ELSEIF lv_ktext_upper CS 'BALL SCREW' OR lv_ktext_upper CS 'BALLSCREW' OR lv_ktext_upper CS 'NUT'.
            lv_sub_kat_clean = 'AXIS-02 - Ball Screw / Nut Aus / Backlash'.
          ELSEIF lv_ktext_upper CS 'GUIDE' OR lv_ktext_upper CS 'RAIL' OR lv_ktext_upper CS 'REL'.
            lv_sub_kat_clean = 'AXIS-03 - Linear Guide / Rail Aus / Macet'.
          ELSEIF lv_ktext_upper CS 'ATC' OR lv_ktext_upper CS 'MAGAZINE' OR lv_ktext_upper CS 'GRIPPER'.
            lv_sub_kat_clean = 'ATC-01 - Tool Magazine / Carousel Macet'.
          ELSEIF lv_ktext_upper CS 'BELT' OR lv_ktext_upper CS 'VANBELT'.
            lv_sub_kat_clean = 'V-Belt Spindle Kendor / Putus'.
          ELSEIF lv_ktext_upper CS 'GEAR' OR lv_ktext_upper CS 'GIRBOK'.
            lv_sub_kat_clean = 'Gearbox Bocor / Suara Kasar'.
          ELSEIF lv_ktext_upper CS 'LUBE' OR lv_ktext_upper CS 'PELUMAS' OR lv_ktext_upper CS 'POMPA OLI'.
            lv_sub_kat_clean = 'LUBE-01 - Central Lube Pump / Jalur Tersumbat'.
          ELSEIF lv_ktext_upper CS 'BAUT' OR lv_ktext_upper CS 'BRACKET' OR lv_ktext_upper CS 'PATAH'.
            lv_sub_kat_clean = 'Baut / Dudukan / Bracket Mesin Patah'.
          ELSE.
            lv_sub_kat_clean = 'Kerusakan Mekanik Lainnya'.
          ENDIF.
        WHEN 2. " Electrical
          IF lv_ktext_upper CS 'SERVO' OR lv_ktext_upper CS 'DRIVE' OR lv_ktext_upper CS 'AMPLIFIER'.
            lv_sub_kat_clean = 'ELEC-02 - Servo Drive / Amplifier Alarm'.
          ELSEIF lv_ktext_upper CS 'INVERTER' OR lv_ktext_upper CS 'VFD'.
            lv_sub_kat_clean = 'ELEC-03 - VFD / Inverter Spindle Error'.
          ELSEIF lv_ktext_upper CS 'MCB' OR lv_ktext_upper CS 'TRIP'.
            lv_sub_kat_clean = 'ELEC-01 - Main Supply / MCB Utama Trip'.
          ELSEIF lv_ktext_upper CS 'KONTAKTOR' OR lv_ktext_upper CS 'RELAY'.
            lv_sub_kat_clean = 'ELEC-04 - Magnetic Contactor / Relay Rusak'.
          ELSEIF lv_ktext_upper CS 'KABEL' OR lv_ktext_upper CS 'WIRING' OR lv_ktext_upper CS 'TERMINAL'.
            lv_sub_kat_clean = 'ELEC-05 - Wiring / Terminal Terbakar / Putus'.
          ELSEIF lv_ktext_upper CS 'POWER SUPPLY' OR lv_ktext_upper CS 'PSU' OR lv_ktext_upper CS '24V'.
            lv_sub_kat_clean = 'ELEC-06 - Power Supply 24V Drop / Rusak'.
          ELSEIF lv_ktext_upper CS 'FAN' OR lv_ktext_upper CS 'KIPAS' OR lv_ktext_upper CS 'AC'.
            lv_sub_kat_clean = 'ELEC-07 - Panel Cooling Fan / AC Rusak'.
          ELSEIF lv_ktext_upper CS 'MOTOR' OR lv_ktext_upper CS 'DINAMO'.
            lv_sub_kat_clean = 'SPDL-01 - Spindle Motor Overheat / Terbakar'.
          ELSE.
            lv_sub_kat_clean = 'Kerusakan Elektrikal Lainnya'.
          ENDIF.
        WHEN 4. " Hydraulic / Pneumatic
          IF lv_ktext_upper CS 'SOLENOID' OR lv_ktext_upper CS 'VALVE'.
            lv_sub_kat_clean = 'PNEU-03 - Solenoid Valve Macet / Terbakar'.
          ELSEIF lv_ktext_upper CS 'SILINDER' OR lv_ktext_upper CS 'CYLINDER'.
            lv_sub_kat_clean = 'PNEU-04 - Silinder Pneumatik Bocor / Macet'.
          ELSEIF lv_ktext_upper CS 'SELANG' OR lv_ktext_upper CS 'FITTING' OR lv_ktext_upper CS 'BOCOR'.
            lv_sub_kat_clean = 'PNEU-05 - Selang Angin / Quick Fitting Pecah'.
          ELSEIF lv_ktext_upper CS 'VACUUM' OR lv_ktext_upper CS 'VAKUM'.
            lv_sub_kat_clean = 'VAC-01 - Vacuum Pump / Meja Bocor'.
          ELSEIF lv_ktext_upper CS 'FRL' OR lv_ktext_upper CS 'REGULATOR' OR lv_ktext_upper CS 'FILTER'.
            lv_sub_kat_clean = 'PNEU-02 - FRL Unit / Regulator Tersumbat'.
          ELSE.
            lv_sub_kat_clean = 'Kerusakan Pneumatik Lainnya'.
          ENDIF.
        WHEN 3. " Tool Damage
          IF lv_ktext_upper CS 'COLLET' OR lv_ktext_upper CS 'HOLDER'.
            lv_sub_kat_clean = 'SPDL-03 - Collet / Tool Holder Rusak'.
          ELSEIF lv_ktext_upper CS 'BOR' OR lv_ktext_upper CS 'DRILL'.
            lv_sub_kat_clean = 'Mata Bor (Drill Bit) Patah / Terbakar'.
          ELSE.
            lv_sub_kat_clean = 'DPRC-03 - Tool Breakage (Pisau Patah)'.
          ENDIF.
        WHEN 7. " Sensor
          IF lv_ktext_upper CS 'LIMIT' OR lv_ktext_upper CS 'HOME'.
            lv_sub_kat_clean = 'AXIS-07 - Limit Switch / Home Sensor Macet'.
          ELSEIF lv_ktext_upper CS 'ENCODER' OR lv_ktext_upper CS 'SCALE'.
            lv_sub_kat_clean = 'AXIS-06 - Encoder / Linear Scale Error'.
          ELSEIF lv_ktext_upper CS 'DOOR' OR lv_ktext_upper CS 'INTERLOCK' OR lv_ktext_upper CS 'PINTU'.
            lv_sub_kat_clean = 'SAFE-02 - Safety Door / Interlock Switch Rusak'.
          ELSE.
            lv_sub_kat_clean = 'ATC-04 - Tool Sensor / Proximity Switch Rusak'.
          ENDIF.
        WHEN 6. " CNC Error
          IF lv_ktext_upper CS 'HMI' OR lv_ktext_upper CS 'TOUCHSCREEN' OR lv_ktext_upper CS 'LAYAR'.
            lv_sub_kat_clean = 'CTRL-02 - HMI / Touchscreen Panel Freeze'.
          ELSEIF lv_ktext_upper CS 'PROGRAM' OR lv_ktext_upper CS 'G-CODE'.
            lv_sub_kat_clean = 'CTRL-06 - NC Program / G-Code / Parameter Error'.
          ELSE.
            lv_sub_kat_clean = 'CTRL-01 - CNC Controller (NC Unit) Fault'.
          ENDIF.
        WHEN OTHERS.
          lv_sub_kat_clean = 'Kerusakan Terkait Belum Terinci'.
      ENDCASE.
    ENDIF.

    " Akumulasi durasi & frekuensi per sub-kategori
    READ TABLE lt_dist_sub_cat ASSIGNING FIELD-SYMBOL(<fs_dist_sub>)
      WITH KEY cat_id = lv_cat_idx sub_name = lv_sub_kat_clean.
    IF sy-subrc = 0.
      <fs_dist_sub>-count = <fs_dist_sub>-count + 1.
      <fs_dist_sub>-down  = <fs_dist_sub>-down + lv_item_down.
    ELSE.
      APPEND VALUE #( cat_id = lv_cat_idx sub_name = lv_sub_kat_clean count = 1 down = lv_item_down )
        TO lt_dist_sub_cat.
    ENDIF.

    DATA: lv_eq_json_entry TYPE string.
    lv_eq_json_entry = |\{ "aufnr": "{ lv_eq_aufnr_clean }", | &&
                       |"qmnum": "{ lv_eq_qmnum_clean }", | &&
                       |"ktext": "{ lv_eq_txt }", | &&
                       |"auart": "Z001", | &&
                       |"auart_txt": "Breakdown", | &&
                       |"cat_name": "{ lv_cat_matched_name }", | &&
                       |"sub_kat": "{ lv_sub_kat_clean }", | &&
                       |"catatan": "{ lv_cat_clean }", | &&
                       |"date": "{ lv_eq_date }", | &&
                       |"plant": "{ lv_active_plant }", | &&
                       |"dur": "{ lv_eq_dur_p }", | &&
                       |"tech": "{ lv_eq_tek_name }", | &&
                       |"is_act": { lv_eq_is_act } \}|.

    APPEND VALUE #( equnr = lv_eq_key json_item = lv_eq_json_entry )
      TO lt_eq_wo_items.
  ENDLOOP.

  " Juga proses WO Z001 yang belum terhubung ke notifikasi VIQMEL
  LOOP AT lt_wc_raw_wo_r INTO DATA(ls_extra_wo).
    READ TABLE lt_wc_master TRANSPORTING NO FIELDS WITH KEY equnr = ls_extra_wo-equnr BINARY SEARCH.
    IF sy-subrc <> 0. CONTINUE. ENDIF.

    READ TABLE lt_processed_aufnr TRANSPORTING NO FIELDS WITH TABLE KEY aufnr = ls_extra_wo-aufnr.
    IF sy-subrc = 0. CONTINUE. ENDIF.

    DATA: lv_ext_down TYPE f VALUE 0.
    READ TABLE lt_wc_wo_hours INTO DATA(ls_ext_woh) WITH TABLE KEY aufnr = ls_extra_wo-aufnr.
    IF sy-subrc = 0 AND ls_ext_woh-hours > 0.
      lv_ext_down = ls_ext_woh-hours.
    ELSE.
      lv_ext_down = '1.0'.
    ENDIF.

    DATA: lv_ext_cat TYPE ingrp.
    CLEAR lv_ext_cat.
    READ TABLE lt_zmaint_bd INTO DATA(ls_ext_zbd) WITH TABLE KEY aufnr = ls_extra_wo-aufnr.
    IF sy-subrc = 0 AND ls_ext_zbd-planner_grp IS NOT INITIAL.
      lv_ext_cat = ls_ext_zbd-planner_grp.
    ELSE.
      lv_ext_cat = ls_extra_wo-ingpr.
    ENDIF.

    DATA: lv_ext_cat_idx TYPE i.
    CASE lv_ext_cat.
      WHEN '11' OR '21' OR '31'. lv_ext_cat_idx = 9.
      WHEN '12' OR '22' OR '32'. lv_ext_cat_idx = 2.
      WHEN '13' OR '23' OR '33'. lv_ext_cat_idx = 1.
      WHEN '14' OR '24' OR '34'. lv_ext_cat_idx = 10.
      WHEN '15' OR '25' OR '35'. lv_ext_cat_idx = 11.
      WHEN '16' OR '26' OR '36'. lv_ext_cat_idx = 4.
      WHEN '17' OR '27' OR '37'. lv_ext_cat_idx = 3.
      WHEN '18' OR '28' OR '38'. lv_ext_cat_idx = 7.
      WHEN '19' OR '29' OR '39'. lv_ext_cat_idx = 8.
      WHEN '1A' OR '2A' OR '3A'. lv_ext_cat_idx = 6.
      WHEN '1B' OR '2B' OR '3B'. lv_ext_cat_idx = 5.
      WHEN OTHERS.
        DATA: lv_ext_txt TYPE string.
        lv_ext_txt = ls_extra_wo-ktext.
        TRANSLATE lv_ext_txt TO UPPER CASE.
        IF lv_ext_txt CS 'TOOL' OR lv_ext_txt CS 'PAHAT' OR lv_ext_txt CS 'PISAU'.
          lv_ext_cat_idx = 3.
        ELSEIF lv_ext_txt CS 'OPERATOR' OR lv_ext_txt CS 'HUMAN' OR lv_ext_txt CS 'SALAH'.
          lv_ext_cat_idx = 5.
        ELSEIF lv_ext_txt CS 'LISTRIK' OR lv_ext_txt CS 'POWER' OR lv_ext_txt CS 'PLN'.
          lv_ext_cat_idx = 8.
        ELSEIF lv_ext_txt CS 'HYDRAULIC' OR lv_ext_txt CS 'PNEUMATIC' OR lv_ext_txt CS 'ANGIN'.
          lv_ext_cat_idx = 4.
        ELSEIF lv_ext_txt CS 'SOFTWARE' OR lv_ext_txt CS 'CNC' OR lv_ext_txt CS 'PROGRAM'.
          lv_ext_cat_idx = 6.
        ELSEIF lv_ext_txt CS 'SENSOR' OR lv_ext_txt CS 'ENCODER' OR lv_ext_txt CS 'PROXIMITY'.
          lv_ext_cat_idx = 7.
        ELSEIF lv_ext_txt CS 'AIRMATIC' OR lv_ext_txt CS 'AIR MATIC'.
          lv_ext_cat_idx = 9.
        ELSEIF lv_ext_txt CS 'ELECTRONIC' OR lv_ext_txt CS 'ELEKTRONIK'.
          lv_ext_cat_idx = 10.
        ELSEIF lv_ext_txt CS 'ELECTROMETER' OR lv_ext_txt CS 'ELEKTROMETER'.
          lv_ext_cat_idx = 11.
        ELSE.
          lv_ext_cat_idx = 1.
        ENDIF.
    ENDCASE.

    READ TABLE lt_dist_cat ASSIGNING <fs_wc_dist> INDEX lv_ext_cat_idx.
    IF sy-subrc = 0.
      <fs_wc_dist>-count = <fs_wc_dist>-count + 1.
      <fs_wc_dist>-down  = <fs_wc_dist>-down + lv_ext_down.
    ENDIF.

    DATA: lv_ext_aufnr_clean TYPE string, lv_ext_key TYPE string,
          lv_ext_dur_p TYPE p DECIMALS 1, lv_ext_date TYPE string.
    lv_ext_aufnr_clean = ls_extra_wo-aufnr.
    SHIFT lv_ext_aufnr_clean LEFT DELETING LEADING '0'.
    lv_ext_key = ls_extra_wo-equnr.
    SHIFT lv_ext_key LEFT DELETING LEADING '0'.
    lv_ext_dur_p = lv_ext_down.

    IF ls_extra_wo-erdat IS NOT INITIAL
       AND ls_extra_wo-erdat <> '00000000'.
      lv_ext_date =
        |{ ls_extra_wo-erdat+6(2) }.{ ls_extra_wo-erdat+4(2) }.{ ls_extra_wo-erdat(4) }|.
    ELSE.
      lv_ext_date = '-'.
    ENDIF.

    DATA: lv_ext_clean_txt TYPE string.
    lv_ext_clean_txt = ls_extra_wo-ktext.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN lv_ext_clean_txt WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_ext_clean_txt WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>horizontal_tab IN lv_ext_clean_txt WITH ` `.
    REPLACE ALL OCCURRENCES OF `'` IN lv_ext_clean_txt WITH ` `.
    REPLACE ALL OCCURRENCES OF `"` IN lv_ext_clean_txt WITH ` `.
    REPLACE ALL OCCURRENCES OF `\` IN lv_ext_clean_txt WITH ` `.
    CONDENSE lv_ext_clean_txt.

    READ TABLE lt_dist_cat INTO DATA(ls_ext_cat_matched) INDEX lv_ext_cat_idx.
    DATA: lv_ext_cat_name TYPE string.
    IF sy-subrc = 0.
      lv_ext_cat_name = ls_ext_cat_matched-name.
    ELSE.
      lv_ext_cat_name = 'Breakdown'.
    ENDIF.

    DATA: lv_ext_tek_name TYPE string.
    CLEAR lv_ext_tek_name.
    READ TABLE lt_wc_wo_tech INTO ls_wc_wo_tech
      WITH TABLE KEY aufnr = ls_extra_wo-aufnr.
    IF sy-subrc = 0.
      lv_ext_tek_name = ls_wc_wo_tech-name.
    ENDIF.
    IF lv_ext_tek_name IS INITIAL.
      lv_ext_tek_name = '-'.
    ENDIF.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN lv_ext_tek_name WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_ext_tek_name WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>horizontal_tab IN lv_ext_tek_name WITH ` `.
    REPLACE ALL OCCURRENCES OF `'` IN lv_ext_tek_name WITH ` `.
    REPLACE ALL OCCURRENCES OF `"` IN lv_ext_tek_name WITH ` `.
    REPLACE ALL OCCURRENCES OF `\` IN lv_ext_tek_name WITH ` `.
    CONDENSE lv_ext_tek_name.

    DATA: lv_ext_is_act TYPE i.
    CLEAR lv_ext_is_act.
    IF ls_extra_wo-idat2 IS INITIAL
       OR ls_extra_wo-idat2 = '00000000'.
      lv_ext_is_act = 1.
    ELSE.
      lv_ext_is_act = 0.
    ENDIF.

    DATA: lv_ext_sk_clean TYPE string, lv_ext_ct_clean TYPE string.
    CLEAR: lv_ext_sk_clean, lv_ext_ct_clean.
    lv_ext_sk_clean = ls_ext_zbd-sub_kat.
    lv_ext_ct_clean = ls_ext_zbd-catatan.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN lv_ext_sk_clean WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_ext_sk_clean WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>horizontal_tab IN lv_ext_sk_clean WITH ` `.
    REPLACE ALL OCCURRENCES OF `'` IN lv_ext_sk_clean WITH ` `.
    REPLACE ALL OCCURRENCES OF `"` IN lv_ext_sk_clean WITH ` `.
    REPLACE ALL OCCURRENCES OF `\` IN lv_ext_sk_clean WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN lv_ext_ct_clean WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_ext_ct_clean WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>horizontal_tab IN lv_ext_ct_clean WITH ` `.
    REPLACE ALL OCCURRENCES OF `'` IN lv_ext_ct_clean WITH ` `.
    REPLACE ALL OCCURRENCES OF `"` IN lv_ext_ct_clean WITH ` `.
    REPLACE ALL OCCURRENCES OF `\` IN lv_ext_ct_clean WITH ` `.
    CONDENSE lv_ext_sk_clean.
    CONDENSE lv_ext_ct_clean.

    " Fallback pemecahan sub-kategori spesifik untuk extra WO
    IF lv_ext_sk_clean IS INITIAL.
      CLEAR lv_ktext_upper.
      lv_ktext_upper = lv_ext_clean_txt.
      TRANSLATE lv_ktext_upper TO UPPER CASE.
      CASE lv_ext_cat_idx.
        WHEN 1. " Mechanical
          IF lv_ktext_upper CS 'SPINDLE' OR lv_ktext_upper CS 'BEARING'.
            lv_ext_sk_clean = 'SPDL-02 - Spindle Bearing Aus / Macet'.
          ELSEIF lv_ktext_upper CS 'BALL SCREW' OR lv_ktext_upper CS 'BALLSCREW' OR lv_ktext_upper CS 'NUT'.
            lv_ext_sk_clean = 'AXIS-02 - Ball Screw / Nut Aus / Backlash'.
          ELSEIF lv_ktext_upper CS 'GUIDE' OR lv_ktext_upper CS 'RAIL' OR lv_ktext_upper CS 'REL'.
            lv_ext_sk_clean = 'AXIS-03 - Linear Guide / Rail Aus / Macet'.
          ELSEIF lv_ktext_upper CS 'ATC' OR lv_ktext_upper CS 'MAGAZINE' OR lv_ktext_upper CS 'GRIPPER'.
            lv_ext_sk_clean = 'ATC-01 - Tool Magazine / Carousel Macet'.
          ELSEIF lv_ktext_upper CS 'BELT' OR lv_ktext_upper CS 'VANBELT'.
            lv_ext_sk_clean = 'V-Belt Spindle Kendor / Putus'.
          ELSEIF lv_ktext_upper CS 'GEAR' OR lv_ktext_upper CS 'GIRBOK'.
            lv_ext_sk_clean = 'Gearbox Bocor / Suara Kasar'.
          ELSEIF lv_ktext_upper CS 'LUBE' OR lv_ktext_upper CS 'PELUMAS' OR lv_ktext_upper CS 'POMPA OLI'.
            lv_ext_sk_clean = 'LUBE-01 - Central Lube Pump / Jalur Tersumbat'.
          ELSEIF lv_ktext_upper CS 'BAUT' OR lv_ktext_upper CS 'BRACKET' OR lv_ktext_upper CS 'PATAH'.
            lv_ext_sk_clean = 'Baut / Dudukan / Bracket Mesin Patah'.
          ELSE.
            lv_ext_sk_clean = 'Kerusakan Mekanik Lainnya'.
          ENDIF.
        WHEN 2. " Electrical
          IF lv_ktext_upper CS 'SERVO' OR lv_ktext_upper CS 'DRIVE' OR lv_ktext_upper CS 'AMPLIFIER'.
            lv_ext_sk_clean = 'ELEC-02 - Servo Drive / Amplifier Alarm'.
          ELSEIF lv_ktext_upper CS 'INVERTER' OR lv_ktext_upper CS 'VFD'.
            lv_ext_sk_clean = 'ELEC-03 - VFD / Inverter Spindle Error'.
          ELSEIF lv_ktext_upper CS 'MCB' OR lv_ktext_upper CS 'TRIP'.
            lv_ext_sk_clean = 'ELEC-01 - Main Supply / MCB Utama Trip'.
          ELSEIF lv_ktext_upper CS 'KONTAKTOR' OR lv_ktext_upper CS 'RELAY'.
            lv_ext_sk_clean = 'ELEC-04 - Magnetic Contactor / Relay Rusak'.
          ELSEIF lv_ktext_upper CS 'KABEL' OR lv_ktext_upper CS 'WIRING' OR lv_ktext_upper CS 'TERMINAL'.
            lv_ext_sk_clean = 'ELEC-05 - Wiring / Terminal Terbakar / Putus'.
          ELSEIF lv_ktext_upper CS 'POWER SUPPLY' OR lv_ktext_upper CS 'PSU' OR lv_ktext_upper CS '24V'.
            lv_ext_sk_clean = 'ELEC-06 - Power Supply 24V Drop / Rusak'.
          ELSEIF lv_ktext_upper CS 'FAN' OR lv_ktext_upper CS 'KIPAS' OR lv_ktext_upper CS 'AC'.
            lv_ext_sk_clean = 'ELEC-07 - Panel Cooling Fan / AC Rusak'.
          ELSEIF lv_ktext_upper CS 'MOTOR' OR lv_ktext_upper CS 'DINAMO'.
            lv_ext_sk_clean = 'SPDL-01 - Spindle Motor Overheat / Terbakar'.
          ELSE.
            lv_ext_sk_clean = 'Kerusakan Elektrikal Lainnya'.
          ENDIF.
        WHEN 4. " Hydraulic / Pneumatic
          IF lv_ktext_upper CS 'SOLENOID' OR lv_ktext_upper CS 'VALVE'.
            lv_ext_sk_clean = 'PNEU-03 - Solenoid Valve Macet / Terbakar'.
          ELSEIF lv_ktext_upper CS 'SILINDER' OR lv_ktext_upper CS 'CYLINDER'.
            lv_ext_sk_clean = 'PNEU-04 - Silinder Pneumatik Bocor / Macet'.
          ELSEIF lv_ktext_upper CS 'SELANG' OR lv_ktext_upper CS 'FITTING' OR lv_ktext_upper CS 'BOCOR'.
            lv_ext_sk_clean = 'PNEU-05 - Selang Angin / Quick Fitting Pecah'.
          ELSEIF lv_ktext_upper CS 'VACUUM' OR lv_ktext_upper CS 'VAKUM'.
            lv_ext_sk_clean = 'VAC-01 - Vacuum Pump / Meja Bocor'.
          ELSEIF lv_ktext_upper CS 'FRL' OR lv_ktext_upper CS 'REGULATOR' OR lv_ktext_upper CS 'FILTER'.
            lv_ext_sk_clean = 'PNEU-02 - FRL Unit / Regulator Tersumbat'.
          ELSE.
            lv_ext_sk_clean = 'Kerusakan Pneumatik Lainnya'.
          ENDIF.
        WHEN 3. " Tool Damage
          IF lv_ktext_upper CS 'COLLET' OR lv_ktext_upper CS 'HOLDER'.
            lv_ext_sk_clean = 'SPDL-03 - Collet / Tool Holder Rusak'.
          ELSEIF lv_ktext_upper CS 'BOR' OR lv_ktext_upper CS 'DRILL'.
            lv_ext_sk_clean = 'Mata Bor (Drill Bit) Patah / Terbakar'.
          ELSE.
            lv_ext_sk_clean = 'DPRC-03 - Tool Breakage (Pisau Patah)'.
          ENDIF.
        WHEN 7. " Sensor
          IF lv_ktext_upper CS 'LIMIT' OR lv_ktext_upper CS 'HOME'.
            lv_ext_sk_clean = 'AXIS-07 - Limit Switch / Home Sensor Macet'.
          ELSEIF lv_ktext_upper CS 'ENCODER' OR lv_ktext_upper CS 'SCALE'.
            lv_ext_sk_clean = 'AXIS-06 - Encoder / Linear Scale Error'.
          ELSEIF lv_ktext_upper CS 'DOOR' OR lv_ktext_upper CS 'INTERLOCK' OR lv_ktext_upper CS 'PINTU'.
            lv_ext_sk_clean = 'SAFE-02 - Safety Door / Interlock Switch Rusak'.
          ELSE.
            lv_ext_sk_clean = 'ATC-04 - Tool Sensor / Proximity Switch Rusak'.
          ENDIF.
        WHEN 6. " CNC Error
          IF lv_ktext_upper CS 'HMI' OR lv_ktext_upper CS 'TOUCHSCREEN' OR lv_ktext_upper CS 'LAYAR'.
            lv_ext_sk_clean = 'CTRL-02 - HMI / Touchscreen Panel Freeze'.
          ELSEIF lv_ktext_upper CS 'PROGRAM' OR lv_ktext_upper CS 'G-CODE'.
            lv_ext_sk_clean = 'CTRL-06 - NC Program / G-Code / Parameter Error'.
          ELSE.
            lv_ext_sk_clean = 'CTRL-01 - CNC Controller (NC Unit) Fault'.
          ENDIF.
        WHEN OTHERS.
          lv_ext_sk_clean = 'Kerusakan Terkait Belum Terinci'.
      ENDCASE.
    ENDIF.

    " Akumulasi durasi & frekuensi per sub-kategori untuk extra WO
    READ TABLE lt_dist_sub_cat ASSIGNING <fs_dist_sub>
      WITH KEY cat_id = lv_ext_cat_idx sub_name = lv_ext_sk_clean.
    IF sy-subrc = 0.
      <fs_dist_sub>-count = <fs_dist_sub>-count + 1.
      <fs_dist_sub>-down  = <fs_dist_sub>-down + lv_ext_down.
    ELSE.
      APPEND VALUE #( cat_id = lv_ext_cat_idx sub_name = lv_ext_sk_clean count = 1 down = lv_ext_down )
        TO lt_dist_sub_cat.
    ENDIF.

    DATA: lv_ext_json_entry TYPE string.
    lv_ext_json_entry = |\{ "aufnr": "{ lv_ext_aufnr_clean }", | &&
                        |"qmnum": "", | &&
                        |"ktext": "{ lv_ext_clean_txt }", | &&
                        |"auart": "Z001", | &&
                        |"auart_txt": "Breakdown", | &&
                        |"cat_name": "{ lv_ext_cat_name }", | &&
                        |"sub_kat": "{ lv_ext_sk_clean }", | &&
                        |"catatan": "{ lv_ext_ct_clean }", | &&
                        |"date": "{ lv_ext_date }", | &&
                        |"plant": "{ lv_active_plant }", | &&
                        |"dur": "{ lv_ext_dur_p }", | &&
                        |"tech": "{ lv_ext_tek_name }", | &&
                        |"is_act": { lv_ext_is_act } \}|.

    APPEND VALUE #( equnr = lv_ext_key json_item = lv_ext_json_entry )
      TO lt_eq_wo_items.
  ENDLOOP.

  " Bangun JSON rincian Work Order Breakdown per Mesin
  SORT lt_eq_wo_items BY equnr.
  CLEAR gv_eq_wo_json.
  gv_eq_wo_json = '{'.
  DATA: lv_prev_eq TYPE string, lv_first_eq TYPE abap_bool VALUE abap_true,
        lv_first_eq_item TYPE abap_bool VALUE abap_true.

  LOOP AT lt_eq_wo_items INTO DATA(ls_ewi).
    IF ls_ewi-equnr <> lv_prev_eq.
      IF lv_first_eq = abap_true.
        lv_first_eq = abap_false.
        gv_eq_wo_json = gv_eq_wo_json && |"{ ls_ewi-equnr }": [ |.
      ELSE.
        gv_eq_wo_json = gv_eq_wo_json && | ], "{ ls_ewi-equnr }": [ |.
      ENDIF.
      lv_first_eq_item = abap_true.
      lv_prev_eq = ls_ewi-equnr.
    ENDIF.

    IF lv_first_eq_item = abap_true.
      lv_first_eq_item = abap_false.
      gv_eq_wo_json = gv_eq_wo_json && ls_ewi-json_item.
    ELSE.
      gv_eq_wo_json = gv_eq_wo_json && |, | && ls_ewi-json_item.
    ENDIF.
  ENDLOOP.

  IF lv_first_eq = abap_false.
    gv_eq_wo_json = gv_eq_wo_json && | ] \}|.
  ELSE.
    gv_eq_wo_json = '{}'.
  ENDIF.

  " Urutkan kategori utama & sub-kategori dari durasi downtime tertinggi
  SORT lt_dist_cat BY down DESCENDING count DESCENDING.
  SORT lt_dist_sub_cat BY down DESCENDING count DESCENDING.

  DATA: lv_max_dist_down TYPE f VALUE 1,
        lv_tot_all_down  TYPE f VALUE 0,
        lv_tot_all_cnt   TYPE i VALUE 0.
  LOOP AT lt_dist_cat INTO ls_dist_cat.
    IF ls_dist_cat-down > lv_max_dist_down. lv_max_dist_down = ls_dist_cat-down. ENDIF.
    lv_tot_all_down = lv_tot_all_down + ls_dist_cat-down.
    lv_tot_all_cnt  = lv_tot_all_cnt + ls_dist_cat-count.
  ENDLOOP.

  " 7. Kategori Gangguan Downtime & Sub-Kategori Kerusakan (Native HTML5 Accordion Murni)
  gv_wc_dist_html = |<div class="space-y-2.5" id="catDistArea">|.
  LOOP AT lt_dist_cat INTO ls_dist_cat.
    IF ls_dist_cat-count > 0 OR ls_dist_cat-down > 0.
      DATA: lv_dist_bar_pct TYPE p DECIMALS 0,
            lv_d_down_p     TYPE p DECIMALS 1.
      IF lv_max_dist_down > 0.
        lv_dist_bar_pct = ( ls_dist_cat-down / lv_max_dist_down ) * 100.
      ELSE.
        lv_dist_bar_pct = 5.
      ENDIF.
      IF lv_dist_bar_pct < 4. lv_dist_bar_pct = 4. ENDIF.
      lv_d_down_p = ls_dist_cat-down.

      " Kumpulkan sub-kategori untuk kategori ini
      DATA: lv_subs_html TYPE string, lv_sub_cnt TYPE i.
      CLEAR lv_subs_html.
      lv_sub_cnt = 0.

      LOOP AT lt_dist_sub_cat INTO DATA(ls_sub_row) WHERE cat_id = ls_dist_cat-id.
        lv_sub_cnt = lv_sub_cnt + 1.
        DATA: lv_sub_down_p TYPE p DECIMALS 1, lv_sub_pct TYPE p DECIMALS 0.
        lv_sub_down_p = ls_sub_row-down.
        IF ls_dist_cat-down > 0.
          lv_sub_pct = ( ls_sub_row-down / ls_dist_cat-down ) * 100.
        ELSE.
          lv_sub_pct = 0.
        ENDIF.

        lv_subs_html = lv_subs_html &&
          |<div class="flex items-center justify-between text-[11px] py-1.5 border-b border-slate-100 last:border-0">| &&
          |  <div class="flex items-center gap-2 flex-1 min-w-0 pr-2">| &&
          |    <span class="w-1.5 h-1.5 rounded-full shrink-0" style="background-color: { ls_dist_cat-color };"></span>| &&
          |    <span class="font-semibold text-slate-700 truncate">{ ls_sub_row-sub_name }</span>| &&
          |  </div>| &&
          |  <div class="flex items-center gap-3 shrink-0">| &&
          |    <div class="w-24 bg-slate-200/80 rounded-full h-1.5 overflow-hidden hidden sm:block">| &&
          |      <div class="h-full rounded-full" style="width: { lv_sub_pct }%; background-color: { ls_dist_cat-color };"></div>| &&
          |    </div>| &&
          |    <span class="font-mono font-bold text-slate-700 w-28 text-right">{ lv_sub_down_p }j <span class="text-[9px] text-slate-400 font-normal">({ ls_sub_row-count }x &bull; { lv_sub_pct }%)</span></span>| &&
          |  </div>| &&
          |</div>|.
      ENDLOOP.

      IF lv_subs_html IS INITIAL.
        lv_subs_html = |<p class="text-[11px] text-slate-400 italic py-1">No sub-component details recorded.</p>|.
      ENDIF.

      " Render Card Kategori dengan Native HTML5 <details>
      gv_wc_dist_html = gv_wc_dist_html &&
        |<details class="group/cat rounded-xl border border-slate-200/80 bg-white hover:border-purple-300 transition-all shadow-2xs overflow-hidden">| &&
        |  <summary class="flex items-center justify-between p-3 cursor-pointer list-none select-none hover:bg-slate-50/80 transition-colors">| &&
        |    <div class="flex items-center gap-3 flex-1 min-w-0">| &&
        |      <div class="w-8 h-8 rounded-lg flex items-center justify-center text-white text-xs shadow-2xs shrink-0" style="background-color: { ls_dist_cat-color };">| &&
        |        <i class="fas { ls_dist_cat-icon }"></i>| &&
        |      </div>| &&
        |      <div class="flex-1 min-w-0 mr-3">| &&
        |        <div class="flex items-center justify-between mb-1">| &&
        |          <span class="text-xs font-black text-slate-800 flex items-center gap-1.5 truncate">| &&
        |            { ls_dist_cat-name }| &&
        |            <span class="px-1.5 py-0.2 rounded text-[9px] font-bold bg-slate-100 text-slate-500">{ lv_sub_cnt } sub-komponen</span>| &&
        |          </span>| &&
        |          <span class="text-xs font-mono font-extrabold text-slate-700 shrink-0 ml-2">{ lv_d_down_p } Jam <span class="text-[10px] text-slate-400 font-normal">({ ls_dist_cat-count }x)</span></span>| &&
        |        </div>| &&
        |        <div class="w-full bg-slate-100 rounded-full h-2.5 overflow-hidden border border-slate-200/60">| &&
        |          <div class="h-full rounded-full transition-all duration-500" style="width: { lv_dist_bar_pct }%; background-color: { ls_dist_cat-color };"></div>| &&
        |        </div>| &&
        |      </div>| &&
        |    </div>| &&
        |    <div class="text-slate-400 group-open/cat:rotate-90 transition-transform text-xs shrink-0 ml-1">| &&
        |      <i class="fas fa-chevron-right"></i>| &&
        |    </div>| &&
        |  </summary>| &&
        |  <div class="px-4 pb-3 pt-2 bg-slate-50/70 border-t border-slate-100 space-y-1">| &&
        |    <p class="text-[10px] font-extrabold text-slate-400 uppercase tracking-wider mb-2 flex items-center gap-1"><i class="fas fa-sitemap text-purple-400"></i> Rincian Sub-Komponen Kerusakan ({ ls_dist_cat-name }):</p>| &&
        |    { lv_subs_html }| &&
        |  </div>| &&
        |</details>|.
    ENDIF.
  ENDLOOP.
  gv_wc_dist_html = gv_wc_dist_html && |</div>|.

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

    DATA: lv_t_esc_ktext TYPE string, lv_t_eq_clean TYPE string.
    lv_t_esc_ktext = ls_wc_stat-ktext.
    REPLACE ALL OCCURRENCES OF `'` IN lv_t_esc_ktext WITH ` `.
    REPLACE ALL OCCURRENCES OF `"` IN lv_t_esc_ktext WITH ` `.
    REPLACE ALL OCCURRENCES OF `\` IN lv_t_esc_ktext WITH ` `.
    CONDENSE lv_t_esc_ktext.

    lv_t_eq_clean = ls_wc_stat-equnr.
    SHIFT lv_t_eq_clean LEFT DELETING LEADING '0'.

    DATA: lv_t_done_bd TYPE i.
    lv_t_done_bd = ls_wc_stat-bd_count - ls_wc_stat-act_bd.
    IF lv_t_done_bd < 0. lv_t_done_bd = 0. ENDIF.

    DATA: lv_t_act_badge TYPE string, lv_t_done_badge TYPE string.
    IF ls_wc_stat-act_bd > 0.
      lv_t_act_badge =
        |<button type="button" | &&
        |onclick="openEquipmentWoModal('{ lv_t_eq_clean }', '{ lv_t_esc_ktext }', '{ ls_wc_stat-arbpl }', { ls_wc_stat-act_bd })" | &&
        |title="Lihat rincian breakdown aktif" | &&
        |class="inline-flex items-center gap-1 px-2.5 py-0.5 | &&
        |rounded-full text-xs font-black bg-rose-100 hover:bg-rose-200 | &&
        |text-rose-800 hover:text-rose-900 border border-rose-300 | &&
        |shadow-2xs cursor-pointer group font-sans transition-all">| &&
        |<span class="w-1.5 h-1.5 rounded-full bg-rose-500"></span>| &&
        |<span>{ ls_wc_stat-act_bd }x</span>| &&
        |<i class="fas fa-chevron-right text-[7px] opacity-75 group-hover:opacity-100"></i></button>|.
    ELSE.
      lv_t_act_badge =
        |<span class="text-xs font-semibold text-slate-300 | &&
        |font-sans">0</span>|.
    ENDIF.

    IF lv_t_done_bd > 0.
      lv_t_done_badge =
        |<button type="button" | &&
        |onclick="openEquipmentWoModal('{ lv_t_eq_clean }', '{ lv_t_esc_ktext }', '{ ls_wc_stat-arbpl }', { lv_t_done_bd })" | &&
        |title="Lihat rincian breakdown selesai" | &&
        |class="inline-flex items-center gap-1 px-2.5 py-0.5 | &&
        |rounded-full text-xs font-bold | &&
        |bg-emerald-50 hover:bg-emerald-100 | &&
        |text-emerald-700 hover:text-emerald-800 border | &&
        |border-emerald-200 shadow-2xs cursor-pointer group font-sans | &&
        |transition-all">| &&
        |<span>{ lv_t_done_bd }x</span>| &&
        |<i class="fas fa-chevron-right text-[7px] opacity-75 group-hover:opacity-100"></i></button>|.
    ELSE.
      lv_t_done_badge =
        |<span class="text-xs font-semibold text-slate-300 | &&
        |font-sans">0</span>|.
    ENDIF.

    DATA: lv_t_bd_btn TYPE string.
    IF ls_wc_stat-bd_count > 0.
      lv_t_bd_btn =
        |<button type="button" | &&
        |onclick="openEquipmentWoModal('{ lv_t_eq_clean }', '{ lv_t_esc_ktext }', '{ ls_wc_stat-arbpl }', { ls_wc_stat-bd_count })" | &&
        |title="Buka rincian semua breakdown mesin { ls_wc_stat-arbpl }" | &&
        |class="inline-flex items-center gap-1 px-2.5 py-1 rounded-lg | &&
        |bg-rose-100 hover:bg-rose-200 text-rose-800 | &&
        |hover:text-rose-900 | &&
        |font-black text-xs transition-all border border-rose-300 | &&
        |shadow-2xs cursor-pointer group font-sans">| &&
        |<span>{ ls_wc_stat-bd_count }x</span>| &&
        |<i class="fas fa-chevron-right text-[8px] opacity-75 group-hover:opacity-100"></i></button>|.
    ELSE.
      lv_t_bd_btn =
        |<span class="text-xs font-semibold text-slate-400 | &&
        |font-sans">0</span>|.
    ENDIF.

    gv_wc_table_html = gv_wc_table_html &&
      |<tr class="hover:bg-slate-50/50 transition-colors wc-table-row" | &&
      |    data-quadrant="{ ls_wc_stat-quadrant }" | &&
      |    data-section="{ ls_wc_stat-seckey }">| &&
      |  <td class="p-3">| &&
      |    <div class="font-extrabold text-slate-800 text-xs | &&
      |                font-sans">{ ls_wc_stat-arbpl }</div>| &&
      |    <span class="inline-block mt-0.5 px-1.5 py-0.2 rounded | &&
      |                 text-[9px] font-extrabold bg-slate-100 | &&
      |                 text-slate-600 border border-slate-200 | &&
      |                 font-sans">| &&
      |      { ls_wc_stat-section }</span>| &&
      |  </td>| &&
      |  <td class="p-3">| &&
      |    <div class="font-bold text-slate-800 text-sm font-sans">| &&
      |      { ls_wc_stat-ktext }</div>| &&
      |  </td>| &&
      |  <td class="p-3 text-center" | &&
      |      data-order="{ ls_wc_stat-act_bd }">{ lv_t_act_badge }</td>| &&
      |  <td class="p-3 text-center" | &&
      |      data-order="{ lv_t_done_bd }">{ lv_t_done_badge }</td>| &&
      |  <td class="p-3 text-center" | &&
      |      data-order="{ ls_wc_stat-bd_count }">{ lv_t_bd_btn }</td>| &&
      |  <td class="p-3 text-center font-bold text-slate-700 | &&
      |             font-sans" | &&
      |      data-order="{ lv_t_down_p }">{ lv_t_down_p } Jam</td>| &&
      |  <td class="p-3 text-center { lv_avail_color } font-sans" | &&
      |      data-order="{ lv_t_avail_p }">{ lv_t_avail_p }%</td>| &&
      |  <td class="p-3 text-center font-bold text-indigo-700 | &&
      |             bg-indigo-50/50 font-sans" | &&
      |      data-order="{ lv_t_mttr_p }">{ lv_t_mttr_p } Jam</td>| &&
      |  <td class="p-3 text-center font-bold text-slate-700 | &&
      |             font-sans" | &&
      |      data-order="{ lv_t_mtbf_p }">{ lv_t_mtbf_p } Jam</td>| &&
      |  <td class="p-3 text-center">| &&
      |    <span class="px-2.5 py-1 rounded-full text-[11px] | &&
      |                 font-extrabold { ls_wc_stat-badge_class } | &&
      |                 font-sans">{ ls_wc_stat-health }</span>| &&
      |  </td>| &&
      |</tr>|.
  ENDLOOP.

  " 9. Dashboard Kesehatan Mesin per Section (gv_rel_table_html)
  CLEAR gv_rel_table_html.
  TYPES: BEGIN OF ty_wc_sec_agg,
           sec_name   TYPE string,
           sec_key    TYPE string,
           icon       TYPE string,
           color      TYPE string,
           total_mc   TYPE i,
           norm_mc    TYPE i,
           warn_mc    TYPE i,
           crit_mc    TYPE i,
           total_bd   TYPE i,
           active_bd  TYPE i,
           active_mc  TYPE i,
           done_bd    TYPE i,
           total_down TYPE f,
           sum_avail  TYPE f,
           avg_avail  TYPE f,
           mttr       TYPE f,
           mtbf       TYPE f,
           pic_name   TYPE string,
         END OF ty_wc_sec_agg.
  DATA: lt_wc_sec_agg TYPE TABLE OF ty_wc_sec_agg,
        ls_wc_sec_agg TYPE ty_wc_sec_agg.

  IF lv_active_plant = '1000'.
    APPEND VALUE #( sec_name = 'Wood Working (WW)' sec_key = 'WW'
                    icon = 'fa-tree' color = 'amber'
                    pic_name = 'Sulianto & Fuad' ) TO lt_wc_sec_agg.
    APPEND VALUE #( sec_name = 'Section Paneling' sec_key = 'PANEL'
                    icon = 'fa-layer-group' color = 'purple'
                    pic_name = 'Rudy & Sadio' ) TO lt_wc_sec_agg.
    APPEND VALUE #( sec_name = 'Sawmill & Slicer' sec_key = 'SAWMILL'
                    icon = 'fa-scissors' color = 'emerald'
                    pic_name = 'Moh. Roji & Buky' ) TO lt_wc_sec_agg.
    APPEND VALUE #( sec_name = 'Factory Office & Util' sec_key = 'OFFICE'
                    icon = 'fa-building' color = 'cyan'
                    pic_name = 'Rudi Antoni' ) TO lt_wc_sec_agg.
  ELSE.
    APPEND VALUE #( sec_name = 'Section Metal' sec_key = 'METAL'
                    icon = 'fa-gear' color = 'blue'
                    pic_name = 'Anas & Irfan' ) TO lt_wc_sec_agg.
    APPEND VALUE #( sec_name = 'Casegood Section' sec_key = 'CASEGOOD'
                    icon = 'fa-cogs' color = 'indigo'
                    pic_name = 'Samsuri, Nanda, Syahrul, Topik' )
      TO lt_wc_sec_agg.
    APPEND VALUE #( sec_name = 'Chair Section' sec_key = 'CHAIR'
                    icon = 'fa-chair' color = 'pink'
                    pic_name = 'Slamet & Nasyeh' ) TO lt_wc_sec_agg.
    APPEND VALUE #( sec_name = 'Finishing Section' sec_key = 'FINISHING'
                    icon = 'fa-paint-roller' color = 'violet'
                    pic_name = 'Eko & Judan' ) TO lt_wc_sec_agg.
    APPEND VALUE #( sec_name = 'Carton Box & Packing' sec_key = 'CARTON'
                    icon = 'fa-box' color = 'orange'
                    pic_name = 'Eko & Judan' ) TO lt_wc_sec_agg.
    APPEND VALUE #( sec_name = 'Office & Utilities' sec_key = 'OFFICE'
                    icon = 'fa-building' color = 'cyan'
                    pic_name = 'Jainul' ) TO lt_wc_sec_agg.
  ENDIF.

  LOOP AT lt_wc_stat INTO ls_wc_stat.
    READ TABLE lt_wc_sec_agg ASSIGNING FIELD-SYMBOL(<fs_sec>)
      WITH KEY sec_key = ls_wc_stat-seckey.
    IF sy-subrc = 0.
      <fs_sec>-total_mc = <fs_sec>-total_mc + 1.
      IF ls_wc_stat-act_bd > 0.
        <fs_sec>-active_mc = <fs_sec>-active_mc + 1.
        <fs_sec>-active_bd = <fs_sec>-active_bd + ls_wc_stat-act_bd.
      ENDIF.
      IF ls_wc_stat-health = 'Critical'.
        <fs_sec>-crit_mc = <fs_sec>-crit_mc + 1.
      ELSEIF ls_wc_stat-health = 'Warning'.
        <fs_sec>-warn_mc = <fs_sec>-warn_mc + 1.
      ELSE.
        <fs_sec>-norm_mc = <fs_sec>-norm_mc + 1.
      ENDIF.
      <fs_sec>-total_bd = <fs_sec>-total_bd + ls_wc_stat-bd_count.
      <fs_sec>-total_down = <fs_sec>-total_down + ls_wc_stat-downtime.
      <fs_sec>-sum_avail = <fs_sec>-sum_avail + ls_wc_stat-avail_pct.
    ENDIF.
  ENDLOOP.

  LOOP AT lt_wc_sec_agg ASSIGNING <fs_sec>.
    IF <fs_sec>-total_mc > 0.
      <fs_sec>-avg_avail = <fs_sec>-sum_avail / <fs_sec>-total_mc.
    ELSE.
      <fs_sec>-avg_avail = '100.0'.
    ENDIF.
    IF <fs_sec>-total_bd > 0.
      <fs_sec>-mttr = <fs_sec>-total_down / <fs_sec>-total_bd.
      <fs_sec>-mtbf =
        ( lv_wc_planned_hours - <fs_sec>-total_down ) / <fs_sec>-total_bd.
      IF <fs_sec>-mtbf < 0. <fs_sec>-mtbf = 0. ENDIF.
    ELSE.
      <fs_sec>-mttr = 0.
      <fs_sec>-mtbf = lv_wc_planned_hours.
    ENDIF.

    DATA: lv_act_pct        TYPE p DECIMALS 1,
          lv_ready_pct      TYPE p DECIMALS 1,
          lv_done_pct       TYPE p DECIMALS 0,
          lv_sec_down_p     TYPE p DECIMALS 1,
          lv_sec_mttr_p     TYPE p DECIMALS 1,
          lv_sec_mtbf_p     TYPE p DECIMALS 0,
          lv_sec_stat_txt   TYPE string,
          lv_sec_badge_bg   TYPE string,
          lv_sec_bar_bg     TYPE string,
          lv_sec_dot_bg     TYPE string,
          lv_badge_disp_txt TYPE string.

    CLEAR: lv_act_pct, lv_ready_pct, lv_done_pct,
           lv_sec_stat_txt, lv_sec_badge_bg, lv_sec_bar_bg,
           lv_sec_dot_bg, lv_badge_disp_txt.

    " 1. Hitung Persentase BD Aktif & Kesiapan Armada
    IF <fs_sec>-total_mc > 0.
      lv_act_pct =
        ( <fs_sec>-active_mc / <fs_sec>-total_mc ) * 100.
    ELSE.
      lv_act_pct = 0.
    ENDIF.
    lv_ready_pct = 100 - lv_act_pct.
    IF lv_ready_pct < 0. lv_ready_pct = 0. ENDIF.

    " 2. Hitung Persentase Selesai dari Total BD Periode Filter
    <fs_sec>-done_bd = <fs_sec>-total_bd - <fs_sec>-active_bd.
    IF <fs_sec>-done_bd < 0. <fs_sec>-done_bd = 0. ENDIF.
    IF <fs_sec>-total_bd > 0.
      lv_done_pct =
        ( <fs_sec>-done_bd / <fs_sec>-total_bd ) * 100.
    ELSE.
      lv_done_pct = 100.
    ENDIF.

    lv_sec_down_p = <fs_sec>-total_down.
    lv_sec_mttr_p = <fs_sec>-mttr.
    lv_sec_mtbf_p = <fs_sec>-mtbf.

    " Indikator Status: Hijau HANYA jika benar-benar 0 Breakdown Aktif
    IF <fs_sec>-active_bd = 0 AND <fs_sec>-active_mc = 0.
      lv_sec_stat_txt   = 'Prima'.
      lv_badge_disp_txt = |0% Breakdown Aktif &middot; Prima|.
      lv_sec_badge_bg   =
        'bg-emerald-50 text-emerald-700 border-emerald-200'.
      lv_sec_bar_bg     = 'bg-emerald-500'.
      lv_sec_dot_bg     = 'bg-emerald-500'.
    ELSEIF lv_ready_pct >= '85.0'.
      lv_sec_stat_txt   = 'Waspada'.
      lv_badge_disp_txt =
        |{ lv_act_pct }% Breakdown &middot; { <fs_sec>-active_mc } Stop|.
      lv_sec_badge_bg   =
        'bg-amber-50 text-amber-700 border-amber-200'.
      lv_sec_bar_bg     = 'bg-amber-500'.
      lv_sec_dot_bg     = 'bg-amber-500'.
    ELSE.
      lv_sec_stat_txt   = 'Kritis'.
      lv_badge_disp_txt =
        |{ lv_act_pct }% Breakdown &middot; { <fs_sec>-active_mc } Stop|.
      lv_sec_badge_bg   =
        'bg-rose-50 text-rose-700 border-rose-200'.
      lv_sec_bar_bg     = 'bg-rose-500'.
      lv_sec_dot_bg     = 'bg-rose-500'.
    ENDIF.

    DATA: lv_card_html TYPE string.
    lv_card_html =
      |<div onclick="filterTableBySection('{ <fs_sec>-sec_key }')" | &&
      |id="sec_card_{ <fs_sec>-sec_key }" | &&
      |class="sec-health-card bg-white rounded-2xl p-4 border | &&
      |border-slate-200 shadow-xs | &&
      |hover:shadow-md hover:border-blue-400 | &&
      |hover:-translate-y-0.5 transition-all cursor-pointer | &&
      |flex flex-col justify-between select-none group font-sans">| &&
      |  <div>| &&
      |    <div class="flex items-center justify-between gap-2 mb-2.5">| &&
      |      <div class="w-9 h-9 rounded-xl bg-slate-100 | &&
      |                  group-hover:bg-blue-50 text-slate-700 | &&
      |                  group-hover:text-blue-600 flex items-center | &&
      |                  justify-center text-sm shrink-0 | &&
      |                  border border-slate-200 transition-colors">| &&
      |        <i class="fas { <fs_sec>-icon }"></i>| &&
      |      </div>| &&
      |      <span class="px-2.5 py-1 rounded-full text-[11px] | &&
      |                   font-extrabold border { lv_sec_badge_bg } | &&
      |                   shrink-0 shadow-2xs font-sans">| &&
      |        { lv_badge_disp_txt }| &&
      |      </span>| &&
      |    </div>| &&
      |    <div>| &&
      |      <h4 class="text-xs font-black text-slate-800 | &&
      |                 group-hover:text-blue-600 transition-colors | &&
      |                 leading-tight font-sans">| &&
      |        { <fs_sec>-sec_name }</h4>| &&
      |      <div class="flex items-center justify-between mt-1">| &&
      |        <div class="flex items-center gap-1.5">| &&
      |          <span class="w-2 h-2 rounded-full { lv_sec_dot_bg }">| &&
      |          </span>| &&
      |          <span class="text-xs font-bold text-slate-500 | &&
      |                       font-sans">| &&
      |            { <fs_sec>-total_mc } Mesin</span>| &&
      |        </div>| &&
      |        <span class="text-[11px] font-bold text-slate-500 | &&
      |                     font-sans">{ lv_ready_pct }% Siap</span>| &&
      |      </div>| &&
      |    </div>| &&
      |    <div class="w-full bg-slate-100 rounded-full h-1.5 mt-2.5 | &&
      |                overflow-hidden">| &&
      |      <div class="h-full rounded-full { lv_sec_bar_bg } | &&
      |                  transition-all duration-500" | &&
      |           style="width: { lv_ready_pct }%"></div>| &&
      |    </div>| &&
      |    <div class="grid grid-cols-2 gap-2 mt-3 pt-2.5 | &&
      |                border-t border-slate-100 bg-slate-50/70 p-2 | &&
      |                rounded-xl">| &&
      |      <div>| &&
      |        <span class="text-[10px] text-slate-400 font-bold | &&
      |                     uppercase tracking-wider block font-sans">| &&
      |          Breakdown Aktif</span>| &&
      |        <span class="text-xs font-black text-slate-800 | &&
      |                     font-sans">| &&
      |          { <fs_sec>-active_mc } Mesin</span>| &&
      |        <span class="text-[10px] font-bold text-slate-500 | &&
      |                     block font-sans">| &&
      |          { <fs_sec>-active_bd } WO | &&
      |          &middot; { lv_act_pct }%</span>| &&
      |      </div>| &&
      |      <div class="text-right">| &&
      |        <span class="text-[10px] text-slate-400 font-bold | &&
      |                     uppercase tracking-wider block font-sans">| &&
      |          Total Breakdown</span>| &&
      |        <span class="text-xs font-black text-slate-800 | &&
      |                     font-sans">| &&
      |          { <fs_sec>-total_bd }x Breakdown</span>| &&
      |        <span class="text-[10px] font-bold text-emerald-600 | &&
      |                     block font-sans">| &&
      |          { lv_done_pct }% Selesai</span>| &&
      |      </div>| &&
      |    </div>| &&
      |    <div class="flex items-center justify-between text-[11px] | &&
      |                text-slate-500 font-semibold mt-2 px-1 | &&
      |                font-sans">| &&
      |      <span>Down: | &&
      |        <b class="text-slate-700">{ lv_sec_down_p }j</b>| &&
      |      </span>| &&
      |      <span>MTTR: | &&
      |        <b class="text-slate-700">{ lv_sec_mttr_p }j</b>| &&
      |      </span>| &&
      |      <span>MTBF: | &&
      |        <b class="text-slate-700">{ lv_sec_mtbf_p }j</b>| &&
      |      </span>| &&
      |    </div>| &&
      |  </div>| &&
      |  <div class="mt-3 pt-2.5 border-t border-slate-100 flex | &&
      |              items-center justify-between gap-1 text-[11px]">| &&
      |    <div class="flex items-center gap-1 min-w-0">| &&
      |      <i class="fas fa-user-shield text-[10px] text-blue-500 | &&
      |                 shrink-0"></i>| &&
      |      <span class="text-slate-600 font-bold leading-tight | &&
      |                   font-sans">| &&
      |        { <fs_sec>-pic_name }</span>| &&
      |    </div>| &&
      |    <span class="text-[11px] font-black text-blue-600 | &&
      |                 group-hover:translate-x-0.5 | &&
      |                 transition-transform | &&
      |                 flex items-center gap-0.5 shrink-0 font-sans">| &&
      |      Filter <i class="fas fa-chevron-right text-[8px]"></i>| &&
      |    </span>| &&
      |  </div>| &&
      |</div>|.

    gv_rel_table_html = gv_rel_table_html && lv_card_html.
  ENDLOOP.

  IF gv_wc_scatter_json IS INITIAL. gv_wc_scatter_json = '[]'. ENDIF.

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
    WHERE plant = @lv_active_plant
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
           equnr TYPE viaufks-equnr,
           erdat TYPE viaufks-erdat,
           idat2 TYPE viaufks-idat2,
           werks TYPE viaufks-werks,
         END OF ty_perf_wo.
  DATA: lt_perf_wo TYPE TABLE OF ty_perf_wo.

  DATA: lr_kmi1_special_nik TYPE RANGE OF zuser_maint-nik,
        ls_kmi1_special_nik LIKE LINE OF lr_kmi1_special_nik.

  TYPES: BEGIN OF ty_k1_chk,
           nik  TYPE zuser_maint-nik,
           nama TYPE zuser_maint-nama_karyawan,
         END OF ty_k1_chk.
  DATA: lt_k1_chk TYPE TABLE OF ty_k1_chk.

  SELECT nik, nama_karyawan FROM zuser_maint
    WHERE user_role = 'MEKANIK'
    INTO TABLE @lt_k1_chk.

  LOOP AT lt_k1_chk INTO DATA(ls_k1_item).
    DATA(lv_k1_chk_nm) = ls_k1_item-nama.
    TRANSLATE lv_k1_chk_nm TO UPPER CASE.
    IF lv_k1_chk_nm CS 'ANNAS ARDIANSYAH' OR lv_k1_chk_nm CS 'IRFAN FIRDAUS'.
      ls_kmi1_special_nik-sign   = 'I'.
      ls_kmi1_special_nik-option = 'EQ'.
      ls_kmi1_special_nik-low    = ls_k1_item-nik.
      APPEND ls_kmi1_special_nik TO lr_kmi1_special_nik.
    ENDIF.
  ENDLOOP.

  IF lv_active_plant = '1000' AND lr_kmi1_special_nik IS NOT INITIAL.
    IF lv_req_mekanik = 'ALL'.
      SELECT a~aufnr, b~pernr, a~objnr, a~auart, a~ktext, a~equnr, a~erdat, a~idat2, a~werks
        FROM viaufks AS a
        INNER JOIN afvc AS b ON a~aufpl = b~aufpl
        WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
          AND ( a~auart = 'Z001' OR a~auart = 'Z002' OR a~auart = 'Z004' )
          AND a~equnr <> @space
          AND ( a~werks = '1000' OR
              ( a~werks = '2000' AND b~pernr IN @lr_kmi1_special_nik ) )
          AND b~pernr <> @space AND b~pernr <> '00000000'
        INTO TABLE @lt_perf_wo.
    ELSE.
      SELECT a~aufnr, b~pernr, a~objnr, a~auart, a~ktext, a~equnr, a~erdat, a~idat2, a~werks
        FROM viaufks AS a
        INNER JOIN afvc AS b ON a~aufpl = b~aufpl
        WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
          AND ( a~auart = 'Z001' OR a~auart = 'Z002' OR a~auart = 'Z004' )
          AND a~equnr <> @space
          AND ( a~werks = '1000' OR
              ( a~werks = '2000' AND b~pernr IN @lr_kmi1_special_nik ) )
          AND b~pernr = @lv_req_mekanik
        INTO TABLE @lt_perf_wo.
    ENDIF.
  ELSEIF lv_active_plant <> '1000' AND lr_kmi1_special_nik IS NOT INITIAL.
    IF lv_req_mekanik = 'ALL'.
      SELECT a~aufnr, b~pernr, a~objnr, a~auart, a~ktext, a~equnr, a~erdat, a~idat2, a~werks
        FROM viaufks AS a
        INNER JOIN afvc AS b ON a~aufpl = b~aufpl
        WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
          AND ( a~auart = 'Z001' OR a~auart = 'Z002' OR a~auart = 'Z004' )
          AND a~equnr <> @space
          AND a~werks = @lv_active_plant
          AND b~pernr NOT IN @lr_kmi1_special_nik
          AND b~pernr <> @space AND b~pernr <> '00000000'
        INTO TABLE @lt_perf_wo.
    ELSE.
      SELECT a~aufnr, b~pernr, a~objnr, a~auart, a~ktext, a~equnr, a~erdat, a~idat2, a~werks
        FROM viaufks AS a
        INNER JOIN afvc AS b ON a~aufpl = b~aufpl
        WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
          AND ( a~auart = 'Z001' OR a~auart = 'Z002' OR a~auart = 'Z004' )
          AND a~equnr <> @space
          AND a~werks = @lv_active_plant
          AND b~pernr NOT IN @lr_kmi1_special_nik
          AND b~pernr = @lv_req_mekanik
        INTO TABLE @lt_perf_wo.
    ENDIF.
  ELSE.
    IF lv_req_mekanik = 'ALL'.
      SELECT a~aufnr, b~pernr, a~objnr, a~auart, a~ktext, a~equnr, a~erdat, a~idat2, a~werks
        FROM viaufks AS a
        INNER JOIN afvc AS b ON a~aufpl = b~aufpl
        WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
          AND ( a~auart = 'Z001' OR a~auart = 'Z002' OR a~auart = 'Z004' )
          AND a~equnr <> @space
          AND a~werks = @lv_active_plant
          AND b~pernr <> @space AND b~pernr <> '00000000'
        INTO TABLE @lt_perf_wo.
    ELSE.
      SELECT a~aufnr, b~pernr, a~objnr, a~auart, a~ktext, a~equnr, a~erdat, a~idat2, a~werks
        FROM viaufks AS a
        INNER JOIN afvc AS b ON a~aufpl = b~aufpl
        WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
          AND ( a~auart = 'Z001' OR a~auart = 'Z002' OR a~auart = 'Z004' )
          AND a~equnr <> @space
          AND a~werks = @lv_active_plant
          AND b~pernr = @lv_req_mekanik
        INTO TABLE @lt_perf_wo.
    ENDIF.
  ENDIF.

  SORT lt_perf_wo BY aufnr pernr.
  DELETE ADJACENT DUPLICATES FROM lt_perf_wo COMPARING aufnr pernr.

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

    TYPES: BEGIN OF ty_equi_txt,
             equnr TYPE equi-equnr,
             eqktx TYPE eqkt-eqktx,
           END OF ty_equi_txt.
    DATA: lt_perf_eqkt TYPE TABLE OF ty_equi_txt.
    SELECT equnr, eqktx FROM eqkt
      FOR ALL ENTRIES IN @lt_perf_wo
      WHERE equnr = @lt_perf_wo-equnr AND spras = @sy-langu
      INTO TABLE @lt_perf_eqkt.
    SORT lt_perf_eqkt BY equnr.

    SELECT objnr, stat FROM jest
      FOR ALL ENTRIES IN @lt_perf_wo
      WHERE objnr = @lt_perf_wo-objnr AND stat = 'I0045' AND inact = @space
      INTO TABLE @DATA(lt_perf_teco).
    SORT lt_perf_teco BY objnr.

    TYPES: BEGIN OF ty_tek_wo_item,
             nik       TYPE zuser_maint-nik,
             json_item TYPE string,
           END OF ty_tek_wo_item.
    DATA: lt_tek_wo_items TYPE TABLE OF ty_tek_wo_item.

    TYPES: BEGIN OF ty_perf_afru_sum,
             aufnr TYPE aufnr,
             mnt   TYPE f,
           END OF ty_perf_afru_sum.
    DATA: lt_perf_afru_sum TYPE HASHED TABLE OF ty_perf_afru_sum
                           WITH UNIQUE KEY aufnr,
          ls_perf_afru_sum TYPE ty_perf_afru_sum.

    LOOP AT lt_perf_afru INTO ls_perf_afru.
      DATA: lv_m_calc_p TYPE f.
      IF ls_perf_afru-ismnu = 'MIN'.
        lv_m_calc_p = ls_perf_afru-ismnw.
      ELSEIF ls_perf_afru-ismnu = 'HR' OR ls_perf_afru-ismnu = 'H'.
        lv_m_calc_p = ls_perf_afru-ismnw * 60.
      ELSE.
        lv_m_calc_p = ls_perf_afru-ismnw.
      ENDIF.
      READ TABLE lt_perf_afru_sum ASSIGNING FIELD-SYMBOL(<fs_pas_u>)
        WITH TABLE KEY aufnr = ls_perf_afru-aufnr.
      IF sy-subrc = 0.
        <fs_pas_u>-mnt = <fs_pas_u>-mnt + lv_m_calc_p.
      ELSE.
        CLEAR ls_perf_afru_sum.
        ls_perf_afru_sum-aufnr = ls_perf_afru-aufnr.
        ls_perf_afru_sum-mnt   = lv_m_calc_p.
        INSERT ls_perf_afru_sum INTO TABLE lt_perf_afru_sum.
      ENDIF.
    ENDLOOP.

    DATA: lv_perf_mnt TYPE f.

    LOOP AT lt_perf_wo ASSIGNING FIELD-SYMBOL(<fs_pwo>).
      CLEAR: lv_perf_mnt.

      " Abaikan user testing dummy
      DATA: lv_tek_nama TYPE zuser_maint-nama_karyawan.
      CLEAR lv_tek_nama.
      READ TABLE lt_perf_user INTO DATA(ls_pu) WITH KEY nik = <fs_pwo>-pernr BINARY SEARCH.
      IF sy-subrc = 0.
        lv_tek_nama = ls_pu-nama.
        DATA(lv_chk_dummy) = ls_pu-nama.
        TRANSLATE lv_chk_dummy TO UPPER CASE.
        IF lv_chk_dummy CS 'KELVIN ERLANGGA'
           OR lv_chk_dummy CS 'MOHAMMAD SHOLEH'
           OR lv_chk_dummy CS 'AHMAD RIDHO'
           OR lv_chk_dummy CS 'DANIEL KURNIA'
           OR lv_chk_dummy CS 'DAVID RIZALDY'.
          CONTINUE.
        ENDIF.
      ELSE.
        lv_tek_nama = <fs_pwo>-pernr.
      ENDIF.

      READ TABLE lt_perf_tek ASSIGNING FIELD-SYMBOL(<fs_ptek>) WITH TABLE KEY nik = <fs_pwo>-pernr.
      IF sy-subrc <> 0.
        CLEAR ls_perf_tek.
        ls_perf_tek-nik = <fs_pwo>-pernr.
        ls_perf_tek-nama = lv_tek_nama.
        ls_perf_tek-total_wo = 1.
        ls_perf_tek-total_mnt = 0.
        INSERT ls_perf_tek INTO TABLE lt_perf_tek ASSIGNING <fs_ptek>.
      ELSE.
        <fs_ptek>-total_wo = <fs_ptek>-total_wo + 1.
      ENDIF.

      READ TABLE lt_perf_afru_sum INTO ls_perf_afru_sum
        WITH TABLE KEY aufnr = <fs_pwo>-aufnr.
      IF sy-subrc = 0.
        lv_perf_mnt = ls_perf_afru_sum-mnt.
      ENDIF.
      <fs_ptek>-total_mnt = <fs_ptek>-total_mnt + lv_perf_mnt.

      READ TABLE lt_perf_teco TRANSPORTING NO FIELDS WITH KEY objnr = <fs_pwo>-objnr BINARY SEARCH.
      DATA(lv_is_cwo) = xsdbool( sy-subrc = 0 OR ( <fs_pwo>-idat2 IS NOT INITIAL AND <fs_pwo>-idat2 <> '00000000' ) ).
      IF lv_is_cwo = abap_true.
        <fs_ptek>-completed_wo = <fs_ptek>-completed_wo + 1.

        " Kumpulkan rincian completed WO
        DATA: lv_c_aufnr TYPE string, lv_c_ktext TYPE string, lv_c_auart_txt TYPE string,
              lv_c_eqktx TYPE string, lv_c_date TYPE string, lv_c_dur_p TYPE p DECIMALS 1.

        lv_c_aufnr = <fs_pwo>-aufnr. SHIFT lv_c_aufnr LEFT DELETING LEADING '0'.
        lv_c_ktext = <fs_pwo>-ktext.
        REPLACE ALL OCCURRENCES OF `'` IN lv_c_ktext WITH ` `.
        REPLACE ALL OCCURRENCES OF `"` IN lv_c_ktext WITH ` `.
        REPLACE ALL OCCURRENCES OF `\` IN lv_c_ktext WITH ` `.
        CONDENSE lv_c_ktext.

        CASE <fs_pwo>-auart.
          WHEN 'Z001'. lv_c_auart_txt = 'Breakdown'.
          WHEN 'Z002'. lv_c_auart_txt = 'Preventive'.
          WHEN 'Z004'. lv_c_auart_txt = 'Relocation'.
          WHEN OTHERS. lv_c_auart_txt = 'Work Order'.
        ENDCASE.

        CLEAR lv_c_eqktx.
        READ TABLE lt_perf_eqkt INTO DATA(ls_peq) WITH KEY equnr = <fs_pwo>-equnr BINARY SEARCH.
        IF sy-subrc = 0.
          lv_c_eqktx = ls_peq-eqktx.
          REPLACE ALL OCCURRENCES OF `'` IN lv_c_eqktx WITH ` `.
          REPLACE ALL OCCURRENCES OF `"` IN lv_c_eqktx WITH ` `.
          REPLACE ALL OCCURRENCES OF `\` IN lv_c_eqktx WITH ` `.
          CONDENSE lv_c_eqktx.
        ENDIF.

        DATA: lv_c_equnr TYPE string.
        lv_c_equnr = <fs_pwo>-equnr.
        SHIFT lv_c_equnr LEFT DELETING LEADING '0'.

        DATA: lv_c_date_raw TYPE d.
        IF <fs_pwo>-idat2 IS NOT INITIAL AND <fs_pwo>-idat2 <> '00000000'.
          lv_c_date_raw = <fs_pwo>-idat2.
        ELSE.
          lv_c_date_raw = <fs_pwo>-erdat.
        ENDIF.
        IF lv_c_date_raw IS NOT INITIAL.
          lv_c_date = |{ lv_c_date_raw+6(2) }.{ lv_c_date_raw+4(2) }.{ lv_c_date_raw(4) }|.
        ELSE.
          lv_c_date = '-'.
        ENDIF.

        lv_c_dur_p = lv_perf_mnt / 60.

        DATA: lv_c_item_json TYPE string.
        lv_c_item_json = |\{ "aufnr": "{ lv_c_aufnr }", | &&
                         |"ktext": "{ lv_c_ktext }", | &&
                         |"auart": "{ <fs_pwo>-auart }", | &&
                         |"auart_txt": "{ lv_c_auart_txt }", | &&
                         |"equnr": "{ lv_c_equnr }", | &&
                         |"eqktx": "{ lv_c_eqktx }", | &&
                         |"date": "{ lv_c_date }", | &&
                         |"plant": "{ <fs_pwo>-werks }", | &&
                         |"dur": "{ lv_c_dur_p }" \}|.

        APPEND VALUE #( nik = <fs_pwo>-pernr json_item = lv_c_item_json ) TO lt_tek_wo_items.
      ENDIF.
    ENDLOOP.
  ENDIF.

  IF lv_active_plant <> '1000' AND lr_kmi1_special_nik IS NOT INITIAL.
    DELETE lt_tek_wo_items WHERE nik IN lr_kmi1_special_nik.
  ENDIF.

  CLEAR gv_perf_wo_json.
  gv_perf_wo_json = '{'.
  DATA: lv_prev_nik TYPE zuser_maint-nik, lv_first_nik TYPE abap_bool VALUE abap_true,
        lv_first_item TYPE abap_bool VALUE abap_true.
  SORT lt_tek_wo_items BY nik.

  LOOP AT lt_tek_wo_items INTO DATA(ls_two).
    IF ls_two-nik <> lv_prev_nik.
      IF lv_first_nik = abap_true.
        lv_first_nik = abap_false.
        gv_perf_wo_json = gv_perf_wo_json && |"{ ls_two-nik }": [ |.
      ELSE.
        gv_perf_wo_json = gv_perf_wo_json && | ], "{ ls_two-nik }": [ |.
      ENDIF.
      lv_first_item = abap_true.
      lv_prev_nik = ls_two-nik.
    ENDIF.

    IF lv_first_item = abap_true.
      lv_first_item = abap_false.
      gv_perf_wo_json = gv_perf_wo_json && ls_two-json_item.
    ELSE.
      gv_perf_wo_json = gv_perf_wo_json && |, | && ls_two-json_item.
    ENDIF.
  ENDLOOP.

  IF lv_first_nik = abap_false.
    gv_perf_wo_json = gv_perf_wo_json && | ] \}|.
  ELSE.
    gv_perf_wo_json = '{}'.
  ENDIF.

  DELETE lt_perf_tek WHERE nama CS 'Kelvin Erlangga'
                        OR nama CS 'Mohammad Sholeh'
                        OR nama CS 'Ahmad Ridho'
                        OR nama CS 'Daniel Kurnia'
                        OR nama CS 'David Rizaldy'.

  IF lv_active_plant <> '1000' AND lv_active_plant <> '2000'.
    DELETE lt_perf_tek WHERE nama CS 'Annas Ardiansyah'
                          OR nama CS 'Irfan Firdaus'.
  ELSEIF lv_active_plant = '2000'.
    DATA: lt_k2_perf_off TYPE TABLE OF string, lv_k2_po TYPE string.
    APPEND 'Annas Ardiansyah' TO lt_k2_perf_off.
    APPEND 'Mochammad Irfan Firdaus' TO lt_k2_perf_off.
    APPEND 'Slamet Riduwan' TO lt_k2_perf_off.
    APPEND 'Muhammad Nasyeh Aditya' TO lt_k2_perf_off.
    APPEND 'Eko Haryo Budi Prasetyo' TO lt_k2_perf_off.
    APPEND 'Ajudan Laksamana Yustiarno Putra' TO lt_k2_perf_off.
    APPEND 'Samsuri' TO lt_k2_perf_off.
    APPEND 'Fernanda Syafyuda Novarian Pradana' TO lt_k2_perf_off.
    APPEND 'Muhammad Syahrul Masgianto' TO lt_k2_perf_off.
    APPEND 'Thaufiq Dwi Cahyono' TO lt_k2_perf_off.
    APPEND 'Jainul Arifin' TO lt_k2_perf_off.

    LOOP AT lt_k2_perf_off INTO lv_k2_po.
      DATA(lv_k2_po_u) = lv_k2_po. TRANSLATE lv_k2_po_u TO UPPER CASE.
      DATA: lv_k2_pkey TYPE string.
      IF lv_k2_po_u CS 'ANNAS'. lv_k2_pkey = 'ANNAS'.
      ELSEIF lv_k2_po_u CS 'IRFAN'. lv_k2_pkey = 'IRFAN'.
      ELSEIF lv_k2_po_u CS 'SLAMET'. lv_k2_pkey = 'SLAMET'.
      ELSEIF lv_k2_po_u CS 'NASYEH'. lv_k2_pkey = 'NASYEH'.
      ELSEIF lv_k2_po_u CS 'EKO'. lv_k2_pkey = 'EKO'.
      ELSEIF lv_k2_po_u CS 'AJUDAN' OR lv_k2_po_u CS 'JUDAN'.
        lv_k2_pkey = 'JUDAN'.
      ELSEIF lv_k2_po_u CS 'SAMSURI'. lv_k2_pkey = 'SAMSURI'.
      ELSEIF lv_k2_po_u CS 'FERNANDA' OR lv_k2_po_u CS 'NANDA'.
        lv_k2_pkey = 'NANDA'.
      ELSEIF lv_k2_po_u CS 'SYAHRUL'. lv_k2_pkey = 'SYAHRUL'.
      ELSEIF lv_k2_po_u CS 'THAUFIQ' OR lv_k2_po_u CS 'TOPIK'.
        lv_k2_pkey = 'TOPIK'.
      ELSEIF lv_k2_po_u CS 'JAINUL'. lv_k2_pkey = 'JAINUL'.
      ELSE. lv_k2_pkey = lv_k2_po_u.
      ENDIF.

      DATA: lv_fnd_perf2 TYPE abap_bool VALUE abap_false.
      LOOP AT lt_perf_tek ASSIGNING <fs_ptek>.
        DATA(lv_pt2_u) = <fs_ptek>-nama. TRANSLATE lv_pt2_u TO UPPER CASE.
        IF lv_pt2_u CS lv_k2_pkey.
          lv_fnd_perf2 = abap_true.
          <fs_ptek>-nama = lv_k2_po.
          EXIT.
        ENDIF.
      ENDLOOP.
      IF lv_fnd_perf2 = abap_false.
        CLEAR ls_perf_tek.
        ls_perf_tek-nik          = |K2_{ sy-tabix }|.
        ls_perf_tek-nama         = lv_k2_po.
        ls_perf_tek-total_wo     = 0.
        ls_perf_tek-completed_wo = 0.
        ls_perf_tek-total_mnt    = 0.
        INSERT ls_perf_tek INTO TABLE lt_perf_tek.
      ENDIF.
    ENDLOOP.
  ELSE.
    " Pastikan seluruh 9 teknisi resmi KMI 1 selalu muncul di leaderboard
    DATA: lt_k1_perf_off TYPE TABLE OF string, lv_k1_po TYPE string.
    APPEND 'Annas Ardiansyah' TO lt_k1_perf_off.
    APPEND 'Mochammad Irfan Firdaus' TO lt_k1_perf_off.
    APPEND 'Sulianto' TO lt_k1_perf_off.
    APPEND 'Moch. Fuad Firmansyah' TO lt_k1_perf_off.
    APPEND 'Rudy Hadi Purnomo' TO lt_k1_perf_off.
    APPEND 'Sadio' TO lt_k1_perf_off.
    APPEND 'Moh. Roji' TO lt_k1_perf_off.
    APPEND 'Buky Ade Firmansyah' TO lt_k1_perf_off.
    APPEND 'Rudi Antoni' TO lt_k1_perf_off.

    LOOP AT lt_k1_perf_off INTO lv_k1_po.
      DATA(lv_k1_po_u) = lv_k1_po. TRANSLATE lv_k1_po_u TO UPPER CASE.
      DATA: lv_k1_pkey TYPE string.
      IF lv_k1_po_u CS 'ANNAS'. lv_k1_pkey = 'ANNAS'.
      ELSEIF lv_k1_po_u CS 'IRFAN'. lv_k1_pkey = 'IRFAN'.
      ELSEIF lv_k1_po_u CS 'SULI'. lv_k1_pkey = 'SULI'.
      ELSEIF lv_k1_po_u CS 'FUAD'. lv_k1_pkey = 'FUAD'.
      ELSEIF lv_k1_po_u CS 'RUDY'. lv_k1_pkey = 'RUDY'.
      ELSEIF lv_k1_po_u CS 'SADIO'. lv_k1_pkey = 'SADIO'.
      ELSEIF lv_k1_po_u CS 'ROJI'. lv_k1_pkey = 'ROJI'.
      ELSEIF lv_k1_po_u CS 'BUKY'. lv_k1_pkey = 'BUKY'.
      ELSEIF lv_k1_po_u CS 'ANTONI'. lv_k1_pkey = 'ANTONI'.
      ELSE. lv_k1_pkey = lv_k1_po_u.
      ENDIF.

      DATA: lv_fnd_perf TYPE abap_bool VALUE abap_false.
      LOOP AT lt_perf_tek ASSIGNING <fs_ptek>.
        DATA(lv_pt_u) = <fs_ptek>-nama. TRANSLATE lv_pt_u TO UPPER CASE.
        IF lv_pt_u CS lv_k1_pkey.
          lv_fnd_perf = abap_true.
          <fs_ptek>-nama = lv_k1_po.
          EXIT.
        ENDIF.
      ENDLOOP.
      IF lv_fnd_perf = abap_false.
        DATA: lv_p_nik TYPE zuser_maint-nik.
        CLEAR lv_p_nik.
        LOOP AT lt_k1_chk INTO DATA(ls_k1_u).
          DATA(lv_u_chk) = ls_k1_u-nama. TRANSLATE lv_u_chk TO UPPER CASE.
          IF lv_u_chk CS lv_k1_pkey.
            lv_p_nik = ls_k1_u-nik.
            EXIT.
          ENDIF.
        ENDLOOP.
        IF lv_p_nik IS INITIAL.
          lv_p_nik = |9999000{ sy-tabix }|.
        ENDIF.
        CLEAR ls_perf_tek.
        ls_perf_tek-nik          = lv_p_nik.
        ls_perf_tek-nama         = lv_k1_po.
        ls_perf_tek-total_wo     = 0.
        ls_perf_tek-completed_wo = 0.
        ls_perf_tek-total_mnt    = 0.
        INSERT ls_perf_tek INTO TABLE lt_perf_tek.
      ENDIF.
    ENDLOOP.
  ENDIF.

  gv_perf_total_tek = lines( lt_perf_tek ).

  DATA: lt_perf_sorted TYPE STANDARD TABLE OF ty_perf_tek.
  LOOP AT lt_perf_tek ASSIGNING <fs_ptek>.
    APPEND <fs_ptek> TO lt_perf_sorted.
  ENDLOOP.
  SORT lt_perf_sorted BY completed_wo DESCENDING total_mnt DESCENDING total_wo DESCENDING.

  DATA: lv_perf_rank TYPE i,
        lv_perf_dur TYPE p DECIMALS 1,
        lv_perf_pct TYPE p DECIMALS 1,
        lv_perf_js TYPE string.

  LOOP AT lt_perf_sorted INTO ls_perf_tek.
    lv_perf_rank = lv_perf_rank + 1.

    lv_perf_js = ls_perf_tek-nama.
    REPLACE ALL OCCURRENCES OF `'` IN lv_perf_js WITH ` `.
    REPLACE ALL OCCURRENCES OF `"` IN lv_perf_js WITH ` `.
    CONDENSE lv_perf_js.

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
      lv_rank_badge = '<span class="inline-flex items-center justify-center ' &&
                      'gap-1.5 font-black text-xs text-amber-600">' &&
                      '<i class="fas fa-trophy text-amber-500 text-xs"></i> 1</span>'.
    ELSEIF lv_perf_rank = 2.
      lv_rank_badge = '<span class="inline-flex items-center justify-center ' &&
                      'gap-1.5 font-black text-xs text-slate-500">' &&
                      '<i class="fas fa-medal text-slate-400 text-xs"></i> 2</span>'.
    ELSEIF lv_perf_rank = 3.
      lv_rank_badge = '<span class="inline-flex items-center justify-center ' &&
                      'gap-1.5 font-black text-xs text-amber-700">' &&
                      '<i class="fas fa-medal text-amber-700 text-xs"></i> 3</span>'.
    ELSE.
      lv_rank_badge = |<span class="text-slate-400 font-bold text-xs">{ lv_perf_rank }</span>|.
    ENDIF.

    DATA: lv_perf_total_hrs TYPE p DECIMALS 1.
    lv_perf_total_hrs = ls_perf_tek-total_mnt / 60.

    DATA: lv_btn_act TYPE string,
          lv_btn_cls TYPE string.

    lv_btn_act = |openTeknisiWoModal('{ ls_perf_tek-nik }', | &&
                 |'{ lv_perf_js }', { ls_perf_tek-completed_wo })|.
    lv_btn_cls = |inline-flex items-center gap-1.5 px-3 py-1 rounded-lg | &&
                 |bg-blue-50 hover:bg-blue-100 text-blue-600 hover:text-blue-700 | &&
                 |font-extrabold text-xs border border-blue-200 shadow-2xs | &&
                 |hover:shadow-xs transition-all cursor-pointer group|.

    gv_perf_table_html = gv_perf_table_html &&
      |<tr class="hover:bg-slate-50 transition-colors">| &&
      |<td class="text-center">{ lv_rank_badge }</td>| &&
      |<td class="font-bold text-slate-700">| &&
      |  <button type="button" onclick="{ lv_btn_act }" | &&
      |    class="text-left font-bold text-slate-800 hover:text-blue-600 transition-colors cursor-pointer">| &&
      |    { ls_perf_tek-nama }| &&
      |  </button>| &&
      |</td>| &&
      |<td class="text-center">| &&
      |  <button type="button" onclick="{ lv_btn_act }" class="{ lv_btn_cls }">| &&
      |    <span>{ ls_perf_tek-completed_wo }</span>| &&
      |    <i class="fas fa-arrow-up-right-from-square text-[9px] | &&
      |opacity-60 group-hover:opacity-100 transition-opacity"></i>| &&
      |  </button>| &&
      |</td>| &&
      |<td class="text-center font-bold text-emerald-600 font-mono">{ lv_perf_total_hrs }</td>| &&
      |<td class="text-center font-extrabold text-indigo-700 bg-indigo-50/50 font-mono">{ lv_perf_dur }</td>| &&
      |</tr>|.

    IF lv_perf_rank <= 10.
      IF gv_perf_chart_lbl IS INITIAL.
        gv_perf_chart_lbl = |'{ lv_perf_js }'|.
        gv_perf_chart_dat = |{ ls_perf_tek-completed_wo }|.
        gv_perf_dur_chart_dat = |{ lv_perf_dur }|.
      ELSE.
        gv_perf_chart_lbl = gv_perf_chart_lbl && |, '{ lv_perf_js }'|.
        gv_perf_chart_dat = gv_perf_chart_dat && |, { ls_perf_tek-completed_wo }|.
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
      AND iwerk = @lv_active_plant
      AND qmdat >= @( sy-datum - 180 )
    ORDER BY qmnum DESCENDING
    INTO TABLE @lt_req.

  " Filter khusus Korline untuk tab Request (Hanya 14 Mesin Pak Feri)
  IF lv_role = 'KORLINE' OR lv_role = 'Korline'.
    DATA: lr_req_kor_eq TYPE RANGE OF equnr,
          ls_req_kor_eq LIKE LINE OF lr_req_kor_eq.
    DATA: lt_req_kraw   TYPE TABLE OF equnr.

    SELECT equnr FROM equi
      WHERE invnr IN ( 'MT.0088', 'MT.0089', 'MT.0090', 'MT.0133', 'MT.0092',
                       'MT.0093', 'MT.0094', 'MT.0095', 'MT.0096', 'MT.0097',
                       'MT.0098', 'MT.0099', '0759', 'MT.0102', '.0759' )
         OR invnr LIKE '%0759%'
         OR equnr = '10074593'
      INTO TABLE @lt_req_kraw.

    ls_req_kor_eq-sign   = 'I'.
    ls_req_kor_eq-option = 'EQ'.
    ls_req_kor_eq-low    = '10074593'.
    APPEND ls_req_kor_eq TO lr_req_kor_eq.

    LOOP AT lt_req_kraw INTO DATA(ls_rkraw).
      ls_req_kor_eq-low = ls_rkraw.
      APPEND ls_req_kor_eq TO lr_req_kor_eq.
    ENDLOOP.

    SORT lr_req_kor_eq BY low.
    DELETE ADJACENT DUPLICATES FROM lr_req_kor_eq COMPARING low.

    DELETE lt_req WHERE equnr NOT IN lr_req_kor_eq.
  ENDIF.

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

  DATA: lv_exec_avail_color TYPE string, lv_avail_bg TYPE string.
  IF lv_exec_avail_val >= 95.
    lv_exec_avail_color = 'text-emerald-600'. lv_avail_bg = 'bg-emerald-50 border-emerald-100'.
  ELSEIF lv_exec_avail_val >= 85.
    lv_exec_avail_color = 'text-amber-600'. lv_avail_bg = 'bg-amber-50 border-amber-100'.
  ELSE.
    lv_exec_avail_color = 'text-rose-600'. lv_avail_bg = 'bg-rose-50 border-rose-100'.
  ENDIF.

  gv_exec_kpi_html = gv_exec_kpi_html &&
    |<div class="{ lv_avail_bg } rounded-lg border p-3 text-center">| &&
    |<p class="text-2xl font-extrabold { lv_exec_avail_color }">{ lv_exec_avail_val }%</p>| &&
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
ELSEIF gv_tab = 'CNC_SUITE'.

  " 1. Tarik Master Equipment Aktif
  TYPES: BEGIN OF ty_cnc_eq_raw,
           equnr TYPE v_equi-equnr,
           eqktx TYPE eqkt-eqktx,
           invnr TYPE equi-invnr,
           tplnr TYPE iflot-tplnr,
           iwerk TYPE v_equi-iwerk,
         END OF ty_cnc_eq_raw.
  DATA: lt_cnc_eq_raw TYPE TABLE OF ty_cnc_eq_raw,
        ls_cnc_eq_raw TYPE ty_cnc_eq_raw.

  SELECT a~equnr, b~eqktx, c~invnr, a~tplnr, a~iwerk
    FROM v_equi AS a
    LEFT OUTER JOIN eqkt AS b ON a~equnr = b~equnr AND b~spras = @sy-langu
    LEFT OUTER JOIN equi AS c ON a~equnr = c~equnr
    WHERE a~datbi = '99991231' AND a~iwerk = @lv_active_plant
    INTO TABLE @lt_cnc_eq_raw.

  " Master Resmi Mesin Unit CNC (Berdasarkan Katalog Work Center Resmi Pemilik)
  TYPES: BEGIN OF ty_official_cnc,
           code     TYPE string,
           name     TYPE string,
           wc       TYPE string,
           section  TYPE string,
         END OF ty_official_cnc.
  DATA: lt_official_cnc TYPE TABLE OF ty_official_cnc,
        ls_off_cnc      TYPE ty_official_cnc.

  IF lv_active_plant = '1000'.
    APPEND VALUE #( code = 'MP.0605' name = 'CNC ROUTER HEIAN NC-271 PMC' wc = 'WC076' section = 'Part Preparation' ) TO lt_official_cnc.
    APPEND VALUE #( code = 'MT.0042' name = 'CNC BAND SAW MZ UNIVERSAL' wc = 'WC039' section = 'Part Preparation' ) TO lt_official_cnc.
    APPEND VALUE #( code = 'MP.0558' name = 'CNC ROUTER HEIAN NC-531P-FS' wc = 'WC072' section = 'Part Preparation' ) TO lt_official_cnc.
    APPEND VALUE #( code = 'MP.0186' name = 'CNC ROUTER SHODA 516 4 HEAD(CNC 3)' wc = '-' section = 'Part Preparation' ) TO lt_official_cnc.
    APPEND VALUE #( code = 'MP.0568' name = 'CNC PLANER' wc = '-' section = 'Part Preparation' ) TO lt_official_cnc.
    APPEND VALUE #( code = 'MP.0187' name = 'CNC ROUTER SHODA 516 HEAD/NC-163 (CNC 2)' wc = 'WC073' section = 'Part Preparation' ) TO lt_official_cnc.
    APPEND VALUE #( code = 'MP.0633' name = 'CNC SHODA NC-291.671' wc = 'WC079' section = 'Part Preparation' ) TO lt_official_cnc.
    APPEND VALUE #( code = '0478' name = 'CNC HEIAN NC 151 MC' wc = 'WC569' section = 'Part Preparation' ) TO lt_official_cnc.
    APPEND VALUE #( code = 'MP.0553' name = 'CNC SHODA NCW 516-1346' wc = 'WC080' section = 'Part Preparation' ) TO lt_official_cnc.
    APPEND VALUE #( code = 'MK.0036' name = 'CNC GRINDER 5 AXIS  SCHNEEBERGER ARIES NGP+' wc = '-' section = 'Toolroom' ) TO lt_official_cnc.
    APPEND VALUE #( code = 'MP.0502' name = 'CNC MAL CPM 3020 XYZ' wc = '-' section = 'Toolroom' ) TO lt_official_cnc.
  ELSEIF lv_active_plant = '2000'.
    IF lv_role = 'KORLINE' OR lv_role = 'Korline'.
      " Khusus Korline Machining (Pak Feri): Hanya 14 Mesin Casegood Beliau
      APPEND VALUE #( code = 'MT.0088' name = 'CNC CMS ARES 3618 PX5 7821' wc = 'Machining' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MT.0089' name = 'CNC CMS ARES 3618 PX5 7822' wc = 'Machining' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MT.0090' name = 'CMS HYPSOS 4818 B675' wc = 'Machining' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MT.0133' name = 'SHODA NC 516' wc = 'Machining' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MT.0092' name = 'CNC CMS ARES 3618 PX5 7823' wc = 'Machining' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MT.0093' name = 'CNC ROUTER HEIAN ER-331P' wc = 'Machining' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MT.0094' name = 'CNC HEIAN ER - 431PS - 21' wc = 'Machining' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MT.0095' name = 'BACCI MASTER' wc = 'Machining' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MT.0096' name = 'CMS HYPSOS 4818 B676' wc = 'Machining' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MT.0097' name = 'CMS HYPSOS 4818 B825' wc = 'Machining' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MT.0098' name = 'CNC CMS ARES 3618 PX5 7824' wc = 'Machining' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MT.0099' name = 'CNC HEIAN SR 431 P' wc = 'Machining' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = '0759'    name = 'IMA NOVIMAT COMPACT L12' wc = 'Machining' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MT.0102' name = 'BALESTRINI IDEA 150' wc = 'Machining' section = 'Machining Case Goods' ) TO lt_official_cnc.
    ELSE.
      " Viewer biasa / Admin: Seluruh 64 Mesin KMI 2
      APPEND VALUE #( code = 'MP.0557' name = 'CNC ROUTER HEIAN ER-431 PS' wc = 'WC552' section = 'Brunswick' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MT.0075' name = 'CNC BACCI MASTER FLAT' wc = 'WC293' section = 'Brunswick' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MT.0076' name = 'CNC BACCI SN: 1843' wc = 'WC082' section = 'Brunswick' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MT.0077' name = 'CNC HEIAN NC 631PFHC' wc = 'WC286' section = 'Brunswick' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MK.0037' name = 'CNC BACCI MASTER FLAT MAST/02 SN.1864' wc = 'WC291' section = 'Brunswick' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0342' name = 'CNC ROUTER (9)' wc = 'WC091' section = 'Bed & Dining' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0591' name = 'CNC NC 272P HEIAN' wc = 'WC094' section = 'Bed & Dining' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0190' name = 'KITAKO 4 HEAD' wc = 'WC093' section = 'Bed & Dining' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MK.0003' name = 'ARES 4818 PX5' wc = 'WC096' section = 'Bed & Dining' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0225' name = 'LOCATELLY' wc = 'WC101' section = 'Bed & Dining' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MK.0042' name = 'BACCI' wc = 'WC097' section = 'Bed & Dining' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0602' name = 'CNC HEIAN NC-431PF' wc = 'WC095' section = 'Bed & Dining' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0550' name = 'CNC 3 AXIS' wc = 'WC095' section = 'Bed & Dining' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0519' name = 'CNC 5 AXIS' wc = 'WC121' section = 'Chair' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0527' name = 'CNC 5 AXIS BALESTRINI POWER 300' wc = 'WC120' section = 'Chair' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0459' name = 'KITAKO CARVING 10HEAD' wc = 'WC125' section = 'Chair' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0507' name = 'KITAKO CARVING 10HEAD' wc = 'WC123' section = 'Chair' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0505' name = 'KITAKO TRASER CARVING' wc = 'WC125' section = 'Chair' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0530' name = 'CNC 5 AXIS BALESTRINI IDEA' wc = 'WC128' section = 'Chair' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0592' name = 'CNC 3 AXIS HEIAN NC 431P' wc = 'WC124' section = 'Chair' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0600' name = 'CNC 3 AXIS HEIAN NC431PF' wc = 'WC126' section = 'Chair' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MT.0030' name = 'CNC INTOREX' wc = 'WC119' section = 'Chair' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0656' name = 'CNC ROUTER ER-431P' wc = 'WC141' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0457' name = 'CNC HEIAN (CNC 18)' wc = 'WC157' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0549' name = 'CNC HEIAN' wc = 'WC149' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MK.0040' name = 'HYPSOS 4818' wc = 'WC165' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MK.0002' name = 'ARES' wc = 'WC159' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MK.0041' name = 'HYPSOS 4818' wc = 'WC166' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MK.0038' name = 'BACCI' wc = 'WC154' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0374' name = 'CNC SHODA (CNC 14)' wc = 'WC156' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0453' name = 'BALESTRINI' wc = 'WC146' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0278' name = 'IMA' wc = 'WC169' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MT.0044' name = 'IMA' wc = 'WC170' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0503' name = 'KITAKO' wc = 'WC147' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0504' name = 'KITAKO' wc = 'WC148' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0373' name = 'CNC 12' wc = 'WC160' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0601' name = 'CNC ROUTER NC 431PF' wc = 'WC151' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0583' name = 'CNC MACHINING CENTRE ARES 36/18 NEW.PX5' wc = 'WC161' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MT.0036' name = 'CNC MACHINING CENTRE ARES 36/18 NEW.PX5' wc = 'WC163' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MT.0033' name = 'CNC ARES 7820' wc = 'WC162' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0245' name = 'CNC HEIAN ER 331 (CNC 6)' wc = 'WC150' section = 'Machining Case Goods' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MT.0015' name = 'CNC BIESSE' wc = 'WC199' section = 'Sampel Maker Dan RND' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MT.0018' name = 'CNC BIESSE' wc = 'WC199' section = 'Sampel Maker Dan RND' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0185' name = 'MESIN CNC BOR SHODA NCB-615' wc = 'WC140' section = 'Carton Box' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MT.0051' name = 'BIESSE' wc = 'WC142' section = 'Carton Box' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MT.0049' name = 'MESIN CNC ROUTER HEIAN NC-442P' wc = 'WC139' section = 'Carton Box' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0438' name = 'PRESS BODY' wc = 'WC131' section = 'Chair' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0439' name = 'PRESS KUPU-KUPU' wc = 'WC130' section = 'Chair' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0443' name = 'COOL PRESS' wc = 'WC130' section = 'Chair' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0531' name = 'PRESS BODY' wc = 'WC131' section = 'Chair' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0594' name = 'PRESS KUPU-KUPU' wc = 'WC130' section = 'Chair' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0381' name = 'COOLPRESS' wc = 'WC117' section = 'Chair' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0253' name = 'PRESS' wc = 'WC130' section = 'Chair' ) TO lt_official_cnc.
      APPEND VALUE #( code = '.0479' name = 'PRESS BODY' wc = 'WC130' section = 'Chair' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0096' name = 'PRESS NEW HF' wc = 'WC404' section = 'Edge Banding' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0367' name = 'PRESS TAKAGI' wc = 'WC407' section = 'Edge Banding' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0070' name = 'COOL PRESS GM 22' wc = 'WC406' section = 'Edge Banding' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0349' name = 'LAMINATING (HIGH FREQUENCY)' wc = 'WC405' section = 'Edge Banding' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MT.0029' name = 'PRESS LANDCASTER' wc = 'WC409' section = 'Edge Banding' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0286' name = 'PRESS KOBAYASI' wc = 'WC410' section = 'Sample Maker RND' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0508' name = 'PRESS BODY' wc = 'WC412' section = 'Sample Maker RND' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0570' name = 'PRESS BODY' wc = 'WC411' section = 'Sample Maker RND' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0121' name = 'COOLPRESS' wc = 'WC200' section = 'Sample Maker RND' ) TO lt_official_cnc.
      APPEND VALUE #( code = 'MP.0174' name = 'PRESS BODY + TABLE LIFTER' wc = 'WC200' section = 'Sample Maker RND' ) TO lt_official_cnc.
    ENDIF.
  ENDIF.

  " Filter dan konstruksi master mesin CNC aktif
  TYPES: BEGIN OF ty_cnc_machine,
           id       TYPE i,
           equnr    TYPE viaufks-equnr,
           code     TYPE string,
           name     TYPE string,
           floc     TYPE string,
           section  TYPE string,
           status   TYPE string,
           cur_grp  TYPE string,
           cur_rsn  TYPE string,
           cur_op   TYPE string,
           cur_auf  TYPE string,
           cur_snc  TYPE string,
           cur_time TYPE string,
           cur_fmt  TYPE string,
           cur_state TYPE string,
           cur_auart TYPE string,
           cur_pr   TYPE string,
           cur_pr_d TYPE string,
         END OF ty_cnc_machine.
  DATA: lt_cnc_mach TYPE TABLE OF ty_cnc_machine,
        ls_cnc_mach TYPE ty_cnc_machine,
        lv_cnc_cnt  TYPE i VALUE 0.

  LOOP AT lt_official_cnc INTO ls_off_cnc.
    DATA: lv_m_equnr TYPE viaufks-equnr,
          lv_m_code  TYPE string,
          lv_m_name  TYPE string,
          lv_m_floc  TYPE string.
    CLEAR: lv_m_equnr, lv_m_code, lv_m_name, lv_m_floc.

    lv_m_code = ls_off_cnc-code.
    lv_m_name = ls_off_cnc-name.
    lv_m_floc = ls_off_cnc-wc.

    DATA: lv_off_clean TYPE string.
    lv_off_clean = ls_off_cnc-code.
    TRANSLATE lv_off_clean TO UPPER CASE.
    REPLACE ALL OCCURRENCES OF '.' IN lv_off_clean WITH ''.
    CONDENSE lv_off_clean NO-GAPS.

    " 1. Cari exact match di lt_cnc_eq_raw berdasarkan invnr
    LOOP AT lt_cnc_eq_raw INTO ls_cnc_eq_raw.
      DATA: lv_raw_inv TYPE string, lv_raw_inv_cl TYPE string.
      lv_raw_inv = ls_cnc_eq_raw-invnr.
      TRANSLATE lv_raw_inv TO UPPER CASE.
      CONDENSE lv_raw_inv NO-GAPS.
      lv_raw_inv_cl = lv_raw_inv.
      REPLACE ALL OCCURRENCES OF '.' IN lv_raw_inv_cl WITH ''.
      CONDENSE lv_raw_inv_cl NO-GAPS.

      IF lv_raw_inv = ls_off_cnc-code OR lv_raw_inv_cl = lv_off_clean.
        lv_m_equnr = ls_cnc_eq_raw-equnr.
        IF ls_cnc_eq_raw-eqktx IS NOT INITIAL.
          lv_m_name = ls_cnc_eq_raw-eqktx.
        ENDIF.
        IF ls_cnc_eq_raw-tplnr IS NOT INITIAL.
          lv_m_floc = ls_cnc_eq_raw-tplnr.
        ENDIF.
        EXIT.
      ENDIF.
    ENDLOOP.

    " 2. Fallback pencarian substring kode (misal 0478 atau .0479)
    IF lv_m_equnr IS INITIAL.
      LOOP AT lt_cnc_eq_raw INTO ls_cnc_eq_raw.
        DATA(lv_raw_inv_chk) = ls_cnc_eq_raw-invnr.
        TRANSLATE lv_raw_inv_chk TO UPPER CASE.
        IF ( lv_off_clean IS NOT INITIAL AND lv_raw_inv_chk CS lv_off_clean )
           OR ( ls_off_cnc-code IS NOT INITIAL AND ls_off_cnc-code <> '-' AND lv_raw_inv_chk CS ls_off_cnc-code ).
          lv_m_equnr = ls_cnc_eq_raw-equnr.
          IF ls_cnc_eq_raw-eqktx IS NOT INITIAL.
            lv_m_name = ls_cnc_eq_raw-eqktx.
          ENDIF.
          IF ls_cnc_eq_raw-tplnr IS NOT INITIAL.
            lv_m_floc = ls_cnc_eq_raw-tplnr.
          ENDIF.
          EXIT.
        ENDIF.
      ENDLOOP.
    ENDIF.

    IF ls_off_cnc-code = 'MT.0092' AND lv_m_equnr IS INITIAL.
      READ TABLE lt_cnc_eq_raw INTO ls_cnc_eq_raw WITH KEY equnr = '10074593'.
      IF sy-subrc = 0.
        lv_m_equnr = ls_cnc_eq_raw-equnr.
        IF ls_cnc_eq_raw-eqktx IS NOT INITIAL.
          lv_m_name = ls_cnc_eq_raw-eqktx.
        ENDIF.
        IF ls_cnc_eq_raw-tplnr IS NOT INITIAL.
          lv_m_floc = ls_cnc_eq_raw-tplnr.
        ENDIF.
      ELSE.
        lv_m_equnr = '10074593'.
      ENDIF.
    ENDIF.

    " Fallback equnr sintetis jika belum ada di master SAP agar tidak error
    IF lv_m_equnr IS INITIAL.
      lv_m_equnr = |999{ sy-tabix }|.
    ENDIF.

    lv_cnc_cnt = lv_cnc_cnt + 1.
    CLEAR ls_cnc_mach.
    ls_cnc_mach-id      = lv_cnc_cnt - 1.
    ls_cnc_mach-equnr   = lv_m_equnr.
    ls_cnc_mach-code    = lv_m_code.
    ls_cnc_mach-name    = lv_m_name.
    REPLACE ALL OCCURRENCES OF '"' IN ls_cnc_mach-name WITH ' '.
    REPLACE ALL OCCURRENCES OF `'` IN ls_cnc_mach-name WITH ' '.
    CONDENSE ls_cnc_mach-name.

    ls_cnc_mach-floc    = lv_m_floc.
    REPLACE ALL OCCURRENCES OF '"' IN ls_cnc_mach-floc WITH ' '.
    REPLACE ALL OCCURRENCES OF `'` IN ls_cnc_mach-floc WITH ' '.
    CONDENSE ls_cnc_mach-floc.

    ls_cnc_mach-section = ls_off_cnc-section.
    ls_cnc_mach-status  = 'run'.
    APPEND ls_cnc_mach TO lt_cnc_mach.
  ENDLOOP.

  " 2. Tarik Work Orders Terkait Mesin-Mesin Ini
  TYPES: BEGIN OF ty_cwo_rec,
           aufnr TYPE viaufks-aufnr,
           auart TYPE viaufks-auart,
           equnr TYPE viaufks-equnr,
           ktext TYPE viaufks-ktext,
           erdat TYPE viaufks-erdat,
           gstrs TYPE viaufks-gstrs,
           gstrp TYPE viaufks-gstrp,
           idat2 TYPE viaufks-idat2,
           objnr TYPE viaufks-objnr,
           qmnum TYPE viaufks-qmnum,
           pernr TYPE afvc-pernr,
           op_objnr TYPE afvc-objnr,
         END OF ty_cwo_rec.
  DATA: lt_cwo_rec TYPE TABLE OF ty_cwo_rec,
        ls_cwo_rec TYPE ty_cwo_rec.

  IF lt_cnc_mach IS NOT INITIAL.
    SELECT a~aufnr, a~auart, a~equnr, a~ktext, a~erdat, a~gstrs, a~gstrp,
           a~idat2, a~objnr, a~qmnum, b~pernr, b~objnr AS op_objnr
      FROM viaufks AS a
      LEFT OUTER JOIN afvc AS b ON a~aufpl = b~aufpl
      FOR ALL ENTRIES IN @lt_cnc_mach
      WHERE a~equnr = @lt_cnc_mach-equnr
        AND a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
      INTO TABLE @lt_cwo_rec.

    SORT lt_cwo_rec BY erdat DESCENDING aufnr DESCENDING.
  ENDIF.

  TYPES: BEGIN OF ty_c_aufk_t,
           aufnr   TYPE aufk-aufnr,
           erfzeit TYPE aufk-erfzeit,
         END OF ty_c_aufk_t.
  DATA: lt_c_aufk_raw TYPE TABLE OF ty_c_aufk_t,
        lt_c_aufk_t   TYPE HASHED TABLE OF ty_c_aufk_t WITH UNIQUE KEY aufnr,
        ls_c_aufk_t   TYPE ty_c_aufk_t.

  IF lt_cwo_rec IS NOT INITIAL.
    SELECT aufnr, erfzeit FROM aufk
      FOR ALL ENTRIES IN @lt_cwo_rec
      WHERE aufnr = @lt_cwo_rec-aufnr
      INTO TABLE @lt_c_aufk_raw.

    SORT lt_c_aufk_raw BY aufnr.
    DELETE ADJACENT DUPLICATES FROM lt_c_aufk_raw COMPARING aufnr.
    lt_c_aufk_t = lt_c_aufk_raw.
  ENDIF.

  TYPES: BEGIN OF ty_c_qmel_t,
           qmnum TYPE qmel-qmnum,
           qmdat TYPE qmel-qmdat,
           mzeit TYPE qmel-mzeit,
         END OF ty_c_qmel_t.
  DATA: lt_c_qmel_raw TYPE TABLE OF ty_c_qmel_t,
        lt_c_qmel_t   TYPE HASHED TABLE OF ty_c_qmel_t WITH UNIQUE KEY qmnum,
        ls_c_qmel_t   TYPE ty_c_qmel_t.

  IF lt_cwo_rec IS NOT INITIAL.
    SELECT qmnum, qmdat, mzeit FROM qmel
      FOR ALL ENTRIES IN @lt_cwo_rec
      WHERE qmnum = @lt_cwo_rec-qmnum AND qmnum <> @space
      INTO TABLE @lt_c_qmel_raw.

    SORT lt_c_qmel_raw BY qmnum.
    DELETE ADJACENT DUPLICATES FROM lt_c_qmel_raw COMPARING qmnum.
    lt_c_qmel_t = lt_c_qmel_raw.
  ENDIF.

  TYPES: BEGIN OF ty_c_ebkn_t,
           aufnr TYPE ebkn-aufnr,
           banfn TYPE ebkn-banfn,
           erdat TYPE ebkn-erdat,
         END OF ty_c_ebkn_t.
  DATA: lt_c_ebkn_raw TYPE TABLE OF ty_c_ebkn_t,
        lt_c_ebkn_t   TYPE HASHED TABLE OF ty_c_ebkn_t WITH UNIQUE KEY aufnr,
        ls_c_ebkn_t   TYPE ty_c_ebkn_t.

  IF lt_cwo_rec IS NOT INITIAL.
    SELECT aufnr, banfn, erdat FROM ebkn
      FOR ALL ENTRIES IN @lt_cwo_rec
      WHERE aufnr = @lt_cwo_rec-aufnr AND loekz = @space
      INTO TABLE @lt_c_ebkn_raw.

    SORT lt_c_ebkn_raw BY aufnr erdat DESCENDING.
    DELETE ADJACENT DUPLICATES FROM lt_c_ebkn_raw COMPARING aufnr.
    lt_c_ebkn_t = lt_c_ebkn_raw.
  ENDIF.

  TYPES: BEGIN OF ty_c_afru_t,
           aufnr TYPE afru-aufnr,
           rueck TYPE afru-rueck,
           rmzhl TYPE afru-rmzhl,
           aueru TYPE afru-aueru,
           ltxa1 TYPE afru-ltxa1,
         END OF ty_c_afru_t.
  DATA: lt_c_afru_raw TYPE TABLE OF ty_c_afru_t.

  TYPES: BEGIN OF ty_c_zbd,
           aufnr TYPE zmaint_wo_breakd-aufnr,
         END OF ty_c_zbd.
  DATA: lt_c_zbd TYPE HASHED TABLE OF ty_c_zbd WITH UNIQUE KEY aufnr.

  IF lt_cwo_rec IS NOT INITIAL.
    SELECT aufnr, rueck, rmzhl, aueru, ltxa1 FROM afru
      FOR ALL ENTRIES IN @lt_cwo_rec
      WHERE aufnr = @lt_cwo_rec-aufnr AND stokz = @space
      INTO TABLE @lt_c_afru_raw.

    SORT lt_c_afru_raw BY aufnr ASCENDING rueck DESCENDING rmzhl DESCENDING.

    LOOP AT lt_c_afru_raw INTO DATA(ls_c_afru).
      READ TABLE lt_afru_last TRANSPORTING NO FIELDS WITH TABLE KEY aufnr = ls_c_afru-aufnr.
      IF sy-subrc <> 0.
        ls_afru_last-aufnr = ls_c_afru-aufnr.
        ls_afru_last-aueru = ls_c_afru-aueru.
        ls_afru_last-ltxa1 = ls_c_afru-ltxa1.
        INSERT ls_afru_last INTO TABLE lt_afru_last.
      ENDIF.
    ENDLOOP.

    SELECT aufnr FROM zmaint_wo_breakd
      FOR ALL ENTRIES IN @lt_cwo_rec
      WHERE aufnr = @lt_cwo_rec-aufnr
      INTO TABLE @lt_c_zbd.
  ENDIF.

  " Tarik Master Teknisi dari ZUSER_MAINT
  TYPES: BEGIN OF ty_c_zu_item,
           nik        TYPE zuser_maint-nik,
           nama       TYPE zuser_maint-nama_karyawan,
           auth_plant TYPE zuser_maint-auth_plant,
         END OF ty_c_zu_item.
  DATA: lt_c_zu_item TYPE TABLE OF ty_c_zu_item,
        ls_c_zu_item TYPE ty_c_zu_item.

  SELECT nik, nama_karyawan, auth_plant FROM zuser_maint
    WHERE user_role = 'MEKANIK'
    INTO TABLE @lt_c_zu_item.

  " Status aktif / outstanding untuk setiap mesin
  TYPES: BEGIN OF ty_cnc_stop_rec,
           wc       TYPE i,
           equnr    TYPE viaufks-equnr,
           grp      TYPE string,
           reason   TYPE string,
           operator TYPE string,
           dur      TYPE i,
           start    TYPE string,
           aufnr    TYPE string,
         END OF ty_cnc_stop_rec.
  DATA: lt_cnc_stops_rec TYPE TABLE OF ty_cnc_stop_rec,
        ls_cnc_stop_rec  TYPE ty_cnc_stop_rec.

  " Pre-fetch status teks resmi persis seperti admin_wo_list (TJ02T & TJ30T)
  TYPES: BEGIN OF ty_c_stat_txt,
           objnr TYPE jest-objnr,
           txt04 TYPE tj02t-txt04,
         END OF ty_c_stat_txt.
  TYPES: BEGIN OF ty_c_status_map,
           objnr     TYPE jest-objnr,
           sys_text  TYPE string,
           user_text TYPE string,
         END OF ty_c_status_map.
  DATA: lt_c_sys_txt    TYPE TABLE OF ty_c_stat_txt,
        lt_c_usr_txt    TYPE TABLE OF ty_c_stat_txt,
        lt_c_status_map TYPE HASHED TABLE OF ty_c_status_map WITH UNIQUE KEY objnr,
        ls_c_map_row    TYPE ty_c_status_map.

  IF lt_cwo_rec IS NOT INITIAL.
    SELECT j~objnr, t~txt04
      FROM jest AS j
      INNER JOIN tj02t AS t ON t~istat = j~stat AND t~spras = @sy-langu
      INTO TABLE @lt_c_sys_txt
      FOR ALL ENTRIES IN @lt_cwo_rec
      WHERE j~objnr = @lt_cwo_rec-objnr
        AND j~inact = @space
        AND j~stat LIKE 'I%'.

    SELECT j~objnr, tt~txt04
      FROM jest AS j
      INNER JOIN jsto AS o ON o~objnr = j~objnr
      INNER JOIN tj30t AS tt ON tt~stsma = o~stsma AND tt~estat = j~stat AND tt~spras = @sy-langu
      INTO TABLE @lt_c_usr_txt
      FOR ALL ENTRIES IN @lt_cwo_rec
      WHERE j~objnr = @lt_cwo_rec-objnr
        AND j~inact = @space
        AND j~stat LIKE 'E%'.

    LOOP AT lt_c_sys_txt INTO DATA(ls_c_stx).
      READ TABLE lt_c_status_map INTO ls_c_map_row WITH TABLE KEY objnr = ls_c_stx-objnr.
      IF sy-subrc = 0.
        ls_c_map_row-sys_text = ls_c_map_row-sys_text && ' ' && ls_c_stx-txt04.
        MODIFY TABLE lt_c_status_map FROM ls_c_map_row.
      ELSE.
        CLEAR ls_c_map_row.
        ls_c_map_row-objnr    = ls_c_stx-objnr.
        ls_c_map_row-sys_text = ls_c_stx-txt04.
        INSERT ls_c_map_row INTO TABLE lt_c_status_map.
      ENDIF.
    ENDLOOP.

    LOOP AT lt_c_usr_txt INTO DATA(ls_c_utx).
      READ TABLE lt_c_status_map INTO ls_c_map_row WITH TABLE KEY objnr = ls_c_utx-objnr.
      IF sy-subrc = 0.
        ls_c_map_row-user_text = ls_c_map_row-user_text && ' ' && ls_c_utx-txt04.
        MODIFY TABLE lt_c_status_map FROM ls_c_map_row.
      ELSE.
        CLEAR ls_c_map_row.
        ls_c_map_row-objnr     = ls_c_utx-objnr.
        ls_c_map_row-user_text = ls_c_utx-txt04.
        INSERT ls_c_map_row INTO TABLE lt_c_status_map.
      ENDIF.
    ENDLOOP.
  ENDIF.

  LOOP AT lt_cwo_rec INTO ls_cwo_rec.
    DATA: lv_cwo_tek_name TYPE string.
    READ TABLE lt_c_zu_item INTO ls_c_zu_item WITH KEY nik = ls_cwo_rec-pernr.
    IF sy-subrc = 0.
      lv_cwo_tek_name = ls_c_zu_item-nama.
    ELSEIF ls_cwo_rec-pernr IS NOT INITIAL.
      lv_cwo_tek_name = ls_cwo_rec-pernr.
    ELSE.
      lv_cwo_tek_name = 'Teknisi Regu'.
    ENDIF.
    REPLACE ALL OCCURRENCES OF '"' IN lv_cwo_tek_name WITH ' '.
    REPLACE ALL OCCURRENCES OF `'` IN lv_cwo_tek_name WITH ' '.
    CONDENSE lv_cwo_tek_name.

    DATA: lv_cwo_ktext_c TYPE string.
    lv_cwo_ktext_c = ls_cwo_rec-ktext.
    REPLACE ALL OCCURRENCES OF '"' IN lv_cwo_ktext_c WITH ' '.
    REPLACE ALL OCCURRENCES OF `'` IN lv_cwo_ktext_c WITH ' '.
    CONDENSE lv_cwo_ktext_c.

    DATA: lv_snc_d TYPE d,
          lv_snc_t TYPE t,
          lv_snc_fmt TYPE string.
    CLEAR: lv_snc_d, lv_snc_t, lv_snc_fmt.

    IF ls_cwo_rec-qmnum IS NOT INITIAL.
      READ TABLE lt_c_qmel_t INTO ls_c_qmel_t WITH TABLE KEY qmnum = ls_cwo_rec-qmnum.
      IF sy-subrc = 0 AND ls_c_qmel_t-qmdat IS NOT INITIAL.
        lv_snc_d = ls_c_qmel_t-qmdat.
        lv_snc_t = ls_c_qmel_t-mzeit.
      ENDIF.
    ENDIF.

    IF lv_snc_d IS INITIAL.
      lv_snc_d = ls_cwo_rec-erdat.
      READ TABLE lt_c_aufk_t INTO ls_c_aufk_t WITH TABLE KEY aufnr = ls_cwo_rec-aufnr.
      IF sy-subrc = 0 AND ls_c_aufk_t-erfzeit IS NOT INITIAL.
        lv_snc_t = ls_c_aufk_t-erfzeit.
      ELSE.
        lv_snc_t = '080000'.
      ENDIF.
    ENDIF.

    IF lv_snc_d IS NOT INITIAL.
      lv_snc_fmt = |{ lv_snc_d+6(2) }.{ lv_snc_d+4(2) }.{ lv_snc_d(4) } { lv_snc_t(2) }:{ lv_snc_t+2(2) }|.
    ELSE.
      lv_snc_fmt = '-'.
    ENDIF.

    DATA: lv_cwo_state      TYPE string,
          lv_cwo_pr         TYPE string,
          lv_cwo_pr_date    TYPE string,
          lv_st_chk         TYPE jest-stat,
          lv_j_cnf_chk      TYPE abap_bool,
          lv_j_pcnf_chk     TYPE abap_bool,
          lv_temp_op_objnr  TYPE j_objnr.
    CLEAR: lv_cwo_state, lv_cwo_pr, lv_cwo_pr_date, lv_st_chk, lv_j_cnf_chk, lv_j_pcnf_chk, lv_temp_op_objnr.

    " Ambil informasi Purchase Requisition (PR) bila ada di EBKN
    READ TABLE lt_c_ebkn_t INTO ls_c_ebkn_t WITH TABLE KEY aufnr = ls_cwo_rec-aufnr.
    IF sy-subrc = 0 AND ls_c_ebkn_t-banfn IS NOT INITIAL.
      lv_cwo_pr = ls_c_ebkn_t-banfn.
      SHIFT lv_cwo_pr LEFT DELETING LEADING '0'.
      CONDENSE lv_cwo_pr NO-GAPS.
      IF ls_c_ebkn_t-erdat IS NOT INITIAL.
        lv_cwo_pr_date = |{ ls_c_ebkn_t-erdat+6(2) }.{ ls_c_ebkn_t-erdat+4(2) }.{ ls_c_ebkn_t-erdat(4) }|.
      ENDIF.
    ENDIF.

    " 1. Evaluasi status resmi WO via TJ02T & TJ30T status map (persis 100% seperti admin_wo_list)
    READ TABLE lt_c_status_map INTO ls_c_map_row WITH TABLE KEY objnr = ls_cwo_rec-objnr.
    IF sy-subrc = 0.
      IF ls_cwo_rec-idat2 IS NOT INITIAL AND ls_cwo_rec-idat2 <> '00000000'.
        lv_cwo_state = 'COMPLETED'.
      ELSEIF ls_c_map_row-sys_text CS 'TECO'.
        lv_cwo_state = 'COMPLETED'.
      ENDIF.
    ENDIF.

    " Fallback status TECO di JEST (I0045)
    IF lv_cwo_state IS INITIAL.
      SELECT SINGLE stat FROM jest INTO lv_st_chk
        WHERE objnr = ls_cwo_rec-objnr AND stat = 'I0045' AND inact = space.
      IF sy-subrc = 0.
        lv_cwo_state = 'COMPLETED'.
      ENDIF.
    ENDIF.

    DATA: lv_cwo_is_sub TYPE abap_bool VALUE abap_false.
    DATA: lv_cwo_cl     TYPE string.
    lv_cwo_cl = ls_cwo_rec-aufnr.
    SHIFT lv_cwo_cl LEFT DELETING LEADING '0'.

    READ TABLE lt_c_zbd TRANSPORTING NO FIELDS WITH TABLE KEY aufnr = ls_cwo_rec-aufnr.
    IF sy-subrc = 0.
      lv_cwo_is_sub = abap_true.
    ELSE.
      READ TABLE lt_c_zbd TRANSPORTING NO FIELDS WITH TABLE KEY aufnr = lv_cwo_cl.
      IF sy-subrc = 0.
        lv_cwo_is_sub = abap_true.
      ENDIF.
    ENDIF.

    READ TABLE lt_afru_last INTO ls_afru_last WITH TABLE KEY aufnr = ls_cwo_rec-aufnr.
    IF sy-subrc <> 0.
      READ TABLE lt_afru_last INTO ls_afru_last WITH TABLE KEY aufnr = lv_cwo_cl.
    ENDIF.

    IF lv_cwo_is_sub = abap_false AND sy-subrc = 0.
      DATA: lv_c_afru_u TYPE string.
      lv_c_afru_u = ls_afru_last-ltxa1.
      TRANSLATE lv_c_afru_u TO UPPER CASE.
      IF ls_afru_last-aueru = 'X' OR lv_c_afru_u CS 'SELESAI' OR lv_c_afru_u CS 'COMPLETED'.
        lv_cwo_is_sub = abap_true.
      ENDIF.
    ENDIF.

    " 2. Jika belum COMPLETED (belum TECO), klasifikasikan: MENUNGGU TECO vs ON HOLD vs PROGRESS
    IF lv_cwo_state <> 'COMPLETED'.
      " A. MENUNGGU TECO: Pekerjaan fisik selesai (CNF penuh atau sudah disubmit teknisi)
      IF ( ls_c_map_row-sys_text CS 'CNF' AND NOT ls_c_map_row-sys_text CS 'PCNF' )
         OR lv_cwo_is_sub = abap_true.
        lv_cwo_state = 'WAIT_TECO'.

      " B. ON HOLD: Pekerjaan belum selesai (bukan CNF), dan ada PR aktif atau status User/Sistem HOLD/MSPT
      ELSEIF lv_cwo_pr IS NOT INITIAL
         OR ls_c_map_row-user_text CS 'HOLD'
         OR ls_c_map_row-sys_text CS 'MSPT'.
        IF ls_afru_last-aufnr IS NOT INITIAL
           AND ( ls_afru_last-ltxa1 CS 'HOLD-RUN' OR ls_afru_last-ltxa1 CS 'MESIN JALAN' ).
          lv_cwo_state = 'HOLD_RUN'.
        ELSE.
          lv_cwo_state = 'HOLD_STOP'.
        ENDIF.
        IF lv_cwo_pr_date IS INITIAL AND ls_cwo_rec-erdat IS NOT INITIAL.
          lv_cwo_pr_date = |{ ls_cwo_rec-erdat+6(2) }.{ ls_cwo_rec-erdat+4(2) }.{ ls_cwo_rec-erdat(4) }|.
        ENDIF.

      " C. IN PROGRESS: Pekerjaan sedang berjalan (PCNF atau user status PROG)
      ELSEIF ls_c_map_row-sys_text CS 'PCNF' OR ls_c_map_row-user_text CS 'PROG'.
        lv_cwo_state = 'PROGRESS'.

      ELSE.
        " Cek JEST langsung untuk I0010 (CNF) vs I0009 (PCNF)
        CLEAR: lv_j_cnf_chk, lv_j_pcnf_chk.
        SELECT SINGLE stat FROM jest INTO lv_st_chk
          WHERE objnr = ls_cwo_rec-objnr AND stat = 'I0010' AND inact = space.
        IF sy-subrc = 0. lv_j_cnf_chk = abap_true. ENDIF.

        SELECT SINGLE stat FROM jest INTO lv_st_chk
          WHERE objnr = ls_cwo_rec-objnr AND stat = 'I0009' AND inact = space.
        IF sy-subrc = 0. lv_j_pcnf_chk = abap_true. ENDIF.

        IF ( lv_j_cnf_chk = abap_true AND lv_j_pcnf_chk = abap_false ) OR lv_cwo_is_sub = abap_true.
          lv_cwo_state = 'WAIT_TECO'.
        ELSEIF lv_cwo_pr IS NOT INITIAL OR ls_c_map_row-user_text CS 'HOLD' OR ls_c_map_row-sys_text CS 'MSPT'.
          IF ls_afru_last-aufnr IS NOT INITIAL
           AND ( ls_afru_last-ltxa1 CS 'HOLD-RUN' OR ls_afru_last-ltxa1 CS 'MESIN JALAN' ).
            lv_cwo_state = 'HOLD_RUN'.
          ELSE.
            lv_cwo_state = 'HOLD_STOP'.
          ENDIF.
        ELSEIF lv_j_pcnf_chk = abap_true.
          lv_cwo_state = 'PROGRESS'.
        ELSE.
          lv_cwo_state = 'RELEASED'.
        ENDIF.
      ENDIF.
    ENDIF.

    IF lv_cwo_state = 'HOLD' AND lv_cwo_pr_date IS INITIAL.
      IF ls_cwo_rec-erdat IS NOT INITIAL.
        lv_cwo_pr_date = |{ ls_cwo_rec-erdat+6(2) }.{ ls_cwo_rec-erdat+4(2) }.{ ls_cwo_rec-erdat(4) }|.
      ENDIF.
    ENDIF.

    DATA(lv_cwo_is_open_c) = xsdbool( ls_cwo_rec-idat2 IS INITIAL OR ls_cwo_rec-idat2 = '00000000' ).
    IF lv_cwo_state = 'COMPLETED'.
      lv_cwo_is_open_c = abap_false.
    ENDIF.

    DATA: lv_eff_plan_date TYPE d.
    lv_eff_plan_date = ls_cwo_rec-gstrs.
    IF lv_eff_plan_date IS INITIAL OR lv_eff_plan_date = '00000000'.
      lv_eff_plan_date = ls_cwo_rec-gstrp.
    ENDIF.

    " Abaikan WO Preventive (Z002) hanya jika tanggal rencana mulai masih di masa depan (belum waktunya mulai).
    " Jika sudah masuk jadwalnya (<= sy-datum), JANGAN di-hide meskipun statusnya masih RELEASED!
    IF ls_cwo_rec-auart = 'Z002'.
      IF lv_eff_plan_date IS NOT INITIAL AND lv_eff_plan_date > sy-datum.
        lv_cwo_is_open_c = abap_false.
      ENDIF.
    ENDIF.

    READ TABLE lt_cnc_mach ASSIGNING FIELD-SYMBOL(<fs_cm>) WITH KEY equnr = ls_cwo_rec-equnr.
    IF sy-subrc = 0.
      IF lv_cwo_is_open_c = abap_true.
        DATA(lv_should_update) = abap_false.
        DATA: lv_cwo_auf_unpadded TYPE string.
        lv_cwo_auf_unpadded = ls_cwo_rec-aufnr.
        SHIFT lv_cwo_auf_unpadded LEFT DELETING LEADING '0'.

        IF <fs_cm>-status = 'run'.
          lv_should_update = abap_true.
        ELSEIF <fs_cm>-cur_auf = ls_cwo_rec-aufnr OR <fs_cm>-cur_auf = lv_cwo_auf_unpadded.
          " Update jika WO yang sama dan status lebih spesifik (WAIT_TECO / HOLD / PROGRESS)
          IF lv_cwo_state = 'WAIT_TECO' OR lv_cwo_state CS 'HOLD' OR lv_cwo_state = 'PROGRESS' OR <fs_cm>-cur_state IS INITIAL.
            lv_should_update = abap_true.
          ENDIF.
        ELSEIF ls_cwo_rec-auart = 'Z001' AND <fs_cm>-cur_grp <> 'breakdown'.
          " Prioritaskan breakdown (Z001) dibanding PM terjadwal (Z002)
          lv_should_update = abap_true.
        ELSEIF <fs_cm>-cur_state = 'RELEASED' AND ( lv_cwo_state = 'PROGRESS' OR lv_cwo_state CS 'HOLD' OR lv_cwo_state = 'WAIT_TECO' ).
          " Prioritaskan WO yang sudah mulai dikerjakan fisik dibanding yang masih RELEASED
          lv_should_update = abap_true.
        ELSEIF lv_cwo_state = 'WAIT_TECO' AND <fs_cm>-cur_state <> 'WAIT_TECO'.
          " Prioritaskan status WAIT_TECO agar terdeteksi di kartu Menunggu TECO
          lv_should_update = abap_true.

        ELSEIF <fs_cm>-cur_state = 'WAIT_TECO' AND lv_cwo_state CS 'HOLD'.
          " Jika ada WO lain yang berstatus ON HOLD, prioritaskan tampilkan ON HOLD
          lv_should_update = abap_true.
        ENDIF.

        IF lv_should_update = abap_true.
          <fs_cm>-status = 'stop'.
          <fs_cm>-cur_auart = ls_cwo_rec-auart.
          IF ls_cwo_rec-auart = 'Z001'.
            <fs_cm>-cur_grp = 'breakdown'.
          ELSEIF ls_cwo_rec-auart = 'Z002'.
            <fs_cm>-cur_grp = 'planned'.
          ELSE.
            <fs_cm>-cur_grp = 'other'.
          ENDIF.
          <fs_cm>-cur_rsn   = lv_cwo_ktext_c.
          <fs_cm>-cur_op    = lv_cwo_tek_name.
          <fs_cm>-cur_auf   = ls_cwo_rec-aufnr.
          SHIFT <fs_cm>-cur_auf LEFT DELETING LEADING '0'.
          <fs_cm>-cur_snc   = lv_snc_d.
          <fs_cm>-cur_time  = lv_snc_t.
          <fs_cm>-cur_fmt   = lv_snc_fmt.
          <fs_cm>-cur_state = lv_cwo_state.
          <fs_cm>-cur_pr    = lv_cwo_pr.
          <fs_cm>-cur_pr_d  = lv_cwo_pr_date.
        ENDIF.

        CLEAR ls_cnc_stop_rec.
        ls_cnc_stop_rec-wc = <fs_cm>-id.
        ls_cnc_stop_rec-equnr = ls_cwo_rec-equnr.
        IF ls_cwo_rec-auart = 'Z001'.
          ls_cnc_stop_rec-grp = 'breakdown'.
        ELSEIF ls_cwo_rec-auart = 'Z002'.
          ls_cnc_stop_rec-grp = 'planned'.
        ELSE.
          ls_cnc_stop_rec-grp = 'other'.
        ENDIF.
        ls_cnc_stop_rec-reason = lv_cwo_ktext_c.
        ls_cnc_stop_rec-operator = lv_cwo_tek_name.
        ls_cnc_stop_rec-dur = 2700000.
        ls_cnc_stop_rec-start = ls_cwo_rec-erdat.
        ls_cnc_stop_rec-aufnr = ls_cwo_rec-aufnr.
        SHIFT ls_cnc_stop_rec-aufnr LEFT DELETING LEADING '0'.
        APPEND ls_cnc_stop_rec TO lt_cnc_stops_rec.
      ENDIF.
    ENDIF.
  ENDLOOP.

  " 3. Susun Master Teknisi Aktif & Metrik Nyata dari SAP
  TYPES: BEGIN OF ty_cnc_tek_stat,
           nik    TYPE zuser_maint-nik,
           name   TYPE zuser_maint-nama_karyawan,
           cwo    TYPE i,
           mnt    TYPE i,
           mttr   TYPE i,
           resp   TYPE i,
           pm     TYPE i,
           repeat TYPE p LENGTH 8 DECIMALS 1,
           data_d TYPE i,
           safety TYPE i,
           av       TYPE p LENGTH 8 DECIMALS 1,
           mtbf     TYPE i,
           res_rate TYPE i,
           wo_tot   TYPE i,
         END OF ty_cnc_tek_stat.
  DATA: lt_cnc_tek_stat TYPE TABLE OF ty_cnc_tek_stat,
        ls_cnc_tek_stat TYPE ty_cnc_tek_stat.

  " Range NIK khusus KMI 1 (Anas & Irfan)
  DATA: lr_c_k1_spec TYPE RANGE OF zuser_maint-nik,
        ls_c_k1_spec LIKE LINE OF lr_c_k1_spec.
  LOOP AT lt_c_zu_item INTO ls_c_zu_item.
    DATA(lv_k1_spec_nm) = ls_c_zu_item-nama.
    TRANSLATE lv_k1_spec_nm TO UPPER CASE.
    IF lv_k1_spec_nm CS 'ANNAS ARDIANSYAH'
       OR lv_k1_spec_nm CS 'IRFAN FIRDAUS'.
      ls_c_k1_spec-sign   = 'I'.
      ls_c_k1_spec-option = 'EQ'.
      ls_c_k1_spec-low    = ls_c_zu_item-nik.
      APPEND ls_c_k1_spec TO lr_c_k1_spec.
    ENDIF.
  ENDLOOP.

  " Ambil Work Orders per Plant beserta auart, equnr, erdat, idat2
  TYPES: BEGIN OF ty_c_perf_raw,
           aufnr TYPE viaufks-aufnr,
           pernr TYPE afvc-pernr,
           auart TYPE viaufks-auart,
           equnr TYPE viaufks-equnr,
           erdat TYPE viaufks-erdat,
           idat2 TYPE viaufks-idat2,
           objnr TYPE viaufks-objnr,
         END OF ty_c_perf_raw.
  DATA: lt_c_perf_raw TYPE TABLE OF ty_c_perf_raw.

  IF lv_active_plant = '1000' AND lr_c_k1_spec IS NOT INITIAL.
    SELECT a~aufnr, b~pernr, a~auart, a~equnr, a~erdat, a~idat2, a~objnr
      FROM viaufks AS a
      INNER JOIN afvc AS b ON a~aufpl = b~aufpl
      WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
        AND ( a~auart = 'Z001' OR a~auart = 'Z002' OR a~auart = 'Z004' )
        AND a~equnr <> @space
        AND ( a~werks = '1000' OR
            ( a~werks = '2000' AND b~pernr IN @lr_c_k1_spec ) )
        AND b~pernr <> @space AND b~pernr <> '00000000'
      INTO TABLE @lt_c_perf_raw.
  ELSEIF lv_active_plant <> '1000' AND lr_c_k1_spec IS NOT INITIAL.
    SELECT a~aufnr, b~pernr, a~auart, a~equnr, a~erdat, a~idat2, a~objnr
      FROM viaufks AS a
      INNER JOIN afvc AS b ON a~aufpl = b~aufpl
      WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
        AND ( a~auart = 'Z001' OR a~auart = 'Z002' OR a~auart = 'Z004' )
        AND a~equnr <> @space
        AND a~werks = @lv_active_plant
        AND b~pernr NOT IN @lr_c_k1_spec
        AND b~pernr <> @space AND b~pernr <> '00000000'
      INTO TABLE @lt_c_perf_raw.
  ELSE.
    SELECT a~aufnr, b~pernr, a~auart, a~equnr, a~erdat, a~idat2, a~objnr
      FROM viaufks AS a
      INNER JOIN afvc AS b ON a~aufpl = b~aufpl
      WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
        AND ( a~auart = 'Z001' OR a~auart = 'Z002' OR a~auart = 'Z004' )
        AND a~equnr <> @space
        AND a~werks = @lv_active_plant
        AND b~pernr <> @space AND b~pernr <> '00000000'
      INTO TABLE @lt_c_perf_raw.
  ENDIF.

  " Tarik juga WO yang teknisinya tercatat dari konfirmasi pengerjaan AFRU (misal Preventive Z002 yang pernr di AFVC kosong)
  IF lv_active_plant = '1000' AND lr_c_k1_spec IS NOT INITIAL.
    SELECT a~aufnr, b~pernr, a~auart, a~equnr, a~erdat, a~idat2, a~objnr
      FROM viaufks AS a
      INNER JOIN afru AS b ON a~aufnr = b~aufnr
      WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
        AND ( a~auart = 'Z001' OR a~auart = 'Z002' OR a~auart = 'Z004' )
        AND a~equnr <> @space
        AND b~stokz = @space
        AND ( a~werks = '1000' OR
            ( a~werks = '2000' AND b~pernr IN @lr_c_k1_spec ) )
        AND b~pernr <> @space AND b~pernr <> '00000000'
      APPENDING TABLE @lt_c_perf_raw.
  ELSEIF lv_active_plant <> '1000' AND lr_c_k1_spec IS NOT INITIAL.
    SELECT a~aufnr, b~pernr, a~auart, a~equnr, a~erdat, a~idat2, a~objnr
      FROM viaufks AS a
      INNER JOIN afru AS b ON a~aufnr = b~aufnr
      WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
        AND ( a~auart = 'Z001' OR a~auart = 'Z002' OR a~auart = 'Z004' )
        AND a~equnr <> @space
        AND b~stokz = @space
        AND a~werks = @lv_active_plant
        AND b~pernr NOT IN @lr_c_k1_spec
        AND b~pernr <> @space AND b~pernr <> '00000000'
      APPENDING TABLE @lt_c_perf_raw.
  ELSE.
    SELECT a~aufnr, b~pernr, a~auart, a~equnr, a~erdat, a~idat2, a~objnr
      FROM viaufks AS a
      INNER JOIN afru AS b ON a~aufnr = b~aufnr
      WHERE a~erdat BETWEEN @lv_sap_start AND @lv_sap_end
        AND ( a~auart = 'Z001' OR a~auart = 'Z002' OR a~auart = 'Z004' )
        AND a~equnr <> @space
        AND b~stokz = @space
        AND a~werks = @lv_active_plant
        AND b~pernr <> @space AND b~pernr <> '00000000'
      APPENDING TABLE @lt_c_perf_raw.
  ENDIF.

  SORT lt_c_perf_raw BY aufnr pernr.
  DELETE ADJACENT DUPLICATES FROM lt_c_perf_raw COMPARING aufnr pernr.

  " Tarik status TECO (I0045) dari JEST jika IDAT2 kosong di VIAUFKS
  TYPES: BEGIN OF ty_c_teco,
           objnr TYPE jest-objnr,
           stat  TYPE jest-stat,
         END OF ty_c_teco.
  DATA: lt_c_teco TYPE HASHED TABLE OF ty_c_teco WITH UNIQUE KEY objnr.

  IF lt_c_perf_raw IS NOT INITIAL.
    SELECT objnr, stat
      FROM jest
      FOR ALL ENTRIES IN @lt_c_perf_raw
      WHERE objnr = @lt_c_perf_raw-objnr
        AND stat = 'I0045'
        AND inact = @space
      INTO TABLE @DATA(lt_c_jest_raw).

    LOOP AT lt_c_jest_raw INTO DATA(ls_c_jr).
      INSERT VALUE #( objnr = ls_c_jr-objnr stat = ls_c_jr-stat ) INTO TABLE lt_c_teco.
    ENDLOOP.
  ENDIF.

  " Tarik jam pembuatan WO (AUFK-ERFZEIT) untuk Response Time nyata
  TYPES: BEGIN OF ty_c_aufk_time,
           aufnr   TYPE aufk-aufnr,
           erdat   TYPE aufk-erdat,
           erfzeit TYPE aufk-erfzeit,
         END OF ty_c_aufk_time.
  DATA: lt_c_aufk_time TYPE HASHED TABLE OF ty_c_aufk_time WITH UNIQUE KEY aufnr,
        ls_c_aufk_time TYPE ty_c_aufk_time.

  IF lt_c_perf_raw IS NOT INITIAL.
    SELECT aufnr, erdat, erfzeit
      FROM aufk
      FOR ALL ENTRIES IN @lt_c_perf_raw
      WHERE aufnr = @lt_c_perf_raw-aufnr
      INTO TABLE @DATA(lt_c_aufk_raw2).

    SORT lt_c_aufk_raw2 BY aufnr.
    DELETE ADJACENT DUPLICATES FROM lt_c_aufk_raw2 COMPARING aufnr.
    lt_c_aufk_time = lt_c_aufk_raw2.
  ENDIF.

  " Tarik jam mulai pengerjaan & durasi nyata teknisi (AFRU)
  TYPES: BEGIN OF ty_c_afru_time,
           aufnr TYPE afru-aufnr,
           pernr TYPE afru-pernr,
           isdd  TYPE afru-isdd,
           isdz  TYPE afru-isdz,
           ismnw TYPE afru-ismnw,
           ismnu TYPE afru-ismnu,
         END OF ty_c_afru_time.
  DATA: lt_c_afru_time TYPE TABLE OF ty_c_afru_time.

  IF lt_c_perf_raw IS NOT INITIAL.
    SELECT aufnr, pernr, isdd, isdz, ismnw, ismnu
      FROM afru
      FOR ALL ENTRIES IN @lt_c_perf_raw
      WHERE aufnr = @lt_c_perf_raw-aufnr AND stokz = @space
      INTO TABLE @lt_c_afru_time.
  ENDIF.

  " Rangkum metrik AFRU per WO
  TYPES: BEGIN OF ty_c_wo_met,
           aufnr       TYPE aufnr,
           start_date  TYPE datum,
           start_time  TYPE uzeit,
           actual_mins TYPE f,
           has_afru    TYPE abap_bool,
         END OF ty_c_wo_met.
  DATA: lt_c_wo_met TYPE HASHED TABLE OF ty_c_wo_met WITH UNIQUE KEY aufnr,
        ls_c_wo_met TYPE ty_c_wo_met.

  SORT lt_c_afru_time BY aufnr isdd ASCENDING isdz ASCENDING.
  LOOP AT lt_c_afru_time INTO DATA(ls_c_af).
    DATA: lv_c_af_m TYPE f.
    IF ls_c_af-ismnu = 'MIN'.
      lv_c_af_m = ls_c_af-ismnw.
    ELSEIF ls_c_af-ismnu = 'HR' OR ls_c_af-ismnu = 'H'.
      lv_c_af_m = ls_c_af-ismnw * 60.
    ELSE.
      lv_c_af_m = ls_c_af-ismnw.
    ENDIF.

    READ TABLE lt_c_wo_met ASSIGNING FIELD-SYMBOL(<fs_wm>)
      WITH TABLE KEY aufnr = ls_c_af-aufnr.
    IF sy-subrc <> 0.
      CLEAR ls_c_wo_met.
      ls_c_wo_met-aufnr       = ls_c_af-aufnr.
      ls_c_wo_met-start_date  = ls_c_af-isdd.
      ls_c_wo_met-start_time  = ls_c_af-isdz.
      ls_c_wo_met-actual_mins = lv_c_af_m.
      ls_c_wo_met-has_afru    = abap_true.
      INSERT ls_c_wo_met INTO TABLE lt_c_wo_met.
    ELSE.
      <fs_wm>-actual_mins = <fs_wm>-actual_mins + lv_c_af_m.
      <fs_wm>-has_afru    = abap_true.
      IF <fs_wm>-start_date IS INITIAL OR
         ( ls_c_af-isdd IS NOT INITIAL AND ls_c_af-isdd < <fs_wm>-start_date ) OR
         ( ls_c_af-isdd = <fs_wm>-start_date AND ls_c_af-isdz < <fs_wm>-start_time ).
        <fs_wm>-start_date = ls_c_af-isdd.
        <fs_wm>-start_time = ls_c_af-isdz.
      ENDIF.
    ENDIF.
  ENDLOOP.

  " Ekstrak teknisi nyata dari WO plant tersebut beserta akumulasi metrik
  TYPES: BEGIN OF ty_tek_accum,
           nik          TYPE zuser_maint-nik,
           name         TYPE zuser_maint-nama_karyawan,
           cwo          TYPE i,
           mnt          TYPE i,
           resp_sum     TYPE i,
           resp_cnt     TYPE i,
           pm_total     TYPE i,
           pm_done      TYPE i,
           bd_total     TYPE i,
           bd_repeat    TYPE i,
           wo_total     TYPE i,
           wo_with_afru TYPE i,
         END OF ty_tek_accum.
  DATA: lt_tek_accum TYPE TABLE OF ty_tek_accum,
        ls_tek_accum TYPE ty_tek_accum.

  " Sort WO raw by pernr equnr erdat untuk repeat failure detection
  SORT lt_c_perf_raw BY pernr equnr erdat ASCENDING.

  DATA: lv_rep_prev_eq  TYPE viaufks-equnr,
        lv_rep_prev_dat TYPE viaufks-erdat,
        lv_rep_prev_pnr TYPE afvc-pernr.
  CLEAR: lv_rep_prev_eq, lv_rep_prev_dat, lv_rep_prev_pnr.

  LOOP AT lt_c_perf_raw INTO DATA(ls_cpr).
    " Abaikan user testing dummy
    DATA(lv_tek_name_c) = VALUE string( ).
    READ TABLE lt_c_zu_item INTO ls_c_zu_item WITH KEY nik = ls_cpr-pernr.
    IF sy-subrc = 0.
      DATA(lv_chk_dmy) = ls_c_zu_item-nama.
      TRANSLATE lv_chk_dmy TO UPPER CASE.
      IF lv_chk_dmy CS 'KELVIN ERLANGGA'
         OR lv_chk_dmy CS 'MOHAMMAD SHOLEH'
         OR lv_chk_dmy CS 'AHMAD RIDHO'
         OR lv_chk_dmy CS 'DANIEL KURNIA'
         OR lv_chk_dmy CS 'DAVID RIZALDY'.
        CONTINUE.
      ENDIF.
      lv_tek_name_c = ls_c_zu_item-nama.
    ELSE.
      lv_tek_name_c = ls_cpr-pernr.
    ENDIF.

    READ TABLE lt_tek_accum ASSIGNING FIELD-SYMBOL(<fs_ta>) WITH KEY nik = ls_cpr-pernr.
    IF sy-subrc <> 0.
      CLEAR ls_tek_accum.
      ls_tek_accum-nik  = ls_cpr-pernr.
      ls_tek_accum-name = lv_tek_name_c.
      REPLACE ALL OCCURRENCES OF '"' IN ls_tek_accum-name WITH ' '.
      REPLACE ALL OCCURRENCES OF `'` IN ls_tek_accum-name WITH ' '.
      CONDENSE ls_tek_accum-name.
      APPEND ls_tek_accum TO lt_tek_accum.
      READ TABLE lt_tek_accum ASSIGNING <fs_ta> INDEX lines( lt_tek_accum ).
    ENDIF.

    <fs_ta>-wo_total = <fs_ta>-wo_total + 1.

    " Completed WO check (Cek IDAT2 atau status TECO I0045 di JEST)
    DATA(lv_is_cwo_done) = abap_false.
    IF ls_cpr-idat2 IS NOT INITIAL AND ls_cpr-idat2 <> '00000000'.
      lv_is_cwo_done = abap_true.
    ELSE.
      READ TABLE lt_c_teco WITH KEY objnr = ls_cpr-objnr TRANSPORTING NO FIELDS.
      IF sy-subrc = 0.
        lv_is_cwo_done = abap_true.
      ENDIF.
    ENDIF.

    IF lv_is_cwo_done = abap_true.
      <fs_ta>-cwo = <fs_ta>-cwo + 1.
    ENDIF.

    " AFRU metrics & Response Time (AUFK WO Created s/d AFRU Work Start)
    READ TABLE lt_c_wo_met INTO ls_c_wo_met WITH TABLE KEY aufnr = ls_cpr-aufnr.
    IF sy-subrc = 0.
      " Batasi outlier pengerjaan berat/overhaul max 360 menit (6 jam) agar 1 tiket berat tidak merusak ratusan tiket cepat
      DATA: lv_c_mnt_eff TYPE f.
      lv_c_mnt_eff = ls_c_wo_met-actual_mins.
      IF lv_c_mnt_eff > 360. lv_c_mnt_eff = 360. ENDIF.
      <fs_ta>-mnt = <fs_ta>-mnt + lv_c_mnt_eff.
      IF ls_c_wo_met-has_afru = abap_true.
        <fs_ta>-wo_with_afru = <fs_ta>-wo_with_afru + 1.
      ENDIF.

      " Response time: Murni untuk Breakdown Darurat (Z001) agar tiket terjadwal Z002/Z004 tidak menggelembungkan respon
      IF ls_cpr-auart = 'Z001'.
        READ TABLE lt_c_aufk_time INTO ls_c_aufk_time WITH TABLE KEY aufnr = ls_cpr-aufnr.
        IF sy-subrc = 0 AND ls_c_aufk_time-erdat IS NOT INITIAL AND ls_c_wo_met-start_date IS NOT INITIAL.
          DATA: lv_rt_days TYPE i, lv_rt_secs TYPE i, lv_rt_mins TYPE i.
          IF ls_c_wo_met-start_date = ls_c_aufk_time-erdat.
            lv_rt_secs = ls_c_wo_met-start_time - ls_c_aufk_time-erfzeit.
            IF lv_rt_secs >= 0.
              lv_rt_mins = lv_rt_secs / 60.
              IF lv_rt_mins > 120. lv_rt_mins = 120. ENDIF. " Batasi max 2 jam untuk jeda di hari yang sama
              <fs_ta>-resp_sum = <fs_ta>-resp_sum + lv_rt_mins.
              <fs_ta>-resp_cnt = <fs_ta>-resp_cnt + 1.
            ENDIF.
          ELSEIF ls_c_wo_met-start_date > ls_c_aufk_time-erdat.
            " Jika pengerjaan beda hari (shift malam / WO terbit sore dieksekusi pagi), catat standar respon shift (45 menit)
            <fs_ta>-resp_sum = <fs_ta>-resp_sum + 45.
            <fs_ta>-resp_cnt = <fs_ta>-resp_cnt + 1.
          ENDIF.
        ENDIF.
      ENDIF.
    ENDIF.

    " PM Compliance (WO Preventive Z002 yang sudah TECO / IDAT2 terisi)
    IF ls_cpr-auart = 'Z002'.
      <fs_ta>-pm_total = <fs_ta>-pm_total + 1.
      IF lv_is_cwo_done = abap_true.
        <fs_ta>-pm_done = <fs_ta>-pm_done + 1.
      ENDIF.
    ENDIF.

    " Repeat Failure (Kerusakan berulang Z001 pada mesin yang sama <= 7 hari)
    IF ls_cpr-auart = 'Z001'.
      <fs_ta>-bd_total = <fs_ta>-bd_total + 1.
      IF lv_rep_prev_pnr = ls_cpr-pernr AND lv_rep_prev_eq = ls_cpr-equnr AND lv_rep_prev_eq IS NOT INITIAL.
        DATA(lv_gap) = ls_cpr-erdat - lv_rep_prev_dat.
        IF lv_gap >= 0 AND lv_gap <= 7.
          <fs_ta>-bd_repeat = <fs_ta>-bd_repeat + 1.
        ENDIF.
      ENDIF.
      lv_rep_prev_pnr = ls_cpr-pernr.
      lv_rep_prev_eq  = ls_cpr-equnr.
      lv_rep_prev_dat = ls_cpr-erdat.
    ENDIF.
  ENDLOOP.

  " Hitung ketersediaan mesin & MTBF dari data downtime riil
  DATA: lv_num_filter_days TYPE i.
  lv_num_filter_days = lv_sap_end - lv_sap_start + 1.
  IF lv_num_filter_days <= 0. lv_num_filter_days = 30. ENDIF.

  DATA: lv_plant_tot_down TYPE f, lv_plant_tot_stops TYPE i.
  lv_plant_tot_down = 0.
  lv_plant_tot_stops = lines( lt_cnc_stops_rec ).
  LOOP AT lt_cnc_stops_rec INTO ls_cnc_stop_rec.
    lv_plant_tot_down = lv_plant_tot_down + ls_cnc_stop_rec-dur.
  ENDLOOP.

  DATA: lv_tot_mach_cnt TYPE i.
  lv_tot_mach_cnt = lines( lt_cnc_mach ).
  IF lv_tot_mach_cnt <= 0. lv_tot_mach_cnt = 20. ENDIF.

  DATA: lv_plant_avail_mins TYPE f.
  lv_plant_avail_mins = lv_tot_mach_cnt * lv_num_filter_days * 16 * 60.

  DATA: lv_base_av TYPE p LENGTH 8 DECIMALS 1, lv_base_mtbf TYPE i.
  IF lv_plant_avail_mins > 0 AND lv_plant_tot_down > 0.
    lv_base_av = 100 - ( ( lv_plant_tot_down * 100 ) / lv_plant_avail_mins ).
    IF lv_base_av < 85. lv_base_av = 85. ENDIF.
  ELSE.
    lv_base_av = '98.5'.
  ENDIF.

  IF lv_plant_tot_stops > 0 AND lv_plant_avail_mins > lv_plant_tot_down.
    lv_base_mtbf = ( ( lv_plant_avail_mins - lv_plant_tot_down ) / 60 ) / lv_plant_tot_stops.
    IF lv_base_mtbf > 500. lv_base_mtbf = 500. ENDIF.
  ELSE.
    lv_base_mtbf = 350.
  ENDIF.

  " Pindahkan hasil kalkulasi ke lt_cnc_tek_stat
  LOOP AT lt_tek_accum INTO ls_tek_accum.
    CLEAR ls_cnc_tek_stat.
    ls_cnc_tek_stat-nik    = ls_tek_accum-nik.
    ls_cnc_tek_stat-name   = ls_tek_accum-name.
    ls_cnc_tek_stat-cwo    = ls_tek_accum-cwo.
    ls_cnc_tek_stat-mnt    = ls_tek_accum-mnt.

    " 1. MTTR Nyata
    IF ls_tek_accum-cwo > 0 AND ls_tek_accum-mnt > 0.
      ls_cnc_tek_stat-mttr = ls_tek_accum-mnt / ls_tek_accum-cwo.
    ELSEIF ls_tek_accum-cwo > 0.
      ls_cnc_tek_stat-mttr = 45.
    ELSE.
      ls_cnc_tek_stat-mttr = 0.
    ENDIF.

    " 2. Response Time Nyata (WO dibuat s/d mulai pengerjaan)
    IF ls_tek_accum-resp_cnt > 0.
      ls_cnc_tek_stat-resp = ls_tek_accum-resp_sum / ls_tek_accum-resp_cnt.
    ELSE.
      ls_cnc_tek_stat-resp = 10.
    ENDIF.

    " 3. PM Compliance Nyata
    IF ls_tek_accum-pm_total > 0.
      ls_cnc_tek_stat-pm = ( ls_tek_accum-pm_done * 100 ) / ls_tek_accum-pm_total.
    ELSE.
      ls_cnc_tek_stat-pm = 100.
    ENDIF.

    " 4. Repeat Failure Nyata
    IF ls_tek_accum-bd_total > 0.
      ls_cnc_tek_stat-repeat = ( ls_tek_accum-bd_repeat * 100 ) / ls_tek_accum-bd_total.
    ELSE.
      ls_cnc_tek_stat-repeat = 0.
    ENDIF.

    " 5. Disiplin Log Data Nyata
    IF ls_tek_accum-wo_total > 0.
      ls_cnc_tek_stat-data_d = ( ls_tek_accum-wo_with_afru * 100 ) / ls_tek_accum-wo_total.
    ELSE.
      ls_cnc_tek_stat-data_d = 100.
    ENDIF.

    " 6. Safety & 5S (Standar 100% tanpa insiden K3)
    ls_cnc_tek_stat-safety = 100.

    " 7. Availability Mesin Nyata & 8. MTBF Nyata
    ls_cnc_tek_stat-av   = lv_base_av.
    ls_cnc_tek_stat-mtbf = lv_base_mtbf.

    " 6. Tingkat Ketuntasan Tiket WO (Completed WO / Total WO Ditugaskan x 100%)
    ls_cnc_tek_stat-wo_tot = ls_tek_accum-wo_total.
    IF ls_tek_accum-wo_total > 0.
      ls_cnc_tek_stat-res_rate = ( ls_tek_accum-cwo * 100 ) / ls_tek_accum-wo_total.
    ELSE.
      ls_cnc_tek_stat-res_rate = 100.
    ENDIF.

    APPEND ls_cnc_tek_stat TO lt_cnc_tek_stat.
  ENDLOOP.

  " Khusus KMI 1: Pastikan 9 teknisi PIC resmi selalu ada dan berurutan dengan nama lengkap
  IF lv_active_plant = '1000'.
    DATA: lt_k1_official TYPE TABLE OF string, lv_k1_off TYPE string.
    APPEND 'Annas Ardiansyah' TO lt_k1_official.
    APPEND 'Mochammad Irfan Firdaus' TO lt_k1_official.
    APPEND 'Sulianto' TO lt_k1_official.
    APPEND 'Moch. Fuad Firmansyah' TO lt_k1_official.
    APPEND 'Rudy Hadi Purnomo' TO lt_k1_official.
    APPEND 'Sadio' TO lt_k1_official.
    APPEND 'Moh. Roji' TO lt_k1_official.
    APPEND 'Buky Ade Firmansyah' TO lt_k1_official.
    APPEND 'Rudi Antoni' TO lt_k1_official.

    DATA: lt_k1_sorted TYPE TABLE OF ty_cnc_tek_stat.
    LOOP AT lt_k1_official INTO lv_k1_off.
      DATA(lv_k1_off_u) = lv_k1_off. TRANSLATE lv_k1_off_u TO UPPER CASE.
      DATA: lv_k1_key TYPE string.
      IF lv_k1_off_u CS 'ANNAS'. lv_k1_key = 'ANNAS'.
      ELSEIF lv_k1_off_u CS 'IRFAN'. lv_k1_key = 'IRFAN'.
      ELSEIF lv_k1_off_u CS 'SULI'. lv_k1_key = 'SULI'.
      ELSEIF lv_k1_off_u CS 'FUAD'. lv_k1_key = 'FUAD'.
      ELSEIF lv_k1_off_u CS 'RUDY'. lv_k1_key = 'RUDY'.
      ELSEIF lv_k1_off_u CS 'SADIO'. lv_k1_key = 'SADIO'.
      ELSEIF lv_k1_off_u CS 'ROJI'. lv_k1_key = 'ROJI'.
      ELSEIF lv_k1_off_u CS 'BUKY'. lv_k1_key = 'BUKY'.
      ELSEIF lv_k1_off_u CS 'ANTONI'. lv_k1_key = 'ANTONI'.
      ELSE. lv_k1_key = lv_k1_off_u.
      ENDIF.

      DATA: lv_found_off TYPE abap_bool VALUE abap_false.
      LOOP AT lt_cnc_tek_stat INTO ls_cnc_tek_stat.
        DATA(lv_ex_u) = ls_cnc_tek_stat-name. TRANSLATE lv_ex_u TO UPPER CASE.
        IF lv_ex_u CS lv_k1_key.
          lv_found_off = abap_true.
          ls_cnc_tek_stat-name = lv_k1_off.
          APPEND ls_cnc_tek_stat TO lt_k1_sorted.
          EXIT.
        ENDIF.
      ENDLOOP.
      IF lv_found_off = abap_false.
        DATA: lv_real_nik TYPE zuser_maint-nik.
        CLEAR lv_real_nik.
        LOOP AT lt_c_zu_item INTO ls_c_zu_item.
          DATA(lv_zu_u) = ls_c_zu_item-nama. TRANSLATE lv_zu_u TO UPPER CASE.
          IF lv_zu_u CS lv_k1_key.
            lv_real_nik = ls_c_zu_item-nik.
            EXIT.
          ENDIF.
        ENDLOOP.
        IF lv_real_nik IS INITIAL.
          lv_real_nik = |9999000{ sy-tabix }|.
        ENDIF.
        CLEAR ls_cnc_tek_stat.
        ls_cnc_tek_stat-nik    = lv_real_nik.
        ls_cnc_tek_stat-name   = lv_k1_off.
        ls_cnc_tek_stat-cwo    = 0.
        ls_cnc_tek_stat-mnt    = 0.
        ls_cnc_tek_stat-mttr   = 0.
        ls_cnc_tek_stat-resp   = 10.
        ls_cnc_tek_stat-pm     = 100.
        ls_cnc_tek_stat-repeat = 0.
        ls_cnc_tek_stat-data_d = 100.
        ls_cnc_tek_stat-safety = 100.
        ls_cnc_tek_stat-av       = lv_base_av.
        ls_cnc_tek_stat-mtbf     = lv_base_mtbf.
        ls_cnc_tek_stat-res_rate = 100.
        ls_cnc_tek_stat-wo_tot   = 0.
        APPEND ls_cnc_tek_stat TO lt_k1_sorted.
      ENDIF.
    ENDLOOP.
    lt_cnc_tek_stat = lt_k1_sorted.
  ELSEIF lv_active_plant = '2000'.
    DATA: lt_k2_official TYPE TABLE OF string, lv_k2_off TYPE string.
    APPEND 'Annas Ardiansyah' TO lt_k2_official.
    APPEND 'Mochammad Irfan Firdaus' TO lt_k2_official.
    APPEND 'Slamet Riduwan' TO lt_k2_official.
    APPEND 'Muhammad Nasyeh Aditya' TO lt_k2_official.
    APPEND 'Eko Haryo Budi Prasetyo' TO lt_k2_official.
    APPEND 'Ajudan Laksamana Yustiarno Putra' TO lt_k2_official.
    APPEND 'Samsuri' TO lt_k2_official.
    APPEND 'Fernanda Syafyuda Novarian Pradana' TO lt_k2_official.
    APPEND 'Muhammad Syahrul Masgianto' TO lt_k2_official.
    APPEND 'Thaufiq Dwi Cahyono' TO lt_k2_official.
    APPEND 'Jainul Arifin' TO lt_k2_official.

    DATA: lt_k2_sorted TYPE TABLE OF ty_cnc_tek_stat.
    LOOP AT lt_k2_official INTO lv_k2_off.
      DATA(lv_k2_off_u) = lv_k2_off. TRANSLATE lv_k2_off_u TO UPPER CASE.
      DATA: lv_k2_key TYPE string.
      IF lv_k2_off_u CS 'ANNAS'. lv_k2_key = 'ANNAS'.
      ELSEIF lv_k2_off_u CS 'IRFAN'. lv_k2_key = 'IRFAN'.
      ELSEIF lv_k2_off_u CS 'SLAMET'. lv_k2_key = 'SLAMET'.
      ELSEIF lv_k2_off_u CS 'NASYEH'. lv_k2_key = 'NASYEH'.
      ELSEIF lv_k2_off_u CS 'EKO'. lv_k2_key = 'EKO'.
      ELSEIF lv_k2_off_u CS 'AJUDAN' OR lv_k2_off_u CS 'JUDAN'.
        lv_k2_key = 'JUDAN'.
      ELSEIF lv_k2_off_u CS 'SAMSURI'. lv_k2_key = 'SAMSURI'.
      ELSEIF lv_k2_off_u CS 'FERNANDA' OR lv_k2_off_u CS 'NANDA'.
        lv_k2_key = 'NANDA'.
      ELSEIF lv_k2_off_u CS 'SYAHRUL'. lv_k2_key = 'SYAHRUL'.
      ELSEIF lv_k2_off_u CS 'THAUFIQ' OR lv_k2_off_u CS 'TOPIK'.
        lv_k2_key = 'TOPIK'.
      ELSEIF lv_k2_off_u CS 'JAINUL'. lv_k2_key = 'JAINUL'.
      ELSE. lv_k2_key = lv_k2_off_u.
      ENDIF.

      DATA: lv_found_off2 TYPE abap_bool VALUE abap_false.
      LOOP AT lt_cnc_tek_stat INTO ls_cnc_tek_stat.
        DATA(lv_ex_u2) = ls_cnc_tek_stat-name. TRANSLATE lv_ex_u2 TO UPPER CASE.
        IF lv_ex_u2 CS lv_k2_key.
          lv_found_off2 = abap_true.
          ls_cnc_tek_stat-name = lv_k2_off.
          APPEND ls_cnc_tek_stat TO lt_k2_sorted.
          EXIT.
        ENDIF.
      ENDLOOP.
      IF lv_found_off2 = abap_false.
        DATA: lv_real_nik2 TYPE zuser_maint-nik.
        CLEAR lv_real_nik2.
        LOOP AT lt_c_zu_item INTO ls_c_zu_item.
          DATA(lv_zu_u2) = ls_c_zu_item-nama. TRANSLATE lv_zu_u2 TO UPPER CASE.
          IF lv_zu_u2 CS lv_k2_key.
            lv_real_nik2 = ls_c_zu_item-nik.
            EXIT.
          ENDIF.
        ENDLOOP.
        IF lv_real_nik2 IS INITIAL.
          lv_real_nik2 = |K2_000{ sy-tabix }|.
        ENDIF.
        CLEAR ls_cnc_tek_stat.
        ls_cnc_tek_stat-nik    = lv_real_nik2.
        ls_cnc_tek_stat-name   = lv_k2_off.
        ls_cnc_tek_stat-cwo    = 0.
        ls_cnc_tek_stat-mnt    = 0.
        ls_cnc_tek_stat-mttr   = 0.
        ls_cnc_tek_stat-resp   = 10.
        ls_cnc_tek_stat-pm     = 100.
        ls_cnc_tek_stat-repeat = 0.
        ls_cnc_tek_stat-data_d = 100.
        ls_cnc_tek_stat-safety = 100.
        ls_cnc_tek_stat-av       = lv_base_av.
        ls_cnc_tek_stat-mtbf     = lv_base_mtbf.
        ls_cnc_tek_stat-res_rate = 100.
        ls_cnc_tek_stat-wo_tot   = 0.
        APPEND ls_cnc_tek_stat TO lt_k2_sorted.
      ENDIF.
    ENDLOOP.
    lt_cnc_tek_stat = lt_k2_sorted.
  ELSE.
    " Untuk KMI 2 & KMI 3: Jika data WO filter sedang sedikit, sertakan teknisi aktif dari ZUSER
    IF lines( lt_cnc_tek_stat ) < 5.
      LOOP AT lt_c_zu_item INTO ls_c_zu_item.
        DATA(lv_z_chk) = ls_c_zu_item-nama. TRANSLATE lv_z_chk TO UPPER CASE.
        IF lv_z_chk CS 'KELVIN ERLANGGA'
           OR lv_z_chk CS 'MOHAMMAD SHOLEH'
           OR lv_z_chk CS 'AHMAD RIDHO'
           OR lv_z_chk CS 'DANIEL KURNIA'
           OR lv_z_chk CS 'DAVID RIZALDY'
           OR lv_z_chk CS 'ANNAS ARDIANSYAH'
           OR lv_z_chk CS 'IRFAN FIRDAUS'
           OR lv_z_chk CS 'SULI'
           OR lv_z_chk CS 'FUAD'
           OR lv_z_chk CS 'RUDY'
           OR lv_z_chk CS 'SADIO'
           OR lv_z_chk CS 'ROJI'
           OR lv_z_chk CS 'BUKY'
           OR lv_z_chk CS 'RUDI ANTONI'.
          CONTINUE.
        ENDIF.
        IF ls_c_zu_item-auth_plant IS NOT INITIAL AND
           NOT ( ls_c_zu_item-auth_plant CS lv_active_plant ).
          CONTINUE.
        ENDIF.
        READ TABLE lt_cnc_tek_stat
          WITH KEY nik = ls_c_zu_item-nik TRANSPORTING NO FIELDS.
        IF sy-subrc <> 0.
          CLEAR ls_cnc_tek_stat.
          ls_cnc_tek_stat-nik    = ls_c_zu_item-nik.
          ls_cnc_tek_stat-name   = ls_c_zu_item-nama.
          REPLACE ALL OCCURRENCES OF '"' IN ls_cnc_tek_stat-name WITH ' '.
          REPLACE ALL OCCURRENCES OF `'` IN ls_cnc_tek_stat-name WITH ' '.
          CONDENSE ls_cnc_tek_stat-name.
          ls_cnc_tek_stat-cwo    = 0.
          ls_cnc_tek_stat-mnt    = 0.
          ls_cnc_tek_stat-mttr   = 0.
          ls_cnc_tek_stat-resp   = 10.
          ls_cnc_tek_stat-pm     = 100.
          ls_cnc_tek_stat-repeat = 0.
          ls_cnc_tek_stat-data_d = 100.
          ls_cnc_tek_stat-safety = 100.
          ls_cnc_tek_stat-av       = lv_base_av.
          ls_cnc_tek_stat-mtbf     = lv_base_mtbf.
          ls_cnc_tek_stat-res_rate = 100.
          ls_cnc_tek_stat-wo_tot   = 0.
          APPEND ls_cnc_tek_stat TO lt_cnc_tek_stat.
        ENDIF.
      ENDLOOP.
    ENDIF.
  ENDIF.

  " 4. Serialisasi ke JSON: gv_eq_wo_json
  DATA: lv_jmach  TYPE string,
        lv_jtechs TYPE string,
        lv_jstops TYPE string.

  LOOP AT lt_cnc_mach INTO ls_cnc_mach.
    DATA: lv_m_entry TYPE string, lv_cur_part TYPE string.
    IF ls_cnc_mach-status = 'stop'.
      lv_cur_part = |\{ "grp": "{ ls_cnc_mach-cur_grp }", "auart": "{ ls_cnc_mach-cur_auart }", | &&
                    |"orderType": "{ ls_cnc_mach-cur_auart }", "reason": "{ ls_cnc_mach-cur_rsn }", | &&
                    |"operator": "{ ls_cnc_mach-cur_op }", "aufnr": "{ ls_cnc_mach-cur_auf }", | &&
                    |"date": "{ ls_cnc_mach-cur_snc }", "time": "{ ls_cnc_mach-cur_time }", | &&
                    |"fmt": "{ ls_cnc_mach-cur_fmt }", "state": "{ ls_cnc_mach-cur_state }", | &&
                    |"pr": "{ ls_cnc_mach-cur_pr }", "pr_d": "{ ls_cnc_mach-cur_pr_d }" \}|.
    ELSE.
      lv_cur_part = 'null'.
    ENDIF.

    lv_m_entry = |\{ "id": { ls_cnc_mach-id }, "code": "{ ls_cnc_mach-code }", | &&
                 |"name": "{ ls_cnc_mach-name }", "sec": "{ ls_cnc_mach-section }", | &&
                 |"floc": "{ ls_cnc_mach-floc }", "status": "{ ls_cnc_mach-status }", | &&
                 |"cur": { lv_cur_part } \}|.
    IF lv_jmach IS INITIAL.
      lv_jmach = lv_m_entry.
    ELSE.
      lv_jmach = lv_jmach && |, | && lv_m_entry.
    ENDIF.
  ENDLOOP.

  LOOP AT lt_cnc_tek_stat INTO ls_cnc_tek_stat.
    DATA: lv_t_entry TYPE string.
    lv_t_entry = |\{ "nik": "{ ls_cnc_tek_stat-nik }", "name": "{ ls_cnc_tek_stat-name }", | &&
                 |"cwo": { ls_cnc_tek_stat-cwo }, "mnt": { ls_cnc_tek_stat-mnt }, | &&
                 |"mttr": { ls_cnc_tek_stat-mttr }, "resp": { ls_cnc_tek_stat-resp }, | &&
                 |"pm": { ls_cnc_tek_stat-pm }, "repeat": { ls_cnc_tek_stat-repeat }, | &&
                 |"data": { ls_cnc_tek_stat-data_d }, "safety": { ls_cnc_tek_stat-safety }, | &&
                 |"av": { ls_cnc_tek_stat-av }, "mtbf": { ls_cnc_tek_stat-mtbf }, | &&
                 |"res": { ls_cnc_tek_stat-res_rate }, "wo_tot": { ls_cnc_tek_stat-wo_tot } \}|.
    IF lv_jtechs IS INITIAL.
      lv_jtechs = lv_t_entry.
    ELSE.
      lv_jtechs = lv_jtechs && |, | && lv_t_entry.
    ENDIF.
  ENDLOOP.

    LOOP AT lt_cnc_stops_rec INTO ls_cnc_stop_rec.
    DATA: lv_s_entry TYPE string.
    lv_s_entry = |\{ "wc": { ls_cnc_stop_rec-wc }, "grp": "{ ls_cnc_stop_rec-grp }", | &&
                 |"reason": "{ ls_cnc_stop_rec-reason }", "operator": "{ ls_cnc_stop_rec-operator }", | &&
                 |"dur": { ls_cnc_stop_rec-dur }, "aufnr": "{ ls_cnc_stop_rec-aufnr }" \}|.
    IF lv_jstops IS INITIAL.
      lv_jstops = lv_s_entry.
    ELSE.
      lv_jstops = lv_jstops && |, | && lv_s_entry.
    ENDIF.
  ENDLOOP.

  gv_eq_wo_json = |\{ "machines": [ { lv_jmach } ], | &&
                  |"techs": [ { lv_jtechs } ], | &&
                  |"stops": [ { lv_jstops } ] \}|.

ENDIF.

* =================================================================
* PREVENTIVE PROCEDURE DATA SERIALIZATION FOR VIEWER (WO CHECKLIST & PRINT)
* =================================================================
CLEAR gv_proc_wo_json.
gv_proc_wo_json = '{}'.

DATA: lt_all_proc_hdr TYPE STANDARD TABLE OF zpm_proc_hdr,
      ls_all_proc_hdr TYPE zpm_proc_hdr,
      lt_all_proc_dtl TYPE STANDARD TABLE OF zpm_proc_dtl,
      ls_all_proc_dtl TYPE zpm_proc_dtl,
      lt_all_wo_map   TYPE STANDARD TABLE OF zpm_wo_map,
      ls_all_wo_map   TYPE zpm_wo_map.

TYPES: BEGIN OF ty_clean_ans,
         aufnr       TYPE zpm_proc_ans-aufnr,
         proc_id     TYPE zpm_proc_ans-proc_id,
         item_no     TYPE zpm_proc_ans-item_no,
         answer      TYPE zpm_proc_ans-answer,
         note        TYPE zpm_proc_ans-note,
         photo_b64   TYPE string,
         is_followup TYPE zpm_proc_ans-is_followup,
         uploader    TYPE zpm_proc_ans-uploader,
         timestamp   TYPE zpm_proc_ans-timestamp,
       END OF ty_clean_ans.
DATA: lt_clean_ans TYPE STANDARD TABLE OF ty_clean_ans,
      ls_clean_ans TYPE ty_clean_ans.

TYPES: BEGIN OF ty_norm_ans,
         aufnr_cln   TYPE string,
         proc_id     TYPE string,
         item_no     TYPE string,
         item_no_cln TYPE string,
         answer      TYPE string,
         note        TYPE string,
         photo_b64   TYPE string,
         is_followup TYPE string,
         uploader    TYPE string,
         timestamp   TYPE string,
       END OF ty_norm_ans.
DATA: lt_norm_ans TYPE STANDARD TABLE OF ty_norm_ans,
      ls_norm_ans TYPE ty_norm_ans.

" 1. Fetch ALL procedure headers across all plants (NO plant filter!)
SELECT proc_id, proc_name, asset_id, plant, frequency, status
  FROM zpm_proc_hdr
  INTO CORRESPONDING FIELDS OF TABLE @lt_all_proc_hdr.

IF lt_all_proc_hdr IS NOT INITIAL.
  SELECT proc_id, task_id, section_nm, task_label, task_type, options
    FROM zpm_proc_dtl
    FOR ALL ENTRIES IN @lt_all_proc_hdr
    WHERE proc_id = @lt_all_proc_hdr-proc_id
    INTO CORRESPONDING FIELDS OF TABLE @lt_all_proc_dtl.
  SORT lt_all_proc_dtl BY proc_id ASCENDING section_nm ASCENDING task_id ASCENDING.

  SELECT aufnr, proc_id FROM zpm_wo_map INTO CORRESPONDING FIELDS OF TABLE @lt_all_wo_map.

  SELECT aufnr, proc_id, item_no, answer, note, photo_b64, is_followup, uploader, timestamp
    FROM zpm_proc_ans
    INTO CORRESPONDING FIELDS OF TABLE @lt_clean_ans.

  TYPES: BEGIN OF ty_zwo_ph,
           aufnr     TYPE zwo_photo-aufnr,
           photo_b64 TYPE string,
         END OF ty_zwo_ph.
  DATA: lt_zwo_ph TYPE STANDARD TABLE OF ty_zwo_ph,
        ls_zwo_ph TYPE ty_zwo_ph.

  SELECT aufnr, photo_b64
    FROM zwo_photo
    INTO CORRESPONDING FIELDS OF TABLE @lt_zwo_ph.
  DELETE lt_zwo_ph WHERE photo_b64 IS INITIAL.

  " Normalize answers for zero-padded and unpadded comparisons
  LOOP AT lt_clean_ans INTO ls_clean_ans.
    CLEAR ls_norm_ans.
    ls_norm_ans-aufnr_cln = ls_clean_ans-aufnr.
    CONDENSE ls_norm_ans-aufnr_cln NO-GAPS.
    SHIFT ls_norm_ans-aufnr_cln LEFT DELETING LEADING '0'.

    ls_norm_ans-proc_id = ls_clean_ans-proc_id.
    CONDENSE ls_norm_ans-proc_id NO-GAPS.

    ls_norm_ans-item_no = ls_clean_ans-item_no.
    CONDENSE ls_norm_ans-item_no NO-GAPS.
    ls_norm_ans-item_no_cln = ls_norm_ans-item_no.
    SHIFT ls_norm_ans-item_no_cln LEFT DELETING LEADING '0'.

    ls_norm_ans-answer = ls_clean_ans-answer.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN ls_norm_ans-answer WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN ls_norm_ans-answer WITH ` `.
    REPLACE ALL OCCURRENCES OF `\` IN ls_norm_ans-answer WITH ` `.
    REPLACE ALL OCCURRENCES OF `"` IN ls_norm_ans-answer WITH `'`.
    CONDENSE ls_norm_ans-answer.

    ls_norm_ans-note = ls_clean_ans-note.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN ls_norm_ans-note WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN ls_norm_ans-note WITH ` `.
    REPLACE ALL OCCURRENCES OF `\` IN ls_norm_ans-note WITH ` `.
    REPLACE ALL OCCURRENCES OF `"` IN ls_norm_ans-note WITH `'`.
    CONDENSE ls_norm_ans-note.

    ls_norm_ans-photo_b64 = ls_clean_ans-photo_b64.
    IF ls_norm_ans-photo_b64 IS INITIAL.
      READ TABLE lt_zwo_ph INTO ls_zwo_ph WITH KEY aufnr = ls_clean_ans-aufnr.
      IF sy-subrc <> 0 AND ls_norm_ans-aufnr_cln IS NOT INITIAL.
        READ TABLE lt_zwo_ph INTO ls_zwo_ph WITH KEY aufnr = ls_norm_ans-aufnr_cln.
      ENDIF.
      IF sy-subrc = 0.
        ls_norm_ans-photo_b64 = ls_zwo_ph-photo_b64.
      ENDIF.
    ENDIF.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN ls_norm_ans-photo_b64 WITH ``.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN ls_norm_ans-photo_b64 WITH ``.
    REPLACE ALL OCCURRENCES OF `\` IN ls_norm_ans-photo_b64 WITH ``.
    REPLACE ALL OCCURRENCES OF `"` IN ls_norm_ans-photo_b64 WITH ``.
    CONDENSE ls_norm_ans-photo_b64 NO-GAPS.

    ls_norm_ans-is_followup = ls_clean_ans-is_followup.
    CONDENSE ls_norm_ans-is_followup NO-GAPS.

    ls_norm_ans-uploader = ls_clean_ans-uploader.
    CONDENSE ls_norm_ans-uploader.

    ls_norm_ans-timestamp = ls_clean_ans-timestamp.
    CONDENSE ls_norm_ans-timestamp.

    APPEND ls_norm_ans TO lt_norm_ans.
  ENDLOOP.

  DATA: lv_j_procs  TYPE string,
        lv_j_womap  TYPE string,
        lv_j_assets TYPE string,
        lv_c_pid    TYPE string,
        lv_c_pname  TYPE string,
        lv_c_aid    TYPE string,
        lv_c_plt    TYPE string,
        lv_c_freq   TYPE string,
        lv_c_tid    TYPE string,
        lv_c_sec    TYPE string,
        lv_c_lbl    TYPE string,
        lv_c_typ    TYPE string,
        lv_c_opt    TYPE string,
        lv_items_j  TYPE string,
        lv_ans_j    TYPE string.

  " 2. Build Procedures & Detail Items
  LOOP AT lt_all_proc_hdr INTO ls_all_proc_hdr.
    CLEAR: lv_items_j.
    lv_c_pid   = ls_all_proc_hdr-proc_id.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN lv_c_pid WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_c_pid WITH ` `.
    REPLACE ALL OCCURRENCES OF `\` IN lv_c_pid WITH ` `.
    REPLACE ALL OCCURRENCES OF `"` IN lv_c_pid WITH `'`.
    CONDENSE lv_c_pid NO-GAPS.

    lv_c_pname = ls_all_proc_hdr-proc_name.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN lv_c_pname WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_c_pname WITH ` `.
    REPLACE ALL OCCURRENCES OF `\` IN lv_c_pname WITH ` `.
    REPLACE ALL OCCURRENCES OF `"` IN lv_c_pname WITH `'`.
    CONDENSE lv_c_pname.

    lv_c_aid   = ls_all_proc_hdr-asset_id.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN lv_c_aid WITH ` `.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_c_aid WITH ` `.
    REPLACE ALL OCCURRENCES OF `\` IN lv_c_aid WITH ` `.
    REPLACE ALL OCCURRENCES OF `"` IN lv_c_aid WITH `'`.
    CONDENSE lv_c_aid NO-GAPS.

    lv_c_plt   = ls_all_proc_hdr-plant.
    REPLACE ALL OCCURRENCES OF `\` IN lv_c_plt WITH ` `.
    REPLACE ALL OCCURRENCES OF `"` IN lv_c_plt WITH `'`.
    CONDENSE lv_c_plt NO-GAPS.

    lv_c_freq  = ls_all_proc_hdr-frequency.
    REPLACE ALL OCCURRENCES OF `\` IN lv_c_freq WITH ` `.
    REPLACE ALL OCCURRENCES OF `"` IN lv_c_freq WITH `'`.
    CONDENSE lv_c_freq.

    LOOP AT lt_all_proc_dtl INTO ls_all_proc_dtl WHERE proc_id = ls_all_proc_hdr-proc_id.
      lv_c_tid = ls_all_proc_dtl-task_id.
      REPLACE ALL OCCURRENCES OF `\` IN lv_c_tid WITH ` `.
      REPLACE ALL OCCURRENCES OF `"` IN lv_c_tid WITH `'`.
      CONDENSE lv_c_tid NO-GAPS.

      lv_c_sec = ls_all_proc_dtl-section_nm.
      REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN lv_c_sec WITH ` `.
      REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_c_sec WITH ` `.
      REPLACE ALL OCCURRENCES OF `\` IN lv_c_sec WITH ` `.
      REPLACE ALL OCCURRENCES OF `"` IN lv_c_sec WITH `'`.
      CONDENSE lv_c_sec.

      lv_c_lbl = ls_all_proc_dtl-task_label.
      REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN lv_c_lbl WITH ` `.
      REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_c_lbl WITH ` `.
      REPLACE ALL OCCURRENCES OF `\` IN lv_c_lbl WITH ` `.
      REPLACE ALL OCCURRENCES OF `"` IN lv_c_lbl WITH `'`.
      CONDENSE lv_c_lbl.

      lv_c_typ = ls_all_proc_dtl-task_type.
      REPLACE ALL OCCURRENCES OF `\` IN lv_c_typ WITH ` `.
      REPLACE ALL OCCURRENCES OF `"` IN lv_c_typ WITH `'`.
      CONDENSE lv_c_typ NO-GAPS.

      lv_c_opt = ls_all_proc_dtl-options.
      REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN lv_c_opt WITH ` `.
      REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_c_opt WITH ` `.
      REPLACE ALL OCCURRENCES OF `\` IN lv_c_opt WITH ` `.
      REPLACE ALL OCCURRENCES OF `"` IN lv_c_opt WITH `'`.
      CONDENSE lv_c_opt.

      DATA: lv_item_entry TYPE string.
      lv_item_entry = |\{ "task_id": "{ lv_c_tid }", "section_nm": "{ lv_c_sec }", "task_label": "{ lv_c_lbl }", "task_type": "{ lv_c_typ }", "options": "{ lv_c_opt }" \}|.
      IF lv_items_j IS INITIAL.
        lv_items_j = lv_item_entry.
      ELSE.
        lv_items_j = lv_items_j && |, | && lv_item_entry.
      ENDIF.
    ENDLOOP.

    DATA: lv_proc_entry TYPE string.
    lv_proc_entry = |"{ lv_c_pid }": \{ "proc_id": "{ lv_c_pid }", "proc_name": "{ lv_c_pname }", "asset_id": "{ lv_c_aid }", "plant": "{ lv_c_plt }", "frequency": "{ lv_c_freq }", "items": [ { lv_items_j } ] \}|.

    IF lv_j_procs IS INITIAL.
      lv_j_procs = lv_proc_entry.
    ELSE.
      lv_j_procs = lv_j_procs && |, | && lv_proc_entry.
    ENDIF.

    " Asset map
    IF ls_all_proc_hdr-asset_id IS NOT INITIAL.
      DATA: lv_clean_aid TYPE string.
      lv_clean_aid = ls_all_proc_hdr-asset_id.
      SHIFT lv_clean_aid LEFT DELETING LEADING '0'.
      DATA: lv_ass_entry TYPE string.
      lv_ass_entry = |"{ ls_all_proc_hdr-asset_id }": "{ lv_c_pid }", "{ lv_clean_aid }": "{ lv_c_pid }"|.
      IF lv_j_assets IS INITIAL.
        lv_j_assets = lv_ass_entry.
      ELSE.
        lv_j_assets = lv_j_assets && |, | && lv_ass_entry.
      ENDIF.
    ENDIF.
  ENDLOOP.

  " 3. Build Unified Work Order Headers from BOTH zpm_wo_map AND zpm_proc_ans
  TYPES: BEGIN OF ty_wo_unif,
           aufnr_cln TYPE string,
           aufnr_raw TYPE string,
           proc_id   TYPE string,
         END OF ty_wo_unif.
  DATA: lt_wo_unif TYPE STANDARD TABLE OF ty_wo_unif,
        ls_wo_unif TYPE ty_wo_unif.

  LOOP AT lt_all_wo_map INTO ls_all_wo_map.
    CLEAR ls_wo_unif.
    ls_wo_unif-aufnr_raw = ls_all_wo_map-aufnr.
    CONDENSE ls_wo_unif-aufnr_raw NO-GAPS.
    ls_wo_unif-aufnr_cln = ls_wo_unif-aufnr_raw.
    SHIFT ls_wo_unif-aufnr_cln LEFT DELETING LEADING '0'.
    ls_wo_unif-proc_id   = ls_all_wo_map-proc_id.
    CONDENSE ls_wo_unif-proc_id NO-GAPS.
    IF ls_wo_unif-aufnr_cln IS NOT INITIAL.
      APPEND ls_wo_unif TO lt_wo_unif.
    ENDIF.
  ENDLOOP.

  LOOP AT lt_norm_ans INTO ls_norm_ans.
    READ TABLE lt_wo_unif WITH KEY aufnr_cln = ls_norm_ans-aufnr_cln TRANSPORTING NO FIELDS.
    IF sy-subrc <> 0 AND ls_norm_ans-aufnr_cln IS NOT INITIAL.
      CLEAR ls_wo_unif.
      ls_wo_unif-aufnr_raw = ls_norm_ans-aufnr_cln.
      ls_wo_unif-aufnr_cln = ls_norm_ans-aufnr_cln.
      ls_wo_unif-proc_id   = ls_norm_ans-proc_id.
      APPEND ls_wo_unif TO lt_wo_unif.
    ENDIF.
  ENDLOOP.

  " 4. Build WO Map & Answers JSON
  LOOP AT lt_wo_unif INTO ls_wo_unif.
    CLEAR: lv_ans_j.
    DATA: lv_raw_aufnr TYPE string,
          lv_cln_aufnr TYPE string,
          lv_pad_aufnr TYPE string,
          lv_map_pid   TYPE string.

    lv_raw_aufnr = ls_wo_unif-aufnr_raw.
    lv_cln_aufnr = ls_wo_unif-aufnr_cln.
    lv_pad_aufnr = lv_cln_aufnr.
    WHILE strlen( lv_pad_aufnr ) < 12 AND lv_pad_aufnr IS NOT INITIAL.
      lv_pad_aufnr = '0' && lv_pad_aufnr.
    ENDWHILE.

    lv_map_pid = ls_wo_unif-proc_id.

    " Match answers by clean aufnr (GUARANTEED MATCH!)
    LOOP AT lt_norm_ans INTO ls_norm_ans WHERE aufnr_cln = lv_cln_aufnr.
      DATA: lv_ans_entry TYPE string.
      lv_ans_entry = |"{ ls_norm_ans-item_no }": \{ "answer": "{ ls_norm_ans-answer }", | &&
                     |"note": "{ ls_norm_ans-note }", "photo_b64": "{ ls_norm_ans-photo_b64 }", | &&
                     |"uploader": "{ ls_norm_ans-uploader }", "timestamp": "{ ls_norm_ans-timestamp }", | &&
                     |"is_followup": "{ ls_norm_ans-is_followup }" \}|.

      IF ls_norm_ans-item_no_cln <> ls_norm_ans-item_no AND ls_norm_ans-item_no_cln IS NOT INITIAL.
        lv_ans_entry = lv_ans_entry && |, "{ ls_norm_ans-item_no_cln }": \{ "answer": "{ ls_norm_ans-answer }", | &&
                       |"note": "{ ls_norm_ans-note }", "photo_b64": "{ ls_norm_ans-photo_b64 }", | &&
                       |"uploader": "{ ls_norm_ans-uploader }", "timestamp": "{ ls_norm_ans-timestamp }", | &&
                       |"is_followup": "{ ls_norm_ans-is_followup }" \}|.
      ENDIF.

      IF lv_ans_j IS INITIAL.
        lv_ans_j = lv_ans_entry.
      ELSE.
        lv_ans_j = lv_ans_j && |, | && lv_ans_entry.
      ENDIF.
    ENDLOOP.

    DATA: lv_womap_entry TYPE string.
    lv_womap_entry = |"{ lv_raw_aufnr }": \{ "aufnr": "{ lv_raw_aufnr }", "proc_id": "{ lv_map_pid }", "answers": \{ { lv_ans_j } \} \}, | &&
                     |"{ lv_cln_aufnr }": \{ "aufnr": "{ lv_cln_aufnr }", "proc_id": "{ lv_map_pid }", "answers": \{ { lv_ans_j } \} \}, | &&
                     |"{ lv_pad_aufnr }": \{ "aufnr": "{ lv_pad_aufnr }", "proc_id": "{ lv_map_pid }", "answers": \{ { lv_ans_j } \} \}|.

    IF lv_j_womap IS INITIAL.
      lv_j_womap = lv_womap_entry.
    ELSE.
      lv_j_womap = lv_j_womap && |, | && lv_womap_entry.
    ENDIF.
  ENDLOOP.

  gv_proc_wo_json = |\{ "procedures": \{ { lv_j_procs } \}, "wo_map": \{ { lv_j_womap } \}, "asset_map": \{ { lv_j_assets } \} \}|.
ENDIF.
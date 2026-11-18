DATA: lv_i0 TYPE i, lv_i1 TYPE i, lv_i2 TYPE i, lv_i3 TYPE i, lv_i4 TYPE i, lv_i5 TYPE i, lv_i6 TYPE i.
GET RUN TIME FIELD lv_i0.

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

SELECT SINGLE user_role FROM zuser_maint INTO @lv_role WHERE nik = @lv_secure_nik.
IF lv_role <> 'ADMINISTRATOR'.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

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

gv_notif_url = request->get_form_field( 'notif' ).

DATA: lv_equnr_raw TYPE equnr,
      lv_ppsid     TYPE crhd-objid,
      lv_eqktx_val TYPE ktx01.

" TAMBAHAN: timer setelah auth + plant setup
GET RUN TIME FIELD lv_i1.

IF gv_notif_url IS NOT INITIAL.
  DATA: ls_viqmel TYPE viqmel.
  SELECT SINGLE * FROM viqmel INTO ls_viqmel WHERE qmnum = gv_notif_url.

  IF sy-subrc = 0.
    lv_equnr_raw       = ls_viqmel-equnr.
    gv_equipment       = ls_viqmel-equnr.
    gv_lokasi          = ls_viqmel-tplnr.
    gv_judul_kerusakan = ls_viqmel-qmtxt.

    SHIFT gv_equipment LEFT DELETING LEADING '0'.

    SELECT SINGLE eqktx FROM eqkt INTO lv_eqktx_val WHERE equnr = lv_equnr_raw AND spras = sy-langu.
    IF lv_eqktx_val IS NOT INITIAL.
      CONCATENATE gv_equipment ' - ' lv_eqktx_val INTO gv_equipment.
    ENDIF.
  ENDIF.

  IF lv_equnr_raw IS NOT INITIAL.
    SELECT SINGLE iwerk ingrp gewrk
      INTO (gv_plant, gv_planner_grp, lv_ppsid)
      FROM v_equi
      WHERE equnr = lv_equnr_raw AND datbi = '99991231'.

    IF lv_ppsid IS NOT INITIAL AND lv_ppsid <> '00000000'.
      SELECT SINGLE arbpl INTO gv_work_center
        FROM crhd
        WHERE objty = 'A' AND objid = lv_ppsid.
    ENDIF.
  ENDIF.

  IF gv_work_center IS INITIAL OR NOT ( gv_work_center CP 'PMKM*' ).
    IF gv_plant = '1000'. gv_work_center = 'PMKM002'.
    ELSEIF gv_plant = '2000'. gv_work_center = 'PMKM004'.
    ELSEIF gv_plant = '3000'. gv_work_center = 'PMKM006'.
    ELSE. gv_work_center = 'PMKM002'.
    ENDIF.
  ENDIF.

  " Fallback jika master equipment di SAP belum diset Planning Plant
  IF gv_plant IS INITIAL.
    IF ls_viqmel-iwerk IS NOT INITIAL.
      gv_plant = ls_viqmel-iwerk.
    ELSEIF ls_viqmel-swerk IS NOT INITIAL.
      gv_plant = ls_viqmel-swerk.
    ENDIF.
  ENDIF.

  IF gv_plant IS INITIAL AND gv_lokasi IS NOT INITIAL.
    SELECT SINGLE iwerk FROM iflot INTO gv_plant
      WHERE tplnr = gv_lokasi.
  ENDIF.

  IF gv_plant IS INITIAL.
    gv_plant = lv_active_plant.
  ENDIF.

  IF gv_plant = '3000'.
    gv_planner_grp = '30'.
  ELSEIF gv_plant = '2000'.
    gv_planner_grp = '20'.
  ELSEIF gv_plant = '1000'.
    gv_planner_grp = '10'.
  ENDIF.

  SHIFT gv_notif_url LEFT DELETING LEADING '0'.

ELSE.
  TYPES: BEGIN OF ty_equi,
           equnr TYPE equnr,
           eqktx TYPE ktx01,
           tplnr TYPE tplnr,
           iwerk TYPE iwerk,
           ingrp TYPE ingrp,
           ppsid TYPE crhd-objid,
           invnr TYPE equi-invnr,
           arbpl TYPE crhd-arbpl,
         END OF ty_equi.

  DATA: lt_equi        TYPE TABLE OF ty_equi,
        ls_equi        TYPE ty_equi,
        lv_equnr_clean TYPE string,
        lv_display_eq  TYPE string.

  SELECT a~equnr, b~eqktx, a~tplnr, a~iwerk, a~ingrp, a~gewrk AS ppsid, c~invnr, d~arbpl
    INTO CORRESPONDING FIELDS OF TABLE @lt_equi
    FROM v_equi AS a
    LEFT OUTER JOIN eqkt AS b ON a~equnr = b~equnr AND b~spras = @sy-langu
    LEFT OUTER JOIN equi AS c ON a~equnr = c~equnr
    LEFT OUTER JOIN crhd AS d ON d~objty = 'A' AND d~objid = a~gewrk
    WHERE a~datbi = '99991231'
      AND a~iwerk = @lv_active_plant.

  CLEAR gv_equi_options.

  LOOP AT lt_equi INTO ls_equi.
    lv_equnr_clean = ls_equi-equnr.
    SHIFT lv_equnr_clean LEFT DELETING LEADING '0'.

    IF ls_equi-invnr IS NOT INITIAL. lv_display_eq = ls_equi-invnr.
    ELSE. lv_display_eq = lv_equnr_clean. ENDIF.

    IF ls_equi-arbpl IS INITIAL OR NOT ( ls_equi-arbpl CP 'PMKM*' ).
      IF ls_equi-iwerk = '2000'. ls_equi-arbpl = 'PMKM004'.
      ELSEIF ls_equi-iwerk = '3000'. ls_equi-arbpl = 'PMKM006'.
      ELSE. ls_equi-arbpl = 'PMKM002'. ENDIF.
    ENDIF.

    IF ls_equi-iwerk = '3000'. ls_equi-ingrp = '30'.
    ELSEIF ls_equi-iwerk = '2000'. ls_equi-ingrp = '20'.
    ELSEIF ls_equi-iwerk = '1000'. ls_equi-ingrp = '10'. ENDIF.

    CONCATENATE gv_equi_options
                '<option value="' ls_equi-equnr '" data-lokasi="' ls_equi-tplnr
                '" data-plant="' ls_equi-iwerk '" data-wc="' ls_equi-arbpl
                '" data-planner="' ls_equi-ingrp '">' lv_display_eq ' - ' ls_equi-eqktx '</option>'
                INTO gv_equi_options.
  ENDLOOP.
ENDIF.

" TAMBAHAN: timer setelah blok equipment (notif ATAU non-notif) selesai
GET RUN TIME FIELD lv_i2.

SELECT * FROM zuser_maint INTO TABLE gt_mekanik WHERE user_role = 'MEKANIK'.

DATA: lt_mek_plants TYPE TABLE OF string, lv_loop_index TYPE sy-tabix.
LOOP AT gt_mekanik INTO gs_mekanik.
  lv_loop_index = sy-tabix.
  IF gs_mekanik-auth_plant IS NOT INITIAL.
    REPLACE ALL OCCURRENCES OF ` ` IN gs_mekanik-auth_plant WITH ``.
    SPLIT gs_mekanik-auth_plant AT ',' INTO TABLE lt_mek_plants.
    READ TABLE lt_mek_plants TRANSPORTING NO FIELDS WITH KEY table_line = lv_active_plant.
    IF sy-subrc <> 0. DELETE gt_mekanik INDEX lv_loop_index. ENDIF.
  ELSE.
    DELETE gt_mekanik INDEX lv_loop_index.
  ENDIF.
ENDLOOP.

" TAMBAHAN: timer setelah query+filter mekanik
GET RUN TIME FIELD lv_i3.

TYPES: BEGIN OF ty_hr_link, arbpl TYPE crhd-arbpl, sobid TYPE hrp1001-sobid, END OF ty_hr_link.
TYPES: BEGIN OF ty_emp_name, pernr TYPE pa0001-pernr, ename TYPE pa0001-ename, END OF ty_emp_name.

DATA: lt_hr_links TYPE TABLE OF ty_hr_link, ls_hr_link TYPE ty_hr_link,
      lt_names    TYPE TABLE OF ty_emp_name, ls_name TYPE ty_emp_name,
      lt_pernr    TYPE TABLE OF pa0001-pernr, lv_pernr TYPE pa0001-pernr,
      lv_clean_id TYPE string, lv_js_obj TYPE string, lv_len TYPE i.

SELECT c~arbpl, h1~sobid INTO TABLE @lt_hr_links
  FROM crhd AS c
  INNER JOIN hrp1000 AS h0 ON h0~otype = 'A' AND h0~short = c~arbpl
  INNER JOIN hrp1001 AS h1 ON h1~otype = 'A' AND h1~objid = h0~objid
  WHERE c~objty = 'A' AND c~werks = @lv_active_plant AND h1~sclas = 'P'
    AND h0~begda <= @sy-datum AND h0~endda >= @sy-datum
    AND h1~begda <= @sy-datum AND h1~endda >= @sy-datum.

IF lt_hr_links IS NOT INITIAL.
  LOOP AT lt_hr_links INTO ls_hr_link.
    lv_pernr = ls_hr_link-sobid(8). APPEND lv_pernr TO lt_pernr.
  ENDLOOP.
  SORT lt_pernr. DELETE ADJACENT DUPLICATES FROM lt_pernr.

  SELECT pernr, ename INTO TABLE @lt_names FROM pa0001 FOR ALL ENTRIES IN @lt_pernr WHERE pernr = @lt_pernr-table_line AND begda <= @sy-datum AND endda >= @sy-datum.
  SORT lt_names BY pernr.
ENDIF.

gv_mekanik_wc_js = '['.
LOOP AT lt_hr_links INTO ls_hr_link.
  lv_pernr = ls_hr_link-sobid(8).
  READ TABLE lt_names INTO ls_name WITH KEY pernr = lv_pernr BINARY SEARCH.
  IF sy-subrc = 0.
    lv_clean_id = lv_pernr. SHIFT lv_clean_id LEFT DELETING LEADING '0'.
    REPLACE ALL OCCURRENCES OF '"' IN ls_name-ename WITH ` `.
    REPLACE ALL OCCURRENCES OF '\' IN ls_name-ename WITH ` `.
    lv_js_obj = |\{ "nik": "{ lv_clean_id }", "nama": "{ ls_name-ename }", "wc": "{ ls_hr_link-arbpl }" \}|.
    gv_mekanik_wc_js = gv_mekanik_wc_js && lv_js_obj && ','.
  ENDIF.
ENDLOOP.

lv_len = strlen( gv_mekanik_wc_js ).
IF lv_len > 1. lv_len = lv_len - 1. gv_mekanik_wc_js = gv_mekanik_wc_js(lv_len). ENDIF.
gv_mekanik_wc_js = gv_mekanik_wc_js && ']'.

" TAMBAHAN: timer setelah HR links + nama pegawai
GET RUN TIME FIELD lv_i4.

DATA: lt_proc_hdr TYPE STANDARD TABLE OF zpm_proc_hdr, ls_proc_hdr TYPE zpm_proc_hdr.
SELECT * INTO CORRESPONDING FIELDS OF TABLE lt_proc_hdr FROM zpm_proc_hdr.

CLEAR gv_proc_options.
LOOP AT lt_proc_hdr INTO ls_proc_hdr.
  DATA: lv_pid TYPE string, lv_pname TYPE string, lv_passet TYPE string.
  lv_pid = ls_proc_hdr-proc_id. lv_pname = ls_proc_hdr-proc_name. lv_passet = ls_proc_hdr-asset_id.
  CONDENSE lv_pid NO-GAPS. CONDENSE lv_passet NO-GAPS. SHIFT lv_passet LEFT DELETING LEADING '0'.
  gv_proc_options = gv_proc_options && |<option value="{ lv_pid }" data-asset="{ lv_passet }">{ lv_pname } (Asset: { lv_passet })</option>|.
ENDLOOP.

" TAMBAHAN: timer setelah proc_hdr
GET RUN TIME FIELD lv_i5.

TYPES: BEGIN OF ty_iflot, tplnr TYPE tplnr, pltxt TYPE pltxt, END OF ty_iflot.
DATA: lt_iflot TYPE TABLE OF ty_iflot, ls_iflot TYPE ty_iflot.
SELECT a~tplnr b~pltxt INTO TABLE lt_iflot FROM iflot AS a LEFT OUTER JOIN iflotx AS b ON a~tplnr = b~tplnr AND b~spras = sy-langu WHERE a~iwerk = lv_active_plant.

CLEAR gv_floc_options.
LOOP AT lt_iflot INTO ls_iflot.
  gv_floc_options = gv_floc_options && |<option value="{ ls_iflot-tplnr }">{ ls_iflot-tplnr } - { ls_iflot-pltxt }</option>|.
ENDLOOP.

" TAMBAHAN: timer setelah floc, dan susun breakdown ke gv_init_debug
GET RUN TIME FIELD lv_i6.

gv_init_debug = |INIT[ AUTH_PLANT={ ( lv_i1 - lv_i0 ) / 1000 }ms | &&
               |EQUIPMENT={ ( lv_i2 - lv_i1 ) / 1000 }ms | &&
               |MEKANIK={ ( lv_i3 - lv_i2 ) / 1000 }ms | &&
               |HR_LINKS={ ( lv_i4 - lv_i3 ) / 1000 }ms | &&
               |PROC_HDR={ ( lv_i5 - lv_i4 ) / 1000 }ms | &&
               |FLOC={ ( lv_i6 - lv_i5 ) / 1000 }ms ]|.
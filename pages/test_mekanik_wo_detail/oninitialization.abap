* =================================================================
* 1. PROTEKSI AUTHENTICATION & SESSION (KHUSUS MEKANIK)
* =================================================================
DATA: lv_secure_nik TYPE string,
      lv_role       TYPE string,
      lv_nama_login TYPE string,
      lv_session    TYPE string,
      ls_user_login TYPE zuser_maint.

lv_session = runtime->session_id.
cl_bsp_server_side_cookie=>get_server_cookie(
  EXPORTING name                  = 'AUTH_COOKIE'
            application_name      = runtime->application_name
            application_namespace = runtime->application_namespace
            username              = space
            session_id            = lv_session
            data_name             = 'USER_NIK'
  CHANGING data_value = lv_secure_nik ).

IF lv_secure_nik IS INITIAL.
  request->get_cookie(
    EXPORTING name  = 'PERM_AUTH'
    IMPORTING value = lv_secure_nik
  ).
  IF lv_secure_nik IS NOT INITIAL.
    SELECT SINGLE user_role FROM zuser_maint
      INTO @lv_role WHERE nik = @lv_secure_nik.
    IF sy-subrc = 0 AND ( lv_role = 'MEKANIK' OR lv_role = 'Mekanik' ).
      cl_bsp_server_side_cookie=>set_server_cookie(
        EXPORTING
          name                  = 'AUTH_COOKIE'
          application_name      = runtime->application_name
          application_namespace = runtime->application_namespace
          username              = space
          session_id            = lv_session
          data_name             = 'USER_NIK'
          data_value            = lv_secure_nik
          expiry_time_rel       = 86400
      ).
    ELSE.
      CLEAR lv_secure_nik.
    ENDIF.
  ENDIF.
ENDIF.

" Fallback URL param: jika cookie browser mobile hilang, tangkap nik dari URL
IF lv_secure_nik IS INITIAL.
  DATA: lv_url_wo_nik TYPE string.
  lv_url_wo_nik = request->get_form_field( 'nik' ).
  IF lv_url_wo_nik IS NOT INITIAL.
    SELECT SINGLE user_role FROM zuser_maint INTO @lv_role WHERE nik = @lv_url_wo_nik.
    IF sy-subrc = 0 AND ( lv_role = 'MEKANIK' OR lv_role = 'Mekanik' ).
      lv_secure_nik = lv_url_wo_nik.
      cl_bsp_server_side_cookie=>set_server_cookie(
        EXPORTING
          name                  = 'AUTH_COOKIE'
          application_name      = runtime->application_name
          application_namespace = runtime->application_namespace
          username              = space
          session_id            = lv_session
          data_name             = 'USER_NIK'
          data_value            = lv_secure_nik
          expiry_time_rel       = 86400
      ).
      response->set_cookie(
        name    = 'PERM_AUTH'
        value   = lv_secure_nik
        expires = 'Fri, 31 Dec 2038 23:59:59 GMT'
        path    = '/'
      ).
    ENDIF.
  ENDIF.
ENDIF.

IF lv_secure_nik IS INITIAL.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

SELECT SINGLE * FROM zuser_maint INTO ls_user_login WHERE nik = lv_secure_nik.
lv_role       = ls_user_login-user_role.
lv_nama_login = ls_user_login-nama_karyawan.

" Role Mekanik (support MEKANIK / Mekanik)
IF lv_role <> 'MEKANIK' AND lv_role <> 'Mekanik'.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

* =================================================================
* 2. PROSES DATA HEADER WORK ORDER
* =================================================================
DATA: lv_aufnr       TYPE aufnr,
      lv_aufnr_clean TYPE aufnr,
      lv_equnr_raw   TYPE equnr,
      lv_gewrk       TYPE gewrk,
      lv_aufpl       TYPE co_aufpl,
      lv_gstrs_raw   TYPE dats.

gv_aufnr = request->get_form_field( 'aufnr' ).

lv_aufnr_clean = gv_aufnr. CONDENSE lv_aufnr_clean NO-GAPS.
lv_aufnr = gv_aufnr. CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_aufnr IMPORTING output = lv_aufnr.

" TARIK DATA HEADER WO & TANGGAL MENGGUNAKAN VARIABEL LAMA USER
DATA: lv_priok_raw TYPE viaufks-priok.
DATA: lv_auart_raw TYPE viaufks-auart.
SELECT SINGLE ktext equnr tplnr werks ingpr gstrs qmnum priok auart
  FROM viaufks
  INTO (gv_ktext, gv_equipment, gv_lokasi, gv_plant, gv_planner_grp,
        lv_gstrs_raw, gv_qmnum, lv_priok_raw, lv_auart_raw)
  WHERE aufnr = lv_aufnr.

gv_wo_type_desc = lv_auart_raw.

" Normalisasi & Default Planner Group agar tidak kosong dan tampil resmi
DATA: lv_pln_code TYPE ingrp,
      lv_pln_inam TYPE innam.

lv_pln_code = gv_planner_grp.
CONDENSE lv_pln_code NO-GAPS.

IF lv_pln_code IS INITIAL.
  IF gv_plant = '3000'.
    lv_pln_code = '30'.
  ELSEIF gv_plant = '2000'.
    lv_pln_code = '20'.
  ELSE.
    lv_pln_code = '10'.
  ENDIF.
ENDIF.

CASE lv_pln_code.
  WHEN '10'. gv_planner_grp = '10 - MAINTENANCE KMI 1'.
  WHEN '20'. gv_planner_grp = '20 - MAINTENANCE KMI 2'.
  WHEN '30'. gv_planner_grp = '30 - MAINTENANCE KMI 3'.
  WHEN '11' OR '21' OR '31'. gv_planner_grp = |{ lv_pln_code } - Airmatic Breakdown|.
  WHEN '12' OR '22' OR '32'. gv_planner_grp = |{ lv_pln_code } - Electrical Breakdown|.
  WHEN '13' OR '23' OR '33'. gv_planner_grp = |{ lv_pln_code } - Mechanic Breakdown|.
  WHEN '14' OR '24' OR '34'. gv_planner_grp = |{ lv_pln_code } - Electronic Breakdown|.
  WHEN '15' OR '25' OR '35'. gv_planner_grp = |{ lv_pln_code } - Electrometer Breakdown|.
  WHEN '16' OR '26' OR '36'. gv_planner_grp = |{ lv_pln_code } - Pneumatic Breakdown|.
  WHEN '17' OR '27' OR '37'. gv_planner_grp = |{ lv_pln_code } - Tool Damage Breakdown|.
  WHEN '18' OR '28' OR '38'. gv_planner_grp = |{ lv_pln_code } - Sensor Breakdown|.
  WHEN OTHERS.
    IF lv_pln_code IS NOT INITIAL.
      SELECT SINGLE innam FROM t024i INTO lv_pln_inam
        WHERE iwerk = gv_plant AND ingrp = lv_pln_code.
      IF sy-subrc = 0 AND lv_pln_inam IS NOT INITIAL.
        gv_planner_grp = |{ lv_pln_code } - { lv_pln_inam }|.
      ELSE.
        gv_planner_grp = |{ lv_pln_code } - Maintenance|.
      ENDIF.
    ELSE.
      gv_planner_grp = '-'.
    ENDIF.
ENDCASE.

IF lv_priok_raw = '1'.
  gv_priority = '1 - High'.
ELSEIF lv_priok_raw = '2'.
  gv_priority = '2 - Medium'.
ELSEIF lv_priok_raw = '3'.
  gv_priority = '3 - Low'.
ELSE.
  IF gv_qmnum IS NOT INITIAL.
    DATA: lv_q_priok TYPE viqmel-priok.
    SELECT SINGLE priok FROM viqmel INTO lv_q_priok WHERE qmnum = gv_qmnum.
    IF lv_q_priok = '1'. gv_priority = '1 - High'.
    ELSEIF lv_q_priok = '2'. gv_priority = '2 - Medium'.
    ELSEIF lv_q_priok = '3'. gv_priority = '3 - Low'.
    ELSE. gv_priority = 'Normal'. ENDIF.
  ELSE.
    gv_priority = 'Normal'.
  ENDIF.
ENDIF.

IF lv_gstrs_raw IS NOT INITIAL AND lv_gstrs_raw <> '00000000'.
  gv_start_date = |{ lv_gstrs_raw(4) }-{ lv_gstrs_raw+4(2) }-{ lv_gstrs_raw+6(2) }|.
ELSE.
  gv_start_date = ''.
ENDIF.

" TARIK WORK CENTER DARI AFIH
SELECT SINGLE gewrk FROM afih INTO lv_gewrk WHERE aufnr = lv_aufnr.
IF sy-subrc = 0 AND lv_gewrk IS NOT INITIAL.
  SELECT SINGLE arbpl FROM crhd INTO gv_work_center WHERE objty = 'A' AND objid = lv_gewrk.
ENDIF.

SHIFT gv_qmnum LEFT DELETING LEADING '0'.
SHIFT gv_equipment LEFT DELETING LEADING '0'.

IF gv_equipment IS NOT INITIAL.
  DATA: lv_eq_detail_alpha TYPE equnr.
  lv_eq_detail_alpha = gv_equipment.
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_eq_detail_alpha IMPORTING output = lv_eq_detail_alpha.
  SELECT SINGLE invnr FROM equi INTO gv_invnr WHERE equnr = lv_eq_detail_alpha.
  SELECT SINGLE eqktx FROM eqkt INTO gv_eqktx WHERE equnr = lv_eq_detail_alpha AND spras = sy-langu.
ENDIF.

" Tarik NIK Teknisi Lapangan dari Operasi
SELECT SINGLE aufpl FROM afko INTO lv_aufpl WHERE aufnr = lv_aufnr.
IF lv_aufpl IS NOT INITIAL.
  SELECT SINGLE pernr FROM afvc INTO gv_pernr WHERE aufpl = lv_aufpl AND vornr = '0010'.
ENDIF.

DATA: lv_pic_mek TYPE string.
lv_pic_mek = gv_pernr.
SHIFT lv_pic_mek LEFT DELETING LEADING '0'.

CLEAR gv_wc_members_html.
IF gv_work_center IS NOT INITIAL.

  TYPES: BEGIN OF ty_hr_link_m,
           arbpl TYPE crhd-arbpl,
           sobid TYPE hrp1001-sobid,
         END OF ty_hr_link_m.
  TYPES: BEGIN OF ty_emp_name_m,
           pernr TYPE pa0001-pernr,
           ename TYPE pa0001-ename,
         END OF ty_emp_name_m.

  DATA: lt_hr_links_m TYPE TABLE OF ty_hr_link_m,
        ls_hr_link_m  TYPE ty_hr_link_m,
        lt_names_m    TYPE TABLE OF ty_emp_name_m,
        ls_name_m     TYPE ty_emp_name_m,
        lt_pernr_m    TYPE TABLE OF pa0001-pernr,
        lv_emp_id_m   TYPE pa0001-pernr.

  SELECT c~arbpl, h1~sobid INTO TABLE @lt_hr_links_m
    FROM crhd AS c
    INNER JOIN hrp1000 AS h0 ON h0~otype = 'A' AND h0~short = c~arbpl
    INNER JOIN hrp1001 AS h1 ON h1~otype = 'A' AND h1~objid = h0~objid
    WHERE c~objty = 'A' AND c~arbpl = @gv_work_center
      AND h1~sclas = 'P'
      AND h0~begda <= @sy-datum AND h0~endda >= @sy-datum
      AND h1~begda <= @sy-datum AND h1~endda >= @sy-datum.

  IF lt_hr_links_m IS NOT INITIAL.
    LOOP AT lt_hr_links_m INTO ls_hr_link_m.
      lv_emp_id_m = ls_hr_link_m-sobid(8).
      APPEND lv_emp_id_m TO lt_pernr_m.
    ENDLOOP.
    SORT lt_pernr_m. DELETE ADJACENT DUPLICATES FROM lt_pernr_m.

    SELECT pernr, ename INTO TABLE @lt_names_m FROM pa0001
      FOR ALL ENTRIES IN @lt_pernr_m
      WHERE pernr = @lt_pernr_m-table_line
        AND begda <= @sy-datum AND endda >= @sy-datum.
    SORT lt_names_m BY pernr.

    DATA: lv_found_pic TYPE c LENGTH 1.
    CLEAR lv_found_pic.

    LOOP AT lt_hr_links_m INTO ls_hr_link_m.
      lv_emp_id_m = ls_hr_link_m-sobid(8).
      READ TABLE lt_names_m INTO ls_name_m WITH KEY pernr = lv_emp_id_m BINARY SEARCH.
      IF sy-subrc = 0.
        DATA: lv_cln_m_nik TYPE string,
              lv_cln_m_nm  TYPE string.

        lv_cln_m_nik = lv_emp_id_m.
        SHIFT lv_cln_m_nik LEFT DELETING LEADING '0'.

        " PEMBERSIH GELAR BPK / BAPAK KOCAK
        lv_cln_m_nm = ls_name_m-ename.
        REPLACE ALL OCCURRENCES OF SUBSTRING 'Bpk ' IN lv_cln_m_nm WITH '' IGNORING CASE.
        REPLACE ALL OCCURRENCES OF SUBSTRING 'Bpk.' IN lv_cln_m_nm WITH '' IGNORING CASE.
        REPLACE ALL OCCURRENCES OF SUBSTRING 'Bapak ' IN lv_cln_m_nm WITH '' IGNORING CASE.
        CONDENSE lv_cln_m_nm.

        IF lv_cln_m_nik = lv_pic_mek AND lv_pic_mek IS NOT INITIAL.
          lv_found_pic = 'X'.
          gv_wc_members_html = gv_wc_members_html &&
            | <div class="px-2.5 py-1.5 bg-emerald-50 border border-emerald-300 text-emerald-900| &&
            | rounded-lg flex items-center gap-1.5 shadow-2xs font-bold text-xs max-w-full">| &&
            |   <i class="fas fa-user-check text-emerald-600 shrink-0"></i>| &&
            |   <span class="truncate">{ lv_cln_m_nm } ({ lv_cln_m_nik })</span>| &&
            |   <span class="bg-emerald-600 text-white text-[9px] px-1.5 py-0.5 rounded-full| &&
            | uppercase tracking-wider font-extrabold ml-1 shrink-0">Duty PIC</span>| &&
            | </div>|.
        ELSE.
          gv_wc_members_html = gv_wc_members_html &&
            | <div class="px-2.5 py-1.5 bg-white border border-slate-200 text-slate-700| &&
            | rounded-lg flex items-center gap-1.5 shadow-2xs font-semibold text-xs max-w-full">| &&
            |   <i class="fas fa-user text-slate-400 text-[10px] shrink-0"></i>| &&
            |   <span class="truncate">{ lv_cln_m_nm } ({ lv_cln_m_nik })</span>| &&
            | </div>|.
        ENDIF.
      ENDIF.
    ENDLOOP.

    " Jika Duty PIC belum ada di daftar Work Center, sisipkan di posisi terdepan!
    IF lv_pic_mek IS NOT INITIAL AND lv_found_pic IS INITIAL.
      DATA: lv_pic_extra_nm TYPE string.
      SELECT SINGLE nama_karyawan FROM zuser_maint INTO lv_pic_extra_nm WHERE nik = lv_pic_mek.
      IF lv_pic_extra_nm IS INITIAL.
        SELECT SINGLE ename FROM pa0001 INTO lv_pic_extra_nm WHERE pernr = gv_pernr AND begda <= sy-datum AND endda >= sy-datum.
      ENDIF.
      IF lv_pic_extra_nm IS INITIAL. lv_pic_extra_nm = 'Teknisi PIC'. ENDIF.
      REPLACE ALL OCCURRENCES OF SUBSTRING 'Bpk ' IN lv_pic_extra_nm WITH '' IGNORING CASE.
      REPLACE ALL OCCURRENCES OF SUBSTRING 'Bpk.' IN lv_pic_extra_nm WITH '' IGNORING CASE.
      REPLACE ALL OCCURRENCES OF SUBSTRING 'Bapak ' IN lv_pic_extra_nm WITH '' IGNORING CASE.
      CONDENSE lv_pic_extra_nm.

      DATA: lv_pic_card TYPE string.
      lv_pic_card =
        | <div class="px-2.5 py-1.5 bg-emerald-50 border border-emerald-300 text-emerald-900| &&
            | rounded-lg flex items-center gap-1.5 shadow-2xs font-bold text-xs max-w-full">| &&
        |   <i class="fas fa-user-check text-emerald-600 shrink-0"></i>| &&
        |   <span class="truncate">{ lv_pic_extra_nm } ({ lv_pic_mek })</span>| &&
        |   <span class="bg-emerald-600 text-white text-[9px] px-1.5 py-0.5 rounded-full| &&
            | uppercase tracking-wider font-extrabold ml-1 shrink-0">Duty PIC</span>| &&
        | </div>|.
      gv_wc_members_html = lv_pic_card && gv_wc_members_html.
    ENDIF.
  ENDIF.
ENDIF.

IF gv_wc_members_html IS INITIAL.
  gv_wc_members_html = '<span class="text-slate-400 italic text-xs py-1">No personnel assigned to this Work Center.</span>'.
ENDIF.

* Build candidate list for Handover / Re-assign modal
CLEAR gv_candidate_opts.
TYPES: BEGIN OF ty_cand_m,
         nik  TYPE zuser_maint-nik,
         nama TYPE zuser_maint-nama_karyawan,
         auth TYPE zuser_maint-auth_plant,
       END OF ty_cand_m.
DATA: lt_cand_m       TYPE TABLE OF ty_cand_m,
      ls_cand_m       TYPE ty_cand_m,
      lt_c_pl         TYPE TABLE OF string,
      lv_cln_cand_nik TYPE string,
      gv_cand_team    TYPE string,
      gv_cand_other   TYPE string.

SELECT nik, nama_karyawan, auth_plant
  FROM zuser_maint
  INTO TABLE @lt_cand_m
  WHERE user_role = 'MEKANIK'
  ORDER BY nama_karyawan.

* Note: Hilangkan scan afvc seluruh plant agar page load instan (<50ms)

" Tentukan Unit dari Work Order yang sedang dibuka
DATA: lv_wo_unit     TYPE string,
      lv_wo_unit_lbl TYPE string,
      lv_floc_det    TYPE string,
      lv_wo_eq_invnr TYPE invnr,
      lv_wo_eq_ktx   TYPE string.

CLEAR: lv_wo_eq_invnr, lv_wo_eq_ktx.
IF gv_equipment IS NOT INITIAL.
  SELECT SINGLE invnr eqktx FROM v_equi
    INTO (lv_wo_eq_invnr, lv_wo_eq_ktx)
    WHERE equnr = gv_equipment AND datbi = '99991231'.
ENDIF.

CONCATENATE gv_lokasi lv_wo_eq_invnr lv_wo_eq_ktx gv_ktext
  INTO lv_floc_det SEPARATED BY space.
TRANSLATE lv_floc_det TO UPPER CASE.

IF lv_floc_det CS 'MOCKUP' OR lv_floc_det CS 'MOCK UP' OR lv_floc_det CS 'GD035'.
  lv_wo_unit = 'MOCKUP'. lv_wo_unit_lbl = 'Mockup & General'.
ELSEIF lv_floc_det CS 'LOBBY'.
  lv_wo_unit = 'LOBBY'. lv_wo_unit_lbl = 'Lobby'.
ELSEIF ( gv_plant = '1000' OR lv_floc_det CS '1-' ) AND lv_floc_det CS 'GENERAL'.
  lv_wo_unit = 'GENERAL'. lv_wo_unit_lbl = 'General'.
ELSEIF lv_floc_det CS 'WAREHOUSE' OR lv_floc_det CS 'FWH'.
  lv_wo_unit = 'FWH'. lv_wo_unit_lbl = 'Warehouse (FWH)'.
ELSEIF gv_plant = '1000' OR lv_floc_det CS '1-'.
  IF lv_floc_det CS 'METAL'. lv_wo_unit = 'METAL'. lv_wo_unit_lbl = 'Metal'.
  ELSEIF lv_floc_det CS 'SAWMILL' OR lv_floc_det CS 'SLICER'.
    lv_wo_unit = 'SAWMILL'. lv_wo_unit_lbl = 'Sawmill & Slicer'.
  ELSEIF lv_floc_det CS 'PANELING'. lv_wo_unit = 'PANELING'. lv_wo_unit_lbl = 'Paneling'.
  ELSEIF lv_floc_det CS 'OFFICE' OR lv_floc_det CS 'UTILITY'
      OR lv_floc_det CS 'UTILITIES' OR lv_floc_det CS 'FACTORY'.
    lv_wo_unit = 'OFFICE'. lv_wo_unit_lbl = 'Factory Office'.
  ELSE. lv_wo_unit = 'WW'. lv_wo_unit_lbl = 'Woodworking'.
  ENDIF.
ELSEIF gv_plant = '2000' OR lv_floc_det CS '2-'.
  IF lv_floc_det CS 'METAL'. lv_wo_unit = 'METAL'. lv_wo_unit_lbl = 'Section Metal'.
  ELSEIF lv_floc_det CS 'CHAIR'. lv_wo_unit = 'CHAIR'. lv_wo_unit_lbl = 'Chair'.
  ELSEIF lv_floc_det CS 'PAINTING' OR lv_floc_det CS 'FINISHING'
      OR lv_floc_det CS 'CARTON' OR lv_floc_det CS 'KARTON' OR lv_floc_det CS 'PACKING'.
    lv_wo_unit = 'PAINTING'. lv_wo_unit_lbl = 'Painting & Karton'.
  ELSEIF lv_floc_det CS 'BUILDING' OR lv_floc_det CS 'OFFICE'
      OR lv_floc_det CS 'UTILITY' OR lv_floc_det CS 'UTILITIES'
      OR lv_floc_det CS 'GENERAL'.
    lv_wo_unit = 'BUILDING'. lv_wo_unit_lbl = 'Building & Utilities'.
  ELSE.
    lv_wo_unit = 'CASEGOOD'. lv_wo_unit_lbl = 'Casegood'.
  ENDIF.
ENDIF.
IF lv_wo_unit_lbl IS INITIAL. lv_wo_unit_lbl = 'Unit Terkait'. ENDIF.

CLEAR: gv_cand_team, gv_cand_other.

LOOP AT lt_cand_m INTO ls_cand_m.
  IF ls_cand_m-nik = gv_pernr. CONTINUE. ENDIF.

  IF ls_cand_m-auth IS NOT INITIAL AND gv_plant IS NOT INITIAL.
    CLEAR lt_c_pl.
    REPLACE ALL OCCURRENCES OF ` ` IN ls_cand_m-auth WITH ``.
    SPLIT ls_cand_m-auth AT ',' INTO TABLE lt_c_pl.
    READ TABLE lt_c_pl TRANSPORTING NO FIELDS
      WITH KEY table_line = gv_plant.
    IF sy-subrc <> 0. CONTINUE. ENDIF.
  ENDIF.

  lv_cln_cand_nik = ls_cand_m-nik.
  SHIFT lv_cln_cand_nik LEFT DELETING LEADING '0'.



  " Tentukan Unit Rekan
  DATA: lv_c_unit TYPE string, lv_c_unit_lbl TYPE string.
  CLEAR: lv_c_unit, lv_c_unit_lbl.

  IF ls_cand_m-nik = '10008976'.
    lv_c_unit = 'MOCKUP'. lv_c_unit_lbl = 'Mockup & General'.
  ELSEIF ls_cand_m-nik = '10008412' OR ls_cand_m-nik = '10008545'
      OR ls_cand_m-nik = '10008549' OR ls_cand_m-nik = '10008453'
      OR ls_cand_m-nik = '10007777'.
    lv_c_unit = 'FWH'. lv_c_unit_lbl = 'Warehouse (FWH)'.
  ELSEIF gv_plant = '1000'.
    IF ls_cand_m-nik = '10000144' OR ls_cand_m-nik = '10004994'.
      lv_c_unit = 'METAL'. lv_c_unit_lbl = 'Metal'.
    ELSEIF ls_cand_m-nik = '10000063' OR ls_cand_m-nik = '10000062'.
      lv_c_unit = 'WW'. lv_c_unit_lbl = 'Woodworking'.
    ELSEIF ls_cand_m-nik = '10000126' OR ls_cand_m-nik = '10008894'.
      lv_c_unit = 'PANELING'. lv_c_unit_lbl = 'Paneling'.
    ELSEIF ls_cand_m-nik = '10000015' OR ls_cand_m-nik = '10000161'.
      lv_c_unit = 'SAWMILL'. lv_c_unit_lbl = 'Sawmill'.
    ELSEIF ls_cand_m-nik = '10000011'.
      lv_c_unit = 'OFFICE'. lv_c_unit_lbl = 'Factory Office'.
    ENDIF.
  ELSEIF gv_plant = '2000'.
    IF ls_cand_m-nik = '10000144' OR ls_cand_m-nik = '10004994'.
      lv_c_unit = 'METAL'. lv_c_unit_lbl = 'Section Metal'.
    ELSEIF ls_cand_m-nik = '10008123' OR ls_cand_m-nik = '10000414'
        OR ls_cand_m-nik = '10008369' OR ls_cand_m-nik = '10000778'.
      lv_c_unit = 'CASEGOOD'. lv_c_unit_lbl = 'Casegood'.
    ELSEIF ls_cand_m-nik = '10000541' OR ls_cand_m-nik = '10008311'.
      lv_c_unit = 'CHAIR'. lv_c_unit_lbl = 'Chair'.
    ELSEIF ls_cand_m-nik = '10000417' OR ls_cand_m-nik = '10008627'.
      lv_c_unit = 'PAINTING'. lv_c_unit_lbl = 'Painting & Karton'.
    ELSEIF ls_cand_m-nik = '10000591'.
      lv_c_unit = 'BUILDING'. lv_c_unit_lbl = 'Building & Utilities'.
    ENDIF.
  ENDIF.
  IF lv_c_unit_lbl IS INITIAL. lv_c_unit_lbl = 'Teknisi'. ENDIF.

  IF lv_c_unit = lv_wo_unit AND lv_wo_unit IS NOT INITIAL.
    gv_cand_team = gv_cand_team &&
      |<option value="{ ls_cand_m-nik }">{ ls_cand_m-nama }</option>|.
  ELSE.
    gv_cand_other = gv_cand_other &&
      |<option value="{ ls_cand_m-nik }">{ ls_cand_m-nama } - { lv_c_unit_lbl }</option>|.
  ENDIF.
ENDLOOP.

CLEAR gv_candidate_opts.
IF gv_cand_team IS NOT INITIAL.
  gv_candidate_opts =
    |<optgroup label="Rekan 1 Unit ({ lv_wo_unit_lbl })">| &&
    gv_cand_team && |</optgroup>|.
ENDIF.
IF gv_cand_other IS NOT INITIAL.
  gv_candidate_opts = gv_candidate_opts &&
    |<optgroup label="Teknisi Unit Lain">| &&
    gv_cand_other && |</optgroup>|.
ENDIF.


* =================================================================
* 3. BACA DATA PROCEDURE RESULTS & CHECKLIST (PREVENTIVE Z002)
* =================================================================
CLEAR: gv_proc_name, gt_proc_results.
DATA: lv_proc_id_mek TYPE char10.

SELECT SINGLE proc_id INTO lv_proc_id_mek FROM zpm_wo_map WHERE aufnr = lv_aufnr.

IF lv_proc_id_mek IS NOT INITIAL.
  SELECT SINGLE proc_name INTO gv_proc_name FROM zpm_proc_hdr WHERE proc_id = lv_proc_id_mek.

  DATA: lt_proc_dtl_mek TYPE TABLE OF zpm_proc_dtl,
        ls_proc_dtl_mek TYPE zpm_proc_dtl,
        ls_proc_ans_mek TYPE zpm_proc_ans,
        ls_proc_res     TYPE ty_proc_result,
        lv_last_section TYPE string VALUE '',
        lv_cur_section_nm TYPE string.

  SELECT * INTO TABLE lt_proc_dtl_mek FROM zpm_proc_dtl WHERE proc_id = lv_proc_id_mek ORDER BY section_nm ASCENDING task_id ASCENDING.

  DATA: lv_sec_idx TYPE i VALUE 0.

  LOOP AT lt_proc_dtl_mek INTO ls_proc_dtl_mek.
    CLEAR: ls_proc_ans_mek, ls_proc_res.

    IF ls_proc_dtl_mek-section_nm IS INITIAL.
      lv_cur_section_nm = 'General Steps'.
    ELSE.
      lv_cur_section_nm = ls_proc_dtl_mek-section_nm.
    ENDIF.

    ls_proc_res-section_nm = lv_cur_section_nm.
    ls_proc_res-task_label = ls_proc_dtl_mek-task_label.
    ls_proc_res-task_type  = ls_proc_dtl_mek-task_type.
    ls_proc_res-options    = ls_proc_dtl_mek-options.

    IF lv_cur_section_nm <> lv_last_section.
      ls_proc_res-is_first_in_section = abap_true.
      lv_last_section = lv_cur_section_nm.
      lv_sec_idx = lv_sec_idx + 1.

      DATA: lv_count TYPE i VALUE 0,
            ls_dtl_count TYPE zpm_proc_dtl,
            lv_sec_compare TYPE string.

      LOOP AT lt_proc_dtl_mek INTO ls_dtl_count.
        IF ls_dtl_count-section_nm IS INITIAL.
          lv_sec_compare = 'General Steps'.
        ELSE.
          lv_sec_compare = ls_dtl_count-section_nm.
        ENDIF.
        IF lv_sec_compare = lv_cur_section_nm.
          lv_count = lv_count + 1.
        ENDIF.
      ENDLOOP.
      ls_proc_res-section_count = lv_count.
    ELSE.
      ls_proc_res-is_first_in_section = abap_false.
    ENDIF.

    ls_proc_res-section_idx = lv_sec_idx.

    SELECT SINGLE * INTO ls_proc_ans_mek FROM zpm_proc_ans
      WHERE aufnr = lv_aufnr
        AND proc_id = lv_proc_id_mek
        AND item_no = ls_proc_dtl_mek-task_id.

    IF sy-subrc = 0 AND ls_proc_ans_mek-answer IS NOT INITIAL.
      ls_proc_res-answer_raw  = ls_proc_ans_mek-answer.
      ls_proc_res-uploader    = ls_proc_ans_mek-uploader.
      ls_proc_res-timestamp   = ls_proc_ans_mek-timestamp.

      " === MAPPING FIELD BARU ===
      ls_proc_res-answer      = ls_proc_ans_mek-answer.
      ls_proc_res-note        = ls_proc_ans_mek-note.
      ls_proc_res-photo_b64   = ls_proc_ans_mek-photo_b64.
      ls_proc_res-is_followup = ls_proc_ans_mek-is_followup.
    ELSE.
      ls_proc_res-answer      = '-'.
      ls_proc_res-answer_raw  = ''.
    ENDIF.

    APPEND ls_proc_res TO gt_proc_results.
  ENDLOOP.
ENDIF.

* =================================================================
* 4. BACA DATA CHAT DARI TABEL ZWO_CHAT
* =================================================================
CLEAR gt_chat.
DATA: lt_chat_db TYPE TABLE OF zwo_chat, ls_chat_db TYPE zwo_chat, ls_chat_ui TYPE ty_chat.
SELECT * FROM zwo_chat INTO TABLE lt_chat_db WHERE aufnr = lv_aufnr ORDER BY timestamp ASCENDING.
LOOP AT lt_chat_db INTO ls_chat_db.
  CLEAR ls_chat_ui.
  ls_chat_ui-aufnr    = ls_chat_db-aufnr.
  ls_chat_ui-sender   = ls_chat_db-sender.
  ls_chat_ui-role     = ls_chat_db-role.
  ls_chat_ui-message  = ls_chat_db-message.
  ls_chat_ui-time_fmt =
    |{ ls_chat_db-timestamp+6(2) }.{ ls_chat_db-timestamp+4(2) }.{ ls_chat_db-timestamp(4) } | &&
    |{ ls_chat_db-timestamp+8(2) }:{ ls_chat_db-timestamp+10(2) }|.

  DATA: lv_sender_trim TYPE string, lv_login_trim TYPE string.
  lv_sender_trim = ls_chat_db-sender.
  lv_login_trim  = lv_nama_login.
  CONDENSE lv_sender_trim. CONDENSE lv_login_trim.

  IF lv_sender_trim = lv_login_trim.
    ls_chat_ui-is_mine = 'X'.
  ELSE.
    ls_chat_ui-is_mine = ' '.
  ENDIF.
  APPEND ls_chat_ui TO gt_chat.
ENDLOOP.

* =================================================================
* 5. GENERATE STATUS HISTORY TIMELINE
* =================================================================
CLEAR gt_history.
DATA: ls_hist TYPE ty_history.
DATA: lv_erdat TYPE aufk-erdat, lv_erfzeit TYPE aufk-erfzeit, lv_ernam TYPE aufk-ernam, lv_idat2 TYPE aufk-idat2, lv_objnr TYPE aufk-objnr.

" Notifikasi
DATA: lv_qmnum_sap  TYPE qmnum,
      lv_qmdat      TYPE qmel-qmdat,
      lv_mzeit      TYPE qmel-mzeit,
      lv_qmnam      TYPE qmel-qmnam,
      lv_qmel_ernam TYPE qmel-ernam.
IF gv_qmnum IS NOT INITIAL.
  lv_qmnum_sap = gv_qmnum.
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_qmnum_sap IMPORTING output = lv_qmnum_sap.
  SELECT SINGLE qmdat mzeit qmnam ernam FROM qmel INTO (lv_qmdat, lv_mzeit, lv_qmnam, lv_qmel_ernam) WHERE qmnum = lv_qmnum_sap.
  IF sy-subrc = 0.
    CLEAR ls_hist.
    ls_hist-sort_date   = lv_qmdat.
    ls_hist-sort_time   = lv_mzeit.
    ls_hist-title       = 'Notification Created'.
    ls_hist-status      = 'Reported'.
    ls_hist-actor       = lv_qmnam.
    ls_hist-note        = 'Initial damage request / report successfully logged in the system.'.
    ls_hist-datetime    = |{ lv_qmdat+6(2) }.{ lv_qmdat+4(2) }.{ lv_qmdat(4) } { lv_mzeit(2) }:{ lv_mzeit+2(2) }|.
    ls_hist-icon        = 'fa-bell'.
    ls_hist-icon_class  = 'text-purple-500'.
    ls_hist-badge_class = 'bg-purple-50 text-purple-600 border-purple-200'.
    APPEND ls_hist TO gt_history.
  ENDIF.
ENDIF.

SELECT SINGLE erdat erfzeit ernam idat2 objnr FROM aufk INTO (lv_erdat, lv_erfzeit, lv_ernam, lv_idat2, lv_objnr) WHERE aufnr = lv_aufnr.

IF sy-subrc = 0.
  ls_hist-sort_date   = lv_erdat.
  ls_hist-sort_time   = lv_erfzeit.
  ls_hist-title       = 'Work Order Created'.
  ls_hist-status      = 'Created'.
  ls_hist-actor       = lv_ernam.
  ls_hist-note        = 'Work Order document successfully generated in the SAP system.'.
  ls_hist-datetime    = |{ lv_erdat+6(2) }.{ lv_erdat+4(2) }.{ lv_erdat(4) } { lv_erfzeit(2) }:{ lv_erfzeit+2(2) }|.
  ls_hist-icon        = 'fa-file-medical'.
  ls_hist-icon_class  = 'text-slate-500'.
  ls_hist-badge_class = 'bg-slate-100 text-slate-600 border-slate-300'.
  APPEND ls_hist TO gt_history.
ENDIF.

DATA: lv_rel_date TYPE datum, lv_rel_time TYPE uzeit, lv_rel_actor TYPE sy-uname.
SELECT SINGLE udate utime usnam FROM jcds INTO (lv_rel_date, lv_rel_time, lv_rel_actor) WHERE objnr = lv_objnr AND stat = 'I0002' AND inact = space.
IF sy-subrc = 0.
  CLEAR ls_hist.
  ls_hist-sort_date   = lv_rel_date.
  ls_hist-sort_time   = lv_rel_time.
  ls_hist-title       = 'Work Order Released'.
  ls_hist-status      = 'Released'.
  ls_hist-actor       = lv_rel_actor.
  ls_hist-note        = 'Work Order has been Released and is ready for execution by the maintenance team.'.
  ls_hist-datetime    = |{ lv_rel_date+6(2) }.{ lv_rel_date+4(2) }.{ lv_rel_date(4) } { lv_rel_time(2) }:{ lv_rel_time+2(2) }|.
  ls_hist-icon        = 'fa-rocket'.
  ls_hist-icon_class  = 'text-blue-500'.
  ls_hist-badge_class = 'bg-blue-50 text-blue-600 border-blue-200'.
  APPEND ls_hist TO gt_history.
ENDIF.

TYPES: BEGIN OF ty_jcds,
         stat  TYPE jcds-stat,
         udate TYPE jcds-udate,
         utime TYPE jcds-utime,
         usnam TYPE jcds-usnam,
       END OF ty_jcds.
DATA: lt_jcds TYPE TABLE OF ty_jcds, ls_jcds_row TYPE ty_jcds.

SELECT stat udate utime usnam INTO TABLE lt_jcds FROM jcds WHERE objnr = lv_objnr AND stat LIKE 'E%' AND inact = space.

LOOP AT lt_jcds INTO ls_jcds_row.
  DATA: lv_txt30 TYPE tj30t-txt30.
  SELECT SINGLE txt30 FROM tj30t INTO lv_txt30 WHERE estat = ls_jcds_row-stat AND spras = sy-langu.
  IF sy-subrc = 0.
    TRANSLATE lv_txt30 TO UPPER CASE.
    IF lv_txt30 CS 'WRITE PLAN' OR lv_txt30 CS 'CALC' OR lv_txt30 IS INITIAL. CONTINUE. ENDIF.

    CLEAR ls_hist.
    ls_hist-sort_date   = ls_jcds_row-udate.
    ls_hist-sort_time   = ls_jcds_row-utime.
    ls_hist-status      = lv_txt30.
    ls_hist-actor       = ls_jcds_row-usnam.
    ls_hist-datetime =
      |{ ls_jcds_row-udate+6(2) }.{ ls_jcds_row-udate+4(2) }.{ ls_jcds_row-udate(4) } | &&
      |{ ls_jcds_row-utime(2) }:{ ls_jcds_row-utime+2(2) }|.

    IF lv_txt30 CS 'HOLD' OR lv_txt30 CS 'TUNDA'.
       ls_hist-title       = 'Work Suspended'.
       ls_hist-note        = |Work temporarily stopped. Status: { lv_txt30 }|.
       ls_hist-icon        = 'fa-pause-circle'.
       ls_hist-icon_class  = 'text-rose-500'.
       ls_hist-badge_class = 'bg-rose-50 text-rose-600 border-rose-200'.
    ELSE.
       ls_hist-title       = 'Status Updated'.
       ls_hist-note        = |User status change from the field to: { lv_txt30 }|.
       ls_hist-icon        = 'fa-info-circle'.
       ls_hist-icon_class  = 'text-indigo-500'.
       ls_hist-badge_class = 'bg-indigo-50 text-indigo-600 border-indigo-200'.
    ENDIF.
    APPEND ls_hist TO gt_history.
  ENDIF.
ENDLOOP.

DATA: lt_afru TYPE TABLE OF afru, ls_afru TYPE afru.
SELECT * FROM afru INTO TABLE lt_afru WHERE aufnr = lv_aufnr AND stokz = space ORDER BY isdd isdz.
LOOP AT lt_afru INTO ls_afru.
  IF ls_afru-iedd IS NOT INITIAL AND ls_afru-iedd <> '00000000'.
    CLEAR ls_hist.
    ls_hist-sort_date   = ls_afru-iedd.
    ls_hist-sort_time   = ls_afru-iedz.
    ls_hist-actor       = ls_afru-ernam.
    ls_hist-datetime    = |{ ls_afru-iedd+6(2) }.{ ls_afru-iedd+4(2) }.{ ls_afru-iedd(4) } { ls_afru-iedz(2) }:{ ls_afru-iedz+2(2) }|.

    DATA: lv_act_work TYPE string.
    lv_act_work = ls_afru-ismnw.
    CONDENSE lv_act_work NO-GAPS.
    IF ls_afru-ismnw > 0. ls_hist-duration = |{ lv_act_work } { ls_afru-ismne }|. ELSE. ls_hist-duration = ''. ENDIF.

    DATA: lv_catatan TYPE string.
    lv_catatan = ls_afru-ltxa1.
    TRANSLATE lv_catatan TO UPPER CASE.

    IF lv_catatan CS 'COMPLETED' OR lv_catatan CS 'SELESAI'.
      ls_hist-title       = 'Completion Request'.
      ls_hist-status      = 'Pending Review'.
      ls_hist-note        = |Technician submitted completion with notes: "{ ls_afru-ltxa1 }"|.
      ls_hist-icon        = 'fa-flag-checkered'.
      ls_hist-icon_class  = 'text-amber-500'.
      ls_hist-badge_class = 'bg-amber-50 text-amber-600 border-amber-200'.
    ELSEIF lv_catatan CS 'HOLD' OR lv_catatan CS 'ON_HOLD' OR lv_catatan CS 'TUNDA'.
      ls_hist-title       = 'Work Suspended'.
      ls_hist-status      = 'On Hold'.
      ls_hist-note        = |Technician suspended work: "{ ls_afru-ltxa1 }"|.
      ls_hist-icon        = 'fa-pause-circle'.
      ls_hist-icon_class  = 'text-rose-500'.
      ls_hist-badge_class = 'bg-rose-50 text-rose-600 border-rose-200'.
    ELSE.
      ls_hist-title       = 'In Progress'.
      ls_hist-status      = 'In Progress'.
      IF ls_afru-ltxa1 IS NOT INITIAL.
        ls_hist-note = |Technician work update: "{ ls_afru-ltxa1 }"|.
      ELSE.
        ls_hist-note = 'Technician started repair actions in the field.'.
      ENDIF.
      ls_hist-icon        = 'fa-tools'.
      ls_hist-icon_class  = 'text-blue-500'.
      ls_hist-badge_class = 'bg-blue-50 text-blue-600 border-blue-200'.
    ENDIF.
    APPEND ls_hist TO gt_history.
  ENDIF.
ENDLOOP.

DATA: lv_jest_teco  TYPE j_status, lv_teco_date  TYPE datum, lv_teco_time  TYPE uzeit, lv_teco_actor TYPE sy-uname.
SELECT SINGLE stat FROM jest INTO lv_jest_teco WHERE objnr = lv_objnr AND stat = 'I0045' AND inact = space.

IF sy-subrc = 0 OR ( lv_idat2 IS NOT INITIAL AND lv_idat2 <> '00000000' ).
  SELECT SINGLE udate utime usnam FROM jcds
    INTO (lv_teco_date, lv_teco_time, lv_teco_actor)
    WHERE objnr = lv_objnr AND stat = 'I0045' AND inact = space.
  IF sy-subrc <> 0.
    lv_teco_date  = lv_idat2.
    lv_teco_time  = sy-uzeit.
    lv_teco_actor = 'Maintenance Admin'.
    IF lv_teco_date IS INITIAL OR lv_teco_date = '00000000'. lv_teco_date = sy-datum. ENDIF.
  ENDIF.

  CLEAR ls_hist.
  ls_hist-sort_date   = '99991231'.
  ls_hist-sort_time   = '235959'.
  ls_hist-title       = 'Work Verified'.
  ls_hist-status      = 'Completed'.
  ls_hist-actor       = lv_teco_actor.
  ls_hist-note        = 'Technical Completion (TECO) approved. Work Order is officially closed.'.
  ls_hist-datetime    = |{ lv_teco_date+6(2) }.{ lv_teco_date+4(2) }.{ lv_teco_date(4) } { lv_teco_time(2) }:{ lv_teco_time+2(2) }|.
  ls_hist-icon        = 'fa-check-circle'.
  ls_hist-icon_class  = 'text-emerald-500'.
  ls_hist-badge_class = 'bg-emerald-50 text-emerald-600 border-emerald-200'.
  APPEND ls_hist TO gt_history.
ENDIF.

IF lv_jest_teco = 'I0045' OR ( lv_idat2 IS NOT INITIAL AND lv_idat2 <> '00000000' ).
  gv_status_sys = 'TECO'.
ELSEIF lt_afru[] IS NOT INITIAL.
  DATA: ls_last_afru TYPE afru, lv_last_txt TYPE string.
  READ TABLE lt_afru INTO ls_last_afru INDEX lines( lt_afru ).
  lv_last_txt = ls_last_afru-ltxa1.
  TRANSLATE lv_last_txt TO UPPER CASE.
  IF lv_last_txt CS 'HOLD' OR lv_last_txt CS 'TUNDA'.
    gv_status_sys = 'ON HOLD'.
  ELSEIF lv_last_txt CS 'COMPLETED' OR lv_last_txt CS 'SELESAI'.
    gv_status_sys = 'COMPLETED'.
  ELSE.
    gv_status_sys = 'IN PROGRESS'.
  ENDIF.
ELSE.
  " Periksa apakah status di JEST benar-benar sudah RELEASED (I0002)
  DATA: lv_chk_rel_stat TYPE jest-stat.
  SELECT SINGLE stat FROM jest INTO lv_chk_rel_stat
    WHERE objnr = lv_objnr AND stat = 'I0002' AND inact = space.

  IF sy-subrc <> 0 OR lv_chk_rel_stat IS INITIAL.
    " Auto-release WO yang masih CRTD di SAP
    DATA: lt_mwd_rel_meth TYPE TABLE OF bapi_alm_order_method,
          ls_mwd_rel_meth TYPE bapi_alm_order_method,
          lt_mwd_rel_hdr  TYPE TABLE OF bapi_alm_order_headers_i,
          ls_mwd_rel_hdr  TYPE bapi_alm_order_headers_i,
          lt_mwd_rel_ret  TYPE TABLE OF bapiret2.

    CLEAR: lt_mwd_rel_meth, lt_mwd_rel_hdr, lt_mwd_rel_ret.
    CLEAR ls_mwd_rel_meth.
    ls_mwd_rel_meth-refnumber  = '000001'.
    ls_mwd_rel_meth-objecttype = 'HEADER'.
    ls_mwd_rel_meth-method     = 'RELEASE'.
    ls_mwd_rel_meth-objectkey  = lv_aufnr.
    APPEND ls_mwd_rel_meth TO lt_mwd_rel_meth.

    CLEAR ls_mwd_rel_meth.
    ls_mwd_rel_meth-refnumber  = '000001'.
    ls_mwd_rel_meth-objecttype = ''.
    ls_mwd_rel_meth-method     = 'SAVE'.
    ls_mwd_rel_meth-objectkey  = lv_aufnr.
    APPEND ls_mwd_rel_meth TO lt_mwd_rel_meth.

    ls_mwd_rel_hdr-orderid = lv_aufnr.
    APPEND ls_mwd_rel_hdr TO lt_mwd_rel_hdr.

    CALL FUNCTION 'BAPI_ALM_ORDER_MAINTAIN'
      TABLES
        it_methods = lt_mwd_rel_meth
        it_header  = lt_mwd_rel_hdr
        return     = lt_mwd_rel_ret.

    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.
  ENDIF.
  gv_status_sys = 'RELEASED'.
ENDIF.

* =================================================================
* 4. REPLACE NAMA BACKGROUND USER (SVC_MAINT / AUTO_EMAIL / BASIS)
* =================================================================
DATA: lv_mekanik_name_hist TYPE string,
      lv_req_name_hist     TYPE string,
      lv_actor_upper       TYPE string,
      lv_real_name         TYPE string,
      lv_clean_qmnam       TYPE string,
      lv_search_pattern    TYPE string,
      lv_word1             TYPE string,
      lv_word2             TYPE string,
      lv_pernr_temp        TYPE p_pernr,
      lv_actor_trim        TYPE string.

" A. Tarik Nama Asli Teknisi dari Master Data
IF gv_pernr IS NOT INITIAL.
  SELECT SINGLE nama_karyawan FROM zuser_maint INTO lv_mekanik_name_hist WHERE nik = gv_pernr.
  IF lv_mekanik_name_hist IS INITIAL.
    lv_pernr_temp = gv_pernr.
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_pernr_temp IMPORTING output = lv_pernr_temp.
    SELECT SINGLE ename FROM pa0001 INTO lv_mekanik_name_hist WHERE pernr = lv_pernr_temp AND endda >= sy-datum AND begda <= sy-datum.
  ENDIF.
ENDIF.

" B. Tarik Nama Asli Requester Full Name (Pelapor Notifikasi)
CLEAR lv_req_name_hist.
IF gv_qmnum IS NOT INITIAL.
  " 1. Cek apakah ERNAM (Creator Notifikasi) adalah NIK user yang terdaftar
  IF lv_qmel_ernam IS NOT INITIAL AND lv_qmel_ernam <> 'SVC_MAINT' AND lv_qmel_ernam <> 'AUTO_EMAIL' AND lv_qmel_ernam <> 'BASIS'.
    SELECT SINGLE nama_karyawan FROM zuser_maint INTO lv_req_name_hist WHERE nik = lv_qmel_ernam.
    IF lv_req_name_hist IS INITIAL.
      lv_pernr_temp = lv_qmel_ernam.
      CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_pernr_temp IMPORTING output = lv_pernr_temp.
      SELECT SINGLE ename FROM pa0001 INTO lv_req_name_hist WHERE pernr = lv_pernr_temp AND endda >= sy-datum AND begda <= sy-datum.
    ENDIF.
  ENDIF.

  " 2. Jika belum ketemu, cek apakah QMNAM adalah angka NIK
  IF lv_req_name_hist IS INITIAL AND lv_qmnam IS NOT INITIAL.
    lv_clean_qmnam = lv_qmnam.
    CONDENSE lv_clean_qmnam.
    IF lv_clean_qmnam CO '0123456789'.
      SELECT SINGLE nama_karyawan FROM zuser_maint INTO lv_req_name_hist WHERE nik = lv_clean_qmnam.
      IF lv_req_name_hist IS INITIAL.
        lv_pernr_temp = lv_clean_qmnam.
        CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_pernr_temp IMPORTING output = lv_pernr_temp.
        SELECT SINGLE ename FROM pa0001 INTO lv_req_name_hist WHERE pernr = lv_pernr_temp AND endda >= sy-datum AND begda <= sy-datum.
      ENDIF.
    ENDIF.
  ENDIF.

  " 3. Jika QMNAM berisi nama terpotong (misal 'Bpk Ragil Ru'), bersihkan sapaan & fuzzy search
  IF lv_req_name_hist IS INITIAL AND lv_qmnam IS NOT INITIAL.
    lv_clean_qmnam = lv_qmnam.
    REPLACE ALL OCCURRENCES OF 'Bpk. '  IN lv_clean_qmnam WITH '' IGNORING CASE.
    REPLACE ALL OCCURRENCES OF 'Bpk '   IN lv_clean_qmnam WITH '' IGNORING CASE.
    REPLACE ALL OCCURRENCES OF 'Bapak ' IN lv_clean_qmnam WITH '' IGNORING CASE.
    REPLACE ALL OCCURRENCES OF 'Ibu '   IN lv_clean_qmnam WITH '' IGNORING CASE.
    REPLACE ALL OCCURRENCES OF 'Pak '   IN lv_clean_qmnam WITH '' IGNORING CASE.
    REPLACE ALL OCCURRENCES OF 'Mas '   IN lv_clean_qmnam WITH '' IGNORING CASE.
    REPLACE ALL OCCURRENCES OF 'Mbak '  IN lv_clean_qmnam WITH '' IGNORING CASE.
    REPLACE ALL OCCURRENCES OF 'Sdr. '  IN lv_clean_qmnam WITH '' IGNORING CASE.
    REPLACE ALL OCCURRENCES OF 'Sdr '   IN lv_clean_qmnam WITH '' IGNORING CASE.
    CONDENSE lv_clean_qmnam.

    IF lv_clean_qmnam IS NOT INITIAL.
      lv_search_pattern = |%{ lv_clean_qmnam }%|.
      SELECT SINGLE nama_karyawan FROM zuser_maint INTO lv_req_name_hist WHERE nama_karyawan LIKE lv_search_pattern.
      IF lv_req_name_hist IS INITIAL.
        SELECT SINGLE ename FROM pa0001 INTO lv_req_name_hist WHERE ename LIKE lv_search_pattern AND endda >= sy-datum AND begda <= sy-datum.
      ENDIF.

      " Jika terpotong di tengah kata kedua (misal 'Ragil Ru'), coba search kata pertama (misal 'Ragil') jika panjang >= 4 huruf
      IF lv_req_name_hist IS INITIAL AND lv_clean_qmnam CS ' '.
        SPLIT lv_clean_qmnam AT ' ' INTO lv_word1 lv_word2.
        IF strlen( lv_word1 ) >= 4.
          lv_search_pattern = |%{ lv_word1 }%|.
          SELECT SINGLE nama_karyawan FROM zuser_maint INTO lv_req_name_hist WHERE nama_karyawan LIKE lv_search_pattern.
          IF lv_req_name_hist IS INITIAL.
            SELECT SINGLE ename FROM pa0001 INTO lv_req_name_hist WHERE ename LIKE lv_search_pattern AND endda >= sy-datum AND begda <= sy-datum.
          ENDIF.
        ENDIF.
      ENDIF.
    ENDIF.
  ENDIF.

  " 4. Fallback jika masih belum ketemu
  IF lv_req_name_hist IS INITIAL.
    IF lv_qmnam IS NOT INITIAL.
      lv_req_name_hist = lv_qmnam.
    ELSE.
      lv_req_name_hist = 'Requester (SAP User)'.
    ENDIF.
  ENDIF.
ENDIF.

" C. Looping Translasi Nama Timeline
LOOP AT gt_history ASSIGNING FIELD-SYMBOL(<fs_hist>).
  " Status 'Reported' khusus milik Requester Notifikasi
  IF <fs_hist>-status = 'Reported'.
    IF lv_req_name_hist IS NOT INITIAL.
      <fs_hist>-actor = lv_req_name_hist.
    ELSE.
      <fs_hist>-actor = 'Requester (SAP User)'.
    ENDIF.
    CONTINUE.
  ENDIF.

  lv_actor_upper = <fs_hist>-actor.
  TRANSLATE lv_actor_upper TO UPPER CASE.

  " 1. Coba cari apakah 'actor' ini adalah NIK asli yg terdaftar di ZUSER_MAINT atau PA0001
  CLEAR lv_real_name.
  SELECT SINGLE nama_karyawan FROM zuser_maint INTO lv_real_name WHERE nik = <fs_hist>-actor.
  IF lv_real_name IS INITIAL.
    lv_actor_trim = <fs_hist>-actor.
    CONDENSE lv_actor_trim.
    IF lv_actor_trim IS NOT INITIAL AND lv_actor_trim CO '0123456789'.
      lv_pernr_temp = lv_actor_trim.
      CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_pernr_temp IMPORTING output = lv_pernr_temp.
      SELECT SINGLE ename FROM pa0001 INTO lv_real_name WHERE pernr = lv_pernr_temp AND endda >= sy-datum AND begda <= sy-datum.
    ENDIF.
  ENDIF.

  IF lv_real_name IS NOT INITIAL.
    " Jika ada di master data, mutlak pakai nama aslinya
    <fs_hist>-actor = lv_real_name.
  ELSE.
    " 2. Jika tidak ada (Berarti ini SVC_MAINT, AUTO_EMAIL, BASIS, atau kosong)
    IF lv_actor_upper = 'SVC_MAINT' OR lv_actor_upper = 'AUTO_EMAIL' OR lv_actor_upper = 'BASIS' OR lv_actor_upper IS INITIAL.

      CASE <fs_hist>-status.
        WHEN 'Created' OR 'Released'.
          " Yang merilis WO pasti Admin
          <fs_hist>-actor = 'Maintenance Admin'.

        WHEN 'Completed'.
          " Penutupan TECO
          <fs_hist>-actor = 'System / Admin'.

        WHEN OTHERS.
          " Status lainnya (In Progress, On Hold, Pending Review) pasti kerjaan Teknisi
          IF lv_mekanik_name_hist IS NOT INITIAL.
            <fs_hist>-actor = lv_mekanik_name_hist.
          ELSEIF gv_pernr IS NOT INITIAL.
            <fs_hist>-actor = |Technician ({ gv_pernr })|.
          ELSE.
            <fs_hist>-actor = 'Field Technician'.
          ENDIF.
      ENDCASE.

    ENDIF.
  ENDIF.
ENDLOOP.

SORT gt_history BY sort_date DESCENDING sort_time DESCENDING.
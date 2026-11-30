* =================================================================
* 1. PROTECT AUTHENTICATION & AUTHORIZATION (MECHANIC ONLY)
* =================================================================
DATA: lv_secure_nik TYPE string,
      lv_role        TYPE string,
      lv_session     TYPE string.

lv_session = runtime->session_id.
cl_bsp_server_side_cookie=>get_server_cookie(
  EXPORTING name = 'AUTH_COOKIE'
            application_name = runtime->application_name
            application_namespace = runtime->application_namespace
            username = space session_id = lv_session
            data_name = 'USER_NIK'
  CHANGING data_value = lv_secure_nik
).

IF lv_secure_nik IS INITIAL.
  request->get_cookie( EXPORTING name = 'PERM_AUTH' IMPORTING value = lv_secure_nik ).
  IF lv_secure_nik IS NOT INITIAL.
    SELECT SINGLE user_role FROM zuser_maint
      INTO @lv_role WHERE nik = @lv_secure_nik.
    IF sy-subrc = 0 AND ( lv_role = 'MEKANIK' OR lv_role = 'Mekanik' ).
      cl_bsp_server_side_cookie=>set_server_cookie(
        EXPORTING name = 'AUTH_COOKIE'
                  application_name = runtime->application_name
                  application_namespace = runtime->application_namespace
                  username = space session_id = lv_session
                  data_name = 'USER_NIK'
                  data_value = lv_secure_nik expiry_time_rel = 86400
      ).
    ELSE.
      CLEAR lv_secure_nik.
    ENDIF.
  ENDIF.
ENDIF.

" Fallback URL param: jika cookie browser mobile hilang, tangkap nik dari URL
IF lv_secure_nik IS INITIAL.
  DATA: lv_url_nik TYPE string.
  lv_url_nik = request->get_form_field( 'nik' ).
  IF lv_url_nik IS NOT INITIAL.
    SELECT SINGLE user_role FROM zuser_maint INTO @lv_role WHERE nik = @lv_url_nik.
    IF sy-subrc = 0 AND ( lv_role = 'MEKANIK' OR lv_role = 'Mekanik' ).
      lv_secure_nik = lv_url_nik.
      cl_bsp_server_side_cookie=>set_server_cookie(
        EXPORTING name                  = 'AUTH_COOKIE'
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

IF lv_secure_nik IS INITIAL. navigation->goto_page( 'login.htm' ). RETURN. ENDIF.

IF lv_role IS INITIAL.
  SELECT SINGLE user_role FROM zuser_maint INTO @lv_role WHERE nik = @lv_secure_nik.
ENDIF.
IF lv_role <> 'MEKANIK' AND lv_role <> 'Mekanik'.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

IF gv_message IS INITIAL.
  gv_message = request->get_form_field( 'msg' ).
ENDIF.

* =================================================================
* 2. READ ACTIVE PLANT AND VALIDATE AGAINST USER'S AUTHORIZED PLANTS
* =================================================================
DATA: lv_active_plant TYPE string,
      lv_auth_plant   TYPE string,
      lt_plants       TYPE TABLE OF string.

SELECT SINGLE auth_plant FROM zuser_maint
  INTO @lv_auth_plant WHERE nik = @lv_secure_nik.
IF sy-subrc = 0 AND lv_auth_plant IS NOT INITIAL.
  REPLACE ALL OCCURRENCES OF ` ` IN lv_auth_plant WITH ``.
  SPLIT lv_auth_plant AT ',' INTO TABLE lt_plants.
ENDIF.

request->get_cookie( EXPORTING name = 'ACTIVE_PLANT'
                     IMPORTING value = lv_active_plant ).

" Validasi: Jika cookie active_plant tidak ada di auth_plant user, paksa ke home plant user!
IF lv_active_plant IS NOT INITIAL AND lt_plants IS NOT INITIAL.
  READ TABLE lt_plants TRANSPORTING NO FIELDS
    WITH KEY table_line = lv_active_plant.
  IF sy-subrc <> 0.
    CLEAR lv_active_plant.
  ENDIF.
ENDIF.

IF lv_active_plant IS INITIAL.
  IF lt_plants IS NOT INITIAL.
    READ TABLE lt_plants INTO lv_active_plant INDEX 1.
  ELSE.
    lv_active_plant = '1000'.
  ENDIF.
ENDIF.

* =================================================================
* 3. IDENTIFY LOGGED-IN MECHANIC UNIT & PIC DIRECTORY
* =================================================================
DATA: lv_my_nama TYPE string, lv_my_unit TYPE string, lv_my_nik TYPE string.
SELECT SINGLE nama_karyawan FROM zuser_maint INTO @lv_my_nama WHERE nik = @lv_secure_nik.
lv_my_nik = lv_secure_nik.
CONDENSE lv_my_nik NO-GAPS.

IF lv_my_nik = '10008976'.
  lv_my_unit = 'MOCKUP'.
ELSEIF lv_my_nik = '10008412' OR lv_my_nik = '10008545'
    OR lv_my_nik = '10008549' OR lv_my_nik = '10008453'
    OR lv_my_nik = '10007777'.
  lv_my_unit = 'FWH'.
ELSEIF lv_active_plant = '1000'.
  IF lv_my_nik = '10000144' OR lv_my_nik = '10004994'.
    lv_my_unit = 'METAL'.
  ELSEIF lv_my_nik = '10000063' OR lv_my_nik = '10000062'.
    lv_my_unit = 'WW'.
  ELSEIF lv_my_nik = '10000126' OR lv_my_nik = '10008894'.
    lv_my_unit = 'PANELING'.
  ELSEIF lv_my_nik = '10000015' OR lv_my_nik = '10000161'.
    lv_my_unit = 'SAWMILL'.
  ELSEIF lv_my_nik = '10000011'.
    lv_my_unit = 'OFFICE'.
  ENDIF.
ELSEIF lv_active_plant = '2000'.
  IF lv_my_nik = '10000144' OR lv_my_nik = '10004994'.
    lv_my_unit = 'METAL'.
  ELSEIF lv_my_nik = '10008123' OR lv_my_nik = '10000414'
      OR lv_my_nik = '10008369' OR lv_my_nik = '10000778'.
    lv_my_unit = 'CASEGOOD'.
  ELSEIF lv_my_nik = '10000541' OR lv_my_nik = '10008311'.
    lv_my_unit = 'CHAIR'.
  ELSEIF lv_my_nik = '10000417' OR lv_my_nik = '10008627'.
    lv_my_unit = 'PAINTING'.
  ELSEIF lv_my_nik = '10000591'.
    lv_my_unit = 'BUILDING'.
  ENDIF.
ENDIF.

DATA: lv_my_unit_lbl TYPE string.
CASE lv_my_unit.
  WHEN 'CASEGOOD'. lv_my_unit_lbl = 'Casegood'.
  WHEN 'CHAIR'.    lv_my_unit_lbl = 'Chair'.
  WHEN 'PAINTING'. lv_my_unit_lbl = 'Painting & Karton'.
  WHEN 'METAL'.    lv_my_unit_lbl = 'Metal'.
  WHEN 'WW'.       lv_my_unit_lbl = 'Woodworking'.
  WHEN 'PANELING'. lv_my_unit_lbl = 'Paneling'.
  WHEN 'SAWMILL'.  lv_my_unit_lbl = 'Sawmill'.
  WHEN 'OFFICE'.   lv_my_unit_lbl = 'Factory Office'.
  WHEN 'BUILDING'. lv_my_unit_lbl = 'Building & Utilities'.
  WHEN 'MOCKUP'.   lv_my_unit_lbl = 'Mockup & General'.
  WHEN 'FWH'.      lv_my_unit_lbl = 'Warehouse (FWH)'.
  WHEN OTHERS.     lv_my_unit_lbl = 'Unit Teknisi'.
ENDCASE.

TYPES: BEGIN OF ty_tek_zu,
         nik           TYPE zuser_maint-nik,
         nama_karyawan TYPE zuser_maint-nama_karyawan,
         sub_endpoint  TYPE string,
         sub_p256dh    TYPE string,
         sub_auth      TYPE string,
       END OF ty_tek_zu.
DATA: lt_tek_zu TYPE TABLE OF ty_tek_zu, ls_tek_zu TYPE ty_tek_zu.

SELECT nik, nama_karyawan, sub_endpoint, sub_p256dh, sub_auth
  FROM zuser_maint WHERE user_role = 'MEKANIK' INTO TABLE @lt_tek_zu.

* =================================================================
* 4. QUERY OPEN POOL NOTIFICATIONS & PROCESS 15-MIN SLA ESCALATION
* =================================================================
TYPES: BEGIN OF ty_notif_pool,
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
       END OF ty_notif_pool.
DATA: lt_raw_pool TYPE TABLE OF ty_notif_pool,
      ls_raw_pool TYPE ty_notif_pool,
      lv_date_lim TYPE dats.

lv_date_lim = sy-datum - 7.

SELECT qmnum, qmtxt, equnr, tplnr, iwerk, priok, qmdat, mzeit, erdat, erzeit, objnr
  FROM viqmel
  INTO TABLE @lt_raw_pool
  WHERE qmart = 'Z1'
    AND aufnr = @space
    AND erdat >= @lv_date_lim
  ORDER BY erdat DESCENDING, erzeit DESCENDING.

" Filter keluar notifikasi yang sudah completed / closed (Status I0072 - NOCO)
IF lt_raw_pool IS NOT INITIAL.
  TYPES: BEGIN OF ty_noco_chk, objnr TYPE j_objnr, END OF ty_noco_chk.
  DATA: lt_noco_chk TYPE TABLE OF ty_noco_chk.

  SELECT objnr FROM jest
    INTO TABLE @lt_noco_chk
    FOR ALL ENTRIES IN @lt_raw_pool
    WHERE objnr = @lt_raw_pool-objnr
      AND ( stat = 'I0072' OR stat = 'I0076' )
      AND inact = @space.

  IF lt_noco_chk IS NOT INITIAL.
    SORT lt_noco_chk BY objnr.
    LOOP AT lt_noco_chk INTO DATA(ls_nc).
      DELETE lt_raw_pool WHERE objnr = ls_nc-objnr.
    ENDLOOP.
  ENDIF.
ENDIF.

CLEAR: gv_pool_html, gv_pool_count.
DATA: lv_items_html   TYPE string,
      lv_pool_plant   TYPE werks_d,
      lv_n_unit       TYPE string,
      lv_n_unit_lbl   TYPE string,
      lv_floc_u       TYPE string,
      lv_n_date       TYPE dats,
      lv_n_time       TYPE uzeit,
      lv_el_sec       TYPE i,
      lv_rem_sec      TYPE i,
      lv_rem_min      TYPE i,
      lv_rem_sec_only TYPE i,
      lv_pic_nik      TYPE zuser_maint-nik,
      lv_pic_nm       TYPE string,
      ls_esc_sub      TYPE ty_tek_zu,
      lv_esc_aufnr    TYPE aufnr,
      lv_esc_wc       TYPE arbpl,
      lv_esc_pln      TYPE ingrp,
      lv_esc_ppsid    TYPE crhd-objid,
      lt_esc_ret      TYPE TABLE OF bapiret2,
      lv_esc_cnt      TYPE i,
      lv_esc_short_txt TYPE string,
      lv_esc_auart     TYPE aufart,
      lv_esc_mekanik   TYPE char10,
      lv_esc_prio      TYPE bapi_alm_order_headers_i-priority,
      ls_chat_esc     TYPE zwo_chat,
      lo_esc_cl       TYPE REF TO if_http_client,
      lv_esc_json     TYPE string,
      lv_esc_cln      TYPE string,
      lv_esc_title    TYPE string,
      lv_esc_body     TYPE string,
      lv_esc_url      TYPE string,
      lv_eq_txt       TYPE eqkt-eqktx,
      lv_invnr_txt    TYPE equi-invnr,
      lv_qmnum_c      TYPE string,
      lv_disp_eq      TYPE string,
      lv_cln_eq       TYPE string,
      lv_is_mine      TYPE abap_bool,
      lv_card_border  TYPE string,
      lv_badge_bg     TYPE string.

LOOP AT lt_raw_pool INTO ls_raw_pool.
  CLEAR: lv_pool_plant, lv_n_unit, lv_n_unit_lbl, lv_floc_u,
         lv_n_date, lv_n_time, lv_el_sec, lv_rem_sec,
         lv_rem_min, lv_rem_sec_only,
         lv_pic_nik, lv_pic_nm, ls_esc_sub,
         lv_esc_aufnr, lv_esc_wc, lv_esc_pln, lv_esc_ppsid,
         lv_esc_short_txt, lv_esc_auart, lv_esc_mekanik, lv_esc_prio,
         lt_esc_ret, ls_chat_esc, lo_esc_cl, lv_esc_json, lv_esc_cln,
         lv_esc_title, lv_esc_body, lv_esc_url,
         lv_eq_txt, lv_invnr_txt, lv_qmnum_c, lv_disp_eq, lv_cln_eq,
         lv_is_mine, lv_card_border, lv_badge_bg.
  " Resolve plant & floc jika initial di viqmel
  DATA: lv_pool_eq_invnr TYPE invnr,
        lv_pool_eq_ktx   TYPE string.
  CLEAR: lv_pool_eq_invnr, lv_pool_eq_ktx.
  IF ls_raw_pool-equnr IS NOT INITIAL.
    SELECT SINGLE tplnr, iwerk, invnr, eqktx FROM v_equi
      INTO ( @ls_raw_pool-tplnr, @ls_raw_pool-iwerk,
             @lv_pool_eq_invnr, @lv_pool_eq_ktx )
      WHERE equnr = @ls_raw_pool-equnr AND datbi = '99991231'.
  ENDIF.

  " Filter plant
  IF ls_raw_pool-iwerk IS NOT INITIAL.
    lv_pool_plant = ls_raw_pool-iwerk.
  ELSEIF ls_raw_pool-tplnr CS '1-'. lv_pool_plant = '1000'.
  ELSEIF ls_raw_pool-tplnr CS '2-'. lv_pool_plant = '2000'.
  ELSE. lv_pool_plant = lv_active_plant.
  ENDIF.

  IF lv_pool_plant <> lv_active_plant.
    CONTINUE.
  ENDIF.

  " Tentukan Unit Kerusakan (Cek Floc + Master Equipment GD035/MOCKUP)
  CONCATENATE ls_raw_pool-tplnr lv_pool_eq_invnr lv_pool_eq_ktx ls_raw_pool-qmtxt
    INTO lv_floc_u SEPARATED BY space.
  TRANSLATE lv_floc_u TO UPPER CASE.

  IF lv_floc_u CS 'MOCKUP' OR lv_floc_u CS 'MOCK UP' OR lv_floc_u CS 'GD035'.
    lv_n_unit = 'MOCKUP'. lv_n_unit_lbl = 'KMI 1 Mockup'.
  ELSEIF lv_floc_u CS 'LOBBY'.
    lv_n_unit = 'LOBBY'. lv_n_unit_lbl = 'KMI 1 Lobby'.
  ELSEIF ( lv_pool_plant = '1000' OR lv_floc_u CS '1-' ) AND lv_floc_u CS 'GENERAL'.
    lv_n_unit = 'GENERAL'. lv_n_unit_lbl = 'KMI 1 General'.
  ELSEIF lv_floc_u CS 'WAREHOUSE' OR lv_floc_u CS 'FWH'.
    lv_n_unit = 'FWH'. lv_n_unit_lbl = 'Finish Good Warehouse (FWH)'.
  ELSEIF lv_pool_plant = '1000' OR lv_floc_u CS '1-'.
    IF lv_floc_u CS 'METAL'.
      lv_n_unit = 'METAL'. lv_n_unit_lbl = 'Metal'.
    ELSEIF lv_floc_u CS 'SAWMILL' OR lv_floc_u CS 'SLICER'.
      lv_n_unit = 'SAWMILL'. lv_n_unit_lbl = 'Sawmill & Slicer'.
    ELSEIF lv_floc_u CS 'PANELING'.
      lv_n_unit = 'PANELING'. lv_n_unit_lbl = 'Paneling'.
    ELSEIF lv_floc_u CS 'OFFICE' OR lv_floc_u CS 'UTILITY'
        OR lv_floc_u CS 'UTILITIES' OR lv_floc_u CS 'FACTORY'.
      lv_n_unit = 'OFFICE'. lv_n_unit_lbl = 'Factory Office & Util'.
    ELSE.
      lv_n_unit = 'WW'. lv_n_unit_lbl = 'Woodworking (WW)'.
    ENDIF.
  ELSEIF lv_pool_plant = '2000' OR lv_floc_u CS '2-'.
    IF lv_floc_u CS 'METAL'.
      lv_n_unit = 'METAL'. lv_n_unit_lbl = 'Section Metal'.
    ELSEIF lv_floc_u CS 'CHAIR'.
      lv_n_unit = 'CHAIR'. lv_n_unit_lbl = 'Chair'.
    ELSEIF lv_floc_u CS 'PAINTING' OR lv_floc_u CS 'FINISHING'
        OR lv_floc_u CS 'CARTON' OR lv_floc_u CS 'KARTON' OR lv_floc_u CS 'PACKING'.
      lv_n_unit = 'PAINTING'. lv_n_unit_lbl = 'Painting & Karton Box'.
    ELSEIF lv_floc_u CS 'BUILDING' OR lv_floc_u CS 'OFFICE'
        OR lv_floc_u CS 'UTILITY' OR lv_floc_u CS 'UTILITIES'
        OR lv_floc_u CS 'GENERAL'.
      lv_n_unit = 'BUILDING'. lv_n_unit_lbl = 'Building & Utilities'.
    ELSE.
      " Rule Mas Deni: 'Wes liyane masuk casegood'
      lv_n_unit = 'CASEGOOD'. lv_n_unit_lbl = 'Casegood & Machining'.
    ENDIF.
  ELSE.
    lv_n_unit = 'GENERAL'. lv_n_unit_lbl = 'General Maintenance'.
  ENDIF.

  " Hitung durasi antrian (detik)
  lv_n_date = ls_raw_pool-erdat. IF lv_n_date IS INITIAL. lv_n_date = ls_raw_pool-qmdat. ENDIF.
  lv_n_time = ls_raw_pool-erzeit. IF lv_n_time IS INITIAL. lv_n_time = ls_raw_pool-mzeit. ENDIF.
  lv_el_sec = ( sy-datum - lv_n_date ) * 86400 + ( sy-uzeit - lv_n_time ).
  IF lv_el_sec < 0. lv_el_sec = 0. ENDIF.
  lv_rem_sec = 900 - lv_el_sec. " 15 Menit = 900 detik

  " Tentukan NIK PIC Unit untuk fallback (100% NIK terikat)
  CLEAR: lv_pic_nik, lv_pic_nm, ls_esc_sub.

  IF lv_n_unit = 'MOCKUP' OR lv_n_unit = 'LOBBY' OR lv_n_unit = 'GENERAL'.
    lv_pic_nik = '10008976'. lv_pic_nm = 'Muhammad Zaky Kamal'.
  ELSEIF lv_n_unit = 'FWH'.
    lv_pic_nik = '10008412'. lv_pic_nm = 'Kelvin Erlangga'.
  ELSEIF lv_pool_plant = '1000'.
    IF lv_n_unit = 'METAL'.
      lv_pic_nik = '10000144'. lv_pic_nm = 'Annas Ardiansyah'.
    ELSEIF lv_n_unit = 'WW'.
      lv_pic_nik = '10000063'. lv_pic_nm = 'Sulianto'.
    ELSEIF lv_n_unit = 'PANELING'.
      lv_pic_nik = '10000126'. lv_pic_nm = 'Rudy Hadi Purnomo'.
    ELSEIF lv_n_unit = 'SAWMILL'.
      lv_pic_nik = '10000015'. lv_pic_nm = 'Moh. Roji'.
    ELSEIF lv_n_unit = 'OFFICE'.
      lv_pic_nik = '10000011'. lv_pic_nm = 'Rudi Antoni'.
    ENDIF.
  ELSEIF lv_pool_plant = '2000'.
    IF lv_n_unit = 'METAL'.
      lv_pic_nik = '10000144'. lv_pic_nm = 'Annas Ardiansyah'.
    ELSEIF lv_n_unit = 'CASEGOOD'.
      lv_pic_nik = '10008123'. lv_pic_nm = 'Fernanda Syafyuda'.
    ELSEIF lv_n_unit = 'CHAIR'.
      lv_pic_nik = '10000541'. lv_pic_nm = 'Slamet Ridwan'.
    ELSEIF lv_n_unit = 'PAINTING'.
      lv_pic_nik = '10000417'. lv_pic_nm = 'Eko Haryo Budi P'.
    ELSEIF lv_n_unit = 'BUILDING'.
      lv_pic_nik = '10000591'. lv_pic_nm = 'Jainul Arifin'.
    ENDIF.
  ENDIF.

  IF lv_pic_nik IS INITIAL.
    READ TABLE lt_tek_zu INTO ls_esc_sub INDEX 1.
    IF sy-subrc = 0.
      lv_pic_nik = ls_esc_sub-nik.
      lv_pic_nm  = ls_esc_sub-nama_karyawan.
    ENDIF.
  ELSE.
    READ TABLE lt_tek_zu INTO ls_esc_sub WITH KEY nik = lv_pic_nik.
  ENDIF.

  " =================================================================
  " KONDISI A: SUDAH LEWAT 15 MENIT -> AUTO-ESKALASI KE PIC UNIT!
  " =================================================================
  IF lv_rem_sec <= 0.
    " Batasi eksekusi per hit (maks 5 order) agar respon super cepat (<1.5s)
    IF lv_esc_cnt < 5.
      IF lv_esc_pln IS INITIAL.
        IF lv_pool_plant = '3000'. lv_esc_pln = '30'.
        ELSEIF lv_pool_plant = '2000'. lv_esc_pln = '20'.
        ELSE. lv_esc_pln = '10'.
        ENDIF.
      ENDIF.

      IF lv_esc_wc IS INITIAL OR NOT ( lv_esc_wc CP 'PMKM*' ).
        IF lv_pool_plant = '1000'. lv_esc_wc = 'PMKM002'.
        ELSEIF lv_pool_plant = '2000'. lv_esc_wc = 'PMKM004'.
        ELSE. lv_esc_wc = 'PMKM006'.
        ENDIF.
      ENDIF.

      lv_esc_short_txt = ls_raw_pool-qmtxt.
      lv_esc_auart     = 'Z001'.
      lv_esc_mekanik   = lv_pic_nik.
      CLEAR lv_esc_prio.

      CALL FUNCTION 'ZFM_CREATE_ORDER_IW34_KELVIN'
        EXPORTING
          iv_notif_no      = ls_raw_pool-qmnum
          iv_equipment     = ls_raw_pool-equnr
          iv_order_type    = lv_esc_auart
          iv_short_text    = lv_esc_short_txt
          iv_plant         = lv_pool_plant
          iv_work_center   = lv_esc_wc
          iv_start_date    = sy-datum
          iv_start_time    = sy-uzeit
          iv_planner_group = lv_esc_pln
          iv_mekanik       = lv_esc_mekanik
          iv_lokasi        = ls_raw_pool-tplnr
          iv_priority      = lv_esc_prio
        IMPORTING
          ev_order_no      = lv_esc_aufnr
        TABLES
          et_return        = lt_esc_ret.

      IF lv_esc_aufnr IS NOT INITIAL AND lv_esc_aufnr(1) <> '%'.
        lv_esc_cnt = lv_esc_cnt + 1.

        ls_chat_esc-mandt     = sy-mandt.
        ls_chat_esc-aufnr     = lv_esc_aufnr.
        ls_chat_esc-timestamp = sy-datum && sy-uzeit.
        ls_chat_esc-sender    = 'SYSTEM'.
        ls_chat_esc-role      = 'SYSTEM'.
        ls_chat_esc-message   =
          |[ESKALASI 15 MENIT] Tidak ada klaim dlm 15 mnt. | &&
          |WO dialihkan ke PIC: { lv_pic_nm } ({ lv_pic_nik }).|.
        MODIFY zwo_chat FROM ls_chat_esc.
        COMMIT WORK.
      ENDIF.
    ENDIF.

    " Notifikasi sudah dieksekusi jadi WO -> jangan tampil di pool antrian
    CONTINUE.
  ENDIF.

  " =================================================================
  " KONDISI B: MASIH DALAM 15 MENIT -> TAMPILKAN DI POOL ANTRIAN!
  " =================================================================
  " Filter: Teknisi hanya boleh melihat antrian unit kerjanya sendiri!
  IF lv_my_nik = '10008976'.
    IF lv_n_unit <> 'MOCKUP' AND lv_n_unit <> 'LOBBY' AND lv_n_unit <> 'GENERAL'.
      CONTINUE.
    ENDIF.
  ELSEIF lv_my_unit IS INITIAL OR lv_my_unit <> lv_n_unit.
    " Guard: Jika teknisi tidak punya unit di plant ini atau unit tiket beda -> SEMBUNYIKAN!
    CONTINUE.
  ENDIF.

  gv_pool_count = gv_pool_count + 1.

  lv_qmnum_c = ls_raw_pool-qmnum. SHIFT lv_qmnum_c LEFT DELETING LEADING '0'.

  IF ls_raw_pool-equnr IS NOT INITIAL.
    SELECT SINGLE invnr FROM equi INTO lv_invnr_txt WHERE equnr = ls_raw_pool-equnr.
    SELECT SINGLE eqktx FROM eqkt INTO lv_eq_txt
      WHERE equnr = ls_raw_pool-equnr AND spras = sy-langu.
  ENDIF.
  IF lv_eq_txt IS INITIAL. lv_eq_txt = ls_raw_pool-qmtxt. ENDIF.

  IF lv_invnr_txt IS NOT INITIAL.
    lv_disp_eq = |{ lv_invnr_txt } - { lv_eq_txt }|.
  ELSE.
    lv_cln_eq = ls_raw_pool-equnr.
    SHIFT lv_cln_eq LEFT DELETING LEADING '0'.
    lv_disp_eq = |{ lv_cln_eq } - { lv_eq_txt }|.
  ENDIF.

  " GEDUNG: notifikasi tanpa equipment, hanya lokasi fungsional
  DATA: lv_pool_gdg       TYPE abap_bool,
        lv_pool_pltxt     TYPE iflotx-pltxt,
        lv_pool_gdg_badge TYPE string,
        lv_pool_sym_lbl   TYPE string.
  CLEAR: lv_pool_gdg, lv_pool_pltxt, lv_pool_gdg_badge.
  lv_pool_sym_lbl = 'Gejala'.
  IF ls_raw_pool-equnr IS INITIAL AND ls_raw_pool-tplnr IS NOT INITIAL.
    lv_pool_gdg = abap_true.
    SELECT SINGLE pltxt FROM iflotx INTO lv_pool_pltxt
      WHERE tplnr = ls_raw_pool-tplnr AND spras = sy-langu.
    IF lv_pool_pltxt IS NOT INITIAL.
      lv_disp_eq = lv_pool_pltxt.
    ELSE.
      lv_disp_eq = ls_raw_pool-tplnr.
    ENDIF.
    REPLACE ALL OCCURRENCES OF `'` IN lv_disp_eq WITH ` `.
    lv_pool_sym_lbl = 'Keluhan'.
    lv_pool_gdg_badge =
      |<span class="px-2.5 py-0.5 rounded-md text-[11px] font-extrabold | &&
      |bg-teal-50 text-teal-700 border border-teal-200">| &&
      |<i class="fas fa-building mr-1"></i>GEDUNG</span>|.
  ENDIF.

  IF lv_my_nik = '10008976'.
    IF lv_n_unit = 'MOCKUP' OR lv_n_unit = 'LOBBY' OR lv_n_unit = 'GENERAL'.
      lv_is_mine = abap_true.
    ENDIF.
  ELSEIF lv_my_unit IS NOT INITIAL AND lv_my_unit = lv_n_unit.
    lv_is_mine = abap_true.
  ENDIF.

  lv_rem_min = lv_rem_sec / 60.
  lv_rem_sec_only = lv_rem_sec MOD 60.

  IF lv_is_mine = abap_true.
    lv_card_border = 'border-amber-300 ring-2 ring-amber-400 bg-amber-50/40'.
    lv_badge_bg    = 'bg-amber-500 text-white animate-pulse'.
  ELSE.
    lv_card_border = 'border-slate-200 bg-white'.
    lv_badge_bg    = 'bg-slate-700 text-white'.
  ENDIF.

  lv_items_html = lv_items_html &&
    |<div class="p-4 sm:p-5 rounded-xl border | &&
    |{ lv_card_border } shadow-sm flex flex-col md:flex-row | &&
    |items-start md:items-center justify-between gap-4 | &&
    |transition-all">| &&
    |  <div class="flex-1">| &&
    |    <div class="flex items-center gap-2 flex-wrap mb-1.5">| &&
    |      <span class="px-2.5 py-0.5 rounded-full text-[10px] | &&
    |font-extrabold uppercase tracking-wider { lv_badge_bg }">| &&
    |        <i class="fas fa-layer-group mr-1"></i>| &&
    | UNIT { lv_n_unit_lbl }| &&
    |      </span>| &&
    |      <span class="px-2.5 py-0.5 rounded-md text-[11px] | &&
    |font-bold bg-blue-50 text-blue-700 border border-blue-200">| &&
    |        Notif #{ lv_qmnum_c }| &&
    |      </span>| &&
    |{ lv_pool_gdg_badge }| &&
    |      <span class="text-xs font-semibold text-slate-400">| &&
    |        <i class="far fa-clock mr-1"></i>| &&
    | { lv_n_date+6(2) }.{ lv_n_date+4(2) }.{ lv_n_date(4) } | &&
    |{ lv_n_time(2) }:{ lv_n_time+2(2) }| &&
    |      </span>| &&
    |    </div>| &&
    |    <h3 class="text-base sm:text-lg font-bold text-slate-800 | &&
    |leading-snug">{ lv_disp_eq }</h3>| &&
    |    <p class="text-xs sm:text-sm text-slate-600 mt-1 font-medium">| &&
    |      <i class="fas fa-exclamation-circle text-rose-500 mr-1"></i>| &&
    | { lv_pool_sym_lbl }: <strong>{ ls_raw_pool-qmtxt }</strong></p>| &&
    |    <div class="flex items-center gap-2 mt-2">| &&
    |      <span class="text-[11px] font-bold text-slate-500">| &&
    |        <i class="fas fa-map-marker-alt text-slate-400 mr-1"></i>| &&
    | { ls_raw_pool-tplnr }| &&
    |      </span>| &&
    |    </div>| &&
    |  </div>| &&
    |  <div class="flex flex-col sm:flex-row items-stretch | &&
    |sm:items-center gap-3 w-full md:w-auto shrink-0 pt-2 | &&
    |md:pt-0 border-t md:border-t-0 border-slate-100">| &&
    |    <div class="text-center md:text-right px-3 py-1.5 | &&
    |bg-rose-50 border border-rose-200 rounded-lg">| &&
    |      <span class="text-[10px] font-bold uppercase | &&
    |tracking-wider text-rose-600 block">SLA Bebas Klaim</span>| &&
    |      <span class="text-xs sm:text-sm font-black text-rose-700 | &&
    |sla-timer" data-rem="{ lv_rem_sec }">| &&
    |        <i class="fas fa-stopwatch mr-1 animate-spin"></i>| &&
    | { lv_rem_min }m { lv_rem_sec_only }s| &&
    |      </span>| &&
    |    </div>| &&
    |    <button type="button" onclick="confirmClaimTask('| &&
    |{ ls_raw_pool-qmnum }', '{ lv_disp_eq }')" | &&
    |      class="px-5 py-2.5 bg-gradient-to-r from-amber-500 | &&
    |to-orange-500 hover:from-amber-600 hover:to-orange-600 | &&
    |text-white font-extrabold text-xs sm:text-sm rounded-lg | &&
    |shadow-sm hover:shadow transition-all flex items-center | &&
    |justify-center gap-2 cursor-pointer active:scale-95">| &&
    |      <i class="fas fa-bolt text-amber-200"></i>| &&
    | Ambil Pekerjaan Ini| &&
    |    </button>| &&
    |  </div>| &&
    |</div>|.
ENDLOOP.

IF gv_pool_count > 0.
  gv_pool_html =
    |<div class="mb-6 p-4 sm:p-6 bg-gradient-to-br | &&
    |from-amber-50/80 via-white to-orange-50/50 border | &&
    |border-amber-200 rounded-2xl shadow-sm">| &&
    |  <div class="flex items-center justify-between mb-4 | &&
    |pb-3 border-b border-amber-100 flex-wrap gap-2">| &&
    |    <div class="flex items-center gap-2.5">| &&
    |      <div class="w-9 h-9 rounded-xl bg-amber-500 | &&
    |text-white flex items-center justify-center font-black | &&
    |text-base shadow-sm">| &&
    |        <i class="fas fa-bolt"></i>| &&
    |      </div>| &&
    |      <div>| &&
    |        <h2 class="text-base sm:text-lg font-black | &&
    |text-slate-800 leading-tight">| &&
    |Antrian Kerusakan Unit Terbuka (Open Pool)</h2>| &&
    |        <p class="text-xs text-slate-500 font-medium">| &&
    |Notifikasi lapor operator yang siap diklaim teknisi unit | &&
    |tanpa perantara admin.</p>| &&
    |      </div>| &&
    |    </div>| &&
    |    <span class="px-3 py-1 bg-amber-100 text-amber-800 | &&
    |text-xs font-black rounded-full border border-amber-200 | &&
    |shadow-2xs">| &&
    |      { gv_pool_count } Tersedia| &&
    |    </span>| &&
    |  </div>| &&
    |  <div class="space-y-3">| &&
    |    { lv_items_html }| &&
    |  </div>| &&
    |</div>|.
ELSE.
  gv_pool_html = ''.
ENDIF.

* =================================================================
* 5. PANGGIL TUGAS MEKANIK
* =================================================================
gv_pernr = lv_secure_nik.
CLEAR gt_tasks[].

IF gv_pernr IS NOT INITIAL.
  CALL FUNCTION 'ZFM_GET_MEKANIK_TASK'
    EXPORTING iv_nik   = gv_pernr
    TABLES    et_tasks = gt_tasks.

  IF lv_active_plant IS NOT INITIAL.
    DELETE gt_tasks WHERE werks <> lv_active_plant.
  ENDIF.
ENDIF.

* =================================================================
* 6. BUILD CANDIDATE LIST FOR HANDOVER (OPER TUGAS)
* =================================================================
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

CLEAR: gv_cand_team, gv_cand_other.

LOOP AT lt_cand_m INTO ls_cand_m.
  IF ls_cand_m-nik = gv_pernr. CONTINUE. ENDIF.

  IF ls_cand_m-auth IS NOT INITIAL AND lv_active_plant IS NOT INITIAL.
    CLEAR lt_c_pl.
    REPLACE ALL OCCURRENCES OF ` ` IN ls_cand_m-auth WITH ``.
    SPLIT ls_cand_m-auth AT ',' INTO TABLE lt_c_pl.
    READ TABLE lt_c_pl TRANSPORTING NO FIELDS
      WITH KEY table_line = lv_active_plant.
    IF sy-subrc <> 0. CONTINUE. ENDIF.
  ENDIF.

  lv_cln_cand_nik = ls_cand_m-nik.
  SHIFT lv_cln_cand_nik LEFT DELETING LEADING '0'.

  " Simple clean candidate display

  " Tentukan Unit Rekan
  DATA: lv_c_unit TYPE string, lv_c_unit_lbl TYPE string.
  CLEAR: lv_c_unit, lv_c_unit_lbl.

  IF ls_cand_m-nik = '10008976'.
    lv_c_unit = 'MOCKUP'. lv_c_unit_lbl = 'Mockup & General'.
  ELSEIF ls_cand_m-nik = '10008412' OR ls_cand_m-nik = '10008545'
      OR ls_cand_m-nik = '10008549' OR ls_cand_m-nik = '10008453'
      OR ls_cand_m-nik = '10007777'.
    lv_c_unit = 'FWH'. lv_c_unit_lbl = 'Warehouse (FWH)'.
  ELSEIF lv_active_plant = '1000'.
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
  ELSEIF lv_active_plant = '2000'.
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

  IF lv_c_unit = lv_my_unit AND lv_my_unit IS NOT INITIAL.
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
    |<optgroup label="⭐ Rekan 1 Unit ({ lv_my_unit_lbl })">| &&
    gv_cand_team && |</optgroup>|.
ENDIF.
IF gv_cand_other IS NOT INITIAL.
  gv_candidate_opts = gv_candidate_opts &&
    |<optgroup label="Teknisi Unit Lain">| &&
    gv_cand_other && |</optgroup>|.
ENDIF.
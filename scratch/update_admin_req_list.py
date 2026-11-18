import os

with open('pages/admin_req_list/oninitialization.abap', 'r', encoding='utf-8') as f:
    content = f.read()

# 1. Add ty_adm_esc to top type definitions
top_types_old = '''TYPES: BEGIN OF ty_equnr_key,
         equnr TYPE equnr,
       END OF ty_equnr_key.'''

top_types_new = '''TYPES: BEGIN OF ty_equnr_key,
         equnr TYPE equnr,
       END OF ty_equnr_key.

TYPES: BEGIN OF ty_adm_esc,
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
       END OF ty_adm_esc.'''

if top_types_old in content and 'ty_adm_esc' not in content:
    content = content.replace(top_types_old, top_types_new)

# 2. Add auto-escalation sweeper right before CLEAR gt_qmel
target_clear = '  CLEAR gt_qmel.'

sweeper_code = '''  " =================================================================
  " FAST AUTO-ESCALATION SWEEPER (>15 MENIT FALLBACK KE PIC UNIT)
  " =================================================================
  DATA: lt_adm_esc      TYPE TABLE OF ty_adm_esc,
        ls_adm_esc      TYPE ty_adm_esc,
        lv_adm_dlim     TYPE dats,
        lv_adm_el_sec   TYPE i,
        lv_adm_n_date   TYPE dats,
        lv_adm_n_time   TYPE uzeit,
        lv_adm_floc_u   TYPE string,
        lv_adm_unit     TYPE string,
        lv_adm_pic_nik  TYPE zuser_maint-nik,
        lv_adm_pic_nm   TYPE string,
        lv_adm_esc_cnt  TYPE i,
        lv_adm_wc       TYPE arbpl,
        lv_adm_pln      TYPE ingrp,
        lv_adm_aufnr    TYPE aufnr,
        lt_adm_ret      TYPE TABLE OF bapiret2,
        ls_adm_chat     TYPE zwo_chat,
        lt_adm_noco     TYPE TABLE OF ty_objnr.

  lv_adm_dlim = sy-datum - 7.
  SELECT qmnum, qmtxt, equnr, tplnr, iwerk, priok, qmdat, mzeit, erdat, erzeit, objnr
    FROM viqmel
    INTO TABLE @lt_adm_esc
    UP TO 20 ROWS
    WHERE qmart = 'Z1'
      AND aufnr = @space
      AND erdat >= @lv_adm_dlim
    ORDER BY erdat ASCENDING, erzeit ASCENDING.

  IF lt_adm_esc IS NOT INITIAL.
    SELECT objnr FROM jest INTO TABLE @lt_adm_noco
      FOR ALL ENTRIES IN @lt_adm_esc
      WHERE objnr = @lt_adm_esc-objnr
        AND ( stat = 'I0072' OR stat = 'I0076' )
        AND inact = @space.
    IF lt_adm_noco IS NOT INITIAL.
      SORT lt_adm_noco BY objnr.
      LOOP AT lt_adm_noco INTO DATA(ls_anc).
        DELETE lt_adm_esc WHERE objnr = ls_anc-objnr.
      ENDLOOP.
    ENDIF.

    LOOP AT lt_adm_esc INTO ls_adm_esc.
      IF lv_adm_esc_cnt >= 5.
        EXIT.
      ENDIF.

      " Resolve plant & floc jika initial
      IF ( ls_adm_esc-tplnr IS INITIAL OR ls_adm_esc-iwerk IS INITIAL ) AND ls_adm_esc-equnr IS NOT INITIAL.
        SELECT SINGLE tplnr, iwerk FROM v_equi
          INTO ( @ls_adm_esc-tplnr, @ls_adm_esc-iwerk )
          WHERE equnr = @ls_adm_esc-equnr AND datbi = '99991231'.
      ENDIF.

      DATA: lv_it_plant TYPE werks_d.
      CLEAR lv_it_plant.
      IF ls_adm_esc-iwerk IS NOT INITIAL.
        lv_it_plant = ls_adm_esc-iwerk.
      ELSEIF ls_adm_esc-tplnr CS '1-'. lv_it_plant = '1000'.
      ELSEIF ls_adm_esc-tplnr CS '2-'. lv_it_plant = '2000'.
      ELSE. lv_it_plant = lv_active_plant.
      ENDIF.

      IF lv_it_plant <> lv_active_plant.
        CONTINUE.
      ENDIF.

      " Hitung durasi antrian (detik)
      lv_adm_n_date = ls_adm_esc-erdat.
      IF lv_adm_n_date IS INITIAL. lv_adm_n_date = ls_adm_esc-qmdat. ENDIF.
      lv_adm_n_time = ls_adm_esc-erzeit.
      IF lv_adm_n_time IS INITIAL. lv_adm_n_time = ls_adm_esc-mzeit. ENDIF.
      lv_adm_el_sec = ( sy-datum - lv_adm_n_date ) * 86400 + ( sy-uzeit - lv_adm_n_time ).
      IF lv_adm_el_sec < 900.
        " Masih dalam 15 menit
        CONTINUE.
      ENDIF.

      " Tentukan Unit Kerusakan
      lv_adm_floc_u = ls_adm_esc-tplnr. TRANSLATE lv_adm_floc_u TO UPPER CASE.
      CLEAR: lv_adm_unit, lv_adm_pic_nik, lv_adm_pic_nm.

      IF lv_adm_floc_u CS 'MOCKUP' OR lv_adm_floc_u CS 'MOCK UP' OR lv_adm_floc_u CS 'GD035'.
        lv_adm_unit = 'MOCKUP'.
      ELSEIF lv_adm_floc_u CS 'LOBBY'.
        lv_adm_unit = 'LOBBY'.
      ELSEIF ( lv_it_plant = '1000' OR lv_adm_floc_u CS '1-' ) AND lv_adm_floc_u CS 'GENERAL'.
        lv_adm_unit = 'GENERAL'.
      ELSEIF lv_adm_floc_u CS 'FWH' OR lv_adm_floc_u CS 'FG WAREHOUSE'
          OR lv_adm_floc_u CS 'GUDANG JADI' OR lv_adm_floc_u CS 'GD. JADI'
          OR lv_adm_floc_u CS 'GD JADI'.
        lv_adm_unit = 'FWH'.
      ELSEIF lv_it_plant = '1000' OR lv_adm_floc_u CS '1-'.
        IF lv_adm_floc_u CS 'METAL'.
          lv_adm_unit = 'METAL'.
        ELSEIF lv_adm_floc_u CS 'SAWMILL' OR lv_adm_floc_u CS 'SLICER'.
          lv_adm_unit = 'SAWMILL'.
        ELSEIF lv_adm_floc_u CS 'PANELING'.
          lv_adm_unit = 'PANELING'.
        ELSEIF lv_adm_floc_u CS 'OFFICE' OR lv_adm_floc_u CS 'UTILITY'
            OR lv_adm_floc_u CS 'UTILITIES' OR lv_adm_floc_u CS 'FACTORY'.
          lv_adm_unit = 'OFFICE'.
        ELSE.
          lv_adm_unit = 'WW'.
        ENDIF.
      ELSEIF lv_it_plant = '2000' OR lv_adm_floc_u CS '2-'.
        IF lv_adm_floc_u CS 'METAL'.
          lv_adm_unit = 'METAL'.
        ELSEIF lv_adm_floc_u CS 'CHAIR'.
          lv_adm_unit = 'CHAIR'.
        ELSEIF lv_adm_floc_u CS 'PAINTING' OR lv_adm_floc_u CS 'FINISHING'
            OR lv_adm_floc_u CS 'CARTON' OR lv_adm_floc_u CS 'KARTON' OR lv_adm_floc_u CS 'PACKING'.
          lv_adm_unit = 'PAINTING'.
        ELSEIF lv_adm_floc_u CS 'BUILDING' OR lv_adm_floc_u CS 'OFFICE'
            OR lv_adm_floc_u CS 'UTILITY' OR lv_adm_floc_u CS 'UTILITIES'
            OR lv_adm_floc_u CS 'GENERAL'.
          lv_adm_unit = 'BUILDING'.
        ELSE.
          lv_adm_unit = 'CASEGOOD'.
        ENDIF.
      ELSE.
        lv_adm_unit = 'GENERAL'.
      ENDIF.

      " Tentukan PIC Unit
      IF lv_adm_unit = 'MOCKUP' OR lv_adm_unit = 'LOBBY' OR lv_adm_unit = 'GENERAL'.
        lv_adm_pic_nik = '10008976'. lv_adm_pic_nm = 'Muhammad Zaky Kamal'.
      ELSEIF lv_adm_unit = 'FWH'.
        lv_adm_pic_nik = '10008412'. lv_adm_pic_nm = 'Kelvin Erlangga'.
      ELSEIF lv_it_plant = '1000'.
        IF lv_adm_unit = 'METAL'.
          lv_adm_pic_nik = '10000144'. lv_adm_pic_nm = 'Annas Ardiansyah'.
        ELSEIF lv_adm_unit = 'WW'.
          lv_adm_pic_nik = '10000063'. lv_adm_pic_nm = 'Sulianto'.
        ELSEIF lv_adm_unit = 'PANELING'.
          lv_adm_pic_nik = '10000126'. lv_adm_pic_nm = 'Rudy Hadi Purnomo'.
        ELSEIF lv_adm_unit = 'SAWMILL'.
          lv_adm_pic_nik = '10000015'. lv_adm_pic_nm = 'Moh. Roji'.
        ELSEIF lv_adm_unit = 'OFFICE'.
          lv_adm_pic_nik = '10000011'. lv_adm_pic_nm = 'Rudi Antoni'.
        ENDIF.
      ELSEIF lv_it_plant = '2000'.
        IF lv_adm_unit = 'METAL'.
          lv_adm_pic_nik = '10000144'. lv_adm_pic_nm = 'Annas Ardiansyah'.
        ELSEIF lv_adm_unit = 'CASEGOOD'.
          lv_adm_pic_nik = '10008123'. lv_adm_pic_nm = 'Fernanda Syafyuda'.
        ELSEIF lv_adm_unit = 'CHAIR'.
          lv_adm_pic_nik = '10000541'. lv_adm_pic_nm = 'Slamet Ridwan'.
        ELSEIF lv_adm_unit = 'PAINTING'.
          lv_adm_pic_nik = '10000417'. lv_adm_pic_nm = 'Eko Haryo Budi P'.
        ELSEIF lv_adm_unit = 'BUILDING'.
          lv_adm_pic_nik = '10000591'. lv_adm_pic_nm = 'Jainul Arifin'.
        ENDIF.
      ENDIF.

      IF lv_adm_pic_nik IS INITIAL.
        CONTINUE.
      ENDIF.

      " Work Center Maintenance & Planner Group
      IF lv_it_plant = '3000'. lv_adm_pln = '30'. lv_adm_wc = 'PMKM006'.
      ELSEIF lv_it_plant = '2000'. lv_adm_pln = '20'. lv_adm_wc = 'PMKM004'.
      ELSE. lv_adm_pln = '10'. lv_adm_wc = 'PMKM002'.
      ENDIF.

      CLEAR: lv_adm_aufnr, lt_adm_ret.
      CALL FUNCTION 'ZFM_CREATE_ORDER_IW34_KELVIN'
        EXPORTING
          iv_notif_no      = ls_adm_esc-qmnum
          iv_equipment     = ls_adm_esc-equnr
          iv_order_type    = 'Z001'
          iv_short_text    = ls_adm_esc-qmtxt
          iv_plant         = lv_it_plant
          iv_work_center   = lv_adm_wc
          iv_start_date    = sy-datum
          iv_start_time    = sy-uzeit
          iv_planner_group = lv_adm_pln
          iv_mekanik       = lv_adm_pic_nik
          iv_lokasi        = ls_adm_esc-tplnr
        IMPORTING
          ev_order_no      = lv_adm_aufnr
        TABLES
          et_return        = lt_adm_ret.

      IF lv_adm_aufnr IS NOT INITIAL AND lv_adm_aufnr(1) <> '%'.
        lv_adm_esc_cnt = lv_adm_esc_cnt + 1.

        ls_adm_chat-mandt     = sy-mandt.
        ls_adm_chat-aufnr     = lv_adm_aufnr.
        ls_adm_chat-timestamp = sy-datum && sy-uzeit.
        ls_adm_chat-sender    = 'SYSTEM'.
        ls_adm_chat-role      = 'SYSTEM'.
        ls_adm_chat-message   =
          |[ESKALASI 15 MENIT] Tidak ada klaim dlm 15 mnt. | &&
          |WO dialihkan ke PIC: { lv_adm_pic_nm } ({ lv_adm_pic_nik }).|.
        MODIFY zwo_chat FROM ls_adm_chat.
        COMMIT WORK.
      ENDIF.
    ENDLOOP.
  ENDIF.

  CLEAR gt_qmel.'''

if target_clear in content and 'FAST AUTO-ESCALATION SWEEPER' not in content:
    content = content.replace(target_clear, sweeper_code)

with open('pages/admin_req_list/oninitialization.abap', 'w', encoding='utf-8') as f:
    f.write(content)

print('Updated admin_req_list oninitialization.abap successfully!')


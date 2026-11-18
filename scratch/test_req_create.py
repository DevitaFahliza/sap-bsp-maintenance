import sys

with open('pages/req_create/oninputprocessing.abap', 'r', encoding='utf-8') as f:
    orig = f.read()

# Prefix before PUSH NOTIFICATION section
split_marker = '    " [AREA PUSH NOTIFICATION KE TIM TEKNISI UNIT & ADMIN]\n    " ===================================================================='
idx = orig.find(split_marker)
if idx == -1:
    print('Split marker not found!')
    sys.exit(1)

prefix = orig[:idx]

new_push_section = """    " [AREA PUSH NOTIFICATION KE TIM TEKNISI UNIT]
    " ====================================================================
    TYPES: BEGIN OF ty_push_user,
             nik           TYPE string,
             nama_karyawan TYPE string,
             user_role     TYPE string,
             sub_endpoint  TYPE string,
             sub_p256dh    TYPE string,
             sub_auth      TYPE string,
             auth_plant    TYPE string,
           END OF ty_push_user.

    DATA: lt_push_users    TYPE TABLE OF ty_push_user,
          ls_push_user     TYPE ty_push_user,
          lo_client        TYPE REF TO if_http_client,
          lv_json_payload  TYPE string,
          lv_notif_clean   TYPE string,
          lv_notif_real_no TYPE qmnum,
          lv_target_url    TYPE string,
          lv_active_plant  TYPE string,
          lt_user_plants   TYPE TABLE OF string,
          lv_is_valid_user TYPE c.

    " 1. Tangkap Active Plant milik si Requester yang sedang mensubmit laporan
    request->get_cookie( EXPORTING name = 'ACTIVE_PLANT' IMPORTING value = lv_active_plant ).
    IF lv_active_plant IS INITIAL. lv_active_plant = '1000'. ENDIF.

    lv_notif_real_no = ls_notif_real-notif_no.
    lv_notif_clean = lv_notif_real_no.
    SHIFT lv_notif_clean LEFT DELETING LEADING '0'.

    " 2. Tentukan Unit Kerusakan dari Functional Location / Equipment
    DATA: lv_floc_u     TYPE string,
          lv_unit_name  TYPE string,
          lv_unit_label TYPE string.

    IF ls_notif_real-funct_loc IS NOT INITIAL.
      lv_floc_u = ls_notif_real-funct_loc.
    ELSEIF ls_notif_real-equipment IS NOT INITIAL.
      SELECT SINGLE tplnr FROM v_equi INTO lv_floc_u
        WHERE equnr = ls_notif_real-equipment AND datbi = '99991231'.
    ELSEIF gv_equnr IS NOT INITIAL.
      SELECT SINGLE tplnr FROM v_equi INTO lv_floc_u
        WHERE invnr = gv_equnr AND datbi = '99991231'.
      IF sy-subrc <> 0.
        DATA: lv_eq_alpha TYPE equnr.
        lv_eq_alpha = gv_equnr.
        CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
          EXPORTING input = lv_eq_alpha IMPORTING output = lv_eq_alpha.
        SELECT SINGLE tplnr FROM v_equi INTO lv_floc_u
          WHERE equnr = lv_eq_alpha AND datbi = '99991231'.
      ENDIF.
    ENDIF.
    TRANSLATE lv_floc_u TO UPPER CASE.

    IF lv_floc_u CS 'MOCKUP' OR lv_floc_u CS 'MOCK UP' OR lv_floc_u CS 'GD035'.
      lv_unit_name = 'MOCKUP'. lv_unit_label = 'KMI 1 Mockup'.
    ELSEIF lv_floc_u CS 'LOBBY'.
      lv_unit_name = 'LOBBY'. lv_unit_label = 'KMI 1 Lobby'.
    ELSEIF ( lv_active_plant = '1000' OR lv_floc_u CS '1-' ) AND lv_floc_u CS 'GENERAL'.
      lv_unit_name = 'GENERAL'. lv_unit_label = 'KMI 1 General'.
    ELSEIF lv_floc_u CS 'WAREHOUSE' OR lv_floc_u CS 'FWH'.
      lv_unit_name = 'FWH'. lv_unit_label = 'Finish Good Warehouse (FWH)'.
    ELSEIF lv_active_plant = '1000' OR lv_floc_u CS '1-'.
      IF lv_floc_u CS 'METAL'.
        lv_unit_name = 'METAL'. lv_unit_label = 'Metal'.
      ELSEIF lv_floc_u CS 'SAWMILL' OR lv_floc_u CS 'SLICER'.
        lv_unit_name = 'SAWMILL'. lv_unit_label = 'Sawmill & Slicer'.
      ELSEIF lv_floc_u CS 'PANELING'.
        lv_unit_name = 'PANELING'. lv_unit_label = 'Paneling'.
      ELSEIF lv_floc_u CS 'OFFICE' OR lv_floc_u CS 'UTILITY'
          OR lv_floc_u CS 'UTILITIES' OR lv_floc_u CS 'FACTORY'.
        lv_unit_name = 'OFFICE'. lv_unit_label = 'Factory Office & Util'.
      ELSE.
        lv_unit_name = 'WW'. lv_unit_label = 'Woodworking (WW)'.
      ENDIF.
    ELSEIF lv_active_plant = '2000' OR lv_floc_u CS '2-'.
      IF lv_floc_u CS 'METAL'.
        lv_unit_name = 'METAL'. lv_unit_label = 'Section Metal'.
      ELSEIF lv_floc_u CS 'CHAIR'.
        lv_unit_name = 'CHAIR'. lv_unit_label = 'Chair'.
      ELSEIF lv_floc_u CS 'PAINTING' OR lv_floc_u CS 'FINISHING'
          OR lv_floc_u CS 'CARTON' OR lv_floc_u CS 'KARTON' OR lv_floc_u CS 'PACKING'.
        lv_unit_name = 'PAINTING'. lv_unit_label = 'Painting & Karton Box'.
      ELSEIF lv_floc_u CS 'BUILDING' OR lv_floc_u CS 'OFFICE'
          OR lv_floc_u CS 'UTILITY' OR lv_floc_u CS 'UTILITIES'
          OR lv_floc_u CS 'GENERAL'.
        lv_unit_name = 'BUILDING'. lv_unit_label = 'Building & Utilities'.
      ELSE.
        " Rule Mas Deni: 'Wes liyane masuk casegood'
        lv_unit_name = 'CASEGOOD'. lv_unit_label = 'Casegood & Machining'.
      ENDIF.
    ELSE.
      lv_unit_name = 'GENERAL'. lv_unit_label = 'General Maintenance'.
    ENDIF.

    " 3. Tarik Mekanik Aktif yang Punya Push Notification Endpoint
    SELECT nik nama_karyawan user_role sub_endpoint sub_p256dh sub_auth auth_plant
      INTO TABLE lt_push_users
      FROM zuser_maint
      WHERE user_role = 'MEKANIK'
        AND sub_endpoint IS NOT INITIAL.

    DATA: lv_p_nik          TYPE string,
          lv_is_unit_member TYPE abap_bool,
          lv_push_title     TYPE string,
          lv_push_body      TYPE string.

    LOOP AT lt_push_users INTO ls_push_user.
      CLEAR: lv_is_valid_user, lt_user_plants, lv_p_nik, lv_is_unit_member.

      lv_p_nik = ls_push_user-nik.
      CONDENSE lv_p_nik NO-GAPS.

      " Filter Plant Hak Akses Mekanik
      IF ls_push_user-auth_plant IS NOT INITIAL.
        REPLACE ALL OCCURRENCES OF ` ` IN ls_push_user-auth_plant WITH ``.
        SPLIT ls_push_user-auth_plant AT ',' INTO TABLE lt_user_plants.
        READ TABLE lt_user_plants TRANSPORTING NO FIELDS
          WITH KEY table_line = lv_active_plant.
        IF sy-subrc = 0.
          lv_is_valid_user = 'X'.
        ENDIF.
      ELSE.
        lv_is_valid_user = 'X'.
      ENDIF.

      IF lv_is_valid_user <> 'X'.
        CONTINUE.
      ENDIF.

      " Filter Anggota Unit Kerusakan (Sesuai Matriks Resmi Tim Maintenance)
      IF lv_unit_name = 'FWH'.
        IF lv_p_nik = '10008412' OR lv_p_nik = '10008545'
            OR lv_p_nik = '10008549' OR lv_p_nik = '10008453'
            OR lv_p_nik = '10007777'.
          lv_is_unit_member = abap_true.
        ENDIF.
      ELSEIF lv_unit_name = 'MOCKUP' OR lv_unit_name = 'LOBBY'
          OR ( lv_active_plant = '1000' AND lv_unit_name = 'GENERAL' ).
        IF lv_p_nik = '10008976'.
          lv_is_unit_member = abap_true.
        ENDIF.
      ELSEIF lv_unit_name = 'METAL'.
        " Section Metal melayani Plant 1000 dan Plant 2000
        IF lv_p_nik = '10000144' OR lv_p_nik = '10004994'.
          lv_is_unit_member = abap_true.
        ENDIF.
      ELSEIF lv_active_plant = '1000'.
        IF lv_unit_name = 'WW'.
          IF lv_p_nik = '10000063' OR lv_p_nik = '10000062'.
            lv_is_unit_member = abap_true.
          ENDIF.
        ELSEIF lv_unit_name = 'PANELING'.
          IF lv_p_nik = '10000126' OR lv_p_nik = '10008894'.
            lv_is_unit_member = abap_true.
          ENDIF.
        ELSEIF lv_unit_name = 'SAWMILL'.
          IF lv_p_nik = '10000015' OR lv_p_nik = '10000161'.
            lv_is_unit_member = abap_true.
          ENDIF.
        ELSEIF lv_unit_name = 'OFFICE'.
          IF lv_p_nik = '10000011' OR lv_p_nik = '10000015'
              OR lv_p_nik = '10000161'.
            lv_is_unit_member = abap_true.
          ENDIF.
        ENDIF.
      ELSEIF lv_active_plant = '2000'.
        IF lv_unit_name = 'CASEGOOD'.
          IF lv_p_nik = '10008123' OR lv_p_nik = '10000414'
              OR lv_p_nik = '10008369' OR lv_p_nik = '10000778'.
            lv_is_unit_member = abap_true.
          ENDIF.
        ELSEIF lv_unit_name = 'CHAIR'.
          IF lv_p_nik = '10000541' OR lv_p_nik = '10008311'.
            lv_is_unit_member = abap_true.
          ENDIF.
        ELSEIF lv_unit_name = 'PAINTING'.
          IF lv_p_nik = '10000417' OR lv_p_nik = '10008627'.
            lv_is_unit_member = abap_true.
          ENDIF.
        ELSEIF lv_unit_name = 'BUILDING'.
          IF lv_p_nik = '10000591'.
            lv_is_unit_member = abap_true.
          ENDIF.
        ENDIF.
      ENDIF.

      IF lv_is_unit_member = abap_false.
        CONTINUE.
      ENDIF.

      " 4. Tembak Push Notification ke Teknisi Unit Terpilih
      IF ls_push_user-sub_endpoint IS NOT INITIAL.
        CLEAR: lv_push_title, lv_push_body.
        CONCATENATE
          'https://fiori-maintenance.kayumebel.net/sap'
          '(bD1lbiZjPTMwMA==)/bc/bsp/sap/z_maint_app/'
          'mekanik_task_list.htm' INTO lv_target_url.
        lv_push_title = |⚠️ Kerusakan Unit { lv_unit_label }!|.
        lv_push_body  =
          |Notif #{ lv_notif_clean }: { gv_judul }. Segera ambil pekerjaan ini!|.

        CLEAR lv_json_payload.
        CONCATENATE
          `{`
          `"endpoint":"` ls_push_user-sub_endpoint `",`
          `"p256dh":"` ls_push_user-sub_p256dh `",`
          `"auth":"` ls_push_user-sub_auth `",`
          `"title":"` lv_push_title `",`
          `"body":"` lv_push_body `",`
          `"url":"` lv_target_url `"`
          `}` INTO lv_json_payload.

        CALL METHOD cl_http_client=>create_by_url
          EXPORTING
            url                = 'http://192.168.254.167:3000/kirim-notif'
          IMPORTING
            client             = lo_client
          EXCEPTIONS
            argument_not_found = 1
            plugin_not_active  = 2
            internal_error     = 3
            OTHERS             = 4.

        IF sy-subrc = 0 AND lo_client IS BOUND.
          lo_client->request->set_method( 'POST' ).
          lo_client->request->set_content_type( 'application/json' ).
          lo_client->request->set_cdata( lv_json_payload ).

          CALL METHOD lo_client->send
            EXPORTING
              timeout                    = 2
            EXCEPTIONS
              http_communication_failure = 1
              http_invalid_state         = 2
              http_processing_failed     = 3
              http_invalid_timeout       = 4
              OTHERS                     = 5.

          IF sy-subrc = 0.
            CALL METHOD lo_client->receive
              EXCEPTIONS
                http_communication_failure = 1
                http_invalid_state         = 2
                http_processing_failed     = 3
                OTHERS                     = 4.
          ENDIF.

          lo_client->close( ).
        ENDIF.
      ENDIF.
    ENDLOOP.
    " ====================================================================

    CONCATENATE 'BERHASIL! Laporan kerusakan telah dikirim'
                ' ke Tim Teknisi Unit dan terbit di Antrian.'
           INTO gv_message SEPARATED BY space.

    CLEAR: gv_equnr, gv_eqktx, gv_judul, gv_detail, gv_priority.
  ENDIF.

ENDIF.
"""

full_content = prefix + new_push_section
with open('scratch/new_req_create.abap', 'w', encoding='utf-8') as f:
    f.write(full_content)

print('Generated scratch/new_req_create.abap successfully!')

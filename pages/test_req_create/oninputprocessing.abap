DATA: lv_event        TYPE string,
      lv_equipment    TYPE string,
      lv_short_txt    TYPE string,
      lv_long_txt     TYPE string,
      lv_priority     TYPE string,
      lv_nik          TYPE string,
      lv_session_ip   TYPE string, " <--- Untuk ambil cookie
      lv_equnr_sap    TYPE equnr,
      lv_reporter_nm  TYPE string,
      lv_pernr        TYPE p_pernr,
      lv_rep_char     TYPE char12. " <--- Obat Anti-Crash (Max 12 Char)

" Variabel Tambahan Untuk Foto
DATA: lv_photo_1 TYPE string,
      lv_photo_2 TYPE string,
      ls_photo   TYPE zwo_photo,
      lv_ts      TYPE string.

" 1. Tangkap Inputan User
DATA: lv_kat_lapor TYPE string,
      lv_funct_loc TYPE tplnr,
      lv_nama_fas  TYPE string.

lv_event     = request->get_form_field( 'OnInputProcessing' ).
lv_equipment = request->get_form_field( 'equipment' ).
lv_short_txt = request->get_form_field( 'short_text' ).
lv_long_txt  = request->get_form_field( 'long_text' ).
lv_priority  = request->get_form_field( 'priority' ).
lv_kat_lapor = request->get_form_field( 'kategori_lapor' ).
lv_funct_loc = request->get_form_field( 'funct_loc' ).
lv_nama_fas  = request->get_form_field( 'nama_fasilitas' ).

" Tangkap Foto Base64
lv_photo_1   = request->get_form_field( 'wo_photo_1' ).
lv_photo_2   = request->get_form_field( 'wo_photo_2' ).

" 2. AMBIL NIK DARI COOKIE
lv_session_ip = runtime->session_id.
cl_bsp_server_side_cookie=>get_server_cookie(
  EXPORTING
    name                  = 'AUTH_COOKIE'
    application_name      = runtime->application_name
    application_namespace = runtime->application_namespace
    username              = space
    session_id            = lv_session_ip
    data_name             = 'USER_NIK'
  CHANGING
    data_value            = lv_nik
).

" Simpan inputan ke global variable agar tidak hilang saat reload halaman
gv_equnr     = lv_equipment.
gv_judul     = lv_short_txt.
gv_detail    = lv_long_txt.
gv_priority  = lv_priority.

" =========================================================================
" EVENT 1: CEK NAMA EQUIPMENT DARI HASIL SCAN
" =========================================================================
IF lv_event = 'cek_equipment' AND lv_equipment IS NOT INITIAL.

  SELECT SINGLE equnr FROM equi INTO lv_equnr_sap WHERE invnr = lv_equipment.
  IF sy-subrc <> 0.
    lv_equnr_sap = lv_equipment.
  ENDIF.

  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING input  = lv_equnr_sap
    IMPORTING output = lv_equnr_sap.

  SELECT SINGLE eqktx FROM eqkt INTO gv_eqktx
    WHERE equnr = lv_equnr_sap AND spras = sy-langu.

  IF sy-subrc <> 0.
    gv_eqktx = 'Data Mesin / Inventory Tidak Terdaftar'.
  ENDIF.

" =========================================================================
" EVENT 2: JIKA TOMBOL SUBMIT DITEKAN (CREATE NOTIFIKASI)
" =========================================================================
ELSEIF lv_event = 'submit_notif' AND lv_short_txt IS NOT INITIAL AND ( lv_equipment IS NOT INITIAL OR lv_funct_loc IS NOT INITIAL ).

  DATA: ls_notif_header TYPE bapi2080_nothdri,
        ls_notif_export TYPE bapi2080_nothdre,
        lt_longtext     TYPE TABLE OF bapi2080_notfulltxti,
        ls_longtext     TYPE bapi2080_notfulltxti,
        lt_return       TYPE TABLE OF bapiret2,
        ls_return       TYPE bapiret2.

  " --- TERJEMAHKAN NIK MENJADI NAMA ---
  lv_pernr = lv_nik.
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING input  = lv_pernr
    IMPORTING output = lv_pernr.

  SELECT SINGLE ename FROM pa0001 INTO lv_reporter_nm
    WHERE pernr = lv_pernr
      AND endda >= sy-datum
      AND begda <= sy-datum.

  IF sy-subrc = 0 AND lv_reporter_nm IS NOT INITIAL.
    lv_rep_char = lv_reporter_nm.
    ls_notif_header-reportedby = lv_rep_char.
  ELSE.
    lv_rep_char = lv_nik.
    ls_notif_header-reportedby = lv_rep_char.
  ENDIF.

  " --- TRANSLATE INVENTORY KE EQUIPMENT ID ---
  SELECT SINGLE equnr FROM equi INTO lv_equnr_sap WHERE invnr = lv_equipment.
  IF sy-subrc = 0.
    lv_equipment = lv_equnr_sap.
  ENDIF.

  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING input  = lv_equipment
    IMPORTING output = lv_equipment.

  " --- MAPPING DATA HEADER ---
  " --- MAPPING DATA HEADER (MESIN vs GEDUNG) ---
  IF lv_kat_lapor = 'GEDUNG'.
    ls_notif_header-funct_loc  = lv_funct_loc.
    ls_notif_header-equipment  = space.
    IF lv_nama_fas IS NOT INITIAL.
      ls_notif_header-short_text = |{ lv_nama_fas }: { lv_short_txt }|.
    ELSE.
      ls_notif_header-short_text = lv_short_txt.
    ENDIF.
  ELSE.
    ls_notif_header-equipment  = lv_equipment.
    ls_notif_header-short_text = lv_short_txt.
  ENDIF.
  ls_notif_header-priority   = lv_priority.

  " --- MAPPING DATA LONGTEXT ---
  IF lv_long_txt IS NOT INITIAL.
    CLEAR ls_longtext.
    ls_longtext-objtype    = 'QMEL'.
    ls_longtext-format_col = '*'.
    ls_longtext-text_line  = |Gejala Detail: { lv_long_txt }|.
    APPEND ls_longtext TO lt_longtext.
  ENDIF.

  " --- PANGGIL BAPI SAKTI ---
  CALL FUNCTION 'BAPI_ALM_NOTIF_CREATE'
    EXPORTING
      notif_type         = 'Z1'
      notifheader        = ls_notif_header
    IMPORTING
      notifheader_export = ls_notif_export
    TABLES
      longtexts          = lt_longtext
      return             = lt_return.

  " 4. Cek Error
  LOOP AT lt_return INTO ls_return WHERE type = 'E' OR type = 'A'.
    gv_message = |GAGAL! Pesan SAP: { ls_return-message }|.
    EXIT.
  ENDLOOP.

  " 5. Commit Jika Sukses & Eksekusi Simpan Foto + Push Notification
  IF gv_message IS INITIAL.

    DATA: ls_notif_real TYPE bapi2080_nothdre.

    CALL FUNCTION 'BAPI_ALM_NOTIF_SAVE'
      EXPORTING
        number      = ls_notif_export-notif_no
      IMPORTING
        notifheader = ls_notif_real.

    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
      EXPORTING
        wait = 'X'.

    " ====================================================================
    " [AREA SIMPAN FOTO KE ZWO_PHOTO]
    " Karena WO belum ter-create, kita akan pakai ID Notifikasi (QMNUM)
    " dan menyimpannya di field AUFNR. Field RSPOS diisi '0000'.
    " ====================================================================
    lv_ts = sy-datum && sy-uzeit.

    IF lv_photo_1 IS NOT INITIAL.
      CLEAR ls_photo.
      ls_photo-mandt      = sy-mandt.
      ls_photo-aufnr      = ls_notif_real-notif_no. " Menyimpan Nomor Notifikasi ke field Order
      ls_photo-rspos      = '0000'. " Hardcode karena notifikasi belum punya item
      ls_photo-photo_id   = '01'.
      ls_photo-timestamp  = lv_ts.
      ls_photo-uploader   = gv_pernr.
      ls_photo-photo_b64  = lv_photo_1.
      MODIFY zwo_photo FROM ls_photo.
    ENDIF.

    IF lv_photo_2 IS NOT INITIAL.
      CLEAR ls_photo.
      ls_photo-mandt      = sy-mandt.
      ls_photo-aufnr      = ls_notif_real-notif_no.
      ls_photo-rspos      = '0000'.
      ls_photo-photo_id   = '02'.
      ls_photo-timestamp  = lv_ts.
      ls_photo-uploader   = gv_pernr.
      ls_photo-photo_b64  = lv_photo_2.
      MODIFY zwo_photo FROM ls_photo.
    ENDIF.

    " ====================================================================
    " [AREA PUSH NOTIFICATION KE TIM TEKNISI UNIT]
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
    IF lv_active_plant IS INITIAL.
      lv_active_plant = '1000'.
    ENDIF.

    lv_notif_real_no = ls_notif_real-notif_no.
    lv_notif_clean = lv_notif_real_no.
    SHIFT lv_notif_clean LEFT DELETING LEADING '0'.

    " 2. Tentukan Unit Kerusakan dari Functional Location / Equipment
    DATA: lv_floc_u     TYPE string,
          lv_unit_name  TYPE string,
          lv_unit_label TYPE string.

    DATA: lv_rc_eq_invnr TYPE invnr,
          lv_rc_eq_ktx   TYPE string,
          lv_rc_equnr    TYPE equnr.
    CLEAR: lv_rc_eq_invnr, lv_rc_eq_ktx, lv_rc_equnr.

    IF ls_notif_real-equipment IS NOT INITIAL.
      lv_rc_equnr = ls_notif_real-equipment.
    ELSEIF gv_equnr IS NOT INITIAL.
      lv_rc_equnr = gv_equnr.
      CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
        EXPORTING input = lv_rc_equnr IMPORTING output = lv_rc_equnr.
    ENDIF.

    IF lv_rc_equnr IS NOT INITIAL.
      SELECT SINGLE tplnr invnr eqktx FROM v_equi
        INTO (lv_floc_u, lv_rc_eq_invnr, lv_rc_eq_ktx)
        WHERE ( equnr = lv_rc_equnr OR invnr = gv_equnr )
          AND datbi = '99991231'.
    ENDIF.

    CONCATENATE ls_notif_real-funct_loc lv_floc_u lv_rc_eq_invnr
                lv_rc_eq_ktx gv_equnr lv_short_txt
      INTO lv_floc_u SEPARATED BY space.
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
        AND sub_endpoint <> space.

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

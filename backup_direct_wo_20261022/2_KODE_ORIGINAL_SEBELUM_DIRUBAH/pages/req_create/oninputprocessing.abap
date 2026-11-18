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
lv_event     = request->get_form_field( 'OnInputProcessing' ).
lv_equipment = request->get_form_field( 'equipment' ).
lv_short_txt = request->get_form_field( 'short_text' ).
lv_long_txt  = request->get_form_field( 'long_text' ).
lv_priority  = request->get_form_field( 'priority' ).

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
ELSEIF lv_event = 'submit_notif' AND lv_equipment IS NOT INITIAL AND lv_short_txt IS NOT INITIAL.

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
  ls_notif_header-equipment  = lv_equipment.
  ls_notif_header-short_text = lv_short_txt.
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
    " [AREA PUSH NOTIFICATION KE TIM ADMIN (DIFILTER BERDASARKAN PLANT)]
    " ====================================================================
    TYPES: BEGIN OF ty_push_user,
             nik          TYPE string,
             sub_endpoint TYPE string,
             sub_p256dh   TYPE string,
             sub_auth     TYPE string,
             auth_plant   TYPE string,
           END OF ty_push_user.

    DATA: lt_push_users    TYPE TABLE OF ty_push_user,
          ls_push_user     TYPE ty_push_user,
          lo_client        TYPE REF TO if_http_client,
          lv_json_payload  TYPE string,
          lv_notif_clean   TYPE string,
          lv_notif_real_no TYPE qmnum,
          lv_target_url    TYPE string,
          lv_active_plant  TYPE string,
          lt_admin_plants  TYPE TABLE OF string,
          lv_admin_plant   TYPE string,
          lv_is_valid_admin TYPE c.

    " 1. Tangkap Active Plant milik si Requester yang sedang mensubmit laporan
    request->get_cookie( EXPORTING name = 'ACTIVE_PLANT' IMPORTING value = lv_active_plant ).

    lv_notif_real_no = ls_notif_real-notif_no.
    lv_notif_clean = lv_notif_real_no.
    SHIFT lv_notif_clean LEFT DELETING LEADING '0'.

    lv_target_url = |https://fiori-maintenance.kayumebel.net/sap(bD1lbiZjPTMwMA==)/bc/bsp/sap/z_maint_app/admin_req_detail.htm?notif={ lv_notif_real_no }|.

    " 2. Tarik semua data Administrator
    SELECT nik sub_endpoint sub_p256dh sub_auth auth_plant
      INTO TABLE lt_push_users
      FROM zuser_maint
      WHERE user_role = 'ADMINISTRATOR'.

    LOOP AT lt_push_users INTO ls_push_user.
      CLEAR: lv_is_valid_admin, lt_admin_plants.

      " 3. Filter ketat: Pastikan admin ini memiliki auth_plant yang sama dengan Active Plant Requester
      IF ls_push_user-auth_plant IS NOT INITIAL AND lv_active_plant IS NOT INITIAL.
        REPLACE ALL OCCURRENCES OF ` ` IN ls_push_user-auth_plant WITH ``.
        SPLIT ls_push_user-auth_plant AT ',' INTO TABLE lt_admin_plants.

        READ TABLE lt_admin_plants TRANSPORTING NO FIELDS WITH KEY table_line = lv_active_plant.
        IF sy-subrc = 0.
          lv_is_valid_admin = 'X'.
        ENDIF.
      ENDIF.

      " 4. Jika valid (punya irisan plant) DAN pernah mendaftar notif (punya endpoint) -> TEMBAK!
      IF lv_is_valid_admin = 'X' AND ls_push_user-sub_endpoint IS NOT INITIAL.
        CLEAR lv_json_payload.
        CONCATENATE
          `{`
          `"endpoint":"` ls_push_user-sub_endpoint `",`
          `"p256dh":"` ls_push_user-sub_p256dh `",`
          `"auth":"` ls_push_user-sub_auth `",`
          `"title":"Laporan Kerusakan Baru!",`
          `"body":"Notif ` lv_notif_clean ` masuk dari ` lv_reporter_nm `. Segera proses menjadi Work Order.",`
          `"url":"` lv_target_url `"`
          `}` INTO lv_json_payload.

        CALL METHOD cl_http_client=>create_by_url
          EXPORTING
            url                = 'http://192.168.254.167:3000/kirim-notif'
          IMPORTING
            client             = lo_client.

        IF lo_client IS BOUND.
          lo_client->request->set_method( 'POST' ).
          lo_client->request->set_content_type( 'application/json' ).
          lo_client->request->set_cdata( lv_json_payload ).

          lo_client->send( ).
          lo_client->receive( ).
          lo_client->close( ).
        ENDIF.
      ENDIF.
    ENDLOOP.
    " ====================================================================

    gv_message = 'BERHASIL! Laporan kerusakan dan Foto Bukti telah terkirim ke Admin.'.

    CLEAR: gv_equnr, gv_eqktx, gv_judul, gv_detail, gv_priority.
  ENDIF.

ENDIF.
DATA: lv_secure_nik TYPE string,
      lv_session    TYPE string,
      lv_endpoint   TYPE string,
      lv_p256dh     TYPE string,
      lv_auth       TYPE string.

" 1. Cek NIK Mekanik yang sedang login dari Cookie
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

" 2. Tangkap parameter yang dikirim via Fetch API dari Javascript
lv_endpoint = request->get_form_field( 'endpoint' ).
lv_p256dh   = request->get_form_field( 'p256dh' ).
lv_auth     = request->get_form_field( 'auth' ).

" 3. Update tabel ZUSER_MAINT jika data lengkap
IF lv_secure_nik IS NOT INITIAL AND lv_endpoint IS NOT INITIAL.
  " Bersihkan endpoint dari user lain jika device ini pernah digunakan user lain
  UPDATE zuser_maint
    SET sub_endpoint = space
        sub_p256dh   = space
        sub_auth     = space
    WHERE sub_endpoint = lv_endpoint
      AND nik <> lv_secure_nik.

  " Ikat endpoint ke user yang sedang aktif
  UPDATE zuser_maint
    SET sub_endpoint = lv_endpoint
        sub_p256dh   = lv_p256dh
        sub_auth     = lv_auth
    WHERE nik = lv_secure_nik.

  COMMIT WORK.
ENDIF.

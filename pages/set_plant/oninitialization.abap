DATA: lv_plant   TYPE string,
      lv_session TYPE string.

" Tangkap payload dari FormData JS
lv_plant   = request->get_form_field( 'plant_id' ).
lv_session = runtime->session_id.

IF lv_plant IS NOT INITIAL.
  " Simpan plant yang dipilih ke Server Cookie
  cl_bsp_server_side_cookie=>set_server_cookie(
    EXPORTING
      name                  = 'AUTH_COOKIE'
      application_name      = runtime->application_name
      application_namespace = runtime->application_namespace
      username              = space
      session_id            = lv_session
      data_name             = 'ACTIVE_PLANT'
      data_value            = lv_plant
      expiry_time_rel       = 86400 " Waktu kedaluwarsa cookie (1 hari)
  ).
ENDIF.
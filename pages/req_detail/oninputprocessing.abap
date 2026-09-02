DATA: lv_event    TYPE string,
      lv_chat_msg TYPE string.

lv_event    = request->get_form_field( 'OnInputProcessing' ).
lv_chat_msg = request->get_form_field( 'chat_msg' ).

IF lv_chat_msg IS NOT INITIAL AND lv_event IS INITIAL.
  lv_event = 'send_chat'.
ENDIF.

IF lv_event = 'send_chat'.
  DATA: ls_new_chat     TYPE zwo_chat,
        lv_nik_req      TYPE string,
        lv_nama_req     TYPE string,
        lv_qmnum_db     TYPE qmnum,
        lv_json_payload TYPE string,
        lv_notif_clean  TYPE string,
        lv_safe_msg     TYPE string,
        lo_client       TYPE REF TO if_http_client.

  " Ambil Nomor Notifikasi dari hidden field
  lv_qmnum_db = request->get_form_field( 'qmnum' ).
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING input  = lv_qmnum_db
    IMPORTING output = lv_qmnum_db.

  " Ambil NIK User/Requester yang sedang login dari Cookie
  cl_bsp_server_side_cookie=>get_server_cookie(
    EXPORTING
      name                  = 'AUTH_COOKIE'
      application_name      = runtime->application_name
      application_namespace = runtime->application_namespace
      username              = space
      session_id            = runtime->session_id
      data_name             = 'USER_NIK'
    CHANGING
      data_value            = lv_nik_req
  ).

  SELECT SINGLE nama_karyawan FROM zuser_maint INTO lv_nama_req WHERE nik = lv_nik_req.

  " Masukkan ke tabel ZWO_CHAT (menggunakan nomor notifikasi sebagai relasi)
  ls_new_chat-mandt     = sy-mandt.
  ls_new_chat-aufnr     = lv_qmnum_db.
  ls_new_chat-timestamp = sy-datum && sy-uzeit.
  ls_new_chat-sender    = lv_nama_req.
  ls_new_chat-role      = 'REQUESTER'.
  ls_new_chat-message   = lv_chat_msg.

  INSERT zwo_chat FROM ls_new_chat.
  COMMIT WORK AND WAIT.

  " =================================================================
  " OPTIONAL: PUSH NOTIFICATION KE PARA ADMIN BISA DITAMBAHKAN DI SINI
  " Dengan melooping zuser_maint WHERE user_role = 'ADMINISTRATOR'
  " =================================================================

  " REFRESH HALAMAN KE TIKET YANG SAMA
  lv_notif_clean = lv_qmnum_db.
  SHIFT lv_notif_clean LEFT DELETING LEADING '0'.

  navigation->set_parameter( name = 'qmnum' value = lv_notif_clean ).
  navigation->goto_page( 'req_detail.htm' ).
  RETURN.
ENDIF.
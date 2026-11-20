DATA: lv_event TYPE string,
      lv_aufnr TYPE aufnr,
      lv_chat_msg TYPE string.

lv_event = request->get_form_field( 'OnInputProcessing' ).
lv_aufnr = request->get_form_field( 'aufnr' ).
lv_chat_msg = request->get_form_field( 'chat_msg' ).

" Tangani aksi Enter pada input text form chat
IF lv_chat_msg IS NOT INITIAL AND lv_event IS INITIAL.
  lv_event = 'send_chat'.
ENDIF.

" --- PROSES TECO WO ---
IF lv_event = 'teco_wo_req' AND lv_aufnr IS NOT INITIAL.

  DATA: lt_methods   TYPE TABLE OF bapi_alm_order_method,
        ls_method    TYPE bapi_alm_order_method,
        lt_header    TYPE TABLE OF bapi_alm_order_headers_i,
        ls_header    TYPE bapi_alm_order_headers_i,
        lt_header_up TYPE TABLE OF bapi_alm_order_headers_up,
        ls_header_up TYPE bapi_alm_order_headers_up,
        lt_return    TYPE TABLE OF bapiret2,
        ls_return    TYPE bapiret2.

  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING input  = lv_aufnr
    IMPORTING output = lv_aufnr.

  CLEAR ls_header.
  ls_header-orderid     = lv_aufnr.
  ls_header-finish_date = sy-datum.
  ls_header-basic_fin   = sy-uzeit.
  APPEND ls_header TO lt_header.

  CLEAR ls_header_up.
  ls_header_up-finish_date = 'X'.
  ls_header_up-basic_fin   = 'X'.
  APPEND ls_header_up TO lt_header_up.

  CLEAR ls_method.
  ls_method-refnumber  = '000001'.
  ls_method-objecttype = 'HEADER'.
  ls_method-method     = 'CHANGE'.
  ls_method-objectkey  = lv_aufnr.
  APPEND ls_method TO lt_methods.

  CLEAR ls_method.
  ls_method-refnumber  = '000001'.
  ls_method-objecttype = 'HEADER'.
  ls_method-method     = 'TECHNICALCOMPLETE'.
  ls_method-objectkey  = lv_aufnr.
  APPEND ls_method TO lt_methods.

  CLEAR ls_method.
  ls_method-refnumber  = '000001'.
  ls_method-objecttype = ''.
  ls_method-method     = 'SAVE'.
  ls_method-objectkey  = lv_aufnr.
  APPEND ls_method TO lt_methods.

  CALL FUNCTION 'BAPI_ALM_ORDER_MAINTAIN'
    TABLES
      it_methods   = lt_methods
      it_header    = lt_header
      it_header_up = lt_header_up
      return       = lt_return.

  READ TABLE lt_return INTO ls_return WITH KEY type = 'E'.
  IF sy-subrc <> 0.
    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.
    gv_message = 'BERHASIL! Work Order sudah diselesaikan (TECO).'.
  ELSE.
    gv_message = |GAGAL! Pesan SAP: { ls_return-message }|.
  ENDIF.

" --- PROSES KIRIM CHAT & NOTIFIKASI ---
ELSEIF lv_event = 'send_chat'.

  TYPES: BEGIN OF ty_sub,
           endpoint TYPE string,
           p256dh   TYPE string,
           auth     TYPE string,
         END OF ty_sub.

  DATA: lt_subs         TYPE TABLE OF ty_sub,
        ls_sub          TYPE ty_sub,
        lo_client       TYPE REF TO if_http_client,
        lv_json_payload TYPE string,
        lv_wo_clean     TYPE string,
        lv_safe_msg     TYPE string,
        ls_new_chat     TYPE zwo_chat,
        lv_nik_req      TYPE string,
        lv_nama_req     TYPE string,
        lv_aufnr_db     TYPE aufnr,
        lv_aufpl_cek    TYPE co_aufpl,
        lv_pernr_tek    TYPE afvc-pernr,
        lv_aufnr_param  TYPE string.

  lv_aufnr_param = request->get_form_field( 'aufnr' ).
  lv_aufnr_db    = lv_aufnr_param.

  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING input  = lv_aufnr_db
    IMPORTING output = lv_aufnr_db.

  IF lv_chat_msg IS NOT INITIAL.
    " 1. Simpan Pesan ke Database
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

    ls_new_chat-mandt     = sy-mandt.
    ls_new_chat-aufnr     = lv_aufnr_db.
    ls_new_chat-timestamp = sy-datum && sy-uzeit.
    ls_new_chat-sender    = lv_nama_req.
    ls_new_chat-role      = 'REQUESTER'.
    ls_new_chat-message   = lv_chat_msg.

    INSERT zwo_chat FROM ls_new_chat.
    COMMIT WORK AND WAIT.

    " =================================================================
    " 2. KUMPULKAN ENDPOINT NOTIFIKASI (SEMUA ADMIN + 1 MEKANIK WO)
    " =================================================================
    lv_wo_clean = lv_aufnr_db.
    SHIFT lv_wo_clean LEFT DELETING LEADING '0'.

    " Sanitasi karakter agar JSON tidak error
    lv_safe_msg = lv_chat_msg.
    REPLACE ALL OCCURRENCES OF '\' IN lv_safe_msg WITH '\\'.
    REPLACE ALL OCCURRENCES OF '"' IN lv_safe_msg WITH '\"'.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN lv_safe_msg WITH '\n'.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_safe_msg WITH '\n'.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>horizontal_tab IN lv_safe_msg WITH '\t'.

    " A. Tarik Semua Admin
    SELECT sub_endpoint sub_p256dh sub_auth
      INTO TABLE lt_subs
      FROM zuser_maint
      WHERE user_role = 'ADMINISTRATOR'.

    " B. Cari NIK Teknisi yang di-assign, lalu tambahkan ke target notif
    SELECT SINGLE aufpl FROM afko INTO lv_aufpl_cek WHERE aufnr = lv_aufnr_db.
    IF lv_aufpl_cek IS NOT INITIAL.
      SELECT SINGLE pernr FROM afvc INTO lv_pernr_tek WHERE aufpl = lv_aufpl_cek AND vornr = '0010'.

      IF lv_pernr_tek IS NOT INITIAL.
        DATA: ls_sub_tek TYPE ty_sub.
        SELECT SINGLE sub_endpoint sub_p256dh sub_auth
          INTO (ls_sub_tek-endpoint, ls_sub_tek-p256dh, ls_sub_tek-auth)
          FROM zuser_maint
          WHERE nik = lv_pernr_tek.

        " Kalau teknisi punya endpoint (udah allow notif browser), tambahin ke pasukan
        IF sy-subrc = 0 AND ls_sub_tek-endpoint IS NOT INITIAL.
          APPEND ls_sub_tek TO lt_subs.
        ENDIF.
      ENDIF.
    ENDIF.

    " =================================================================
    " 3. EKSEKUSI API NOTIFIKASI SATU PER SATU
    " =================================================================
    LOOP AT lt_subs INTO ls_sub.
      IF ls_sub-endpoint IS NOT INITIAL.
        CONCATENATE
          `{`
          `"endpoint":"` ls_sub-endpoint `",`
          `"p256dh":"` ls_sub-p256dh `",`
          `"auth":"` ls_sub-auth `",`
          `"title":"Pesan dari Requester - WO #` lv_wo_clean `",`
          `"body":"` lv_nama_req ` (Req): ` lv_safe_msg `",`
          `"url":"admin_wo_detail.htm?aufnr=` lv_aufnr_db `&mode=view"`
          `}` INTO lv_json_payload.

        CALL METHOD cl_http_client=>create_by_url
          EXPORTING url    = 'http://192.168.254.167:3000/kirim-notif'
          IMPORTING client = lo_client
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

    " 4. Refresh Halaman Requester
    navigation->set_parameter( name = 'aufnr' value = lv_aufnr_param ).
    navigation->goto_page( 'test_req_wo_detail.htm' ).
    RETURN.

  ENDIF.
ENDIF.
DATA: lv_event    TYPE string,
      lv_chat_msg TYPE string.

lv_event    = request->get_form_field( 'OnInputProcessing' ).
lv_chat_msg = request->get_form_field( 'chat_msg' ).

IF lv_chat_msg IS NOT INITIAL AND lv_event IS INITIAL.
  lv_event = 'send_chat'.
ENDIF.

IF lv_event = 'send_chat'.
  DATA: ls_new_chat     TYPE zwo_chat,
        lv_nik_adm      TYPE string,
        lv_nama_adm     TYPE string,
        lv_role_adm     TYPE string,
        lv_qmnum_db     TYPE qmnum,
        lv_sub_endpoint TYPE string,
        lv_sub_p256dh   TYPE string,
        lv_sub_auth     TYPE string,
        lo_client       TYPE REF TO if_http_client,
        lv_json_payload TYPE string,
        lv_notif_clean  TYPE string,
        lv_safe_msg     TYPE string,
        lv_requester    TYPE ernam.

  " Fetch Notification Number from hidden field
  lv_qmnum_db = request->get_form_field( 'notif' ).
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING input  = lv_qmnum_db
    IMPORTING output = lv_qmnum_db.

  " Fetch logged-in NIK
  cl_bsp_server_side_cookie=>get_server_cookie(
    EXPORTING
      name                  = 'AUTH_COOKIE'
      application_name      = runtime->application_name
      application_namespace = runtime->application_namespace
      username              = space
      session_id            = runtime->session_id
      data_name             = 'USER_NIK'
    CHANGING
      data_value            = lv_nik_adm
  ).

  " Fetch Name and Role to save to Chat DB (Without @ to be safe in Old OpenSQL)
  SELECT SINGLE nama_karyawan user_role FROM zuser_maint INTO (lv_nama_adm, lv_role_adm) WHERE nik = lv_nik_adm.

  " Insert into ZWO_CHAT table (using notification number)
  ls_new_chat-mandt     = sy-mandt.
  ls_new_chat-aufnr     = lv_qmnum_db.
  ls_new_chat-timestamp = sy-datum && sy-uzeit.
  ls_new_chat-sender    = lv_nama_adm.
  ls_new_chat-role      = lv_role_adm.
  ls_new_chat-message   = lv_chat_msg.

  INSERT zwo_chat FROM ls_new_chat.
  COMMIT WORK AND WAIT.

  " =================================================================
  " SEND PUSH NOTIFICATION TO REPORTER (REQUESTER)
  " =================================================================
  SELECT SINGLE ernam FROM viqmel INTO lv_requester WHERE qmnum = lv_qmnum_db.

  IF lv_requester IS NOT INITIAL.
    lv_notif_clean = lv_qmnum_db.
    SHIFT lv_notif_clean LEFT DELETING LEADING '0'.

    lv_safe_msg = lv_chat_msg.
    REPLACE ALL OCCURRENCES OF '\' IN lv_safe_msg WITH '\\'.
    REPLACE ALL OCCURRENCES OF '"' IN lv_safe_msg WITH '\"'.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN lv_safe_msg WITH '\n'.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_safe_msg WITH '\n'.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>horizontal_tab IN lv_safe_msg WITH '\t'.

    SELECT SINGLE sub_endpoint sub_p256dh sub_auth
      INTO (lv_sub_endpoint, lv_sub_p256dh, lv_sub_auth)
      FROM zuser_maint
      WHERE nik = lv_requester.

    IF sy-subrc = 0 AND lv_sub_endpoint IS NOT INITIAL.
      CONCATENATE
        `{`
        `"endpoint":"` lv_sub_endpoint `",`
        `"p256dh":"` lv_sub_p256dh `",`
        `"auth":"` lv_sub_auth `",`
        `"title":"Reply - Req #` lv_notif_clean `",`
        `"body":"` lv_nama_adm ` (` lv_role_adm `): ` lv_safe_msg `",`
        `"url":"requester_req_detail.htm?notif=` lv_notif_clean `"`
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

  " =================================================================
  " REFRESH PAGE (FIXED)
  " =================================================================
  navigation->set_parameter( name = 'notif' value = request->get_form_field( 'notif' ) ).
  navigation->goto_page( 'admin_req_detail.htm' ).
  RETURN.
ENDIF.
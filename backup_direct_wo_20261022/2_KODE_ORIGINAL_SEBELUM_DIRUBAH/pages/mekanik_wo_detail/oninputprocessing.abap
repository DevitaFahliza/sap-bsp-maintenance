* =================================================================
* ONINPUTPROCESSING (HANDLING CHAT & PUSH NOTIFICATION)
* =================================================================
DATA: lv_event    TYPE string,
      lv_chat_msg TYPE string.

lv_chat_msg = request->get_form_field( 'chat_msg' ).

IF lv_chat_msg IS NOT INITIAL AND lv_event IS INITIAL.
  lv_event = 'send_chat'.
ENDIF.

IF lv_event = 'send_chat'.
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
          lv_nik_tek      TYPE string,
          lv_nama_tek     TYPE string,
          lv_aufnr_db     TYPE aufnr.

    lv_aufnr_db = gv_aufnr.
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_aufnr_db IMPORTING output = lv_aufnr_db.

    IF lv_chat_msg IS NOT INITIAL.
        cl_bsp_server_side_cookie=>get_server_cookie(
            EXPORTING
                name                  = 'AUTH_COOKIE'
                application_name      = runtime->application_name
                application_namespace = runtime->application_namespace
                username              = space
                session_id            = runtime->session_id
                data_name             = 'USER_NIK'
            CHANGING
                data_value            = lv_nik_tek
        ).

        SELECT SINGLE nama_karyawan FROM zuser_maint INTO lv_nama_tek WHERE nik = lv_nik_tek.

        ls_new_chat-mandt     = sy-mandt.
        ls_new_chat-aufnr     = lv_aufnr_db.
        ls_new_chat-timestamp = sy-datum && sy-uzeit.
        ls_new_chat-sender    = lv_nama_tek.
        ls_new_chat-role      = 'MEKANIK'.
        ls_new_chat-message   = lv_chat_msg.

        INSERT zwo_chat FROM ls_new_chat.
        COMMIT WORK AND WAIT.

        " =================================================================
        " TRIGGER WEB PUSH (MEKANIK -> SEMUA ADMIN) - BEBAS DUMP!
        " =================================================================
        lv_wo_clean = gv_aufnr.
        SHIFT lv_wo_clean LEFT DELETING LEADING '0'.

        lv_safe_msg = lv_chat_msg.
        REPLACE ALL OCCURRENCES OF '\' IN lv_safe_msg WITH '\\'.
        REPLACE ALL OCCURRENCES OF '"' IN lv_safe_msg WITH '\"'.
        REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN lv_safe_msg WITH '\n'.
        REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_safe_msg WITH '\n'.
        REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>horizontal_tab IN lv_safe_msg WITH '\t'.

        SELECT sub_endpoint sub_p256dh sub_auth INTO TABLE lt_subs FROM zuser_maint WHERE user_role = 'ADMINISTRATOR'.

        LOOP AT lt_subs INTO ls_sub.
          IF ls_sub-endpoint IS NOT INITIAL.
            CONCATENATE
              `{`
              `"endpoint":"` ls_sub-endpoint `",`
              `"p256dh":"` ls_sub-p256dh `",`
              `"auth":"` ls_sub-auth `",`
              `"title":"New Discussion - WO #` lv_wo_clean `",`
              `"body":"` lv_nama_tek ` (Mechanic): ` lv_safe_msg `",`
              `"url":"admin_wo_detail.htm?aufnr=` gv_aufnr `&mode=view"`
              `}` INTO lv_json_payload.

            CALL METHOD cl_http_client=>create_by_url
              EXPORTING url    = 'http://192.168.254.167:3000/kirim-notif'
              IMPORTING client = lo_client.

            lo_client->request->set_method( 'POST' ).
            lo_client->request->set_content_type( 'application/json' ).
            lo_client->request->set_cdata( lv_json_payload ).
            lo_client->send( ).
            lo_client->receive( ).
            lo_client->close( ).
          ENDIF.
        ENDLOOP.

        navigation->set_parameter( name = 'aufnr' value = gv_aufnr ).
        navigation->goto_page( 'mekanik_wo_detail.htm' ).
        RETURN.
    ENDIF.
ENDIF.
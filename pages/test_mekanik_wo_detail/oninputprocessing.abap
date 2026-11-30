* =================================================================
* ONINPUTPROCESSING (HANDLING CHAT & PUSH NOTIFICATION)
* =================================================================
DATA: lv_event    TYPE string,
      lv_chat_msg TYPE string,
      lv_nik_tek  TYPE string.

lv_event    = request->get_form_field( 'OnInputProcessing' ).
lv_chat_msg = request->get_form_field( 'chat_msg' ).
gv_aufnr    = request->get_form_field( 'aufnr' ).
IF gv_aufnr IS INITIAL.
  gv_aufnr  = request->get_form_field( 'AUFNR' ).
ENDIF.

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
        lv_nama_tek     TYPE string,
        lv_aufnr_db     TYPE aufnr.

  lv_aufnr_db = gv_aufnr.
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING input  = lv_aufnr_db
    IMPORTING output = lv_aufnr_db.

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

    SELECT SINGLE nama_karyawan FROM zuser_maint
      INTO lv_nama_tek WHERE nik = lv_nik_tek.

    ls_new_chat-mandt     = sy-mandt.
    ls_new_chat-aufnr     = lv_aufnr_db.
    ls_new_chat-timestamp = sy-datum && sy-uzeit.
    ls_new_chat-sender    = lv_nama_tek.
    ls_new_chat-role      = 'MEKANIK'.
    ls_new_chat-message   = lv_chat_msg.

    INSERT zwo_chat FROM ls_new_chat.
    COMMIT WORK AND WAIT.

    " =================================================================
    " TRIGGER WEB PUSH (MEKANIK -> SEMUA ADMIN)
    " =================================================================
    lv_wo_clean = gv_aufnr.
    SHIFT lv_wo_clean LEFT DELETING LEADING '0'.

    lv_safe_msg = lv_chat_msg.
    REPLACE ALL OCCURRENCES OF '\' IN lv_safe_msg WITH '\\'.
    REPLACE ALL OCCURRENCES OF '"' IN lv_safe_msg WITH '\"'.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf
      IN lv_safe_msg WITH '\n'.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline
      IN lv_safe_msg WITH '\n'.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>horizontal_tab
      IN lv_safe_msg WITH '\t'.

    SELECT sub_endpoint sub_p256dh sub_auth
      INTO TABLE lt_subs
      FROM zuser_maint
      WHERE user_role = 'ADMINISTRATOR'.

    LOOP AT lt_subs INTO ls_sub.
      IF ls_sub-endpoint IS NOT INITIAL.
        CONCATENATE
          `{`
          `"endpoint":"` ls_sub-endpoint `",`
          `"p256dh":"` ls_sub-p256dh `",`
          `"auth":"` ls_sub-auth `",`
          `"title":"Diskusi Baru - WO #` lv_wo_clean `",`
          `"body":"` lv_nama_tek ` (Mechanic): ` lv_safe_msg `",`
          `"url":"admin_wo_detail.htm?aufnr=` gv_aufnr `&mode=view",`
          `"aufnr":"` gv_aufnr `",`
          `"tag":"chat-` gv_aufnr `"`
          `}` INTO lv_json_payload.

        CALL METHOD cl_http_client=>create_by_url
          EXPORTING url    = 'http://192.168.254.167:3000/kirim-notif'
          IMPORTING client = lo_client.

        IF lo_client IS BOUND.
          lo_client->request->set_method( 'POST' ).
          lo_client->request->set_content_type( 'application/json' ).
          lo_client->request->set_cdata( lv_json_payload ).
          CALL METHOD lo_client->send EXPORTING timeout = 1 EXCEPTIONS OTHERS = 1.
          lo_client->close( ).
        ENDIF.
      ENDIF.
    ENDLOOP.

    navigation->set_parameter( name = 'aufnr' value = gv_aufnr ).
    navigation->goto_page( 'test_mekanik_wo_detail.htm' ).
    RETURN.
  ENDIF.
ENDIF.

* =================================================================
* EVENT: REASSIGN / OPER TUGAS KE REKAN TEKNISI
* =================================================================
IF lv_event = 'reassign_task'.
  DATA: lv_target_nik     TYPE string,
        lv_reassign_note  TYPE string,
        lv_aufnr_conv     TYPE aufnr,
        lt_methods        TYPE TABLE OF bapi_alm_order_method,
        ls_method         TYPE bapi_alm_order_method,
        lt_operation      TYPE TABLE OF bapi_alm_order_operation,
        ls_operation      TYPE bapi_alm_order_operation,
        lt_operation_up   TYPE TABLE OF bapi_alm_order_operation_up,
        ls_operation_up   TYPE bapi_alm_order_operation_up,
        lt_return_reass   TYPE TABLE OF bapiret2,
        ls_return_reass   TYPE bapiret2,
        lv_target_name    TYPE string,
        lv_source_name    TYPE string,
        ls_reass_chat     TYPE zwo_chat,
        lv_target_sub_end TYPE string,
        lv_target_p256dh  TYPE string,
        lv_target_auth    TYPE string.

  lv_target_nik    = request->get_form_field( 'target_nik' ).
  lv_reassign_note = request->get_form_field( 'reassign_note' ).

  IF lv_target_nik IS INITIAL.
    gv_message = '⚠️ Silakan pilih rekan teknisi tujuan handover.'.
    RETURN.
  ENDIF.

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

  lv_aufnr_conv = gv_aufnr.
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING input  = lv_aufnr_conv
    IMPORTING output = lv_aufnr_conv.

  DATA: lv_nik_8 TYPE pernr_d.
  lv_nik_8 = lv_target_nik.
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING input  = lv_nik_8
    IMPORTING output = lv_nik_8.

  " Ganti Personil Operasi 0010 di SAP ALM
  CLEAR ls_method.
  ls_method-refnumber  = '000001'.
  ls_method-objecttype = 'OPERATION'.
  ls_method-method     = 'CHANGE'.
  ls_method-objectkey  = lv_aufnr_conv && '0010'.
  APPEND ls_method TO lt_methods.

  CLEAR ls_method.
  ls_method-refnumber  = '000001'.
  ls_method-objecttype = ''.
  ls_method-method     = 'SAVE'.
  ls_method-objectkey  = lv_aufnr_conv.
  APPEND ls_method TO lt_methods.

  CLEAR ls_operation.
  ls_operation-activity  = '0010'.
  ls_operation-pers_no = lv_nik_8.
  APPEND ls_operation TO lt_operation.

  CLEAR ls_operation_up.
  ls_operation_up-activity  = '0010'.
  ls_operation_up-pers_no = 'X'.
  APPEND ls_operation_up TO lt_operation_up.

  CALL FUNCTION 'BAPI_ALM_ORDER_MAINTAIN'
    TABLES
      it_methods      = lt_methods
      it_operation    = lt_operation
      it_operation_up = lt_operation_up
      return          = lt_return_reass.

  READ TABLE lt_return_reass INTO ls_return_reass WITH KEY type = 'E'.

  IF sy-subrc = 0.
    gv_message =
      |⚠️ Gagal mengalihkan tugas! Pesan SAP: { ls_return_reass-message }|.
  ELSE.
    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.

    SELECT SINGLE nama_karyawan FROM zuser_maint
      INTO @lv_source_name WHERE nik = @lv_nik_tek.
    IF lv_source_name IS INITIAL. lv_source_name = lv_nik_tek. ENDIF.

    SELECT SINGLE nama_karyawan sub_endpoint sub_p256dh sub_auth
      INTO (lv_target_name, lv_target_sub_end, lv_target_p256dh, lv_target_auth)
      FROM zuser_maint WHERE nik = lv_target_nik.
    IF lv_target_name IS INITIAL. lv_target_name = lv_target_nik. ENDIF.

    " Log ke Diskusi WO (ZWO_CHAT)
    ls_reass_chat-mandt     = sy-mandt.
    ls_reass_chat-aufnr     = lv_aufnr_conv.
    ls_reass_chat-timestamp = sy-datum && sy-uzeit.
    ls_reass_chat-sender    = 'SYSTEM'.
    ls_reass_chat-role      = 'SYSTEM'.
    IF lv_reassign_note IS NOT INITIAL.
      ls_reass_chat-message =
        |[HANDOVER] Tugas dialihkan oleh { lv_source_name } ke | &&
        |{ lv_target_name }. Alasan: { lv_reassign_note }|.
    ELSE.
      ls_reass_chat-message =
        |[HANDOVER] Tugas dialihkan oleh { lv_source_name } ke { lv_target_name }.|.
    ENDIF.
    MODIFY zwo_chat FROM ls_reass_chat.
    COMMIT WORK AND WAIT.

    " Tembak Web Push ke Teknisi Baru
    IF lv_target_sub_end IS NOT INITIAL.
      DATA: lo_reass_cl    TYPE REF TO if_http_client,
            lv_reass_json  TYPE string,
            lv_wo_num_c    TYPE string,
            lv_reass_title TYPE string,
            lv_reass_body  TYPE string,
            lv_reass_url   TYPE string.
      lv_wo_num_c = gv_aufnr.
      SHIFT lv_wo_num_c LEFT DELETING LEADING '0'.
      lv_reass_title = |🔄 Pelimpahan Tugas WO #{ lv_wo_num_c }|.
      lv_reass_body  = |Anda menerima tugas dari { lv_source_name }. Buka detail untuk mulai pengerjaan.|.
      CONCATENATE
        'https://fiori-maintenance.kayumebel.net/sap/bc/bsp/sap/z_maint_app/'
        'mekanik_wo_detail.htm?aufnr=' gv_aufnr INTO lv_reass_url.

      CLEAR lv_reass_json.
      CONCATENATE
        `{`
        `"endpoint":"` lv_target_sub_end `",`
        `"p256dh":"` lv_target_p256dh `",`
        `"auth":"` lv_target_auth `",`
        `"title":"` lv_reass_title `",`
        `"body":"` lv_reass_body `",`
        `"url":"` lv_reass_url `"`
        `}` INTO lv_reass_json.

      CALL METHOD cl_http_client=>create_by_url
        EXPORTING url = 'http://192.168.254.167:3000/kirim-notif'
        IMPORTING client = lo_reass_cl
        EXCEPTIONS OTHERS = 1.
      IF sy-subrc = 0 AND lo_reass_cl IS BOUND.
        lo_reass_cl->request->set_method( 'POST' ).
        lo_reass_cl->request->set_content_type( 'application/json' ).
        lo_reass_cl->request->set_cdata( lv_reass_json ).
        CALL METHOD lo_reass_cl->send EXPORTING timeout = 1 EXCEPTIONS OTHERS = 1.
        lo_reass_cl->close( ).
      ENDIF.
    ENDIF.

    navigation->set_parameter( name = 'aufnr' value = gv_aufnr ).
    navigation->goto_page( 'test_mekanik_wo_detail.htm' ).
    RETURN.
  ENDIF.
ENDIF.
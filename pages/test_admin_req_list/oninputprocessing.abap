DATA: lv_event   TYPE string,
      lv_notif   TYPE qmnum,
      lv_session TYPE string.

lv_event   = request->get_form_field( 'OnInputProcessing' ).
lv_notif   = request->get_form_field( 'notif' ).
lv_session = runtime->session_id.

IF lv_event = 'delete_req'.

  DATA: lt_return   TYPE TABLE OF bapiret2,
        ls_return   TYPE bapiret2,
        ls_syststat TYPE bapi2080_notsti,
        lv_msg      TYPE string,
        lv_encoded  TYPE string.

  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING input  = lv_notif
    IMPORTING output = lv_notif.

  CALL FUNCTION 'BAPI_ALM_NOTIF_PUTINPROGRESS'
    EXPORTING
      number = lv_notif
    TABLES
      return = lt_return.

  REFRESH lt_return.

  CALL FUNCTION 'BAPI_ALM_NOTIF_CLOSE'
    EXPORTING
      number   = lv_notif
      syststat = ls_syststat
    TABLES
      return   = lt_return.

  CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
    EXPORTING
      wait = 'X'.

  READ TABLE lt_return INTO ls_return WITH KEY type = 'E'.
  IF sy-subrc <> 0.
    " Translated success message
    lv_msg = 'OK~Notification successfully canceled.'.
  ELSE.
    lv_msg = |ERR~{ ls_return-message }|.
  ENDIF.

  " Send via URL param - in ONINITIALIZATION it is set to gv_message then clean redirect
  navigation->goto_page( |test_admin_req_list.htm?fm={ lv_msg }| ).
  RETURN.

ENDIF.

navigation->goto_page( 'test_admin_req_list.htm' ).


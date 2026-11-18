* Catch input from HTML form
DATA: lv_nik      TYPE string,
      lv_password TYPE string,
      ls_user     TYPE zuser_maint,
      lv_session  TYPE string,
      lv_nik_str  TYPE string,
      lv_ref_url  TYPE string.

lv_nik      = request->get_form_field( 'userid' ).
lv_password = request->get_form_field( 'password' ).
lv_ref_url  = request->get_form_field( 'ref_url' ).

* Check if submit button is pressed
IF lv_nik IS NOT INITIAL AND lv_password IS NOT INITIAL.

  " Execute Query to user table
  SELECT SINGLE * FROM zuser_maint INTO ls_user
         WHERE nik = lv_nik
         AND password = lv_password.

  IF sy-subrc = 0.

    " GET SESSION ID FROM BROWSER
    lv_session = runtime->session_id.

    " CONVERT CHAR TO STRING BEFORE SAVING
    lv_nik_str = ls_user-nik.

    " SAVE NIK TO SERVER COOKIE
    cl_bsp_server_side_cookie=>set_server_cookie(
      EXPORTING
        name                  = 'AUTH_COOKIE'
        application_name      = runtime->application_name
        application_namespace = runtime->application_namespace
        username              = space
        session_id            = lv_session
        data_name             = 'USER_NIK'
        data_value            = lv_nik_str
        expiry_time_rel       = 86400 " 24 jam / 1 hari
    ).

    " =================================================================
    " IF THERE IS A REDIRECT URL (DEEP LINK), NAVIGATE THERE
    " =================================================================
    IF lv_ref_url IS NOT INITIAL.
      navigation->goto_page( lv_ref_url ).
      RETURN.
    ENDIF.

    " =================================================================
    " IF NO REDIRECT URL, NAVIGATE TO DASHBOARD ACCORDING TO ROLE
    " =================================================================
    CASE ls_user-user_role.
      WHEN 'ADMINISTRATOR' OR 'Admin'.
        navigation->goto_page( 'admin.htm' ).

      WHEN 'REQUESTER' OR 'Requester'.
        navigation->goto_page( 'requester.htm' ).

      WHEN 'MEKANIK' OR 'Mekanik'.
        navigation->goto_page( 'mekanik.htm' ).

      WHEN 'PURCHASING' OR 'Purchasing'.
        navigation->goto_page( 'purchasing_dashboard.htm' ).

      WHEN 'VIEWER' OR 'Viewer' OR 'MANAGER' OR 'Manager' OR 'KORLINE' OR 'Korline'.
        navigation->goto_page( 'viewer.htm' ).

      WHEN OTHERS.
        gv_message = 'LOGIN SUCCESSFUL, but Role is not recognized by the system!'.
    ENDCASE.

  ELSE.
    " If FAILED
    gv_message = 'LOGIN FAILED! Incorrect NIK or Password.'.
  ENDIF.

ENDIF.
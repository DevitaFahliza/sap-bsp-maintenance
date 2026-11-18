* =================================================================
* SESSION HANDLING & PERSISTENT AUTO-LOGIN (REMEMBER ME)
* =================================================================
DATA: lv_action   TYPE string,
      lv_perm_nik TYPE string,
      ls_chk_user TYPE zuser_maint,
      lv_sess_id  TYPE string.

lv_action = request->get_form_field( 'action' ).

IF lv_action = 'logout'.
  " 1. Destroy Cookie in SAP Server memory
  lv_sess_id = runtime->session_id.
  cl_bsp_server_side_cookie=>delete_server_cookie(
    EXPORTING
      name                  = 'AUTH_COOKIE'
      application_name      = runtime->application_name
      application_namespace = runtime->application_namespace
      username              = space
      session_id            = lv_sess_id
  ).

  " 2. Destroy Client Cookies across all paths
  response->delete_cookie( name = 'LOGIN_NIK' path = '/' ).
  response->delete_cookie( name = 'PERM_AUTH' path = '/' ).
  response->delete_cookie( name = 'LOGIN_NIK' path = '/sap/bc/bsp/sap/z_maint_app' ).
  response->delete_cookie( name = 'PERM_AUTH' path = '/sap/bc/bsp/sap/z_maint_app' ).
  response->delete_cookie( name = 'LOGIN_NIK' ).
  response->delete_cookie( name = 'PERM_AUTH' ).

ELSE.
  " Check if persistent cookie PERM_AUTH exists
  request->get_cookie(
    EXPORTING name  = 'PERM_AUTH'
    IMPORTING value = lv_perm_nik
  ).

  IF lv_perm_nik IS NOT INITIAL.
    SELECT SINGLE * FROM zuser_maint INTO ls_chk_user
      WHERE nik = lv_perm_nik.

    IF sy-subrc = 0.
      " Auto-renew session cookie for current session
      lv_sess_id = runtime->session_id.
      cl_bsp_server_side_cookie=>set_server_cookie(
        EXPORTING
          name                  = 'AUTH_COOKIE'
          application_name      = runtime->application_name
          application_namespace = runtime->application_namespace
          username              = space
          session_id            = lv_sess_id
          data_name             = 'USER_NIK'
          data_value            = lv_perm_nik
          expiry_time_rel       = 86400
      ).

      " Auto-redirect to dashboard based on role
      CASE ls_chk_user-user_role.
        WHEN 'MEKANIK' OR 'Mekanik'.
          navigation->goto_page( 'mekanik.htm' ).
          RETURN.

        WHEN 'ADMINISTRATOR' OR 'Admin'.
          navigation->goto_page( 'admin.htm' ).
          RETURN.

        WHEN 'REQUESTER' OR 'Requester'.
          navigation->goto_page( 'requester.htm' ).
          RETURN.

        WHEN 'PURCHASING' OR 'Purchasing'.
          navigation->goto_page( 'purchasing_dashboard.htm' ).
          RETURN.

        WHEN 'VIEWER' OR 'Viewer' OR 'MANAGER' OR 'Manager' OR 'KORLINE' OR 'Korline'.
          navigation->goto_page( 'viewer.htm' ).
          RETURN.
      ENDCASE.
    ENDIF.
  ENDIF.
ENDIF.
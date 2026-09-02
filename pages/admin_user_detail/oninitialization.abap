* =================================================================
* AUTHENTICATION & AUTHORIZATION PROTECTION (FOR ADMIN & VIEWER ONLY)
* =================================================================
DATA: lv_secure_nik TYPE string,
      lv_user_role  TYPE string,  " <-- Variable adjusted to match HTML layout
      lv_session    TYPE string.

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

IF lv_secure_nik IS INITIAL.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

" Fetch role and insert into lv_user_role
SELECT SINGLE user_role FROM zuser_maint INTO @lv_user_role WHERE nik = @lv_secure_nik.

" Open access gate for ADMINISTRATOR and VIEWER
IF lv_user_role <> 'ADMINISTRATOR' AND lv_user_role <> 'VIEWER' AND lv_user_role <> 'Viewer'.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

* =================================================================
* PROCESS DATA (Viewing target user)
* =================================================================
gv_nik  = request->get_form_field( 'nik' ).
gv_mode = request->get_form_field( 'mode' ).

CLEAR: gv_nama, gv_role, gv_status, gv_message.

IF gv_nik IS NOT INITIAL.
  " Use Work Area (ls_user) to prevent column errors
  DATA: ls_user TYPE zuser_maint.

  SELECT SINGLE * FROM zuser_maint INTO ls_user WHERE nik = gv_nik.
  IF sy-subrc = 0.
    gv_nama   = ls_user-nama_karyawan.
    gv_role   = ls_user-user_role.

    " Since there is no STATUS field in SE11 yet, hardcode it to Active
    gv_status = 'Active'.
  ENDIF.
ENDIF.
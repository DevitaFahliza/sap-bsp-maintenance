DATA: lv_event TYPE string.
lv_event = request->get_form_field( 'OnInputProcessing' ).

IF lv_event = 'update_user'.
  " ==============================================================
  " BACKEND SECURITY PROTECTION: CHECK CURRENT LOGIN ROLE
  " ==============================================================
  DATA: lv_session_cek TYPE string,
        lv_nik_cek     TYPE string,
        lv_role_cek    TYPE string.

  lv_session_cek = runtime->session_id.
  cl_bsp_server_side_cookie=>get_server_cookie(
    EXPORTING
      name                  = 'AUTH_COOKIE'
      application_name      = runtime->application_name
      application_namespace = runtime->application_namespace
      username              = space
      session_id            = lv_session_cek
      data_name             = 'USER_NIK'
    CHANGING
      data_value            = lv_nik_cek
  ).

  IF lv_nik_cek IS NOT INITIAL.
    SELECT SINGLE user_role FROM zuser_maint INTO lv_role_cek WHERE nik = lv_nik_cek.
    IF lv_role_cek = 'VIEWER' OR lv_role_cek = 'Viewer'.
      gv_message = 'FAILED! You are logged in as Viewer, not allowed to change user data.'.
      EXIT. " Cancel downward process and return view
    ENDIF.
  ENDIF.
  " ==============================================================

  DATA: ls_user TYPE zuser_maint.
  DATA: lv_old_nik TYPE string.

  " Fetch old and new NIK from input
  lv_old_nik  = request->get_form_field( 'old_nik' ).
  gv_nik      = request->get_form_field( 'nik' ).
  gv_nama     = request->get_form_field( 'nama_karyawan' ).
  gv_role     = request->get_form_field( 'role' ).

  DATA: lv_p1 TYPE string, lv_p2 TYPE string.
  lv_p1 = request->get_form_field( 'new_password' ).
  lv_p2 = request->get_form_field( 'confirm_password' ).

  " Backend Password Validation (Double security if JS bypassed)
  IF lv_p1 IS NOT INITIAL AND lv_p1 <> lv_p2.
    gv_message = 'FAILED! Password confirmation does not match.'.
  ELSE.
    " Make sure to search data using OLD NIK
    SELECT SINGLE * FROM zuser_maint INTO ls_user WHERE nik = lv_old_nik.
    IF sy-subrc = 0.
      ls_user-nama_karyawan = gv_nama.
      ls_user-user_role     = gv_role.

      " Set password if filled
      IF lv_p1 IS NOT INITIAL.
        ls_user-password = lv_p1.
      ENDIF.

      " LOGIC IF NIK IS CHANGED
      IF lv_old_nik <> gv_nik.
        " Delete user with old NIK
        DELETE FROM zuser_maint WHERE nik = lv_old_nik.

        " Change ID in work area, then insert new one
        ls_user-nik = gv_nik.
        INSERT zuser_maint FROM ls_user.
      ELSE.
        " If NIK is not changed, perform standard update
        UPDATE zuser_maint FROM ls_user.
      ENDIF.

      COMMIT WORK AND WAIT.
      gv_message = 'SUCCESS! Data updated.'.
    ELSE.
      gv_message = 'FAILED! Old user data not found.'.
    ENDIF.
  ENDIF.
ENDIF.
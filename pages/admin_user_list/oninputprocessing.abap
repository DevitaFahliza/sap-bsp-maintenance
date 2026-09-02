DATA: lv_event      TYPE string,
      lv_delete_nik TYPE string.

lv_event = request->get_form_field( 'OnInputProcessing' ).

" =========================================================================
" NEW USER CREATION LOGIC (AUTOMATICALLY ASSIGNED TO SIDOARJO / SMRG KMI AREA)
" =========================================================================
IF lv_event = 'add_user'.
  DATA: ls_new_user  TYPE zuser_maint,
        lv_check_nik TYPE string,
        lv_set_plant TYPE string.

  " 1. Fetch Active Plant value directly from Browser Cookie
  request->get_cookie(
    EXPORTING name  = 'ACTIVE_PLANT'
    IMPORTING value = lv_set_plant
  ).

  " 2. FALLBACK PROTECTION IF COOKIE IS EMPTY
  IF lv_set_plant IS INITIAL.
    DATA: lv_sess_in  TYPE string,
          lv_nik_in   TYPE string,
          lv_auth_in  TYPE string,
          lt_plant_in TYPE TABLE OF string.

    lv_sess_in = runtime->session_id.
    cl_bsp_server_side_cookie=>get_server_cookie(
      EXPORTING name = 'AUTH_COOKIE' application_name = runtime->application_name application_namespace = runtime->application_namespace username = space session_id = lv_sess_in data_name = 'USER_NIK'
      CHANGING data_value = lv_nik_in
    ).
    IF lv_nik_in IS NOT INITIAL.
      SELECT SINGLE auth_plant FROM zuser_maint INTO @lv_auth_in WHERE nik = @lv_nik_in.
      IF sy-subrc = 0 AND lv_auth_in IS NOT INITIAL.
        REPLACE ALL OCCURRENCES OF ` ` IN lv_auth_in WITH ``.
        SPLIT lv_auth_in AT ',' INTO TABLE lt_plant_in.
        READ TABLE lt_plant_in INTO lv_set_plant INDEX 1.
      ENDIF.
    ENDIF.
  ENDIF.

  ls_new_user-nik           = request->get_form_field( 'new_nik' ).
  ls_new_user-nama_karyawan = request->get_form_field( 'new_nama' ).
  ls_new_user-user_role     = request->get_form_field( 'new_role' ).
  ls_new_user-password      = request->get_form_field( 'new_password' ).

  " 3. Area Authorization Merge Logic
  IF lv_set_plant = '1000' OR lv_set_plant = '2000'.
    ls_new_user-auth_plant = '1000,2000'.
  ELSEIF lv_set_plant = '3000'.
    ls_new_user-auth_plant = '3000'.
  ELSE.
    ls_new_user-auth_plant = lv_set_plant.
  ENDIF.

  " Double input validation
  SELECT SINGLE nik FROM zuser_maint INTO @lv_check_nik WHERE nik = @ls_new_user-nik.

  IF sy-subrc = 0.
    gv_message = 'FAILED! The NIK is already registered in the system.'.
  ELSEIF lv_set_plant IS INITIAL.
    gv_message = 'FAILED! The system did not detect the active Plant. Please refresh the page.'.
  ELSE.
    INSERT zuser_maint FROM ls_new_user.
    IF sy-subrc = 0.
      COMMIT WORK AND WAIT.
      gv_message = 'SUCCESS! New user successfully created with Plant authorization ' && ls_new_user-auth_plant && '.'.
    ELSE.
      gv_message = 'FAILED! An error occurred while saving to the database.'.
    ENDIF.
  ENDIF.

" =========================================================================
" USER DELETION LOGIC (DELETE)
" =========================================================================
ELSEIF lv_event = 'delete_user'.
  lv_delete_nik = request->get_form_field( 'delete_nik' ).

  IF lv_delete_nik IS NOT INITIAL.
    DELETE FROM zuser_maint WHERE nik = @lv_delete_nik.

    IF sy-subrc = 0.
      COMMIT WORK AND WAIT.
      gv_message = 'SUCCESS! User data successfully deleted permanently.'.
    ELSE.
      gv_message = 'FAILED! Failed to delete user from the SAP database.'.
    ENDIF.
  ENDIF.
ENDIF.
* =================================================================
* AUTHENTICATION & AUTHORIZATION PROTECTION (ADMIN & VIEWER ONLY)
* =================================================================
DATA: lv_secure_nik TYPE string,
      lv_role       TYPE string,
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

SELECT SINGLE user_role FROM zuser_maint INTO @lv_role WHERE nik = @lv_secure_nik.

" ALLOW VIEWER ROLE TO ENTER THIS PAGE
IF lv_role <> 'ADMINISTRATOR' AND lv_role <> 'VIEWER' AND lv_role <> 'Viewer'.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

* =================================================================
* 1. READ ACTIVE PLANT FROM BROWSER COOKIE
* =================================================================
DATA: lv_active_plant TYPE string.
request->get_cookie( EXPORTING name = 'ACTIVE_PLANT' IMPORTING value = lv_active_plant ).

" Fallback protection if cookie is empty
IF lv_active_plant IS INITIAL.
  DATA: lv_auth_plant TYPE string, lt_plants TYPE TABLE OF string.
  SELECT SINGLE auth_plant FROM zuser_maint INTO @lv_auth_plant WHERE nik = @lv_secure_nik.
  IF sy-subrc = 0 AND lv_auth_plant IS NOT INITIAL.
    REPLACE ALL OCCURRENCES OF ` ` IN lv_auth_plant WITH ``.
    SPLIT lv_auth_plant AT ',' INTO TABLE lt_plants.
    READ TABLE lt_plants INTO lv_active_plant INDEX 1.
  ENDIF.
ENDIF.

* =================================================================
* 2. PROCESS USER DATA (FILTER BASED ON ACTIVE PLANT)
* =================================================================
SELECT * FROM zuser_maint
  INTO TABLE gt_users
  ORDER BY user_role ASCENDING.

DATA: lt_user_plants TYPE TABLE OF string,
      lv_loop_index  TYPE sy-tabix.

LOOP AT gt_users INTO gs_user.
  " Save index to prevent 500 dump error
  lv_loop_index = sy-tabix.

  IF gs_user-auth_plant IS NOT INITIAL.
    REPLACE ALL OCCURRENCES OF ` ` IN gs_user-auth_plant WITH ``.
    SPLIT gs_user-auth_plant AT ',' INTO TABLE lt_user_plants.

    " Check if this user has authorization in the currently active plant
    READ TABLE lt_user_plants TRANSPORTING NO FIELDS WITH KEY table_line = lv_active_plant.

    " If the user DOES NOT have access to the currently opened plant, remove from the list
    IF sy-subrc <> 0.
      DELETE gt_users INDEX lv_loop_index.
    ENDIF.
  ELSE.
    " If auth_plant is empty, assume no access to any plant
    DELETE gt_users INDEX lv_loop_index.
  ENDIF.
ENDLOOP.
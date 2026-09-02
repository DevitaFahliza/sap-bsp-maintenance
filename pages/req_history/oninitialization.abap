* =================================================================
* PROTEKSI AUTHENTICATION & AUTHORIZATION (REQUESTER & VIEWER)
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

" Izinkan REQUESTER dan VIEWER masuk ke halaman ini
IF lv_role <> 'REQUESTER' AND lv_role <> 'Requester' AND lv_role <> 'VIEWER' AND lv_role <> 'Viewer'.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

* =================================================================
* BACA ACTIVE PLANT DARI BROWSER COOKIE
* =================================================================
DATA: lv_active_plant TYPE string.
request->get_cookie( EXPORTING name = 'ACTIVE_PLANT' IMPORTING value = lv_active_plant ).

" Fallback pengaman jika cookie kosong
IF lv_active_plant IS INITIAL.
  DATA: lv_auth_plant TYPE string, lt_plants TYPE TABLE OF string.
  SELECT SINGLE auth_plant FROM zuser_maint INTO @lv_auth_plant WHERE nik = @lv_secure_nik.
  IF sy-subrc = 0 AND lv_auth_plant IS NOT INITIAL.
    REPLACE ALL OCCURRENCES OF ` ` IN lv_auth_plant WITH ``.
    SPLIT lv_auth_plant AT ',' INTO TABLE lt_plants.
    READ TABLE lt_plants INTO lv_active_plant INDEX 1.
  ENDIF.
ENDIF.
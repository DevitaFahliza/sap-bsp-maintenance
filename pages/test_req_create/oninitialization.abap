* =================================================================
* PROTEKSI AUTHENTICATION & AUTHORIZATION (KHUSUS REQUESTER)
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
IF lv_role <> 'REQUESTER'.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

gv_pernr = lv_secure_nik.

* =================================================================
* TARIK DATA LOKASI GEDUNG SAP (IFLOT) SESUAI PLANT PENGGUNA
* =================================================================
DATA: lv_active_plant TYPE string.
request->get_cookie( EXPORTING name = 'ACTIVE_PLANT' IMPORTING value = lv_active_plant ).
IF lv_active_plant IS INITIAL.
  lv_active_plant = '1000'.
ENDIF.

TYPES: BEGIN OF ty_iflot,
         tplnr TYPE tplnr,
         pltxt TYPE pltxt,
       END OF ty_iflot.
DATA: lt_iflot TYPE TABLE OF ty_iflot,
      ls_iflot TYPE ty_iflot.

SELECT a~tplnr, b~pltxt
  INTO TABLE @lt_iflot
  FROM iflot AS a
  LEFT OUTER JOIN iflotx AS b
    ON a~tplnr = b~tplnr
   AND b~spras = @sy-langu
  WHERE a~iwerk = @lv_active_plant.

CLEAR gv_floc_options.
LOOP AT lt_iflot INTO ls_iflot.
  gv_floc_options = gv_floc_options && |<option value="{ ls_iflot-tplnr }">{ ls_iflot-tplnr } - { ls_iflot-pltxt }</option>|.
ENDLOOP.

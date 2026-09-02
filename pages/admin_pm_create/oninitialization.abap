* =================================================================
* 1. PROTECT AUTHENTICATION & SESSION
* =================================================================
DATA: lv_nik TYPE string.

cl_bsp_server_side_cookie=>get_server_cookie(
  EXPORTING
    name                  = 'AUTH_COOKIE'
    application_name      = runtime->application_name
    application_namespace = runtime->application_namespace
    username              = space
    session_id            = runtime->session_id
    data_name             = 'USER_NIK'
  CHANGING
    data_value            = lv_nik ).

IF lv_nik IS INITIAL.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

* =================================================================
* 2. READ ACTIVE PLANT FROM BROWSER COOKIE
* =================================================================
request->get_cookie( EXPORTING name = 'ACTIVE_PLANT' IMPORTING value = gv_plant ).

" Fallback safety if cookie is empty
IF gv_plant IS INITIAL.
  DATA: lv_auth_plant TYPE string,
        lt_plants     TYPE TABLE OF string.

  SELECT SINGLE auth_plant FROM zuser_maint INTO @lv_auth_plant WHERE nik = @lv_nik.
  IF sy-subrc = 0 AND lv_auth_plant IS NOT INITIAL.
    REPLACE ALL OCCURRENCES OF ` ` IN lv_auth_plant WITH ``.
    SPLIT lv_auth_plant AT ',' INTO TABLE lt_plants.
    READ TABLE lt_plants INTO gv_plant INDEX 1.
  ENDIF.
ENDIF.

* =================================================================
* 3. PROCESS EQUIPMENT DATA BASED ON ACTIVE PLANT (DYNAMIC FROM DB)
* =================================================================
TYPES: BEGIN OF ty_equi,
         equnr TYPE equnr,
         eqktx TYPE ktx01,
         invnr TYPE equi-invnr,
       END OF ty_equi.

DATA: lt_equi        TYPE TABLE OF ty_equi,
      ls_equi        TYPE ty_equi,
      lv_equnr_clean TYPE string,
      lv_display_eq  TYPE string.

" FETCH EQUIPMENT WHERE PLANT EQUALS ACTIVE PLANT
SELECT a~equnr b~eqktx c~invnr
  INTO TABLE lt_equi
  FROM v_equi AS a
  LEFT OUTER JOIN eqkt AS b ON a~equnr = b~equnr AND b~spras = sy-langu
  LEFT OUTER JOIN equi AS c ON a~equnr = c~equnr
  WHERE a~datbi = '99991231'
    AND a~iwerk = gv_plant.

CLEAR gt_equi.

LOOP AT lt_equi INTO ls_equi.
  lv_equnr_clean = ls_equi-equnr.
  SHIFT lv_equnr_clean LEFT DELETING LEADING '0'.

  " Use Inventory Number as Display if any, otherwise use original Asset Number
  IF ls_equi-invnr IS NOT INITIAL.
    lv_display_eq = ls_equi-invnr.
  ELSE.
    lv_display_eq = lv_equnr_clean.
  ENDIF.

  gt_equi = gt_equi && |<option value="{ ls_equi-equnr }">{ lv_display_eq } - { ls_equi-eqktx }</option>|.
ENDLOOP.
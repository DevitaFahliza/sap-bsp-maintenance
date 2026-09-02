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
* 2. READ ALL AUTHENTICATION PLANTS OF USER FROM ZUSER_MAINT
* =================================================================
DATA: lv_auth_plant TYPE string,
      lt_plants     TYPE TABLE OF string,
      ls_plant      TYPE string.

" Range table to hold which Plants the user is allowed to access
DATA: r_plant TYPE RANGE OF werks_d,
      rs_plant LIKE LINE OF r_plant.

CLEAR r_plant.

" Fetch access rights data from user table
SELECT SINGLE auth_plant FROM zuser_maint INTO @lv_auth_plant WHERE nik = @lv_nik.

IF sy-subrc = 0 AND lv_auth_plant IS NOT INITIAL.
  " Clear empty spaces for easy splitting
  REPLACE ALL OCCURRENCES OF ` ` IN lv_auth_plant WITH ``.

  " Split string '1000,2000' into internal table
  SPLIT lv_auth_plant AT ',' INTO TABLE lt_plants.

  " Insert each Plant into Range Variable for SELECT query
  LOOP AT lt_plants INTO ls_plant.
    rs_plant-sign   = 'I'. " Include
    rs_plant-option = 'EQ'. " Equal
    rs_plant-low    = ls_plant.
    APPEND rs_plant TO r_plant.
  ENDLOOP.
ENDIF.

* =================================================================
* 3. FETCH MASTER PROCEDURE DATA BASED ON ACCESS RIGHTS (NOT ACTIVE PLANT)
* =================================================================
IF r_plant[] IS NOT INITIAL.
  " Fetch all procedures whose Plant falls within the user's access rights
  SELECT * FROM zpm_proc_hdr INTO TABLE gt_proc
    WHERE plant IN r_plant
    ORDER BY proc_id DESCENDING.
ELSE.
  " Just in case the user is strange (has no plant at all)
  SELECT * FROM zpm_proc_hdr INTO TABLE gt_proc
    ORDER BY proc_id DESCENDING.
ENDIF.
* =================================================================
* 1. PROTECT AUTHENTICATION
* =================================================================
DATA: lv_nik TYPE string.
cl_bsp_server_side_cookie=>get_server_cookie(
  EXPORTING name = 'AUTH_COOKIE' application_name = runtime->application_name application_namespace = runtime->application_namespace username = space session_id = runtime->session_id data_name = 'USER_NIK'
  CHANGING data_value = lv_nik ).

IF lv_nik IS INITIAL. navigation->goto_page( 'login.htm' ). RETURN. ENDIF.

* =================================================================
* 2. FETCH PROCEDURE ID FROM URL
* =================================================================
gv_proc_id = request->get_form_field( 'proc_id' ).

IF gv_proc_id IS INITIAL.
  navigation->goto_page( 'admin_pm_master.htm' ).
  RETURN.
ENDIF.

* =================================================================
* 3. FETCH HEADER DATA & FORMAT ASSET NAME
* =================================================================
SELECT SINGLE * FROM zpm_proc_hdr INTO gs_proc WHERE proc_id = gv_proc_id.

CLEAR: gv_asset_name, gv_asset_display.

IF gs_proc-asset_id IS NOT INITIAL AND gs_proc-asset_id <> 'ALL'.
  DATA: lv_equnr TYPE equnr,
        lv_invnr TYPE equi-invnr.

  lv_equnr = gs_proc-asset_id.
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_equnr IMPORTING output = lv_equnr.

  " Fetch Equipment Name & Inventory Code
  SELECT SINGLE eqktx FROM eqkt INTO gv_asset_name WHERE equnr = lv_equnr AND spras = sy-langu.
  SELECT SINGLE invnr FROM equi INTO lv_invnr WHERE equnr = lv_equnr.

  " Remove leading zeros in original EQUNR just in case
  SHIFT gs_proc-asset_id LEFT DELETING LEADING '0'.

  " Prioritize Inventory Number if exists
  IF lv_invnr IS NOT INITIAL.
    gv_asset_display = lv_invnr && ' - ' && gv_asset_name.
  ELSE.
    gv_asset_display = gs_proc-asset_id && ' - ' && gv_asset_name.
  ENDIF.

ELSE.
  gv_asset_display = 'All Assets (Universal)'.
ENDIF.

* =================================================================
* 4. FETCH TASK DETAIL DATA
* =================================================================
" Sort by task_id to align order as created
SELECT * FROM zpm_proc_dtl INTO TABLE gt_dtl
  WHERE proc_id = gv_proc_id
  ORDER BY task_id ASCENDING.
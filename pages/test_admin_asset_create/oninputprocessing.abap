*----------------------------------------------------------------------*
* BSP Event Handler: OnInputProcessing
* Page: test_admin_asset_create.htm
*----------------------------------------------------------------------*

DATA: lv_event TYPE string.
lv_event = request->get_form_field( 'OnInputProcessing' ).

* Fallback standard POST event if not using async AJAX
IF lv_event = 'create_single'.
  DATA: lv_f_name    TYPE string,
        lv_f_plant   TYPE string,
        lv_f_cat     TYPE string,
        lv_f_floc    TYPE string,
        lv_f_wc      TYPE string,
        lv_f_kostl   TYPE string,
        lv_f_mfr     TYPE string,
        lv_f_model   TYPE string,
        lv_f_serno   TYPE string,
        lv_f_year    TYPE string,
        lv_f_barcode TYPE string,
        lv_f_equnr   TYPE equnr,
        ls_f_gen     TYPE bapi_itob,
        ls_f_genx    TYPE bapi_itobx,
        ls_f_spec    TYPE bapi_itob_eq_only,
        ls_f_specx   TYPE bapi_itob_eq_onlyx,
        ls_f_inst    TYPE bapi_itob_eq_install,
        ls_f_ret     TYPE bapiret2.

  lv_f_name    = request->get_form_field( 'name' ).
  lv_f_plant   = request->get_form_field( 'plant' ).
  lv_f_cat     = request->get_form_field( 'cat' ).
  lv_f_floc    = request->get_form_field( 'floc' ).
  lv_f_wc      = request->get_form_field( 'work_center' ).
  lv_f_kostl   = request->get_form_field( 'costcenter' ).
  lv_f_mfr     = request->get_form_field( 'manufacturer' ).
  lv_f_model   = request->get_form_field( 'model' ).
  lv_f_serno   = request->get_form_field( 'serno' ).
  lv_f_year    = request->get_form_field( 'year' ).
  lv_f_barcode = request->get_form_field( 'barcode' ).

  IF lv_f_plant IS INITIAL.
    lv_f_plant = gv_active_plant.
  ENDIF.

  IF lv_f_cat IS INITIAL.
    lv_f_cat = 'M'.
  ENDIF.

  IF lv_f_name IS NOT INITIAL.
    ls_f_gen-descript    = lv_f_name.
    ls_f_genx-descript   = 'X'.
    ls_f_gen-maintplant  = lv_f_plant.
    ls_f_genx-maintplant = 'X'.

    ls_f_gen-planplant   = lv_f_plant.
    ls_f_genx-planplant  = 'X'.

    ls_f_spec-equicatgry  = lv_f_cat.
    ls_f_specx-equicatgry = 'X'.

    IF lv_f_wc IS NOT INITIAL.
      DATA: lv_f_wc_objid TYPE crhd-objid.
      SELECT SINGLE objid FROM crhd INTO @lv_f_wc_objid
        WHERE arbpl = @lv_f_wc AND objty = 'A' AND werks = @lv_f_plant.
      IF sy-subrc = 0 AND lv_f_wc_objid IS NOT INITIAL.
        ls_f_gen-work_ctr  = lv_f_wc_objid.
        ls_f_genx-work_ctr = 'X'.
      ENDIF.
    ENDIF.

    IF lv_f_mfr IS NOT INITIAL.
      ls_f_gen-manfacture  = lv_f_mfr.
      ls_f_genx-manfacture = 'X'.
    ENDIF.

    IF lv_f_model IS NOT INITIAL.
      ls_f_gen-manmodel  = lv_f_model.
      ls_f_genx-manmodel = 'X'.
    ENDIF.

    IF lv_f_serno IS NOT INITIAL.
      ls_f_gen-manserno  = lv_f_serno.
      ls_f_genx-manserno = 'X'.
    ENDIF.

    IF lv_f_barcode IS NOT INITIAL.
      ls_f_gen-inventory  = lv_f_barcode.
      ls_f_genx-inventory = 'X'.
    ENDIF.

    IF lv_f_floc IS NOT INITIAL.
      ls_f_inst-funcloc = lv_f_floc.
    ENDIF.

    IF lv_f_kostl IS NOT INITIAL.
      DATA: lv_f_c_kostl TYPE kostl.
      lv_f_c_kostl = lv_f_kostl.
      CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
        EXPORTING
          input  = lv_f_c_kostl
        IMPORTING
          output = lv_f_c_kostl.
      ls_f_gen-costcenter  = lv_f_c_kostl.
      ls_f_genx-costcenter = 'X'.
    ENDIF.

    IF lv_f_year IS NOT INITIAL.
      ls_f_gen-constyear  = lv_f_year.
      ls_f_genx-constyear = 'X'.
    ENDIF.

    CALL FUNCTION 'BAPI_EQUI_CREATE'
      EXPORTING
        data_general   = ls_f_gen
        data_specific  = ls_f_spec
        data_install   = ls_f_inst
        valid_date     = sy-datum
      IMPORTING
        equipment      = lv_f_equnr
        return         = ls_ret.

    IF ls_f_ret-type = 'E' OR ls_f_ret-type = 'A'.
      CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
      gv_message = |FAILED: { ls_f_ret-message }|.
    ELSE.
      CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
        EXPORTING
          wait = 'X'.
      DATA: lv_f_clean_eq TYPE string.
      lv_f_clean_eq = lv_f_equnr.
      SHIFT lv_f_clean_eq LEFT DELETING LEADING '0'.
      gv_message = |SUCCESS: Aset berhasil dibuat dengan nomor SAP { lv_f_clean_eq }!|.
    ENDIF.
  ENDIF.
ENDIF.

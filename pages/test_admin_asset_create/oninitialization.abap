*----------------------------------------------------------------------*
* BSP Event Handler: OnInitialization
* Page: test_admin_asset_create.htm
* Master Aset & Barcode Registration Page (Single Input, OCR, Bulk Excel)
*----------------------------------------------------------------------*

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
IF lv_role <> 'ADMINISTRATOR' AND lv_role <> 'VIEWER' AND lv_role <> 'Viewer'.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

DATA: lv_active_plant TYPE string.
request->get_cookie( EXPORTING name = 'ACTIVE_PLANT' IMPORTING value = lv_active_plant ).
IF lv_active_plant IS INITIAL.
  lv_active_plant = '1000'.
ENDIF.

gv_active_plant = lv_active_plant.
IF lv_active_plant = '1000'. gv_plant_desc = 'KMI 1 - Sidoarjo'.
ELSEIF lv_active_plant = '2000'. gv_plant_desc = 'KMI 2 - Sidoarjo'.
ELSEIF lv_active_plant = '3000'. gv_plant_desc = 'KMI 3 - Semarang'.
ELSE. gv_plant_desc = 'Plant ' && lv_active_plant. ENDIF.

* =================================================================
* INTERCEPTOR AJAX: 1. CREATE SINGLE ASSET & 2. BULK CREATE ASSETS
* =================================================================
DATA: lv_ajax TYPE string.
lv_ajax = request->get_form_field( 'ajax' ).
IF lv_ajax IS INITIAL.
  DATA: lv_query TYPE string.
  lv_query = request->get_form_field( '~query_string' ).
  IF lv_query CS 'ajax=create_asset'.
    lv_ajax = 'create_asset'.
  ELSEIF lv_query CS 'ajax=bulk_create_assets'.
    lv_ajax = 'bulk_create_assets'.
  ENDIF.
ENDIF.

DATA: ls_data_general   TYPE bapi_itob,
      ls_data_generalx  TYPE bapi_itobx,
      ls_data_specific  TYPE bapi_itob_eq_only,
      ls_data_specificx TYPE bapi_itob_eq_onlyx,
      ls_data_install   TYPE bapi_itob_eq_install,
      lv_new_equnr      TYPE equnr,
      lv_wc_objid       TYPE crhd-objid,
      ls_ret            TYPE bapiret2.

" -------------------------------------------------------------
" AJAX 1: CREATE SINGLE ASSET
" -------------------------------------------------------------
IF lv_ajax = 'create_asset'.
  DATA: lv_name        TYPE string,
        lv_plant_in    TYPE string,
        lv_floc_in     TYPE string,
        lv_wc_in       TYPE string,
        lv_kostl_in    TYPE string,
        lv_mfr_in      TYPE string,
        lv_model_in    TYPE string,
        lv_serno_in    TYPE string,
        lv_year_in     TYPE string,
        lv_barcode_in  TYPE string,
        lv_cat_in      TYPE string.

  lv_name       = request->get_form_field( 'name' ).
  lv_plant_in   = request->get_form_field( 'plant' ).
  lv_floc_in    = request->get_form_field( 'floc' ).
  lv_wc_in      = request->get_form_field( 'work_center' ).
  lv_kostl_in   = request->get_form_field( 'costcenter' ).
  lv_mfr_in     = request->get_form_field( 'manufacturer' ).
  lv_model_in   = request->get_form_field( 'model' ).
  lv_serno_in   = request->get_form_field( 'serno' ).
  lv_year_in    = request->get_form_field( 'year' ).
  lv_barcode_in = request->get_form_field( 'barcode' ).
  lv_cat_in     = request->get_form_field( 'cat' ).

  IF lv_plant_in IS INITIAL.
    lv_plant_in = gv_active_plant.
  ENDIF.

  IF lv_name IS INITIAL.
    response->set_header_field( name = 'Content-Type' value = 'application/json' ).
    response->set_cdata( data = '{"success":false,"message":"Description / Nama Peralatan wajib diisi!"}' ).
    navigation->response_complete( ).
    RETURN.
  ENDIF.

  CLEAR: ls_data_general, ls_data_generalx, ls_data_specific, ls_data_specificx, ls_data_install, lv_new_equnr, ls_ret.

  " 1. Description & Plants (Maintenance Plant & Planning Plant otomatis sama)
  ls_data_general-descript    = lv_name.
  ls_data_generalx-descript   = 'X'.

  ls_data_general-maintplant  = lv_plant_in.
  ls_data_generalx-maintplant = 'X'.

  ls_data_general-planplant   = lv_plant_in.
  ls_data_generalx-planplant  = 'X'.

  " 2. Equipment Category (BAPI_ITOB_EQ_ONLY)
  IF lv_cat_in IS INITIAL.
    lv_cat_in = 'M'.
  ENDIF.
  ls_data_specific-equicatgry  = lv_cat_in.
  ls_data_specificx-equicatgry = 'X'.

  " 3. Work Center Produksi (CR05) -> Location data / PP Work Center (ILOA-PPSID)
  "    Lookup OBJID dari CRHD, diisi ke PP_WKCTR (bukan WORK_CTR = Main WorkCtr PM)
  IF lv_wc_in IS NOT INITIAL.
    CLEAR lv_wc_objid.
    SELECT SINGLE objid FROM crhd INTO @lv_wc_objid
      WHERE arbpl = @lv_wc_in AND objty = 'A' AND werks = @lv_plant_in.
    IF sy-subrc = 0 AND lv_wc_objid IS NOT INITIAL.
      ls_data_general-pp_wkctr  = lv_wc_objid.
      ls_data_generalx-pp_wkctr = 'X'.
    ENDIF.
  ENDIF.

  " 4. Cost Center (KOSTL - auto conversion exit alpha)
  IF lv_kostl_in IS NOT INITIAL.
    DATA: lv_c_kostl TYPE kostl.
    lv_c_kostl = lv_kostl_in.
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
      EXPORTING
        input  = lv_c_kostl
      IMPORTING
        output = lv_c_kostl.
    ls_data_general-costcenter  = lv_c_kostl.
    ls_data_generalx-costcenter = 'X'.
  ENDIF.

  " 5. Manufacturer, Model, Serial Number, Construction Year
  IF lv_mfr_in IS NOT INITIAL.
    ls_data_general-manfacture  = lv_mfr_in.
    ls_data_generalx-manfacture = 'X'.
  ENDIF.

  IF lv_model_in IS NOT INITIAL.
    ls_data_general-manmodel  = lv_model_in.
    ls_data_generalx-manmodel = 'X'.
  ENDIF.

  IF lv_serno_in IS NOT INITIAL.
    ls_data_general-manserno  = lv_serno_in.
    ls_data_generalx-manserno = 'X'.
  ENDIF.

  IF lv_year_in IS NOT INITIAL.
    ls_data_general-constyear   = lv_year_in.
    ls_data_generalx-constyear  = 'X'.
  ENDIF.

  " 6. Nomor Inventaris (Inventory Number)
  IF lv_barcode_in IS NOT INITIAL.
    ls_data_general-inventory  = lv_barcode_in.
    ls_data_generalx-inventory = 'X'.
  ENDIF.

  " 7. Functional Location
  IF lv_floc_in IS NOT INITIAL.
    ls_data_install-funcloc = lv_floc_in.
  ENDIF.

  CALL FUNCTION 'BAPI_EQUI_CREATE'
    EXPORTING
      data_general   = ls_data_general
      data_specific  = ls_data_specific
      data_install   = ls_data_install
      valid_date     = sy-datum
    IMPORTING
      equipment      = lv_new_equnr
      return         = ls_ret.

  IF ls_ret-type = 'E' OR ls_ret-type = 'A'.
    CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
    DATA: lv_err_msg TYPE string.
    lv_err_msg = ls_ret-message.
    REPLACE ALL OCCURRENCES OF '\' IN lv_err_msg WITH '\\'.
    REPLACE ALL OCCURRENCES OF '"' IN lv_err_msg WITH '\"'.
    response->set_header_field( name = 'Content-Type' value = 'application/json' ).
    response->set_cdata( data = |\{"success":false,"message":"{ lv_err_msg }"\}| ).
    navigation->response_complete( ).
    RETURN.
  ELSE.
    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
      EXPORTING
        wait = 'X'.

    DATA: lv_clean_new_eq TYPE string,
          lv_final_disp   TYPE string.
    lv_clean_new_eq = lv_new_equnr.
    SHIFT lv_clean_new_eq LEFT DELETING LEADING '0'.

    IF lv_barcode_in IS NOT INITIAL.
      lv_final_disp = lv_barcode_in.
    ELSE.
      lv_final_disp = lv_clean_new_eq.
    ENDIF.

    DATA: lv_safe_name_out TYPE string.
    lv_safe_name_out = lv_name.
    REPLACE ALL OCCURRENCES OF '\' IN lv_safe_name_out WITH '\\'.
    REPLACE ALL OCCURRENCES OF '"' IN lv_safe_name_out WITH '\"'.

    response->set_header_field( name = 'Content-Type' value = 'application/json' ).
    response->set_cdata( data = |\{"success":true,"equnr":"{ lv_new_equnr }","clean_equnr":"{ lv_clean_new_eq }","disp_code":"{ lv_final_disp }","name":"{ lv_safe_name_out }","message":"Aset berhasil dibuat di SAP!"\}| ).
    navigation->response_complete( ).
    RETURN.
  ENDIF.
ENDIF.

" -------------------------------------------------------------
" AJAX 2: BULK CREATE ASSETS VIA JSON
" -------------------------------------------------------------
IF lv_ajax = 'bulk_create_assets'.
  TYPES: BEGIN OF ty_bulk_input,
           name         TYPE string,
           plant        TYPE string,
           cat          TYPE string,
           floc         TYPE string,
           work_center  TYPE string,
           costcenter   TYPE string,
           manufacturer TYPE string,
           model        TYPE string,
           serno        TYPE string,
           year         TYPE string,
           barcode      TYPE string,
         END OF ty_bulk_input.

  DATA: lt_bulk_assets   TYPE TABLE OF ty_bulk_input,
        ls_bulk          TYPE ty_bulk_input,
        lv_json_payload  TYPE string,
        lv_created_count TYPE i VALUE 0,
        lv_failed_count  TYPE i VALUE 0,
        lt_res_items     TYPE TABLE OF string,
        lv_item_line     TYPE string,
        lv_items_out     TYPE string.

  " Frontend mengirim field 'items_json'; 'items' tetap didukung untuk kompatibilitas
  lv_json_payload = request->get_form_field( 'items_json' ).
  IF lv_json_payload IS INITIAL.
    lv_json_payload = request->get_form_field( 'items' ).
  ENDIF.
  IF lv_json_payload IS INITIAL.
    lv_json_payload = request->get_cdata( ).
  ENDIF.

  IF lv_json_payload IS NOT INITIAL.
    /ui2/cl_json=>deserialize(
      EXPORTING
        json = lv_json_payload
      CHANGING
        data = lt_bulk_assets
    ).
  ENDIF.

  LOOP AT lt_bulk_assets INTO ls_bulk.
    CLEAR: ls_data_general, ls_data_generalx, ls_data_specific, ls_data_specificx, ls_data_install, lv_new_equnr, ls_ret.

    IF ls_bulk-name IS INITIAL.
      lv_failed_count = lv_failed_count + 1.
      APPEND '{"success":false,"name":"","message":"Nama Aset kosong"}' TO lt_res_items.
      CONTINUE.
    ENDIF.

    IF ls_bulk-plant IS INITIAL.
      ls_bulk-plant = gv_active_plant.
    ENDIF.

    ls_data_general-descript    = ls_bulk-name.
    ls_data_generalx-descript   = 'X'.
    ls_data_general-maintplant  = ls_bulk-plant.
    ls_data_generalx-maintplant = 'X'.

    ls_data_general-planplant   = ls_bulk-plant.
    ls_data_generalx-planplant  = 'X'.

    IF ls_bulk-cat IS INITIAL.
      ls_bulk-cat = 'M'.
    ENDIF.
    ls_data_specific-equicatgry  = ls_bulk-cat.
    ls_data_specificx-equicatgry = 'X'.

    IF ls_bulk-work_center IS NOT INITIAL.
      CLEAR lv_wc_objid.
      SELECT SINGLE objid FROM crhd INTO @lv_wc_objid
        WHERE arbpl = @ls_bulk-work_center AND objty = 'A' AND werks = @ls_bulk-plant.
      IF sy-subrc = 0 AND lv_wc_objid IS NOT INITIAL.
        " Work Center Produksi -> PP_WKCTR (ILOA-PPSID)
        ls_data_general-pp_wkctr  = lv_wc_objid.
        ls_data_generalx-pp_wkctr = 'X'.
      ENDIF.
    ENDIF.

    IF ls_bulk-costcenter IS NOT INITIAL.
      DATA: lv_b_kostl TYPE kostl.
      lv_b_kostl = ls_bulk-costcenter.
      CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
        EXPORTING
          input  = lv_b_kostl
        IMPORTING
          output = lv_b_kostl.
      ls_data_general-costcenter  = lv_b_kostl.
      ls_data_generalx-costcenter = 'X'.
    ENDIF.

    IF ls_bulk-manufacturer IS NOT INITIAL.
      ls_data_general-manfacture  = ls_bulk-manufacturer.
      ls_data_generalx-manfacture = 'X'.
    ENDIF.

    IF ls_bulk-model IS NOT INITIAL.
      ls_data_general-manmodel  = ls_bulk-model.
      ls_data_generalx-manmodel = 'X'.
    ENDIF.

    IF ls_bulk-serno IS NOT INITIAL.
      ls_data_general-manserno  = ls_bulk-serno.
      ls_data_generalx-manserno = 'X'.
    ENDIF.

    IF ls_bulk-year IS NOT INITIAL.
      ls_data_general-constyear   = ls_bulk-year.
      ls_data_generalx-constyear  = 'X'.
    ENDIF.

    IF ls_bulk-barcode IS NOT INITIAL.
      ls_data_general-inventory  = ls_bulk-barcode.
      ls_data_generalx-inventory = 'X'.
    ENDIF.

    IF ls_bulk-floc IS NOT INITIAL.
      ls_data_install-funcloc = ls_bulk-floc.
    ENDIF.

    CALL FUNCTION 'BAPI_EQUI_CREATE'
      EXPORTING
        data_general   = ls_data_general
        data_specific  = ls_data_specific
        data_install   = ls_data_install
        valid_date     = sy-datum
      IMPORTING
        equipment      = lv_new_equnr
        return         = ls_ret.

    IF ls_ret-type = 'E' OR ls_ret-type = 'A'.
      CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
      lv_failed_count = lv_failed_count + 1.
      DATA: lv_bulk_err TYPE string.
      lv_bulk_err = ls_ret-message.
      " Escape backslash DULU, baru tanda kutip (urutan terbalik merusak JSON)
      REPLACE ALL OCCURRENCES OF '\' IN lv_bulk_err WITH '\\'.
      REPLACE ALL OCCURRENCES OF '"' IN lv_bulk_err WITH '\"'.
      DATA: lv_b_name TYPE string.
      lv_b_name = ls_bulk-name.
      REPLACE ALL OCCURRENCES OF '\' IN lv_b_name WITH '\\'.
      REPLACE ALL OCCURRENCES OF '"' IN lv_b_name WITH '\"'.
      APPEND |\{"success":false,"name":"{ lv_b_name }","message":"{ lv_bulk_err }"\}| TO lt_res_items.
    ELSE.
      CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
        EXPORTING
          wait = 'X'.

      lv_created_count = lv_created_count + 1.
      DATA: lv_b_clean_eq TYPE string,
            lv_b_disp     TYPE string.
      lv_b_clean_eq = lv_new_equnr.
      SHIFT lv_b_clean_eq LEFT DELETING LEADING '0'.
      IF ls_bulk-barcode IS NOT INITIAL.
        lv_b_disp = ls_bulk-barcode.
      ELSE.
        lv_b_disp = lv_b_clean_eq.
      ENDIF.

      DATA: lv_b_name_ok TYPE string.
      lv_b_name_ok = ls_bulk-name.
      REPLACE ALL OCCURRENCES OF '\' IN lv_b_name_ok WITH '\\'.
      REPLACE ALL OCCURRENCES OF '"' IN lv_b_name_ok WITH '\"'.

      APPEND |\{"success":true,"equnr":"{ lv_new_equnr }","clean_equnr":"{ lv_b_clean_eq }","disp_code":"{ lv_b_disp }","name":"{ lv_b_name_ok }"\}| TO lt_res_items.
    ENDIF.
  ENDLOOP.

  lv_items_out = '['.
  LOOP AT lt_res_items INTO lv_item_line.
    IF sy-tabix = 1.
      lv_items_out = lv_items_out && lv_item_line.
    ELSE.
      lv_items_out = lv_items_out && ',' && lv_item_line.
    ENDIF.
  ENDLOOP.
  lv_items_out = lv_items_out && ']'.

  response->set_header_field( name = 'Content-Type' value = 'application/json' ).
  response->set_cdata( data = |\{"success":true,"created":{ lv_created_count },"failed":{ lv_failed_count },"results":{ lv_items_out }\}| ).
  navigation->response_complete( ).
  RETURN.
ENDIF.

* =================================================================
* TARIK DATA DROPDOWN MASTER (FLOC, WORK CENTER, EQUIPMENT CATEGORY)
* =================================================================
" 1. Functional Location Query
TYPES: BEGIN OF ty_iflot,
         tplnr TYPE iflot-tplnr,
         pltxt TYPE iflotx-pltxt,
       END OF ty_iflot.
DATA: lt_iflot TYPE TABLE OF ty_iflot,
      ls_iflot TYPE ty_iflot.

SELECT a~tplnr, b~pltxt
  FROM iflot AS a
  LEFT OUTER JOIN iflotx AS b ON a~tplnr = b~tplnr AND b~spras = @sy-langu
  WHERE a~iwerk = @lv_active_plant
  INTO TABLE @lt_iflot.

SORT lt_iflot BY tplnr.

CLEAR: gv_floc_options, gv_floc_json.
gv_floc_options = '<option value="">-- Pilih Lokasi Fungsional --</option>'.
gv_floc_json    = '['.

DATA: lv_floc_cnt TYPE i VALUE 0.
LOOP AT lt_iflot INTO ls_iflot.
  lv_floc_cnt = lv_floc_cnt + 1.
  DATA: lv_c_pltxt TYPE string.
  lv_c_pltxt = ls_iflot-pltxt.
  REPLACE ALL OCCURRENCES OF '"' IN lv_c_pltxt WITH '\"'.

  " Hindari tampil 2x: kalau deskripsi sama dengan kode (abaikan spasi,
  " tanda hubung & huruf besar/kecil), tampilkan kodenya saja.
  DATA: lv_n_code     TYPE string,
        lv_n_desc     TYPE string,
        lv_floc_label TYPE string.
  lv_n_code = ls_iflot-tplnr.
  lv_n_desc = ls_iflot-pltxt.
  TRANSLATE lv_n_code TO UPPER CASE.
  TRANSLATE lv_n_desc TO UPPER CASE.
  REPLACE ALL OCCURRENCES OF REGEX '[^A-Z0-9]' IN lv_n_code WITH ''.
  REPLACE ALL OCCURRENCES OF REGEX '[^A-Z0-9]' IN lv_n_desc WITH ''.
  IF lv_n_desc IS INITIAL OR lv_n_desc = lv_n_code.
    lv_floc_label = ls_iflot-tplnr.
  ELSE.
    lv_floc_label = |{ ls_iflot-tplnr } - { ls_iflot-pltxt }|.
  ENDIF.

  gv_floc_options = gv_floc_options &&
    |<option value="{ ls_iflot-tplnr }">{ lv_floc_label }</option>|.

  IF lv_floc_cnt = 1.
    gv_floc_json = gv_floc_json && |\{"tplnr":"{ ls_iflot-tplnr }","pltxt":"{ lv_c_pltxt }"\}|.
  ELSE.
    gv_floc_json = gv_floc_json && |,\{"tplnr":"{ ls_iflot-tplnr }","pltxt":"{ lv_c_pltxt }"\}|.
  ENDIF.
ENDLOOP.
gv_floc_json = gv_floc_json && ']'.

" 2. Work Center Produksi Query (sama dengan isi tcode CR05)
"    Work center maintenance (PMKM*) dikecualikan, work center yang
"    sudah ditandai hapus (LVORM) tidak ditampilkan.
TYPES: BEGIN OF ty_wc_dd,
         arbpl TYPE crhd-arbpl,
         ktext TYPE crtx-ktext,
       END OF ty_wc_dd.
DATA: lt_wc_dd TYPE TABLE OF ty_wc_dd,
      ls_wc_dd TYPE ty_wc_dd.

SELECT c~arbpl, t~ktext
  FROM crhd AS c
  LEFT OUTER JOIN crtx AS t ON t~objty = c~objty
                           AND t~objid = c~objid
                           AND t~spras = @sy-langu
  WHERE c~objty = 'A'
    AND c~werks = @lv_active_plant
    AND c~arbpl NOT LIKE 'PMKM%'
    AND c~lvorm = @space
  INTO TABLE @lt_wc_dd.

SORT lt_wc_dd BY arbpl.

CLEAR: gv_wc_options, gv_wc_json.
gv_wc_options = '<option value="">-- Pilih Work Center Produksi --</option>'.
gv_wc_json    = '['.

DATA: lv_wc_cnt TYPE i VALUE 0.

LOOP AT lt_wc_dd INTO ls_wc_dd.
  lv_wc_cnt = lv_wc_cnt + 1.
  DATA: lv_c_ktext TYPE string.
  lv_c_ktext = ls_wc_dd-ktext.
  REPLACE ALL OCCURRENCES OF '"' IN lv_c_ktext WITH '\"'.

  gv_wc_options = gv_wc_options &&
    |<option value="{ ls_wc_dd-arbpl }">{ ls_wc_dd-arbpl } - { ls_wc_dd-ktext }</option>|.

  IF lv_wc_cnt = 1.
    gv_wc_json = gv_wc_json && |\{"arbpl":"{ ls_wc_dd-arbpl }","ktext":"{ lv_c_ktext }"\}|.
  ELSE.
    gv_wc_json = gv_wc_json && |,\{"arbpl":"{ ls_wc_dd-arbpl }","ktext":"{ lv_c_ktext }"\}|.
  ENDIF.
ENDLOOP.

gv_wc_json = gv_wc_json && ']'.

" 3. Equipment Category Query from T370U (Standar IE01)
TYPES: BEGIN OF ty_eqtyp_dd,
         eqtyp TYPE t370u-eqtyp,
         typtx TYPE t370u-typtx,
       END OF ty_eqtyp_dd.
DATA: lt_eqtyp_dd TYPE TABLE OF ty_eqtyp_dd,
      ls_eqtyp_dd TYPE ty_eqtyp_dd.

SELECT eqtyp, typtx FROM t370u
  WHERE spras = @sy-langu
  ORDER BY eqtyp
  INTO TABLE @lt_eqtyp_dd.

IF lt_eqtyp_dd IS INITIAL.
  SELECT eqtyp, typtx FROM t370u
    WHERE spras = 'E'
    ORDER BY eqtyp
    INTO TABLE @lt_eqtyp_dd.
ENDIF.

IF lt_eqtyp_dd IS INITIAL.
  ls_eqtyp_dd-eqtyp = 'M'. ls_eqtyp_dd-typtx = 'Machines Production'. APPEND ls_eqtyp_dd TO lt_eqtyp_dd.
  ls_eqtyp_dd-eqtyp = 'C'. ls_eqtyp_dd-typtx = 'General Service Equipment'. APPEND ls_eqtyp_dd TO lt_eqtyp_dd.
  ls_eqtyp_dd-eqtyp = 'B'. ls_eqtyp_dd-typtx = 'Construction machinery'. APPEND ls_eqtyp_dd TO lt_eqtyp_dd.
  ls_eqtyp_dd-eqtyp = 'P'. ls_eqtyp_dd-typtx = 'Production resources/tools'. APPEND ls_eqtyp_dd TO lt_eqtyp_dd.
  ls_eqtyp_dd-eqtyp = 'Q'. ls_eqtyp_dd-typtx = 'Test/measurement equipment'. APPEND ls_eqtyp_dd TO lt_eqtyp_dd.
  ls_eqtyp_dd-eqtyp = 'S'. ls_eqtyp_dd-typtx = 'Customer equipment'. APPEND ls_eqtyp_dd TO lt_eqtyp_dd.
  ls_eqtyp_dd-eqtyp = 'T'. ls_eqtyp_dd-typtx = 'Tool Equipment'. APPEND ls_eqtyp_dd TO lt_eqtyp_dd.
  ls_eqtyp_dd-eqtyp = 'G'. ls_eqtyp_dd-typtx = 'GG Equip Category (IS-HT-SW)'. APPEND ls_eqtyp_dd TO lt_eqtyp_dd.
  ls_eqtyp_dd-eqtyp = 'Y'. ls_eqtyp_dd-typtx = 'Machines Production'. APPEND ls_eqtyp_dd TO lt_eqtyp_dd.
  ls_eqtyp_dd-eqtyp = 'Z'. ls_eqtyp_dd-typtx = 'Machines Production'. APPEND ls_eqtyp_dd TO lt_eqtyp_dd.
ENDIF.

CLEAR: gv_eqtyp_options, gv_eqtyp_json.
gv_eqtyp_options = '<option value="">-- Pilih Kategori Mesin / Aset --</option>'.
gv_eqtyp_json = '['.
DATA: lv_eqtyp_cnt TYPE i VALUE 0.

LOOP AT lt_eqtyp_dd INTO ls_eqtyp_dd.
  lv_eqtyp_cnt = lv_eqtyp_cnt + 1.
  DATA: lv_c_typtx TYPE string.
  lv_c_typtx = ls_eqtyp_dd-typtx.
  REPLACE ALL OCCURRENCES OF '"' IN lv_c_typtx WITH '\"'.

  gv_eqtyp_options = gv_eqtyp_options &&
    |<option value="{ ls_eqtyp_dd-eqtyp }">{ ls_eqtyp_dd-eqtyp } - { ls_eqtyp_dd-typtx }</option>|.

  IF lv_eqtyp_cnt = 1.
    gv_eqtyp_json = gv_eqtyp_json && |\{"eqtyp":"{ ls_eqtyp_dd-eqtyp }","typtx":"{ lv_c_typtx }"\}|.
  ELSE.
    gv_eqtyp_json = gv_eqtyp_json && |,\{"eqtyp":"{ ls_eqtyp_dd-eqtyp }","typtx":"{ lv_c_typtx }"\}|.
  ENDIF.
ENDLOOP.
gv_eqtyp_json = gv_eqtyp_json && ']'.
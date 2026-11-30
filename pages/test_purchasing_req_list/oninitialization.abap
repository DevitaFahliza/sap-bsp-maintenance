* =================================================================
* EVENT: ONINITIALIZATION
* =================================================================
* 1. AUTHORIZATION PROTECTION (PURCHASING AND VIEWER ONLY)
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
" Lock opened for Viewer
IF lv_role <> 'PURCHASING' AND lv_role <> 'Purchasing' AND lv_role <> 'VIEWER' AND lv_role <> 'Viewer'.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

* =================================================================
* 2. READ ACTIVE PLANT FROM BROWSER COOKIE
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
* 3. DATA RETRIEVAL & FORMATTING (Filtered by Plant & Date)
* =================================================================
DATA: lv_filter     TYPE string,
      lv_start_val  TYPE string,
      lv_end_val    TYPE string,
      lv_sap_start  TYPE datum,
      lv_sap_end    TYPE datum,
      lv_temp_start TYPE string,
      lv_temp_end   TYPE string.

lv_filter    = request->get_form_field( 'filter' ).
lv_start_val = request->get_form_field( 'filter_start' ).
lv_end_val   = request->get_form_field( 'filter_end' ).

CLEAR gt_pr_list.

" Convert Date Safely
IF lv_start_val IS NOT INITIAL AND lv_end_val IS NOT INITIAL.
  lv_temp_start = lv_start_val.
  lv_temp_end   = lv_end_val.

  REPLACE ALL OCCURRENCES OF '-' IN lv_temp_start WITH ''.
  REPLACE ALL OCCURRENCES OF '-' IN lv_temp_end WITH ''.

  lv_sap_start = lv_temp_start.
  lv_sap_end   = lv_temp_end.
ENDIF.

" Create a temporary local structure table to hold original database data
TYPES: BEGIN OF ty_db_pr,
         aufnr TYPE resb-aufnr,
         ktext TYPE viaufks-ktext,
         rspos TYPE resb-rspos,
         potx1 TYPE resb-potx1,
         saknr TYPE resb-saknr,
         bdmng TYPE resb-bdmng,
         meins TYPE resb-meins,
         banfn TYPE resb-banfn,
         bnfpo TYPE resb-bnfpo, " <--- FIX: Add PR Item Field
         xloek TYPE resb-xloek,
         equnr TYPE viaufks-equnr,
         tplnr TYPE viaufks-tplnr,
       END OF ty_db_pr.

DATA: lt_db_pr TYPE TABLE OF ty_db_pr,
      ls_db_pr TYPE ty_db_pr,
      ls_pr_ui TYPE ty_pr_list,
      lv_ebeln TYPE eban-ebeln,
      lv_pr_deleted TYPE eban-loekz.

" 1. Execute data pull into temporary holding table
IF lv_sap_start IS NOT INITIAL AND lv_sap_end IS NOT INITIAL.
    SELECT a~aufnr, b~ktext, a~rspos, a~potx1, a~saknr, a~bdmng, a~meins, a~banfn, a~bnfpo, a~xloek, b~equnr, b~tplnr
      FROM resb AS a
      INNER JOIN viaufks AS b ON a~aufnr = b~aufnr
      INNER JOIN v_equi  AS c ON b~equnr = c~equnr AND c~datbi = '99991231'
      INTO TABLE @lt_db_pr
      WHERE a~postp = 'N'
        AND a~aufnr <> @space
        AND c~iwerk = @lv_active_plant
        AND b~erdat BETWEEN @lv_sap_start AND @lv_sap_end.
ELSE.
    SELECT a~aufnr, b~ktext, a~rspos, a~potx1, a~saknr, a~bdmng, a~meins, a~banfn, a~bnfpo, a~xloek, b~equnr, b~tplnr
      FROM resb AS a
      INNER JOIN viaufks AS b ON a~aufnr = b~aufnr
      INNER JOIN v_equi  AS c ON b~equnr = c~equnr AND c~datbi = '99991231'
      INTO TABLE @lt_db_pr
      WHERE a~postp = 'N'
        AND a~aufnr <> @space
        AND c~iwerk = @lv_active_plant.
ENDIF.

" GEDUNG: tambahkan komponen dari WO gedung (tanpa equipment, hanya lokasi fungsional)
IF lv_sap_start IS NOT INITIAL AND lv_sap_end IS NOT INITIAL.
    SELECT a~aufnr, b~ktext, a~rspos, a~potx1, a~saknr, a~bdmng, a~meins, a~banfn, a~bnfpo, a~xloek, b~equnr, b~tplnr
      FROM resb AS a
      INNER JOIN viaufks AS b ON a~aufnr = b~aufnr
      APPENDING TABLE @lt_db_pr
      WHERE a~postp = 'N'
        AND a~aufnr <> @space
        AND b~equnr = @space
        AND b~tplnr <> @space
        AND b~iwerk = @lv_active_plant
        AND b~erdat BETWEEN @lv_sap_start AND @lv_sap_end.
ELSE.
    SELECT a~aufnr, b~ktext, a~rspos, a~potx1, a~saknr, a~bdmng, a~meins, a~banfn, a~bnfpo, a~xloek, b~equnr, b~tplnr
      FROM resb AS a
      INNER JOIN viaufks AS b ON a~aufnr = b~aufnr
      APPENDING TABLE @lt_db_pr
      WHERE a~postp = 'N'
        AND a~aufnr <> @space
        AND b~equnr = @space
        AND b~tplnr <> @space
        AND b~iwerk = @lv_active_plant.
ENDIF.

" GEDUNG: nama area lokasi fungsional
TYPES: BEGIN OF ty_floc_txt,
         tplnr TYPE iflotx-tplnr,
         pltxt TYPE iflotx-pltxt,
       END OF ty_floc_txt.
DATA: lt_floc_key TYPE TABLE OF ty_floc_txt,
      lt_floc_txt TYPE SORTED TABLE OF ty_floc_txt WITH NON-UNIQUE KEY tplnr.
LOOP AT lt_db_pr INTO ls_db_pr WHERE equnr IS INITIAL AND tplnr IS NOT INITIAL.
  APPEND VALUE #( tplnr = ls_db_pr-tplnr ) TO lt_floc_key.
ENDLOOP.
SORT lt_floc_key BY tplnr.
DELETE ADJACENT DUPLICATES FROM lt_floc_key COMPARING tplnr.
IF lt_floc_key IS NOT INITIAL.
  SELECT tplnr, pltxt FROM iflotx
    FOR ALL ENTRIES IN @lt_floc_key
    WHERE tplnr = @lt_floc_key-tplnr AND spras = @sy-langu
    INTO TABLE @lt_floc_txt.
ENDIF.

" 2. Loop for Filtering, String Parsing, and Unit Conversion
LOOP AT lt_db_pr INTO ls_db_pr.

  " --- FIND MISSING PR NUMBER IN RESB DUE TO TECO ---
  IF ls_db_pr-banfn IS INITIAL.
    SELECT SINGLE banfn INTO @ls_db_pr-banfn
      FROM ebkn
      WHERE aufnr = @ls_db_pr-aufnr
        AND loekz = @space. " Find PR that hasn't been deleted
  ENDIF.

  " --- PULL EBAN DATA USING THE CORRECT BNFPO ---
  CLEAR: lv_ebeln, lv_pr_deleted.
  IF ls_db_pr-banfn IS NOT INITIAL.
    SELECT SINGLE ebeln, loekz FROM eban INTO (@lv_ebeln, @lv_pr_deleted)
      WHERE banfn = @ls_db_pr-banfn
        AND bnfpo = @ls_db_pr-bnfpo.
  ENDIF.

  " --- FILTER GHOST / CANCELED COMPONENTS ---
  IF ls_db_pr-xloek = 'X' AND ls_db_pr-banfn IS INITIAL.
    CONTINUE.
  ENDIF.

  IF ls_db_pr-xloek = 'X' AND ls_db_pr-banfn IS NOT INITIAL.
    IF lv_pr_deleted = 'X'.
      CONTINUE.
    ENDIF.
  ENDIF.

  " --- DASHBOARD CARD FILTER LOGIC ---
  IF lv_filter IS NOT INITIAL.
    IF lv_filter = 'menunggu' AND ls_db_pr-banfn IS NOT INITIAL.
      CONTINUE.
    ELSEIF ( lv_filter = 'diproses' OR lv_filter = 'selesai' ) AND ls_db_pr-banfn IS INITIAL.
      CONTINUE.
    ELSEIF ls_db_pr-banfn IS NOT INITIAL.
      IF lv_filter = 'diproses' AND lv_ebeln IS NOT INITIAL.
        CONTINUE.
      ELSEIF lv_filter = 'selesai' AND lv_ebeln IS INITIAL.
        CONTINUE.
      ENDIF.
    ENDIF.
  ENDIF.

  " --- FORMAT TO STRING FOR UI ---
  CLEAR ls_pr_ui.
  MOVE-CORRESPONDING ls_db_pr TO ls_pr_ui.

  " GEDUNG: tandai jenis objek dan nama area
  IF ls_db_pr-equnr IS INITIAL AND ls_db_pr-tplnr IS NOT INITIAL.
    ls_pr_ui-objek = 'GEDUNG'.
    READ TABLE lt_floc_txt INTO DATA(ls_ft) WITH KEY tplnr = ls_db_pr-tplnr BINARY SEARCH.
    IF sy-subrc = 0 AND ls_ft-pltxt IS NOT INITIAL.
      ls_pr_ui-lokasi = ls_ft-pltxt.
    ELSE.
      ls_pr_ui-lokasi = ls_db_pr-tplnr.
    ENDIF.
  ELSE.
    ls_pr_ui-objek = 'MESIN'.
  ENDIF.

  " Cast number to string and clear decimals (.000)
  ls_pr_ui-bdmng = ls_db_pr-bdmng.
  CONDENSE ls_pr_ui-bdmng NO-GAPS.

  IF ls_pr_ui-bdmng CS '.' OR ls_pr_ui-bdmng CS ','.
    SHIFT ls_pr_ui-bdmng RIGHT DELETING TRAILING '0'.
    SHIFT ls_pr_ui-bdmng RIGHT DELETING TRAILING '.'.
    SHIFT ls_pr_ui-bdmng RIGHT DELETING TRAILING ','.
    CONDENSE ls_pr_ui-bdmng NO-GAPS.
  ENDIF.

  " Convert internal unit ST to standard PC
  CALL FUNCTION 'CONVERSION_EXIT_CUNIT_OUTPUT'
    EXPORTING
      input          = ls_pr_ui-meins
    IMPORTING
      output         = ls_pr_ui-meins
    EXCEPTIONS
      unit_not_found = 1
      OTHERS         = 2.

  " Insert into the final UI table
  APPEND ls_pr_ui TO gt_pr_list.
ENDLOOP.

" Sort so the latest Work Order always appears at the top of the table
SORT gt_pr_list BY aufnr DESCENDING rspos ASCENDING.
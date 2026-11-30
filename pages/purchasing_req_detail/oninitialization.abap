DATA: lv_secure_nik TYPE string,
      lv_role       TYPE string,
      lv_nama_login TYPE string,
      lv_session    TYPE string,
      ls_user_login TYPE zuser_maint.

lv_session = runtime->session_id.
cl_bsp_server_side_cookie=>get_server_cookie(
  EXPORTING name = 'AUTH_COOKIE' application_name = runtime->application_name application_namespace = runtime->application_namespace username = space session_id = lv_session data_name = 'USER_NIK'
  CHANGING data_value = lv_secure_nik ).

IF lv_secure_nik IS INITIAL.
  " =================================================================
  " CATCH TARGET URL IF SESSION EXPIRES (DEEP LINKING)
  " =================================================================
  DATA: lv_req_uri   TYPE string,
        lv_query     TYPE string,
        lv_full_url  TYPE string,
        lv_login_url TYPE string.

  lv_req_uri = request->get_header_field( '~request_uri' ).
  lv_query   = request->get_header_field( '~query_string' ).

  IF lv_query IS NOT INITIAL.
    lv_full_url = lv_req_uri && '?' && lv_query.
  ELSE.
    lv_full_url = lv_req_uri.
  ENDIF.

  lv_full_url  = cl_http_utility=>escape_url( lv_full_url ).
  lv_login_url = |login.htm?ref={ lv_full_url }|.

  navigation->goto_page( lv_login_url ).
  RETURN.
ENDIF.

SELECT SINGLE * FROM zuser_maint INTO ls_user_login WHERE nik = lv_secure_nik.
lv_role       = ls_user_login-user_role.
lv_nama_login = ls_user_login-nama_karyawan.

IF lv_role <> 'PURCHASING' AND lv_role <> 'Purchasing' AND lv_role <> 'VIEWER' AND lv_role <> 'Viewer'.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

* =================================================================
* PROCESS MATERIAL DETAIL & CHAT DATA
* =================================================================
gv_aufnr = request->get_form_field( 'wo_no' ).
gv_rspos = request->get_form_field( 'item_no' ).

DATA: lv_aufnr_clean TYPE aufnr,
      lv_bdmng_temp  TYPE bdmng,
      lv_equnr_raw   TYPE equnr,
      lv_equnr_clean TYPE equnr,
      lv_gstrs       TYPE dats.

lv_aufnr_clean = gv_aufnr.
CONDENSE lv_aufnr_clean NO-GAPS.

" Fetch WO Header Data (Date & Equipment)
IF lv_aufnr_clean IS NOT INITIAL.
  SELECT SINGLE equnr gstrs
    FROM viaufks
    INTO (lv_equnr_raw, lv_gstrs)
    WHERE aufnr = lv_aufnr_clean.

  " Format WO Date (Start Date)
  IF lv_gstrs IS NOT INITIAL AND lv_gstrs <> '00000000'.
    gv_gstrs = |{ lv_gstrs+6(2) }/{ lv_gstrs+4(2) }/{ lv_gstrs(4) }|.
  ELSE.
    gv_gstrs = '-'.
  ENDIF.

  " Format Equipment Name
  IF lv_equnr_raw IS NOT INITIAL.
    lv_equnr_clean = lv_equnr_raw.
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_equnr_clean IMPORTING output = lv_equnr_clean.

    " Fetch description
    SELECT SINGLE eqktx FROM eqkt INTO gv_eqktx WHERE equnr = lv_equnr_clean AND spras = sy-langu.

    " Fetch inventory number (if any)
    SELECT SINGLE invnr FROM equi INTO gv_invnr WHERE equnr = lv_equnr_clean.

    " Remove leading zero
    SHIFT lv_equnr_raw LEFT DELETING LEADING '0'.
    gv_equnr = lv_equnr_raw.
  ELSE.
    gv_equnr = '-'.
    gv_eqktx = 'No equipment'.
  ENDIF.
ENDIF.

" Fetch specific component data from RESB
IF gv_aufnr IS NOT INITIAL AND gv_rspos IS NOT INITIAL.
  SELECT SINGLE potx1 bdmng meins saknr banfn
    FROM resb
    INTO (gv_potx1, lv_bdmng_temp, gv_meins, gv_saknr, gv_banfn)
    WHERE aufnr = lv_aufnr_clean AND rspos = gv_rspos.

  " After successful query, transfer number to UI String variable
  gv_bdmng = lv_bdmng_temp.
  CONDENSE gv_bdmng NO-GAPS.

  " =================================================================
  " FIX DECIMAL NUMBERS (Changing 4.000 to 4)
  " =================================================================
  IF gv_bdmng CS '.' OR gv_bdmng CS ','.
    SHIFT gv_bdmng RIGHT DELETING TRAILING '0'.
    SHIFT gv_bdmng RIGHT DELETING TRAILING '.'.
    SHIFT gv_bdmng RIGHT DELETING TRAILING ','.
    CONDENSE gv_bdmng NO-GAPS.
  ENDIF.

  " =================================================================
  " FIX UNIT OF MEASURE (CHANGING 'ST' TO 'PC')
  " =================================================================
  CALL FUNCTION 'CONVERSION_EXIT_CUNIT_OUTPUT'
    EXPORTING
      input          = gv_meins
    IMPORTING
      output         = gv_meins
    EXCEPTIONS
      unit_not_found = 1
      OTHERS         = 2.
ENDIF.

" =================================================================
" FETCH PHOTOS & NOTES FROM ZWO_PHOTO
" =================================================================
CLEAR: gv_photo_1, gv_photo_2, gv_photo_note.
DATA: lt_photos TYPE TABLE OF zwo_photo,
      ls_photo  TYPE zwo_photo.

IF lv_aufnr_clean IS NOT INITIAL AND gv_rspos IS NOT INITIAL.
  SELECT * FROM zwo_photo
    INTO TABLE lt_photos
    WHERE aufnr = lv_aufnr_clean
      AND rspos = gv_rspos.

  LOOP AT lt_photos INTO ls_photo.
    IF ls_photo-photo_id = '01'.
      gv_photo_1    = ls_photo-photo_b64.
      gv_photo_note = ls_photo-photo_note.
    ELSEIF ls_photo-photo_id = '02'.
      gv_photo_2    = ls_photo-photo_b64.
    ENDIF.
  ENDLOOP.
ENDIF.

" Fetch Chat Data from ZWO_CHAT
CLEAR gt_chat.
DATA: lt_chat_db TYPE TABLE OF zwo_chat,
      ls_chat_db TYPE zwo_chat,
      ls_chat_ui TYPE ty_chat,
      lv_sender_trim TYPE string,
      lv_login_trim  TYPE string.

SELECT * FROM zwo_chat INTO TABLE lt_chat_db WHERE aufnr = lv_aufnr_clean ORDER BY timestamp ASCENDING.
LOOP AT lt_chat_db INTO ls_chat_db.
  CLEAR ls_chat_ui.
  ls_chat_ui-aufnr    = ls_chat_db-aufnr.
  ls_chat_ui-sender   = ls_chat_db-sender.
  ls_chat_ui-role     = ls_chat_db-role.
  ls_chat_ui-message  = ls_chat_db-message.
  ls_chat_ui-time_fmt = |{ ls_chat_db-timestamp+6(2) }.{ ls_chat_db-timestamp+4(2) }.{ ls_chat_db-timestamp(4) } { ls_chat_db-timestamp+8(2) }:{ ls_chat_db-timestamp+10(2) }|.

  " REMOVE EMPTY SPACES FOR 100% ACCURATE NAME CHECK
  lv_sender_trim = ls_chat_db-sender.
  lv_login_trim  = lv_nama_login.
  CONDENSE lv_sender_trim.
  CONDENSE lv_login_trim.

  IF lv_sender_trim = lv_login_trim.
    ls_chat_ui-is_mine = 'X'.
  ELSE.
    ls_chat_ui-is_mine = ' '.
  ENDIF.

  APPEND ls_chat_ui TO gt_chat.
ENDLOOP.
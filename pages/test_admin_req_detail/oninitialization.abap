* =================================================================
* DEKLARASI VARIABEL LOCAL
* =================================================================
DATA: lv_secure_nik TYPE string,
      lv_role       TYPE string,
      lv_nama_login TYPE string,
      lv_session    TYPE string,
      ls_user_login TYPE zuser_maint. " <-- Use structure for ease & security

* =================================================================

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

" FETCH USER DATA SAFELY TO AVOID MIX-UP
SELECT SINGLE * FROM zuser_maint INTO ls_user_login WHERE nik = lv_secure_nik.
lv_role       = ls_user_login-user_role.
lv_nama_login = ls_user_login-nama_karyawan.
lv_user_role  = ls_user_login-user_role.

" PROTECTION 2: Open access for Viewer
IF lv_role <> 'ADMINISTRATOR' AND lv_role <> 'VIEWER' AND lv_role <> 'Viewer'.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

* =================================================================
* FETCH NOTIFICATION DATA BASED ON URL
* =================================================================
gv_notif = request->get_form_field( 'notif' ).

DATA: lv_qmnum TYPE qmnum.
lv_qmnum = gv_notif.

" Add leading zero (0000...) SAP standard
CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
  EXPORTING input  = lv_qmnum
  IMPORTING output = lv_qmnum.

" Find Notification detail data
SELECT SINGLE * FROM viqmel INTO gs_qmel WHERE qmnum = lv_qmnum.

IF sy-subrc = 0.
  " Fetch Equipment & Inventory Asset data
  CLEAR: gv_invnr, gv_eqktx.
  IF gs_qmel-equnr IS NOT INITIAL.
    SELECT SINGLE invnr FROM equi INTO gv_invnr WHERE equnr = gs_qmel-equnr.
    SELECT SINGLE eqktx FROM eqkt INTO gv_eqktx WHERE equnr = gs_qmel-equnr AND spras = sy-langu.
  ENDIF.

  " Determine Status Label & Badge Color
  IF gs_qmel-aufnr IS INITIAL.
    gv_status_teks  = 'OPEN (Waiting to be Processed)'.
    gv_status_color = 'bg-rose-50 text-rose-600 border border-rose-200'.
  ELSE.
    gv_status_teks  = 'PROCESSED (Converted to WO)'.
    gv_status_color = 'bg-emerald-50 text-emerald-600 border border-emerald-200'.
  ENDIF.
ELSE.
  " If data not found
  gv_status_teks = 'NOT FOUND'.
ENDIF.

* =================================================================
* READ PHOTO & NOTE DATA FROM ZWO_PHOTO TABLE
* =================================================================
CLEAR: gv_photo_1, gv_photo_2, gv_photo_note.
DATA: lt_photos TYPE TABLE OF zwo_photo,
      ls_photo  TYPE zwo_photo.

SELECT * FROM zwo_photo
  INTO TABLE lt_photos
  WHERE aufnr = lv_qmnum.

LOOP AT lt_photos INTO ls_photo.
  IF ls_photo-photo_id = '01'.
    gv_photo_1    = ls_photo-photo_b64.
    gv_photo_note = ls_photo-photo_note.
  ELSEIF ls_photo-photo_id = '02'.
    gv_photo_2    = ls_photo-photo_b64.
  ENDIF.
ENDLOOP.

* =================================================================
* READ CHAT DATA FROM ZWO_CHAT TABLE (USING QMNUM AS KEY)
* =================================================================
CLEAR gt_chat.
DATA: lt_chat_db TYPE TABLE OF zwo_chat,
      ls_chat_db TYPE zwo_chat,
      ls_chat_ui TYPE ty_chat,
      lv_sender_trim TYPE string,
      lv_login_trim  TYPE string.

SELECT * FROM zwo_chat INTO TABLE lt_chat_db WHERE aufnr = lv_qmnum ORDER BY timestamp ASCENDING.
LOOP AT lt_chat_db INTO ls_chat_db.
  CLEAR ls_chat_ui.
  ls_chat_ui-aufnr   = ls_chat_db-aufnr.
  ls_chat_ui-sender  = ls_chat_db-sender.
  ls_chat_ui-role    = ls_chat_db-role.
  ls_chat_ui-message = ls_chat_db-message.
  ls_chat_ui-time_fmt = |{ ls_chat_db-timestamp+6(2) }.{ ls_chat_db-timestamp+4(2) }.{ ls_chat_db-timestamp(4) } { ls_chat_db-timestamp+8(2) }:{ ls_chat_db-timestamp+10(2) }|.

  " REMOVE EMPTY SPACES FOR 100% ACCURATE NAME CHECK
  lv_sender_trim = ls_chat_db-sender.
  lv_login_trim  = lv_nama_login.
  CONDENSE lv_sender_trim.
  CONDENSE lv_login_trim.

  " CHAT BUBBLE LOGIC (RIGHT = BLUE, LEFT = WHITE)
  IF lv_sender_trim = lv_login_trim.
    ls_chat_ui-is_mine = 'X'.
  ELSE.
    ls_chat_ui-is_mine = ' '.
  ENDIF.

  APPEND ls_chat_ui TO gt_chat.
ENDLOOP.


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

SELECT SINGLE user_role INTO lv_role FROM zuser_maint WHERE nik = lv_secure_nik.
IF lv_role <> 'REQUESTER' AND lv_role <> 'Requester'.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

* =================================================================
* BACA ACTIVE PLANT DARI BROWSER COOKIE
* =================================================================
DATA: lv_active_plant TYPE string.
request->get_cookie( EXPORTING name = 'ACTIVE_PLANT' IMPORTING value = lv_active_plant ).

IF lv_active_plant IS INITIAL.
  DATA: lv_auth_plant TYPE string, lt_plants TYPE TABLE OF string.
  SELECT SINGLE auth_plant FROM zuser_maint INTO lv_auth_plant WHERE nik = lv_secure_nik.
  IF sy-subrc = 0 AND lv_auth_plant IS NOT INITIAL.
    REPLACE ALL OCCURRENCES OF ` ` IN lv_auth_plant WITH ``.
    SPLIT lv_auth_plant AT ',' INTO TABLE lt_plants.
    READ TABLE lt_plants INTO lv_active_plant INDEX 1.
  ENDIF.
ENDIF.

* =================================================================
* BACA NAMA REQUESTER
* =================================================================
DATA: lv_rep_char    TYPE char12,
      lv_reporter_nm TYPE string.

SELECT SINGLE ename FROM pa0001 INTO lv_reporter_nm
  WHERE pernr = lv_secure_nik AND endda >= sy-datum AND begda <= sy-datum.
IF sy-subrc = 0 AND lv_reporter_nm IS NOT INITIAL.
  lv_rep_char = lv_reporter_nm.
ELSE.
  lv_rep_char = lv_secure_nik.
ENDIF.

* =================================================================
* HITUNG JUMLAH TIKET UNTUK DASHBOARD CARD
* =================================================================
TYPES: BEGIN OF ty_notif,
         qmnum TYPE qmnum,
         equnr TYPE equnr,
         tplnr TYPE tplnr,
       END OF ty_notif.

DATA: lt_notif  TYPE TABLE OF ty_notif,
      ls_notif  TYPE ty_notif.

SELECT qmnum equnr tplnr INTO CORRESPONDING FIELDS OF TABLE lt_notif
  FROM viqmel
  WHERE qmart  = 'Z1'
    AND qmnam  = lv_rep_char
    AND iwerk  = lv_active_plant.

DATA: lv_count_pending  TYPE i VALUE 0,
      lv_count_progress TYPE i VALUE 0,
      lv_count_done     TYPE i VALUE 0,
      lv_aufnr_check    TYPE aufnr,
      lv_objnr_check    TYPE j_objnr,
      lv_sys_status     TYPE bsvx-sttxt,
      lv_is_gdg         TYPE abap_bool,
      lv_count_pend_g   TYPE i VALUE 0,
      lv_count_prog_g   TYPE i VALUE 0,
      lv_count_done_g   TYPE i VALUE 0.

LOOP AT lt_notif INTO ls_notif.
  CLEAR: lv_aufnr_check, lv_objnr_check, lv_sys_status.

  " GEDUNG: laporan tanpa equipment, hanya lokasi fungsional
  lv_is_gdg = abap_false.
  IF ls_notif-equnr IS INITIAL AND ls_notif-tplnr IS NOT INITIAL.
    lv_is_gdg = abap_true.
  ENDIF.

  SELECT SINGLE aufnr objnr FROM viaufks INTO (lv_aufnr_check, lv_objnr_check)
    WHERE qmnum = ls_notif-qmnum.

  IF lv_aufnr_check IS INITIAL.
    lv_count_pending = lv_count_pending + 1.
    IF lv_is_gdg = abap_true.
      lv_count_pend_g = lv_count_pend_g + 1.
    ENDIF.
  ELSE.
    CALL FUNCTION 'STATUS_TEXT_EDIT'
      EXPORTING
        objnr       = lv_objnr_check
        only_active = 'X'
        spras       = sy-langu
      IMPORTING
        line        = lv_sys_status.

    IF lv_sys_status CS 'TECO'.
      lv_count_done = lv_count_done + 1.
      IF lv_is_gdg = abap_true.
        lv_count_done_g = lv_count_done_g + 1.
      ENDIF.
    ELSE.
      lv_count_progress = lv_count_progress + 1.
      IF lv_is_gdg = abap_true.
        lv_count_prog_g = lv_count_prog_g + 1.
      ENDIF.
    ENDIF.
  ENDIF.
ENDLOOP.

gv_pending  = lv_count_pending.
gv_progress = lv_count_progress.
gv_done     = lv_count_done.

gv_pending_g  = lv_count_pend_g.
gv_progress_g = lv_count_prog_g.
gv_done_g     = lv_count_done_g.

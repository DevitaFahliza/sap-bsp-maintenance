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

* =================================================================
* 1. BACA ACTIVE PLANT DARI BROWSER COOKIE
* =================================================================
DATA: lv_active_plant TYPE string.
request->get_cookie( EXPORTING name = 'ACTIVE_PLANT' IMPORTING value = lv_active_plant ).

" Fallback pengaman jika cookie kosong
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
* 2. AMBIL DATA WO KHUSUS MILIK REQUESTER (DIFILTER SESUAI PLANT & TANGGAL)
* =================================================================
DATA: lv_search_pattern TYPE string,
      lv_search_input   TYPE string,
      lv_pernr          TYPE p_pernr,
      lv_reporter_nm    TYPE string,
      lv_rep_char       TYPE char12,
      lv_start_val      TYPE string,
      lv_end_val        TYPE string,
      lv_sap_start      TYPE datum,
      lv_sap_end        TYPE datum,
      lv_temp_start     TYPE string, " <--- Variabel bantuan string
      lv_temp_end       TYPE string. " <--- Variabel bantuan string

" ---> TAMBAHAN: TANGKAP INPUT TANGGAL DARI FORM FILTER <---
lv_start_val = request->get_form_field( 'filter_start' ).
lv_end_val   = request->get_form_field( 'filter_end' ).

IF lv_start_val IS NOT INITIAL AND lv_end_val IS NOT INITIAL.
  " Simpan di variabel string sementara biar formatnya nggak dipotong otomatis
  lv_temp_start = lv_start_val.
  lv_temp_end   = lv_end_val.

  " Hilangkan strip
  REPLACE ALL OCCURRENCES OF '-' IN lv_temp_start WITH ''.
  REPLACE ALL OCCURRENCES OF '-' IN lv_temp_end WITH ''.

  " Setelah format YYYYMMDD, lempar ke datum
  lv_sap_start = lv_temp_start.
  lv_sap_end   = lv_temp_end.
ENDIF.

" Dapatkan Identitas Requester (Persis seperti saat Create Notif)
lv_pernr = lv_secure_nik.
CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
  EXPORTING input  = lv_pernr
  IMPORTING output = lv_pernr.

SELECT SINGLE ename FROM pa0001 INTO lv_reporter_nm
  WHERE pernr = lv_pernr
    AND endda >= sy-datum
    AND begda <= sy-datum.

IF sy-subrc = 0 AND lv_reporter_nm IS NOT INITIAL.
  lv_rep_char = lv_reporter_nm. " Nama dipotong max 12 char sesuai standar QMEL
ELSE.
  lv_rep_char = lv_secure_nik.
ENDIF.

" Cari Semua Nomor Notifikasi (QMNUM) yang Dilaporkan oleh Requester Ini
TYPES: BEGIN OF ty_qmel,
         qmnum TYPE qmnum,
       END OF ty_qmel.
DATA: lt_qmel TYPE STANDARD TABLE OF ty_qmel.

SELECT qmnum FROM qmel INTO TABLE lt_qmel
  WHERE qmnam = lv_rep_char.

" Filter Work Order Berdasarkan Notifikasi Tersebut
lv_search_input = request->get_form_field( 'server_search' ).

IF lt_qmel[] IS NOT INITIAL.
  " Tarik HANYA Work Order yang punya nomor notifikasi milik Requester DAN SATU PLANT!
  " ---> TAMBAHAN: INJEKSI FILTER TANGGAL (ERDAT) JIKA ADA <---
  IF lv_sap_start IS NOT INITIAL AND lv_sap_end IS NOT INITIAL.
      SELECT * FROM viaufks INTO TABLE gt_wo
        FOR ALL ENTRIES IN lt_qmel
        WHERE qmnum = lt_qmel-qmnum
          AND auart IN ('Z001', 'Z002')
          AND ( equnr <> space OR tplnr <> space )
          AND werks = lv_active_plant
          AND erdat BETWEEN lv_sap_start AND lv_sap_end.
  ELSE.
      SELECT * FROM viaufks INTO TABLE gt_wo
        FOR ALL ENTRIES IN lt_qmel
        WHERE qmnum = lt_qmel-qmnum
          AND auart IN ('Z001', 'Z002')
          AND ( equnr <> space OR tplnr <> space )
          AND werks = lv_active_plant.
  ENDIF.

  " Jika Requester menggunakan fitur Search Bar
  IF lv_search_input IS NOT INITIAL.

    LOOP AT gt_wo INTO gs_wo.
      " Gunakan NS (Not contains String)
      " Jika kata pencarian TIDAK ADA di aufnr, DAN TIDAK ADA di ktext, DAN TIDAK ADA di equnr, DAN TIDAK ADA di tplnr
      IF gs_wo-aufnr NS lv_search_input AND
         gs_wo-ktext NS lv_search_input AND
         gs_wo-equnr NS lv_search_input AND
         gs_wo-tplnr NS lv_search_input.

        " Hapus dari tabel jika tidak cocok
        DELETE gt_wo INDEX sy-tabix.
      ENDIF.
    ENDLOOP.

  ENDIF.

  " Urutkan data dari yang paling baru
  SORT gt_wo BY erdat DESCENDING aufnr DESCENDING.
ELSE.
  " Kosongkan tabel jika Requester belum pernah buat laporan sama sekali
  CLEAR gt_wo.
ENDIF.


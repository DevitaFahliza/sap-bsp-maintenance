* =================================================================
* 1. PROTEKSI AUTHORIZATION (KHUSUS PURCHASING)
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
IF lv_role <> 'PURCHASING' AND lv_role <> 'Purchasing'.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

* =================================================================
* 2. BACA ACTIVE PLANT DARI BROWSER COOKIE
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
* 3. MENGHITUNG STATISTIK REAL (SINKRON DENGAN LIST)
* =================================================================
DATA: lv_ebeln  TYPE ebeln.

" Struktur lokal sementara buat nampung data
TYPES: BEGIN OF ty_db_pr,
         aufnr TYPE resb-aufnr,
         banfn TYPE resb-banfn,
         xloek TYPE resb-xloek,
         equnr TYPE viaufks-equnr,
         tplnr TYPE viaufks-tplnr,
       END OF ty_db_pr.
DATA: lt_db_pr TYPE TABLE OF ty_db_pr,
      ls_db_pr TYPE ty_db_pr.

" Reset angka dari nol
CLEAR: gv_menunggu_pr, gv_sedang_diproses, gv_po_diterbitkan.
CLEAR: gv_menunggu_pr_g, gv_sedang_diproses_g, gv_po_diterbitkan_g.
DATA: lv_is_gdg TYPE abap_bool.

" Ambil semua komponen Non-Stock yang terkait dengan Plant aktif
SELECT a~aufnr, a~banfn, a~xloek, b~equnr, b~tplnr
  FROM resb AS a
  INNER JOIN viaufks AS b ON a~aufnr = b~aufnr
  INNER JOIN v_equi  AS c ON b~equnr = c~equnr AND c~datbi = '99991231'
  INTO TABLE @lt_db_pr
  WHERE a~postp = 'N'
    AND a~aufnr <> @space
    AND c~iwerk = @lv_active_plant.

" GEDUNG: tambahkan komponen dari WO gedung (tanpa equipment, hanya lokasi fungsional)
SELECT a~aufnr, a~banfn, a~xloek, b~equnr, b~tplnr
  FROM resb AS a
  INNER JOIN viaufks AS b ON a~aufnr = b~aufnr
  APPENDING TABLE @lt_db_pr
  WHERE a~postp = 'N'
    AND a~aufnr <> @space
    AND b~equnr = @space
    AND b~tplnr <> @space
    AND b~iwerk = @lv_active_plant.

LOOP AT lt_db_pr INTO ls_db_pr.

  " --- CARI NOMOR PR YANG HILANG (Persis seperti logika di List) ---
  IF ls_db_pr-banfn IS INITIAL.
    SELECT SINGLE banfn INTO @ls_db_pr-banfn
      FROM ebkn
      WHERE aufnr = @ls_db_pr-aufnr
        AND loekz = @space.
  ENDIF.

  " --- BUANG KOMPONEN GHOST / DELETE ---
  IF ls_db_pr-xloek = 'X' AND ls_db_pr-banfn IS INITIAL.
    CONTINUE. " Lewati, jangan dihitung
  ENDIF.

  " --- GEDUNG: WO tanpa equipment, hanya lokasi fungsional ---
  lv_is_gdg = abap_false.
  IF ls_db_pr-equnr IS INITIAL AND ls_db_pr-tplnr IS NOT INITIAL.
    lv_is_gdg = abap_true.
  ENDIF.

  " --- HITUNG STATISTIK ---
  IF ls_db_pr-banfn IS INITIAL.
    " Jika nomor PR kosong
    gv_menunggu_pr = gv_menunggu_pr + 1.
    IF lv_is_gdg = abap_true.
      gv_menunggu_pr_g = gv_menunggu_pr_g + 1.
    ENDIF.
  ELSE.
    " Jika PR ada, cek apakah sudah jadi PO di tabel EBAN
    CLEAR lv_ebeln.
    SELECT SINGLE ebeln FROM eban INTO lv_ebeln
      WHERE banfn = ls_db_pr-banfn.

    IF lv_ebeln IS INITIAL.
      " PR ada, tapi PO belum dibuat (Menunggu Action Purchasing)
      gv_sedang_diproses = gv_sedang_diproses + 1.
      IF lv_is_gdg = abap_true.
        gv_sedang_diproses_g = gv_sedang_diproses_g + 1.
      ENDIF.
    ELSE.
      " PO sudah diterbitkan
      gv_po_diterbitkan = gv_po_diterbitkan + 1.
      IF lv_is_gdg = abap_true.
        gv_po_diterbitkan_g = gv_po_diterbitkan_g + 1.
      ENDIF.
    ENDIF.
  ENDIF.

ENDLOOP.
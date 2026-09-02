DATA: lv_secure_nik TYPE string, lv_role TYPE string.
cl_bsp_server_side_cookie=>get_server_cookie( EXPORTING name = 'AUTH_COOKIE' application_name = runtime->application_name application_namespace = runtime->application_namespace username = space session_id = runtime->session_id data_name = 'USER_NIK'
CHANGING data_value = lv_secure_nik ).
IF lv_secure_nik IS INITIAL. navigation->goto_page( 'login.htm' ). RETURN. ENDIF.

gv_wc_code = request->get_form_field( 'wc' ).
IF gv_wc_code IS INITIAL. navigation->goto_page( 'admin_wc_list.htm' ). RETURN. ENDIF.

DATA: lv_active_plant TYPE string.
request->get_cookie( EXPORTING name = 'ACTIVE_PLANT' IMPORTING value = lv_active_plant ).
IF lv_active_plant IS INITIAL. lv_active_plant = '1000'. ENDIF.

CASE lv_active_plant.
  WHEN '1000'. gv_plant_label = 'KMI 1'.
  WHEN '2000'. gv_plant_label = 'KMI 2'.
  WHEN '3000'. gv_plant_label = 'KMI 3'.
  WHEN OTHERS. gv_plant_label = lv_active_plant.
ENDCASE.

" =========================================================================
" 1. SUPER-FALLBACK AMBIL NAMA WORK CENTER (4 TINGKAT ANTI-KOSONG)
" =========================================================================
CLEAR gv_wc_name.

" Lapis 1: Cari di tabel teks resmi Work Center (CRTX) sesuai bahasa login user
SELECT SINGLE t~ktext INTO @gv_wc_name
  FROM crhd AS c
  INNER JOIN crtx AS t ON t~objty = c~objty AND t~objid = c~objid AND t~spras = @sy-langu
  WHERE c~objty = 'A' AND c~arbpl = @gv_wc_code.

" Lapis 2: Jika kosong (misal teksnya diisi dlm bhs Inggris padahal login bhs Indonesia)
IF gv_wc_name IS INITIAL.
  SELECT SINGLE t~ktext INTO @gv_wc_name
    FROM crhd AS c
    INNER JOIN crtx AS t ON t~objty = c~objty AND t~objid = c~objid
    WHERE c~objty = 'A' AND c~arbpl = @gv_wc_code.
ENDIF.

" Lapis 3: Jika di CRTX tidak ada, coba tarik dari Object OM Infotype 1000
IF gv_wc_name IS INITIAL.
  SELECT SINGLE stext INTO @gv_wc_name FROM hrp1000
    WHERE otype = 'A' AND short = @gv_wc_code
      AND begda <= @sy-datum AND endda >= @sy-datum.
ENDIF.

" Lapis 4: Jika saat bikin Work Center di CR01 deskripsinya beneran dikosongi
IF gv_wc_name IS INITIAL.
  gv_wc_name = |Unit Kerja { gv_wc_code } (Tanpa Deskripsi)|.
ENDIF.

DATA: lv_om_id TYPE hrp1000-objid.
SELECT SINGLE objid INTO lv_om_id FROM hrp1000
  WHERE otype = 'A' AND short = gv_wc_code AND begda <= sy-datum AND endda >= sy-datum.

" =========================================================================
" 2. AMBIL PERSONIL YANG SUDAH MASUK DI REGU INI
" =========================================================================
TYPES: BEGIN OF ty_emp, pernr TYPE pa0001-pernr, ename TYPE pa0001-ename, END OF ty_emp.
DATA: lt_assigned_id TYPE TABLE OF pa0001-pernr,
      lv_pernr       TYPE pa0001-pernr,
      lt_emp_in      TYPE TABLE OF ty_emp,
      ls_emp         TYPE ty_emp.

IF lv_om_id IS NOT INITIAL.
  DATA: lt_sobid TYPE TABLE OF hrp1001-sobid.
  SELECT sobid INTO TABLE @lt_sobid FROM hrp1001
    WHERE otype = 'A' AND objid = @lv_om_id AND relat = '008' AND sclas = 'P'
      AND begda <= @sy-datum AND endda >= @sy-datum.

  LOOP AT lt_sobid INTO DATA(lv_sobid_str).
    lv_pernr = lv_sobid_str(8).
    APPEND lv_pernr TO lt_assigned_id.
  ENDLOOP.
ENDIF.

CLEAR gv_assigned_html.
IF lt_assigned_id IS NOT INITIAL.
  SELECT pernr, ename INTO TABLE @lt_emp_in FROM pa0001
    FOR ALL ENTRIES IN @lt_assigned_id
    WHERE pernr = @lt_assigned_id-table_line
      AND begda <= @sy-datum AND endda >= @sy-datum.

  SORT lt_emp_in BY ename.

  LOOP AT lt_emp_in INTO ls_emp.
    DATA(lv_clean_nik) = ls_emp-pernr. SHIFT lv_clean_nik LEFT DELETING LEADING '0'.

    gv_assigned_html = gv_assigned_html &&
      |<div class="flex items-center justify-between p-3.5 bg-white border border-slate-200 rounded-xl shadow-2xs hover:border-blue-400 transition-all">| &&
      |<div class="flex items-center gap-3">| &&
      |<div class="w-10 h-10 rounded-lg bg-blue-50 border border-blue-100 text-blue-600 font-extrabold flex items-center justify-center text-sm">{ ls_emp-ename(1) }</div>| &&
      |<div><p class="font-extrabold text-slate-800 text-sm m-0 leading-tight">{ ls_emp-ename }</p>| &&
      |<span class="text-xs font-bold text-slate-400">NIK: { lv_clean_nik }</span></div></div>| &&
      |<button type="button" onclick="confirmRemove('{ ls_emp-pernr }', '{ ls_emp-ename }')" | &&
      |class="w-8 h-8 bg-slate-50 hover:bg-rose-50 text-slate-400 hover:text-rose-600 border border-slate-200 rounded-lg flex items-center justify-center transition-colors">| &&
      |<i class="fas fa-trash-alt text-xs"></i></button>| &&
      |</div>|.
  ENDLOOP.
ELSE.
  gv_assigned_html =
    |<div class="col-span-full p-10 text-center bg-slate-50 rounded-2xl border-2 border-dashed border-slate-200">| &&
    |<i class="fas fa-user-slash text-3xl text-slate-300 mb-2 block"></i>| &&
    |<p class="text-slate-600 font-extrabold text-sm">Regu ini masih kosong</p>| &&
    |<span class="text-xs font-medium text-slate-400">Pilih teknisi di panel kiri, lalu klik Add to Team</span></div>|.
ENDIF.

" =========================================================================
" 3. KANDIDAT DROPDOWN (Bebas ditarik asalkan belum ada di WC INI)
" =========================================================================
DATA: lt_all_mekanik TYPE TABLE OF ty_emp.

SELECT a~pernr, a~ename
  FROM pa0001 AS a
  INNER JOIN pa0000 AS b ON b~pernr = a~pernr AND b~begda <= @sy-datum AND b~endda >= @sy-datum
  INTO TABLE @lt_all_mekanik
  WHERE a~begda <= @sy-datum AND a~endda >= @sy-datum
    AND b~stat2 = '3'.

SORT lt_all_mekanik BY ename.

CLEAR gv_candidate_opts.
LOOP AT lt_all_mekanik INTO ls_emp.
  " KUNCI POLIGAMI: Cukup hindari kalau dia SUDAH TERDAFTAR DI REGUNYA SENDIRI!
  " Kalau dia ada di Work Center sebelah, TETAP DIIZINKAN MUNCUL DI DROPDOWN.
  READ TABLE lt_assigned_id TRANSPORTING NO FIELDS WITH KEY table_line = ls_emp-pernr.
  IF sy-subrc = 0. CONTINUE. ENDIF.

  lv_clean_nik = ls_emp-pernr. SHIFT lv_clean_nik LEFT DELETING LEADING '0'.
  gv_candidate_opts = gv_candidate_opts && |<option value="{ ls_emp-pernr }">{ ls_emp-ename } ({ lv_clean_nik })</option>|.
ENDLOOP.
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

" =================================================================
" 1. TARIK DATA EQUIPMENT DARI V_EQUI, EQKT, EQUI, IFLOTX
" =================================================================
TYPES: BEGIN OF ty_equi_db,
         equnr TYPE equnr,
         eqktx TYPE ktx01,
         ppsid TYPE crhd-objid,
         invnr TYPE equi-invnr,
         iwerk TYPE iwerk,
         tplnr TYPE iflot-tplnr,
         pltxt TYPE pltxt,
         objnr TYPE j_objnr,
       END OF ty_equi_db.
DATA: lt_equi_db TYPE TABLE OF ty_equi_db.

SELECT a~equnr, b~eqktx, a~ppsid, c~invnr, a~iwerk, a~tplnr, d~pltxt, a~objnr
  FROM v_equi AS a
  LEFT OUTER JOIN eqkt AS b ON a~equnr = b~equnr AND b~spras = @sy-langu
  LEFT OUTER JOIN equi AS c ON a~equnr = c~equnr
  LEFT OUTER JOIN iflotx AS d ON a~tplnr = d~tplnr AND d~spras = @sy-langu
  WHERE a~datbi = '99991231'
    AND a~iwerk = @lv_active_plant
    " Sembunyikan equipment yang sudah DLFL (I0076).
    " Equipment INAC (I0320) tetap diambil -> ditampilkan di tab "Tidak Aktif"
    AND NOT EXISTS ( SELECT objnr FROM jest
                      WHERE objnr = a~objnr
                        AND stat = 'I0076'
                        AND inact = @space )
  INTO TABLE @lt_equi_db.

" Daftar equipment berstatus INAC (Inactive)
TYPES: BEGIN OF ty_inac_key,
         objnr TYPE j_objnr,
       END OF ty_inac_key.
DATA: lt_inac_objnr TYPE SORTED TABLE OF ty_inac_key WITH UNIQUE KEY objnr.
IF lt_equi_db IS NOT INITIAL.
  SELECT DISTINCT objnr FROM jest
    FOR ALL ENTRIES IN @lt_equi_db
    WHERE objnr = @lt_equi_db-objnr
      AND stat  = 'I0320'
      AND inact = @space
    INTO TABLE @lt_inac_objnr.
ENDIF.

" =================================================================
" 2. TARIK WORK ORDER AKTIF UNTUK MENGETAHUI STATUS PERBAIKAN
" =================================================================
TYPES: BEGIN OF ty_active_wo,
         aufnr TYPE viaufks-aufnr,
         equnr TYPE viaufks-equnr,
         ktext TYPE viaufks-ktext,
         objnr TYPE viaufks-objnr,
         auart TYPE viaufks-auart,
       END OF ty_active_wo.
DATA: lt_active_wo TYPE TABLE OF ty_active_wo.

SELECT aufnr, equnr, ktext, objnr, auart
  FROM viaufks
  WHERE werks = @lv_active_plant
    AND equnr <> @space
    AND ( auart = 'Z001' OR auart = 'Z002' )
    AND idat2 = '00000000'
  INTO TABLE @lt_active_wo.

" Map Equnr -> Active WO
TYPES: BEGIN OF ty_wo_map,
         equnr TYPE equnr,
         aufnr TYPE viaufks-aufnr,
         auart TYPE viaufks-auart,
         ktext TYPE viaufks-ktext,
       END OF ty_wo_map.
DATA: lt_wo_map TYPE SORTED TABLE OF ty_wo_map WITH NON-UNIQUE KEY equnr,
      ls_wm     TYPE ty_wo_map.

LOOP AT lt_active_wo INTO DATA(ls_awo).
  DATA: lv_sys_stat TYPE bsvx-sttxt.
  CALL FUNCTION 'STATUS_TEXT_EDIT'
    EXPORTING
      objnr       = ls_awo-objnr
      only_active = 'X'
      spras       = sy-langu
    IMPORTING
      line        = lv_sys_stat.

  IF NOT lv_sys_stat CS 'TECO' AND NOT lv_sys_stat CS 'DLFL' AND NOT lv_sys_stat CS 'CLSD'.
    CLEAR ls_wm.
    ls_wm-equnr = ls_awo-equnr.
    ls_wm-aufnr = ls_awo-aufnr.
    ls_wm-auart = ls_awo-auart.
    ls_wm-ktext = ls_awo-ktext.
    INSERT ls_wm INTO TABLE lt_wo_map.
  ENDIF.
ENDLOOP.

" =================================================================
" 3. OLAH DATA, FILTERING & GENERATE TABEL ROW HTML
" =================================================================
DATA: lv_c_tot      TYPE i VALUE 0,
      lv_c_prod     TYPE i VALUE 0,
      lv_c_forklift TYPE i VALUE 0,
      lv_c_repair   TYPE i VALUE 0.

CLEAR gv_asset_rows_html.

TYPES: BEGIN OF ty_asset_item,
         equnr       TYPE equnr,
         disp_code   TYPE string,
         name        TYPE string,
         cat_code    TYPE string,
         cat_badge   TYPE string,
         floc_code   TYPE string,
         floc_name   TYPE string,
         status_html TYPE string,
         has_repair  TYPE abap_bool,
       END OF ty_asset_item.
DATA: lt_asset_items TYPE TABLE OF ty_asset_item,
      ls_asset       TYPE ty_asset_item.

LOOP AT lt_equi_db INTO DATA(ls_eq).
  DATA: lv_chk_txt  TYPE string,
        lv_chk_code TYPE string,
        lv_clean_eq TYPE string.

  lv_chk_txt  = ls_eq-eqktx. TRANSLATE lv_chk_txt TO UPPER CASE.
  lv_chk_code = ls_eq-invnr. TRANSLATE lv_chk_code TO UPPER CASE.
  lv_clean_eq = ls_eq-equnr. SHIFT lv_clean_eq LEFT DELETING LEADING '0'.

  " Filter perkakas kecil / tim maintenance / akun departemen
  IF lv_chk_code CP 'TPM*' OR lv_chk_code CP 'TK*' OR lv_chk_code CP '3GT*'
     OR lv_chk_code CP '3ST*' OR lv_chk_code CP 'SG*' OR lv_chk_code CP '3MF*'
     OR lv_chk_code CP 'MF*' OR lv_chk_code CP 'GD*' OR lv_chk_code CP 'PM*'
     OR lv_chk_code CP '100017*' OR lv_clean_eq CP '100017*'.
    CONTINUE.
  ENDIF.

  " Filter master tanpa nama / hanya angka
  IF ls_eq-eqktx IS INITIAL OR ls_eq-eqktx CO '0123456789 '
     OR ls_eq-eqktx = ls_eq-equnr OR ls_eq-eqktx = lv_clean_eq.
    CONTINUE.
  ENDIF.

  " Filter status tidak terpakai
  IF lv_chk_txt CS 'NOT USE' OR lv_chk_txt CS 'NOT IN USE' OR lv_chk_txt CS 'NOTUSED'
     OR lv_chk_txt CS 'SCRAP' OR lv_chk_txt CS 'RUSAK' OR lv_chk_txt CS 'TIDAK DIPAKAI'
     OR lv_chk_txt CS 'AFKIR' OR lv_chk_txt CS 'BEKAS' OR lv_chk_txt CS 'DISMANTLE'.
    CONTINUE.
  ENDIF.

  " Filter consumable
  IF lv_chk_txt CS 'AIR DUSTER' OR lv_chk_txt CS 'DUSTER' OR lv_chk_txt CS 'SKETMAT'
     OR lv_chk_txt CS 'SIGMAT' OR lv_chk_txt CS 'CALIPER' OR lv_chk_txt CS 'SPRAY GUN'
     OR lv_chk_txt CS 'SPRAYGUN' OR lv_chk_txt CS 'TEMBAK PAKU' OR lv_chk_txt CS 'STAPLER'
     OR lv_chk_txt CS 'PLANING KMI' OR lv_chk_txt CS 'ROUTER KMI' OR lv_chk_txt CS 'SAWING KMI'.
    CONTINUE.
  ENDIF.

  CLEAR ls_asset.
  ls_asset-equnr = ls_eq-equnr.
  ls_asset-name  = ls_eq-eqktx.

  IF ls_eq-invnr IS NOT INITIAL.
    ls_asset-disp_code = ls_eq-invnr.
  ELSE.
    ls_asset-disp_code = lv_clean_eq.
  ENDIF.

  " Tentukan Kategori Mesin
  IF lv_chk_code CP 'FL*' OR lv_chk_txt CS 'FORKLIFT' OR lv_chk_txt CS 'TOYOTA FD' OR lv_chk_txt CS 'REACH TRUCK'.
    ls_asset-cat_code = 'FORKLIFT'.
    ls_asset-cat_badge =
      '<span class="px-2.5 py-1 rounded-full text-[11px] font-extrabold bg-amber-50 text-amber-700 ' &&
      'border border-amber-200 whitespace-nowrap"><i class="fas fa-truck-ramp-box mr-1"></i> Forklift</span>'.
    lv_c_forklift = lv_c_forklift + 1.
  ELSEIF lv_chk_code CP 'MK*' OR lv_chk_txt CS 'BOILER' OR lv_chk_txt CS 'KILN' OR lv_chk_txt CS 'COMPRESSOR'.
    ls_asset-cat_code = 'UTILITY'.
    ls_asset-cat_badge =
      '<span class="px-2.5 py-1 rounded-full text-[11px] font-extrabold bg-indigo-50 text-indigo-700 ' &&
      'border border-indigo-200 whitespace-nowrap"><i class="fas fa-industry mr-1"></i> Utility & Kayu</span>'.
    lv_c_prod = lv_c_prod + 1.
  ELSEIF lv_chk_txt CS 'WELDING' OR lv_chk_txt CS 'LAS' OR lv_chk_txt CS 'TRAFO'.
    ls_asset-cat_code = 'WELDING'.
    ls_asset-cat_badge =
      '<span class="px-2.5 py-1 rounded-full text-[11px] font-extrabold bg-purple-50 text-purple-700 ' &&
      'border border-purple-200 whitespace-nowrap"><i class="fas fa-bolt mr-1"></i> Mesin Las</span>'.
  ELSEIF lv_chk_txt CS 'CNC' OR lv_chk_txt CS 'ROUTER' OR lv_chk_txt CS 'HEIAN' OR lv_chk_txt CS 'SHODA'
         OR lv_chk_txt CS 'POWERMATT' OR lv_chk_txt CS 'SANDER' OR lv_chk_txt CS 'PRESS' OR lv_chk_code CP 'MP*'.
    ls_asset-cat_code = 'PROD'.
    ls_asset-cat_badge =
      '<span class="px-2.5 py-1 rounded-full text-[11px] font-extrabold bg-emerald-50 text-emerald-700 ' &&
      'border border-emerald-200 whitespace-nowrap"><i class="fas fa-gear mr-1"></i> Mesin Produksi</span>'.
    lv_c_prod = lv_c_prod + 1.
  ELSE.
    ls_asset-cat_code = 'OTHER'.
    ls_asset-cat_badge =
      '<span class="px-2.5 py-1 rounded-full text-[11px] font-extrabold bg-slate-100 text-slate-700 ' &&
      'border border-slate-200 whitespace-nowrap"><i class="fas fa-cube mr-1"></i> Mesin Pabrik</span>'.
  ENDIF.

  " Mesin tidak aktif (INAC): tidak dihitung di statistik, tampil di tab "Tidak Aktif"
  DATA: lv_is_inac TYPE abap_bool.
  lv_is_inac = abap_false.
  READ TABLE lt_inac_objnr TRANSPORTING NO FIELDS WITH KEY objnr = ls_eq-objnr.
  IF sy-subrc = 0.
    lv_is_inac = abap_true.
    IF ls_asset-cat_code = 'FORKLIFT'.
      lv_c_forklift = lv_c_forklift - 1.
    ELSEIF ls_asset-cat_code = 'PROD' OR ls_asset-cat_code = 'UTILITY'.
      lv_c_prod = lv_c_prod - 1.
    ENDIF.
    ls_asset-cat_code = 'INACTIVE'.
  ENDIF.

  " Lokasi Fungsional
  IF ls_eq-tplnr IS NOT INITIAL.
    ls_asset-floc_code = ls_eq-tplnr.
    IF ls_eq-pltxt IS NOT INITIAL.
      ls_asset-floc_name = ls_eq-pltxt.
    ELSE.
      ls_asset-floc_name = ls_eq-tplnr.
    ENDIF.
  ELSE.
    ls_asset-floc_code = '-'.
    ls_asset-floc_name = 'Area Pabrik ' && lv_active_plant.
  ENDIF.

  IF lv_is_inac = abap_true.
    ls_asset-has_repair = abap_false.
    ls_asset-status_html =
      |<span class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-[11px] font-extrabold | &&
      |bg-slate-100 text-slate-500 border border-slate-300 whitespace-nowrap">| &&
      |  <span class="w-1.5 h-1.5 rounded-full bg-slate-400"></span> Tidak Aktif (INAC)| &&
      |</span>|.
    APPEND ls_asset TO lt_asset_items.
    CONTINUE.
  ENDIF.

  " Cek Status WO Aktif
  READ TABLE lt_wo_map INTO ls_wm WITH KEY equnr = ls_eq-equnr.
  IF sy-subrc = 0.
    ls_asset-has_repair = abap_true.
    DATA: lv_clean_wo TYPE string.
    lv_clean_wo = ls_wm-aufnr. SHIFT lv_clean_wo LEFT DELETING LEADING '0'.
    ls_asset-status_html =
      |<span class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-[11px] font-extrabold | &&
      |bg-rose-50 text-rose-700 border border-rose-200 whitespace-nowrap">| &&
      |  <span class="w-1.5 h-1.5 rounded-full bg-rose-500 animate-pulse"></span> | &&
      |  Dalam Perbaikan (WO: { lv_clean_wo })| &&
      |</span>|.
    lv_c_repair = lv_c_repair + 1.
  ELSE.
    ls_asset-has_repair = abap_false.
    ls_asset-status_html =
      |<span class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-[11px] font-extrabold | &&
      |bg-emerald-50 text-emerald-700 border border-emerald-200 whitespace-nowrap">| &&
      |  <span class="w-1.5 h-1.5 rounded-full bg-emerald-500"></span> Siap Beroperasi| &&
      |</span>|.
  ENDIF.

  lv_c_tot = lv_c_tot + 1.
  APPEND ls_asset TO lt_asset_items.
ENDLOOP.

gv_tot_assets   = |{ lv_c_tot }|.
gv_tot_prod     = |{ lv_c_prod }|.
gv_tot_forklift = |{ lv_c_forklift }|.
gv_tot_repair   = |{ lv_c_repair }|.

" Urutkan aset berdasarkan nama mesin
SORT lt_asset_items BY cat_code ASCENDING name ASCENDING.

LOOP AT lt_asset_items INTO ls_asset.
  DATA: lv_eq_disp_sub TYPE string,
        lv_safe_name   TYPE string.
  lv_eq_disp_sub = ls_asset-equnr. SHIFT lv_eq_disp_sub LEFT DELETING LEADING '0'.

  lv_safe_name = ls_asset-name.
  REPLACE ALL OCCURRENCES OF '"' IN lv_safe_name WITH '&quot;'.

  gv_asset_rows_html = gv_asset_rows_html &&
    |<tr data-cat="{ ls_asset-cat_code }" class="hover:bg-slate-50/80 transition-colors">| &&
    |  <td class="text-center">| &&
    |    <input type="checkbox" class="asset-checkbox w-4 h-4 rounded text-blue-600 border-slate-300 | &&
    |           focus:ring-blue-500 cursor-pointer" | &&
    |           value="{ ls_asset-disp_code }" | &&
    |           data-code="{ ls_asset-disp_code }" | &&
    |           data-name="{ lv_safe_name }" | &&
    |           data-eq="{ lv_eq_disp_sub }">| &&
    |  </td>| &&
    |  <td class="text-center font-bold text-slate-400 text-xs"></td>| &&
    |  <td>| &&
    |    <div class="font-extrabold text-blue-600 font-mono text-sm">{ ls_asset-disp_code }</div>| &&
    |    <div class="text-[11px] text-slate-400 font-mono">EQ: { lv_eq_disp_sub }</div>| &&
    |  </td>| &&
    |  <td>| &&
    |    <div class="font-bold text-slate-800 text-sm">{ ls_asset-name }</div>| &&
    |    <div class="text-[11px] text-slate-500 flex items-center gap-1 mt-0.5">| &&
    |      <i class="fas fa-location-dot text-slate-400 text-[10px]"></i> { ls_asset-floc_name }| &&
    |    </div>| &&
    |  </td>| &&
    |  <td class="text-center">{ ls_asset-cat_badge }</td>| &&
    |  <td class="text-center">{ ls_asset-status_html }</td>| &&
    |  <td class="text-center">| &&
    |    <div class="flex items-center justify-center gap-1.5">| &&
    |      <button type="button" onclick="openAssetQrModal(this)" | &&
    |              data-code="{ ls_asset-disp_code }" | &&
    |              data-name="{ lv_safe_name }" | &&
    |              class="inline-flex items-center justify-center px-2.5 py-1.5 bg-slate-100 hover:bg-slate-200 | &&
    |                     text-slate-700 font-bold rounded-lg text-xs transition-all border border-slate-200 | &&
    |                     gap-1 shadow-2xs" title="Lihat / Cetak / Download QR Stiker">| &&
    |        <i class="fas fa-qrcode text-blue-600"></i> QR| &&
    |      </button>| &&
    |      <a href="admin_wo_create.htm?equnr={ ls_asset-equnr }" | &&
    |         class="inline-flex items-center justify-center px-3 py-1.5 bg-blue-600 hover:bg-blue-700 | &&
    |                text-white font-bold rounded-lg text-xs transition-all shadow-2xs gap-1.5 whitespace-nowrap">| &&
    |        <i class="fas fa-wrench"></i> Buat WO| &&
    |      </a>| &&
    |    </div>| &&
    |  </td>| &&
    |</tr>|.
ENDLOOP.
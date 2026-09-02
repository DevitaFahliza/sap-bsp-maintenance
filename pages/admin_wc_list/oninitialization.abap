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
IF lv_role <> 'ADMINISTRATOR'.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

DATA: lv_active_plant TYPE string.
request->get_cookie( EXPORTING name = 'ACTIVE_PLANT' IMPORTING value = lv_active_plant ).
IF lv_active_plant IS INITIAL.
  lv_active_plant = '1000'.
ENDIF.

" =================================================================
" 2. QUERY WORK CENTER (FIXED: Ambil Real OM Object ID dari HRP1000)
" =================================================================
TYPES: BEGIN OF ty_wc,
         arbpl    TYPE crhd-arbpl,
         ktext    TYPE crtx-ktext,
         om_objid TYPE hrp1000-objid, " <- INI KUNCI JAWABANNYA
       END OF ty_wc.
DATA: lt_wc TYPE TABLE OF ty_wc,
      ls_wc TYPE ty_wc.

SELECT c~arbpl, t~ktext, h~objid AS om_objid
  INTO CORRESPONDING FIELDS OF TABLE @lt_wc
  FROM crhd AS c
  LEFT JOIN crtx AS t ON t~objty = c~objty
                     AND t~objid = c~objid
                     AND t~spras = @sy-langu
  LEFT JOIN hrp1000 AS h ON h~otype = 'A'
                        AND h~short = c~arbpl
                        AND h~begda <= @sy-datum
                        AND h~endda >= @sy-datum
  WHERE c~objty = 'A' AND c~werks = @lv_active_plant
    AND c~arbpl LIKE 'PMKM%'.

SORT lt_wc BY arbpl.

" =================================================================
" 3. BUILD TABLE ROW HTML
" =================================================================
CLEAR gv_wc_table_rows.
DATA: lv_count  TYPE i,
      lv_tabcat TYPE string.

LOOP AT lt_wc INTO ls_wc.
  CLEAR: lv_count, lv_tabcat.

  " Hitung personil HANYA jika Object HR-nya sudah tercipta
  IF ls_wc-om_objid IS NOT INITIAL.
    SELECT COUNT( * ) FROM hrp1001 INTO lv_count
      WHERE otype = 'A' AND objid = ls_wc-om_objid
        AND relat = '008' AND sclas = 'P'
        AND begda <= sy-datum AND endda >= sy-datum.
  ELSE.
    lv_count = 0.
  ENDIF.

  CASE lv_count.
    WHEN 1.      lv_tabcat = 'SOLO'.
    WHEN 2.      lv_tabcat = 'DUO'.
    WHEN 4.      lv_tabcat = 'QUARTET'.
    WHEN OTHERS. lv_tabcat = 'OTHER'.
  ENDCASE.

  gv_wc_table_rows = gv_wc_table_rows &&
    |<tr data-tab="{ lv_tabcat }" class="hover:bg-slate-50 transition-colors">| &&
    |<td class="text-center font-extrabold text-slate-400"></td>| &&
    |<td class="font-extrabold text-blue-600 text-[15px]">{ ls_wc-arbpl }</td>| &&
    |<td class="font-bold text-slate-700">{ ls_wc-ktext }</td>| &&
    |<td class="text-center"><span class="px-2.5 py-1 bg-slate-100 text-slate-600 font-extrabold rounded-md text-xs whitespace-nowrap">{ lv_active_plant }</span></td>| &&
    |<td class="text-center"><span class="inline-flex items-center justify-center px-3 py-1 bg-blue-50 text-blue-700 border border-blue-200 font-extrabold rounded-full text-xs whitespace-nowrap">{ lv_count } Technician(s)</span></td>| &&
    |<td class="text-center">| &&
    |<a href="admin_wc_edit.htm?wc={ ls_wc-arbpl }" class="inline-flex items-center justify-center px-4 py-2 bg-emerald-600 hover:bg-emerald-700 text-white font-bold rounded-lg text-xs transition-all whitespace-nowrap">| &&
    |<i class="fas fa-users-cog mr-1"></i> Manage Team</a></td>| &&
    |</tr>|.
ENDLOOP.
* =================================================================
* TIMER INSTRUMENTATION - buat nemuin beneran bagian mana yang lambat
* =================================================================
DATA: lv_t0 TYPE i, lv_t1 TYPE i, lv_t2 TYPE i, lv_t3 TYPE i,
      lv_t4 TYPE i, lv_t5 TYPE i,
      lv_ms_fm       TYPE i,
      lv_ms_prefetch TYPE i,
      lv_ms_classify TYPE i,
      lv_ms_hours    TYPE i,
      lv_ms_total    TYPE i,
      lv_rows_tasks  TYPE i.

GET RUN TIME FIELD lv_t0.

* =================================================================
* 1. PROTEKSI AUTHENTICATION & AUTHORIZATION (KHUSUS MEKANIK)
* =================================================================
DATA: lv_secure_nik TYPE string,
      lv_role       TYPE string,
      lv_session    TYPE string.

lv_session = runtime->session_id.

cl_bsp_server_side_cookie=>get_server_cookie(
  EXPORTING name = 'AUTH_COOKIE' application_name = runtime->application_name application_namespace = runtime->application_namespace username = space session_id = lv_session data_name = 'USER_NIK'
  CHANGING data_value = lv_secure_nik
).

IF lv_secure_nik IS INITIAL.
  request->get_cookie(
    EXPORTING name  = 'PERM_AUTH'
    IMPORTING value = lv_secure_nik
  ).
  IF lv_secure_nik IS NOT INITIAL.
    SELECT SINGLE user_role FROM zuser_maint
      INTO @lv_role WHERE nik = @lv_secure_nik.
    IF sy-subrc = 0 AND ( lv_role = 'MEKANIK' OR lv_role = 'Mekanik' ).
      cl_bsp_server_side_cookie=>set_server_cookie(
        EXPORTING
          name                  = 'AUTH_COOKIE'
          application_name      = runtime->application_name
          application_namespace = runtime->application_namespace
          username              = space
          session_id            = lv_session
          data_name             = 'USER_NIK'
          data_value            = lv_secure_nik
          expiry_time_rel       = 86400
      ).
    ELSE.
      CLEAR lv_secure_nik.
    ENDIF.
  ENDIF.
ENDIF.

IF lv_secure_nik IS INITIAL. navigation->goto_page( 'login.htm' ). RETURN. ENDIF.

IF lv_role IS INITIAL.
  SELECT SINGLE user_role FROM zuser_maint INTO @lv_role WHERE nik = @lv_secure_nik.
ENDIF.
IF lv_role <> 'MEKANIK' AND lv_role <> 'Mekanik'. navigation->goto_page( 'login.htm' ). RETURN. ENDIF.

gv_pernr = lv_secure_nik.

* Pastikan cookie permanen selalu aktif di browser teknisi
response->set_cookie(
  name    = 'PERM_AUTH'
  value   = lv_secure_nik
  expires = 'Fri, 31 Dec 2038 23:59:59 GMT'
  path    = '/'
).

* =================================================================
* 2. BACA ACTIVE PLANT DARI BROWSER COOKIE
* =================================================================
DATA: lv_active_plant TYPE string.
request->get_cookie( EXPORTING name = 'ACTIVE_PLANT' IMPORTING value = lv_active_plant ).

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
* 3. TARIK MASTER TABEL WO VIA FUNCTION MODULE YANG SUDAH CERDAS
* =================================================================
CLEAR: gv_count, gv_progress, gv_done, gv_done_all, gv_hours, gt_tasks[].
CLEAR: gv_count_g, gv_progress_g, gv_done_g, gv_done_all_g, gv_hours_g.

" Panggil FM yang kemarin sudah kita suntik Matrix OM
CALL FUNCTION 'ZFM_GET_MEKANIK_TASK'
  EXPORTING iv_nik   = gv_pernr
  TABLES    et_tasks = gt_tasks.

" Filter ketat sesuai Active Plant di sidebar
IF lv_active_plant IS NOT INITIAL.
  DELETE gt_tasks WHERE werks <> lv_active_plant.
ENDIF.

lv_rows_tasks = lines( gt_tasks ).

GET RUN TIME FIELD lv_t1.
lv_ms_fm = ( lv_t1 - lv_t0 ) / 1000.

* =================================================================
* 4. PRE-FETCH BATCH: tarik JEST & AFRU SEKALI SAJA
* =================================================================
TYPES: BEGIN OF ty_objnr_mek,
         objnr TYPE j_objnr,
       END OF ty_objnr_mek.

TYPES: BEGIN OF ty_aufnr_mek,
         aufnr TYPE aufnr,
       END OF ty_aufnr_mek.

TYPES: BEGIN OF ty_afru_raw,
         aufnr TYPE afru-aufnr,
         ltxa1 TYPE afru-ltxa1,
         budat TYPE afru-budat,
         rueck TYPE afru-rueck,
         rmzhl TYPE afru-rmzhl,
       END OF ty_afru_raw.

TYPES: BEGIN OF ty_afru_last,
         aufnr TYPE afru-aufnr,
         ltxa1 TYPE afru-ltxa1,
         budat TYPE afru-budat,
       END OF ty_afru_last.

DATA: lt_task_objnr TYPE TABLE OF ty_objnr_mek,
      lt_task_aufnr TYPE TABLE OF ty_aufnr_mek,
      lt_jest_task  TYPE SORTED TABLE OF jest WITH NON-UNIQUE KEY objnr stat,
      lt_afru_raw   TYPE TABLE OF ty_afru_raw,
      lt_afru_last  TYPE HASHED TABLE OF ty_afru_last WITH UNIQUE KEY aufnr,
      ls_task_pre   TYPE viauf_afvc.

LOOP AT gt_tasks INTO ls_task_pre.
  APPEND VALUE #( objnr = ls_task_pre-objnr ) TO lt_task_objnr.
  IF ls_task_pre-aufnr IS NOT INITIAL.
    APPEND VALUE #( aufnr = ls_task_pre-aufnr ) TO lt_task_aufnr.
  ENDIF.
ENDLOOP.

IF lt_task_objnr IS NOT INITIAL.
  SELECT objnr, stat FROM jest
    INTO CORRESPONDING FIELDS OF TABLE @lt_jest_task
    FOR ALL ENTRIES IN @lt_task_objnr
    WHERE objnr = @lt_task_objnr-objnr
      AND inact = @space.
ENDIF.

IF lt_task_aufnr IS NOT INITIAL.
  SELECT aufnr, ltxa1, budat, rueck, rmzhl FROM afru
    INTO CORRESPONDING FIELDS OF TABLE @lt_afru_raw
    FOR ALL ENTRIES IN @lt_task_aufnr
    WHERE aufnr = @lt_task_aufnr-aufnr
      AND stokz = @space.

  SORT lt_afru_raw BY aufnr ASCENDING rueck DESCENDING rmzhl DESCENDING.

  LOOP AT lt_afru_raw INTO DATA(ls_afru_raw).
    AT NEW aufnr.
      INSERT VALUE #( aufnr = ls_afru_raw-aufnr
                       ltxa1 = ls_afru_raw-ltxa1
                       budat = ls_afru_raw-budat )
        INTO TABLE lt_afru_last.
    ENDAT.
  ENDLOOP.
ENDIF.

* GEDUNG: tandai WO tanpa equipment yang hanya memiliki lokasi fungsional
TYPES: BEGIN OF ty_gdg_aufnr,
         aufnr TYPE aufnr,
       END OF ty_gdg_aufnr.
TYPES: BEGIN OF ty_obj_v,
         aufnr TYPE aufnr,
         equnr TYPE equnr,
         tplnr TYPE tplnr,
       END OF ty_obj_v.
DATA: lt_gdg_aufnr TYPE HASHED TABLE OF ty_gdg_aufnr WITH UNIQUE KEY aufnr,
      lt_obj_v     TYPE TABLE OF ty_obj_v,
      ls_obj_v     TYPE ty_obj_v.

IF lt_task_aufnr IS NOT INITIAL.
  SELECT aufnr, equnr, tplnr FROM viaufks
    INTO TABLE @lt_obj_v
    FOR ALL ENTRIES IN @lt_task_aufnr
    WHERE aufnr = @lt_task_aufnr-aufnr.
  LOOP AT lt_obj_v INTO ls_obj_v WHERE equnr IS INITIAL AND tplnr IS NOT INITIAL.
    INSERT VALUE #( aufnr = ls_obj_v-aufnr ) INTO TABLE lt_gdg_aufnr.
  ENDLOOP.
ENDIF.

GET RUN TIME FIELD lv_t2.
lv_ms_prefetch = ( lv_t2 - lv_t1 ) / 1000.

* =================================================================
* 5. LOOPING GT_TASKS UNTUK MENGHITUNG KARTU COUNTER SECARA PRESISI
* =================================================================
DATA: ls_task       TYPE viauf_afvc,
      lv_sys_status TYPE string,
      lv_last_date  TYPE afru-budat,
      lv_last_text  TYPE afru-ltxa1.

LOOP AT gt_tasks INTO ls_task.

  CLEAR: lv_sys_status, lv_last_date, lv_last_text.

  DATA: lv_is_gdg_t TYPE abap_bool.
  lv_is_gdg_t = abap_false.
  READ TABLE lt_gdg_aufnr TRANSPORTING NO FIELDS WITH TABLE KEY aufnr = ls_task-aufnr.
  IF sy-subrc = 0. lv_is_gdg_t = abap_true. ENDIF.

  LOOP AT lt_jest_task INTO DATA(ls_jt) WHERE objnr = ls_task-objnr.
    CASE ls_jt-stat.
      WHEN 'I0001'. lv_sys_status = lv_sys_status && ' CRTD'.
      WHEN 'I0002'. lv_sys_status = lv_sys_status && ' REL'.
      WHEN 'I0009'. lv_sys_status = lv_sys_status && ' PCNF'.
      WHEN 'I0010'. lv_sys_status = lv_sys_status && ' CNF'.
      WHEN 'I0045'. lv_sys_status = lv_sys_status && ' TECO'.
      WHEN 'I0046'. lv_sys_status = lv_sys_status && ' CLSD'.
      WHEN 'I0012'. lv_sys_status = lv_sys_status && ' MSPT'.
      WHEN 'I0004'. lv_sys_status = lv_sys_status && ' DLFL'.
      WHEN 'I0043'. lv_sys_status = lv_sys_status && ' HOLD'.
    ENDCASE.
  ENDLOOP.

  READ TABLE lt_afru_last INTO DATA(ls_afru_l) WITH TABLE KEY aufnr = ls_task-aufnr.
  IF sy-subrc = 0.
    lv_last_text = ls_afru_l-ltxa1.
    lv_last_date = ls_afru_l-budat.
  ENDIF.

  DATA(lv_sys_pad) = | { lv_sys_status } |.
  DATA(lv_last_text_u) = lv_last_text.
  TRANSLATE lv_last_text_u TO UPPER CASE.
  IF lv_sys_pad CS ' TECO ' OR lv_sys_pad CS ' CNF '
     OR lv_last_text_u CS 'SELESAI' OR lv_last_text_u CS 'COMPLETED'.
    gv_done_all = gv_done_all + 1.
    IF lv_is_gdg_t = abap_true. gv_done_all_g = gv_done_all_g + 1. ENDIF.
    IF lv_last_date = sy-datum.
      gv_done = gv_done + 1.
      IF lv_is_gdg_t = abap_true. gv_done_g = gv_done_g + 1. ENDIF.
    ENDIF.
  ELSEIF lv_last_text_u CS 'RESUMED' OR lv_last_text_u CS 'STARTED'.
    gv_progress = gv_progress + 1.
    IF lv_is_gdg_t = abap_true. gv_progress_g = gv_progress_g + 1. ENDIF.
  ELSEIF lv_sys_pad CS ' PCNF '.
    IF lv_last_text_u CS 'HOLD' OR lv_last_text_u CS 'TUNDA'.
      gv_count = gv_count + 1.
      IF lv_is_gdg_t = abap_true. gv_count_g = gv_count_g + 1. ENDIF.
    ELSE.
      gv_progress = gv_progress + 1.
      IF lv_is_gdg_t = abap_true. gv_progress_g = gv_progress_g + 1. ENDIF.
    ENDIF.
  ELSE.
    gv_count = gv_count + 1.
    IF lv_is_gdg_t = abap_true. gv_count_g = gv_count_g + 1. ENDIF.
  ENDIF.

ENDLOOP.

GET RUN TIME FIELD lv_t3.
lv_ms_classify = ( lv_t3 - lv_t2 ) / 1000.

* =================================================================
* 6. MENGHITUNG TOTAL JAM KERJA MINGGU INI (WORKING HOURS)
* =================================================================
IF gt_tasks[] IS NOT INITIAL.
  DATA: lv_sow         TYPE sy-datum,
        lv_tot_minutes TYPE f,
        lv_mnt         TYPE afru-ismnw,
        lv_uom         TYPE afru-ismnu.

  CALL FUNCTION 'GET_WEEK_INFO_BASED_ON_DATE'
    EXPORTING date   = sy-datum
    IMPORTING monday = lv_sow.

  SELECT ismnw ismnu INTO (lv_mnt, lv_uom)
    FROM afru
    FOR ALL ENTRIES IN gt_tasks
    WHERE aufnr = gt_tasks-aufnr
      AND pernr = gv_pernr
      AND isdd  >= lv_sow
      AND stokz = space.

    IF lv_uom = 'MIN'.
      lv_tot_minutes = lv_tot_minutes + lv_mnt.
    ELSEIF lv_uom = 'HR' OR lv_uom = 'H'.
      lv_tot_minutes = lv_tot_minutes + ( lv_mnt * 60 ).
    ELSE.
      lv_tot_minutes = lv_tot_minutes + lv_mnt.
    ENDIF.
  ENDSELECT.

  gv_hours = lv_tot_minutes / 60.

  " GEDUNG: jam kerja minggu ini khusus WO gedung
  IF lt_gdg_aufnr IS NOT INITIAL.
    DATA: lt_gdg_fae    TYPE TABLE OF ty_gdg_aufnr,
          lv_tot_min_g  TYPE f.
    lt_gdg_fae = lt_gdg_aufnr.
    CLEAR lv_tot_min_g.
    SELECT ismnw ismnu INTO (lv_mnt, lv_uom)
      FROM afru
      FOR ALL ENTRIES IN lt_gdg_fae
      WHERE aufnr = lt_gdg_fae-aufnr
        AND pernr = gv_pernr
        AND isdd  >= lv_sow
        AND stokz = space.
      IF lv_uom = 'HR' OR lv_uom = 'H'.
        lv_tot_min_g = lv_tot_min_g + ( lv_mnt * 60 ).
      ELSE.
        lv_tot_min_g = lv_tot_min_g + lv_mnt.
      ENDIF.
    ENDSELECT.
    gv_hours_g = lv_tot_min_g / 60.
  ENDIF.
ELSE.
  gv_hours = 0.
ENDIF.

GET RUN TIME FIELD lv_t4.
lv_ms_hours = ( lv_t4 - lv_t3 ) / 1000.
lv_ms_total = ( lv_t4 - lv_t0 ) / 1000.

* =================================================================
* 7. TULIS HASIL TIMING KE PAGE ATTRIBUTE (buat ditampilin sementara)
* =================================================================
DATA: lv_rows_str TYPE string, lv_fm_str TYPE string, lv_pre_str TYPE string,
      lv_cls_str TYPE string, lv_hrs_str TYPE string, lv_tot_str TYPE string.

lv_rows_str = lv_rows_tasks.
lv_fm_str   = lv_ms_fm.
lv_pre_str  = lv_ms_prefetch.
lv_cls_str  = lv_ms_classify.
lv_hrs_str  = lv_ms_hours.
lv_tot_str  = lv_ms_total.
CONDENSE: lv_rows_str, lv_fm_str, lv_pre_str, lv_cls_str, lv_hrs_str, lv_tot_str.

CONCATENATE 'ROWS=' lv_rows_str
            ' | FM_CALL=' lv_fm_str 'ms'
            ' | PREFETCH(JEST+AFRU)=' lv_pre_str 'ms'
            ' | CLASSIFY_LOOP=' lv_cls_str 'ms'
            ' | WORKING_HOURS=' lv_hrs_str 'ms'
            ' | TOTAL=' lv_tot_str 'ms'
  INTO gv_debug_time.
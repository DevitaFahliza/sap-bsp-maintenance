* =================================================================
* PROTEKSI AUTHENTICATION & AUTHORIZATION (KHUSUS MEKANIK)
* =================================================================
DATA: lv_secure_nik TYPE string,
      lv_role        TYPE string,
      lv_session     TYPE string.

lv_session = runtime->session_id.
cl_bsp_server_side_cookie=>get_server_cookie(
  EXPORTING
    name                    = 'AUTH_COOKIE'
    application_name        = runtime->application_name
    application_namespace   = runtime->application_namespace
    username                = space
    session_id              = lv_session
    data_name               = 'USER_NIK'
  CHANGING
    data_value              = lv_secure_nik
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

IF lv_secure_nik IS INITIAL.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

SELECT SINGLE user_role FROM zuser_maint INTO @lv_role WHERE nik = @lv_secure_nik.
IF lv_role <> 'MEKANIK' AND lv_role <> 'Mekanik'.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

* =================================================================
* PROSES DATA
* =================================================================
" 1. TANGKAP PARAMETER URL & SET DEFAULT
DATA: lv_aufnr TYPE aufnr,
      lv_equnr TYPE equnr.

gv_aufnr = request->get_form_field( 'aufnr' ).
gv_pernr = lv_secure_nik.

lv_aufnr = gv_aufnr.
CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
  EXPORTING input  = lv_aufnr
  IMPORTING output = lv_aufnr.

IF lv_aufnr IS NOT INITIAL.
  SELECT SINGLE werks equnr
    FROM viaufks
    INTO (gv_plant, lv_equnr)
    WHERE aufnr = lv_aufnr.

  DATA: lv_auart TYPE auart.
  SELECT SINGLE auart INTO lv_auart FROM viaufks WHERE aufnr = lv_aufnr.

  gv_auart = lv_auart.

  IF lv_auart = 'Z002' OR lv_auart = 'Z004'.
    DATA: lv_proc_id TYPE char10.

    SELECT SINGLE proc_id INTO lv_proc_id FROM zpm_wo_map WHERE aufnr = lv_aufnr.

    IF lv_proc_id IS NOT INITIAL.
      gv_is_preventive = 'X'.
      DATA: lt_dtl TYPE TABLE OF zpm_proc_dtl,
            ls_dtl TYPE zpm_proc_dtl.

      SELECT * INTO TABLE lt_dtl FROM zpm_proc_dtl WHERE proc_id = lv_proc_id ORDER BY task_id ASCENDING.

      gv_proc_fields_json = '['.
      LOOP AT lt_dtl INTO ls_dtl.
        IF sy-tabix > 1. gv_proc_fields_json = gv_proc_fields_json && ','. ENDIF.

        gv_proc_fields_json = gv_proc_fields_json &&
        |\{"id":"{ ls_dtl-task_id }","sec":"{ ls_dtl-section_nm }","lbl":"{ ls_dtl-task_label }","type":"{ ls_dtl-task_type }","req":"{ ls_dtl-is_req }","opt":"{ ls_dtl-options }"\}|.
      ENDLOOP.
      gv_proc_fields_json = gv_proc_fields_json && ']'.
    ENDIF.
  ENDIF.

  CLEAR gv_eqktx.
  IF lv_equnr IS NOT INITIAL.
    SELECT SINGLE eqktx
      FROM eqkt
      INTO gv_eqktx
      WHERE equnr = lv_equnr
        AND spras = sy-langu.
  ENDIF.
ENDIF.

" 2. TARIK MATERIAL GROUP (ESP) BIAR DROPDOWN GAK KOSONG
TYPES: BEGIN OF ty_matkl,
         matkl TYPE matkl,
         wgbez TYPE wgbez,
       END OF ty_matkl.

DATA: lt_matkl TYPE TABLE OF ty_matkl,
      ls_matkl TYPE ty_matkl.

SELECT matkl wgbez FROM t023t
  INTO TABLE lt_matkl
  WHERE spras = sy-langu
    AND matkl LIKE 'ESP%'.

CLEAR gv_matkl_options.
LOOP AT lt_matkl INTO ls_matkl.
  CONCATENATE gv_matkl_options
              '<option value="' ls_matkl-matkl '">' ls_matkl-matkl ' - ' ls_matkl-wgbez '</option>'
              INTO gv_matkl_options.
ENDLOOP.

" =================================================================
" STEP 3: BANGUN DROPDOWN KATEGORI KERUSAKAN BERDASARKAN PLANT
" =================================================================
CLEAR gv_kategori_opts.
CASE gv_plant.
  WHEN '1000'.
    CONCATENATE gv_kategori_opts
      '<option value="">-- Pilih Kategori Utama --</option>'
      '<option value="11">11 - AIRMATIC BREAKDOWN</option>'
      '<option value="12">12 - ELECTRICAL BREAKDOWN</option>'
      '<option value="13">13 - MECHANIC BREAKDOWN</option>'
      '<option value="14">14 - ELECTRONIC BREAKDOWN</option>'
      '<option value="15">15 - ELECTROMETER BREAKDOWN</option>'
      '<option value="16">16 - PNEUMATIC BREAKDOWN</option>'
      '<option value="17">17 - TOOL DAMAGE BREAKDOWN</option>'
      '<option value="18">18 - SENSOR BREAKDOWN</option>'
      '<option value="19">19 - POWER INTERRUPTION</option>'
      '<option value="1A">1A - CNC ERROR</option>'
      '<option value="1B">1B - HUMAN ERROR</option>'
    INTO gv_kategori_opts.
  WHEN '2000'.
    CONCATENATE gv_kategori_opts
      '<option value="">-- Pilih Kategori Utama --</option>'
      '<option value="21">21 - AIRMATIC BREAKDOWN</option>'
      '<option value="22">22 - ELECTRICAL BREAKDOWN</option>'
      '<option value="23">23 - MECHANIC BREAKDOWN</option>'
      '<option value="24">24 - ELECTRONIC BREAKDOWN</option>'
      '<option value="25">25 - ELECTROMETER BREAKDOWN</option>'
      '<option value="26">26 - PNEUMATIC BREAKDOWN</option>'
      '<option value="27">27 - TOOL DAMAGE BREAKDOWN</option>'
      '<option value="28">28 - SENSOR BREAKDOWN</option>'
      '<option value="29">29 - POWER INTERRUPTION</option>'
      '<option value="2A">2A - CNC ERROR</option>'
      '<option value="2B">2B - HUMAN ERROR</option>'
    INTO gv_kategori_opts.
  WHEN '3000'.
    CONCATENATE gv_kategori_opts
      '<option value="">-- Pilih Kategori Utama --</option>'
      '<option value="31">31 - AIRMATIC BREAKDOWN</option>'
      '<option value="32">32 - ELECTRICAL BREAKDOWN</option>'
      '<option value="33">33 - MECHANIC BREAKDOWN</option>'
      '<option value="34">34 - ELECTRONIC BREAKDOWN</option>'
      '<option value="35">35 - ELECTROMETER BREAKDOWN</option>'
      '<option value="36">36 - PNEUMATIC BREAKDOWN</option>'
      '<option value="37">37 - TOOL DAMAGE BREAKDOWN</option>'
      '<option value="38">38 - SENSOR BREAKDOWN</option>'
      '<option value="39">39 - POWER INTERRUPTION</option>'
      '<option value="3A">3A - CNC ERROR</option>'
      '<option value="3B">3B - HUMAN ERROR</option>'
    INTO gv_kategori_opts.
  WHEN OTHERS.
    CONCATENATE gv_kategori_opts
      '<option value="">-- Plant tidak dikenali --</option>'
    INTO gv_kategori_opts.
ENDCASE.
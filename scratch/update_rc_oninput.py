path = 'pages/req_create/oninputprocessing.abap'
with open(path, 'r', encoding='utf-8') as f:
    c = f.read()

target = """    IF ls_notif_real-funct_loc IS NOT INITIAL.
      lv_floc_u = ls_notif_real-funct_loc.
    ELSEIF ls_notif_real-equipment IS NOT INITIAL.
      SELECT SINGLE tplnr FROM v_equi INTO lv_floc_u
        WHERE equnr = ls_notif_real-equipment AND datbi = '99991231'.
    ELSEIF gv_equnr IS NOT INITIAL.
      SELECT SINGLE tplnr FROM v_equi INTO lv_floc_u
        WHERE invnr = gv_equnr AND datbi = '99991231'.
      IF sy-subrc <> 0.
        DATA: lv_eq_alpha TYPE equnr.
        lv_eq_alpha = gv_equnr.
        CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
          EXPORTING input = lv_eq_alpha IMPORTING output = lv_eq_alpha.
        SELECT SINGLE tplnr FROM v_equi INTO lv_floc_u
          WHERE equnr = lv_eq_alpha AND datbi = '99991231'.
      ENDIF.
    ENDIF.
    TRANSLATE lv_floc_u TO UPPER CASE."""

replacement = """    DATA: lv_rc_eq_invnr TYPE invnr,
          lv_rc_eq_ktx   TYPE ktxt,
          lv_rc_equnr    TYPE equnr.
    CLEAR: lv_rc_eq_invnr, lv_rc_eq_ktx, lv_rc_equnr.

    IF ls_notif_real-equipment IS NOT INITIAL.
      lv_rc_equnr = ls_notif_real-equipment.
    ELSEIF gv_equnr IS NOT INITIAL.
      lv_rc_equnr = gv_equnr.
      CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
        EXPORTING input = lv_rc_equnr IMPORTING output = lv_rc_equnr.
    ENDIF.

    IF lv_rc_equnr IS NOT INITIAL.
      SELECT SINGLE tplnr invnr eqktx FROM v_equi
        INTO (lv_floc_u, lv_rc_eq_invnr, lv_rc_eq_ktx)
        WHERE ( equnr = lv_rc_equnr OR invnr = gv_equnr )
          AND datbi = '99991231'.
    ENDIF.

    CONCATENATE ls_notif_real-funct_loc lv_floc_u lv_rc_eq_invnr
                lv_rc_eq_ktx gv_equnr gv_lokasi gv_short_text
      INTO lv_floc_u SEPARATED BY space.
    TRANSLATE lv_floc_u TO UPPER CASE."""

target_norm = target.replace('\r\n', '\n')
c_norm = c.replace('\r\n', '\n')
assert target_norm in c_norm, "Target not found in req_create/oninputprocessing.abap"
c_norm = c_norm.replace(target_norm, replacement.replace('\r\n', '\n'), 1)

with open(path, 'wb') as f:
    f.write(c_norm.replace('\n', '\r\n').encode('utf-8'))

print("Updated req_create/oninputprocessing.abap successfully")


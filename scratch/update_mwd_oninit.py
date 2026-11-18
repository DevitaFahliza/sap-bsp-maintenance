path = 'pages/mekanik_wo_detail/oninitialization.abap'
with open(path, 'r', encoding='utf-8') as f:
    c = f.read()

target = """DATA: lv_wo_unit     TYPE string,
      lv_wo_unit_lbl TYPE string,
      lv_floc_det    TYPE string.

lv_floc_det = gv_lokasi.
TRANSLATE lv_floc_det TO UPPER CASE."""

replacement = """DATA: lv_wo_unit     TYPE string,
      lv_wo_unit_lbl TYPE string,
      lv_floc_det    TYPE string,
      lv_wo_eq_invnr TYPE invnr,
      lv_wo_eq_ktx   TYPE ktxt.

CLEAR: lv_wo_eq_invnr, lv_wo_eq_ktx.
IF gv_equipment IS NOT INITIAL.
  SELECT SINGLE invnr eqktx FROM v_equi
    INTO (lv_wo_eq_invnr, lv_wo_eq_ktx)
    WHERE equnr = gv_equipment AND datbi = '99991231'.
ENDIF.

CONCATENATE gv_lokasi lv_wo_eq_invnr lv_wo_eq_ktx gv_ktext
  INTO lv_floc_det SEPARATED BY space.
TRANSLATE lv_floc_det TO UPPER CASE."""

target_norm = target.replace('\r\n', '\n')
c_norm = c.replace('\r\n', '\n')
assert target_norm in c_norm, "Target not found in mekanik_wo_detail/oninitialization.abap"
c_norm = c_norm.replace(target_norm, replacement.replace('\r\n', '\n'), 1)

with open(path, 'wb') as f:
    f.write(c_norm.replace('\n', '\r\n').encode('utf-8'))

print("Updated mekanik_wo_detail/oninitialization.abap successfully")


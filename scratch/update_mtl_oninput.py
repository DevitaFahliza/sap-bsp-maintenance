path = 'pages/mekanik_task_list/oninputprocessing.abap'
with open(path, 'r', encoding='utf-8') as f:
    c = f.read()

target = """  lv_claim_floc_u = ls_viqmel-tplnr. TRANSLATE lv_claim_floc_u TO UPPER CASE.
  IF lv_claim_floc_u CS 'MOCKUP' OR lv_claim_floc_u CS 'MOCK UP' OR lv_claim_floc_u CS 'GD035'."""

replacement = """  DATA: lv_cl_eq_invnr TYPE invnr,
        lv_cl_eq_ktx   TYPE ktxt.
  CLEAR: lv_cl_eq_invnr, lv_cl_eq_ktx.
  IF ls_viqmel-equnr IS NOT INITIAL.
    SELECT SINGLE invnr eqktx FROM v_equi
      INTO (lv_cl_eq_invnr, lv_cl_eq_ktx)
      WHERE equnr = ls_viqmel-equnr AND datbi = '99991231'.
  ENDIF.

  CONCATENATE ls_viqmel-tplnr lv_cl_eq_invnr lv_cl_eq_ktx ls_viqmel-qmtxt
    INTO lv_claim_floc_u SEPARATED BY space.
  TRANSLATE lv_claim_floc_u TO UPPER CASE.

  IF lv_claim_floc_u CS 'MOCKUP' OR lv_claim_floc_u CS 'MOCK UP' OR lv_claim_floc_u CS 'GD035'."""

target_norm = target.replace('\r\n', '\n')
c_norm = c.replace('\r\n', '\n')
assert target_norm in c_norm, "Target not found in mekanik_task_list/oninputprocessing.abap"
c_norm = c_norm.replace(target_norm, replacement.replace('\r\n', '\n'), 1)

with open(path, 'wb') as f:
    f.write(c_norm.replace('\n', '\r\n').encode('utf-8'))

print("Updated mekanik_task_list/oninputprocessing.abap successfully")


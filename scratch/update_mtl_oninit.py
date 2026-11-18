path = 'pages/mekanik_task_list/oninitialization.abap'
with open(path, 'r', encoding='utf-8') as f:
    c = f.read()

target = """  " Resolve plant & floc jika initial di viqmel
  IF ( ls_raw_pool-tplnr IS INITIAL OR ls_raw_pool-iwerk IS INITIAL ) AND ls_raw_pool-equnr IS NOT INITIAL.
    SELECT SINGLE tplnr, iwerk FROM v_equi
      INTO ( @ls_raw_pool-tplnr, @ls_raw_pool-iwerk )
      WHERE equnr = @ls_raw_pool-equnr AND datbi = '99991231'.
  ENDIF.

  " Filter plant
  IF ls_raw_pool-iwerk IS NOT INITIAL.
    lv_pool_plant = ls_raw_pool-iwerk.
  ELSEIF ls_raw_pool-tplnr CS '1-'. lv_pool_plant = '1000'.
  ELSEIF ls_raw_pool-tplnr CS '2-'. lv_pool_plant = '2000'.
  ELSE. lv_pool_plant = lv_active_plant.
  ENDIF.

  IF lv_pool_plant <> lv_active_plant.
    CONTINUE.
  ENDIF.

  " Tentukan Unit Kerusakan
  lv_floc_u = ls_raw_pool-tplnr. TRANSLATE lv_floc_u TO UPPER CASE."""

replacement = """  " Resolve plant & floc jika initial di viqmel
  DATA: lv_pool_eq_invnr TYPE invnr,
        lv_pool_eq_ktx   TYPE ktxt.
  CLEAR: lv_pool_eq_invnr, lv_pool_eq_ktx.
  IF ls_raw_pool-equnr IS NOT INITIAL.
    SELECT SINGLE tplnr, iwerk, invnr, eqktx FROM v_equi
      INTO ( @ls_raw_pool-tplnr, @ls_raw_pool-iwerk,
             @lv_pool_eq_invnr, @lv_pool_eq_ktx )
      WHERE equnr = @ls_raw_pool-equnr AND datbi = '99991231'.
  ENDIF.

  " Filter plant
  IF ls_raw_pool-iwerk IS NOT INITIAL.
    lv_pool_plant = ls_raw_pool-iwerk.
  ELSEIF ls_raw_pool-tplnr CS '1-'. lv_pool_plant = '1000'.
  ELSEIF ls_raw_pool-tplnr CS '2-'. lv_pool_plant = '2000'.
  ELSE. lv_pool_plant = lv_active_plant.
  ENDIF.

  IF lv_pool_plant <> lv_active_plant.
    CONTINUE.
  ENDIF.

  " Tentukan Unit Kerusakan (Cek Floc + Master Equipment GD035/MOCKUP)
  CONCATENATE ls_raw_pool-tplnr lv_pool_eq_invnr lv_pool_eq_ktx ls_raw_pool-qmtxt
    INTO lv_floc_u SEPARATED BY space.
  TRANSLATE lv_floc_u TO UPPER CASE."""

target_norm = target.replace('\r\n', '\n')
c_norm = c.replace('\r\n', '\n')
assert target_norm in c_norm, "Target not found in mekanik_task_list/oninitialization.abap"
c_norm = c_norm.replace(target_norm, replacement.replace('\r\n', '\n'), 1)

with open(path, 'wb') as f:
    f.write(c_norm.replace('\n', '\r\n').encode('utf-8'))

print("Updated mekanik_task_list/oninitialization.abap successfully")


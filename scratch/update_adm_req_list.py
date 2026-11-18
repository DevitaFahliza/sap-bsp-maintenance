path = 'pages/admin_req_list/oninitialization.abap'
with open(path, 'r', encoding='utf-8') as f:
    c = f.read()

target = """      " Resolve plant & floc jika initial
      IF ( ls_adm_esc-tplnr IS INITIAL OR ls_adm_esc-iwerk IS INITIAL ) AND ls_adm_esc-equnr IS NOT INITIAL.
        SELECT SINGLE tplnr, iwerk FROM v_equi
          INTO ( @ls_adm_esc-tplnr, @ls_adm_esc-iwerk )
          WHERE equnr = @ls_adm_esc-equnr AND datbi = '99991231'.
      ENDIF.

      DATA: lv_it_plant TYPE werks_d.
      CLEAR lv_it_plant.
      IF ls_adm_esc-iwerk IS NOT INITIAL.
        lv_it_plant = ls_adm_esc-iwerk.
      ELSEIF ls_adm_esc-tplnr CS '1-'. lv_it_plant = '1000'.
      ELSEIF ls_adm_esc-tplnr CS '2-'. lv_it_plant = '2000'.
      ELSE. lv_it_plant = lv_active_plant.
      ENDIF.

      IF lv_it_plant <> lv_active_plant.
        CONTINUE.
      ENDIF.

      " Hitung durasi antrian (detik)
      lv_adm_n_date = ls_adm_esc-erdat.
      IF lv_adm_n_date IS INITIAL. lv_adm_n_date = ls_adm_esc-qmdat. ENDIF.
      lv_adm_n_time = ls_adm_esc-erzeit.
      IF lv_adm_n_time IS INITIAL. lv_adm_n_time = ls_adm_esc-mzeit. ENDIF.
      lv_adm_el_sec = ( sy-datum - lv_adm_n_date ) * 86400 + ( sy-uzeit - lv_adm_n_time ).
      IF lv_adm_el_sec < 900.
        " Masih dalam 15 menit
        CONTINUE.
      ENDIF.

      " Tentukan Unit Kerusakan
      lv_adm_floc_u = ls_adm_esc-tplnr. TRANSLATE lv_adm_floc_u TO UPPER CASE.
      CLEAR: lv_adm_unit, lv_adm_pic_nik, lv_adm_pic_nm."""

replacement = """      " Resolve plant & floc jika initial
      DATA: lv_adm_eq_invnr TYPE invnr,
            lv_adm_eq_ktx   TYPE ktxt.
      CLEAR: lv_adm_eq_invnr, lv_adm_eq_ktx.
      IF ls_adm_esc-equnr IS NOT INITIAL.
        SELECT SINGLE tplnr, iwerk, invnr, eqktx FROM v_equi
          INTO ( @ls_adm_esc-tplnr, @ls_adm_esc-iwerk,
                 @lv_adm_eq_invnr, @lv_adm_eq_ktx )
          WHERE equnr = @ls_adm_esc-equnr AND datbi = '99991231'.
      ENDIF.

      DATA: lv_it_plant TYPE werks_d.
      CLEAR lv_it_plant.
      IF ls_adm_esc-iwerk IS NOT INITIAL.
        lv_it_plant = ls_adm_esc-iwerk.
      ELSEIF ls_adm_esc-tplnr CS '1-'. lv_it_plant = '1000'.
      ELSEIF ls_adm_esc-tplnr CS '2-'. lv_it_plant = '2000'.
      ELSE. lv_it_plant = lv_active_plant.
      ENDIF.

      IF lv_it_plant <> lv_active_plant.
        CONTINUE.
      ENDIF.

      " Hitung durasi antrian (detik)
      lv_adm_n_date = ls_adm_esc-erdat.
      IF lv_adm_n_date IS INITIAL. lv_adm_n_date = ls_adm_esc-qmdat. ENDIF.
      lv_adm_n_time = ls_adm_esc-erzeit.
      IF lv_adm_n_time IS INITIAL. lv_adm_n_time = ls_adm_esc-mzeit. ENDIF.
      lv_adm_el_sec = ( sy-datum - lv_adm_n_date ) * 86400 + ( sy-uzeit - lv_adm_n_time ).
      IF lv_adm_el_sec < 900.
        " Masih dalam 15 menit
        CONTINUE.
      ENDIF.

      " Tentukan Unit Kerusakan (Cek Floc + Master Equipment GD035/MOCKUP)
      CONCATENATE ls_adm_esc-tplnr lv_adm_eq_invnr lv_adm_eq_ktx ls_adm_esc-qmtxt
        INTO lv_adm_floc_u SEPARATED BY space.
      TRANSLATE lv_adm_floc_u TO UPPER CASE.
      CLEAR: lv_adm_unit, lv_adm_pic_nik, lv_adm_pic_nm."""

target_norm = target.replace('\r\n', '\n')
c_norm = c.replace('\r\n', '\n')
assert target_norm in c_norm, "Target not found in admin_req_list"
c_norm = c_norm.replace(target_norm, replacement.replace('\r\n', '\n'), 1)

with open(path, 'wb') as f:
    f.write(c_norm.replace('\n', '\r\n').encode('utf-8'))

print("Updated admin_req_list/oninitialization.abap successfully")


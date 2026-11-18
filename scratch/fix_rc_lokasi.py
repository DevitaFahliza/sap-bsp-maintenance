path = 'pages/req_create/oninputprocessing.abap'
with open(path, 'r', encoding='utf-8') as f:
    c = f.read()

target = """    CONCATENATE ls_notif_real-funct_loc lv_floc_u lv_rc_eq_invnr
                lv_rc_eq_ktx gv_equnr gv_lokasi gv_short_text
      INTO lv_floc_u SEPARATED BY space."""

replacement = """    CONCATENATE ls_notif_real-funct_loc lv_floc_u lv_rc_eq_invnr
                lv_rc_eq_ktx gv_equnr lv_short_txt
      INTO lv_floc_u SEPARATED BY space."""

target_norm = target.replace('\r\n', '\n')
c_norm = c.replace('\r\n', '\n')
assert target_norm in c_norm, "Target not found in req_create/oninputprocessing.abap"
c_norm = c_norm.replace(target_norm, replacement.replace('\r\n', '\n'), 1)

clean_bytes = c_norm.replace('\n', '\r\n').encode('utf-8')
with open(path, 'wb') as f:
    f.write(clean_bytes)

print("Updated req_create/oninputprocessing.abap successfully. Double CRLF count:", clean_bytes.count(b'\r\r\n'))


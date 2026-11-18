path = 'pages/mekanik_task_list/oninputprocessing.abap'
with open(path, 'r', encoding='utf-8') as f:
    c = f.read()

target = """      SELECT SINGLE nama_karyawan FROM zuser_maint
        INTO @lv_reass_source_nm WHERE nik = @lv_secure_nik.
      IF lv_reass_source_nm IS INITIAL. lv_reass_source_nm = lv_secure_nik. ENDIF.

      SELECT SINGLE nama_karyawan sub_endpoint sub_p256dh sub_auth
        FROM zuser_maint
        INTO ( @lv_reass_target_nm, @lv_reass_sub_end,
               @lv_reass_sub_p256dh, @lv_reass_sub_auth )
        WHERE nik = @lv_reass_target_nik."""

replacement = """      SELECT SINGLE nama_karyawan FROM zuser_maint
        INTO lv_reass_source_nm WHERE nik = lv_secure_nik.
      IF lv_reass_source_nm IS INITIAL. lv_reass_source_nm = lv_secure_nik. ENDIF.

      SELECT SINGLE nama_karyawan sub_endpoint sub_p256dh sub_auth
        FROM zuser_maint
        INTO ( lv_reass_target_nm, lv_reass_sub_end,
               lv_reass_sub_p256dh, lv_reass_sub_auth )
        WHERE nik = lv_reass_target_nik."""

target_norm = target.replace('\r\n', '\n')
c_norm = c.replace('\r\n', '\n')

assert target_norm in c_norm, "Target block not found"
c_norm = c_norm.replace(target_norm, replacement.replace('\r\n', '\n'), 1)

# Write back in binary with CRLF
clean_bytes = c_norm.replace('\n', '\r\n').encode('utf-8')
with open(path, 'wb') as f:
    f.write(clean_bytes)

print("Updated oninputprocessing.abap successfully. Verification:")
print("Count \\r\\r\\n:", clean_bytes.count(b'\r\r\n'))
print("Count \\r\\n:", clean_bytes.count(b'\r\n'))


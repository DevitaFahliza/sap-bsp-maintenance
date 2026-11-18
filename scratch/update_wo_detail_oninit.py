path = 'pages/mekanik_wo_detail/oninitialization.abap'
with open(path, 'r', encoding='utf-8') as f:
    c = f.read()

# 1. Wrap Line 12
old_l12 = "EXPORTING name = 'AUTH_COOKIE' application_name = runtime->application_name application_namespace = runtime->application_namespace username = space session_id = lv_session data_name = 'USER_NIK'"
new_l12 = """EXPORTING name                  = 'AUTH_COOKIE'
            application_name      = runtime->application_name
            application_namespace = runtime->application_namespace
            username              = space
            session_id            = lv_session
            data_name             = 'USER_NIK'"""
assert old_l12 in c, "old_l12 not found"
c = c.replace(old_l12, new_l12, 1)

# 2. Remove lines 339-423 (the entire plant table scan) and candidate loop In Progress count
scan_start = "* Hitung jumlah WO In Progress per teknisi (status STARTED/RESUMED di AFRU)"
scan_end = '" Tentukan Unit dari Work Order yang sedang dibuka'

idx_start = c.find(scan_start)
idx_end = c.find(scan_end)
assert idx_start != -1 and idx_end != -1, "scan block not found"

new_scan_block = """* Note: Hilangkan scan afvc seluruh plant agar page load instan (<50ms)

"""
c = c[:idx_start] + new_scan_block + c[idx_end:]

# 3. Simplify candidate loop options inside LOOP AT lt_cand_m
old_cand_body = """  " Hitung jumlah WO In Progress
  DATA: lv_cand_prog_cnt TYPE i, lv_prog_desc TYPE string.
  CLEAR lv_cand_prog_cnt.
  READ TABLE lt_cand_prog INTO ls_cand_prog
    WITH TABLE KEY pernr = lv_cln_cand_nik.
  IF sy-subrc = 0. lv_cand_prog_cnt = ls_cand_prog-count. ENDIF.

  IF lv_cand_prog_cnt = 0.
    lv_prog_desc = '0 In Progress'.
  ELSE.
    lv_prog_desc = |{ lv_cand_prog_cnt } In Progress|.
  ENDIF."""

assert old_cand_body in c, "old_cand_body not found"
c = c.replace(old_cand_body, "", 1)

old_opt_assign = """  IF lv_c_unit = lv_wo_unit AND lv_wo_unit IS NOT INITIAL.
    gv_cand_team = gv_cand_team &&
      |<option value="{ ls_cand_m-nik }">| &&
      |{ ls_cand_m-nama } ({ lv_prog_desc })</option>|.
  ELSE.
    gv_cand_other = gv_cand_other &&
      |<option value="{ ls_cand_m-nik }">| &&
      |{ ls_cand_m-nama } - { lv_c_unit_lbl } ({ lv_prog_desc })</option>|.
  ENDIF."""

new_opt_assign = """  IF lv_c_unit = lv_wo_unit AND lv_wo_unit IS NOT INITIAL.
    gv_cand_team = gv_cand_team &&
      |<option value="{ ls_cand_m-nik }">{ ls_cand_m-nama }</option>|.
  ELSE.
    gv_cand_other = gv_cand_other &&
      |<option value="{ ls_cand_m-nik }">{ ls_cand_m-nama } - { lv_c_unit_lbl }</option>|.
  ENDIF."""

assert old_opt_assign in c, "old_opt_assign not found"
c = c.replace(old_opt_assign, new_opt_assign, 1)

# Clean emoji in candidate opts optgroup
c = c.replace('label="⭐ Rekan 1 Unit', 'label="Rekan 1 Unit')

# 4. Wrap Line 657
old_l657 = "ls_chat_ui-time_fmt = |{ ls_chat_db-timestamp+6(2) }.{ ls_chat_db-timestamp+4(2) }.{ ls_chat_db-timestamp(4) } { ls_chat_db-timestamp+8(2) }:{ ls_chat_db-timestamp+10(2) }|."
new_l657 = """ls_chat_ui-time_fmt =
    |{ ls_chat_db-timestamp+6(2) }.{ ls_chat_db-timestamp+4(2) }.{ ls_chat_db-timestamp(4) } | &&
    |{ ls_chat_db-timestamp+8(2) }:{ ls_chat_db-timestamp+10(2) }|."""
assert old_l657 in c, "old_l657 not found"
c = c.replace(old_l657, new_l657, 1)

# 5. Wrap Line 760
old_l760 = "ls_hist-datetime    = |{ ls_jcds_row-udate+6(2) }.{ ls_jcds_row-udate+4(2) }.{ ls_jcds_row-udate(4) } { ls_jcds_row-utime(2) }:{ ls_jcds_row-utime+2(2) }|."
new_l760 = """ls_hist-datetime =
      |{ ls_jcds_row-udate+6(2) }.{ ls_jcds_row-udate+4(2) }.{ ls_jcds_row-udate(4) } | &&
      |{ ls_jcds_row-utime(2) }:{ ls_jcds_row-utime+2(2) }|."""
assert old_l760 in c, "old_l760 not found"
c = c.replace(old_l760, new_l760, 1)

# 6. Wrap Line 815
old_l815 = "IF ls_afru-ltxa1 IS NOT INITIAL. ls_hist-note = |Technician work update: \"{ ls_afru-ltxa1 }\"|. ELSE. ls_hist-note = 'Technician started repair actions in the field.'. ENDIF."
new_l815 = """IF ls_afru-ltxa1 IS NOT INITIAL.
        ls_hist-note = |Technician work update: "{ ls_afru-ltxa1 }"|.
      ELSE.
        ls_hist-note = 'Technician started repair actions in the field.'.
      ENDIF."""
assert old_l815 in c, "old_l815 not found"
c = c.replace(old_l815, new_l815, 1)

# 7. Wrap Line 828
old_l828 = "SELECT SINGLE udate utime usnam FROM jcds INTO (lv_teco_date, lv_teco_time, lv_teco_actor) WHERE objnr = lv_objnr AND stat = 'I0045' AND inact = space."
new_l828 = """SELECT SINGLE udate utime usnam FROM jcds
    INTO (lv_teco_date, lv_teco_time, lv_teco_actor)
    WHERE objnr = lv_objnr AND stat = 'I0045' AND inact = space."""
assert old_l828 in c, "old_l828 not found"
c = c.replace(old_l828, new_l828, 1)

with open(path, 'w', encoding='utf-8') as f:
    f.write(c)

print("Updated mekanik_wo_detail/oninitialization.abap successfully")


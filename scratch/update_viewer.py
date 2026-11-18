import sys

with open('pages/viewer/oninitialization_copy.abap', 'r', encoding='utf-8') as f:
    content = f.read()

# 1. Update DASHBOARD ty_afru_last and bulk query
target1 = """  TYPES: BEGIN OF ty_afru_last,
           aufnr TYPE afru-aufnr,
           ltxa1 TYPE afru-ltxa1,
         END OF ty_afru_last.
  DATA: lt_afru_last TYPE HASHED TABLE OF ty_afru_last WITH UNIQUE KEY aufnr,
        ls_afru_last  TYPE ty_afru_last.

  IF lt_base_wo[] IS NOT INITIAL.
    SELECT aufnr, rueck, rmzhl, ltxa1 FROM afru
      FOR ALL ENTRIES IN @lt_base_wo
      WHERE aufnr = @lt_base_wo-aufnr AND stokz = @space
      INTO TABLE @lt_afru_conf_bulk.

    SORT lt_afru_conf_bulk BY aufnr ASCENDING rueck DESCENDING rmzhl DESCENDING.

    LOOP AT lt_afru_conf_bulk INTO ls_afru_conf_b.
      READ TABLE lt_afru_last TRANSPORTING NO FIELDS WITH TABLE KEY aufnr = ls_afru_conf_b-aufnr.
      IF sy-subrc <> 0.
        ls_afru_last-aufnr = ls_afru_conf_b-aufnr.
        ls_afru_last-ltxa1 = ls_afru_conf_b-ltxa1.
        INSERT ls_afru_last INTO TABLE lt_afru_last.
      ENDIF.
    ENDLOOP.
  ENDIF."""

repl1 = """  TYPES: BEGIN OF ty_afru_last,
           aufnr TYPE afru-aufnr,
           aueru TYPE afru-aueru,
           ltxa1 TYPE afru-ltxa1,
         END OF ty_afru_last.
  DATA: lt_afru_last TYPE HASHED TABLE OF ty_afru_last WITH UNIQUE KEY aufnr,
        ls_afru_last  TYPE ty_afru_last.

  TYPES: BEGIN OF ty_bd_sub,
           aufnr TYPE zmaint_wo_breakd-aufnr,
         END OF ty_bd_sub.
  DATA: lt_breakd_sub TYPE HASHED TABLE OF ty_bd_sub WITH UNIQUE KEY aufnr.

  IF lt_base_wo[] IS NOT INITIAL.
    SELECT aufnr, rueck, rmzhl, aueru, ltxa1 FROM afru
      FOR ALL ENTRIES IN @lt_base_wo
      WHERE aufnr = @lt_base_wo-aufnr AND stokz = @space
      INTO TABLE @lt_afru_conf_bulk.

    SORT lt_afru_conf_bulk BY aufnr ASCENDING rueck DESCENDING rmzhl DESCENDING.

    LOOP AT lt_afru_conf_bulk INTO ls_afru_conf_b.
      READ TABLE lt_afru_last TRANSPORTING NO FIELDS WITH TABLE KEY aufnr = ls_afru_conf_b-aufnr.
      IF sy-subrc <> 0.
        ls_afru_last-aufnr = ls_afru_conf_b-aufnr.
        ls_afru_last-aueru = ls_afru_conf_b-aueru.
        ls_afru_last-ltxa1 = ls_afru_conf_b-ltxa1.
        INSERT ls_afru_last INTO TABLE lt_afru_last.
      ENDIF.
    ENDLOOP.

    SELECT aufnr FROM zmaint_wo_breakd
      FOR ALL ENTRIES IN @lt_base_wo
      WHERE aufnr = @lt_base_wo-aufnr
      INTO TABLE @lt_breakd_sub.
  ENDIF."""

# Also update ty_afru_conf definition to include aueru
target1_conf = """  TYPES: BEGIN OF ty_afru_conf,
           aufnr TYPE afru-aufnr,
           rueck TYPE afru-rueck,
           rmzhl TYPE afru-rmzhl,
           ltxa1 TYPE afru-ltxa1,
         END OF ty_afru_conf."""

repl1_conf = """  TYPES: BEGIN OF ty_afru_conf,
           aufnr TYPE afru-aufnr,
           rueck TYPE afru-rueck,
           rmzhl TYPE afru-rmzhl,
           aueru TYPE afru-aueru,
           ltxa1 TYPE afru-ltxa1,
         END OF ty_afru_conf."""

# 2. Update DASHBOARD status evaluation
target2 = """    IF <fs_base>-idat2 IS NOT INITIAL AND <fs_base>-idat2 <> '00000000'.
      <fs_base>-status_code = 'COMPLETED'.
    ELSEIF lv_b_sys_status CS 'TECO'.
      <fs_base>-status_code = 'COMPLETED'.
    ELSEIF lv_b_sys_status CS 'CNF' AND NOT lv_b_sys_status CS 'PCNF'.
      <fs_base>-status_code = 'WAIT_TECO'.
    ELSEIF lv_b_user_status CS 'HOLD' OR lv_b_sys_status CS 'MSPT' OR <fs_base>-has_part = 'X'.
      <fs_base>-status_code = 'HOLD'.
    ELSEIF lv_b_sys_status CS 'PCNF' OR lv_b_user_status CS 'PROG'.
      <fs_base>-status_code = 'PROGRESS'.
    ELSE.
      IF lv_last_conf_text = 'STARTED' OR lv_last_conf_text = 'RESUMED'.
        <fs_base>-status_code = 'PROGRESS'.
      ELSE.
        <fs_base>-status_code = 'RELEASED'.
      ENDIF.
    ENDIF."""

repl2 = """    DATA: lv_b_auf_cl TYPE string.
    lv_b_auf_cl = <fs_base>-aufnr.
    SHIFT lv_b_auf_cl LEFT DELETING LEADING '0'.

    DATA: lv_is_submitted_b TYPE abap_bool.
    lv_is_submitted_b = abap_false.

    READ TABLE lt_breakd_sub TRANSPORTING NO FIELDS WITH TABLE KEY aufnr = <fs_base>-aufnr.
    IF sy-subrc = 0.
      lv_is_submitted_b = abap_true.
    ELSE.
      READ TABLE lt_breakd_sub TRANSPORTING NO FIELDS WITH TABLE KEY aufnr = lv_b_auf_cl.
      IF sy-subrc = 0.
        lv_is_submitted_b = abap_true.
      ENDIF.
    ENDIF.

    IF lv_is_submitted_b = abap_false.
      READ TABLE lt_afru_last INTO ls_afru_last WITH TABLE KEY aufnr = <fs_base>-aufnr.
      IF sy-subrc <> 0.
        READ TABLE lt_afru_last INTO ls_afru_last WITH TABLE KEY aufnr = lv_b_auf_cl.
      ENDIF.
      IF sy-subrc = 0.
        DATA(lv_last_conf_u) = ls_afru_last-ltxa1.
        TRANSLATE lv_last_conf_u TO UPPER CASE.
        IF ls_afru_last-aueru = 'X' OR lv_last_conf_u CS 'SELESAI' OR lv_last_conf_u CS 'COMPLETED'.
          lv_is_submitted_b = abap_true.
        ENDIF.
      ENDIF.
    ENDIF.

    IF <fs_base>-idat2 IS NOT INITIAL AND <fs_base>-idat2 <> '00000000'.
      <fs_base>-status_code = 'COMPLETED'.
    ELSEIF lv_b_sys_status CS 'TECO'.
      <fs_base>-status_code = 'COMPLETED'.
    ELSEIF ( lv_b_sys_status CS 'CNF' AND NOT lv_b_sys_status CS 'PCNF' ) OR lv_is_submitted_b = abap_true.
      <fs_base>-status_code = 'WAIT_TECO'.
    ELSEIF lv_b_user_status CS 'HOLD' OR lv_b_sys_status CS 'MSPT' OR <fs_base>-has_part = 'X'.
      <fs_base>-status_code = 'HOLD'.
    ELSEIF lv_b_sys_status CS 'PCNF' OR lv_b_user_status CS 'PROG'.
      <fs_base>-status_code = 'PROGRESS'.
    ELSE.
      IF lv_last_conf_text = 'STARTED' OR lv_last_conf_text = 'RESUMED'.
        <fs_base>-status_code = 'PROGRESS'.
      ELSE.
        <fs_base>-status_code = 'RELEASED'.
      ENDIF.
    ENDIF."""

# 3. Update CNC_SUITE afru and zmaint_wo_breakd queries
target3 = """  TYPES: BEGIN OF ty_c_afru_t,
           aufnr TYPE afru-aufnr,
           rueck TYPE afru-rueck,
           rmzhl TYPE afru-rmzhl,
           ltxa1 TYPE afru-ltxa1,
         END OF ty_c_afru_t.
  DATA: lt_c_afru_raw TYPE TABLE OF ty_c_afru_t.

  IF lt_cwo_rec IS NOT INITIAL.
    SELECT aufnr, rueck, rmzhl, ltxa1 FROM afru
      FOR ALL ENTRIES IN @lt_cwo_rec
      WHERE aufnr = @lt_cwo_rec-aufnr AND stokz = @space
      INTO TABLE @lt_c_afru_raw.

    SORT lt_c_afru_raw BY aufnr ASCENDING rueck DESCENDING rmzhl DESCENDING.

    LOOP AT lt_c_afru_raw INTO DATA(ls_c_afru).
      READ TABLE lt_afru_last TRANSPORTING NO FIELDS WITH TABLE KEY aufnr = ls_c_afru-aufnr.
      IF sy-subrc <> 0.
        ls_afru_last-aufnr = ls_c_afru-aufnr.
        ls_afru_last-ltxa1 = ls_c_afru-ltxa1.
        INSERT ls_afru_last INTO TABLE lt_afru_last.
      ENDIF.
    ENDLOOP.
  ENDIF."""

repl3 = """  TYPES: BEGIN OF ty_c_afru_t,
           aufnr TYPE afru-aufnr,
           rueck TYPE afru-rueck,
           rmzhl TYPE afru-rmzhl,
           aueru TYPE afru-aueru,
           ltxa1 TYPE afru-ltxa1,
         END OF ty_c_afru_t.
  DATA: lt_c_afru_raw TYPE TABLE OF ty_c_afru_t.

  TYPES: BEGIN OF ty_c_zbd,
           aufnr TYPE zmaint_wo_breakd-aufnr,
         END OF ty_c_zbd.
  DATA: lt_c_zbd TYPE HASHED TABLE OF ty_c_zbd WITH UNIQUE KEY aufnr.

  IF lt_cwo_rec IS NOT INITIAL.
    SELECT aufnr, rueck, rmzhl, aueru, ltxa1 FROM afru
      FOR ALL ENTRIES IN @lt_cwo_rec
      WHERE aufnr = @lt_cwo_rec-aufnr AND stokz = @space
      INTO TABLE @lt_c_afru_raw.

    SORT lt_c_afru_raw BY aufnr ASCENDING rueck DESCENDING rmzhl DESCENDING.

    LOOP AT lt_c_afru_raw INTO DATA(ls_c_afru).
      READ TABLE lt_afru_last TRANSPORTING NO FIELDS WITH TABLE KEY aufnr = ls_c_afru-aufnr.
      IF sy-subrc <> 0.
        ls_afru_last-aufnr = ls_c_afru-aufnr.
        ls_afru_last-aueru = ls_c_afru-aueru.
        ls_afru_last-ltxa1 = ls_c_afru-ltxa1.
        INSERT ls_afru_last INTO TABLE lt_afru_last.
      ENDIF.
    ENDLOOP.

    SELECT aufnr FROM zmaint_wo_breakd
      FOR ALL ENTRIES IN @lt_cwo_rec
      WHERE aufnr = @lt_cwo_rec-aufnr
      INTO TABLE @lt_c_zbd.
  ENDIF."""

# 4. Update CNC_SUITE status evaluation
target4 = """    " 2. Jika belum COMPLETED (belum TECO), klasifikasikan: MENUNGGU TECO vs ON HOLD vs PROGRESS (Persis 100% seperti admin_wo_list)
    IF lv_cwo_state <> 'COMPLETED'.
      " A. MENUNGGU TECO: Pekerjaan fisik benar-benar selesai (CNF penuh dan BUKAN PCNF)
      IF ls_c_map_row-sys_text CS 'CNF' AND NOT ls_c_map_row-sys_text CS 'PCNF'.
        lv_cwo_state = 'WAIT_TECO'.

      " B. ON HOLD: Pekerjaan belum selesai (bukan CNF), dan ada PR aktif atau status User/Sistem menandakan HOLD/MSPT
      ELSEIF lv_cwo_pr IS NOT INITIAL
         OR ls_c_map_row-user_text CS 'HOLD'
         OR ls_c_map_row-sys_text CS 'MSPT'.
        READ TABLE lt_afru_last INTO ls_afru_last WITH TABLE KEY aufnr = ls_cwo_rec-aufnr.
        IF sy-subrc = 0 AND ( ls_afru_last-ltxa1 CS 'HOLD-RUN' OR ls_afru_last-ltxa1 CS 'MESIN JALAN' ).
          lv_cwo_state = 'HOLD_RUN'.
        ELSE.
          lv_cwo_state = 'HOLD_STOP'.
        ENDIF.
        IF lv_cwo_pr_date IS INITIAL AND ls_cwo_rec-erdat IS NOT INITIAL.
          lv_cwo_pr_date = |{ ls_cwo_rec-erdat+6(2) }.{ ls_cwo_rec-erdat+4(2) }.{ ls_cwo_rec-erdat(4) }|.
        ENDIF.

      " C. IN PROGRESS: Pekerjaan sedang berjalan (PCNF atau user status PROG)
      ELSEIF ls_c_map_row-sys_text CS 'PCNF' OR ls_c_map_row-user_text CS 'PROG'.
        lv_cwo_state = 'PROGRESS'.

      ELSE.
        " Cek JEST langsung untuk I0010 (CNF) vs I0009 (PCNF)
        CLEAR: lv_j_cnf_chk, lv_j_pcnf_chk.
        SELECT SINGLE stat FROM jest INTO lv_st_chk
          WHERE objnr = ls_cwo_rec-objnr AND stat = 'I0010' AND inact = space.
        IF sy-subrc = 0. lv_j_cnf_chk = abap_true. ENDIF.

        SELECT SINGLE stat FROM jest INTO lv_st_chk
          WHERE objnr = ls_cwo_rec-objnr AND stat = 'I0009' AND inact = space.
        IF sy-subrc = 0. lv_j_pcnf_chk = abap_true. ENDIF.

        IF lv_j_cnf_chk = abap_true AND lv_j_pcnf_chk = abap_false.
          lv_cwo_state = 'WAIT_TECO'.
        ELSEIF lv_cwo_pr IS NOT INITIAL OR ls_c_map_row-user_text CS 'HOLD' OR ls_c_map_row-sys_text CS 'MSPT'.
          READ TABLE lt_afru_last INTO ls_afru_last WITH TABLE KEY aufnr = ls_cwo_rec-aufnr.
          IF sy-subrc = 0 AND ( ls_afru_last-ltxa1 CS 'HOLD-RUN' OR ls_afru_last-ltxa1 CS 'MESIN JALAN' ).
            lv_cwo_state = 'HOLD_RUN'.
          ELSE.
            lv_cwo_state = 'HOLD_STOP'.
          ENDIF.
        ELSEIF lv_j_pcnf_chk = abap_true.
          lv_cwo_state = 'PROGRESS'.
        ELSE.
          " Cek konfirmasi AFRU terakhir apakah ada teks SELESAI
          READ TABLE lt_afru_last INTO ls_afru_last WITH TABLE KEY aufnr = ls_cwo_rec-aufnr.
          IF sy-subrc = 0 AND ls_afru_last-ltxa1 CS 'SELESAI'.
            lv_cwo_state = 'WAIT_TECO'.
          ELSE.
            lv_cwo_state = 'RELEASED'.
          ENDIF.
        ENDIF.
      ENDIF.
    ENDIF.

    IF lv_cwo_state = 'HOLD' AND lv_cwo_pr_date IS INITIAL.
      IF ls_cwo_rec-erdat IS NOT INITIAL.
        lv_cwo_pr_date = |{ ls_cwo_rec-erdat+6(2) }.{ ls_cwo_rec-erdat+4(2) }.{ ls_cwo_rec-erdat(4) }|.
      ENDIF.
    ENDIF.

    DATA(lv_cwo_is_open_c) = xsdbool( ls_cwo_rec-idat2 IS INITIAL OR ls_cwo_rec-idat2 = '00000000' )."""

repl4 = """    DATA: lv_cwo_is_sub TYPE abap_bool VALUE abap_false.
    DATA: lv_cwo_cl     TYPE string.
    lv_cwo_cl = ls_cwo_rec-aufnr.
    SHIFT lv_cwo_cl LEFT DELETING LEADING '0'.

    READ TABLE lt_c_zbd TRANSPORTING NO FIELDS WITH TABLE KEY aufnr = ls_cwo_rec-aufnr.
    IF sy-subrc = 0.
      lv_cwo_is_sub = abap_true.
    ELSE.
      READ TABLE lt_c_zbd TRANSPORTING NO FIELDS WITH TABLE KEY aufnr = lv_cwo_cl.
      IF sy-subrc = 0.
        lv_cwo_is_sub = abap_true.
      ENDIF.
    ENDIF.

    READ TABLE lt_afru_last INTO ls_afru_last WITH TABLE KEY aufnr = ls_cwo_rec-aufnr.
    IF sy-subrc <> 0.
      READ TABLE lt_afru_last INTO ls_afru_last WITH TABLE KEY aufnr = lv_cwo_cl.
    ENDIF.

    IF lv_cwo_is_sub = abap_false AND sy-subrc = 0.
      DATA: lv_c_afru_u TYPE string.
      lv_c_afru_u = ls_afru_last-ltxa1.
      TRANSLATE lv_c_afru_u TO UPPER CASE.
      IF ls_afru_last-aueru = 'X' OR lv_c_afru_u CS 'SELESAI' OR lv_c_afru_u CS 'COMPLETED'.
        lv_cwo_is_sub = abap_true.
      ENDIF.
    ENDIF.

    " 2. Jika belum COMPLETED (belum TECO), klasifikasikan: MENUNGGU TECO vs ON HOLD vs PROGRESS
    IF lv_cwo_state <> 'COMPLETED'.
      " A. MENUNGGU TECO: Pekerjaan fisik selesai (CNF penuh atau sudah disubmit teknisi)
      IF ( ls_c_map_row-sys_text CS 'CNF' AND NOT ls_c_map_row-sys_text CS 'PCNF' )
         OR lv_cwo_is_sub = abap_true.
        lv_cwo_state = 'WAIT_TECO'.

      " B. ON HOLD: Pekerjaan belum selesai (bukan CNF), dan ada PR aktif atau status User/Sistem HOLD/MSPT
      ELSEIF lv_cwo_pr IS NOT INITIAL
         OR ls_c_map_row-user_text CS 'HOLD'
         OR ls_c_map_row-sys_text CS 'MSPT'.
        IF ls_afru_last-aufnr IS NOT INITIAL
           AND ( ls_afru_last-ltxa1 CS 'HOLD-RUN' OR ls_afru_last-ltxa1 CS 'MESIN JALAN' ).
          lv_cwo_state = 'HOLD_RUN'.
        ELSE.
          lv_cwo_state = 'HOLD_STOP'.
        ENDIF.
        IF lv_cwo_pr_date IS INITIAL AND ls_cwo_rec-erdat IS NOT INITIAL.
          lv_cwo_pr_date = |{ ls_cwo_rec-erdat+6(2) }.{ ls_cwo_rec-erdat+4(2) }.{ ls_cwo_rec-erdat(4) }|.
        ENDIF.

      " C. IN PROGRESS: Pekerjaan sedang berjalan (PCNF atau user status PROG)
      ELSEIF ls_c_map_row-sys_text CS 'PCNF' OR ls_c_map_row-user_text CS 'PROG'.
        lv_cwo_state = 'PROGRESS'.

      ELSE.
        " Cek JEST langsung untuk I0010 (CNF) vs I0009 (PCNF)
        CLEAR: lv_j_cnf_chk, lv_j_pcnf_chk.
        SELECT SINGLE stat FROM jest INTO lv_st_chk
          WHERE objnr = ls_cwo_rec-objnr AND stat = 'I0010' AND inact = space.
        IF sy-subrc = 0. lv_j_cnf_chk = abap_true. ENDIF.

        SELECT SINGLE stat FROM jest INTO lv_st_chk
          WHERE objnr = ls_cwo_rec-objnr AND stat = 'I0009' AND inact = space.
        IF sy-subrc = 0. lv_j_pcnf_chk = abap_true. ENDIF.

        IF ( lv_j_cnf_chk = abap_true AND lv_j_pcnf_chk = abap_false ) OR lv_cwo_is_sub = abap_true.
          lv_cwo_state = 'WAIT_TECO'.
        ELSEIF lv_cwo_pr IS NOT INITIAL OR ls_c_map_row-user_text CS 'HOLD' OR ls_c_map_row-sys_text CS 'MSPT'.
          IF ls_afru_last-aufnr IS NOT INITIAL
             AND ( ls_afru_last-ltxa1 CS 'HOLD-RUN' OR ls_afru_last-ltxa1 CS 'MESIN JALAN' ).
            lv_cwo_state = 'HOLD_RUN'.
          ELSE.
            lv_cwo_state = 'HOLD_STOP'.
          ENDIF.
        ELSEIF lv_j_pcnf_chk = abap_true.
          lv_cwo_state = 'PROGRESS'.
        ELSE.
          lv_cwo_state = 'RELEASED'.
        ENDIF.
      ENDIF.
    ENDIF.

    IF lv_cwo_state = 'HOLD' AND lv_cwo_pr_date IS INITIAL.
      IF ls_cwo_rec-erdat IS NOT INITIAL.
        lv_cwo_pr_date = |{ ls_cwo_rec-erdat+6(2) }.{ ls_cwo_rec-erdat+4(2) }.{ ls_cwo_rec-erdat(4) }|.
      ENDIF.
    ENDIF.

    DATA(lv_cwo_is_open_c) = xsdbool( ls_cwo_rec-idat2 IS INITIAL OR ls_cwo_rec-idat2 = '00000000' ).
    IF lv_cwo_state = 'COMPLETED'.
      lv_cwo_is_open_c = abap_false.
    ENDIF."""

targets = [
    ("target1_conf", target1_conf, repl1_conf),
    ("target1", target1, repl1),
    ("target2", target2, repl2),
    ("target3", target3, repl3),
    ("target4", target4, repl4)
]

new_content = content
for name, t, r in targets:
    if t not in content:
        # Check if already replaced
        if r in content:
            print(f"{name} already replaced")
        else:
            print(f"FAILED to find {name}")
            sys.exit(1)
    else:
        new_content = new_content.replace(t, r, 1)
        print(f"Replaced {name}")

with open('pages/viewer/oninitialization_copy.abap', 'w', encoding='utf-8', newline='\r\n') as f:
    f.write(new_content)

with open('pages/viewer/oninitialization.abap', 'w', encoding='utf-8', newline='\r\n') as f:
    f.write(new_content)

print("SUCCESS: Updated both oninitialization_copy.abap and oninitialization.abap")

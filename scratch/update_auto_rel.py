import re

# 1. Update pages/mekanik_wo_detail/oninitialization.abap
with open('pages/mekanik_wo_detail/oninitialization.abap', 'r', encoding='utf-8') as f:
    mwd = f.read()

mwd_target = """ELSE.
  gv_status_sys = 'RELEASED'.
ENDIF."""

mwd_repl = """ELSE.
  " Periksa apakah status di JEST benar-benar sudah RELEASED (I0002)
  DATA: lv_chk_rel_stat TYPE jest-stat.
  SELECT SINGLE stat FROM jest INTO lv_chk_rel_stat
    WHERE objnr = lv_objnr AND stat = 'I0002' AND inact = space.

  IF sy-subrc <> 0 OR lv_chk_rel_stat IS INITIAL.
    " Auto-release WO yang masih CRTD di SAP
    DATA: lt_mwd_rel_meth TYPE TABLE OF bapi_alm_order_method,
          ls_mwd_rel_meth TYPE bapi_alm_order_method,
          lt_mwd_rel_hdr  TYPE TABLE OF bapi_alm_order_headers_i,
          ls_mwd_rel_hdr  TYPE bapi_alm_order_headers_i,
          lt_mwd_rel_ret  TYPE TABLE OF bapiret2.

    CLEAR: lt_mwd_rel_meth, lt_mwd_rel_hdr, lt_mwd_rel_ret.
    CLEAR ls_mwd_rel_meth.
    ls_mwd_rel_meth-refnumber  = '000001'.
    ls_mwd_rel_meth-objecttype = 'HEADER'.
    ls_mwd_rel_meth-method     = 'RELEASE'.
    ls_mwd_rel_meth-objectkey  = lv_aufnr.
    APPEND ls_mwd_rel_meth TO lt_mwd_rel_meth.

    CLEAR ls_mwd_rel_meth.
    ls_mwd_rel_meth-refnumber  = '000001'.
    ls_mwd_rel_meth-objecttype = ''.
    ls_mwd_rel_meth-method     = 'SAVE'.
    ls_mwd_rel_meth-objectkey  = lv_aufnr.
    APPEND ls_mwd_rel_meth TO lt_mwd_rel_meth.

    ls_mwd_rel_hdr-orderid = lv_aufnr.
    APPEND ls_mwd_rel_hdr TO lt_mwd_rel_hdr.

    CALL FUNCTION 'BAPI_ALM_ORDER_MAINTAIN'
      TABLES
        it_methods = lt_mwd_rel_meth
        it_header  = lt_mwd_rel_hdr
        return     = lt_mwd_rel_ret.

    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.
  ENDIF.
  gv_status_sys = 'RELEASED'.
ENDIF."""

assert mwd_target in mwd, 'mwd_target not found'
mwd = mwd.replace(mwd_target, mwd_repl, 1)
with open('pages/mekanik_wo_detail/oninitialization.abap', 'wb') as f:
    f.write(mwd.replace('\r\n', '\n').replace('\n', '\r\n').encode('utf-8'))
print('Updated mekanik_wo_detail/oninitialization.abap')

# 2. Update pages/admin_wo_create/oninputprocessing.abap
with open('pages/admin_wo_create/oninputprocessing.abap', 'r', encoding='utf-8') as f:
    awc = f.read()

awc_target = """    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.

    GET RUN TIME FIELD lv_h4."""

awc_repl = """    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.

    " AUTO-RELEASE: Pastikan WO baru langsung RELEASED (I0002)
    DATA: lv_awc_objnr TYPE jsto-objnr,
          lv_awc_rel   TYPE jest-stat.
    lv_awc_objnr = 'OR' && lv_order_no.
    SELECT SINGLE stat FROM jest INTO lv_awc_rel
      WHERE objnr = lv_awc_objnr AND stat = 'I0002' AND inact = space.
    IF sy-subrc <> 0 OR lv_awc_rel IS INITIAL.
      DATA: lt_awc_rel_m TYPE TABLE OF bapi_alm_order_method,
            ls_awc_rel_m TYPE bapi_alm_order_method,
            lt_awc_rel_h TYPE TABLE OF bapi_alm_order_headers_i,
            ls_awc_rel_h TYPE bapi_alm_order_headers_i,
            lt_awc_rel_r TYPE TABLE OF bapiret2.

      CLEAR: lt_awc_rel_m, lt_awc_rel_h, lt_awc_rel_r.
      ls_awc_rel_m-refnumber  = '000001'.
      ls_awc_rel_m-objecttype = 'HEADER'.
      ls_awc_rel_m-method     = 'RELEASE'.
      ls_awc_rel_m-objectkey  = lv_order_no.
      APPEND ls_awc_rel_m TO lt_awc_rel_m.

      ls_awc_rel_m-refnumber  = '000001'.
      ls_awc_rel_m-objecttype = ''.
      ls_awc_rel_m-method     = 'SAVE'.
      ls_awc_rel_m-objectkey  = lv_order_no.
      APPEND ls_awc_rel_m TO lt_awc_rel_m.

      ls_awc_rel_h-orderid = lv_order_no.
      APPEND ls_awc_rel_h TO lt_awc_rel_h.

      CALL FUNCTION 'BAPI_ALM_ORDER_MAINTAIN'
        TABLES
          it_methods = lt_awc_rel_m
          it_header  = lt_awc_rel_h
          return     = lt_awc_rel_r.
      CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.
    ENDIF.

    GET RUN TIME FIELD lv_h4."""

assert awc_target in awc, 'awc_target not found'
awc = awc.replace(awc_target, awc_repl, 1)
with open('pages/admin_wo_create/oninputprocessing.abap', 'wb') as f:
    f.write(awc.replace('\r\n', '\n').replace('\n', '\r\n').encode('utf-8'))
print('Updated admin_wo_create/oninputprocessing.abap')

# 3. Update pages/mekanik_task_list/oninputprocessing.abap
with open('pages/mekanik_task_list/oninputprocessing.abap', 'r', encoding='utf-8') as f:
    mtl_inp = f.read()

mtl_inp_target = """  IF sy-subrc = 0 OR lv_order_no IS INITIAL OR lv_order_no(1) = '%'.
    gv_message =
      |⚠️ Gagal generate Work Order! Pesan SAP: { ls_ret_claim-message }|.
    RETURN.
  ENDIF.

  " 6. HITUNG DURASI LEAD TIME RESPON (T1 - T0)"""

mtl_inp_repl = """  IF sy-subrc = 0 OR lv_order_no IS INITIAL OR lv_order_no(1) = '%'.
    gv_message =
      |⚠️ Gagal generate Work Order! Pesan SAP: { ls_ret_claim-message }|.
    RETURN.
  ENDIF.

  " AUTO-RELEASE: Pastikan WO hasil klaim langsung berstatus RELEASED (I0002)
  DATA: lv_clm_objnr TYPE jsto-objnr,
        lv_clm_rel   TYPE jest-stat.
  lv_clm_objnr = 'OR' && lv_order_no.
  SELECT SINGLE stat FROM jest INTO lv_clm_rel
    WHERE objnr = lv_clm_objnr AND stat = 'I0002' AND inact = space.
  IF sy-subrc <> 0 OR lv_clm_rel IS INITIAL.
    DATA: lt_clm_rel_m TYPE TABLE OF bapi_alm_order_method,
          ls_clm_rel_m TYPE bapi_alm_order_method,
          lt_clm_rel_h TYPE TABLE OF bapi_alm_order_headers_i,
          ls_clm_rel_h TYPE bapi_alm_order_headers_i,
          lt_clm_rel_r TYPE TABLE OF bapiret2.

    CLEAR: lt_clm_rel_m, lt_clm_rel_h, lt_clm_rel_r.
    ls_clm_rel_m-refnumber  = '000001'.
    ls_clm_rel_m-objecttype = 'HEADER'.
    ls_clm_rel_m-method     = 'RELEASE'.
    ls_clm_rel_m-objectkey  = lv_order_no.
    APPEND ls_clm_rel_m TO lt_clm_rel_m.

    ls_clm_rel_m-refnumber  = '000001'.
    ls_clm_rel_m-objecttype = ''.
    ls_clm_rel_m-method     = 'SAVE'.
    ls_clm_rel_m-objectkey  = lv_order_no.
    APPEND ls_clm_rel_m TO lt_clm_rel_m.

    ls_clm_rel_h-orderid = lv_order_no.
    APPEND ls_clm_rel_h TO lt_clm_rel_h.

    CALL FUNCTION 'BAPI_ALM_ORDER_MAINTAIN'
      TABLES
        it_methods = lt_clm_rel_m
        it_header  = lt_clm_rel_h
        return     = lt_clm_rel_r.
    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.
  ENDIF.

  " 6. HITUNG DURASI LEAD TIME RESPON (T1 - T0)"""

assert mtl_inp_target in mtl_inp, 'mtl_inp_target not found'
mtl_inp = mtl_inp.replace(mtl_inp_target, mtl_inp_repl, 1)
with open('pages/mekanik_task_list/oninputprocessing.abap', 'wb') as f:
    f.write(mtl_inp.replace('\r\n', '\n').replace('\n', '\r\n').encode('utf-8'))
print('Updated mekanik_task_list/oninputprocessing.abap')

# 4. Update pages/mekanik_task_list/oninitialization.abap
with open('pages/mekanik_task_list/oninitialization.abap', 'r', encoding='utf-8') as f:
    mtl_ini = f.read()

mtl_ini_target = """      IF lv_esc_aufnr IS NOT INITIAL AND lv_esc_aufnr(1) <> '%'.
        lv_esc_cnt = lv_esc_cnt + 1.

        ls_chat_esc-mandt     = sy-mandt."""

mtl_ini_repl = """      IF lv_esc_aufnr IS NOT INITIAL AND lv_esc_aufnr(1) <> '%'.
        lv_esc_cnt = lv_esc_cnt + 1.

        " AUTO-RELEASE: Pastikan WO eskalasi langsung berstatus RELEASED (I0002)
        DATA: lv_esc_objnr TYPE jsto-objnr,
              lv_esc_rel   TYPE jest-stat.
        lv_esc_objnr = 'OR' && lv_esc_aufnr.
        SELECT SINGLE stat FROM jest INTO lv_esc_rel
          WHERE objnr = lv_esc_objnr AND stat = 'I0002' AND inact = space.
        IF sy-subrc <> 0 OR lv_esc_rel IS INITIAL.
          DATA: lt_escr_rel_m TYPE TABLE OF bapi_alm_order_method,
                ls_escr_rel_m TYPE bapi_alm_order_method,
                lt_escr_rel_h TYPE TABLE OF bapi_alm_order_headers_i,
                ls_escr_rel_h TYPE bapi_alm_order_headers_i,
                lt_escr_rel_r TYPE TABLE OF bapiret2.

          CLEAR: lt_escr_rel_m, lt_escr_rel_h, lt_escr_rel_r.
          ls_escr_rel_m-refnumber  = '000001'.
          ls_escr_rel_m-objecttype = 'HEADER'.
          ls_escr_rel_m-method     = 'RELEASE'.
          ls_escr_rel_m-objectkey  = lv_esc_aufnr.
          APPEND ls_escr_rel_m TO lt_escr_rel_m.

          ls_escr_rel_m-refnumber  = '000001'.
          ls_escr_rel_m-objecttype = ''.
          ls_escr_rel_m-method     = 'SAVE'.
          ls_escr_rel_m-objectkey  = lv_esc_aufnr.
          APPEND ls_escr_rel_m TO lt_escr_rel_m.

          ls_escr_rel_h-orderid = lv_esc_aufnr.
          APPEND ls_escr_rel_h TO lt_escr_rel_h.

          CALL FUNCTION 'BAPI_ALM_ORDER_MAINTAIN'
            TABLES
              it_methods = lt_escr_rel_m
              it_header  = lt_escr_rel_h
              return     = lt_escr_rel_r.
          CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.
        ENDIF.

        ls_chat_esc-mandt     = sy-mandt."""

assert mtl_ini_target in mtl_ini, 'mtl_ini_target not found'
mtl_ini = mtl_ini.replace(mtl_ini_target, mtl_ini_repl, 1)
with open('pages/mekanik_task_list/oninitialization.abap', 'wb') as f:
    f.write(mtl_ini.replace('\r\n', '\n').replace('\n', '\r\n').encode('utf-8'))
print('Updated mekanik_task_list/oninitialization.abap')

# 5. Update pages/admin_req_list/oninitialization.abap
with open('pages/admin_req_list/oninitialization.abap', 'r', encoding='utf-8') as f:
    arl_ini = f.read()

arl_ini_target = """      IF lv_adm_aufnr IS NOT INITIAL AND lv_adm_aufnr(1) <> '%'.
        lv_adm_esc_cnt = lv_adm_esc_cnt + 1.

        ls_adm_chat-mandt     = sy-mandt."""

arl_ini_repl = """      IF lv_adm_aufnr IS NOT INITIAL AND lv_adm_aufnr(1) <> '%'.
        lv_adm_esc_cnt = lv_adm_esc_cnt + 1.

        " AUTO-RELEASE: Pastikan WO eskalasi langsung berstatus RELEASED (I0002)
        DATA: lv_adme_objnr TYPE jsto-objnr,
              lv_adme_rel   TYPE jest-stat.
        lv_adme_objnr = 'OR' && lv_adm_aufnr.
        SELECT SINGLE stat FROM jest INTO lv_adme_rel
          WHERE objnr = lv_adme_objnr AND stat = 'I0002' AND inact = space.
        IF sy-subrc <> 0 OR lv_adme_rel IS INITIAL.
          DATA: lt_adme_rel_m TYPE TABLE OF bapi_alm_order_method,
                ls_adme_rel_m TYPE bapi_alm_order_method,
                lt_adme_rel_h TYPE TABLE OF bapi_alm_order_headers_i,
                ls_adme_rel_h TYPE bapi_alm_order_headers_i,
                lt_adme_rel_r TYPE TABLE OF bapiret2.

          CLEAR: lt_adme_rel_m, lt_adme_rel_h, lt_adme_rel_r.
          ls_adme_rel_m-refnumber  = '000001'.
          ls_adme_rel_m-objecttype = 'HEADER'.
          ls_adme_rel_m-method     = 'RELEASE'.
          ls_adme_rel_m-objectkey  = lv_adm_aufnr.
          APPEND ls_adme_rel_m TO lt_adme_rel_m.

          ls_adme_rel_m-refnumber  = '000001'.
          ls_adme_rel_m-objecttype = ''.
          ls_adme_rel_m-method     = 'SAVE'.
          ls_adme_rel_m-objectkey  = lv_adm_aufnr.
          APPEND ls_adme_rel_m TO lt_adme_rel_m.

          ls_adme_rel_h-orderid = lv_adm_aufnr.
          APPEND ls_adme_rel_h TO lt_adme_rel_h.

          CALL FUNCTION 'BAPI_ALM_ORDER_MAINTAIN'
            TABLES
              it_methods = lt_adme_rel_m
              it_header  = lt_adme_rel_h
              return     = lt_adme_rel_r.
          CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.
        ENDIF.

        ls_adm_chat-mandt     = sy-mandt."""

assert arl_ini_target in arl_ini, 'arl_ini_target not found'
arl_ini = arl_ini.replace(arl_ini_target, arl_ini_repl, 1)
with open('pages/admin_req_list/oninitialization.abap', 'wb') as f:
    f.write(arl_ini.replace('\r\n', '\n').replace('\n', '\r\n').encode('utf-8'))
print('Updated admin_req_list/oninitialization.abap')

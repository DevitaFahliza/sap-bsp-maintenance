with open('pages/mekanik_wo_process/oninputprocessing.abap', 'r', encoding='utf-8') as f:
    content = f.read()

target = """  CLEAR lv_error_found.
  LOOP AT lt_detail_return INTO ls_detail_return WHERE type = 'E' OR type = 'A'.
    " Fallback auto-retry jika SAP masih melaporkan not released
    IF ls_detail_return-message CS 'not released' OR
       ls_detail_return-message CS 'nicht freigegeben'.
      CLEAR: lt_rel_meth, lt_rel_hdr, lt_rel_ret.

      ls_rel_hdr-orderid = lv_aufnr_conv.
      APPEND ls_rel_hdr TO lt_rel_hdr.

      CLEAR ls_rel_meth.
      ls_rel_meth-refnumber  = '000001'.
      ls_rel_meth-objecttype = 'HEADER'.
      ls_rel_meth-method     = 'RELEASE'.
      ls_rel_meth-objectkey  = lv_aufnr_conv.
      APPEND ls_rel_meth TO lt_rel_meth.

      CLEAR ls_rel_meth.
      ls_rel_meth-refnumber  = '000001'.
      ls_rel_meth-objecttype = ''.
      ls_rel_meth-method     = 'SAVE'.
      ls_rel_meth-objectkey  = lv_aufnr_conv.
      APPEND ls_rel_meth TO lt_rel_meth.

      CALL FUNCTION 'BAPI_ALM_ORDER_MAINTAIN'
        TABLES
          it_methods = lt_rel_meth
          it_header  = lt_rel_hdr
          return     = lt_rel_ret.
      CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.

      CLEAR: ls_return_conf, lt_detail_return.
      CALL FUNCTION 'BAPI_ALM_CONF_CREATE'
        IMPORTING return = ls_return_conf
        TABLES timetickets = lt_timetickets detail_return = lt_detail_return.
      EXIT.
    ENDIF.
  ENDLOOP.

  CLEAR lv_error_found.
  LOOP AT lt_detail_return INTO ls_detail_return WHERE type = 'E' OR type = 'A'.
    gv_message = |GAGAL! Pesan SAP: { ls_detail_return-message }|. lv_error_found = 'X'. EXIT.
  ENDLOOP."""

repl = """  DATA: lv_need_rel_retry TYPE abap_bool.
  lv_need_rel_retry = abap_false.

  LOOP AT lt_detail_return INTO ls_detail_return WHERE type = 'E' OR type = 'A'.
    IF ls_detail_return-message CS 'not released' OR
       ls_detail_return-message CS 'nicht freigegeben'.
      lv_need_rel_retry = abap_true.
      EXIT.
    ENDIF.
  ENDLOOP.

  IF lv_need_rel_retry = abap_true.
    CLEAR: lt_rel_meth, lt_rel_hdr, lt_rel_ret.

    ls_rel_hdr-orderid = lv_aufnr_conv.
    APPEND ls_rel_hdr TO lt_rel_hdr.

    CLEAR ls_rel_meth.
    ls_rel_meth-refnumber  = '000001'.
    ls_rel_meth-objecttype = 'HEADER'.
    ls_rel_meth-method     = 'RELEASE'.
    ls_rel_meth-objectkey  = lv_aufnr_conv.
    APPEND ls_rel_meth TO lt_rel_meth.

    CLEAR ls_rel_meth.
    ls_rel_meth-refnumber  = '000001'.
    ls_rel_meth-objecttype = ''.
    ls_rel_meth-method     = 'SAVE'.
    ls_rel_meth-objectkey  = lv_aufnr_conv.
    APPEND ls_rel_meth TO lt_rel_meth.

    CALL FUNCTION 'BAPI_ALM_ORDER_MAINTAIN'
      TABLES
        it_methods = lt_rel_meth
        it_header  = lt_rel_hdr
        return     = lt_rel_ret.
    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.

    CLEAR: ls_return_conf, lt_detail_return.
    CALL FUNCTION 'BAPI_ALM_CONF_CREATE'
      IMPORTING return = ls_return_conf
      TABLES timetickets = lt_timetickets detail_return = lt_detail_return.
  ENDIF.

  CLEAR lv_error_found.
  LOOP AT lt_detail_return INTO ls_detail_return WHERE type = 'E' OR type = 'A'.
    gv_message = |GAGAL! Pesan SAP: { ls_detail_return-message }|. lv_error_found = 'X'. EXIT.
  ENDLOOP."""

assert target in content, 'target not found'
content = content.replace(target, repl, 1)

with open('pages/mekanik_wo_process/oninputprocessing.abap', 'wb') as f:
    f.write(content.replace('\r\n', '\n').replace('\n', '\r\n').encode('utf-8'))

print('Successfully fixed loop in mekanik_wo_process/oninputprocessing.abap')


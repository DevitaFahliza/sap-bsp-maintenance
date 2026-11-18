import re

path = 'pages/mekanik_task_list/oninputprocessing.abap'
with open(path, 'r', encoding='utf-8') as f:
    content = f.read()

# Normalize to LF for easy replacement
c_lf = content.replace('\r\n', '\n')

part1_old = """lv_event = request->get_form_field( 'OnInputProcessing' ).
IF lv_event IS INITIAL.
  lv_event = request->get_form_field( 'event' ).
ENDIF.

IF lv_event = 'claim_pool_task'.

  " 1. Ambil NIK User dari session cookie
  lv_session = runtime->session_id.
  cl_bsp_server_side_cookie=>get_server_cookie(
    EXPORTING name = 'AUTH_COOKIE'
              application_name = runtime->application_name
              application_namespace = runtime->application_namespace
              username = space session_id = lv_session
              data_name = 'USER_NIK'
    CHANGING data_value = lv_secure_nik
  ).

  IF lv_secure_nik IS INITIAL.
    request->get_cookie( EXPORTING name = 'PERM_AUTH'
                         IMPORTING value = lv_secure_nik ).
  ENDIF.

  IF lv_secure_nik IS INITIAL.
    navigation->goto_page( 'login.htm' ).
    RETURN.
  ENDIF."""

part1_new = """lv_event = request->get_form_field( 'OnInputProcessing' ).
IF lv_event IS INITIAL.
  lv_event = request->get_form_field( 'event' ).
ENDIF.

" 1. Ambil NIK User dari session cookie atau URL / Form parameter
lv_session = runtime->session_id.
cl_bsp_server_side_cookie=>get_server_cookie(
  EXPORTING name                  = 'AUTH_COOKIE'
            application_name      = runtime->application_name
            application_namespace = runtime->application_namespace
            username              = space
            session_id            = lv_session
            data_name             = 'USER_NIK'
  CHANGING  data_value            = lv_secure_nik
).

IF lv_secure_nik IS INITIAL.
  request->get_cookie( EXPORTING name = 'PERM_AUTH'
                       IMPORTING value = lv_secure_nik ).
ENDIF.

IF lv_secure_nik IS INITIAL.
  lv_secure_nik = request->get_form_field( 'nik' ).
ENDIF.

IF lv_secure_nik IS INITIAL.
  navigation->goto_page( 'login.htm' ).
  RETURN.
ENDIF.

IF lv_event = 'claim_pool_task'."""

assert part1_old in c_lf, "part1_old not found"
c_lf = c_lf.replace(part1_old, part1_new)

# Now check reassign_task section
pos_reass = c_lf.find("ELSEIF lv_event = 'reassign_task'.")
assert pos_reass != -1, "reassign_task not found"

reass_old = c_lf[pos_reass:]

reass_new = """ELSEIF lv_event = 'reassign_task'.
    DATA: lv_reass_target_nik TYPE string,
          lv_reass_note       TYPE string,
          lv_reass_aufnr_raw  TYPE string,
          lv_reass_aufnr      TYPE aufnr,
          lt_reass_methods    TYPE TABLE OF bapi_alm_order_method,
          ls_reass_method     TYPE bapi_alm_order_method,
          lt_reass_operation  TYPE TABLE OF bapi_alm_order_operation,
          ls_reass_operation  TYPE bapi_alm_order_operation,
          lt_reass_op_up      TYPE TABLE OF bapi_alm_order_operation_up,
          ls_reass_op_up      TYPE bapi_alm_order_operation_up,
          lt_reass_ret        TYPE TABLE OF bapiret2,
          ls_reass_ret        TYPE bapiret2,
          lv_reass_target_nm  TYPE string,
          lv_reass_source_nm  TYPE string,
          ls_reass_chat       TYPE zwo_chat,
          lv_reass_sub_end    TYPE string,
          lv_reass_sub_p256dh TYPE string,
          lv_reass_sub_auth   TYPE string,
          lv_reass_nik_8      TYPE pernr_d,
          lv_reass_wo_c       TYPE string.

    lv_reass_target_nik = request->get_form_field( 'target_nik' ).
    lv_reass_note       = request->get_form_field( 'reassign_note' ).
    lv_reass_aufnr_raw  = request->get_form_field( 'target_aufnr' ).

    IF lv_reass_target_nik IS INITIAL.
      gv_message = 'Silakan pilih rekan teknisi tujuan handover.'.
      navigation->set_parameter( name = 'nik' value = lv_secure_nik ).
      navigation->set_parameter( name = 'msg' value = gv_message ).
      navigation->goto_page( 'mekanik_task_list.htm' ).
      RETURN.
    ENDIF.
    IF lv_reass_aufnr_raw IS INITIAL.
      gv_message = 'Nomor Work Order tidak valid.'.
      navigation->set_parameter( name = 'nik' value = lv_secure_nik ).
      navigation->set_parameter( name = 'msg' value = gv_message ).
      navigation->goto_page( 'mekanik_task_list.htm' ).
      RETURN.
    ENDIF.

    lv_reass_aufnr = lv_reass_aufnr_raw.
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
      EXPORTING input  = lv_reass_aufnr
      IMPORTING output = lv_reass_aufnr.

    lv_reass_nik_8 = lv_reass_target_nik.
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
      EXPORTING input  = lv_reass_nik_8
      IMPORTING output = lv_reass_nik_8.

    " Ganti Personil Operasi 0010 di SAP ALM
    CLEAR ls_reass_method.
    ls_reass_method-refnumber  = '000001'.
    ls_reass_method-objecttype = 'OPERATION'.
    ls_reass_method-method     = 'CHANGE'.
    ls_reass_method-objectkey  = lv_reass_aufnr && '0010'.
    APPEND ls_reass_method TO lt_reass_methods.

    CLEAR ls_reass_method.
    ls_reass_method-refnumber  = '000001'.
    ls_reass_method-objecttype = ''.
    ls_reass_method-method     = 'SAVE'.
    ls_reass_method-objectkey  = lv_reass_aufnr.
    APPEND ls_reass_method TO lt_reass_methods.

    CLEAR ls_reass_operation.
    ls_reass_operation-activity = '0010'.
    ls_reass_operation-pers_no  = lv_reass_nik_8.
    APPEND ls_reass_operation TO lt_reass_operation.

    CLEAR ls_reass_op_up.
    ls_reass_op_up-activity = '0010'.
    ls_reass_op_up-pers_no  = 'X'.
    APPEND ls_reass_op_up TO lt_reass_op_up.

    CALL FUNCTION 'BAPI_ALM_ORDER_MAINTAIN'
      TABLES
        it_methods      = lt_reass_methods
        it_operation    = lt_reass_operation
        it_operation_up = lt_reass_op_up
        return          = lt_reass_ret.

    READ TABLE lt_reass_ret INTO ls_reass_ret WITH KEY type = 'E'.
    IF sy-subrc = 0.
      gv_message = |Gagal mengalihkan tugas! Pesan SAP: { ls_reass_ret-message }|.
      navigation->set_parameter( name = 'nik' value = lv_secure_nik ).
      navigation->set_parameter( name = 'msg' value = gv_message ).
      navigation->goto_page( 'mekanik_task_list.htm' ).
      RETURN.
    ELSE.
      CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.

      SELECT SINGLE nama_karyawan FROM zuser_maint
        INTO @lv_reass_source_nm WHERE nik = @lv_secure_nik.
      IF lv_reass_source_nm IS INITIAL. lv_reass_source_nm = lv_secure_nik. ENDIF.

      SELECT SINGLE nama_karyawan sub_endpoint sub_p256dh sub_auth
        FROM zuser_maint
        INTO ( @lv_reass_target_nm, @lv_reass_sub_end,
               @lv_reass_sub_p256dh, @lv_reass_sub_auth )
        WHERE nik = @lv_reass_target_nik.
      IF lv_reass_target_nm IS INITIAL. lv_reass_target_nm = lv_reass_target_nik. ENDIF.

      " Catat ke History Chat
      ls_reass_chat-mandt     = sy-mandt.
      ls_reass_chat-aufnr     = lv_reass_aufnr.
      ls_reass_chat-timestamp = sy-datum && sy-uzeit.
      ls_reass_chat-sender    = lv_reass_source_nm.
      ls_reass_chat-role      = 'MEKANIK'.
      IF lv_reass_note IS NOT INITIAL.
        ls_reass_chat-message =
          |[HANDOVER] Tugas dialihkan oleh { lv_reass_source_nm } ke | &&
          |{ lv_reass_target_nm }. Alasan: { lv_reass_note }|.
      ELSE.
        ls_reass_chat-message =
          |[HANDOVER] Tugas dialihkan oleh { lv_reass_source_nm } ke { lv_reass_target_nm }.|.
      ENDIF.

      INSERT zwo_chat FROM ls_reass_chat.
      COMMIT WORK AND WAIT.

      lv_reass_wo_c = lv_reass_aufnr.
      SHIFT lv_reass_wo_c LEFT DELETING LEADING '0'.

      " Push Notifikasi ke Rekan Teknisi Penerima (Non-blocking)
      IF lv_reass_sub_end IS NOT INITIAL.
        DATA: lo_reass_http TYPE REF TO if_http_client,
              lv_reass_json TYPE string,
              lv_reass_body TYPE string.

        IF lv_reass_note IS NOT INITIAL.
          lv_reass_body = |Tugas dialihkan dari { lv_reass_source_nm }: "{ lv_reass_note }"|.
        ELSE.
          lv_reass_body = |Tugas dialihkan dari { lv_reass_source_nm }. Buka tugas sekarang!|.
        ENDIF.

        CONCATENATE
          `{`
          `"endpoint":"` lv_reass_sub_end `",`
          `"p256dh":"` lv_reass_sub_p256dh `",`
          `"auth":"` lv_reass_sub_auth `",`
          `"title":"Pelimpahan Tugas WO #` lv_reass_wo_c `",`
          `"body":"` lv_reass_body `",`
          `"url":"mekanik_wo_detail.htm?aufnr=` lv_reass_aufnr `"`
          `}` INTO lv_reass_json.

        CALL METHOD cl_http_client=>create_by_url
          EXPORTING url = 'http://192.168.254.167:3000/kirim-notif'
          IMPORTING client = lo_reass_http
          EXCEPTIONS OTHERS = 1.

        IF sy-subrc = 0 AND lo_reass_http IS BOUND.
          lo_reass_http->request->set_method( 'POST' ).
          lo_reass_http->request->set_content_type( 'application/json' ).
          lo_reass_http->request->set_cdata( lv_reass_json ).
          CALL METHOD lo_reass_http->send EXPORTING timeout = 1 EXCEPTIONS OTHERS = 1.
          lo_reass_http->close( ).
        ENDIF.
      ENDIF.

      gv_message =
        |BERHASIL! Work Order #{ lv_reass_wo_c } telah berhasil dialihkan ke { lv_reass_target_nm }.|.
      navigation->set_parameter( name = 'nik' value = lv_secure_nik ).
      navigation->set_parameter( name = 'msg' value = gv_message ).
      navigation->goto_page( 'mekanik_task_list.htm' ).
      RETURN.
    ENDIF.

  ENDIF.
"""

c_lf = c_lf[:pos_reass] + reass_new

# Convert to CRLF and write back
c_crlf = c_lf.replace('\n', '\r\n')
with open(path, 'w', encoding='utf-8') as f:
    f.write(c_crlf)

print('Updated', path, 'successfully.')


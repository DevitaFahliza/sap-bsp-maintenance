DATA: lv_event TYPE string,
      lv_aufnr TYPE aufnr.

lv_event = request->get_form_field( 'OnInputProcessing' ).
lv_aufnr = request->get_form_field( 'aufnr' ).

IF lv_event = 'release_wo' OR lv_event = 'teco_wo' OR lv_event = 'delete_wo'.

  DATA: lt_methods   TYPE TABLE OF bapi_alm_order_method,
        ls_method    TYPE bapi_alm_order_method,
        lt_header    TYPE TABLE OF bapi_alm_order_headers_i,
        ls_header    TYPE bapi_alm_order_headers_i,
        lt_header_up TYPE TABLE OF bapi_alm_order_headers_up,
        ls_header_up TYPE bapi_alm_order_headers_up,
        lt_return    TYPE TABLE OF bapiret2,
        ls_return    TYPE bapiret2.

  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING input  = lv_aufnr
    IMPORTING output = lv_aufnr.

  CLEAR ls_header.
  ls_header-orderid = lv_aufnr.

  IF lv_event = 'teco_wo'.
    " =========================================================================
    " TECO SPECIFIC: UPDATE FINISH DATE & TIME + PROTEKSI FUTURE START DATE
    " =========================================================================
    " FIX UTAMA: Panggil field GSTRP yang benar di tabel AFKO
    DATA: lv_db_gstrp TYPE datum.

    " Select langsung ke variabel tanpa struktur biar gak eror "Unknown column"
    SELECT SINGLE gstrp FROM afko INTO @lv_db_gstrp WHERE aufnr = @lv_aufnr.

    ls_header-finish_date = sy-datum.
    ls_header-basic_fin   = sy-uzeit.

    CLEAR ls_header_up.
    ls_header_up-finish_date = 'X'.
    ls_header_up-basic_fin   = 'X'.

    " JURUS PENYEMBUH: Jika Start Date di SAP di masa depan, paksa mundurin ke hari ini!
    IF lv_db_gstrp > sy-datum.
      ls_header-start_date    = sy-datum.
      ls_header_up-start_date = 'X'.
    ENDIF.

    APPEND ls_header TO lt_header.
    APPEND ls_header_up TO lt_header_up.

    " Method 1: CHANGE HEADER
    CLEAR ls_method.
    ls_method-refnumber  = '000001'.
    ls_method-objecttype = 'HEADER'.
    ls_method-method     = 'CHANGE'.
    ls_method-objectkey  = lv_aufnr.
    APPEND ls_method TO lt_methods.

    " Method 2: TECHNICALCOMPLETE (To change status to TECO)
    CLEAR ls_method.
    ls_method-refnumber  = '000001'.
    ls_method-objecttype = 'HEADER'.
    ls_method-method     = 'TECHNICALCOMPLETE'.
    ls_method-objectkey  = lv_aufnr.
    APPEND ls_method TO lt_methods.

  ELSEIF lv_event = 'release_wo'.
    APPEND ls_header TO lt_header.

    CLEAR ls_method.
    ls_method-refnumber  = '000001'.
    ls_method-objecttype = 'HEADER'.
    ls_method-method     = 'RELEASE'.
    ls_method-objectkey  = lv_aufnr.
    APPEND ls_method TO lt_methods.

  ELSEIF lv_event = 'delete_wo'.
    APPEND ls_header TO lt_header.

    CLEAR ls_method.
    ls_method-refnumber  = '000001'.
    ls_method-objecttype = 'HEADER'.
    ls_method-method     = 'DO_NOT_EXECUTE'.
    ls_method-objectkey  = lv_aufnr.
    APPEND ls_method TO lt_methods.
  ENDIF.

  CLEAR ls_method.
  ls_method-refnumber  = '000001'.
  ls_method-objecttype = ''.
  ls_method-method     = 'SAVE'.
  ls_method-objectkey  = lv_aufnr.
  APPEND ls_method TO lt_methods.

  CALL FUNCTION 'BAPI_ALM_ORDER_MAINTAIN'
    TABLES
      it_methods   = lt_methods
      it_header    = lt_header
      it_header_up = lt_header_up
      return       = lt_return.

  READ TABLE lt_return INTO ls_return WITH KEY type = 'E'.
  IF sy-subrc <> 0.
    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.

    IF lv_event = 'release_wo'.
      gv_message = 'SUCCESS! Work Order has been Released. Technicians can now execute it.'.
    ELSEIF lv_event = 'delete_wo'.
      gv_message = 'SUCCESS! Work Order has been canceled (Do Not Execute).'.
    ELSE.
      " =========================================================================
      " LOGIKA DINAMIS: Cek apakah WO ini Preventive & Ada Recurrence
      " =========================================================================
      DATA: ls_rec_check TYPE zpm_wo_rec,
            lv_aufnr_clean TYPE string.

      lv_aufnr_clean = lv_aufnr.
      CONDENSE lv_aufnr_clean NO-GAPS.

      " Cek ke tabel konfigurasi recurrence
      SELECT SINGLE * FROM zpm_wo_rec INTO ls_rec_check WHERE aufnr = lv_aufnr_clean.

      " KONDISI: Trigger hanya jika ada data recurrence dan tipenya bukan 'NONE'
      IF sy-subrc = 0 AND ls_rec_check-rec_type IS NOT INITIAL AND ls_rec_check-rec_type <> 'NONE'.

        gv_message = 'SUCCESS! WO TECO berhasil & Recurrence cycle berhasil dibuat!'.

        " Trigger background task
        CALL FUNCTION 'ZPM_CREATE_WO_ASYNC'
          STARTING NEW TASK 'ZPM_PREVENTIVE_RECURRENCE'
          EXPORTING
            iv_parent_aufnr = lv_aufnr_clean.

      ELSE.
        " KONDISI: Kalau bukan recurrence, notif TECO biasa saja
        gv_message = 'SUCCESS! Work Order has been TECOed. Task is 100% completed.'.
      ENDIF.
      " =========================================================================
    ENDIF.
  ELSE.
    gv_message = |FAILED! SAP Message: { ls_return-message }|.
  ENDIF.

ENDIF.
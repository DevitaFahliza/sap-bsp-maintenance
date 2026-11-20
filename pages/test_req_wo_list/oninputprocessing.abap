DATA: lv_event TYPE string,
      lv_aufnr TYPE aufnr.

lv_event = request->get_form_field( 'OnInputProcessing' ).
lv_aufnr = request->get_form_field( 'aufnr' ).

" =========================================================================
" JIKA REQUESTER KLIK TOMBOL TECO
" =========================================================================
IF lv_event = 'teco_wo_req' AND lv_aufnr IS NOT INITIAL.

  DATA: lt_methods   TYPE TABLE OF bapi_alm_order_method,
        ls_method    TYPE bapi_alm_order_method,
        lt_header    TYPE TABLE OF bapi_alm_order_headers_i,
        ls_header    TYPE bapi_alm_order_headers_i,
        lt_header_up TYPE TABLE OF bapi_alm_order_headers_up,
        ls_header_up TYPE bapi_alm_order_headers_up,
        lt_return    TYPE TABLE OF bapiret2,
        ls_return    TYPE bapiret2.

  " 1. Tambahkan leading zero (0000) ke Nomor WO
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING input  = lv_aufnr
    IMPORTING output = lv_aufnr.

  " 2. Setup Header untuk Paksa Update Jam/Tanggal Selesai
  CLEAR ls_header.
  ls_header-orderid     = lv_aufnr.
  ls_header-finish_date = sy-datum.
  ls_header-basic_fin   = sy-uzeit.
  APPEND ls_header TO lt_header.

  CLEAR ls_header_up.
  ls_header_up-finish_date = 'X'.
  ls_header_up-basic_fin   = 'X'.
  APPEND ls_header_up TO lt_header_up.

  " 3. Method CHANGE (Ubah Header Jam & Tanggal)
  CLEAR ls_method.
  ls_method-refnumber  = '000001'.
  ls_method-objecttype = 'HEADER'.
  ls_method-method     = 'CHANGE'.
  ls_method-objectkey  = lv_aufnr.
  APPEND ls_method TO lt_methods.

  " 4. Method TECHNICALCOMPLETE (Ubah Status ke TECO)
  CLEAR ls_method.
  ls_method-refnumber  = '000001'.
  ls_method-objecttype = 'HEADER'.
  ls_method-method     = 'TECHNICALCOMPLETE'.
  ls_method-objectkey  = lv_aufnr.
  APPEND ls_method TO lt_methods.

  " 5. Method SAVE (Simpan Perubahan Database)
  CLEAR ls_method.
  ls_method-refnumber  = '000001'.
  ls_method-objecttype = ''.
  ls_method-method     = 'SAVE'.
  ls_method-objectkey  = lv_aufnr.
  APPEND ls_method TO lt_methods.

  " 6. Eksekusi BAPI
  CALL FUNCTION 'BAPI_ALM_ORDER_MAINTAIN'
    TABLES
      it_methods   = lt_methods
      it_header    = lt_header
      it_header_up = lt_header_up
      return       = lt_return.

  " 7. Cek Error SAP
  READ TABLE lt_return INTO ls_return WITH KEY type = 'E'.
  IF sy-subrc <> 0.
    " Jika tidak ada error tipe E, commit perubahan
    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.
    gv_message = 'BERHASIL! Work Order sudah diselesaikan (TECO) oleh Requester.'.
  ELSE.
    gv_message = |GAGAL! Pesan SAP: { ls_return-message }|.
  ENDIF.

ENDIF.


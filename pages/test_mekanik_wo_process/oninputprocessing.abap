DATA: lv_b64_1   TYPE string,
      lv_b64_2   TYPE string,
      lv_db_note TYPE string.

DATA: lv_event        TYPE string,
      lv_aufnr_conv   TYPE aufnr,
      lv_aufpl        TYPE co_aufpl,
      lv_vornr        TYPE vornr,
      lv_act_type     TYPE afvc-larnt.

DATA: lv_parts_data  TYPE string,
      lt_rows        TYPE TABLE OF string,
      lv_row         TYPE string,
      lt_cols        TYPE TABLE OF string,
      lv_part_matnr  TYPE string,
      lv_part_desc   TYPE string,
      lv_part_qty    TYPE string,
      lv_part_um     TYPE string,
      lv_part_plant  TYPE string,
      lv_part_gl     TYPE string,
      lv_part_price  TYPE string,
      lv_part_matkl  TYPE string,
      lv_part_purgrp TYPE string,
      lv_part_vendor TYPE string,
      lv_qty_sap     TYPE menge_d,
      lv_error_found TYPE c VALUE ''.

DATA: lt_methods     TYPE TABLE OF bapi_alm_order_method,
      ls_method      TYPE bapi_alm_order_method,
      lt_component   TYPE TABLE OF bapi_alm_order_component,
      ls_component   TYPE bapi_alm_order_component,
      lt_comp_up     TYPE TABLE OF bapi_alm_order_component_up,
      ls_comp_up     TYPE bapi_alm_order_component_up,
      lt_return      TYPE TABLE OF bapiret2,
      ls_return      TYPE bapiret2.

" FIX DI SINI: ls_text_lines diganti menjadi TYPE (Structure) bukan TYPE TABLE OF
DATA: lt_text        TYPE TABLE OF bapi_alm_text,
      ls_text        TYPE bapi_alm_text,
      lt_text_lines  TYPE TABLE OF bapi_alm_text_lines,
      ls_text_lines  TYPE bapi_alm_text_lines,
      lv_item_no     TYPE n LENGTH 4 VALUE 10.

DATA: lt_methods_hold  TYPE TABLE OF bapi_alm_order_method,
      ls_method_hold  TYPE bapi_alm_order_method,
      lt_userstat_hold TYPE TABLE OF bapi_alm_order_usrstat,
      ls_userstat_hold TYPE bapi_alm_order_usrstat,
      lt_return_hold   TYPE TABLE OF bapiret2.

DATA: lt_timetickets   TYPE TABLE OF bapi_alm_timeconfirmation,
      ls_timeticket    TYPE bapi_alm_timeconfirmation,
      ls_return_conf   TYPE bapiret2,
      lt_detail_return TYPE TABLE OF bapi_alm_return,
      ls_detail_return TYPE bapi_alm_return.

DATA: lv_ref_no      TYPE bapi_alm_order_method-refnumber,
      lv_temp_um     TYPE string,
      lv_short_text  TYPE c LENGTH 40,
      lv_comp_idx    TYPE i VALUE 0,
      lv_text_idx    TYPE i VALUE 0.

lv_event = request->get_form_field( 'OnInputProcessing' ).
gv_aufnr = request->get_form_field( 'aufnr' ).
gv_pernr = request->get_form_field( 'pernr' ).

DATA: lv_tiket_bypass TYPE c VALUE 'X'.
EXPORT flag = lv_tiket_bypass TO MEMORY ID 'Z_WEB_BYPASS'.

" =========================================================================
" EVENT AJAX SEARCH MATERIAL
" =========================================================================
IF lv_event = 'search_mat'.
  DATA: lv_keyword   TYPE string,
        lv_json_res TYPE string.

  lv_keyword = request->get_form_field( 'keyword' ).
  TRANSLATE lv_keyword TO UPPER CASE.

  TYPES: BEGIN OF ty_mat_search,
           matnr TYPE mara-matnr,
           maktx TYPE makt-maktx,
           meins TYPE mara-meins,
           stock TYPE mard-labst,
           score TYPE i,
         END OF ty_mat_search.

  DATA: lt_mat_search TYPE TABLE OF ty_mat_search,
        ls_mat_search TYPE ty_mat_search,
        lv_stock_str  TYPE string.

  DATA: lt_words TYPE TABLE OF string,
        lv_word  TYPE string,
        lv_where TYPE string,
        lv_first TYPE c VALUE 'X'.

  SPLIT lv_keyword AT space INTO TABLE lt_words.

  lv_where = ''.
  LOOP AT lt_words INTO lv_word.
    CONDENSE lv_word.
    IF strlen( lv_word ) > 2.
      IF lv_first = 'X'.
        lv_where = |( t~maktx LIKE '%{ lv_word }%'|.
        lv_first = ' '.
      ELSE.
        lv_where = lv_where && | OR t~maktx LIKE '%{ lv_word }%'|.
      ENDIF.
    ENDIF.
  ENDLOOP.

  IF lv_first = ' '.
    lv_where = lv_where && ' )'.
  ELSE.
    lv_where = |t~maktx LIKE '%{ lv_keyword }%'|.
  ENDIF.

  SELECT DISTINCT m~matnr t~maktx m~meins
    INTO CORRESPONDING FIELDS OF TABLE lt_mat_search
    FROM marc AS c
    INNER JOIN mara AS m ON c~matnr = m~matnr
    INNER JOIN makt AS t ON m~matnr = t~matnr
    WHERE c~werks = '1200'
      AND m~mtart IN ('ERSA', 'FHMI')
      AND t~spras = sy-langu
      AND (lv_where).

  LOOP AT lt_mat_search INTO ls_mat_search.
    SELECT SUM( labst ) INTO ls_mat_search-stock
      FROM mard
      WHERE matnr = ls_mat_search-matnr
        AND werks = '1200'.

    IF ls_mat_search-meins = 'ST'.
      ls_mat_search-meins = 'PC'.
    ENDIF.

    ls_mat_search-score = 0.
    LOOP AT lt_words INTO lv_word.
      CONDENSE lv_word.
      IF strlen( lv_word ) > 2.
        DATA: lv_search_word TYPE string.
        lv_search_word = |*{ lv_word }*|.
        IF ls_mat_search-maktx CP lv_search_word.
          ls_mat_search-score = ls_mat_search-score + 1.
        ENDIF.
      ENDIF.
    ENDLOOP.
    MODIFY lt_mat_search FROM ls_mat_search.
  ENDLOOP.

  SORT lt_mat_search BY score DESCENDING stock DESCENDING.

  lv_json_res = '['.
  LOOP AT lt_mat_search INTO ls_mat_search.
    IF sy-tabix > 1.
      lv_json_res = lv_json_res && ','.
    ENDIF.

    lv_stock_str = ls_mat_search-stock.
    CONDENSE lv_stock_str NO-GAPS.

    SHIFT ls_mat_search-matnr LEFT DELETING LEADING '0'.
    REPLACE ALL OCCURRENCES OF '"' IN ls_mat_search-maktx WITH '\"'.

    lv_json_res = lv_json_res &&
      |\{"matnr":"{ ls_mat_search-matnr }", "maktx":"{ ls_mat_search-maktx }", "stock":"{ lv_stock_str }", "meins":"{ ls_mat_search-meins }"\}|.
  ENDLOOP.
  lv_json_res = lv_json_res && ']'.

  CALL METHOD _m_response->set_cdata EXPORTING data = lv_json_res.
  CALL METHOD _m_response->set_header_field EXPORTING name = 'Content-Type' value = 'application/json'.
  navigation->response_complete( ).

  FREE MEMORY ID 'Z_WEB_BYPASS'.
  RETURN.

" =========================================================================
" EVENT: SEARCH VENDOR
" =========================================================================
ELSEIF lv_event = 'search_vendor'.
  DATA: lv_vendor_keyword TYPE string,
        lv_vendor_pattern TYPE c LENGTH 100,
        lv_vendor_json    TYPE string.

  lv_vendor_keyword = request->get_form_field( 'keyword' ).
  TRANSLATE lv_vendor_keyword TO UPPER CASE.

  CONCATENATE '%' lv_vendor_keyword '%' INTO lv_vendor_pattern.

  TYPES: BEGIN OF ty_vendor_search,
           lifnr TYPE lfa1-lifnr,
           name1 TYPE lfa1-name1,
         END OF ty_vendor_search.

  DATA: lt_vendor_search TYPE TABLE OF ty_vendor_search,
        ls_vendor_search TYPE ty_vendor_search.

  SELECT lifnr name1
    INTO CORRESPONDING FIELDS OF TABLE lt_vendor_search
    FROM lfa1
    UP TO 200 ROWS
    WHERE lifnr LIKE lv_vendor_pattern
       OR name1 LIKE lv_vendor_pattern.

  lv_vendor_json = '['.
  LOOP AT lt_vendor_search INTO ls_vendor_search.
    IF sy-tabix > 1.
      lv_vendor_json = lv_vendor_json && ','.
    ENDIF.

    SHIFT ls_vendor_search-lifnr LEFT DELETING LEADING '0'.
    REPLACE ALL OCCURRENCES OF '"' IN ls_vendor_search-name1 WITH '"'.

    CONCATENATE lv_vendor_json '{"lifnr":"' ls_vendor_search-lifnr '", "name1":"' ls_vendor_search-name1 '"}' INTO lv_vendor_json.
  ENDLOOP.
  lv_vendor_json = lv_vendor_json && ']'.

  CALL METHOD _m_response->set_cdata EXPORTING data = lv_vendor_json.
  CALL METHOD _m_response->set_header_field EXPORTING name = 'Content-Type' value = 'application/json'.
  navigation->response_complete( ).

  FREE MEMORY ID 'Z_WEB_BYPASS'.
  RETURN.

ELSEIF lv_event = 'refresh_page'.
  gv_message = ''.

" =========================================================================
" EVENT 1: REQUEST SPARE PART (ON HOLD)
" =========================================================================
ELSEIF lv_event = 'request_part'.

  lv_aufnr_conv = gv_aufnr.
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_aufnr_conv IMPORTING output = lv_aufnr_conv.

  SELECT SINGLE aufpl FROM afko INTO lv_aufpl WHERE aufnr = lv_aufnr_conv.
  IF sy-subrc = 0.
    SELECT SINGLE vornr FROM afvc INTO lv_vornr WHERE aufpl = lv_aufpl.
  ENDIF.
  IF lv_vornr IS INITIAL. lv_vornr = '0010'. ENDIF.

  CLEAR lv_act_type.
  SELECT SINGLE larnt INTO lv_act_type FROM afvc
    WHERE aufpl = lv_aufpl AND vornr = lv_vornr.

  DATA: lv_rsnum_old TYPE afko-rsnum,
        lt_resb_old  TYPE TABLE OF resb.
  SELECT SINGLE rsnum FROM afko INTO lv_rsnum_old WHERE aufnr = lv_aufnr_conv.
  IF lv_rsnum_old IS NOT INITIAL.
    SELECT * FROM resb INTO TABLE lt_resb_old WHERE rsnum = lv_rsnum_old.
  ENDIF.

  lv_parts_data = request->get_form_field( 'parts_data' ).
  SPLIT lv_parts_data AT '^' INTO TABLE lt_rows.

  DATA: lv_max_posnr TYPE n LENGTH 4 VALUE '0000',
        ls_resb_tmp  TYPE resb.

  IF lt_resb_old[] IS NOT INITIAL.
    LOOP AT lt_resb_old INTO ls_resb_tmp.
      IF ls_resb_tmp-posnr > lv_max_posnr.
        lv_max_posnr = ls_resb_tmp-posnr.
      ENDIF.
    ENDLOOP.
  ENDIF.

  lv_item_no = lv_max_posnr + 10.
  IF lv_item_no = '0000'. lv_item_no = '0010'. ENDIF.

  lv_comp_idx = 0.
  lv_text_idx = 0.

  LOOP AT lt_rows INTO lv_row.
    CHECK lv_row IS NOT INITIAL.

    CLEAR: lv_part_matnr, lv_part_desc, lv_part_qty, lv_part_um,
           lv_part_plant, lv_part_gl, lv_part_price, lv_part_matkl,
           lv_part_purgrp, lv_part_vendor, lv_short_text, lv_qty_sap, lv_temp_um.

    SPLIT lv_row AT '|' INTO TABLE lt_cols.

    READ TABLE lt_cols INTO lv_part_matnr  INDEX 1.
    READ TABLE lt_cols INTO lv_part_desc   INDEX 2.
    READ TABLE lt_cols INTO lv_part_qty    INDEX 3.
    READ TABLE lt_cols INTO lv_part_um     INDEX 4.
    READ TABLE lt_cols INTO lv_part_plant  INDEX 5.
    READ TABLE lt_cols INTO lv_part_gl     INDEX 6.
    READ TABLE lt_cols INTO lv_part_price  INDEX 7.
    READ TABLE lt_cols INTO lv_part_matkl  INDEX 8.
    READ TABLE lt_cols INTO lv_part_purgrp INDEX 9.
    READ TABLE lt_cols INTO lv_part_vendor INDEX 10.

    lv_qty_sap = lv_part_qty.
    IF lv_part_um = 'PC'. lv_part_um = 'ST'. ENDIF.

    IF strlen( lv_part_desc ) > 40.
      lv_short_text = lv_part_desc(40).
    ELSE.
      lv_short_text = lv_part_desc.
    ENDIF.

    IF lv_part_matnr IS NOT INITIAL.
      CALL FUNCTION 'CONVERSION_EXIT_MATN1_INPUT'
        EXPORTING input  = lv_part_matnr
        IMPORTING output = lv_part_matnr
        EXCEPTIONS OTHERS = 1.
    ENDIF.

    lv_comp_idx = lv_comp_idx + 1.
    lv_ref_no   = lv_comp_idx.
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_ref_no IMPORTING output = lv_ref_no.

    CLEAR ls_method.
    ls_method-refnumber   = lv_ref_no.
    ls_method-objecttype = 'COMPONENT'.
    ls_method-method     = 'CREATE'.
    CONCATENATE lv_aufnr_conv lv_vornr INTO ls_method-objectkey.
    APPEND ls_method TO lt_methods.

    CLEAR ls_component. CLEAR ls_comp_up.
    ls_component-activity              = lv_vornr.
    ls_component-item_number           = lv_item_no.
    ls_component-item_cat              = 'N'.

    IF lv_part_matnr IS NOT INITIAL.
      ls_component-material            = lv_part_matnr.
      ls_comp_up-material              = 'X'.

      " Validasi & Sinkronisasi Unit of Measure (UoM) dengan Master Material SAP
      DATA: lv_mara_meins TYPE mara-meins.
      SELECT SINGLE meins FROM mara INTO lv_mara_meins
        WHERE matnr = lv_part_matnr.
      IF sy-subrc = 0 AND lv_mara_meins IS NOT INITIAL.
        SELECT SINGLE meinh FROM marm INTO @DATA(lv_chk_meinh)
          WHERE matnr = @lv_part_matnr AND meinh = @lv_part_um.
        IF sy-subrc <> 0 AND lv_part_um <> lv_mara_meins.
          lv_part_um = lv_mara_meins.
        ENDIF.
      ENDIF.
    ENDIF.

    " Konversi ke internal unit SAP jika perlu
    DATA: lv_cunit_in  TYPE meins,
          lv_cunit_out TYPE meins.
    lv_cunit_in = lv_part_um.
    CALL FUNCTION 'CONVERSION_EXIT_CUNIT_INPUT'
      EXPORTING input          = lv_cunit_in
                language       = sy-langu
      IMPORTING output         = lv_cunit_out
      EXCEPTIONS unit_not_found = 1
                 OTHERS         = 2.
    IF sy-subrc = 0 AND lv_cunit_out IS NOT INITIAL.
      lv_part_um = lv_cunit_out.
    ENDIF.

    ls_component-requirement_quantity  = lv_qty_sap.
    ls_component-requirement_quantity_unit = lv_part_um.
    ls_component-plant                 = lv_part_plant.
    ls_component-matl_group            = lv_part_matkl.
    ls_component-pur_group             = lv_part_purgrp.
    ls_component-gl_account            = lv_part_gl.
    DATA: lv_vendor_alpha TYPE lifnr,
          lv_vendor_valid TYPE abap_bool.
    lv_vendor_valid = abap_false.

    IF lv_part_vendor IS NOT INITIAL.
      lv_vendor_alpha = lv_part_vendor.
      CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
        EXPORTING input  = lv_vendor_alpha
        IMPORTING output = lv_vendor_alpha.

      IF lv_part_matnr IS NOT INITIAL.
        DATA: lv_eina_infnr TYPE eina-infnr.
        CLEAR lv_eina_infnr.
        SELECT SINGLE infnr FROM eina INTO lv_eina_infnr
          WHERE lifnr = lv_vendor_alpha AND matnr = lv_part_matnr.
        IF sy-subrc = 0 AND lv_eina_infnr IS NOT INITIAL.
          lv_vendor_valid = abap_true.
        ENDIF.
      ELSE.
        lv_vendor_valid = abap_true.
      ENDIF.
    ENDIF.

    IF lv_vendor_valid = abap_true.
      ls_component-vendor_no = lv_vendor_alpha.
      ls_comp_up-vendor_no   = 'X'.
    ENDIF.

    ls_component-item_text1            = lv_short_text.
    ls_component-purch_org             = '1000'.

    IF lv_part_price IS NOT INITIAL. ls_component-price = lv_part_price. ELSE. ls_component-price = '1'. ENDIF.
    ls_component-price_unit = '1'. ls_component-currency = 'IDR'.
    APPEND ls_component TO lt_component.

    ls_comp_up-activity = 'X'. ls_comp_up-item_cat = 'X'. ls_comp_up-item_text1 = 'X'.
    ls_comp_up-item_number = 'X'.
    ls_comp_up-requirement_quantity = 'X'. ls_comp_up-requirement_quantity_unit = 'X'.
    ls_comp_up-plant = 'X'. ls_comp_up-purch_org = 'X'. ls_comp_up-matl_group = 'X'.
    ls_comp_up-pur_group = 'X'. ls_comp_up-gl_account = 'X'.
    ls_comp_up-price = 'X'. ls_comp_up-price_unit = 'X'. ls_comp_up-currency = 'X'.
    APPEND ls_comp_up TO lt_comp_up.

    IF strlen( lv_part_desc ) > 40 OR ( lv_part_vendor IS NOT INITIAL AND lv_vendor_valid = abap_false ).
      lv_text_idx = lv_text_idx + 1.
      lv_ref_no   = lv_text_idx.
      CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_ref_no IMPORTING output = lv_ref_no.

      CLEAR ls_method.
      ls_method-refnumber   = lv_ref_no.
      ls_method-objecttype = 'TEXT'.
      ls_method-method     = 'CREATE'.

      CLEAR ls_method-objectkey.
      ls_method-objectkey+0(12)  = lv_aufnr_conv.
      ls_method-objectkey+12(4)  = lv_vornr.
      ls_method-objectkey+16(4)  = lv_item_no.
      APPEND ls_method TO lt_methods.

      DATA: lv_line_cnt TYPE i.
      DESCRIBE TABLE lt_text_lines LINES lv_line_cnt.

      CLEAR ls_text.
      ls_text-orderid    = lv_aufnr_conv.
      ls_text-activity   = lv_vornr.
      ls_text-res_item   = lv_item_no.
      ls_text-langu      = sy-langu.
      ls_text-textstart  = lv_line_cnt + 1.

      CLEAR ls_text_lines.
      ls_text_lines-tdformat = '*'.
      ls_text_lines-tdline   = lv_part_desc.
      APPEND ls_text_lines TO lt_text_lines.

      IF lv_part_vendor IS NOT INITIAL AND lv_vendor_valid = abap_false.
        CLEAR ls_text_lines.
        ls_text_lines-tdformat = '*'.
        ls_text_lines-tdline   = |Info: Rekomendasi Vendor { lv_part_vendor } (Belum ada Info Record PIR)|.
        APPEND ls_text_lines TO lt_text_lines.
      ENDIF.

      DESCRIBE TABLE lt_text_lines LINES lv_line_cnt.
      ls_text-textend    = lv_line_cnt.
      APPEND ls_text TO lt_text.
    ENDIF.

    lv_item_no = lv_item_no + 10.
  ENDLOOP.

  CLEAR ls_method.
  ls_method-refnumber   = '000001'.
  ls_method-objecttype = ''.
  ls_method-method     = 'SAVE'.
  ls_method-objectkey  = lv_aufnr_conv.
  APPEND ls_method TO lt_methods.

  CLEAR lv_error_found.

  TRY.
      CALL FUNCTION 'BAPI_ALM_ORDER_MAINTAIN'
        TABLES
          it_methods      = lt_methods
          it_component    = lt_component
          it_component_up = lt_comp_up
          it_text         = lt_text
          it_text_lines   = lt_text_lines
          return          = lt_return.

    CATCH cx_sy_message_in_plugin_mode.
      gv_message = 'GAGAL! Proses diblokir oleh validasi User Exit SAP (ZXC01U23). Pastikan G/L Account & Plant sudah sesuai.'.
      lv_error_found = 'X'.
    CATCH cx_root INTO DATA(lx_root).
      gv_message = |GAGAL SYSTEM: { lx_root->get_text( ) }|.
      lv_error_found = 'X'.
  ENDTRY.

  IF lv_error_found IS INITIAL.
    LOOP AT lt_return INTO ls_return WHERE type = 'E' OR type = 'A'.
      gv_message = |GAGAL! Pesan SAP: { ls_return-message }|. lv_error_found = 'X'. EXIT.
    ENDLOOP.
  ENDIF.

  IF lv_error_found IS INITIAL.
    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.

    DATA: lv_photo_1 TYPE string,
          lv_photo_2 TYPE string,
          lv_note    TYPE string,
          ls_photo   TYPE zwo_photo,
          lv_ts      TYPE string.

    lv_photo_1 = request->get_form_field( 'wo_photo_1' ).
    lv_photo_2 = request->get_form_field( 'wo_photo_2' ).
    lv_note    = request->get_form_field( 'wo_note' ).
    lv_ts = sy-datum && sy-uzeit.

    DATA: lv_first_new_item TYPE rspos.
    CLEAR lv_first_new_item.

    DATA: lv_rsnum_new TYPE afko-rsnum,
          lt_resb_new  TYPE TABLE OF resb,
          ls_resb_new  TYPE resb.
    SELECT SINGLE rsnum FROM afko INTO lv_rsnum_new WHERE aufnr = lv_aufnr_conv.
    IF lv_rsnum_new IS NOT INITIAL.
      SELECT * FROM resb INTO TABLE lt_resb_new WHERE rsnum = lv_rsnum_new.
    ENDIF.

    LOOP AT lt_resb_new INTO ls_resb_new.
      READ TABLE lt_resb_old WITH KEY rspos = ls_resb_new-rspos TRANSPORTING NO FIELDS.
      IF sy-subrc <> 0.
        IF lv_first_new_item IS INITIAL.
          lv_first_new_item = ls_resb_new-rspos.
        ENDIF.

        IF lv_photo_1 IS NOT INITIAL OR lv_note IS NOT INITIAL.
          CLEAR ls_photo.
          ls_photo-mandt      = sy-mandt.
          ls_photo-aufnr      = lv_aufnr_conv.
          ls_photo-rspos      = ls_resb_new-rspos.
          ls_photo-photo_id   = '01'.
          ls_photo-timestamp  = lv_ts.
          ls_photo-uploader   = gv_pernr.
          ls_photo-photo_b64  = lv_photo_1.
          ls_photo-photo_note = lv_note.
          MODIFY zwo_photo FROM ls_photo.
        ENDIF.

        IF lv_photo_2 IS NOT INITIAL.
          CLEAR ls_photo.
          ls_photo-mandt      = sy-mandt.
          ls_photo-aufnr      = lv_aufnr_conv.
          ls_photo-rspos      = ls_resb_new-rspos.
          ls_photo-photo_id   = '02'.
          ls_photo-timestamp  = lv_ts.
          ls_photo-uploader   = gv_pernr.
          ls_photo-photo_b64  = lv_photo_2.
          MODIFY zwo_photo FROM ls_photo.
        ENDIF.
      ENDIF.
    ENDLOOP.

    DATA: lv_start_date_h TYPE datum, lv_start_time_h TYPE uzeit,
          lv_end_date_h   TYPE datum, lv_end_time_h   TYPE uzeit,
          lv_duration_h   TYPE i, lv_start_sec_h  TYPE i, lv_end_sec_h    TYPE i.

    lv_end_date_h = sy-datum. lv_end_time_h = sy-uzeit.

    SELECT iedd iedz INTO (lv_start_date_h, lv_start_time_h) FROM afru
      WHERE aufnr = lv_aufnr_conv AND stokz = space
      ORDER BY rueck DESCENDING rmzhl DESCENDING.
      EXIT.
    ENDSELECT.

    IF sy-subrc = 0 AND lv_start_date_h IS NOT INITIAL.
      lv_duration_h = ( lv_end_date_h - lv_start_date_h ) * 1440.
      lv_start_sec_h = ( lv_start_time_h(2) * 3600 ) + ( lv_start_time_h+2(2) * 60 ) + lv_start_time_h+4(2).
      lv_end_sec_h   = ( lv_end_time_h(2) * 3600 ) + ( lv_end_time_h+2(2) * 60 ) + lv_end_time_h+4(2).

      lv_duration_h = lv_duration_h + ( ( lv_end_sec_h - lv_start_sec_h ) / 60 ).
      IF lv_duration_h <= 0. lv_duration_h = 1. ENDIF.
    ELSE.
      lv_start_date_h = lv_end_date_h. lv_start_time_h = lv_end_time_h. lv_duration_h = 1.
    ENDIF.

    DATA: lv_reason_frontend TYPE string,
          lv_mach_cond       TYPE string,
          lv_conf_text_buf   TYPE string.
    lv_reason_frontend = request->get_form_field( 'hold_reason' ).
    lv_mach_cond       = request->get_form_field( 'machine_condition' ).
    IF lv_mach_cond IS INITIAL.
      lv_mach_cond = 'STOPPED'.
    ENDIF.

    IF lv_reason_frontend = 'SKIP_UPDATE' OR lv_reason_frontend IS INITIAL.
      lv_reason_frontend = 'Menunggu spare part'.
    ENDIF.

    CLEAR lt_timetickets. CLEAR ls_timeticket.
    ls_timeticket-orderid         = lv_aufnr_conv.
    ls_timeticket-operation       = lv_vornr.
    ls_timeticket-act_work        = lv_duration_h.
    ls_timeticket-un_work         = 'MIN'.
    ls_timeticket-act_type        = lv_act_type.
    ls_timeticket-exec_start_date = lv_start_date_h.
    ls_timeticket-exec_start_time = lv_start_time_h.
    ls_timeticket-exec_fin_date   = lv_end_date_h.
    ls_timeticket-exec_fin_time   = lv_end_time_h.
    ls_timeticket-fin_conf        = space.

    IF lv_mach_cond = 'RUNNING'.
      CONCATENATE 'HOLD-RUN: ' lv_reason_frontend INTO lv_conf_text_buf.
    ELSE.
      CONCATENATE 'HOLD-STP: ' lv_reason_frontend INTO lv_conf_text_buf.
    ENDIF.

    IF strlen( lv_conf_text_buf ) > 40.
      ls_timeticket-conf_text = lv_conf_text_buf(40).
    ELSE.
      ls_timeticket-conf_text = lv_conf_text_buf.
    ENDIF.

    ls_timeticket-clear_res       = space.
    ls_timeticket-pers_no         = gv_pernr.
    APPEND ls_timeticket TO lt_timetickets.

    CALL FUNCTION 'BAPI_ALM_CONF_CREATE' TABLES timetickets = lt_timetickets.
    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.

    CLEAR lt_methods_hold. CLEAR lt_userstat_hold.
    CLEAR ls_method_hold.
    ls_method_hold-refnumber  = '000001'.
    ls_method_hold-objecttype = 'USERSTATUS'.
    ls_method_hold-method     = 'CHANGE'.
    ls_method_hold-objectkey  = lv_aufnr_conv.
    APPEND ls_method_hold TO lt_methods_hold.

    CLEAR ls_method_hold.
    ls_method_hold-refnumber  = '000001'.
    ls_method_hold-objecttype = ''.
    ls_method_hold-method     = 'SAVE'.
    ls_method_hold-objectkey  = lv_aufnr_conv.
    APPEND ls_method_hold TO lt_methods_hold.

    CLEAR ls_userstat_hold.
    ls_userstat_hold-user_st_text = 'HOLD'.
    ls_userstat_hold-langu        = sy-langu.
    APPEND ls_userstat_hold TO lt_userstat_hold.

    CALL FUNCTION 'BAPI_ALM_ORDER_MAINTAIN' TABLES it_methods = lt_methods_hold it_userstatus = lt_userstat_hold.
    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.

    " Jika Mesin Berjalan, stop downtime notifikasi di SAP PM (VIQMEL / QMIH)
    IF lv_mach_cond = 'RUNNING'.
      DATA: lv_qmnum_hold TYPE qmnum,
            ls_qmih_hold  TYPE qmih.
      CLEAR: lv_qmnum_hold, ls_qmih_hold.
      SELECT SINGLE qmnum FROM viaufks INTO lv_qmnum_hold WHERE aufnr = lv_aufnr_conv.
      IF lv_qmnum_hold IS INITIAL.
        SELECT SINGLE qmnum FROM viqmel INTO lv_qmnum_hold WHERE aufnr = lv_aufnr_conv.
      ENDIF.
      IF lv_qmnum_hold IS NOT INITIAL.
        SELECT SINGLE * FROM qmih INTO ls_qmih_hold WHERE qmnum = lv_qmnum_hold.
        IF sy-subrc = 0.
          IF ls_qmih_hold-ausbs IS INITIAL OR ls_qmih_hold-ausbs = '00000000'.
            ls_qmih_hold-ausbs = sy-datum.
            ls_qmih_hold-auztb = sy-uzeit.
            UPDATE qmih FROM ls_qmih_hold.
            COMMIT WORK.
          ENDIF.
        ENDIF.
      ENDIF.
    ENDIF.

    " GEDUNG: pesan disesuaikan untuk WO fasilitas gedung
    DATA: lv_hold_equnr TYPE equnr,
          lv_hold_tplnr TYPE tplnr.
    CLEAR: lv_hold_equnr, lv_hold_tplnr.
    SELECT SINGLE equnr tplnr FROM viaufks INTO (lv_hold_equnr, lv_hold_tplnr) WHERE aufnr = lv_aufnr_conv.
    IF lv_hold_equnr IS INITIAL AND lv_hold_tplnr IS NOT INITIAL.
      IF lv_mach_cond = 'RUNNING'.
        gv_message = 'BERHASIL! Spare part diajukan, WO On Hold (Fasilitas Masih Dapat Digunakan).'.
      ELSE.
        gv_message = 'BERHASIL! Spare part diajukan, WO On Hold (Fasilitas Tidak Dapat Digunakan).'.
      ENDIF.
    ELSEIF lv_mach_cond = 'RUNNING'.
      gv_message = 'BERHASIL! Spare part diajukan, WO On Hold (Mesin Berjalan).'.
    ELSE.
      gv_message = 'BERHASIL! Spare part diajukan, WO On Hold (Mesin Berhenti).'.
    ENDIF.

    TYPES: BEGIN OF ty_push_user,
             sub_endpoint TYPE string,
             sub_p256dh   TYPE string,
             sub_auth     TYPE string,
           END OF ty_push_user.

    DATA: lt_push_users   TYPE TABLE OF ty_push_user,
          ls_push_user    TYPE ty_push_user,
          lo_client       TYPE REF TO if_http_client,
          lv_json_payload TYPE string,
          lv_wo_clean_pr  TYPE string,
          lv_target_url   TYPE string.

    lv_wo_clean_pr = lv_aufnr_conv.
    SHIFT lv_wo_clean_pr LEFT DELETING LEADING '0'.

    lv_target_url =
      |https://fiori-maintenance.kayumebel.net/sap(bD1lbiZjPTMwMA==)/bc/bsp/| &&
      |sap/z_maint_app/purchasing_req_detail.htm?wo_no={ lv_wo_clean_pr }&item_no={ lv_first_new_item }|.

    SELECT sub_endpoint sub_p256dh sub_auth
      INTO TABLE lt_push_users
      FROM zuser_maint
      WHERE user_role = 'PURCHASING'.

    LOOP AT lt_push_users INTO ls_push_user.
      IF ls_push_user-sub_endpoint IS NOT INITIAL.
        CLEAR lv_json_payload.
        CONCATENATE
          `{`
          `"endpoint":"` ls_push_user-sub_endpoint `",`
          `"p256dh":"` ls_push_user-sub_p256dh `",`
          `"auth":"` ls_push_user-sub_auth `",`
          `"title":"PR Baru - WO ` lv_wo_clean_pr `",`
          `"body":"Mekanik membutuhkan Spare Part. Segera proses Purchase Requisition di SAP.",`
          `"url":"` lv_target_url `"`
          `}` INTO lv_json_payload.

        CALL METHOD cl_http_client=>create_by_url
          EXPORTING
            url                 = 'http://192.168.254.167:3000/kirim-notif'
          IMPORTING
            client              = lo_client
          EXCEPTIONS
            argument_not_found = 1
            plugin_not_active  = 2
            internal_error     = 3
            OTHERS             = 4.

        IF sy-subrc = 0 AND lo_client IS BOUND.
          lo_client->request->set_method( 'POST' ).
          lo_client->request->set_content_type( 'application/json' ).
          lo_client->request->set_cdata( lv_json_payload ).

          CALL METHOD lo_client->send
            EXPORTING
              timeout                    = 2
            EXCEPTIONS
              http_communication_failure = 1
              http_invalid_state         = 2
              http_processing_failed     = 3
              http_invalid_timeout       = 4
              OTHERS                     = 5.

          IF sy-subrc = 0.
            CALL METHOD lo_client->receive
              EXCEPTIONS
                http_communication_failure = 1
                http_invalid_state         = 2
                http_processing_failed     = 3
                OTHERS                     = 4.
          ENDIF.

          lo_client->close( ).
        ENDIF.
      ENDIF.
    ENDLOOP.

  ELSE.
    CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
  ENDIF.

" =========================================================================
" EVENT 1.2: EDIT REQUESTED SPARE PART
" =========================================================================
ELSEIF lv_event = 'edit_part'.

  lv_aufnr_conv = request->get_form_field( 'aufnr' ).
  IF lv_aufnr_conv IS INITIAL. lv_aufnr_conv = gv_aufnr. ENDIF.
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING input  = lv_aufnr_conv
    IMPORTING output = lv_aufnr_conv.

  DATA: lv_e_rsnum      TYPE resb-rsnum,
        lv_e_rspos      TYPE resb-rspos,
        lv_e_desc       TYPE string,
        lv_e_qty_str    TYPE string,
        lv_e_um         TYPE meins,
        lv_e_price_str  TYPE string,
        lv_e_gl         TYPE saknr,
        lv_e_matkl      TYPE matkl,
        lv_e_note       TYPE string,
        lv_e_p1         TYPE string,
        lv_e_p2         TYPE string,
        lv_e_del_p1     TYPE string,
        lv_e_del_p2     TYPE string.

  lv_e_rsnum     = request->get_form_field( 'edit_rsnum' ).
  lv_e_rspos     = request->get_form_field( 'edit_rspos' ).
  lv_e_desc      = request->get_form_field( 'edit_desc' ).
  lv_e_qty_str   = request->get_form_field( 'edit_qty' ).
  lv_e_um        = request->get_form_field( 'edit_um' ).
  lv_e_price_str = request->get_form_field( 'edit_price' ).
  lv_e_gl        = request->get_form_field( 'edit_gl' ).
  lv_e_matkl     = request->get_form_field( 'edit_matkl' ).
  lv_e_note      = request->get_form_field( 'edit_note' ).
  lv_e_p1        = request->get_form_field( 'edit_photo_1' ).
  lv_e_p2        = request->get_form_field( 'edit_photo_2' ).
  lv_e_del_p1    = request->get_form_field( 'delete_photo_1' ).
  lv_e_del_p2    = request->get_form_field( 'delete_photo_2' ).

  " Validasi keberadaan komponen di RESB
  DATA: lv_e_ebeln     TYPE resb-ebeln,
        lv_e_posnr     TYPE resb-posnr,
        lv_e_old_bdmng TYPE resb-bdmng,
        lv_e_old_matnr TYPE resb-matnr,
        lv_e_old_werks TYPE resb-werks,
        lv_e_old_banfn TYPE resb-banfn,
        lv_e_old_bnfpo TYPE resb-bnfpo,
        lv_e_old_saknr TYPE resb-saknr,
        lv_e_old_potx1 TYPE resb-potx1.

  SELECT SINGLE ebeln posnr bdmng matnr werks banfn bnfpo saknr potx1
    FROM resb
    INTO (lv_e_ebeln, lv_e_posnr, lv_e_old_bdmng, lv_e_old_matnr,
          lv_e_old_werks, lv_e_old_banfn, lv_e_old_bnfpo, lv_e_old_saknr,
          lv_e_old_potx1)
    WHERE rsnum = lv_e_rsnum AND rspos = lv_e_rspos.

  IF sy-subrc <> 0.
    gv_message = 'GAGAL! Komponen tidak ditemukan di database SAP.'.
  ELSEIF lv_e_ebeln IS NOT INITIAL.
    DATA: lv_disp_ebeln TYPE string.
    lv_disp_ebeln = lv_e_ebeln.
    SHIFT lv_disp_ebeln LEFT DELETING LEADING '0'.
    gv_message = |GAGAL! Tidak dapat diedit karena Purchase Order (#{ lv_disp_ebeln }) sudah terbit.|.
  ELSE.
    " Ambil Operation Activity (vornr)
    DATA: lv_e_aufpl TYPE afko-aufpl,
          lv_e_vornr TYPE afvc-vornr.
    SELECT SINGLE aufpl FROM afko INTO lv_e_aufpl WHERE aufnr = lv_aufnr_conv.
    IF sy-subrc = 0.
      SELECT SINGLE vornr FROM afvc INTO lv_e_vornr WHERE aufpl = lv_e_aufpl.
    ENDIF.
    IF lv_e_vornr IS INITIAL. lv_e_vornr = '0010'. ENDIF.

    " Parse Qty & Unit
    DATA: lv_e_qty_sap TYPE bdmng.
    lv_e_qty_sap = lv_e_qty_str.
    IF lv_e_um = 'PC'. lv_e_um = 'ST'. ENDIF.

    DATA: lv_cunit_in_edit  TYPE meins,
          lv_cunit_out_edit TYPE meins.
    lv_cunit_in_edit = lv_e_um.
    CALL FUNCTION 'CONVERSION_EXIT_CUNIT_INPUT'
      EXPORTING input          = lv_cunit_in_edit
                language       = sy-langu
      IMPORTING output         = lv_cunit_out_edit
      EXCEPTIONS unit_not_found = 1
                 OTHERS         = 2.
    IF sy-subrc = 0 AND lv_cunit_out_edit IS NOT INITIAL.
      lv_e_um = lv_cunit_out_edit.
    ENDIF.

    " Short text (max 40 char)
    DATA: lv_e_short_txt TYPE c LENGTH 40.
    IF strlen( lv_e_desc ) > 40.
      lv_e_short_txt = lv_e_desc(40).
    ELSE.
      lv_e_short_txt = lv_e_desc.
    ENDIF.

    CLEAR: lt_methods, lt_component, lt_comp_up, lt_text, lt_text_lines, lt_return.
    CLEAR lv_error_found.

    " BAPI Method: CHANGE Component
    CLEAR ls_method.
    ls_method-refnumber           = '000001'.
    ls_method-objecttype          = 'COMPONENT'.
    ls_method-method              = 'CHANGE'.
    ls_method-objectkey(12)       = lv_aufnr_conv.
    ls_method-objectkey+12(4)     = lv_e_vornr.
    ls_method-objectkey+16(4)     = lv_e_posnr.
    APPEND ls_method TO lt_methods.

    CLEAR: ls_component, ls_comp_up.
    ls_component-reserv_no        = lv_e_rsnum.
    ls_component-res_item         = lv_e_rspos.
    ls_component-item_number      = lv_e_posnr.
    ls_component-activity         = lv_e_vornr.
    ls_comp_up-activity           = 'X'.
    ls_comp_up-item_number        = 'X'.

    IF lv_e_qty_sap > 0.
      ls_component-requirement_quantity      = lv_e_qty_sap.
      ls_component-requirement_quantity_unit = lv_e_um.
      ls_comp_up-requirement_quantity        = 'X'.
      ls_comp_up-requirement_quantity_unit   = 'X'.
    ENDIF.

    IF lv_e_short_txt IS NOT INITIAL.
      ls_component-item_text1 = lv_e_short_txt.
      ls_comp_up-item_text1   = 'X'.
    ENDIF.

    IF lv_e_gl IS NOT INITIAL.
      ls_component-gl_account = lv_e_gl.
      ls_comp_up-gl_account   = 'X'.
    ENDIF.

    IF lv_e_matkl IS NOT INITIAL.
      ls_component-matl_group = lv_e_matkl.
      ls_comp_up-matl_group   = 'X'.
    ENDIF.

    IF lv_e_price_str IS NOT INITIAL.
      ls_component-price      = lv_e_price_str.
      ls_component-price_unit = '1'.
      ls_component-currency   = 'IDR'.
      ls_comp_up-price        = 'X'.
      ls_comp_up-price_unit   = 'X'.
      ls_comp_up-currency     = 'X'.
    ENDIF.

    APPEND ls_component TO lt_component.
    APPEND ls_comp_up TO lt_comp_up.

    " Method SAVE
    CLEAR ls_method.
    ls_method-refnumber  = '000001'.
    ls_method-objecttype = ''.
    ls_method-method     = 'SAVE'.
    ls_method-objectkey  = lv_aufnr_conv.
    APPEND ls_method TO lt_methods.

    TRY.
        CALL FUNCTION 'BAPI_ALM_ORDER_MAINTAIN'
          TABLES
            it_methods      = lt_methods
            it_component    = lt_component
            it_component_up = lt_comp_up
            return          = lt_return.
      CATCH cx_sy_message_in_plugin_mode.
        gv_message = 'GAGAL! Proses diblokir oleh User Exit SAP (ZXC01U23).'.
        lv_error_found = 'X'.
      CATCH cx_root INTO DATA(lx_e_root).
        gv_message = |GAGAL SYSTEM: { lx_e_root->get_text( ) }|.
        lv_error_found = 'X'.
    ENDTRY.

    IF lv_error_found IS INITIAL.
      LOOP AT lt_return INTO ls_return WHERE type = 'E' OR type = 'A'.
        gv_message = |GAGAL! Pesan SAP: { ls_return-message }|.
        lv_error_found = 'X'.
        EXIT.
      ENDLOOP.
    ENDIF.

    IF lv_error_found IS INITIAL.
      CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.

      " Sinkronisasi Short Text & Long Text di RESB
      IF lv_e_desc IS NOT INITIAL.
        UPDATE resb SET potx1 = lv_e_short_txt
          WHERE rsnum = lv_e_rsnum AND rspos = lv_e_rspos.

        DATA: lt_e_tlines TYPE TABLE OF tline,
              ls_e_tline  TYPE tline,
              ls_e_thead  TYPE thead.
        CLEAR lt_e_tlines.
        ls_e_tline-tdformat = '*'.
        ls_e_tline-tdline   = lv_e_desc.
        APPEND ls_e_tline TO lt_e_tlines.

        ls_e_thead-tdobject = 'RESB'.
        ls_e_thead-tdname   = lv_e_rsnum && lv_e_rspos.
        ls_e_thead-tdid     = 'RM'.
        ls_e_thead-tdspras  = sy-langu.

        CALL FUNCTION 'SAVE_TEXT'
          EXPORTING
            header          = ls_e_thead
            savemode_direct = 'X'
          TABLES
            lines           = lt_e_tlines
          EXCEPTIONS
            OTHERS          = 1.
        CALL FUNCTION 'COMMIT_TEXT'
          EXPORTING
            object   = 'RESB'
            name     = ls_e_thead-tdname
            id       = 'RM'
            language = sy-langu.
      ENDIF.

      " Update Foto & Catatan Spesifikasi Part di ZWO_PHOTO
      DATA: ls_edit_photo TYPE zwo_photo,
            lv_edit_ts    TYPE string.
      lv_edit_ts = sy-datum && sy-uzeit.

      " Foto 1 / Catatan
      IF lv_e_del_p1 = 'X'.
        DELETE FROM zwo_photo
          WHERE aufnr = lv_aufnr_conv AND rspos = lv_e_rspos AND photo_id = '01'.
        IF lv_e_note IS NOT INITIAL.
          CLEAR ls_edit_photo.
          ls_edit_photo-mandt      = sy-mandt.
          ls_edit_photo-aufnr      = lv_aufnr_conv.
          ls_edit_photo-rspos      = lv_e_rspos.
          ls_edit_photo-photo_id   = '01'.
          ls_edit_photo-timestamp  = lv_edit_ts.
          ls_edit_photo-uploader   = gv_pernr.
          ls_edit_photo-photo_note = lv_e_note.
          MODIFY zwo_photo FROM ls_edit_photo.
        ENDIF.
      ELSE.
        CLEAR ls_edit_photo.
        SELECT SINGLE * FROM zwo_photo INTO ls_edit_photo
          WHERE aufnr = lv_aufnr_conv AND rspos = lv_e_rspos AND photo_id = '01'.
        IF sy-subrc = 0.
          IF lv_e_p1 IS NOT INITIAL. ls_edit_photo-photo_b64 = lv_e_p1. ENDIF.
          ls_edit_photo-photo_note = lv_e_note.
          ls_edit_photo-timestamp  = lv_edit_ts.
          ls_edit_photo-uploader   = gv_pernr.
          MODIFY zwo_photo FROM ls_edit_photo.
        ELSEIF lv_e_p1 IS NOT INITIAL OR lv_e_note IS NOT INITIAL.
          CLEAR ls_edit_photo.
          ls_edit_photo-mandt      = sy-mandt.
          ls_edit_photo-aufnr      = lv_aufnr_conv.
          ls_edit_photo-rspos      = lv_e_rspos.
          ls_edit_photo-photo_id   = '01'.
          ls_edit_photo-timestamp  = lv_edit_ts.
          ls_edit_photo-uploader   = gv_pernr.
          ls_edit_photo-photo_b64  = lv_e_p1.
          ls_edit_photo-photo_note = lv_e_note.
          MODIFY zwo_photo FROM ls_edit_photo.
        ENDIF.
      ENDIF.

      " Foto 2
      IF lv_e_del_p2 = 'X'.
        DELETE FROM zwo_photo
          WHERE aufnr = lv_aufnr_conv AND rspos = lv_e_rspos AND photo_id = '02'.
      ELSEIF lv_e_p2 IS NOT INITIAL.
        CLEAR ls_edit_photo.
        SELECT SINGLE * FROM zwo_photo INTO ls_edit_photo
          WHERE aufnr = lv_aufnr_conv AND rspos = lv_e_rspos AND photo_id = '02'.
        IF sy-subrc = 0.
          ls_edit_photo-photo_b64 = lv_e_p2.
          ls_edit_photo-timestamp = lv_edit_ts.
          ls_edit_photo-uploader  = gv_pernr.
          MODIFY zwo_photo FROM ls_edit_photo.
        ELSE.
          CLEAR ls_edit_photo.
          ls_edit_photo-mandt     = sy-mandt.
          ls_edit_photo-aufnr     = lv_aufnr_conv.
          ls_edit_photo-rspos     = lv_e_rspos.
          ls_edit_photo-photo_id  = '02'.
          ls_edit_photo-timestamp = lv_edit_ts.
          ls_edit_photo-uploader  = gv_pernr.
          ls_edit_photo-photo_b64 = lv_e_p2.
          MODIFY zwo_photo FROM ls_edit_photo.
        ENDIF.
      ENDIF.

      gv_message = 'BERHASIL! Data request komponen telah berhasil diperbarui.'.
    ELSE.
      CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
    ENDIF.
  ENDIF.

" =========================================================================
" EVENT 1.5: LANJUTKAN WO (RESPONSE KILAT)
" =========================================================================
ELSEIF lv_event = 'lanjut_wo'.

  lv_aufnr_conv = request->get_form_field( 'aufnr' ).
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_aufnr_conv IMPORTING output = lv_aufnr_conv.

  SELECT SINGLE aufpl FROM afko INTO lv_aufpl WHERE aufnr = lv_aufnr_conv.
  IF sy-subrc = 0.
    SELECT SINGLE vornr FROM afvc INTO lv_vornr WHERE aufpl = lv_aufpl.
  ENDIF.
  IF lv_vornr IS INITIAL. lv_vornr = '0010'. ENDIF.

  CLEAR lv_act_type.
  SELECT SINGLE larnt INTO lv_act_type FROM afvc
    WHERE aufpl = lv_aufpl AND vornr = lv_vornr.

  CLEAR lt_methods_hold. CLEAR lt_userstat_hold. CLEAR lt_return_hold.
  CLEAR ls_method_hold.
  ls_method_hold-refnumber  = '000001'.
  ls_method_hold-objecttype = 'USERSTATUS'.
  ls_method_hold-method     = 'CHANGE'.
  ls_method_hold-objectkey  = lv_aufnr_conv.
  APPEND ls_method_hold TO lt_methods_hold.

  CLEAR ls_method_hold.
  ls_method_hold-refnumber  = '000001'.
  ls_method_hold-objecttype = ''.
  ls_method_hold-method     = 'SAVE'.
  ls_method_hold-objectkey  = lv_aufnr_conv.
  APPEND ls_method_hold TO lt_methods_hold.

  CLEAR ls_userstat_hold.
  ls_userstat_hold-user_st_text = 'HOLD'.
  ls_userstat_hold-inactive     = 'X'.
  ls_userstat_hold-langu        = sy-langu.
  APPEND ls_userstat_hold TO lt_userstat_hold.

  CALL FUNCTION 'BAPI_ALM_ORDER_MAINTAIN' TABLES it_methods = lt_methods_hold it_userstatus = lt_userstat_hold.
  CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.

  CLEAR lt_timetickets. CLEAR ls_timeticket.
  ls_timeticket-orderid         = lv_aufnr_conv.
  ls_timeticket-operation       = lv_vornr.
  ls_timeticket-act_work        = '1'.
  ls_timeticket-un_work         = 'MIN'.
  ls_timeticket-act_type        = lv_act_type.
  ls_timeticket-exec_start_date = sy-datum.
  ls_timeticket-exec_start_time = sy-uzeit.
  ls_timeticket-exec_fin_date   = sy-datum.
  ls_timeticket-exec_fin_time   = sy-uzeit.
  ls_timeticket-fin_conf        = space.
  ls_timeticket-conf_text       = 'RESUMED'.
  ls_timeticket-clear_res       = space.
  ls_timeticket-pers_no         = gv_pernr.
  APPEND ls_timeticket TO lt_timetickets.

  CALL FUNCTION 'BAPI_ALM_CONF_CREATE' TABLES timetickets = lt_timetickets detail_return = lt_detail_return.

  CLEAR lv_error_found.
  LOOP AT lt_detail_return INTO ls_detail_return WHERE type = 'E' OR type = 'A'.
    gv_message = |GAGAL! Pesan SAP: { ls_detail_return-message }|. lv_error_found = 'X'. EXIT.
  ENDLOOP.

  IF lv_error_found IS INITIAL.
    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.
    gv_message = 'BERHASIL! Waktu pengerjaan mulai dihitung kembali.'.
  ELSE.
    CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
  ENDIF.

  CALL METHOD _m_response->set_cdata EXPORTING data = gv_message.
  CALL METHOD _m_response->set_header_field EXPORTING name = 'Content-Type' value = 'text/plain'.
  navigation->response_complete( ).
  FREE MEMORY ID 'Z_WEB_BYPASS'.
  RETURN.

" =========================================================================
" EVENT 1.6: ON HOLD TANPA SPARE PART (RESPONSE KILAT)
" =========================================================================
ELSEIF lv_event = 'hold_no_part'.

  DATA: lv_reason_nopart TYPE string.
  lv_reason_nopart = request->get_form_field( 'hold_reason' ).

  IF lv_reason_nopart IS INITIAL.
    gv_message = 'GAGAL! Alasan On Hold wajib diisi.'.
  ELSE.

    lv_aufnr_conv = request->get_form_field( 'aufnr' ).
    IF lv_aufnr_conv IS INITIAL. lv_aufnr_conv = gv_aufnr. ENDIF.
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_aufnr_conv IMPORTING output = lv_aufnr_conv.

    DATA: lv_auart_check TYPE auart.
    CLEAR lv_auart_check.
    SELECT SINGLE auart FROM viaufks INTO lv_auart_check WHERE aufnr = lv_aufnr_conv.

    IF lv_auart_check <> 'Z004'.
      gv_message = 'GAGAL! On Hold tanpa spare part hanya berlaku untuk Order Type Relocation (Z004).'.
    ELSE.

      SELECT SINGLE aufpl FROM afko INTO lv_aufpl WHERE aufnr = lv_aufnr_conv.
      IF sy-subrc = 0.
    SELECT SINGLE vornr FROM afvc INTO lv_vornr WHERE aufpl = lv_aufpl.
  ENDIF.
      IF lv_vornr IS INITIAL. lv_vornr = '0010'. ENDIF.

      CLEAR lv_act_type.
      SELECT SINGLE larnt INTO lv_act_type FROM afvc
    WHERE aufpl = lv_aufpl AND vornr = lv_vornr.

      DATA: lv_start_date_hnp TYPE datum, lv_start_time_hnp TYPE uzeit,
            lv_end_date_hnp   TYPE datum, lv_end_time_hnp   TYPE uzeit,
            lv_duration_hnp   TYPE i, lv_start_sec_hnp TYPE i, lv_end_sec_hnp TYPE i.

      lv_end_date_hnp = sy-datum. lv_end_time_hnp = sy-uzeit.

      SELECT iedd iedz INTO (lv_start_date_hnp, lv_start_time_hnp) FROM afru
        WHERE aufnr = lv_aufnr_conv AND stokz = space
        ORDER BY rueck DESCENDING rmzhl DESCENDING.
        EXIT.
      ENDSELECT.

      IF sy-subrc = 0 AND lv_start_date_hnp IS NOT INITIAL.
        lv_duration_hnp = ( lv_end_date_hnp - lv_start_date_hnp ) * 1440.
        lv_start_sec_hnp = ( lv_start_time_hnp(2) * 3600 ) + ( lv_start_time_hnp+2(2) * 60 ) + lv_start_time_hnp+4(2).
        lv_end_sec_hnp   = ( lv_end_time_hnp(2) * 3600 ) + ( lv_end_time_hnp+2(2) * 60 ) + lv_end_time_hnp+4(2).
        lv_duration_hnp = lv_duration_hnp + ( ( lv_end_sec_hnp - lv_start_sec_hnp ) / 60 ).
        IF lv_duration_hnp <= 0. lv_duration_hnp = 1. ENDIF.
      ELSE.
        lv_start_date_hnp = lv_end_date_hnp. lv_start_time_hnp = lv_end_time_hnp. lv_duration_hnp = 1.
      ENDIF.

      CLEAR lt_timetickets. CLEAR ls_timeticket. CLEAR lt_detail_return.
      ls_timeticket-orderid         = lv_aufnr_conv.
      ls_timeticket-operation       = lv_vornr.
      ls_timeticket-act_work        = lv_duration_hnp.
      ls_timeticket-un_work         = 'MIN'.
      ls_timeticket-act_type        = lv_act_type.
      ls_timeticket-exec_start_date = lv_start_date_hnp.
      ls_timeticket-exec_start_time = lv_start_time_hnp.
      ls_timeticket-exec_fin_date   = lv_end_date_hnp.
      ls_timeticket-exec_fin_time   = lv_end_time_hnp.
      ls_timeticket-fin_conf        = space.

      IF strlen( lv_reason_nopart ) > 40.
        ls_timeticket-conf_text = lv_reason_nopart(40).
      ELSE.
        ls_timeticket-conf_text = lv_reason_nopart.
      ENDIF.

      ls_timeticket-clear_res       = space.
      ls_timeticket-pers_no         = gv_pernr.
      APPEND ls_timeticket TO lt_timetickets.

      CALL FUNCTION 'BAPI_ALM_CONF_CREATE' TABLES timetickets = lt_timetickets detail_return = lt_detail_return.

      CLEAR lv_error_found.
      LOOP AT lt_detail_return INTO ls_detail_return WHERE type = 'E' OR type = 'A'.
        gv_message = |GAGAL! Pesan SAP: { ls_detail_return-message }|. lv_error_found = 'X'. EXIT.
      ENDLOOP.

      IF lv_error_found IS INITIAL.
        CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.
        gv_message = 'BERHASIL! WO Relocation di-Hold tanpa request spare part.'.
      ELSE.
        CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
      ENDIF.

    ENDIF.

  ENDIF.

  CALL METHOD _m_response->set_cdata EXPORTING data = gv_message.
  CALL METHOD _m_response->set_header_field EXPORTING name = 'Content-Type' value = 'text/plain'.
  navigation->response_complete( ).
  FREE MEMORY ID 'Z_WEB_BYPASS'.
  RETURN.

" =========================================================================
" EVENT 2: MULAI WO (RESPONSE KILAT)
" =========================================================================
ELSEIF lv_event = 'mulai_wo'.

  lv_aufnr_conv = request->get_form_field( 'aufnr' ).
  IF lv_aufnr_conv IS INITIAL. lv_aufnr_conv = gv_aufnr. ENDIF.
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_aufnr_conv IMPORTING output = lv_aufnr_conv.

  " =========================================================================
  " VALIDASI SCAN BARCODE / QR CODE MESIN SEBELUM MULAI
  " =========================================================================
  DATA: lv_scan_raw        TYPE string,
        lv_scan_clean      TYPE string,
        lv_scan_compact    TYPE string,
        lv_tgt_equnr       TYPE equnr,
        lv_tgt_tplnr       TYPE tplnr,
        lv_tgt_invnr       TYPE equi-invnr,
        lv_tgt_eqktx       TYPE eqkt-eqktx,
        lv_scan_alpha      TYPE equnr,
        lv_equnr_by_inv    TYPE equnr,
        lv_match_found     TYPE c VALUE '',
        lv_tgt_info        TYPE string,
        lv_disp_eq         TYPE string,
        lv_disp_eq_clean   TYPE string,
        lv_scan_eq_clean   TYPE string,
        lv_tgt_inv_up      TYPE string,
        lv_tgt_inv_compact TYPE string,
        lv_tgt_tpl_up      TYPE string,
        lv_tgt_tpl_compact TYPE string,
        lv_objnr_rel_chk   TYPE jsto-objnr,
        lv_rel_stat_chk    TYPE jest-stat,
        lt_rel_meth        TYPE TABLE OF bapi_alm_order_method,
        ls_rel_meth        TYPE bapi_alm_order_method,
        lt_rel_hdr         TYPE TABLE OF bapi_alm_order_headers_i,
        ls_rel_hdr         TYPE bapi_alm_order_headers_i,
        lt_rel_ret         TYPE TABLE OF bapiret2.

  lv_scan_raw   = request->get_form_field( 'scanned_code' ).
  lv_scan_clean = lv_scan_raw.
  CONDENSE lv_scan_clean.
  TRANSLATE lv_scan_clean TO UPPER CASE.

  lv_scan_compact = lv_scan_clean.
  CONDENSE lv_scan_compact NO-GAPS.
  REPLACE ALL OCCURRENCES OF '-' IN lv_scan_compact WITH ''.
  REPLACE ALL OCCURRENCES OF '.' IN lv_scan_compact WITH ''.
  REPLACE ALL OCCURRENCES OF '/' IN lv_scan_compact WITH ''.

  " Ambil data mesin target dari Work Order
  DATA: lv_chk_pv_auart TYPE auart,
        lv_chk_pv_gstrs TYPE viaufks-gstrs.
  CLEAR: lv_chk_pv_auart, lv_chk_pv_gstrs.
  SELECT SINGLE equnr tplnr auart gstrs FROM viaufks INTO (lv_tgt_equnr, lv_tgt_tplnr, lv_chk_pv_auart, lv_chk_pv_gstrs) WHERE aufnr = lv_aufnr_conv.

  " Validasi tanggal mulai Preventive WO: tidak boleh start sebelum jadwal tiba
  IF lv_chk_pv_auart = 'Z002' AND lv_chk_pv_gstrs IS NOT INITIAL AND lv_chk_pv_gstrs > sy-datum.
    DATA: lv_gstrs_pv_disp TYPE string.
    lv_gstrs_pv_disp = |{ lv_chk_pv_gstrs+6(2) }.{ lv_chk_pv_gstrs+4(2) }.{ lv_chk_pv_gstrs(4) }|.
    gv_message = |GAGAL! Work Order Preventive #{ lv_aufnr_conv } baru dijadwalkan pada | &&
      |{ lv_gstrs_pv_disp }, belum dapat dimulai sebelum tanggal jadwal tiba.|.
    CALL METHOD _m_response->set_cdata EXPORTING data = gv_message.
    CALL METHOD _m_response->set_header_field EXPORTING name = 'Content-Type' value = 'text/plain'.
    RETURN.
  ENDIF.

  IF lv_tgt_equnr IS NOT INITIAL.
    SELECT SINGLE invnr FROM equi INTO lv_tgt_invnr WHERE equnr = lv_tgt_equnr.
    SELECT SINGLE eqktx FROM eqkt INTO lv_tgt_eqktx WHERE equnr = lv_tgt_equnr AND spras = sy-langu.
  ENDIF.

  " GEDUNG: WO tanpa equipment (hanya lokasi fungsional) tidak memerlukan scan barcode
  DATA: lv_is_gdg_start TYPE abap_bool.
  lv_is_gdg_start = abap_false.
  IF lv_tgt_equnr IS INITIAL AND lv_tgt_tplnr IS NOT INITIAL.
    lv_is_gdg_start = abap_true.
  ENDIF.

  " Jika WO memiliki data mesin / equipment / lokasi, wajib scan dan cocok:
  " Pengecualian: WO Relocation (Z004) dan WO Gedung tidak memerlukan scan barcode
  IF ( lv_tgt_equnr IS NOT INITIAL OR lv_tgt_tplnr IS NOT INITIAL ) AND lv_chk_pv_auart <> 'Z004'
     AND lv_is_gdg_start = abap_false.
    IF lv_scan_clean IS INITIAL.
      gv_message = 'GAGAL! Scan Barcode/QR Code mesin wajib dilakukan sebelum memulai WO.'.
      CALL METHOD _m_response->set_cdata EXPORTING data = gv_message.
      CALL METHOD _m_response->set_header_field EXPORTING name = 'Content-Type' value = 'text/plain'.
      navigation->response_complete( ).
      RETURN.
    ENDIF.

    " 1. Cek kecocokan dengan Inventory Number (stiker barcode fisik mesin)
    IF lv_tgt_invnr IS NOT INITIAL.
      lv_tgt_inv_up = lv_tgt_invnr.
      TRANSLATE lv_tgt_inv_up TO UPPER CASE.
      CONDENSE lv_tgt_inv_up.

      lv_tgt_inv_compact = lv_tgt_inv_up.
      CONDENSE lv_tgt_inv_compact NO-GAPS.
      REPLACE ALL OCCURRENCES OF '-' IN lv_tgt_inv_compact WITH ''.
      REPLACE ALL OCCURRENCES OF '.' IN lv_tgt_inv_compact WITH ''.
      REPLACE ALL OCCURRENCES OF '/' IN lv_tgt_inv_compact WITH ''.

      IF lv_scan_clean = lv_tgt_inv_up OR
         lv_scan_compact = lv_tgt_inv_compact OR
         lv_scan_compact CS lv_tgt_inv_compact.
        lv_match_found = 'X'.
      ENDIF.
    ENDIF.

    " 2. Cek kecocokan dengan Nomor Equipment SAP (dengan atau tanpa leading zeros)
    IF lv_match_found IS INITIAL AND lv_tgt_equnr IS NOT INITIAL.
      lv_disp_eq = lv_tgt_equnr.
      SHIFT lv_disp_eq LEFT DELETING LEADING '0'.
      lv_disp_eq_clean = lv_disp_eq.
      CONDENSE lv_disp_eq_clean.

      lv_scan_eq_clean = lv_scan_compact.
      SHIFT lv_scan_eq_clean LEFT DELETING LEADING '0'.

      IF lv_scan_clean = lv_tgt_equnr OR
         lv_scan_compact = lv_tgt_equnr OR
         lv_scan_eq_clean = lv_disp_eq_clean OR
         lv_scan_compact CS lv_disp_eq_clean.
        lv_match_found = 'X'.
      ELSE.
        lv_scan_alpha = lv_scan_clean.
        CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_scan_alpha IMPORTING output = lv_scan_alpha.
        IF lv_scan_alpha = lv_tgt_equnr.
          lv_match_found = 'X'.
        ENDIF.
      ENDIF.
    ENDIF.

    " 3. Cek apakah kode yang discan terdaftar sebagai INVNR di EQUI dan mengarah ke EQUNR yang sama
    IF lv_match_found IS INITIAL AND lv_tgt_equnr IS NOT INITIAL.
      SELECT SINGLE equnr FROM equi INTO lv_equnr_by_inv WHERE invnr = lv_scan_raw.
      IF sy-subrc = 0 AND lv_equnr_by_inv = lv_tgt_equnr.
        lv_match_found = 'X'.
      ENDIF.
    ENDIF.

    " 4. Cek kecocokan dengan Functional Location (jika ada)
    IF lv_match_found IS INITIAL AND lv_tgt_tplnr IS NOT INITIAL.
      lv_tgt_tpl_up = lv_tgt_tplnr.
      TRANSLATE lv_tgt_tpl_up TO UPPER CASE.
      CONDENSE lv_tgt_tpl_up.

      lv_tgt_tpl_compact = lv_tgt_tpl_up.
      CONDENSE lv_tgt_tpl_compact NO-GAPS.
      REPLACE ALL OCCURRENCES OF '-' IN lv_tgt_tpl_compact WITH ''.
      REPLACE ALL OCCURRENCES OF '.' IN lv_tgt_tpl_compact WITH ''.
      REPLACE ALL OCCURRENCES OF '/' IN lv_tgt_tpl_compact WITH ''.

      IF lv_scan_clean = lv_tgt_tpl_up OR
         lv_scan_compact = lv_tgt_tpl_compact OR
         lv_scan_compact CS lv_tgt_tpl_compact.
        lv_match_found = 'X'.
      ENDIF.
    ENDIF.

    " JIKA TIDAK COCOK: TOLAK DENGAN DETAIL PESAN LENGKAP
    IF lv_match_found IS INITIAL.
      IF lv_tgt_eqktx IS NOT INITIAL.
        lv_tgt_info = |"{ lv_tgt_eqktx }"|.
        IF lv_tgt_invnr IS NOT INITIAL.
          lv_tgt_info = |{ lv_tgt_info } (Asset/INV: { lv_tgt_invnr })|.
        ELSE.
          lv_disp_eq = lv_tgt_equnr.
          SHIFT lv_disp_eq LEFT DELETING LEADING '0'.
          lv_tgt_info = |{ lv_tgt_info } (Eq: { lv_disp_eq })|.
        ENDIF.
      ELSEIF lv_tgt_tplnr IS NOT INITIAL.
        lv_tgt_info = |Lokasi: { lv_tgt_tplnr }|.
      ELSE.
        lv_disp_eq = lv_tgt_equnr.
        SHIFT lv_disp_eq LEFT DELETING LEADING '0'.
        lv_tgt_info = |Equipment #{ lv_disp_eq }|.
      ENDIF.

      gv_message = |GAGAL! Barcode/QR tidak sesuai. Mesin untuk WO ini adalah { lv_tgt_info }, | &&
        |namun Anda memindai: "{ lv_scan_raw }". Harap scan barcode di mesin yang tepat.|.
      CALL METHOD _m_response->set_cdata EXPORTING data = gv_message.
      CALL METHOD _m_response->set_header_field EXPORTING name = 'Content-Type' value = 'text/plain'.
      navigation->response_complete( ).
      RETURN.
    ENDIF.
  ENDIF.

  SELECT SINGLE aufpl FROM afko INTO lv_aufpl WHERE aufnr = lv_aufnr_conv.
  IF sy-subrc = 0.
    SELECT SINGLE vornr FROM afvc INTO lv_vornr WHERE aufpl = lv_aufpl.
  ENDIF.
  IF lv_vornr IS INITIAL. lv_vornr = '0010'. ENDIF.

  CLEAR lv_act_type.
  SELECT SINGLE larnt INTO lv_act_type FROM afvc
    WHERE aufpl = lv_aufpl AND vornr = lv_vornr.

  " =========================================================================
  " AUTO-RELEASE GUARD: Pastikan WO sudah berstatus RELEASED (I0002) di SAP
  " =========================================================================
  lv_objnr_rel_chk = 'OR' && lv_aufnr_conv.
  SELECT SINGLE stat FROM jest INTO lv_rel_stat_chk
    WHERE objnr = lv_objnr_rel_chk AND stat = 'I0002' AND inact = space.

  IF sy-subrc <> 0 OR lv_rel_stat_chk IS INITIAL.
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
  ENDIF.

  CLEAR lt_timetickets. CLEAR ls_timeticket.
  ls_timeticket-orderid         = lv_aufnr_conv.
  ls_timeticket-operation       = lv_vornr.
  ls_timeticket-act_work        = '1'.
  ls_timeticket-un_work         = 'MIN'.
  ls_timeticket-act_type        = lv_act_type.
  ls_timeticket-exec_start_date = sy-datum.
  ls_timeticket-exec_start_time = sy-uzeit.
  ls_timeticket-exec_fin_date   = sy-datum.
  ls_timeticket-exec_fin_time   = sy-uzeit.
  ls_timeticket-fin_conf        = space.
  ls_timeticket-conf_text       = 'STARTED'.
  ls_timeticket-clear_res       = space.
  ls_timeticket-pers_no         = gv_pernr.
  APPEND ls_timeticket TO lt_timetickets.

  CALL FUNCTION 'BAPI_ALM_CONF_CREATE'
    IMPORTING return = ls_return_conf
    TABLES timetickets = lt_timetickets detail_return = lt_detail_return.

  DATA: lv_need_rel_retry TYPE abap_bool.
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
  ENDLOOP.

  IF lv_error_found IS INITIAL.
    IF ls_return_conf-type = 'E' OR ls_return_conf-type = 'A'.
      gv_message = |GAGAL! Pesan SAP: { ls_return_conf-message }|.
    ELSE.
      CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.
      gv_message = 'BERHASIL! Pekerjaan Dimulai.'.
    ENDIF.
  ENDIF.

  CALL METHOD _m_response->set_cdata EXPORTING data = gv_message.
  CALL METHOD _m_response->set_header_field EXPORTING name = 'Content-Type' value = 'text/plain'.
  navigation->response_complete( ).
  FREE MEMORY ID 'Z_WEB_BYPASS'.
  RETURN.

" =========================================================================
" EVENT 3: SELESAI WO
" =========================================================================
ELSEIF lv_event = 'selesai_wo'.

  lv_aufnr_conv = request->get_form_field( 'aufnr' ).
  IF lv_aufnr_conv IS INITIAL. lv_aufnr_conv = gv_aufnr. ENDIF.
  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_aufnr_conv IMPORTING output = lv_aufnr_conv.

  SELECT SINGLE aufpl FROM afko INTO lv_aufpl WHERE aufnr = lv_aufnr_conv.
  IF sy-subrc = 0.
    SELECT SINGLE vornr FROM afvc INTO lv_vornr WHERE aufpl = lv_aufpl.
  ENDIF.
  IF lv_vornr IS INITIAL. lv_vornr = '0010'. ENDIF.

  CLEAR lv_act_type.
  SELECT SINGLE larnt INTO lv_act_type FROM afvc
    WHERE aufpl = lv_aufpl AND vornr = lv_vornr.

  DATA: lv_start_date_f TYPE datum, lv_start_time_f TYPE uzeit,
        lv_end_date_f   TYPE datum, lv_end_time_f   TYPE uzeit,
        lv_duration_f   TYPE i,    lv_start_sec_f  TYPE i,    lv_end_sec_f TYPE i.

  lv_end_date_f = sy-datum. lv_end_time_f = sy-uzeit.

  SELECT iedd iedz INTO (lv_start_date_f, lv_start_time_f) FROM afru
    WHERE aufnr = lv_aufnr_conv AND stokz = space
    ORDER BY rueck DESCENDING rmzhl DESCENDING.
    EXIT.
  ENDSELECT.

  IF sy-subrc = 0 AND lv_start_date_f IS NOT INITIAL.
    lv_duration_f = ( lv_end_date_f - lv_start_date_f ) * 1440.
    lv_start_sec_f = ( lv_start_time_f(2) * 3600 ) + ( lv_start_time_f+2(2) * 60 ) + lv_start_time_f+4(2).
    lv_end_sec_f   = ( lv_end_time_f(2) * 3600 ) + ( lv_end_time_f+2(2) * 60 ) + lv_end_time_f+4(2).
    lv_duration_f  = lv_duration_f + ( ( lv_end_sec_f - lv_start_sec_f ) / 60 ).
    IF lv_duration_f <= 0. lv_duration_f = 1. ENDIF.
  ELSE.
    lv_start_date_f = lv_end_date_f. lv_start_time_f = lv_end_time_f. lv_duration_f = 1.
  ENDIF.

  CLEAR lt_timetickets. CLEAR ls_timeticket.
  ls_timeticket-orderid         = lv_aufnr_conv.
  ls_timeticket-operation       = lv_vornr.
  ls_timeticket-act_work        = lv_duration_f.
  ls_timeticket-un_work         = 'MIN'.
  ls_timeticket-act_type        = lv_act_type.
  ls_timeticket-exec_start_date = lv_start_date_f.
  ls_timeticket-exec_start_time = lv_start_time_f.
  ls_timeticket-exec_fin_date   = lv_end_date_f.
  ls_timeticket-exec_fin_time   = lv_end_time_f.
  ls_timeticket-fin_conf        = 'X'.
  ls_timeticket-conf_text       = 'COMPLETED'.
  ls_timeticket-clear_res       = 'X'.
  ls_timeticket-pers_no         = gv_pernr.
  APPEND ls_timeticket TO lt_timetickets.

  CALL FUNCTION 'BAPI_ALM_CONF_CREATE'
    IMPORTING return = ls_return_conf
    TABLES timetickets   = lt_timetickets
           detail_return = lt_detail_return.

  CLEAR lv_error_found.
  LOOP AT lt_detail_return INTO ls_detail_return WHERE type = 'E' OR type = 'A'.
    gv_message = |GAGAL! Pesan SAP: { ls_detail_return-message }|. lv_error_found = 'X'. EXIT.
  ENDLOOP.

  IF lv_error_found IS INITIAL.
    IF ls_return_conf-type = 'E' OR ls_return_conf-type = 'A'.
      gv_message = |GAGAL! Pesan SAP: { ls_return_conf-message }|.
    ELSE.
      CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.
      gv_message = |BERHASIL! Pekerjaan Selesai (Durasi sesi terakhir: { lv_duration_f } Menit).|.
    ENDIF.
  ENDIF.

" =========================================================================
" EVENT 4: AJUKAN SELESAI
" =========================================================================
ELSEIF lv_event = 'ajukan_selesai'.

  DATA: lv_planner_input TYPE ingrp,
        lv_sub_kat_in    TYPE char40,
        lv_catatan_in    TYPE char100,
        lv_aufnr_aj      TYPE aufnr.

  lv_aufnr_aj      = request->get_form_field( 'aufnr' ).
  lv_planner_input = request->get_form_field( 'planner_grp' ).
  lv_sub_kat_in    = request->get_form_field( 'sub_kat' ).
  lv_catatan_in    = request->get_form_field( 'catatan_selesai' ).

  CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
    EXPORTING input  = lv_aufnr_aj
    IMPORTING output = lv_aufnr_aj.

  DATA: lv_aufpl_aj   TYPE co_aufpl,
        lv_vornr_aj   TYPE vornr,
        lv_acttype_aj TYPE afvc-larnt.

  SELECT SINGLE aufpl FROM afko INTO lv_aufpl_aj WHERE aufnr = lv_aufnr_aj.
  IF sy-subrc = 0.
    SELECT SINGLE vornr FROM afvc INTO lv_vornr_aj WHERE aufpl = lv_aufpl_aj.
  ENDIF.
  IF lv_vornr_aj IS INITIAL. lv_vornr_aj = '0010'. ENDIF.

  SELECT SINGLE larnt INTO lv_acttype_aj FROM afvc
    WHERE aufpl = lv_aufpl_aj AND vornr = lv_vornr_aj.

  " GEDUNG: planner group tidak diubah, gunakan planner group yang sudah ada di WO
  DATA: lv_aj_gedung TYPE abap_bool.
  lv_aj_gedung = abap_false.
  IF lv_planner_input = 'GDG'.
    lv_aj_gedung = abap_true.
    CLEAR lv_planner_input.
    SELECT SINGLE ingpr FROM afih INTO lv_planner_input WHERE aufnr = lv_aufnr_aj.
  ENDIF.

  IF lv_planner_input IS INITIAL AND lv_aj_gedung = abap_false.
    gv_message = 'ERROR: Kategori kerusakan wajib dipilih!'.
  ELSE.

    CLEAR lv_error_found.

    DATA: lv_start_date_aj TYPE datum, lv_start_time_aj TYPE uzeit,
          lv_end_date_aj   TYPE datum, lv_end_time_aj   TYPE uzeit,
          lv_duration_aj   TYPE i,
          lv_start_sec_aj  TYPE i,
          lv_end_sec_aj    TYPE i.

    lv_end_date_aj = sy-datum.
    lv_end_time_aj = sy-uzeit.

    SELECT iedd iedz INTO (lv_start_date_aj, lv_start_time_aj) FROM afru
      WHERE aufnr = lv_aufnr_aj AND stokz = space
      ORDER BY rueck DESCENDING rmzhl DESCENDING.
      EXIT.
    ENDSELECT.

    IF sy-subrc = 0 AND lv_start_date_aj IS NOT INITIAL.
      lv_duration_aj  = ( lv_end_date_aj - lv_start_date_aj ) * 1440.
      lv_start_sec_aj = ( lv_start_time_aj(2) * 3600 ) + ( lv_start_time_aj+2(2) * 60 ) + lv_start_time_aj+4(2).
      lv_end_sec_aj   = ( lv_end_time_aj(2) * 3600 ) + ( lv_end_time_aj+2(2) * 60 ) + lv_end_time_aj+4(2).
      lv_duration_aj  = lv_duration_aj + ( ( lv_end_sec_aj - lv_start_sec_aj ) / 60 ).
      IF lv_duration_aj <= 0. lv_duration_aj = 1. ENDIF.
    ELSE.
      lv_start_date_aj = lv_end_date_aj.
      lv_start_time_aj = lv_end_time_aj.
      lv_duration_aj   = 1.
    ENDIF.

    DATA: lt_tt_aj   TYPE TABLE OF bapi_alm_timeconfirmation,
          ls_tt_aj   TYPE bapi_alm_timeconfirmation,
          ls_ret_aj  TYPE bapiret2,
          lt_dret_aj TYPE TABLE OF bapi_alm_return,
          ls_dret_aj TYPE bapi_alm_return.

    CLEAR ls_tt_aj.
    ls_tt_aj-orderid         = lv_aufnr_aj.
    ls_tt_aj-operation       = lv_vornr_aj.
    ls_tt_aj-act_work        = lv_duration_aj.
    ls_tt_aj-un_work         = 'MIN'.
    ls_tt_aj-act_type        = lv_acttype_aj.
    ls_tt_aj-exec_start_date = lv_start_date_aj.
    ls_tt_aj-exec_start_time = lv_start_time_aj.
    ls_tt_aj-exec_fin_date   = lv_end_date_aj.
    ls_tt_aj-exec_fin_time   = lv_end_time_aj.
    ls_tt_aj-fin_conf        = 'X'.
    IF lv_sub_kat_in IS NOT INITIAL.
      IF lv_catatan_in IS NOT INITIAL.
        ls_tt_aj-conf_text = |SELESAI: { lv_sub_kat_in } - { lv_catatan_in }|.
      ELSE.
        ls_tt_aj-conf_text = |SELESAI: { lv_sub_kat_in }|.
      ENDIF.
    ELSE.
      ls_tt_aj-conf_text = 'AJUKAN SELESAI'.
    ENDIF.
    ls_tt_aj-clear_res       = 'X'.
    ls_tt_aj-pers_no         = gv_pernr.
    APPEND ls_tt_aj TO lt_tt_aj.

    CALL FUNCTION 'BAPI_ALM_CONF_CREATE'
      IMPORTING return = ls_ret_aj
      TABLES timetickets   = lt_tt_aj
             detail_return = lt_dret_aj.

    LOOP AT lt_dret_aj INTO ls_dret_aj WHERE type = 'E' OR type = 'A'.
      gv_message = |GAGAL Time Confirmation: { ls_dret_aj-message }|.
      lv_error_found = 'X'.
      EXIT.
    ENDLOOP.

    IF lv_error_found IS INITIAL.
      IF ls_ret_aj-type = 'E' OR ls_ret_aj-type = 'A'.
        gv_message = |GAGAL Time Confirmation: { ls_ret_aj-message }|.
        lv_error_found = 'X'.
      ENDIF.
    ENDIF.

    IF lv_error_found IS INITIAL.
      CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.

      TRY.
          DATA: ls_afih_read TYPE afih.

          SELECT SINGLE * FROM afih INTO ls_afih_read
            WHERE aufnr = lv_aufnr_aj.

          IF sy-subrc = 0.
            ls_afih_read-ingpr = lv_planner_input.
            MODIFY afih FROM ls_afih_read.
            IF sy-subrc = 0.
              COMMIT WORK AND WAIT.
            ENDIF.
          ENDIF.

        CATCH cx_root.
      ENDTRY.

      IF sy-subrc = 0.
        COMMIT WORK AND WAIT.
      ENDIF.

      DATA: ls_zmaint_aj TYPE zmaint_wo_breakd.

      CLEAR ls_zmaint_aj.
      ls_zmaint_aj-aufnr       = lv_aufnr_aj.
      ls_zmaint_aj-werks       = gv_plant.
      ls_zmaint_aj-planner_grp = lv_planner_input.
      ls_zmaint_aj-sub_kat     = lv_sub_kat_in.
      ls_zmaint_aj-catatan     = lv_catatan_in.
      ls_zmaint_aj-nik_teknisi = gv_pernr.
      ls_zmaint_aj-tgl_submit  = sy-datum.
      ls_zmaint_aj-jam_submit  = sy-uzeit.
      ls_zmaint_aj-created_by  = sy-uname.

      INSERT zmaint_wo_breakd FROM ls_zmaint_aj.
      IF sy-subrc <> 0.
        UPDATE zmaint_wo_breakd
          SET planner_grp = lv_planner_input
              sub_kat     = lv_sub_kat_in
              catatan     = lv_catatan_in
              nik_teknisi = gv_pernr
              tgl_submit  = sy-datum
              jam_submit  = sy-uzeit
              created_by  = sy-uname
          WHERE aufnr = lv_aufnr_aj.
      ENDIF.
      COMMIT WORK AND WAIT.

      DATA: lt_meth_st  TYPE TABLE OF bapi_alm_order_method,
            ls_meth_st  TYPE bapi_alm_order_method,
            lt_ustat_st TYPE TABLE OF bapi_alm_order_usrstat,
            ls_ustat_st TYPE bapi_alm_order_usrstat.

      CLEAR ls_meth_st.
      ls_meth_st-refnumber  = '000001'.
      ls_meth_st-objecttype = 'USERSTATUS'.
      ls_meth_st-method     = 'CHANGE'.
      ls_meth_st-objectkey  = lv_aufnr_aj.
      APPEND ls_meth_st TO lt_meth_st.

      CLEAR ls_meth_st.
      ls_meth_st-refnumber  = '000001'.
      ls_meth_st-objecttype = ''.
      ls_meth_st-method     = 'SAVE'.
      ls_meth_st-objectkey  = lv_aufnr_aj.
      APPEND ls_meth_st TO lt_meth_st.

      CLEAR ls_ustat_st.
      ls_ustat_st-user_st_text = 'AJUKAN SELESAI'.
      ls_ustat_st-langu        = sy-langu.
      APPEND ls_ustat_st TO lt_ustat_st.
      CLEAR ls_ustat_st.
      ls_ustat_st-user_st_text = 'HOLD'.
      ls_ustat_st-inactive     = 'X'.
      ls_ustat_st-langu        = sy-langu.
      APPEND ls_ustat_st TO lt_ustat_st.

      CALL FUNCTION 'BAPI_ALM_ORDER_MAINTAIN'
        TABLES
          it_methods    = lt_meth_st
          it_userstatus = lt_ustat_st.
      CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.

      DATA: lv_proc_result TYPE string,
            lv_proc_id_ans TYPE char10,
            ls_proc_ans    TYPE zpm_proc_ans.

      TYPES: BEGIN OF ty_ans_json,
               item_no     TYPE string,
               answer      TYPE string,
               note        TYPE string,
               is_followup TYPE string,
               photo_b64   TYPE string,
             END OF ty_ans_json.

      DATA: lt_ans_json TYPE TABLE OF ty_ans_json,
            ls_ans_json TYPE ty_ans_json.

      lv_proc_result = request->get_form_field( 'wo_result' ).

      IF lv_proc_result IS NOT INITIAL.
        SELECT SINGLE proc_id INTO lv_proc_id_ans FROM zpm_wo_map WHERE aufnr = lv_aufnr_aj.

        IF lv_proc_id_ans IS NOT INITIAL.
          /ui2/cl_json=>deserialize( EXPORTING json = lv_proc_result CHANGING data = lt_ans_json ).

          LOOP AT lt_ans_json INTO ls_ans_json.
            CLEAR ls_proc_ans.
            ls_proc_ans-mandt       = sy-mandt.
            ls_proc_ans-aufnr       = lv_aufnr_aj.
            ls_proc_ans-proc_id     = lv_proc_id_ans.
            ls_proc_ans-item_no     = ls_ans_json-item_no.
            ls_proc_ans-answer      = ls_ans_json-answer.
            ls_proc_ans-note        = ls_ans_json-note.
            ls_proc_ans-is_followup = ls_ans_json-is_followup.
            ls_proc_ans-photo_b64   = ls_ans_json-photo_b64.
            ls_proc_ans-uploader    = gv_pernr.
            ls_proc_ans-timestamp   = sy-datum && sy-uzeit.

            MODIFY zpm_proc_ans FROM ls_proc_ans.
          ENDLOOP.
          COMMIT WORK AND WAIT.
        ENDIF.
      ENDIF.

      gv_message = 'BERHASIL! Pekerjaan diajukan selesai ke Admin.'.

    ELSE.
      CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
    ENDIF.

  ENDIF.

ENDIF.

FREE MEMORY ID 'Z_WEB_BYPASS'.
DATA: lv_action       TYPE string,
      lv_target_pernr TYPE pa0001-pernr,
      lv_om_objid     TYPE hrp1000-objid.

lv_action       = request->get_form_field( 'action' ).
lv_target_pernr = request->get_form_field( 'pernr' ).
gv_wc_code      = request->get_form_field( 'wc' ).

IF lv_action IS NOT INITIAL AND lv_target_pernr IS NOT INITIAL.

  SELECT SINGLE objid INTO lv_om_objid FROM hrp1000
    WHERE otype = 'A' AND short = gv_wc_code AND begda <= sy-datum AND endda >= sy-datum.

  " JIKA OBJEK OM WORK CENTER BELUM TERBENTUK, GENERATE OTOMATIS
  IF lv_om_objid IS INITIAL.
    SELECT SINGLE objid FROM crhd INTO @DATA(lv_crhd_id)
      WHERE objty = 'A' AND arbpl = @gv_wc_code.

    IF sy-subrc = 0.
      lv_om_objid = lv_crhd_id.

      DATA: ls_p1000 TYPE p1000, lt_p1000 TYPE TABLE OF p1000.
      ls_p1000-plvar = '01'.
      ls_p1000-otype = 'A'.
      ls_p1000-objid = lv_om_objid.
      ls_p1000-infty = '1000'.
      ls_p1000-istat = '1'.
      ls_p1000-begda = sy-datum.
      ls_p1000-endda = '99991231'.
      ls_p1000-short = gv_wc_code.
      ls_p1000-stext = gv_wc_name.
      APPEND ls_p1000 TO lt_p1000.

      CALL FUNCTION 'RH_INSERT_INFTY'
        EXPORTING vtask = 'D'
        TABLES innnn = lt_p1000
        EXCEPTIONS OTHERS = 1.
    ENDIF.
  ENDIF.

  IF lv_om_objid IS NOT INITIAL.

    DATA: lt_p1001     TYPE TABLE OF p1001,
          ls_p1001     TYPE p1001,
          lv_dup_count TYPE i.

    IF lv_action = 'INSERT'.

      " CEK DUPLIKASI: Apakah dia sudah ada di Work Center YANG SEDANG DIBUKA INI?
      SELECT COUNT(*) INTO lv_dup_count FROM hrp1001
        WHERE otype = 'A' AND objid = lv_om_objid AND relat = '008'
          AND sclas = 'P' AND sobid = lv_target_pernr
          AND begda <= sy-datum AND endda >= sy-datum.

      IF lv_dup_count > 0.
        gv_message = |FAILED: Teknisi tersebut sudah terdaftar di regu Work Center ini.|.
      ELSE.
        " =========================================================================
        " KUNCI POLIGAMI BEBAS:
        " BLOKIRAN 'lt_other' YANG LAMA SUDAH DIMUSNAHKAN TOTAL DARI SINI!
        " Sekarang 1 teknisi bebas ditarik ke 5 Work Center berbeda sekaligus.
        " =========================================================================
        ls_p1001-plvar = '01'.
        ls_p1001-otype = 'A'.
        ls_p1001-objid = lv_om_objid.
        ls_p1001-infty = '1001'.
        ls_p1001-rsign = 'A'.
        ls_p1001-relat = '008'.
        ls_p1001-istat = '1'.
        ls_p1001-begda = sy-datum.
        ls_p1001-endda = '99991231'.
        ls_p1001-sclas = 'P'.
        ls_p1001-sobid = lv_target_pernr.
        APPEND ls_p1001 TO lt_p1001.

        CLEAR sy-msgid.
        CALL FUNCTION 'RH_INSERT_INFTY'
          EXPORTING fcode = 'INS2' vtask = 'D'
          TABLES innnn = lt_p1001
          EXCEPTIONS OTHERS = 1.

        IF sy-subrc = 0.
          CALL FUNCTION 'RH_UPDATE_DATABASE' EXPORTING vtask = 'D'.
          COMMIT WORK AND WAIT.
          gv_message = 'SUCCESS: Teknisi berhasil ditambahkan ke regu!'.
        ELSE.
          gv_message = |FAILED: Gagal menyimpan relasi ke SAP (subrc={ sy-subrc }).|.
        ENDIF.
      ENDIF.

    ELSEIF lv_action = 'DELETE'.

      DATA: lt_del TYPE TABLE OF p1001.

      SELECT * INTO CORRESPONDING FIELDS OF TABLE lt_del FROM hrp1001
        WHERE otype = 'A' AND objid = lv_om_objid AND relat = '008'
          AND sclas = 'P' AND sobid = lv_target_pernr.

      IF lt_del[] IS NOT INITIAL.
        CLEAR sy-msgid.
        CALL FUNCTION 'RH_DELETE_INFTY'
          EXPORTING vtask = 'D'
          TABLES innnn = lt_del
          EXCEPTIONS OTHERS = 1.

        IF sy-subrc = 0.
          CALL FUNCTION 'RH_UPDATE_DATABASE' EXPORTING vtask = 'D'.
          COMMIT WORK AND WAIT.
          gv_message = 'SUCCESS: Teknisi berhasil dilepas dari regu.'.
        ELSE.
          gv_message = |FAILED: Gagal menghapus relasi di SAP (subrc={ sy-subrc }).|.
        ENDIF.

      ELSE.
        gv_message = 'FAILED: Data relasi tidak ditemukan untuk dihapus.'.
      ENDIF.

    ENDIF.

  ENDIF.

ENDIF.
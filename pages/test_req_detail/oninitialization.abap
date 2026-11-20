DATA: lv_qmnum TYPE qmnum.

" 1. Tangkap Nomor Tiket dari URL Parameter
lv_qmnum = request->get_form_field( 'qmnum' ).

" 2. Kembalikan padding angka 0 (Sistem SAP butuh 12 digit string)
CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
  EXPORTING
    input  = lv_qmnum
  IMPORTING
    output = lv_qmnum.

" 3. Select Data dari View VIQMEL (Bukan QMEL murni)
SELECT SINGLE * FROM viqmel INTO gs_qmel WHERE qmnum = lv_qmnum.

" 4. Format variabel untuk ditampilkan di layar HTML (Frontend)
gv_qmnum_clean = lv_qmnum.
SHIFT gv_qmnum_clean LEFT DELETING LEADING '0'.

gv_date_format = gs_qmel-qmdat+6(2) && '.' && gs_qmel-qmdat+4(2) && '.' && gs_qmel-qmdat(4).

* =================================================================
* AMBIL NAMA EQUIPMENT (SISTEM LAMA MESIN - 100% DIJAGA)
* =================================================================
CLEAR gv_eqktx.
IF gs_qmel-equnr IS NOT INITIAL.
  SELECT SINGLE eqktx FROM eqkt INTO gv_eqktx WHERE equnr = gs_qmel-equnr AND spras = sy-langu.
ENDIF.

* =================================================================
* TAMBAHAN BARU: AMBIL NAMA AREA GEDUNG (JIKA ADA FUNCTIONAL LOCATION)
* =================================================================
CLEAR gv_pltxt.
IF gs_qmel-tplnr IS NOT INITIAL.
  SELECT SINGLE pltxt FROM iflotx INTO gv_pltxt WHERE tplnr = gs_qmel-tplnr AND spras = sy-langu.
ENDIF.

* =================================================================
* AMBIL NAMA TEKNISI DARI WO (JIKA ADA)
* =================================================================
CLEAR gv_teknisi.
IF gs_qmel-aufnr IS NOT INITIAL.
  DATA: lv_aufpl_det TYPE co_aufpl,
        lv_pernr_det TYPE string.

  SELECT SINGLE aufpl FROM afko INTO lv_aufpl_det WHERE aufnr = gs_qmel-aufnr.
  IF sy-subrc = 0 AND lv_aufpl_det IS NOT INITIAL.
    SELECT SINGLE pernr FROM afvc INTO lv_pernr_det WHERE aufpl = lv_aufpl_det AND vornr = '0010'.
    IF sy-subrc = 0 AND lv_pernr_det IS NOT INITIAL.
      SELECT SINGLE nama_karyawan FROM zuser_maint INTO gv_teknisi WHERE nik = lv_pernr_det.
      IF sy-subrc <> 0 OR gv_teknisi IS INITIAL.
        gv_teknisi = lv_pernr_det. " fallback ke NIK jika nama tidak ada
      ENDIF.
    ENDIF.
  ENDIF.
ENDIF.

* =================================================================
* AMBIL LONG TEXT (DETAIL GEJALA / KENDALA) DARI SAP
* =================================================================
CLEAR gv_long_text.
DATA: lt_lines TYPE TABLE OF tline,
      ls_line  TYPE tline,
      lv_name  TYPE thead-tdname.

lv_name = lv_qmnum.

CALL FUNCTION 'READ_TEXT'
  EXPORTING
    id                      = 'LTXT'
    language                = sy-langu
    name                    = lv_name
    object                  = 'QMEL'
  TABLES
    lines                   = lt_lines
  EXCEPTIONS
    not_found               = 1
    OTHERS                  = 2.

IF sy-subrc = 0.
  LOOP AT lt_lines INTO ls_line.
    IF gv_long_text IS INITIAL.
      gv_long_text = ls_line-tdline.
    ELSE.
      gv_long_text = gv_long_text && ` ` && ls_line-tdline.
    ENDIF.
  ENDLOOP.

  " Bersihkan awalan 'Gejala Detail:' agar tampil teks murni
  REPLACE FIRST OCCURRENCE OF 'Gejala Detail:' IN gv_long_text WITH ''.
  REPLACE FIRST OCCURRENCE OF 'GEJALA DETAIL:' IN gv_long_text WITH ''.
  REPLACE FIRST OCCURRENCE OF 'gejala detail:' IN gv_long_text WITH ''.
  CONDENSE gv_long_text.
ELSE.
  gv_long_text = 'Tidak ada penjelasan detail yang dilampirkan.'.
ENDIF.

* =================================================================
* BACA DATA CHAT DARI TABEL ZWO_CHAT (PAKAI QMNUM)
* =================================================================
CLEAR gt_chat.
DATA: lt_chat_db TYPE TABLE OF zwo_chat,
      ls_chat_db TYPE zwo_chat,
      ls_chat_ui TYPE ty_chat.

SELECT * FROM zwo_chat INTO TABLE lt_chat_db WHERE aufnr = lv_qmnum ORDER BY timestamp ASCENDING.
LOOP AT lt_chat_db INTO ls_chat_db.
  CLEAR ls_chat_ui.
  ls_chat_ui-aufnr    = ls_chat_db-aufnr.
  ls_chat_ui-sender   = ls_chat_db-sender.
  ls_chat_ui-role     = ls_chat_db-role.
  ls_chat_ui-message  = ls_chat_db-message.
  ls_chat_ui-time_fmt = |{ ls_chat_db-timestamp+6(2) }.{ ls_chat_db-timestamp+4(2) }.{ ls_chat_db-timestamp(4) } { ls_chat_db-timestamp+8(2) }:{ ls_chat_db-timestamp+10(2) }|.

  " Jika pengirim adalah REQUESTER, berarti ini pesan milik user yg login
  IF ls_chat_db-role = 'REQUESTER' OR ls_chat_db-role = 'Requester'.
    ls_chat_ui-is_mine = 'X'.
  ELSE.
    ls_chat_ui-is_mine = ' '.
  ENDIF.
  APPEND ls_chat_ui TO gt_chat.
ENDLOOP.


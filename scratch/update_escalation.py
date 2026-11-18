import os

# 1. Update pages/mekanik_task_list/oninitialization.abap
with open('pages/mekanik_task_list/oninitialization.abap', 'r', encoding='utf-8') as f:
    content = f.read()

# 1. Change lv_date_lim = sy-datum. to lv_date_lim = sy-datum - 7.
content = content.replace('lv_date_lim = sy-datum.\n', 'lv_date_lim = sy-datum - 7.\n')

# 2. Add lv_esc_cnt declaration
old_decl = '      lt_esc_ret      TYPE TABLE OF bapiret2,\n'
new_decl = '      lt_esc_ret      TYPE TABLE OF bapiret2,\n      lv_esc_cnt      TYPE i,\n'
if old_decl in content and 'lv_esc_cnt' not in content:
    content = content.replace(old_decl, new_decl)

# 3. Add v_equi lookup before Filter plant
old_plant_filter = '''  " Filter plant
  IF ls_raw_pool-iwerk IS NOT INITIAL.'''

new_plant_filter = '''  " Resolve plant & floc jika initial di viqmel
  IF ( ls_raw_pool-tplnr IS INITIAL OR ls_raw_pool-iwerk IS INITIAL ) AND ls_raw_pool-equnr IS NOT INITIAL.
    SELECT SINGLE tplnr, iwerk FROM v_equi
      INTO ( @ls_raw_pool-tplnr, @ls_raw_pool-iwerk )
      WHERE equnr = @ls_raw_pool-equnr AND datbi = '99991231'.
  ENDIF.

  " Filter plant
  IF ls_raw_pool-iwerk IS NOT INITIAL.'''

if old_plant_filter in content and 'Resolve plant & floc jika initial di viqmel' not in content:
    content = content.replace(old_plant_filter, new_plant_filter)

# 4. Replace KONDISI A block
old_kondisi_a = '''  " =================================================================
  " KONDISI A: SUDAH LEWAT 15 MENIT -> JIKA PERLU ESKALASI
  " Note: Jangan block page render dengan BDC synchronous loop & HTTP hangs.
  " Biarkan notifikasi tetap tampil di pool agar PIC unit dapat klik klaim instan.
  " =================================================================
  IF lv_rem_sec < 0.
    lv_rem_sec = 0.
  ENDIF.'''

new_kondisi_a = '''  " =================================================================
  " KONDISI A: SUDAH LEWAT 15 MENIT -> AUTO-ESKALASI KE PIC UNIT!
  " =================================================================
  IF lv_rem_sec <= 0.
    " Batasi eksekusi per hit (maks 5 order) agar respon super cepat (<1.5s)
    IF lv_esc_cnt < 5.
      IF lv_esc_pln IS INITIAL.
        IF lv_pool_plant = '3000'. lv_esc_pln = '30'.
        ELSEIF lv_pool_plant = '2000'. lv_esc_pln = '20'.
        ELSE. lv_esc_pln = '10'.
        ENDIF.
      ENDIF.

      IF lv_esc_wc IS INITIAL OR NOT ( lv_esc_wc CP 'PMKM*' ).
        IF lv_pool_plant = '1000'. lv_esc_wc = 'PMKM002'.
        ELSEIF lv_pool_plant = '2000'. lv_esc_wc = 'PMKM004'.
        ELSE. lv_esc_wc = 'PMKM006'.
        ENDIF.
      ENDIF.

      lv_esc_short_txt = ls_raw_pool-qmtxt.
      lv_esc_auart     = 'Z001'.
      lv_esc_mekanik   = lv_pic_nik.
      CLEAR lv_esc_prio.

      CALL FUNCTION 'ZFM_CREATE_ORDER_IW34_KELVIN'
        EXPORTING
          iv_notif_no      = ls_raw_pool-qmnum
          iv_equipment     = ls_raw_pool-equnr
          iv_order_type    = lv_esc_auart
          iv_short_text    = lv_esc_short_txt
          iv_plant         = lv_pool_plant
          iv_work_center   = lv_esc_wc
          iv_start_date    = sy-datum
          iv_start_time    = sy-uzeit
          iv_planner_group = lv_esc_pln
          iv_mekanik       = lv_esc_mekanik
          iv_lokasi        = ls_raw_pool-tplnr
          iv_priority      = lv_esc_prio
        IMPORTING
          ev_order_no      = lv_esc_aufnr
        TABLES
          et_return        = lt_esc_ret.

      IF lv_esc_aufnr IS NOT INITIAL AND lv_esc_aufnr(1) <> '%'.
        lv_esc_cnt = lv_esc_cnt + 1.

        ls_chat_esc-mandt     = sy-mandt.
        ls_chat_esc-aufnr     = lv_esc_aufnr.
        ls_chat_esc-timestamp = sy-datum && sy-uzeit.
        ls_chat_esc-sender    = 'SYSTEM'.
        ls_chat_esc-role      = 'SYSTEM'.
        ls_chat_esc-message   =
          |[ESKALASI 15 MENIT] Tidak ada klaim dlm 15 mnt. | &&
          |WO dialihkan ke PIC: { lv_pic_nm } ({ lv_pic_nik }).|.
        MODIFY zwo_chat FROM ls_chat_esc.
        COMMIT WORK.
      ENDIF.
    ENDIF.

    " Notifikasi sudah dieksekusi jadi WO -> jangan tampil di pool antrian
    CONTINUE.
  ENDIF.'''

if old_kondisi_a in content:
    content = content.replace(old_kondisi_a, new_kondisi_a)

with open('pages/mekanik_task_list/oninitialization.abap', 'w', encoding='utf-8') as f:
    f.write(content)

print('Updated mekanik_task_list oninitialization.abap successfully!')


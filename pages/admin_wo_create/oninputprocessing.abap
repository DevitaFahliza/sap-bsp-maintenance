DATA: lv_event TYPE string.

lv_event = request->get_form_field( 'OnInputProcessing' ).

IF lv_event = 'create_order'.

  DATA: lv_notif_no      TYPE qmnum,
        lv_order_type    TYPE aufart,
        lv_short_text    TYPE string,
        lv_plant         TYPE werks_d,
        lv_work_center   TYPE arbpl,
        lv_planner_group TYPE ingrp,
        lv_priority      TYPE bapi_alm_order_headers_i-priority,
        lv_date_html     TYPE string,
        lv_date_sap      TYPE datum,
        lv_time_sap      TYPE uzeit,
        lv_order_no      TYPE aufnr,
        lv_mekanik       TYPE char10,
        lv_equipment     TYPE equnr,
        lv_dummy_text    TYPE string,
        lv_proc_id       TYPE char10,
        lv_lokasi        TYPE tplnr,
        lv_admin_nik     TYPE string,
        lt_return        TYPE TABLE OF bapiret2,
        ls_return        TYPE bapiret2.

  DATA: lv_h0 TYPE i, lv_h1 TYPE i, lv_h4 TYPE i, lv_h5 TYPE i,
        lv_fm_debug TYPE string.
  GET RUN TIME FIELD lv_h0.

  lv_notif_no      = request->get_form_field( 'notif_no' ).
  lv_equipment     = request->get_form_field( 'equipment' ).
  lv_order_type    = request->get_form_field( 'order_type' ).
  lv_short_text    = request->get_form_field( 'short_text' ).
  lv_plant         = request->get_form_field( 'plant' ).
  lv_work_center   = request->get_form_field( 'work_center' ).
  lv_planner_group = request->get_form_field( 'planner_grp' ).
  lv_priority      = request->get_form_field( 'priority' ).
  lv_date_html     = request->get_form_field( 'start_date' ).
  lv_mekanik       = request->get_form_field( 'mekanik' ).
  lv_proc_id       = request->get_form_field( 'proc_id' ).
  lv_lokasi        = request->get_form_field( 'lokasi' ).

  DATA: lv_admin_sess TYPE string.
  lv_admin_sess = runtime->session_id.
  cl_bsp_server_side_cookie=>get_server_cookie(
    EXPORTING
      name                  = 'AUTH_COOKIE'
      application_name      = runtime->application_name
      application_namespace = runtime->application_namespace
      username              = space
      session_id            = lv_admin_sess
      data_name             = 'USER_NIK'
    CHANGING
      data_value            = lv_admin_nik ).

  SPLIT lv_equipment AT '-' INTO lv_equipment lv_dummy_text.
  CONDENSE lv_equipment NO-GAPS.

  REPLACE ALL OCCURRENCES OF '-' IN lv_date_html WITH ''.
  lv_date_sap = lv_date_html.
  lv_time_sap = sy-uzeit.

  IF lv_notif_no IS NOT INITIAL.
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_notif_no IMPORTING output = lv_notif_no.
  ENDIF.

  IF lv_equipment IS NOT INITIAL.
    CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT' EXPORTING input = lv_equipment IMPORTING output = lv_equipment.
  ENDIF.

  CONDENSE lv_plant NO-GAPS.
  IF lv_plant = '3000'. lv_planner_group = '30'.
  ELSEIF lv_plant = '2000'. lv_planner_group = '20'.
  ELSEIF lv_plant = '1000'. lv_planner_group = '10'. ENDIF.

  DATA: lv_priority_send TYPE bapi_alm_order_headers_i-priority.
  IF lv_order_type = 'Z004' AND lv_priority IS NOT INITIAL AND lv_priority <> '3'.
    lv_priority_send = lv_priority.
  ENDIF.

  CALL FUNCTION 'ZFM_CREATE_ORDER_IW34_KELVIN'
    EXPORTING
      iv_notif_no      = lv_notif_no
      iv_equipment     = lv_equipment
      iv_order_type    = lv_order_type
      iv_short_text    = lv_short_text
      iv_plant         = lv_plant
      iv_work_center   = lv_work_center
      iv_start_date    = lv_date_sap
      iv_start_time    = lv_time_sap
      iv_planner_group = lv_planner_group
      iv_mekanik       = lv_mekanik
      iv_lokasi        = lv_lokasi
      iv_priority      = lv_priority_send
    IMPORTING
      ev_order_no      = lv_order_no
      ev_debug_time    = lv_fm_debug
    TABLES
      et_return        = lt_return.

  GET RUN TIME FIELD lv_h1.

  READ TABLE lt_return INTO ls_return WITH KEY type = 'E'.

  IF sy-subrc = 0.
    gv_message = |FAILED! SAP Message: { ls_return-message }|.

  ELSEIF lv_order_no IS NOT INITIAL AND lv_order_no(1) <> '%'.

    IF ( lv_order_type = 'Z002' OR lv_order_type = 'Z004' ) AND lv_proc_id IS NOT INITIAL.
       DATA: ls_wo_map TYPE zpm_wo_map.
       ls_wo_map-mandt   = sy-mandt.
       ls_wo_map-aufnr   = lv_order_no.
       ls_wo_map-proc_id = lv_proc_id.
       MODIFY zpm_wo_map FROM ls_wo_map.
     ENDIF.

    IF lv_order_type = 'Z002'.
      DATA: lv_rec_type   TYPE string,
            lv_rec_config TYPE string.

      lv_rec_type   = request->get_form_field( 'recurrence_type' ).
      lv_rec_config = request->get_form_field( 'recurrence_config' ).

      IF lv_rec_type IS NOT INITIAL AND lv_rec_type <> 'Does not repeat'.
        DATA: ls_wo_rec TYPE zpm_wo_rec.
        ls_wo_rec-mandt        = sy-mandt.
        ls_wo_rec-aufnr        = lv_order_no.
        ls_wo_rec-rec_type     = lv_rec_type.
        ls_wo_rec-rec_config   = lv_rec_config.
        ls_wo_rec-base_mode    = 'COMPLETION'.
        ls_wo_rec-parent_aufnr = ''.
        ls_wo_rec-is_active    = 'X'.
        ls_wo_rec-created_by   = lv_admin_nik.
        ls_wo_rec-created_at   = sy-datum && sy-uzeit.
        INSERT zpm_wo_rec FROM ls_wo_rec.
      ENDIF.
    ENDIF.

    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT' EXPORTING wait = 'X'.

    GET RUN TIME FIELD lv_h4.

    DATA: lv_sub_endpoint TYPE string,
          lv_sub_p256dh   TYPE string,
          lv_sub_auth     TYPE string.

    SELECT SINGLE sub_endpoint sub_p256dh sub_auth
      INTO (lv_sub_endpoint, lv_sub_p256dh, lv_sub_auth)
      FROM zuser_maint
      WHERE nik = lv_mekanik.

    IF sy-subrc = 0 AND lv_sub_endpoint IS NOT INITIAL.
      CALL FUNCTION 'ZFM_SEND_PUSH_NOTIF'
        STARTING NEW TASK 'PUSHNOTIF'
        EXPORTING
          iv_endpoint   = lv_sub_endpoint
          iv_p256dh     = lv_sub_p256dh
          iv_auth       = lv_sub_auth
          iv_order_no   = lv_order_no
          iv_short_text = lv_short_text
          iv_mekanik    = lv_mekanik
        EXCEPTIONS
          system_failure        = 1
          communication_failure = 2
          resource_failure      = 3
          OTHERS                = 4.
    ENDIF.

    GET RUN TIME FIELD lv_h5.

    " === DISINI PESANNYA DIBERSIHKAN ===
    gv_message = |SUCCESS! Work Order #{ lv_order_no } created successfully.|.

  ELSE.
    gv_message = 'FAILED! Please check SAP logs.'.
  ENDIF.

ENDIF.
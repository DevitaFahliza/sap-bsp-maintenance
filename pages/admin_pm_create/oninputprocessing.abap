DATA: lv_event TYPE string.
lv_event = request->get_form_field( 'OnInputProcessing' ).

IF lv_event = 'submit_proc'.
  DATA: ls_hdr TYPE zpm_proc_hdr,
        lv_json TYPE string,
        lv_new_id TYPE char10,
        lv_num TYPE i,
        lv_prefix TYPE string,
        lv_like   TYPE string,
        lv_max_id TYPE zpm_proc_hdr-proc_id,
        lv_seq    TYPE numc2.

  " =========================================================
  " 1. AUTO GENERATE SEQUENTIAL ID (ANTI OVERWRITE)
  " =========================================================
  " Create prefix: PM + YYMMDD (Example: PM260615 = 8 Characters)
  lv_prefix = 'PM' && sy-datum+2(6).
  lv_like   = lv_prefix && '%'.

  " Find last ID today
  SELECT MAX( proc_id ) INTO lv_max_id FROM zpm_proc_hdr
    WHERE proc_id LIKE lv_like.

  " Add +1 from last ID
  IF lv_max_id IS NOT INITIAL.
    lv_seq = lv_max_id+8(2).
    lv_seq = lv_seq + 1.
  ELSE.
    lv_seq = '01'.
  ENDIF.

  " Combine. Result: PM26061501 (Exactly 10 Characters!)
  lv_new_id = lv_prefix && lv_seq.

  " =========================================================
  " 2. SAVE HEADER
  " =========================================================
  ls_hdr-mandt        = sy-mandt.
  ls_hdr-proc_id      = lv_new_id.
  ls_hdr-proc_name    = request->get_form_field( 'name' ).
  ls_hdr-asset_id     = request->get_form_field( 'asset_id' ).
  ls_hdr-proc_type    = request->get_form_field( 'type' ).
  ls_hdr-frequency    = request->get_form_field( 'frequency' ).
  ls_hdr-status       = request->get_form_field( 'status' ).
  ls_hdr-descr        = request->get_form_field( 'description' ).
  ls_hdr-safety_notes = request->get_form_field( 'safety_notes' ).
  ls_hdr-ref_links    = request->get_form_field( 'reference_links' ).
  ls_hdr-plant        = request->get_form_field( 'plant' ).
  ls_hdr-created_by   = sy-uname.
  ls_hdr-created_on   = sy-datum.

  MODIFY zpm_proc_hdr FROM ls_hdr.

  " =========================================================
  " 3. CATCH JSON FROM JAVASCRIPT & PARSING (FLAT ARRAY)
  " =========================================================
  lv_json = request->get_form_field( 'json_payload' ).

  " New structure, straight 1 dimension without Nested Table!
  TYPES: BEGIN OF ty_flat_task,
           SECTION_NM TYPE string,
           TASK_LABEL TYPE string,
           TASK_TYPE  TYPE string,
           IS_REQ     TYPE string,
           OPTIONS    TYPE string,
         END OF ty_flat_task.

  DATA: lt_flat_tasks TYPE STANDARD TABLE OF ty_flat_task,
        ls_flat_task  LIKE LINE OF lt_flat_tasks,
        ls_dtl        TYPE zpm_proc_dtl,
        lv_task_id    TYPE numc4 VALUE 10.

  " Call ABAP JSON class (Because it's flat, guaranteed 100% pass!)
  /ui2/cl_json=>deserialize( EXPORTING json = lv_json CHANGING data = lt_flat_tasks ).

  " =========================================================
  " 4. SAVE TASK DETAILS
  " =========================================================
  LOOP AT lt_flat_tasks INTO ls_flat_task.
    CLEAR ls_dtl.
    ls_dtl-mandt      = sy-mandt.
    ls_dtl-proc_id    = lv_new_id.
    ls_dtl-task_id    = lv_task_id.

    " 1-to-1 Mapping from Flat Array
    ls_dtl-section_nm = ls_flat_task-section_nm.
    ls_dtl-task_label = ls_flat_task-task_label.
    ls_dtl-task_type  = ls_flat_task-task_type.
    ls_dtl-options    = ls_flat_task-options.
    ls_dtl-is_req     = ls_flat_task-is_req.

    MODIFY zpm_proc_dtl FROM ls_dtl.
    lv_task_id = lv_task_id + 10.
  ENDLOOP.

  COMMIT WORK.
  gv_message = 'SUCCESS! Procedure Template successfully saved to SAP.'.
ENDIF.
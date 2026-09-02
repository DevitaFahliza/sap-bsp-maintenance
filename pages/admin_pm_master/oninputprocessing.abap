DATA: lv_event   TYPE string,
      lv_proc_id TYPE zpm_proc_hdr-proc_id.

lv_event   = request->get_form_field( 'OnInputProcessing' ).
lv_proc_id = request->get_form_field( 'delete_proc_id' ).

IF lv_event = 'delete_proc' AND lv_proc_id IS NOT INITIAL.

  " 1. Delete Data from Header Table (ZPM_PROC_HDR)
  DELETE FROM zpm_proc_hdr WHERE proc_id = lv_proc_id.

  " 2. Delete Checklist Data from Detail Table (ZPM_PROC_DTL)
  DELETE FROM zpm_proc_dtl WHERE proc_id = lv_proc_id.

  " 3. Save changes to SAP Database
  COMMIT WORK.

  gv_message = 'SUCCESS! Master Procedure data deleted permanently.'.
ENDIF.
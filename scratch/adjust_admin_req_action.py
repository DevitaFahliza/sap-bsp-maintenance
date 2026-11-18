with open('pages/admin_req_list/oninitialization.abap', 'r', encoding='utf-8') as f:
    content = f.read()

# Replace the IF lv_action = 'get_data' placement
old_section = '''* =================================================================
* INTERCEPTOR AJAX: DATA FETCH
* =================================================================
DATA: lv_action TYPE string.
lv_action = request->get_form_field( 'action' ).

IF lv_action = 'get_data'.
  gv_is_ajax = 'X'.

  DATA: lv_start_val  TYPE string,
        lv_end_val    TYPE string,
        lv_sap_start  TYPE datum,
        lv_sap_end    TYPE datum,
        lv_temp_start TYPE string,
        lv_temp_end   TYPE string,
        lv_start_year TYPE datum.

  lv_start_val = request->get_form_field( 'filter_start' ).
  lv_end_val   = request->get_form_field( 'filter_end' ).'''

new_section = '''* =================================================================
* INTERCEPTOR AJAX & DATA FETCH
* =================================================================
DATA: lv_action TYPE string.
lv_action = request->get_form_field( 'action' ).

DATA: lv_start_val  TYPE string,
      lv_end_val    TYPE string,
      lv_sap_start  TYPE datum,
      lv_sap_end    TYPE datum,
      lv_temp_start TYPE string,
      lv_temp_end   TYPE string,
      lv_start_year TYPE datum.

lv_start_val = request->get_form_field( 'filter_start' ).
lv_end_val   = request->get_form_field( 'filter_end' ).'''

content = content.replace(old_section, new_section)

# Now after SELECT * FROM viqmel ... ENDIF. insert IF lv_action = 'get_data'.
old_post_query = '''    SELECT * FROM viqmel INTO TABLE gt_qmel UP TO 300 ROWS
      WHERE qmart = 'Z1'
        AND iwerk = lv_active_plant
        AND qmdat >= lv_start_year
      ORDER BY qmnum DESCENDING.
  ENDIF.

  " Collect Keys'''

new_post_query = '''    SELECT * FROM viqmel INTO TABLE gt_qmel UP TO 300 ROWS
      WHERE qmart = 'Z1'
        AND iwerk = lv_active_plant
        AND qmdat >= lv_start_year
      ORDER BY qmnum DESCENDING.
  ENDIF.

IF lv_action = 'get_data'.
  gv_is_ajax = 'X'.

  " Collect Keys'''

content = content.replace(old_post_query, new_post_query)

with open('pages/admin_req_list/oninitialization.abap', 'w', encoding='utf-8') as f:
    f.write(content)

print('Adjusted IF lv_action = get_data placement successfully!')


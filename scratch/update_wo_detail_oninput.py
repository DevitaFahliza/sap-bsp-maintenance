path = 'pages/mekanik_wo_detail/oninputprocessing.abap'
with open(path, 'r', encoding='utf-8') as f:
    c = f.read()

# 1. Chat push
old_chat = """        IF lo_client IS BOUND.
          lo_client->request->set_method( 'POST' ).
          lo_client->request->set_content_type( 'application/json' ).
          lo_client->request->set_cdata( lv_json_payload ).
          lo_client->send( ).
          lo_client->receive( ).
          lo_client->close( ).
        ENDIF."""

new_chat = """        IF lo_client IS BOUND.
          lo_client->request->set_method( 'POST' ).
          lo_client->request->set_content_type( 'application/json' ).
          lo_client->request->set_cdata( lv_json_payload ).
          CALL METHOD lo_client->send EXPORTING timeout = 1 EXCEPTIONS OTHERS = 1.
          lo_client->close( ).
        ENDIF."""

assert old_chat in c, "old_chat not found"
c = c.replace(old_chat, new_chat, 1)

# 2. Handover push
old_handover = """      IF sy-subrc = 0 AND lo_reass_cl IS BOUND.
        lo_reass_cl->request->set_method( 'POST' ).
        lo_reass_cl->request->set_content_type( 'application/json' ).
        lo_reass_cl->request->set_cdata( lv_reass_json ).
        CALL METHOD lo_reass_cl->send EXPORTING timeout = 2 EXCEPTIONS OTHERS = 1.
        IF sy-subrc = 0. CALL METHOD lo_reass_cl->receive EXCEPTIONS OTHERS = 1. ENDIF.
        lo_reass_cl->close( ).
      ENDIF."""

new_handover = """      IF sy-subrc = 0 AND lo_reass_cl IS BOUND.
        lo_reass_cl->request->set_method( 'POST' ).
        lo_reass_cl->request->set_content_type( 'application/json' ).
        lo_reass_cl->request->set_cdata( lv_reass_json ).
        CALL METHOD lo_reass_cl->send EXPORTING timeout = 1 EXCEPTIONS OTHERS = 1.
        lo_reass_cl->close( ).
      ENDIF."""

assert old_handover in c, "old_handover not found"
c = c.replace(old_handover, new_handover, 1)

with open(path, 'w', encoding='utf-8') as f:
    f.write(c)

print("Updated mekanik_wo_detail/oninputprocessing.abap successfully")

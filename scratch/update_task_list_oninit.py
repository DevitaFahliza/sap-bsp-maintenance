path = 'pages/mekanik_task_list/oninitialization.abap'
with open(path, 'r', encoding='utf-8') as f:
    c = f.read()

target = "IF lv_role <> 'MEKANIK' AND lv_role <> 'Mekanik'.\n  navigation->goto_page( 'login.htm' ).\n  RETURN.\nENDIF."
replacement = "IF lv_role <> 'MEKANIK' AND lv_role <> 'Mekanik'.\n  navigation->goto_page( 'login.htm' ).\n  RETURN.\nENDIF.\n\nIF gv_message IS INITIAL.\n  gv_message = request->get_form_field( 'msg' ).\nENDIF."

assert target in c, "Target still not found"
c = c.replace(target, replacement, 1)
with open(path, 'w', encoding='utf-8') as f:
    f.write(c)
print("Updated successfully")

with open('scratch/new_req_create.abap', 'r', encoding='utf-8') as f:
    c = f.read()

# Replace inline IF
c = c.replace("IF lv_active_plant IS INITIAL. lv_active_plant = '1000'. ENDIF.",
              "IF lv_active_plant IS INITIAL.\n      lv_active_plant = '1000'.\n    ENDIF.")

with open('scratch/new_req_create.abap', 'w', encoding='utf-8') as f:
    f.write(c)


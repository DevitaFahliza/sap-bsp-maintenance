with open('pages/admin_req_list/oninitialization.abap', 'r', encoding='utf-8') as f:
    lines = f.readlines()

for i in range(185, 248):
    if i < len(lines):
        print(f"{i+1}: {lines[i]}", end='')


with open('pages/mekanik_task_list/oninitialization.abap', 'r', encoding='utf-8') as f:
    lines = f.readlines()
for i in range(65, 76):
    print(repr(lines[i]))


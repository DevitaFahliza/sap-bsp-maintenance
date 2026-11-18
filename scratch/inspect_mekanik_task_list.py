with open('pages/mekanik_task_list/oninitialization.abap', 'r', encoding='utf-8') as f:
    lines = f.readlines()

for i in range(330, 460):
    if i < len(lines):
        print(f"{i+1}: {lines[i]}", end='')


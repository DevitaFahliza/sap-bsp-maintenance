with open('pages/mekanik_task_list/oninputprocessing.abap', 'r', encoding='utf-8') as f:
    lines = f.readlines()

for i in range(405, 425):
    print(f"{i+1}: {lines[i]}", end='')


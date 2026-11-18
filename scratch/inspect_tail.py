with open('pages/mekanik_task_list/oninputprocessing.abap', 'r', encoding='utf-8') as f:
    lines = f.readlines()

print(f"Total lines: {len(lines)}")
for i in range(len(lines) - 30, len(lines)):
    print(f"{i+1}: {lines[i]}", end='')


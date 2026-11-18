import sys

with open('pages/mekanik_task_list/oninputprocessing.abap', 'r', encoding='utf-8') as f:
    lines = f.readlines()

for i, l in enumerate(lines, 1):
    if 'reassign_task' in l or 'reassign' in l.lower():
        print(f'{i:3d}: {l.strip()[:100]}')


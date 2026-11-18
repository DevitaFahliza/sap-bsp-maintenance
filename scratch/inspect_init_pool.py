import sys

with open('pages/mekanik_task_list/oninitialization.abap', 'r', encoding='utf-8') as f:
    lines = f.readlines()

for i, l in enumerate(lines[240:300], 241):
    sys.stdout.buffer.write(f'{i:3d}: {l.rstrip()}\n'.encode('utf-8'))


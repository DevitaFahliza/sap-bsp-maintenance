import sys

with open('pages/mekanik_wo_detail/oninitialization.abap', 'r', encoding='utf-8') as f:
    lines = f.readlines()

for i, l in enumerate(lines[875:955], 876):
    sys.stdout.buffer.write(f'{i:3d}: {l.rstrip()}\n'.encode('utf-8'))

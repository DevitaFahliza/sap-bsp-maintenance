import sys

with open('pages/mekanik_wo_detail/oninitialization.abap', 'r', encoding='utf-8') as f:
    lines = f.readlines()

for i, l in enumerate(lines[550:750], 551):
    try:
        sys.stdout.buffer.write(f'{i:3d}: {l.rstrip()}\n'.encode('utf-8'))
    except Exception as e:
        print(f'{i}: error printing line')

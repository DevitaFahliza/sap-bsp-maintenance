with open('pages/mekanik_wo_process/layout.htm', 'r', encoding='utf-8') as f:
    lines = f.readlines()

for i in range(50, 160):
    if i < len(lines):
        print(f"{i+1}: {lines[i]}", end='')


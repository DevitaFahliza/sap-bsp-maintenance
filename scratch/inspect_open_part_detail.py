with open('pages/mekanik_wo_process/layout.htm', 'r', encoding='utf-8') as f:
    lines = f.readlines()

for i, line in enumerate(lines, 1):
    if 'function openPartDetail' in line:
        for j in range(i-1, min(i + 70, len(lines))):
            print(f"{j+1}: {lines[j]}", end='')


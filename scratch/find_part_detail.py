with open('pages/mekanik_wo_process/layout.htm', 'r', encoding='utf-8') as f:
    lines = f.readlines()

for i, line in enumerate(lines, 1):
    if 'partDetailModal' in line:
        print(f"Line {i}: {line.strip()}")
        for j in range(max(0, i-5), min(len(lines), i+25)):
            print(f"   {j+1}: {lines[j].strip()}")


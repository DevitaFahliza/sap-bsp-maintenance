with open('pages/mekanik_wo_detail/oninitialization.abap', 'r', encoding='utf-8') as f:
    lines = f.readlines()

for idx in range(778, 825):
    line = lines[idx]
    print(f"{idx+1}: {line.strip()}")


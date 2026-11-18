with open('pages/mekanik_wo_detail/oninitialization.abap', 'r', encoding='utf-8') as f:
    lines = f.readlines()

for i in range(519, 560):
    print(f"{i+1}: {lines[i].strip()}")


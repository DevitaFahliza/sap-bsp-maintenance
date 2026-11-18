with open('pages/mekanik_wo_detail/oninputprocessing.abap', 'r', encoding='utf-8') as f:
    lines = f.readlines()

for i in range(104, 115):
    print(repr(lines[i]))


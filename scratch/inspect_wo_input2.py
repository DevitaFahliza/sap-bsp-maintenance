with open('pages/mekanik_wo_detail/oninputprocessing.abap', 'r', encoding='utf-8') as f:
    lines = f.readlines()
print("Total lines:", len(lines))

for i, line in enumerate(lines, 1):
    if 'lo_reass_cl' in line:
        print(f"Line {i}: {line.strip()}")


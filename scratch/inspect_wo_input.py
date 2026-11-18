with open('pages/mekanik_wo_detail/oninputprocessing.abap', 'r', encoding='utf-8') as f:
    lines = f.readlines()

print("Lines 100-120:")
for i in range(100, 120):
    print(f"{i+1}: {lines[i].strip()}")

print("\nLines 365-385:")
for i in range(365, 385):
    print(f"{i+1}: {lines[i].strip()}")


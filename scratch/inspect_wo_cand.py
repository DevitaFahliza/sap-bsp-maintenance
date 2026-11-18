with open('pages/mekanik_wo_detail/oninitialization.abap', 'r', encoding='utf-8') as f:
    lines = f.readlines()

print("Lines 330-360:")
for i in range(329, 360):
    print(f"{i+1}: {lines[i].strip()}")

print("\nLines 415-440:")
for i in range(414, 440):
    print(f"{i+1}: {lines[i].strip()}")

print("\nLines 470-520:")
for i in range(469, 520):
    print(f"{i+1}: {lines[i].strip()}")


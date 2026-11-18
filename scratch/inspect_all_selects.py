with open('pages/mekanik_task_list/oninputprocessing.abap', 'r', encoding='utf-8') as f:
    lines = f.readlines()

out = []
for idx, line in enumerate(lines, 1):
    if 'SELECT' in line.upper():
        out.append(f"Line {idx}: {line.strip()}")
        for j in range(idx, min(idx + 4, len(lines))):
            out.append(f"   {lines[j].strip()}")

with open('scratch/selects_output.txt', 'w', encoding='utf-8') as f:
    f.write('\n'.join(out))

print("Wrote scratch/selects_output.txt")

with open('pages/mekanik_task_list/oninputprocessing.abap', 'r', encoding='utf-8') as f:
    lines = f.readlines()

out = []
for i in range(195, 230):
    if i < len(lines):
        out.append(f"{i+1}: {lines[i].strip()}")

with open('scratch/claim_mockup_lines.txt', 'w', encoding='utf-8') as f:
    f.write('\n'.join(out))

print("Wrote scratch/claim_mockup_lines.txt")


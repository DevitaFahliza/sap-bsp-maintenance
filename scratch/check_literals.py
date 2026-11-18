import re

with open('pages/mekanik_wo_detail/oninitialization.abap', 'r', encoding='utf-8') as f:
    lines = f.readlines()

for idx, line in enumerate(lines, 1):
    stripped = line.strip()
    if stripped.startswith('*') or stripped.startswith('"'):
        continue
    c_idx = line.find('"')
    if c_idx != -1:
        line = line[:c_idx]
    
    # Check if IF or ENDIF exists inside quotes '...' or |...|
    quotes = re.findall(r"'[^']*'|\|[^|]*\|", line)
    for q in quotes:
        if re.search(r'\b(IF|ENDIF)\b', q, re.IGNORECASE):
            print(f"Line {idx} has keyword inside literal: {q}")


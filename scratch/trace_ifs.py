with open('pages/mekanik_wo_detail/oninitialization.abap', 'r', encoding='utf-8') as f:
    lines = f.readlines()

for idx, line in enumerate(lines, 1):
    stripped = line.strip()
    if stripped.startswith('*') or stripped.startswith('"'):
        continue
    c_idx = line.find('"')
    if c_idx != -1:
        line = line[:c_idx]
    
    # check for IF / ENDIF
    # ABAP statement can be on multiple lines or single line
    tokens = [t.rstrip('.') for t in line.upper().split()]
    for t in tokens:
        if t == 'IF':
            print(f'PUSH line {idx}: {stripped}')
        elif t == 'ENDIF':
            print(f'POP line {idx}: {stripped}')

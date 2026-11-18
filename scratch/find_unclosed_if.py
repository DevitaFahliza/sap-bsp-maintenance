with open('pages/mekanik_wo_detail/oninitialization.abap', 'r', encoding='utf-8') as f:
    lines = f.readlines()

stack = []
for idx, line in enumerate(lines, 1):
    stripped = line.strip()
    if stripped.startswith('*') or stripped.startswith('"'):
        continue
    c_idx = line.find('"')
    if c_idx != -1:
        line = line[:c_idx]
    tokens = line.upper().split()
    for t in tokens:
        t_clean = t.rstrip('.')
        if t_clean == 'IF':
            stack.append((idx, stripped))
        elif t_clean == 'ENDIF':
            if stack:
                stack.pop()
            else:
                print(f'Unmatched ENDIF at line {idx}: {stripped}')

print('Unclosed IFs remaining:', len(stack))
for lnum, ltext in stack:
    print(f'Line {lnum}: {ltext}')


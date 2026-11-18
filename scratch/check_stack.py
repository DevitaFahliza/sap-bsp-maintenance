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
    tokens = [t.rstrip('.') for t in line.upper().split()]
    for t in tokens:
        if t == 'IF':
            stack.append((idx, stripped))
        elif t == 'ENDIF':
            if stack:
                stack.pop()

print("Stack length:", len(stack))
for item in stack:
    print(item)


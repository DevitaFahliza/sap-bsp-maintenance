with open('pages/mekanik_wo_detail/oninitialization.abap', 'r', encoding='utf-8') as f:
    lines = f.readlines()

stack = []
for idx in range(770, 860):
    line = lines[idx]
    stripped = line.strip()
    if stripped.startswith('*') or stripped.startswith('"'):
        continue
    c_idx = line.find('"')
    if c_idx != -1:
        line = line[:c_idx]
    tokens = [t.rstrip('.') for t in line.upper().split()]
    for t in tokens:
        if t == 'IF':
            stack.append((idx + 1, stripped))
            print(f"[{idx+1}] PUSH (depth={len(stack)}): {stripped}")
        elif t == 'ENDIF':
            if stack:
                popped = stack.pop()
                print(f"[{idx+1}] POP (depth={len(stack)}): closed line {popped[0]}")
            else:
                print(f"[{idx+1}] EXTRA POP")


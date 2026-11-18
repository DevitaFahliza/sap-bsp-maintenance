with open('scratch/new_req_create.abap', 'r', encoding='utf-8') as f:
    lines = f.readlines()

stack = []
for i, l in enumerate(lines, 1):
    w = l.strip().split()
    if not w: continue
    first = w[0]
    if first == 'IF':
        stack.append((i, l.strip()))
    elif first == 'ENDIF.':
        if stack:
            popped = stack.pop()
            print(f'Line {i:3d} ENDIF closes Line {popped[0]:3d}: {popped[1][:40]}')
        else:
            print(f'Line {i:3d}: UNMATCHED ENDIF!')


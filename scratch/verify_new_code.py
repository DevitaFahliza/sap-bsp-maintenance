with open('scratch/new_req_create.abap', 'r', encoding='utf-8') as f:
    lines = f.readlines()

long_lines = []
for i, l in enumerate(lines, 1):
    stripped_len = len(l.rstrip('\r\n'))
    if stripped_len > 150:
        long_lines.append((i, stripped_len, l.strip()[:60]))

print(f'Total lines: {len(lines)}')
print(f'Lines > 150 chars: {len(long_lines)}')
for item in long_lines:
    print(f'  Line {item[0]}: length {item[1]} -> {item[2]}')

# Check IF/ENDIF balance
stack = []
for i, l in enumerate(lines, 1):
    w = l.strip().split()
    if not w: continue
    first = w[0]
    if first == 'IF':
        stack.append((i, l.strip()[:60]))
    elif first == 'ENDIF.':
        if stack:
            stack.pop()
        else:
            print(f'Line {i}: UNMATCHED ENDIF!')

print(f'Unclosed IFs remaining: {len(stack)}')
for item in stack:
    print(f'  Unclosed IF at line {item[0]}: {item[1]}')


import re

def clean_abap_comments(line):
    # Remove single line comment starting with *
    if line.strip().startswith('*'):
        return ''
    
    # We must only treat '"' as comment if it's NOT inside '...' or |...|
    in_single = False
    in_pipe = False
    for i, ch in enumerate(line):
        if ch == "'" and not in_pipe:
            in_single = not in_single
        elif ch == "|" and not in_single:
            in_pipe = not in_pipe
        elif ch == '"' and not in_single and not in_pipe:
            return line[:i]
    return line

with open('pages/mekanik_wo_detail/oninitialization.abap', 'r', encoding='utf-8') as f:
    lines = f.readlines()

stack = []
for idx, line in enumerate(lines, 1):
    cleaned = clean_abap_comments(line)
    tokens = [t.rstrip('.') for t in cleaned.upper().split()]
    for t in tokens:
        if t == 'IF':
            stack.append((idx, line.strip()))
        elif t == 'ENDIF':
            if stack:
                stack.pop()
            else:
                print(f"Unmatched ENDIF at line {idx}: {line.strip()}")

print("Real unclosed IFs in mekanik_wo_detail/oninitialization.abap:", len(stack))
for item in stack:
    print(f"Line {item[0]}: {item[1]}")


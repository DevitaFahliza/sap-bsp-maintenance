import sys
import re

def clean_abap_comments(line):
    if line.strip().startswith('*'):
        return ''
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

def check_abap_file(path):
    with open(path, 'r', encoding='utf-8') as f:
        lines = f.readlines()
    
    stack = []
    long_lines = []
    for idx, line in enumerate(lines, 1):
        if len(line.rstrip('\r\n')) > 150:
            long_lines.append((idx, len(line.rstrip('\r\n'))))
        cleaned = clean_abap_comments(line)
        tokens = [t.rstrip('.') for t in cleaned.upper().split()]
        for t in tokens:
            if t == 'IF':
                stack.append((idx, line.strip()))
            elif t == 'ENDIF':
                if stack:
                    stack.pop()
                else:
                    print(f'{path}: UNMATCHED ENDIF at line {idx}')
    
    print(f'{path}: unclosed IFs = {len(stack)}, lines > 150 chars = {len(long_lines)}')
    if stack:
        for s in stack:
            print(f'   Unclosed IF line {s[0]}: {s[1]}')
    if long_lines:
        for l in long_lines[:5]:
            print(f'   Long line {l[0]}: {l[1]} chars')

files = sys.argv[1:] if len(sys.argv) > 1 else [
    'pages/api_save_sub/oninitialization.abap',
    'pages/req_create/oninputprocessing.abap',
    'pages/mekanik_task_list/oninitialization.abap',
    'pages/mekanik_task_list/oninputprocessing.abap',
    'pages/mekanik_wo_detail/oninitialization.abap',
    'pages/mekanik_wo_detail/oninputprocessing.abap',
]

for p in files:
    check_abap_file(p)

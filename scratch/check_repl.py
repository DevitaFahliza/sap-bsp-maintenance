import sys

with open('scratch/update_viewer.py', 'r', encoding='utf-8') as f:
    lines = f.readlines()

in_repl = False
for idx, l in enumerate(lines, 1):
    if 'repl' in l and '\"\"\"' in l:
        in_repl = not in_repl
        continue
    if in_repl:
        # strip newline
        clean_l = l.rstrip('\r\n')
        if len(clean_l) > 120:
            print(f"Line {idx} exceeds 120 chars ({len(clean_l)}): {clean_l}")


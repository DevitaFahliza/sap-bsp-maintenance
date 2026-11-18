with open('pages/viewer/layout.htm', 'r', encoding='utf-8') as f:
    lines = f.readlines()

# Extract script lines between 8317 and 10662
script_lines = lines[8317:10661]

# Let's see what BSP tags exist in this script block
import re

for i, l in enumerate(script_lines):
    line_num = 8318 + i
    if '<%' in l:
        print(f"Line {line_num}: {l.strip()}")


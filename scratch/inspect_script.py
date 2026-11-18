with open('pages/viewer/layout.htm', 'r', encoding='utf-8') as f:
    lines = f.readlines()

script_lines = lines[8316:10662]
print(f"Total lines in script: {len(script_lines)}")

# Let's inspect line by line for any non-ascii, invalid characters, or unterminated strings
import re
for idx, line in enumerate(script_lines, 8317):
    # Check for unescaped characters, weird backticks, unicode quotes, etc.
    if '\u2018' in line or '\u2019' in line or '\u201c' in line or '\u201d' in line:
        print(f"Smart quote at line {idx}: {line.strip()}")
    if '\xa0' in line: # non-breaking space
        print(f"NBSP at line {idx}: {line.strip()}")
    # Check for BSP tag expressions that might have newline or broken syntax
    if '<%' in line and '%>' not in line:
        print(f"Multi-line BSP tag start at line {idx}: {line.strip()}")
    if '%>' in line and '<%' not in line:
        print(f"Multi-line BSP tag end at line {idx}: {line.strip()}")


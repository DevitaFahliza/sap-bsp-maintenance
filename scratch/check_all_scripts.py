import re
import subprocess

with open('pages/viewer/layout.htm', 'r', encoding='utf-8') as f:
    content = f.read()

# Find all <script>...</script> tags
pattern = re.compile(r'<script\b[^>]*>(.*?)</script>', re.DOTALL | re.IGNORECASE)

blocks = []
for idx, match in enumerate(pattern.finditer(content)):
    start_pos = match.start()
    line_no = content[:start_pos].count('\n') + 1
    script_text = match.group(1)
    # Check if src is present in script tag
    tag_header = content[start_pos:content.find('>', start_pos)+1]
    if 'src=' in tag_header:
        continue
    blocks.append((idx + 1, line_no, script_text))

print(f"Found {len(blocks)} inline script blocks.")

for blk_idx, line_no, code in blocks:
    # Replace BSP expressions in code:
    # <%= ... %> -> "dummy"
    # <% IF ... %> ... <% ENDIF. %> -> remove BSP directives
    # Let's replace BSP control directives with comments
    sanitized = re.sub(r'<%--.*?--%>', '', code, flags=re.DOTALL)
    sanitized = re.sub(r'<%[=!]?(.*?)%>', r'/* BSP: \1 */', sanitized)
    
    filename = f'scratch/script_block_{blk_idx}_line_{line_no}.js'
    with open(filename, 'w', encoding='utf-8') as sf:
        sf.write(sanitized)
    
    # Run node --check
    res = subprocess.run(['node', '--check', filename], capture_output=True, text=True)
    if res.returncode != 0:
        print(f"FAILED Block {blk_idx} (line {line_no}):")
        print(res.stderr[:500])
    else:
        print(f"PASSED Block {blk_idx} (line {line_no})")


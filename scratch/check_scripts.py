import re
import subprocess

with open('pages/viewer/layout.htm', 'r', encoding='utf-8') as f:
    text = f.read()

# Let's find confirmLogout in layout.htm
pos = text.find('confirmLogout')
print(f"confirmLogout occurrences: {text.count('confirmLogout')}")

# Find where confirmLogout is defined
matches = [m.start() for m in re.finditer(r'function\s+confirmLogout', text)]
print(f"confirmLogout definitions: {matches}")
for m in matches:
    # find line number
    line_no = text[:m].count('\n') + 1
    print(f"Defined around line: {line_no}")

# Find script containing confirmLogout
scripts = list(re.finditer(r'<script\b[^>]*>(.*?)</script>', text, re.DOTALL))
print(f"Found {len(scripts)} scripts")

for i, m in enumerate(scripts):
    s = m.group(1)
    script_start_line = text[:m.start()].count('\n') + 1
    script_end_line = text[:m.end()].count('\n') + 1
    
    # Check if confirmLogout is in this script
    has_cl = 'confirmLogout' in s
    
    # Clean ABAP tags:
    clean_s = re.sub(r'<%--.*?--%>', '', s, flags=re.DOTALL)
    clean_s = re.sub(r'<%=.*?%>', '""', clean_s)
    clean_s = re.sub(r'<%.*?%>', '', clean_s)
    
    with open(f'scratch/script_{i}.js', 'w', encoding='utf-8') as sf:
        sf.write(clean_s)
        
    res = subprocess.run(['node', '--check', f'scratch/script_{i}.js'], capture_output=True, text=True)
    if res.returncode != 0:
        print(f"Script {i} (lines {script_start_line}-{script_end_line}, has_cl={has_cl}) ERROR:")
        print(res.stderr[:500])
    else:
        print(f"Script {i} (lines {script_start_line}-{script_end_line}, has_cl={has_cl}) OK")


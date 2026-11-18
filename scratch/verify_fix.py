import subprocess

with open('scratch/script_block_14_line_8317.js', 'r', encoding='utf-8') as f:
    text = f.read()

# Fix the broken line
old_str = "title: 'Expor\n                              ' data Work Order"
new_str = "title: 'Export Berhasil!',\n                        text: 'Tabel ' + activeTab + ' data Work Order"

if old_str in text:
    print("Found old string!")
else:
    print("Old string not found, let's inspect line 1965-1975")
    lines = text.splitlines()
    for idx in range(1965, 1975):
        print(f"{idx+1}: {repr(lines[idx])}")

fixed = text.replace(old_str, new_str)

with open('scratch/script_block_14_line_8317_fixed.js', 'w', encoding='utf-8') as f:
    f.write(fixed)

res = subprocess.run(['node', '--check', 'scratch/script_block_14_line_8317_fixed.js'], capture_output=True, text=True)
if res.returncode == 0:
    print('ALL PASSED! 0 SYNTAX ERRORS!')
else:
    print('Still error:')
    print(res.stderr)


with open('pages/viewer/layout.htm', 'r', encoding='utf-8') as f:
    lines = f.readlines()

out = []
# Lines 0 to 1062 are kept
out.extend(lines[0:1063])
# Lines 1063 to 2986 are skipped because gv_tab == 'CNC_SUITE'
# Lines 2987 to 8087 are kept!
out.extend(lines[2987:8087])
# Lines 8088 to 8092 are skipped (ELSE branch)
# Lines 8093 to end are kept!
out.extend(lines[8093:])

with open('scratch/exact_browser_lines.txt', 'w', encoding='utf-8') as f:
    for idx, l in enumerate(out, 1):
        f.write(f"{idx}: {l}")

print(f"Total lines: {len(out)}")
print("Line 8225 to 8245 in exact_browser_lines.txt:")
for i in range(8220, min(8245, len(out))):
    print(f"{i+1}: {out[i]}", end='')


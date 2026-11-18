import re

with open('pages/viewer/layout.htm', 'r', encoding='utf-8') as f:
    text = f.read()

# Let's see what is inside <script> tags between lines 8000 and 11000 of layout.htm
lines = text.splitlines()

# Let's simulate the exact BSP removal of other tabs:
# Tab block starts at line 1063: <% IF gv_tab = 'OPERASIONAL' OR gv_tab = 'DASHBOARD' OR gv_tab = 'WORKORDER'. %>
# Tab block ends at line 8092: <% ENDIF. %>
# Between 1063 and 8092, only the branch <% ELSEIF gv_tab = 'CNC_SUITE'. %> (line 2987 to 8087) is kept.

simulated_lines = []
for i in range(1063):
    simulated_lines.append(lines[i])

# append CNC_SUITE branch (lines 2987 to 8087)
for i in range(2987, 8087):
    simulated_lines.append(lines[i])

# append rest of file from 8093 to end
for i in range(8093, len(lines)):
    simulated_lines.append(lines[i])

print(f"Total simulated lines: {len(simulated_lines)}")
print("Line 8220 to 8245 in simulated page:")
for j in range(8220, 8245):
    print(f"{j+1}: {simulated_lines[j]}")


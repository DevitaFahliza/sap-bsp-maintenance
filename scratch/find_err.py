with open('pages/viewer/layout.htm', 'r', encoding='utf-8') as f:
    text = f.read()

# Let's see all lines in layout.htm that contain script starting around 8317
# Let's check Script 13 in scratch/script_13.js where we found:
# D:\BSP PM\Z_MAINT_APP\scratch\script_13.js:1071
# let pmLabels = ""[];
# SyntaxError: Unexpected token ']'


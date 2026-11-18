with open('pages/mekanik_wo_process/layout.htm', 'rb') as f:
    raw = f.read().decode('utf-8')

# 1. Fix unclosed <i>
idx1 = raw.find('edit_placeholder_2')
if idx1 != -1:
    sub = raw[idx1:idx1+200]
    sub_fixed = sub.replace('<i class="fas fa-image text-slate-400 text-2xl mb-1">\r\n', '<i class="fas fa-image text-slate-400 text-2xl mb-1"></i>\r\n')
    sub_fixed = sub_fixed.replace('<i class="fas fa-image text-slate-400 text-2xl mb-1">\n', '<i class="fas fa-image text-slate-400 text-2xl mb-1"></i>\n')
    raw = raw[:idx1] + sub_fixed + raw[idx1+200:]
    print("Fixed unclosed <i>")

# 2. Fix CONVERSION_EXIT_CUNIT_OUTPUT
idx2 = raw.find("CALL FUNCTION 'CONVERSION_EXIT_CUNIT_OUTPUT'")
if idx2 != -1:
    # Find the end of this call
    idx2_end = raw.find("EXCEPTIONS OTHERS = 1.", idx2) + len("EXCEPTIONS OTHERS = 1.")
    # Check if there is trailing newline
    while idx2_end < len(raw) and raw[idx2_end] in '\r\n ':
        idx2_end += 1
        if raw[idx2_end-1] == '\n':
            break
    raw = raw[:idx2] + raw[idx2_end:]
    print("Removed CONVERSION_EXIT_CUNIT_OUTPUT")

with open('pages/mekanik_wo_process/layout.htm', 'wb') as f:
    f.write(raw.replace('\r\n', '\n').replace('\n', '\r\n').encode('utf-8'))

print("Done updating layout.htm")

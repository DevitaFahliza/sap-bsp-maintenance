with open('pages/mekanik_wo_process/oninputprocessing.abap', 'r', encoding='utf-8') as f:
    lines = f.readlines()

for i, line in enumerate(lines, 1):
    if "ELSEIF lv_event = 'request_part'." in line:
        for j in range(i-1, min(i+120, len(lines))):
            print(f"{j+1}: {lines[j]}", end='')
        break


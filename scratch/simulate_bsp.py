with open('pages/viewer/layout.htm', 'r', encoding='utf-8') as f:
    text = f.read()

# Let's write a python script that simulates the exact HTML rendered by layout.htm when:
# gv_tab = 'CNC_SUITE'
# gv_role = 'ADMINISTRATOR'
# lv_disp_plant = '2000'

# We can simulate the BSP IF/ELSE/ENDIF engine accurately line by line or block by block
lines = text.splitlines(keepends=True)

output_lines = []
skip_stack = [False]

i = 0
while i < len(lines):
    line = lines[i]
    stripped = line.strip()

    # Check for BSP control tags
    if stripped.startswith('<% IF ') or stripped.startswith('<%IF '):
        # Evaluate condition
        cond = stripped[stripped.find('IF ') + 3 : stripped.find('. %>')].strip()
        # evaluate for gv_tab='CNC_SUITE', gv_role='ADMINISTRATOR', lv_disp_plant='2000'
        # variables
        gv_tab = 'CNC_SUITE'
        gv_role = 'ADMINISTRATOR'
        lv_disp_plant = '2000'
        gv_message = ''
        gv_pm_overdue_count = 0
        gv_eq_wo_json = '{}'
        gv_wc_scatter_json = ''
        gv_pm_chart_lbl = ''
        gv_pm_chart_dat = ''
        gv_perf_chart_lbl = ''
        gv_perf_chart_dat = ''
        gv_perf_dur_chart_dat = ''
        gv_perf_req_chart_lbl = ''
        gv_perf_req_chart_dat = ''
        gv_perf_wo_json = '{}'
        gv_proc_wo_json = '{}'

        # evaluate cond
        # Simplistic parser:
        res = False
        if "gv_tab = 'CNC_SUITE'" in cond:
            res = True
        elif "gv_role = 'KORLINE'" in cond:
            res = False
        elif "gv_role <> 'KORLINE'" in cond:
            res = True
        elif "gv_role = 'ADMINISTRATOR'" in cond:
            res = True
        elif "lv_disp_plant = '2000'" in cond:
            res = True
        elif "gv_tab = 'OPERASIONAL'" in cond or "gv_tab = 'REQUEST'" in cond or "gv_tab = 'PROCEDURE'" in cond or "gv_tab = 'FINANSIAL'" in cond or "gv_tab = 'RELIABILITY'" in cond or "gv_tab = 'PERFORMANCE'" in cond:
            res = False
        else:
            res = False

        skip_stack.append(not res or skip_stack[-1])
        output_lines.append(f"/* {line.strip()} */\n")
        i += 1
        continue

    elif stripped.startswith('<% ELSEIF ') or stripped.startswith('<%ELSEIF '):
        cond = stripped[stripped.find('ELSEIF ') + 7 : stripped.find('. %>')].strip()
        res = False
        if "gv_tab = 'CNC_SUITE'" in cond:
            res = True
        else:
            res = False
        
        # update top of stack
        skip_stack[-1] = (not res) or skip_stack[-2]
        output_lines.append(f"/* {line.strip()} */\n")
        i += 1
        continue

    elif stripped.startswith('<% ELSE.') or stripped.startswith('<% ELSE ') or stripped.startswith('<%ELSE.'):
        skip_stack[-1] = (not skip_stack[-1]) or skip_stack[-2]
        output_lines.append(f"/* {line.strip()} */\n")
        i += 1
        continue

    elif stripped.startswith('<% ENDIF.') or stripped.startswith('<%ENDIF.'):
        if len(skip_stack) > 1:
            skip_stack.pop()
        output_lines.append(f"/* {line.strip()} */\n")
        i += 1
        continue

    if not skip_stack[-1]:
        # Replace simple <%= %> expressions
        l_out = line
        import re
        l_out = re.sub(r'<%=.*?%>', '""', l_out)
        output_lines.append(l_out)
    else:
        # Don't add skipped lines to browser output (or add empty comment)
        pass

    i += 1

with open('scratch/rendered_page.html', 'w', encoding='utf-8') as f:
    f.writelines(output_lines)

print(f"Total rendered lines: {len(output_lines)}")
if len(output_lines) >= 8233:
    print("Lines around 8233 in rendered output:")
    for j in range(max(0, 8225), min(len(output_lines), 8245)):
        print(f"{j+1}: {output_lines[j]}", end='')

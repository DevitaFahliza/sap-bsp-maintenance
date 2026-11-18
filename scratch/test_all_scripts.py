import re
import subprocess

with open('pages/viewer/layout.htm', 'r', encoding='utf-8') as f:
    text = f.read()

# Let's extract each <script> tag as rendered when gv_tab = 'CNC_SUITE'
# We will replace ABAP variables with realistic defaults:
replacements = {
    r'<\%\s*IF\s+gv_tab\s*=\s*[\'"]CNC_SUITE[\'"]\s+AND\s+gv_eq_wo_json\s+IS\s+NOT\s+INITIAL\.\s*\%>\s*<\%=\s*gv_eq_wo_json\s*\%>\s*<\%\s*ELSE\.\s*\%>\s*null\s*<\%\s*ENDIF\.\s*\%>': '{"machines":[],"techs":[],"stops":[]}',
    r'<\%=\s*lv_disp_plant\s*\%>': '2000',
    r'<\%=\s*gv_tab\s*\%>': 'CNC_SUITE',
    r'<\%=\s*gv_chart_mat\s*\%>': '0',
    r'<\%=\s*gv_chart_jasa\s*\%>': '0',
    r'<\%=\s*gv_wc_scatter_json\s*\%>': '[]',
    r'<\%=\s*gv_pm_chart_lbl\s*\%>': '[]',
    r'<\%=\s*gv_pm_chart_dat\s*\%>': '[]',
    r'<\%=\s*gv_perf_chart_lbl\s*\%>': '[]',
    r'<\%=\s*gv_perf_chart_dat\s*\%>': '[]',
    r'<\%=\s*gv_perf_dur_chart_dat\s*\%>': '[]',
    r'<\%=\s*gv_perf_req_chart_lbl\s*\%>': '[]',
    r'<\%=\s*gv_perf_req_chart_dat\s*\%>': '[]',
    r'<\%=\s*gv_total_wo_created\s*\%>': '0',
    r'<\%=\s*gv_total_wo\s*\%>': '0',
    r'<\%=\s*gv_wc_top_count\s*\%>': '0',
    r'<\%=\s*gv_wc_worst_count\s*\%>': '0',
    r'<\%=\s*gv_perf_wo_json\s*\%>': '{}',
    r'<\%=\s*gv_proc_wo_json\s*\%>': '{}',
    r'<\%=\s*gv_eq_wo_json\s*\%>': '{}',
    r'<\%=\s*gv_wc_risk_crit\s*\%>': '0',
    r'<\%=\s*gv_wc_risk_warn\s*\%>': '0',
    r'<\%=\s*gv_wc_risk_norm\s*\%>': '0',
    r'<\%=\s*gv_wc_risk_good\s*\%>': '0',
    r'<\%=\s*gv_role\s*\%>': 'ADMIN',
    r'<\%=\s*gv_message\s*\%>': '',
    r'<\%=\s*gv_req_log_map\s*\%>': '{}'
}

# Also handle <% IF ... %> ... <% ELSE. %> ... <% ENDIF. %>
cleaned = text
for pattern, repl in replacements.items():
    cleaned = re.sub(pattern, repl, cleaned)

# Now check all script tags in cleaned
scripts = list(re.finditer(r'<script\b[^>]*>(.*?)</script>', cleaned, re.DOTALL))
print(f"Checking {len(scripts)} scripts...")

for idx, m in enumerate(scripts):
    s = m.group(1)
    # clean remaining ABAP tags
    s_clean = re.sub(r'<\%--.*?--\%>', '', s, flags=re.DOTALL)
    # Replace inline <% IF ... %> ... <% ENDIF. %>
    s_clean = re.sub(r'<\%.*?\%>', '', s_clean)
    
    with open(f'scratch/clean_script_{idx}.js', 'w', encoding='utf-8') as sf:
        sf.write(s_clean)
        
    res = subprocess.run(['node', '--check', f'scratch/clean_script_{idx}.js'], capture_output=True, text=True)
    if res.returncode != 0:
        print(f"Script {idx} ERROR:")
        print(res.stderr)
    else:
        print(f"Script {idx} OK ({s_clean.count(chr(10))} lines)")


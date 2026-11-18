with open('pages/mekanik_wo_detail/layout.htm', 'r', encoding='utf-8') as f:
    c = f.read()

import re
m = re.search(r'<form id="handoverForm"[^>]*>[\s\S]*?</form>', c)
if m:
    print(m.group(0)[:400])


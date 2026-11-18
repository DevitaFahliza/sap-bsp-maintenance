with open('pages/mekanik_task_list/layout.htm', 'r', encoding='utf-8') as f:
    c = f.read()

import re
m1 = re.search(r'<form id="handoverForm"[^>]*>[\s\S]*?</form>', c)
if m1:
    print("handoverForm:\n", m1.group(0)[:300])

m2 = re.search(r'function submitHandover\(\) \{[\s\S]*?\}', c)
if m2:
    print("\nsubmitHandover:\n", m2.group(0))


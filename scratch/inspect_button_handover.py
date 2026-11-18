import sys

with open('pages/mekanik_task_list/layout.htm', 'r', encoding='utf-8') as f:
    text = f.read()

idx = text.find("openHandoverModalFromList('`+woNumber+`')")
snippet = text[max(0, idx-400):min(len(text), idx+300)]
sys.stdout.buffer.write(snippet.encode('utf-8'))


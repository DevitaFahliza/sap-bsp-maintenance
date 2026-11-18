import sys

with open('pages/mekanik_task_list/layout.htm', 'r', encoding='utf-8') as f:
    text = f.read()

idx = text.find('handoverModal')
snippet = text[max(0, idx-100):min(len(text), idx+2000)]
sys.stdout.buffer.write(snippet.encode('utf-8'))


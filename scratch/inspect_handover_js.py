import sys

with open('pages/mekanik_task_list/layout.htm', 'r', encoding='utf-8') as f:
    text = f.read()

idx = text.find('closeHandoverModal')
snippet = text[idx:idx+1500]
sys.stdout.buffer.write(snippet.encode('utf-8'))


import sys

with open('pages/mekanik_task_list/layout.htm', 'r', encoding='utf-8') as f:
    text = f.read()

idx = text.find('handoverAufnr')
snippet = text[idx:idx+2500]
sys.stdout.buffer.write(snippet.encode('utf-8'))


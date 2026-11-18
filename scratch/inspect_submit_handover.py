import sys

with open('pages/mekanik_task_list/layout.htm', 'r', encoding='utf-8') as f:
    text = f.read()

idx = text.find('submitHandover')
if idx != -1:
    snippet = text[max(0, idx-200):min(len(text), idx+1500)]
    sys.stdout.buffer.write(snippet.encode('utf-8'))
else:
    print('submitHandover not found!')


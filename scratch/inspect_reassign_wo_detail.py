import sys

with open('pages/mekanik_wo_detail/oninputprocessing.abap', 'r', encoding='utf-8') as f:
    text = f.read()

idx = text.find('reassign_task')
if idx != -1:
    snippet = text[max(0, idx-100):min(len(text), idx+1500)]
    sys.stdout.buffer.write(snippet.encode('utf-8'))
else:
    print('reassign_task not found in mekanik_wo_detail!')


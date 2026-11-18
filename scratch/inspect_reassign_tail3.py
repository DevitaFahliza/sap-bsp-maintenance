import sys

with open('pages/mekanik_wo_detail/oninputprocessing.abap', 'r', encoding='utf-8') as f:
    text = f.read()

idx = text.find('lo_reass_cl->request->set_method')
snippet = text[idx:idx+1000]
sys.stdout.buffer.write(snippet.encode('utf-8'))


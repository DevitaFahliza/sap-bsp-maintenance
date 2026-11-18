import sys

with open('pages/mekanik_wo_detail/oninputprocessing.abap', 'r', encoding='utf-8') as f:
    text = f.read()

idx = text.find('lo_reass_http')
if idx == -1:
    idx = text.find('lo_client')
if idx == -1:
    idx = text.find('cl_http_client')

snippet = text[max(0, idx-100):min(len(text), idx+600)]
sys.stdout.buffer.write(snippet.encode('utf-8'))


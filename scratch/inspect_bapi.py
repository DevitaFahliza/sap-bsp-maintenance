import sys

with open('pages/mekanik_wo_detail/oninputprocessing.abap', 'r', encoding='utf-8') as f:
    text = f.read()

idx = text.find('BAPI_ALM_ORDER_MAINTAIN')
snippet = text[max(0, idx-600):min(len(text), idx+600)]
sys.stdout.buffer.write(snippet.encode('utf-8'))


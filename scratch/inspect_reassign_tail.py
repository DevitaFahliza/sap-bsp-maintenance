import sys

with open('pages/mekanik_wo_detail/oninputprocessing.abap', 'r', encoding='utf-8') as f:
    text = f.read()

idx = text.find('lv_aufnr_conv = gv_aufnr')
snippet = text[idx:idx+2000]
sys.stdout.buffer.write(snippet.encode('utf-8'))


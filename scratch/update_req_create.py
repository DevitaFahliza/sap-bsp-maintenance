with open('pages/req_create/oninputprocessing.abap', 'r', encoding='utf-8') as f:
    text = f.read()

text = text.replace('AND sub_endpoint IS NOT INITIAL.', 'AND sub_endpoint <> space.')

with open('pages/req_create/oninputprocessing.abap', 'w', encoding='utf-8') as f:
    f.write(text)

print('Updated req_create/oninputprocessing.abap successfully!')


with open('pages/mekanik_wo_detail/layout.htm', 'r', encoding='utf-8') as f:
    c = f.read()

idx = c.find('function submitHandover()')
print(repr(c[idx+1600:idx+2000]))


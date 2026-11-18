with open('pages/mekanik_task_list/layout.htm', 'r', encoding='utf-8') as f:
    c = f.read()

idx = c.find('function submitHandover()')
print(c[idx+800:idx+1500])


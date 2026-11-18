with open('scratch/new_req_create.abap', 'r', encoding='utf-8') as f:
    lines = f.readlines()

for i, l in enumerate(lines[435:], 436):
    print(f'{i:3d}: {l.rstrip()}')


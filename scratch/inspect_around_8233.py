with open('scratch/exact_browser_lines.txt', 'r', encoding='utf-8') as f:
    lines = f.readlines()

for i in range(8210, 8250):
    print(lines[i], end='')


import glob

for p in glob.glob('pages/**/*.abap', recursive=True) + glob.glob('pages/**/*.htm', recursive=True):
    with open(p, 'rb') as f:
        data = f.read()
    c = data.count(b'\r\r\n')
    if c > 0:
        print(f'{p}: has {c} instances of \\r\\r\\n!')


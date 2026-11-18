path = 'pages/mekanik_task_list/oninputprocessing.abap'

with open(path, 'rb') as f:
    raw = f.read()

# Replace \r\r\n with \r\n, and normalize
clean = raw.replace(b'\r\r\n', b'\r\n')
# double check if there are any remaining \r\r\n
while b'\r\r\n' in clean:
    clean = clean.replace(b'\r\r\n', b'\r\n')

with open(path, 'wb') as f:
    f.write(clean)

print("Cleaned newlines. Check:")
print("Count of \\r\\r\\n:", clean.count(b'\r\r\n'))
print("Count of \\r\\n:", clean.count(b'\r\n'))
print("Count of \\n:", clean.count(b'\n'))
print("Total lines:", clean.count(b'\n'))


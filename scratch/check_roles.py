import glob, os, re

roles = set()
for root, dirs, files in os.walk('.'):
    for f in files:
        if f.endswith(('.abap', '.htm')):
            path = os.path.join(root, f)
            with open(path, 'r', encoding='utf-8', errors='ignore') as fl:
                c = fl.read()
                matches = re.findall(r'user_role\s*=\s*[\'\"`](\w+)[\'\"`]', c, re.IGNORECASE)
                roles.update(matches)
print('Roles found in code:', roles)

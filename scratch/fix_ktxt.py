import os
import re

files = [
    'pages/admin_req_list/oninitialization.abap',
    'pages/mekanik_task_list/oninitialization.abap',
    'pages/mekanik_task_list/oninputprocessing.abap',
    'pages/mekanik_wo_detail/oninitialization.abap',
    'pages/req_create/oninputprocessing.abap',
]

for p in files:
    with open(p, 'rb') as f:
        data = f.read()
    
    new_data = re.sub(rb'(?i)TYPE\s+ktxt\b', b'TYPE string', data)
    
    new_data = new_data.replace(b'\r\r\n', b'\r\n')
    while b'\r\r\n' in new_data:
        new_data = new_data.replace(b'\r\r\n', b'\r\n')
    
    with open(p, 'wb') as f:
        f.write(new_data)
    
    c_rrn = new_data.count(b'\r\r\n')
    print(f"Updated {p}: replaced {data.count(b'ktxt')} occurrences, double CRLF count = {c_rrn}")

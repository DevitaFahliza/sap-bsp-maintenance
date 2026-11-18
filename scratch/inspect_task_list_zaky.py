with open('pages/mekanik_task_list/oninitialization.abap', 'r', encoding='utf-8') as f:
    lines = f.readlines()

print("Lines 120-135:")
for i in range(119, 135):
    print(f"{i+1}: {lines[i]}", end='')

print("\nLines 463-500:")
for i in range(462, 500):
    print(f"{i+1}: {lines[i]}", end='')


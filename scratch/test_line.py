line = """IF ls_afru-ltxa1 IS NOT INITIAL. ls_hist-note = |Technician work update: "{ ls_afru-ltxa1 }"|. ELSE. ls_hist-note = 'Technician started repair actions in the field.'. ENDIF."""
tokens = [t.rstrip('.') for t in line.upper().split()]
print("Tokens:", tokens)
for t in tokens:
    if t == 'IF':
        print("Saw IF")
    elif t == 'ENDIF':
        print("Saw ENDIF")


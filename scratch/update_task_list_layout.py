path = 'pages/mekanik_task_list/layout.htm'
with open(path, 'r', encoding='utf-8') as f:
    c = f.read()

# 1. Update form to include nik
form_old = """<form id="handoverForm" method="POST" action="mekanik_task_list.htm" class="p-6">
                    <input type="hidden" name="OnInputProcessing" value="reassign_task">
                    <input type="hidden" name="target_aufnr" id="handoverAufnr" value="">"""

form_new = """<form id="handoverForm" method="POST" action="mekanik_task_list.htm" class="p-6">
                    <input type="hidden" name="OnInputProcessing" value="reassign_task">
                    <input type="hidden" name="target_aufnr" id="handoverAufnr" value="">
                    <input type="hidden" name="nik" value="<%= gv_pernr %>">"""

assert form_old in c, "form_old not found"
c = c.replace(form_old, form_new, 1)

# 2. Update submitHandover loading
swal_old = """                    Swal.fire({
                        title: 'Mengalihkan Work Order...',
                        allowOutsideClick: false,
                        didOpen: function() { Swal.showLoading(); }
                    });
                    $('#handoverForm').submit();"""

swal_new = """                    Swal.fire({
                        title: 'Mengalihkan Work Order...',
                        text: 'Mohon tunggu, sedang memperbarui penugasan SAP...',
                        allowOutsideClick: false,
                        didOpen: function() {
                            Swal.showLoading();
                            setTimeout(function() {
                                Swal.fire({
                                    icon: 'info',
                                    title: 'Sedang Memproses',
                                    text: 'Proses pengalihan sedang berjalan. Jika belum termuat otomatis, silakan refresh.',
                                    confirmButtonText: 'Refresh Halaman',
                                    confirmButtonColor: '#4f46e5'
                                }).then(function() {
                                    window.location.reload();
                                });
                            }, 15000);
                        }
                    });
                    $('#handoverForm').submit();"""

assert swal_old in c, "swal_old not found"
c = c.replace(swal_old, swal_new, 1)

with open(path, 'w', encoding='utf-8') as f:
    f.write(c)

print("Updated mekanik_task_list/layout.htm successfully")


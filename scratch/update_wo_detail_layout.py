path = 'pages/mekanik_wo_detail/layout.htm'
with open(path, 'r', encoding='utf-8') as f:
    c = f.read()

# 1. Update form to include nik
form_old = """<form id="handoverForm" method="POST" action="mekanik_wo_detail.htm" class="p-6">
                <input type="hidden" name="OnInputProcessing" value="reassign_task">
                <input type="hidden" name="aufnr" value="<%= gv_aufnr %>">"""

form_new = """<form id="handoverForm" method="POST" action="mekanik_wo_detail.htm" class="p-6">
                <input type="hidden" name="OnInputProcessing" value="reassign_task">
                <input type="hidden" name="aufnr" value="<%= gv_aufnr %>">
                <input type="hidden" name="nik" value="<%= gv_pernr %>">"""

assert form_old in c, "form_old not found"
c = c.replace(form_old, form_new, 1)

# 2. Update submitHandover loading
swal_old = """                    Swal.fire({
                        title: 'Mengalihkan Work Order...',
                        html: '<p class="text-sm text-slate-500">Memperbarui personil di SAP ALM & mengirim notifikasi ke rekan...</p>',
                        allowOutsideClick: false,
                        didOpen: function() {
                            Swal.showLoading();
                        }
                    });
                    $('#handoverForm').submit();"""

swal_new = """                    Swal.fire({
                        title: 'Mengalihkan Work Order...',
                        html: '<p class="text-sm text-slate-500">Memperbarui personil di SAP ALM & mengirim notifikasi ke rekan...</p>',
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

print("Updated mekanik_wo_detail/layout.htm successfully")


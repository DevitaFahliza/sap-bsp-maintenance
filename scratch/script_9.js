
            document.addEventListener("DOMContentLoaded", function() {
                var msg = '""';
                var isError = msg.includes("FAILED");
                Swal.fire({
                    icon: isError ? 'error' : 'success',
                    title: isError ? 'Processing Failed' : 'Success!',
                    text: msg,
                    confirmButtonColor: '#059669',
                    customClass: { popup: 'rounded-xl text-sm', confirmButton: 'rounded-lg px-4 py-1.5' }
                });
            });
        
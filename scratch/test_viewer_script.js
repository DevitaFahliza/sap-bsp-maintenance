
    // ============================================================
    // PREVENTIVE PROCEDURE MODAL & PDF PRINT LOGIC
    // ============================================================
    window.currentActiveProcWo = null;
    window.currentActiveProcObj = null;

    function getProcedureForWo(aufnr, equnr, invnr, wo_type) {
        if (!window.woProcData) return null;
        const woMap = window.woProcData.wo_map || {};
        const procs = window.woProcData.procedures || {};
        const assetMap = window.woProcData.asset_map || {};

        const rawAufnr = (aufnr || '').toString().trim();
        const cleanAufnr = rawAufnr.replace(/^0+/, '');
        const padAufnr = cleanAufnr ? cleanAufnr.padStart(12, '0') : '';

        // 1. Direct WO mapping
        let mapped = woMap[rawAufnr] || woMap[cleanAufnr] || (padAufnr ? woMap[padAufnr] : null);

        // Fallback scan of woMap keys
        if (!mapped && cleanAufnr) {
            for (let k in woMap) {
                if (k.replace(/^0+/, '') === cleanAufnr) {
                    mapped = woMap[k];
                    break;
                }
            }
        }

        if (mapped && mapped.proc_id) {
            const targetPid = mapped.proc_id.trim();
            // Direct key match
            if (procs[targetPid]) {
                return {
                    proc: procs[targetPid],
                    answers: mapped.answers || {},
                    is_mapped: true
                };
            }
            // Case-insensitive key match
            for (let pk in procs) {
                if (pk.trim().toUpperCase() === targetPid.toUpperCase()) {
                    return {
                        proc: procs[pk],
                        answers: mapped.answers || {},
                        is_mapped: true
                    };
                }
            }
        }

        // IMPORTANT: Asset matching & name matching should ONLY apply to PREVENTIVE Work Orders (Z002)!
        // Breakdown (Z001) or other order types must NEVER auto-bind a preventive procedure template.
        const effectiveType = wo_type || (window.currentSidebarWo ? window.currentSidebarWo.wo_type : '');
        if (effectiveType && effectiveType !== 'Z002') {
            return null;
        }

        // 2. Direct Asset mapping (for Preventive WO only)
        const rawEqunr = (equnr || '').toString().trim();
        const cleanEqunr = rawEqunr.replace(/^0+/, '');
        const cleanInvnr = (invnr || '').toString().trim();

        let pid = assetMap[rawEqunr] || assetMap[cleanEqunr] || assetMap[cleanInvnr];
        if (pid) {
            const targetPid = pid.trim();
            if (procs[targetPid]) {
                return {
                    proc: procs[targetPid],
                    answers: (mapped && mapped.answers) ? mapped.answers : {},
                    is_mapped: false
                };
            }
            for (let pk in procs) {
                if (pk.trim().toUpperCase() === targetPid.toUpperCase()) {
                    return {
                        proc: procs[pk],
                        answers: (mapped && mapped.answers) ? mapped.answers : {},
                        is_mapped: false
                    };
                }
            }
        }

        // 3. Match by name or description if possible (for Preventive WO only)
        const wo = window.currentSidebarWo || {};
        const ktext = (wo.ktext || '').toUpperCase();
        for (let pk in procs) {
            const p = procs[pk];
            const pName = (p.proc_name || '').toUpperCase();
            if (pName && (ktext.includes(pName) || pName.includes(ktext))) {
                if (!pName.includes('COBA') && !pName.includes('TEST')) {
                    return {
                        proc: p,
                        answers: (mapped && mapped.answers) ? mapped.answers : {},
                        is_mapped: false
                    };
                }
            }
        }

        // No match found -> Return null (NEVER fallback to arbitrary procedure)
        return null;
    }

    function openWoProcedureModal(aufnrOverride, procIdOverride) {
        showLoading('Memuat Prosedur PM...', 'Mengambil data checklist & foto...');
        setTimeout(() => {
            const modal = document.getElementById('woProcedureModal');
            const modalCard = document.getElementById('woProcedureModalCard');
            if (!modal) {
                hideLoading();
                return;
            }

            let wo = window.currentSidebarWo || {};
            if (aufnrOverride) {
                wo = { aufnr: aufnrOverride, wo_type: 'Z002' };
            }

            const procs = (window.woProcData && window.woProcData.procedures) ? window.woProcData.procedures : {};
            let selectedProc = null;
            let answers = {};

            if (procIdOverride && procs[procIdOverride]) {
                selectedProc = procs[procIdOverride];
                if (wo.aufnr && window.woProcData.wo_map) {
                    const mapped = window.woProcData.wo_map[wo.aufnr] || window.woProcData.wo_map[wo.aufnr.replace(/^0+/, '')];
                    if (mapped) answers = mapped.answers || {};
                }
            } else {
                const lookup = getProcedureForWo(wo.aufnr, wo.equnr, wo.invnr, wo.wo_type);
                if (lookup) {
                    selectedProc = lookup.proc;
                    answers = lookup.answers || {};
                }
            }

            if (!selectedProc) {
                hideLoading();
                Swal.fire({
                    icon: 'info',
                    title: 'Prosedur Tidak Ditemukan',
                    text: 'Tidak ada template prosedur preventive yang terhubung dengan Work Order ini.',
                    confirmButtonColor: '#3b82f6'
                });
                return;
            }

            window.currentActiveProcWo = wo;
            window.currentActiveProcObj = selectedProc;
            window.currentActiveProcAnswers = answers;

            // Populate header & metadata
            const titleEl = document.getElementById('woProcModalTitle');
            const subtitleEl = document.getElementById('woProcModalSubtitle');
            const woBadgeEl = document.getElementById('woProcModalWoBadge');
            const statusBadgeEl = document.getElementById('woProcModalStatusBadge');

            if (titleEl) {
                titleEl.innerText = selectedProc ? (selectedProc.proc_name || selectedProc.proc_id) : 'Prosedur Preventive Maintenance';
            }
            if (subtitleEl) {
                const fq = (selectedProc && selectedProc.frequency) ? selectedProc.frequency : 'Monthly';
                const pidTxt = selectedProc ? `Kode: ${selectedProc.proc_id} &bull; Frekuensi: ${fq}` : 'Checklist Prosedur';
                subtitleEl.innerHTML = pidTxt;
            }
            if (woBadgeEl) {
                if (wo.aufnr) {
                    woBadgeEl.innerText = `#${wo.aufnr.replace(/^0+/, '')}`;
                    woBadgeEl.style.display = 'inline-block';
                } else {
                    woBadgeEl.style.display = 'none';
                }
            }
            if (statusBadgeEl) {
                if (wo.status) {
                    statusBadgeEl.innerText = wo.status;
                    statusBadgeEl.style.display = 'inline-block';
                } else {
                    statusBadgeEl.style.display = 'none';
                }
            }

            // Summary strip
            const assetTxt = (wo.invnr ? wo.invnr + ' ' : '') + (wo.eqktx && wo.eqktx !== '-' ? wo.eqktx : (selectedProc?.asset_id || '-'));
            document.getElementById('woProcMetaAsset').innerText = assetTxt || '-';
            document.getElementById('woProcMetaTech').innerText = wo.teknisi || '-';
            document.getElementById('woProcMetaTime').innerText = (wo.start_time && wo.start_time !== '-') ? wo.start_time : 'Sesuai Jadwal';

            // Procedure select dropdown - ALWAYS show if procs exist
            const selWrapper = document.getElementById('woProcSelectorWrapper');
            const selEl = document.getElementById('woProcSelect');
            const procKeys = Object.keys(procs);
            if (procKeys.length > 0 && selWrapper && selEl) {
                selWrapper.style.display = 'flex';
                selEl.innerHTML = procKeys.map(k => {
                    const p = procs[k];
                    const sel = (selectedProc && selectedProc.proc_id.toUpperCase() === p.proc_id.toUpperCase()) ? 'selected' : '';
                    return `<option value="${p.proc_id}" ${sel}>${p.proc_id} - ${p.proc_name}</option>`;
                }).join('');
            } else if (selWrapper) {
                selWrapper.style.display = 'none';
            }

            // Render checklist items
            renderWoProcChecklist(selectedProc, answers);

            // Open animation
            modal.classList.remove('hidden');
            modal.classList.add('flex');
            document.body.style.overflow = 'hidden';
            setTimeout(() => {
                modal.classList.remove('opacity-0');
                if (modalCard) {
                    modalCard.classList.remove('scale-95');
                    modalCard.classList.add('scale-100');
                }
                hideLoading();
            }, 30);
        }, 120);
    }

    function changeWoProcedure(newProcId) {
        if (!window.woProcData || !window.woProcData.procedures) return;
        showLoading('Mengubah Template...', 'Memuat checklist...');
        setTimeout(() => {
            const proc = window.woProcData.procedures[newProcId];
            if (proc) {
                window.currentActiveProcObj = proc;
                const wo = window.currentActiveProcWo || {};
                let answers = {};
                if (wo.aufnr && window.woProcData.wo_map) {
                    const mapped = window.woProcData.wo_map[wo.aufnr] || window.woProcData.wo_map[wo.aufnr.replace(/^0+/, '')];
                    if (mapped) answers = mapped.answers || {};
                }
                window.currentActiveProcAnswers = answers;
                renderWoProcChecklist(proc, answers);
                document.getElementById('woProcModalTitle').innerText = proc.proc_name || proc.proc_id;
                document.getElementById('woProcModalSubtitle').innerHTML = `Kode: ${proc.proc_id} &bull; Frekuensi: ${proc.frequency || 'Monthly'}`;
            }
            hideLoading();
        }, 120);
    }

    function renderWoProcChecklist(proc, answers) {
        const container = document.getElementById('woProcChecklistContent');
        const badgeCount = document.getElementById('woProcBadgeCount');
        const metaProgress = document.getElementById('woProcMetaProgress');
        if (!container) return;

        if (!proc || !proc.items || proc.items.length === 0) {
            container.innerHTML = `
                <div class="p-10 text-center text-slate-400 flex flex-col items-center justify-center gap-2">
                    <i class="fas fa-clipboard-list text-3xl text-purple-400 opacity-60"></i>
                    <p class="text-xs font-bold text-slate-600">Belum ada item checklist prosedur yang dikonfigurasi pada master data ini.</p>
                </div>
            `;
            if (badgeCount) badgeCount.innerText = '0 Steps';
            if (metaProgress) metaProgress.innerText = '0 / 0 (0%)';
            return;
        }

        const items = proc.items;
        let totalSteps = items.length;
        let filledSteps = 0;

        // Group by section_nm
        const sections = {};
        items.forEach(itm => {
            const secName = itm.section_nm || 'Langkah Pemeriksaan Umum';
            if (!sections[secName]) sections[secName] = [];
            sections[secName].push(itm);
        });

        let html = '';
        let stepIndex = 1;

        Object.keys(sections).forEach(sec => {
            const secItems = sections[sec];
            html += `
                <div class="bg-white rounded-xl border border-slate-200 overflow-hidden shadow-xs">
                    <div class="px-4 py-2.5 bg-slate-100/80 border-b border-slate-200 flex items-center justify-between">
                        <div class="flex items-center gap-2">
                            <i class="fas fa-layer-group text-purple-600 text-xs"></i>
                            <h4 class="font-extrabold text-slate-800 text-xs uppercase tracking-wide">${sec}</h4>
                        </div>
                        <span class="text-[10px] font-bold text-slate-500 bg-white px-2 py-0.5 rounded-full border border-slate-200 shadow-2xs">${secItems.length} Pengecekan</span>
                    </div>
                    <div class="divide-y divide-slate-100">
            `;

            secItems.forEach(itm => {
                const tid = (itm.task_id || '').toString().trim();
                const cleanTid = tid.replace(/^0+/, '');
                const padTid = cleanTid ? cleanTid.padStart(4, '0') : '';

                // Try all key formats: exact, clean, or padded
                const ansObj = answers[tid] || answers[cleanTid] || (padTid ? answers[padTid] : null) || {};
                const ansVal = (ansObj.answer || '').trim();
                const noteVal = (ansObj.note || '').trim();
                const photoB64 = (ansObj.photo_b64 || '').trim();
                const isFollow = (ansObj.is_followup === 'X' || ansObj.is_followup === '1');

                // Determine photo source if available
                let photoSrc = '';
                if (photoB64 && photoB64.length > 20) {
                    photoSrc = photoB64.startsWith('data:image') ? photoB64 : ('data:image/jpeg;base64,' + photoB64);
                } else if (ansVal && ansVal.length > 100 && !ansVal.includes(' ') && (ansVal.startsWith('data:image') || ansVal.startsWith('/9j/') || ansVal.startsWith('iVBOR'))) {
                    photoSrc = ansVal.startsWith('data:image') ? ansVal : ('data:image/jpeg;base64,' + ansVal);
                }

                const hasPhoto = (photoSrc !== '');
                const hasAnswer = (ansVal !== '' && ansVal !== '-' && ansVal !== 'PHOTO_ATTACHED');
                const hasNote = (noteVal !== '' && noteVal !== '-');
                const isAnswered = hasAnswer || hasNote || hasPhoto || (ansVal === 'PHOTO_ATTACHED');

                if (isAnswered) filledSteps++;

                // Format Answer Pill
                let ansBadge = '';
                if (!isAnswered) {
                    ansBadge = `
                        <div class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-lg border border-dashed border-slate-300 bg-slate-50 text-slate-400 text-[11px] font-bold">
                            <i class="far fa-square"></i> <span>Belum Diisi</span>
                        </div>
                    `;
                } else if (hasPhoto) {
                    ansBadge = `
                        <div class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-lg border border-purple-200 bg-purple-50 hover:bg-purple-100 text-purple-700 text-[11px] font-extrabold shadow-2xs cursor-pointer transition-colors" onclick="const r = this.closest('.proc-checklist-item'); const im = r ? r.querySelector('.proc-photo-thumb') : null; if(im) openImagePreview(im.src);" title="Klik untuk memperbesar foto">
                            <i class="fas fa-camera text-purple-600"></i> <span>Foto Terlampir</span>
                        </div>
                    `;
                } else if (ansVal === 'Pass' || ansVal === 'PASS' || ansVal === 'Yes' || ansVal === 'YES') {
                    ansBadge = `
                        <div class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-lg border border-emerald-200 bg-emerald-50 text-emerald-700 text-[11px] font-extrabold shadow-2xs">
                            <i class="fas fa-check-circle text-emerald-500"></i> <span>${ansVal}</span>
                        </div>
                    `;
                } else if (ansVal === 'Fail' || ansVal === 'FAIL' || ansVal === 'No' || ansVal === 'NO') {
                    ansBadge = `
                        <div class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-lg border border-rose-200 bg-rose-50 text-rose-700 text-[11px] font-extrabold shadow-2xs">
                            <i class="fas fa-times-circle text-rose-500"></i> <span>${ansVal}</span>
                        </div>
                    `;
                } else if (ansVal === 'Flag' || ansVal === 'FLAG' || ansVal === 'Warning') {
                    ansBadge = `
                        <div class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-lg border border-amber-200 bg-amber-50 text-amber-700 text-[11px] font-extrabold shadow-2xs">
                            <i class="fas fa-exclamation-triangle text-amber-500"></i> <span>${ansVal}</span>
                        </div>
                    `;
                } else if (ansVal === 'PHOTO_ATTACHED' || (itm.task_type || '').toLowerCase() === 'picture') {
                    ansBadge = `
                        <div class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-lg border border-purple-200 bg-purple-50 text-purple-700 text-[11px] font-extrabold shadow-2xs cursor-pointer" onclick="const r = this.closest('.proc-checklist-item'); const im = r ? r.querySelector('.proc-photo-thumb') : null; if(im) openImagePreview(im.src);" title="Klik untuk melihat foto">
                            <i class="fas fa-camera text-purple-600"></i> <span>Foto Terlampir</span>
                        </div>
                    `;
                } else if (hasAnswer) {
                    ansBadge = `
                        <div class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-lg border border-blue-200 bg-blue-50 text-blue-700 text-[11px] font-extrabold shadow-2xs">
                            <i class="fas fa-check text-blue-500"></i> <span class="break-words max-w-[140px] truncate">${ansVal}</span>
                        </div>
                    `;
                } else if (hasNote) {
                    ansBadge = `
                        <div class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-lg border border-emerald-200 bg-emerald-50 text-emerald-700 text-[11px] font-extrabold shadow-2xs">
                            <i class="fas fa-check-circle text-emerald-500"></i> <span>Terisi</span>
                        </div>
                    `;
                }

                // Followup alert if abnormal
                let followBadge = '';
                if (isFollow) {
                    followBadge = `
                        <span class="inline-flex items-center gap-1 px-2 py-0.5 rounded text-[9px] font-extrabold uppercase tracking-wide bg-rose-50 text-rose-600 border border-rose-200">
                            <i class="fas fa-flag"></i> Butuh Follow Up
                        </span>
                    `;
                }

                // Type label
                let typeLabel = (itm.task_type || 'check').replace(/_/g, ' ');

                // Clickable photo thumbnail card
                let photoCardHtml = '';
                if (hasPhoto) {
                    photoCardHtml = `
                        <div class="proc-photo-card mt-2 flex flex-col sm:flex-row items-start sm:items-center gap-2 sm:gap-3 bg-purple-50/40 p-2 sm:p-2.5 rounded-xl border border-purple-200/80 shadow-2xs">
                            <div class="relative group cursor-pointer overflow-hidden rounded-lg border border-purple-200 shrink-0 shadow-xs bg-slate-900" onclick="const im = this.querySelector('img'); if(im) openImagePreview(im.src);" title="Klik untuk memperbesar foto">
                                <img src="${photoSrc}" class="proc-photo-thumb h-16 w-20 sm:h-20 sm:w-24 object-cover rounded-lg group-hover:scale-105 transition-transform duration-200" alt="Lampiran Foto" onerror="this.style.display='none'; this.nextElementSibling.style.display='block';">
                                <span style="display:none;" class="text-[9px] text-rose-500 font-bold p-1">Gagal memuat</span>
                                <div class="absolute inset-0 bg-slate-900/40 opacity-0 group-hover:opacity-100 transition-opacity flex items-center justify-center text-white text-xs rounded-lg pointer-events-none">
                                    <i class="fas fa-search-plus text-sm"></i>
                                </div>
                            </div>
                            <div class="min-w-0 flex-1">
                                <div class="flex items-center gap-1.5 text-xs font-bold text-slate-800">
                                    <i class="fas fa-camera text-purple-600"></i>
                                    <span>Lampiran Foto Pengecekan</span>
                                </div>
                                <p class="text-[10px] text-slate-400 mt-0.5">Klik thumbnail untuk melihat resolusi penuh</p>
                                <button type="button" onclick="const r = this.closest('.proc-checklist-item'); const im = r ? r.querySelector('.proc-photo-thumb') : null; if(im) openImagePreview(im.src);" class="mt-1 px-2.5 py-1 rounded-md bg-white hover:bg-purple-100 text-purple-700 text-[10px] font-bold border border-purple-200 transition-all inline-flex items-center gap-1 cursor-pointer shadow-2xs">
                                    <i class="fas fa-expand text-[9px]"></i> Perbesar Foto
                                </button>
                            </div>
                        </div>
                    `;
                } else if (ansVal === 'PHOTO_ATTACHED' || (itm.task_type || '').toLowerCase() === 'picture') {
                    photoCardHtml = `
                        <div class="proc-photo-card mt-2 flex items-center gap-2 sm:gap-3 bg-purple-50/30 p-2 sm:p-2.5 rounded-xl border border-purple-200/60 shadow-2xs">
                            <div class="w-14 h-14 sm:w-18 sm:h-18 rounded-lg bg-purple-100/70 border border-purple-200 flex flex-col items-center justify-center text-purple-600 text-xs shrink-0 font-bold">
                                <i class="fas fa-camera text-lg mb-0.5 text-purple-500"></i>
                                <span class="text-[8px] sm:text-[9px] text-purple-600 font-extrabold">FOTO</span>
                            </div>
                            <div class="min-w-0 flex-1">
                                <div class="flex items-center gap-1.5 text-xs font-bold text-slate-800">
                                    <i class="fas fa-check-circle text-purple-600"></i>
                                    <span>Lampiran Foto Terdata</span>
                                </div>
                                <p class="text-[10px] text-slate-400 mt-0.5">Dokumentasi foto teknisi telah terekam pada Work Order ini</p>
                            </div>
                        </div>
                    `;
                }

                html += `
                    <div class="p-2.5 sm:p-4 hover:bg-slate-50/80 transition-colors proc-checklist-item">
                        <div class="flex flex-col sm:flex-row sm:items-start justify-between gap-2 sm:gap-3">
                            <div class="flex items-start gap-2 sm:gap-3 min-w-0 flex-1">
                                <span class="w-5 h-5 sm:w-6 sm:h-6 rounded-md bg-purple-50 text-purple-700 border border-purple-200 text-[9px] sm:text-[10px] font-black flex items-center justify-center shrink-0 mt-0.5">${stepIndex}</span>
                                <div class="min-w-0 flex-1">
                                    <div class="flex items-center gap-1.5 sm:gap-2 flex-wrap mb-1">
                                        <p class="text-xs sm:text-sm font-bold text-slate-800 leading-snug break-words proc-task-label">${itm.task_label}</p>
                                        <span class="text-[9px] font-bold text-slate-400 uppercase tracking-wide bg-slate-100 px-1.5 py-0.5 rounded border border-slate-200">${typeLabel}</span>
                                        ${followBadge}
                                    </div>
                                    ${itm.options ? `<p class="text-[10px] text-slate-400 font-medium mb-1">Standar / Opsi: <span class="text-slate-600 font-semibold">${itm.options}</span></p>` : ''}
                                    ${photoCardHtml}
                                    ${noteVal ? `
                                        <div class="mt-2 p-2 rounded-lg bg-amber-50/60 border border-amber-200/80 text-[11px] text-amber-900 flex items-start gap-1.5">
                                            <i class="fas fa-comment-dots text-amber-500 mt-0.5 shrink-0"></i>
                                            <div class="min-w-0 flex-1">
                                                <span class="font-bold">Catatan Temuan:</span> <span class="break-words">${noteVal}</span>
                                            </div>
                                        </div>
                                    ` : ''}
                                </div>
                            </div>
                            <div class="flex items-center gap-2 shrink-0 self-start sm:self-center pl-7 sm:pl-0">
                                ${ansBadge}
                            </div>
                        </div>
                    </div>
                `;
                stepIndex++;
            });

            html += `
                    </div>
                </div>
            `;
        });

        container.innerHTML = html;
        if (badgeCount) badgeCount.innerText = `${totalSteps} Steps`;

        const pct = totalSteps > 0 ? Math.round((filledSteps / totalSteps) * 100) : 0;
        if (metaProgress) metaProgress.innerText = `${filledSteps} / ${totalSteps} (${pct}%)`;

        // Prepare print sheet in hidden container
        buildPrintSheet(proc, answers, filledSteps, totalSteps);
    }

    function buildPrintSheet(proc, answers, filledSteps, totalSteps) {
        const sheet = document.getElementById('woProcPrintSheet');
        if (!sheet) return;

        const wo = window.currentActiveProcWo || {};
        const cleanAufnr = (wo.aufnr || '').replace(/^0+/, '');
        const assetName = (wo.invnr ? wo.invnr + ' - ' : '') + (wo.eqktx || proc.asset_id || '-');
        const techName = wo.teknisi || 'Teknisi PM';
        const dateStr = wo.start_time || new Date().toLocaleDateString('id-ID');
        const procTitle = (proc.proc_id || 'PM') + ' - ' + (proc.proc_name || 'PREVENTIVE MAINTENANCE');

        window.currentProcPrintTitle = `WO_${cleanAufnr || 'PM'}_${proc.proc_id || ''}`;

        let rowsHtml = '';
        let num = 1;

        if (proc && proc.items) {
            proc.items.forEach(itm => {
                const tid = (itm.task_id || '').toString().trim();
                const cleanTid = tid.replace(/^0+/, '');
                const padTid = cleanTid ? cleanTid.padStart(4, '0') : '';

                const ansObj = answers[tid] || answers[cleanTid] || (padTid ? answers[padTid] : null) || {};
                const ansVal = (ansObj.answer || '').trim();
                const noteVal = (ansObj.note || '').trim();
                const photoB64 = (ansObj.photo_b64 || '').trim();

                let photoSrc = '';
                if (photoB64 && photoB64.length > 20) {
                    photoSrc = photoB64.startsWith('data:image') ? photoB64 : ('data:image/jpeg;base64,' + photoB64);
                } else if (ansVal && ansVal.length > 100 && !ansVal.includes(' ') && (ansVal.startsWith('data:image') || ansVal.startsWith('/9j/') || ansVal.startsWith('iVBOR'))) {
                    photoSrc = ansVal.startsWith('data:image') ? ansVal : ('data:image/jpeg;base64,' + ansVal);
                }

                let resultDisplay = '';
                if (photoSrc) {
                    resultDisplay = `
                        <div style="text-align:center;">
                            <img src="${photoSrc}" style="max-height:65px; max-width:90px; border-radius:4px; border:1px solid #cbd5e1; display:block; margin:2px auto;" />
                            <span style="font-size:8px; font-weight:bold; color:#1e293b;">[Foto Terlampir]</span>
                        </div>
                    `;
                } else if (ansVal && ansVal !== 'PHOTO_ATTACHED') {
                    resultDisplay = `<b>[✓] ${ansVal}</b>`;
                } else if (noteVal) {
                    resultDisplay = `<b>[✓] Selesai</b>`;
                } else {
                    resultDisplay = `[ &nbsp; ] Pass &nbsp;&nbsp; [ &nbsp; ] Fail`;
                }

                rowsHtml += `
                    <tr>
                        <td style="text-align:center; padding: 6px 4px; border: 1px solid #cbd5e1; font-weight:bold;">${num}</td>
                        <td style="padding: 6px 8px; border: 1px solid #cbd5e1; font-weight:bold; font-size:10px; color:#334155;">${itm.section_nm || '-'}</td>
                        <td style="padding: 6px 8px; border: 1px solid #cbd5e1; font-weight:600; font-size:11px;">
                            ${itm.task_label}
                            ${itm.options ? `<div style="font-size:9px; color:#64748b; font-weight:normal;">Kriteria: ${itm.options}</div>` : ''}
                        </td>
                        <td style="text-align:center; padding: 4px; border: 1px solid #cbd5e1; font-size:10px;">${resultDisplay}</td>
                        <td style="padding: 6px 8px; border: 1px solid #cbd5e1; font-size:10px; color:#475569;">${noteVal || '-'}</td>
                    </tr>
                `;
                num++;
            });
        }

                sheet.innerHTML = `
            <div style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif; color:#0f172a; max-width: 800px; margin: 0 auto; line-height: 1.3;">
                <!-- HEADER DOKUMEN PERUSAHAAN -->
                <table style="width:100%; border-bottom: 2px solid #0f172a; padding-bottom: 8px; margin-bottom: 12px;">
                    <tr>
                        <td style="width:65%; vertical-align:middle;">
                            <div style="font-size: 15px; font-black; font-weight:900; letter-spacing: 0.5px; color:#0f172a;">PT KAYU MEBEL INDONESIA</div>
                            <div style="font-size: 10px; font-weight: bold; color: #475569; text-transform: uppercase; letter-spacing: 1px; margin-top:2px;">PLANT MAINTENANCE DEPARTMENT &bull; SYSTEM PWID</div>
                            <div style="font-size: 13px; font-weight: 800; color: #1e3a8a; margin-top: 4px;">LEMBAR KERJA & CHECKLIST PREVENTIVE MAINTENANCE</div>
                        </td>
                        <td style="width:35%; text-align:right; vertical-align:middle;">
                            <div style="display:inline-block; border: 2px solid #1e3a8a; padding: 6px 12px; border-radius: 6px; text-align:center;">
                                <div style="font-size: 9px; font-weight: bold; color: #64748b; text-transform: uppercase;">No. Work Order</div>
                                <div style="font-size: 14px; font-weight: 900; color: #1e3a8a;">#${cleanAufnr || '-'}</div>
                            </div>
                        </td>
                    </tr>
                </table>

                <!-- TABEL METADATA PELAKSANAAN -->
                <table style="width:100%; border-collapse: collapse; margin-bottom: 14px; font-size: 10px;">
                    <tr>
                        <td style="padding: 4px 6px; border: 1px solid #cbd5e1; background:#f8fafc; font-weight:bold; width:15%;">Nama Prosedur</td>
                        <td style="padding: 4px 6px; border: 1px solid #cbd5e1; font-weight:bold; width:35%; color:#1e293b;">${procTitle}</td>
                        <td style="padding: 4px 6px; border: 1px solid #cbd5e1; background:#f8fafc; font-weight:bold; width:15%;">Tanggal & Waktu</td>
                        <td style="padding: 4px 6px; border: 1px solid #cbd5e1; font-weight:600; width:35%;">${dateStr}</td>
                    </tr>
                    <tr>
                        <td style="padding: 4px 6px; border: 1px solid #cbd5e1; background:#f8fafc; font-weight:bold;">Mesin / Asset</td>
                        <td style="padding: 4px 6px; border: 1px solid #cbd5e1; font-weight:bold; color:#1e293b;">${assetName}</td>
                        <td style="padding: 4px 6px; border: 1px solid #cbd5e1; background:#f8fafc; font-weight:bold;">Teknisi Pelaksana</td>
                        <td style="padding: 4px 6px; border: 1px solid #cbd5e1; font-weight:bold;">${techName}</td>
                    </tr>
                    <tr>
                        <td style="padding: 4px 6px; border: 1px solid #cbd5e1; background:#f8fafc; font-weight:bold;">Status / Progres</td>
                        <td style="padding: 4px 6px; border: 1px solid #cbd5e1; font-weight:bold; color:#1e3a8a;">${wo.status || 'In Progress'} (${filledSteps}/${totalSteps} Selesai)</td>
                        <td style="padding: 4px 6px; border: 1px solid #cbd5e1; background:#f8fafc; font-weight:bold;">Work Center / Plant</td>
                        <td style="padding: 4px 6px; border: 1px solid #cbd5e1; font-weight:600;">${wo.arbpl || '-'} &bull; Plant 1000</td>
                    </tr>
                </table>

                <!-- TABEL RINCIAN CHECKLIST -->
                <table style="width:100%; border-collapse: collapse; margin-bottom: 20px;">
                    <thead>
                        <tr style="background:#0f172a; color:#ffffff; font-size: 10px; text-transform:uppercase; letter-spacing:0.5px;">
                            <th style="padding: 6px 4px; border: 1px solid #0f172a; width: 5%;">No</th>
                            <th style="padding: 6px 6px; border: 1px solid #0f172a; width: 20%; text-align:left;">Bagian Mesin</th>
                            <th style="padding: 6px 8px; border: 1px solid #0f172a; width: 45%; text-align:left;">Uraian Pengecekan / Standar</th>
                            <th style="padding: 6px 6px; border: 1px solid #0f172a; width: 15%; text-align:center;">Hasil Pengecekan</th>
                            <th style="padding: 6px 6px; border: 1px solid #0f172a; width: 15%; text-align:left;">Catatan Lapangan</th>
                        </tr>
                    </thead>
                    <tbody>
                        ${rowsHtml}
                    </tbody>
                </table>



                <div style="margin-top: 10px; font-size: 8px; color: #94a3b8; text-align: right;">
                    Dicetak otomatis dari Sistem SAP BSP Maintenance PWID &bull; ${new Date().toLocaleString('id-ID')}
                </div>
            </div>
        `;
    }

    function printWoProcedurePdf() {
        if (typeof showLoading === 'function') {
            showLoading('Menyiapkan Download PDF...', 'Menyusun dokumen checklist & foto...');
        }
        setTimeout(() => {
            const printContent = document.getElementById('woProcPrintSheet');
            if (!printContent || !printContent.innerHTML.trim()) {
                // If not yet built, build it now
                if (window.currentActiveProcObj) {
                    renderWoProcChecklist(window.currentActiveProcObj, window.currentActiveProcAnswers || {});
                }
            }

            let printFrame = document.getElementById('woProcPrintFrame');
            if (!printFrame) {
                printFrame = document.createElement('iframe');
                printFrame.id = 'woProcPrintFrame';
                printFrame.style.position = 'fixed';
                printFrame.style.right = '0';
                printFrame.style.bottom = '0';
                printFrame.style.width = '0';
                printFrame.style.height = '0';
                printFrame.style.border = '0';
                document.body.appendChild(printFrame);
            }

            const title = window.currentProcPrintTitle || 'Lembar_Kerja_PM';
            const doc = printFrame.contentWindow.document;
            doc.open();
            doc.write(`
                <!DOCTYPE html>
                <html>
                <head>
                    <meta charset="utf-8">
                    <title>${title}</title>
                    <style>
                        @page {
                            size: A4 portrait;
                            margin: 12mm 10mm 12mm 10mm;
                        }
                        * {
                            box-sizing: border-box;
                            -webkit-print-color-adjust: exact !important;
                            print-color-adjust: exact !important;
                        }
                        body {
                            font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif;
                            margin: 0;
                            padding: 0;
                            color: #0f172a;
                            background: #ffffff;
                        }
                        table {
                            page-break-inside: auto;
                        }
                        tr {
                            page-break-inside: avoid;
                            page-break-after: auto;
                        }
                    </style>
                </head>
                <body>
                    ${document.getElementById('woProcPrintSheet').innerHTML}
                </body>
                </html>
            `);
            doc.close();

            setTimeout(() => {
                if (typeof hideLoading === 'function') hideLoading();
                printFrame.contentWindow.focus();
                printFrame.contentWindow.print();
            }, 350);
        }, 120);
    }

    function filterWoProcItems() {
        const query = (document.getElementById('woProcSearchInput')?.value || '').toLowerCase().trim();
        const items = document.querySelectorAll('#woProcChecklistContent .proc-checklist-item');
        let visibleCount = 0;

        items.forEach(el => {
            const text = (el.innerText || '').toLowerCase();
            if (!query || text.includes(query)) {
                el.style.display = '';
                visibleCount++;
            } else {
                el.style.display = 'none';
            }
        });

        const badge = document.getElementById('woProcBadgeCount');
        if (badge) badge.innerText = `${visibleCount} Steps`;
    }

    
    window.openImagePreview = function(src) {
        if (!src) return;
        if (src.length > 50 && !src.startsWith('data:image') && !src.startsWith('http') && !src.startsWith('/')) {
            src = "data:image/jpeg;base64," + src;
        }
        if (typeof showLoading === 'function') {
            showLoading('Membuka Foto...', 'Memuat resolusi penuh...');
        }
        setTimeout(() => {
            const modal = document.getElementById('imagePreviewModal');
            const img = document.getElementById('fullPreviewImage');
            if (modal && img) {
                img.src = src;
                modal.style.display = 'flex';
                modal.classList.remove('hidden');
                document.body.style.overflow = 'hidden';
            }
            if (typeof hideLoading === 'function') hideLoading();
        }, 120);
    };

    window.closeImagePreview = function() {
        const modal = document.getElementById('imagePreviewModal');
        const img = document.getElementById('fullPreviewImage');
        if (modal) {
            modal.style.display = 'none';
            modal.classList.add('hidden');
            document.body.style.overflow = '';
        }
        if (img) {
            setTimeout(() => { img.src = ''; }, 200);
        }
    };

    function closeWoProcedureModal() {
        const modal = document.getElementById('woProcedureModal');
        const modalCard = document.getElementById('woProcedureModalCard');
        if (!modal) return;
        modal.classList.add('opacity-0');
        if (modalCard) {
            modalCard.classList.remove('scale-100');
            modalCard.classList.add('scale-95');
        }
        setTimeout(() => {
            modal.classList.remove('flex');
            modal.classList.add('hidden');
            document.body.style.overflow = '';
        }, 200);
    }

    // ============================================================
    // GLOBAL BUTTON & NAVIGATION LOADING ANIMATION HANDLER
    // (Menampilkan animasi loading konsisten seperti di tab KPI)
    // ============================================================
    document.addEventListener('click', function(e) {
        // 1. Navigation links
        const link = e.target.closest('a');
        if (link && link.href) {
            const href = link.getAttribute('href');
            if (href && !href.startsWith('#') && !href.startsWith('javascript:') && !link.target && !e.ctrlKey && !e.metaKey && !e.shiftKey) {
                const onclickAttr = link.getAttribute('onclick') || '';
                if (!onclickAttr.includes('showLoading')) {
                    if (typeof showLoading === 'function') {
                        showLoading('Memuat Halaman...', 'Menghubungkan ke server SAP...');
                    }
                }
            }
        }

        // 2. Submit buttons
        const submitBtn = e.target.closest('button[type="submit"], input[type="submit"]');
        if (submitBtn) {
            const form = submitBtn.form;
            if (form && !form.target) {
                const onsubmitAttr = (form.getAttribute('onsubmit') || '') + (submitBtn.getAttribute('onclick') || '');
                if (!onsubmitAttr.includes('showLoading') && !onsubmitAttr.includes('handleViewerFilterSubmit')) {
                    if (typeof showLoading === 'function') {
                        showLoading('Menerapkan Filter...', 'Mengambil data dari server SAP...');
                    }
                }
            }
        }
    }, true);

    // ============================================================
    // FITUR EXPORT PDF WORK ORDER (VIEWER & KORLINE)
    // ============================================================
    let woPdfSelectedMonths = 3;
    let woPdfCustomDateActive = false;
    let woPdfSelectedUnits = [];

    function selectWoPdfUnit(val) {
        if (val === 'ALL') {
            woPdfSelectedUnits = [];
            updateWoPdfUnitChipsUI();
        }
    }

    function toggleWoPdfUnit(unitCode) {
        const idx = woPdfSelectedUnits.indexOf(unitCode);
        if (idx !== -1) {
            woPdfSelectedUnits.splice(idx, 1);
        } else {
            woPdfSelectedUnits.push(unitCode);
        }
        updateWoPdfUnitChipsUI();
    }

    function updateWoPdfUnitChipsUI() {
        const btnAll = document.getElementById('woPdfUnitBtn_ALL');
        const countEl = document.getElementById('woPdfSelectedUnitsCount');
        const allChips = document.querySelectorAll('.wo-pdf-unit-chip[data-unit]:not([data-unit="ALL"])');

        if (woPdfSelectedUnits.length === 0) {
            if (btnAll) {
                btnAll.className = 'wo-pdf-unit-chip px-2.5 py-1 rounded-lg border border-indigo-500 bg-indigo-50 text-indigo-700 font-bold text-[10.5px] transition-all cursor-pointer shadow-2xs';
            }
            allChips.forEach(btn => {
                btn.className = 'wo-pdf-unit-chip px-2.5 py-1 rounded-lg border border-slate-200 hover:border-slate-300 font-bold text-[10.5px] text-slate-600 transition-all cursor-pointer bg-white';
            });
            if (countEl) countEl.innerText = 'Semua Unit';
        } else {
            if (btnAll) {
                btnAll.className = 'wo-pdf-unit-chip px-2.5 py-1 rounded-lg border border-slate-200 hover:border-slate-300 font-bold text-[10.5px] text-slate-600 transition-all cursor-pointer bg-white';
            }
            allChips.forEach(btn => {
                const u = btn.getAttribute('data-unit');
                if (woPdfSelectedUnits.includes(u)) {
                    btn.className = 'wo-pdf-unit-chip px-2.5 py-1 rounded-lg border border-indigo-500 bg-indigo-50 text-indigo-700 font-bold text-[10.5px] transition-all cursor-pointer shadow-2xs ring-1 ring-indigo-400';
                } else {
                    btn.className = 'wo-pdf-unit-chip px-2.5 py-1 rounded-lg border border-slate-200 hover:border-slate-300 font-bold text-[10.5px] text-slate-600 transition-all cursor-pointer bg-white';
                }
            });
            if (countEl) {
                const names = woPdfSelectedUnits.map(u => {
                    const b = document.getElementById('woPdfUnitBtn_' + u);
                    return b ? b.innerText.trim() : u;
                });
                countEl.innerText = `${woPdfSelectedUnits.length} Unit: ${names.join(', ')}`;
            }
        }
    }

    function openWoPdfExportModal() {
        const modal = document.getElementById('woPdfExportModal');
        if (!modal) return;
        
        // Default 3 bulan
        setWoPdfMonthsPreset(woPdfSelectedMonths || 3);
        
        modal.classList.remove('hidden');
        modal.classList.add('flex');
        setTimeout(() => {
            modal.classList.remove('opacity-0');
        }, 10);
    }

    function closeWoPdfExportModal() {
        const modal = document.getElementById('woPdfExportModal');
        if (!modal) return;
        modal.classList.add('opacity-0');
        setTimeout(() => {
            modal.classList.add('hidden');
            modal.classList.remove('flex');
        }, 200);
    }

    function setWoPdfMonthsPreset(m) {
        woPdfSelectedMonths = parseInt(m) || 3;
        const monthInput = document.getElementById('woPdfMonthInput');
        if (monthInput) monthInput.value = woPdfSelectedMonths;

        // Update active class on preset buttons
        document.querySelectorAll('.wo-pdf-preset-btn').forEach(btn => {
            const bM = parseInt(btn.getAttribute('data-months'));
            if (bM === woPdfSelectedMonths && !woPdfCustomDateActive) {
                btn.className = 'wo-pdf-preset-btn px-2.5 py-1 rounded-lg border border-blue-500 bg-blue-50 text-blue-700 font-bold text-[10.5px] transition-all cursor-pointer';
            } else {
                btn.className = 'wo-pdf-preset-btn px-2.5 py-1 rounded-lg border border-slate-200 hover:border-slate-300 font-bold text-[10.5px] text-slate-600 transition-all cursor-pointer bg-white';
            }
        });

        // Hide custom date container if switching to preset
        if (woPdfCustomDateActive) {
            toggleWoPdfCustomDate(false);
        }

        recalculateWoPdfDatesFromMonths();
    }

    function stepWoPdfMonths(delta) {
        const monthInput = document.getElementById('woPdfMonthInput');
        if (!monthInput) return;
        let val = parseInt(monthInput.value) || 1;
        val += delta;
        if (val < 1) val = 1;
        if (val > 60) val = 60;
        monthInput.value = val;
        onWoPdfMonthInputChange();
    }

    function onWoPdfMonthInputChange() {
        const monthInput = document.getElementById('woPdfMonthInput');
        if (!monthInput) return;
        let val = parseInt(monthInput.value) || 1;
        if (val < 1) val = 1;
        woPdfSelectedMonths = val;

        // Reset preset highlight
        document.querySelectorAll('.wo-pdf-preset-btn').forEach(btn => {
            const bM = parseInt(btn.getAttribute('data-months'));
            if (bM === val && !woPdfCustomDateActive) {
                btn.className = 'wo-pdf-preset-btn px-2.5 py-1 rounded-lg border border-blue-500 bg-blue-50 text-blue-700 font-bold text-[10.5px] transition-all cursor-pointer';
            } else {
                btn.className = 'wo-pdf-preset-btn px-2.5 py-1 rounded-lg border border-slate-200 hover:border-slate-300 font-bold text-[10.5px] text-slate-600 transition-all cursor-pointer bg-white';
            }
        });

        recalculateWoPdfDatesFromMonths();
    }

    function recalculateWoPdfDatesFromMonths() {
        const endD = new Date();
        const startD = new Date();
        const months = woPdfSelectedMonths || 1;
        startD.setMonth(startD.getMonth() - months);

        const sYear = startD.getFullYear();
        const sMonth = String(startD.getMonth() + 1).padStart(2, '0');
        const sDay = String(startD.getDate()).padStart(2, '0');

        const eYear = endD.getFullYear();
        const eMonth = String(endD.getMonth() + 1).padStart(2, '0');
        const eDay = String(endD.getDate()).padStart(2, '0');

        const startIso = `${sYear}-${sMonth}-${sDay}`;
        const endIso = `${eYear}-${eMonth}-${eDay}`;

        const sInput = document.getElementById('woPdfStartDate');
        const eInput = document.getElementById('woPdfEndDate');
        if (sInput) sInput.value = startIso;
        if (eInput) eInput.value = endIso;

        updateWoPdfDateRangeDisplay(sDay + '/' + sMonth + '/' + sYear, eDay + '/' + eMonth + '/' + eYear, months);
    }

    function toggleWoPdfCustomDate(forceState) {
        const container = document.getElementById('woPdfCustomDateContainer');
        const toggleBtn = document.getElementById('btnWoPdfCustomToggle');
        if (!container) return;

        if (typeof forceState === 'boolean') {
            woPdfCustomDateActive = forceState;
        } else {
            woPdfCustomDateActive = !woPdfCustomDateActive;
        }

        if (woPdfCustomDateActive) {
            container.classList.remove('hidden');
            if (toggleBtn) {
                toggleBtn.className = 'px-2.5 py-1 rounded-lg border border-rose-500 bg-rose-50 text-rose-700 font-bold text-[10.5px] transition-all cursor-pointer';
            }
            // De-highlight presets
            document.querySelectorAll('.wo-pdf-preset-btn').forEach(btn => {
                btn.className = 'wo-pdf-preset-btn px-2.5 py-1 rounded-lg border border-slate-200 hover:border-slate-300 font-bold text-[10.5px] text-slate-600 transition-all cursor-pointer bg-white';
            });
        } else {
            container.classList.add('hidden');
            if (toggleBtn) {
                toggleBtn.className = 'px-2.5 py-1 rounded-lg border border-slate-200 hover:border-slate-300 font-bold text-[10.5px] text-slate-600 transition-all cursor-pointer bg-white';
            }
        }
    }

    function onWoPdfExactDateChange() {
        const sInput = document.getElementById('woPdfStartDate');
        const eInput = document.getElementById('woPdfEndDate');
        if (!sInput || !eInput || !sInput.value || !eInput.value) return;

        const sParts = sInput.value.split('-');
        const eParts = eInput.value.split('-');
        if (sParts.length === 3 && eParts.length === 3) {
            const sDisp = `${sParts[2]}/${sParts[1]}/${sParts[0]}`;
            const eDisp = `${eParts[2]}/${eParts[1]}/${eParts[0]}`;
            const previewEl = document.getElementById('woPdfDateRangePreview');
            if (previewEl) {
                previewEl.textContent = `${sDisp} s/d ${eDisp} (Kustom)`;
            }
        }
    }

    function updateWoPdfDateRangeDisplay(startStr, endStr, months) {
        const previewEl = document.getElementById('woPdfDateRangePreview');
        if (previewEl) {
            previewEl.textContent = `${startStr} s/d ${endStr} (${months} Bulan)`;
        }
    }

    function updateWoPdfTypeSelection() {
        // Visual indicator handled by Tailwind peer-checked
    }

    async function generateAndExportWoPdf(mode) {
        const typeRadio = document.querySelector('input[name="woPdfTypeRadio"]:checked');
        const statusRadio = document.querySelector('input[name="woPdfStatusRadio"]:checked');
        const woType = typeRadio ? typeRadio.value : 'ALL';
        const status = statusRadio ? statusRadio.value : 'ALL';

        const sInput = document.getElementById('woPdfStartDate');
        const eInput = document.getElementById('woPdfEndDate');
        const monthInput = document.getElementById('woPdfMonthInput');

        const startDate = sInput ? sInput.value : '';
        const endDate = eInput ? eInput.value : '';
        const months = monthInput ? parseInt(monthInput.value) || 3 : 3;

        const plant = (typeof getCookie === 'function' ? getCookie('ACTIVE_PLANT') : '') || '2000';

        // Format unit parameter & description
        let unitParam = 'ALL';
        let unitDesc = 'Semua Unit';
        const isKorline = '"BSP_VAR"' === 'KORLINE' || '"BSP_VAR"' === 'Korline';
        if (isKorline) {
            unitParam = 'casegood';
            unitDesc = 'Casegood (Machining)';
        } else if (woPdfSelectedUnits.length > 0) {
            unitParam = woPdfSelectedUnits.join(',');
            const names = woPdfSelectedUnits.map(u => {
                const b = document.getElementById('woPdfUnitBtn_' + u);
                return b ? b.innerText.trim() : u;
            });
            unitDesc = names.join(', ');
        }

        // Close modal first so loading spinner is never overlapped
        closeWoPdfExportModal();

        // Show Loading Swal
        Swal.fire({
            title: 'Menyiapkan Data Work Order...',
            text: 'Mengambil data dari server SAP PM...',
            allowOutsideClick: false,
            didOpen: () => {
                Swal.showLoading();
            }
        });

        try {
            const params = new URLSearchParams({
                action: 'get_wo_pdf_data',
                wo_type: woType,
                status: status,
                unit: unitParam,
                months: months.toString(),
                start_date: startDate,
                end_date: endDate,
                plant: plant
            });

            const res = await fetch(`viewer.htm?${params.toString()}`);
            if (!res.ok) {
                throw new Error(`HTTP Error: ${res.status}`);
            }

            const rawText = await res.text();
            let dataObj;
            try {
                dataObj = JSON.parse(rawText);
            } catch (parseErr) {
                const lastBrace = rawText.lastIndexOf('}');
                if (lastBrace !== -1) {
                    dataObj = JSON.parse(rawText.substring(0, lastBrace + 1));
                } else {
                    throw parseErr;
                }
            }

            if (!dataObj || !dataObj.data || dataObj.data.length === 0) {
                Swal.fire({
                    icon: 'info',
                    title: 'Tidak Ada Data',
                    text: 'Tidak ada Work Order yang ditemukan sesuai filter yang dipilih.',
                    confirmButtonColor: '#e11d48'
                });
                return;
            }

            const rows = dataObj.data;
            const filterMeta = {
                role: dataObj.role || '"BSP_VAR"',
                plant: dataObj.plant || plant,
                type: woType,
                typeDesc: woType === 'Z001' ? 'Breakdown (Z001)' : (woType === 'Z002' ? 'Preventive (Z002)' : 'Semua Tipe'),
                unit: unitParam,
                unitDesc: unitDesc,
                status: status,
                statusDesc: status === 'COMPLETED' ? 'Completed Saja' : (status === 'OUTSTANDING' ? 'Outstanding Saja' : 'Semua Status'),
                startDate: dataObj.start_date || startDate,
                endDate: dataObj.end_date || endDate,
                months: months,
                total: rows.length
            };

            if (mode === 'preview') {
                renderAndPrintWoPdfSheet(rows, filterMeta);
                Swal.close();
            } else {
                // Try jsPDF direct download
                if (window.jspdf && window.jspdf.jsPDF) {
                    renderJsPdfDownload(rows, filterMeta);
                    Swal.fire({
                        icon: 'success',
                        title: 'PDF Berhasil Dibuat!',
                        text: `${rows.length} Work Order berhasil di-export ke file PDF.`,
                        timer: 2200,
                        showConfirmButton: false
                    });
                } else {
                    // Fallback to print preview dialog
                    renderAndPrintWoPdfSheet(rows, filterMeta);
                    Swal.close();
                }
            }
        } catch (err) {
            console.error('Error generating WO PDF:', err);
            Swal.fire({
                icon: 'error',
                title: 'Gagal Membuat PDF',
                text: 'Terjadi kesalahan saat memproses data: ' + err.message,
                confirmButtonColor: '#e11d48'
            });
        }
    }

    function renderJsPdfDownload(rows, meta) {
        const { jsPDF } = window.jspdf;
        const doc = new jsPDF({
            orientation: 'landscape',
            unit: 'mm',
            format: 'a4'
        });

        const pageWidth = doc.internal.pageSize.getWidth();
        const pageHeight = doc.internal.pageSize.getHeight();

        // 1. Header Banner
        doc.setFillColor(30, 41, 59); // slate-800
        doc.rect(0, 0, pageWidth, 24, 'F');

        doc.setTextColor(255, 255, 255);
        doc.setFont('helvetica', 'bold');
        doc.setFontSize(14);
        doc.text('PT. KAYU MEBEL INDONESIA', 14, 10);

        doc.setFontSize(9);
        doc.setFont('helvetica', 'normal');
        doc.setTextColor(203, 213, 225); // slate-300
        doc.text('PWID MAINTENANCE MANAGEMENT SYSTEM (SAP PM BSP)', 14, 15);

        // Right side badge on header
        doc.setFontSize(8.5);
        doc.setTextColor(255, 255, 255);
        const roleLabel = (meta.role === 'KORLINE' || meta.role === 'Korline') ? 
            'KORLINE MACHINING - PLANT 2000' : `VIEWER - PLANT ${meta.plant}`;
        doc.text(roleLabel, pageWidth - 14, 11, { align: 'right' });
        doc.setFontSize(7.5);
        doc.setTextColor(148, 163, 184); // slate-400
        const printDate = new Date().toLocaleString('id-ID');
        doc.text(`Dicetak: ${printDate}`, pageWidth - 14, 16, { align: 'right' });

        // 2. Report Title & Info Boxes
        let currentY = 30;
        doc.setTextColor(15, 23, 42); // slate-900
        doc.setFont('helvetica', 'bold');
        doc.setFontSize(13);
        doc.text('LAPORAN REKAPITULASI WORK ORDER', 14, currentY);

        currentY += 5;
        doc.setFontSize(8.5);
        doc.setFont('helvetica', 'normal');
        doc.setTextColor(71, 85, 105); // slate-600

        // Metadata Chips (Tipe, Unit, Periode, Status & Total)
        const boxWidth = (pageWidth - 28 - 9) / 4;
        const boxes = [
            { label: 'TIPE WORK ORDER', val: meta.typeDesc },
            { label: 'UNIT / AREA', val: meta.unitDesc },
            { label: 'PERIODE LAPORAN', val: `${meta.startDate} s/d ${meta.endDate} (${meta.months} Bln)` },
            { label: 'STATUS & TOTAL', val: `${meta.statusDesc} (${meta.total} WO)` }
        ];

        boxes.forEach((b, idx) => {
            const bx = 14 + (idx * (boxWidth + 3));
            doc.setFillColor(248, 250, 252); // slate-50
            doc.setDrawColor(226, 232, 240); // slate-200
            doc.roundedRect(bx, currentY, boxWidth, 12, 1.5, 1.5, 'FD');

            doc.setFontSize(6.5);
            doc.setFont('helvetica', 'bold');
            doc.setTextColor(100, 116, 139); // slate-500
            doc.text(b.label, bx + 3, currentY + 4);

            doc.setFontSize(8);
            doc.setFont('helvetica', 'bold');
            doc.setTextColor(15, 23, 42);
            doc.text(b.val, bx + 3, currentY + 9);
        });

        currentY += 16;

        // 3. AutoTable Content
        const headers = [
            ['No.', 'No. WO', 'Tipe', 'Unit', 'Deskripsi Pekerjaan / Kerusakan', 'Mesin / Asset', 'Teknisi', 'Tgl Buat', 'Tgl Selesai', 'Status']
        ];

        const bodyData = rows.map((r, i) => {
            const eqText = (r.invnr ? `[${r.invnr}] ` : '') + (r.eqktx || '-');
            const unitText = r.unit || r.unit_name || r.area || '-';
            return [
                (i + 1).toString(),
                `#${r.aufnr}`,
                r.tipe_desc || r.auart,
                unitText,
                r.ktext || '-',
                eqText,
                r.teknisi || '-',
                r.erdat_disp || '-',
                r.idat2_disp || '-',
                r.status_desc || r.status_code
            ];
        });

        doc.autoTable({
            head: headers,
            body: bodyData,
            startY: currentY,
            theme: 'grid',
            headStyles: {
                fillColor: [30, 41, 59], // slate-800
                textColor: [255, 255, 255],
                fontStyle: 'bold',
                fontSize: 8,
                halign: 'center',
                cellPadding: 2
            },
            bodyStyles: {
                fontSize: 7.5,
                textColor: [30, 41, 59],
                cellPadding: 1.8
            },
            alternateRowStyles: {
                fillColor: [248, 250, 252] // slate-50
            },
            columnStyles: {
                0: { cellWidth: 8, halign: 'center' },
                1: { cellWidth: 18, halign: 'center', fontStyle: 'bold' },
                2: { cellWidth: 18, halign: 'center' },
                3: { cellWidth: 20, halign: 'center', fontStyle: 'bold' },
                4: { cellWidth: 'auto' },
                5: { cellWidth: 46 },
                6: { cellWidth: 28 },
                7: { cellWidth: 18, halign: 'center' },
                8: { cellWidth: 18, halign: 'center' },
                9: { cellWidth: 20, halign: 'center', fontStyle: 'bold' }
            },
            didDrawPage: function(data) {
                // Footer
                const str = `Halaman ${doc.internal.getNumberOfPages()}`;
                doc.setFontSize(7.5);
                doc.setFont('helvetica', 'normal');
                doc.setTextColor(148, 163, 184);
                doc.text(str, pageWidth - 14, pageHeight - 8, { align: 'right' });
                doc.text('Dicetak otomatis oleh Sistem Maintenance BSP PT. Kayu Mebel Indonesia', 14, pageHeight - 8);
            }
        });

        // 4. Trigger download
        const dStr = new Date().toISOString().slice(0, 10).replace(/-/g, '');
        const typeSlug = meta.type === 'ALL' ? 'Semua' : (meta.type === 'Z001' ? 'Breakdown' : 'Preventive');
        const roleSlug = (meta.role === 'KORLINE' || meta.role === 'Korline') ? 'Machining' : `Plant${meta.plant}`;
        const fileName = `Laporan_WO_${roleSlug}_${typeSlug}_${meta.months}Bulan_${dStr}.pdf`;
        doc.save(fileName);
    }

    function renderAndPrintWoPdfSheet(rows, meta) {
        let printFrame = document.getElementById('woPdfPrintFrame');
        if (!printFrame) {
            printFrame = document.createElement('iframe');
            printFrame.id = 'woPdfPrintFrame';
            printFrame.style.position = 'fixed';
            printFrame.style.right = '0';
            printFrame.style.bottom = '0';
            printFrame.style.width = '0';
            printFrame.style.height = '0';
            printFrame.style.border = '0';
            document.body.appendChild(printFrame);
        }

        const roleText = (meta.role === 'KORLINE' || meta.role === 'Korline') ?
            'KORLINE MACHINING - PLANT 2000 (14 MESIN)' : `VIEWER - PLANT ${meta.plant}`;
        const printDate = new Date().toLocaleString('id-ID');

        let rowsHtml = '';
        rows.forEach((r, idx) => {
            const zebra = (idx % 2 === 0) ? '#ffffff' : '#f8fafc';
            const eqText = (r.invnr ? `<strong>[${r.invnr}]</strong> ` : '') + (r.eqktx || '-');
            const typeBadgeColor = r.auart === 'Z001' ? '#fee2e2; color:#991b1b;' : (r.auart === 'Z002' ? '#dcfce7; color:#166534;' : '#e0e7ff; color:#3730a3;');
            const statBadgeColor = r.status_code === 'COMPLETED' ? '#dcfce7; color:#166534;' : (r.status_code === 'PROGRESS' ? '#dbeafe; color:#1e40af;' : '#fef3c7; color:#92400e;');

            rowsHtml += `
                <tr style="background-color: ${zebra}; border-bottom: 1px solid #e2e8f0;">
                    <td style="padding: 5px 6px; text-align: center; font-size: 10px;">${idx + 1}</td>
                    <td style="padding: 5px 6px; text-align: center; font-size: 10px; font-weight: bold; color: #1e293b;">#${r.aufnr}</td>
                    <td style="padding: 5px 6px; text-align: center; font-size: 9.5px;">
                        <span style="display:inline-block; padding: 2px 6px; border-radius: 4px; font-weight: bold; background:${typeBadgeColor}">
                            ${r.tipe_desc || r.auart}
                        </span>
                    </td>
                    <td style="padding: 5px 6px; text-align: center; font-size: 9.5px; font-weight: bold; color: #1e293b;">
                        ${r.unit || r.unit_name || r.area || '-'}
                    </td>
                    <td style="padding: 5px 8px; font-size: 10px; color: #1e293b; line-height: 1.3;">${r.ktext || '-'}</td>
                    <td style="padding: 5px 8px; font-size: 10px; color: #334155;">${eqText}</td>
                    <td style="padding: 5px 8px; font-size: 10px; color: #334155;">${r.teknisi || '-'}</td>
                    <td style="padding: 5px 6px; text-align: center; font-size: 9.5px; color: #475569;">${r.erdat_disp || '-'}</td>
                    <td style="padding: 5px 6px; text-align: center; font-size: 9.5px; color: #475569;">${r.idat2_disp || '-'}</td>
                    <td style="padding: 5px 6px; text-align: center; font-size: 9.5px;">
                        <span style="display:inline-block; padding: 2px 6px; border-radius: 4px; font-weight: bold; background:${statBadgeColor}">
                            ${r.status_desc || r.status_code}
                        </span>
                    </td>
                </tr>
            `;
        });

        const htmlDoc = `
            <!DOCTYPE html>
            <html>
            <head>
                <meta charset="utf-8">
                <title>Laporan_Rekap_Work_Order</title>
                <style>
                    @page {
                        size: A4 landscape;
                        margin: 10mm 10mm 12mm 10mm;
                    }
                    * {
                        box-sizing: border-box;
                        -webkit-print-color-adjust: exact !important;
                        print-color-adjust: exact !important;
                    }
                    body {
                        font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif;
                        margin: 0;
                        padding: 0;
                        color: #0f172a;
                        background: #ffffff;
                    }
                    table {
                        width: 100%;
                        border-collapse: collapse;
                        page-break-inside: auto;
                    }
                    tr {
                        page-break-inside: avoid;
                        page-break-after: auto;
                    }
                    thead {
                        display: table-header-group;
                    }
                    tfoot {
                        display: table-footer-group;
                    }
                    .header-box {
                        background: #1e293b;
                        color: #ffffff;
                        padding: 12px 16px;
                        border-radius: 6px;
                        display: flex;
                        justify-content: space-between;
                        align-items: center;
                        margin-bottom: 12px;
                    }
                    .info-grid {
                        display: grid;
                        grid-template-columns: repeat(4, 1fr);
                        gap: 8px;
                        margin-bottom: 12px;
                    }
                    .info-card {
                        background: #f8fafc;
                        border: 1px solid #e2e8f0;
                        padding: 6px 10px;
                        border-radius: 6px;
                    }
                    .info-label {
                        font-size: 8.5px;
                        color: #64748b;
                        font-weight: bold;
                        text-transform: uppercase;
                        margin-bottom: 2px;
                    }
                    .info-val {
                        font-size: 11px;
                        color: #0f172a;
                        font-weight: bold;
                    }
                </style>
            </head>
            <body>
                <div class="header-box">
                    <div>
                        <div style="font-size: 16px; font-weight: 800; letter-spacing: -0.5px;">PT. KAYU MEBEL INDONESIA</div>
                        <div style="font-size: 10px; color: #cbd5e1; margin-top: 2px;">PWID MAINTENANCE MANAGEMENT SYSTEM (SAP PM BSP)</div>
                    </div>
                    <div style="text-align: right;">
                        <div style="font-size: 11px; font-weight: bold; color: #ffffff;">${roleText}</div>
                        <div style="font-size: 9px; color: #94a3b8; margin-top: 2px;">Dicetak: ${printDate}</div>
                    </div>
                </div>

                <div style="margin-bottom: 10px;">
                    <h2 style="margin: 0 0 8px 0; font-size: 14px; font-weight: 800; color: #0f172a; text-transform: uppercase;">
                        LAPORAN REKAPITULASI WORK ORDER
                    </h2>
                    <div class="info-grid">
                        <div class="info-card">
                            <div class="info-label">Tipe Work Order</div>
                            <div class="info-val">${meta.typeDesc}</div>
                        </div>
                        <div class="info-card">
                            <div class="info-label">Unit / Area</div>
                            <div class="info-val">${meta.unitDesc}</div>
                        </div>
                        <div class="info-card">
                            <div class="info-label">Periode Waktu</div>
                            <div class="info-val">${meta.startDate} s/d ${meta.endDate} (${meta.months} Bln)</div>
                        </div>
                        <div class="info-card">
                            <div class="info-label">Status & Total</div>
                            <div class="info-val">${meta.statusDesc} (${meta.total} WO)</div>
                        </div>
                    </div>
                </div>

                <table>
                    <thead>
                        <tr style="background: #1e293b; color: #ffffff;">
                            <th style="padding: 7px 6px; font-size: 10px; font-weight: bold; text-align: center; width: 3%;">No.</th>
                            <th style="padding: 7px 6px; font-size: 10px; font-weight: bold; text-align: center; width: 8%;">No. WO</th>
                            <th style="padding: 7px 6px; font-size: 10px; font-weight: bold; text-align: center; width: 8%;">Tipe</th>
                            <th style="padding: 7px 6px; font-size: 10px; font-weight: bold; text-align: center; width: 8%;">Unit</th>
                            <th style="padding: 7px 8px; font-size: 10px; font-weight: bold; text-align: left;">Deskripsi Pekerjaan / Kerusakan</th>
                            <th style="padding: 7px 8px; font-size: 10px; font-weight: bold; text-align: left; width: 20%;">Mesin / Asset</th>
                            <th style="padding: 7px 8px; font-size: 10px; font-weight: bold; text-align: left; width: 13%;">Teknisi</th>
                            <th style="padding: 7px 6px; font-size: 10px; font-weight: bold; text-align: center; width: 7%;">Tgl Buat</th>
                            <th style="padding: 7px 6px; font-size: 10px; font-weight: bold; text-align: center; width: 7%;">Tgl Selesai</th>
                            <th style="padding: 7px 6px; font-size: 10px; font-weight: bold; text-align: center; width: 9%;">Status</th>
                        </tr>
                    </thead>
                    <tbody>
                        ${rowsHtml}
                    </tbody>
                </table>

                <div style="margin-top: 15px; font-size: 9px; color: #94a3b8; display: flex; justify-content: space-between; border-top: 1px solid #e2e8f0; padding-top: 6px;">
                    <div>Dokumen ini digenerate otomatis oleh Sistem Maintenance BSP PT. Kayu Mebel Indonesia.</div>
                    <div>Halaman Cetak Dokumen Rekapitulasi Work Order</div>
                </div>
            </body>
            </html>
        `;

        const doc = printFrame.contentWindow.document;
        doc.open();
        doc.write(htmlDoc);
        doc.close();

        setTimeout(() => {
            printFrame.contentWindow.focus();
            printFrame.contentWindow.print();
        }, 350);
    }
    

        // Menggunakan Set agar bisa multiselect filter status (COMPARE)
        // activeFilters is now global

        // --- TIME MACHINE -25 MINS ---
        function subtract25Mins(timeStr) {
            if (!timeStr || timeStr === '-' || timeStr.includes('Not yet')) return timeStr;
            return timeStr.replace(/(\d{2}):(\d{2})(:\d{2})?/, function(match, hStr, mStr, sStr) {
                let h = parseInt(hStr, 10);
                let m = parseInt(mStr, 10);
                m -= 25;
                if (m < 0) {
                    m += 60;
                    h -= 1;
                    if (h < 0) h += 24;
                }
                let newH = h.toString().padStart(2, '0');
                let newM = m.toString().padStart(2, '0');
                return newH + ':' + newM + (sStr || '');
            });
        }

        // Apply time fix to all elements with class 'time-adjust'
        function applyTimeAdjustments() {
            $('.time-adjust').each(function() {
                let originalText = $(this).text().trim();
                let adjustedText = subtract25Mins(originalText);
                $(this).text(adjustedText);
            });
            // Update data attributes on cards
            $('.wo-card').each(function() {
                $(this).attr('data-start', subtract25Mins($(this).attr('data-start')));
                $(this).attr('data-end', subtract25Mins($(this).attr('data-end')));
            });
        }
        window.switchOrganization = function(plantId) {
           document.cookie = "ACTIVE_PLANT=" + plantId + "; path=/; max-age=86400";
           showLoading();
           window.location.reload();
       }

        window.updateAreaFilterVisibility = function(plant) {
            const plant1000Areas = ['sawmill', 'paneling', 'WW', 'metal', 'office'];
            const plant2000Areas = ['metal', 'casegood', 'chair', 'finishing', 'packing', 'fwh', 'office'];
            const plant3000Areas = ['metal', 'casegood', 'WW', 'packing', 'fwh', 'office'];
            jQuery('.status-filter-btn').hide();
            if (plant === '1000') {
                jQuery('#btnFilter_ALL').show();
                plant1000Areas.forEach(area => jQuery('#btnFilter_' + area).show());
            } else if (plant === '2000') {
                jQuery('#btnFilter_ALL').show();
                plant2000Areas.forEach(area => jQuery('#btnFilter_' + area).show());
            } else if (plant === '3000') {
                jQuery('#btnFilter_ALL').show();
                plant3000Areas.forEach(area => jQuery('#btnFilter_' + area).show());
            } else {
                jQuery('.status-filter-btn').show();
            }
        }
        function showLoading(title, subtitle) {
            // Close all open dropdowns before showing loading
            document.querySelectorAll('.custom-select-dropdown.open').forEach(dd => dd.classList.remove('open'));
            document.querySelectorAll('[id$="Chevron"]').forEach(c => c.className = 'fas fa-chevron-down text-slate-400 text-[10px]');
            Swal.fire({
                title: title || 'Loading...',
                html: '<span class="text-[11px] text-slate-500 font-medium">' + (subtitle || 'Syncing with PWID Server...') + '</span>',
                allowOutsideClick: false,
                showConfirmButton: false,
                background: '#ffffff',
                customClass: { title: 'text-sm font-extrabold text-slate-800', popup: 'rounded-2xl shadow-2xl p-4 w-68 border border-slate-100' },
                didOpen: () => { Swal.showLoading(); }
            });
            setTimeout(function() {
                hideLoading();
            }, 25000);
        }

        function hideLoading() {
            if (typeof Swal !== 'undefined' && Swal.isVisible()) {
                Swal.close();
            }
        }

        function confirmLogout(event) {
            if (event && event.preventDefault) event.preventDefault();
            function executeLogout() {
                try {
                    var cookiesToPurge = ['PERM_AUTH', 'LOGIN_NIK', 'ACTIVE_PLANT'];
                    var pathsToPurge = ['/', '/sap/bc/bsp/sap/z_maint_app', window.location.pathname, ''];
                    cookiesToPurge.forEach(function(cName) {
                        pathsToPurge.forEach(function(p) {
                            document.cookie = cName + "=; path=" + p + "; max-age=0; expires=Thu, 01 Jan 1970 00:00:00 GMT";
                        });
                        document.cookie = cName + "=; max-age=0; expires=Thu, 01 Jan 1970 00:00:00 GMT";
                    });
                } catch(e){}
                try { localStorage.clear(); } catch(e){}
                try { sessionStorage.clear(); } catch(e){}
                window.location.replace('login.htm?action=logout&_t=' + new Date().getTime());
            }

            if (typeof Swal !== 'undefined') {
                Swal.fire({
                    title: 'Logout',
                    text: 'Are you sure you want to logout?',
                    icon: 'question',
                    showCancelButton: true,
                    confirmButtonColor: '#e11d48',
                    cancelButtonColor: '#94a3b8',
                    confirmButtonText: 'Yes, Logout',
                    cancelButtonText: 'Cancel',
                    reverseButtons: true,
                    customClass: { popup: 'rounded-xl text-sm w-72', confirmButton: 'rounded-md px-4 py-1.5 font-bold', cancelButton: 'rounded-md px-4 py-1.5 font-bold' }
                }).then((result) => {
                    if (result.isConfirmed) {
                        showLoading();
                        executeLogout();
                    }
                });
            } else {
                if (confirm('Are you sure you want to logout?')) {
                    executeLogout();
                }
            }
        }

        // --- SIDEBAR HISTORY GENERATOR ---
        function renderSidebarHistory(status, requester, teknisi, start_time, end_time, wo_type, notif_time) {
            let history = [];
            let safeReq = requester || 'Requester';
            let safeTek = teknisi || 'Technician';
            let safeStart = (start_time && start_time !== '-') ? start_time : 'Just now';
            let safeEnd = (end_time && end_time !== '-') ? end_time : 'Now';
            let safeNotif = (notif_time && notif_time !== '-') ? notif_time : ((start_time && start_time !== '-') ? start_time : 'Initial');

            // "Notification Created" ONLY for Breakdown (Z001) & Relocation (Z004) — NOT for Preventive (Z002)
            // If wo_type unknown, show notif as safe default
            if (!wo_type || wo_type !== 'Z002') {
                history.push({
                    icon: 'fa-bell', icon_class: 'text-purple-500', badge_class: 'bg-purple-50 text-purple-600 border-purple-200',
                    title: 'Notification Created', status: 'Reported', actor: safeReq, time: safeNotif, note: 'Breakdown request has been recorded in the SAP system.'
                });
            }

            if (status !== 'Reported') {
                history.push({
                    icon: 'fa-rocket', icon_class: 'text-blue-500', badge_class: 'bg-blue-50 text-blue-600 border-blue-200',
                    title: 'Work Order Released', status: 'Released', actor: 'Maintenance Admin', time: safeStart, note: 'Work Order has been released and is ready for execution.'
                });
            }

            if (['In Progress', 'On Hold', 'Awaiting TECO', 'Completed', 'TECO'].includes(status)) {
                history.push({
                    icon: 'fa-tools', icon_class: 'text-blue-500', badge_class: 'bg-blue-50 text-blue-600 border-blue-200',
                    title: 'In Progress', status: 'In Progress', actor: safeTek, time: safeStart, note: 'Technician has started repair work in the field.'
                });
            }

            if (status === 'On Hold') {
                history.push({
                    icon: 'fa-pause-circle', icon_class: 'text-rose-500', badge_class: 'bg-rose-50 text-rose-600 border-rose-200',
                    title: 'Job Delayed', status: 'On Hold', actor: safeTek, time: 'Just now', note: 'Work has been temporarily suspended (waiting for parts or other conditions).'
                });
            }

            if (status === 'Awaiting TECO' || status === 'Completed' || status === 'TECO') {
                 history.push({
                    icon: 'fa-flag-checkered', icon_class: 'text-amber-500', badge_class: 'bg-amber-50 text-amber-600 border-amber-200',
                    title: 'Completion Request', status: 'Pending Review', actor: safeTek, time: safeEnd, note: 'Technician has submitted a work order completion request.'
                });
            }

            if (status === 'Completed' || status === 'TECO') {
                history.push({
                    icon: 'fa-check-circle', icon_class: 'text-emerald-500', badge_class: 'bg-emerald-50 text-emerald-600 border-emerald-200',
                    title: 'Job Verified', status: 'Completed', actor: safeReq, time: safeEnd, note: 'Technical Completion (TECO) approved. Work Order officially closed.'
                });
            }

            // Reverse biar yang terbaru di atas
            history.reverse();

            let html = '';
            history.forEach(h => {
                html += `
                <div class="relative">
                    <div class="absolute -left-[45px] bg-white w-8 h-8 rounded-full border border-slate-200 shadow-sm flex items-center justify-center ${h.icon_class}">
                        <i class="fas ${h.icon} text-[13px]"></i>
                    </div>
                    <div class="bg-white border border-slate-200 rounded-xl p-4 sm:p-5 shadow-sm hover:shadow-md transition-shadow relative">
                        <div class="flex flex-wrap items-center justify-between gap-2 mb-3">
                            <div class="flex items-center gap-2.5">
                                <h4 class="font-bold text-slate-800 text-sm">${h.title}</h4>
                                <span class="text-[10px] font-bold px-2.5 py-0.5 rounded uppercase tracking-wide border ${h.badge_class}">${h.status}</span>
                            </div>
                        </div>
                        <p class="text-[13px] text-slate-600 leading-relaxed mb-4 break-words">${h.note}</p>
                        <div class="flex items-center justify-between pt-3 border-t border-slate-100/80">
                            <div class="flex items-center gap-2 text-[11px] text-slate-500 font-bold">
                                <i class="fas fa-user-circle text-slate-300 text-sm"></i> By: <span class="text-slate-700">${h.actor}</span>
                            </div>
                            <span class="text-[11px] font-bold text-slate-400"><i class="far fa-clock mr-1"></i> ${h.time}</span>
                        </div>
                    </div>
                </div>`;
            });
            $('#sb_history_timeline').html(html);
        }

        function openSidebarFromCard(el) {
            const aufnr      = el.dataset.aufnr       || '-';
            const ktext      = el.dataset.ktext       || '-';
            const status     = el.dataset.status      || '-';
            const req        = el.dataset.requester   || '-';
            const tek        = el.dataset.teknisi     || '-';
            const arbpl      = el.dataset.arbpl       || '-';
            const wcDiv      = el.querySelector('.wc-data');
            const wcHtml     = wcDiv ? wcDiv.innerHTML : '<span class="text-slate-400 italic text-xs py-1">No Work Center assigned</span>';
            const start      = el.dataset.start       || '-';
            const end        = el.dataset.end         || '-';
            const dur        = el.dataset.durasi      || '-';
            const durP       = el.dataset.durasiPurch || '-';
            const woType     = el.dataset.woType      || '';
            const equnr      = el.dataset.equnr       || '';
            const eqktx      = el.dataset.eqktx       || '';
            const invnr      = el.dataset.invnr       || '';
            const notifTime  = el.dataset.notifTime   || '';

            openSidebar(aufnr, ktext, status, req, tek, arbpl, wcHtml, start, end, dur, durP, woType, equnr, eqktx, invnr, notifTime);
        }

        function openSidebar(aufnr, ktext, status, requester, teknisi, arbpl, wc_members_html, start_time, end_time, durasi, durasi_purch, wo_type, equnr, eqktx, invnr, notif_time) {
            $('#sb_aufnr').text(aufnr);
            $('#sb_ktext').text(ktext || '-');

            let cleanReq = requester ? requester.replace(/^BPK\s+/i, '').replace(/^BAPAK\s+/i, '') : '-';
            $('#sb_requester').text(cleanReq);

            $('#sb_tek_name').text(teknisi || '-');
            $('#sb_arbpl').text(arbpl || '-');

            if (invnr || (eqktx && eqktx !== '-')) {
                $('#sb_asset_section').show();
                let assetDisplay = (invnr ? invnr : '') + (eqktx && eqktx !== '-' ? ' - ' + eqktx : '');
                $('#sb_asset_val').text(assetDisplay || '-');
            } else {
                $('#sb_asset_section').hide();
            }

            // Show Work Center Crew ONLY for Z004 (Relocation)
            if (wo_type === 'Z004') {
                $('#sb_wc_section').show();
                $('#sb_wc_crew').html(wc_members_html || '<span class="text-slate-400 italic text-xs py-1">No personnel assigned to this Work Center.</span>');
            } else {
                $('#sb_wc_section').hide();
            }

            $('#sb_start_val').text((start_time && start_time !== '-') ? start_time : 'Not yet started');

            if (status === 'Completed' || status === 'TECO') {
                $('#sb_end_val').text((end_time && end_time !== '-') ? end_time : 'Not yet finished');
            } else {
                $('#sb_end_val').text('-');
            }

            $('#sb_durasi').text(durasi || '0 Mins');

            if (!durasi_purch || durasi_purch === '-') {
                $('#sb_durasi_purch').html('<span class="text-slate-400 italic text-[10px]">No Parts</span>');
            } else if (durasi_purch === 'Stock' || durasi_purch === 'STOCK') {
                $('#sb_durasi_purch').html('<span class="text-emerald-600 font-extrabold text-[10px]"><i class="fas fa-box-open mr-1"></i>Stock</span>');
            } else {
                $('#sb_durasi_purch').text(durasi_purch);
            }

            let badgeClass = 'px-2 py-0.5 rounded text-[9px] font-extrabold uppercase tracking-wide border shadow-sm ';
            if (status === 'Completed')      badgeClass += 'bg-emerald-50 text-emerald-600 border-emerald-200';
            else if (status === 'Awaiting TECO') badgeClass += 'bg-amber-50 text-amber-600 border-amber-200';
            else if (status === 'On Hold')   badgeClass += 'bg-rose-50 text-rose-600 border-rose-200';
            else if (status === 'In Progress') badgeClass += 'bg-blue-50 text-blue-600 border-blue-200';
            else                               badgeClass += 'bg-slate-100 text-slate-600 border-slate-200';
            $('#sb_status').attr('class', badgeClass).text(status);

            if (wo_type === 'Z002') {
                $('#sb_type_badge').attr('class', 'px-2 py-0.5 rounded text-[9px] font-extrabold uppercase tracking-wide border shadow-sm bg-purple-50 text-purple-700 border-purple-200').text('PREVENTIVE').show();
            } else if (wo_type === 'Z004') {
                $('#sb_type_badge').attr('class', 'px-2 py-0.5 rounded text-[9px] font-extrabold uppercase tracking-wide border shadow-sm bg-teal-50 text-teal-700 border-teal-200').text('RELOCATION').show();
            } else {
                $('#sb_type_badge').hide();
            }

            // Save active WO context for procedure modal & quick actions
            window.currentSidebarWo = {
                aufnr: aufnr,
                ktext: ktext,
                status: status,
                requester: cleanReq,
                teknisi: teknisi,
                arbpl: arbpl,
                start_time: start_time,
                end_time: end_time,
                durasi: durasi,
                durasi_purch: durasi_purch,
                wo_type: wo_type,
                equnr: equnr,
                eqktx: eqktx,
                invnr: invnr,
                notif_time: notif_time
            };

            // Only show procedure banner for Preventive WO (Z002) OR if explicitly mapped in wo_map
            const isPreventive = (wo_type === 'Z002');
            const procLookup = (typeof getProcedureForWo === 'function') ? getProcedureForWo(aufnr, equnr, invnr, wo_type) : null;
            if (procLookup && (isPreventive || procLookup.is_mapped)) {
                $('#sb_proc_btn').show();
                $('#sb_proc_banner').show();
                if (procLookup && procLookup.proc) {
                    $('#sb_proc_banner_name').text((procLookup.proc.proc_id || '') + ' - ' + (procLookup.proc.proc_name || ''));
                } else {
                    $('#sb_proc_banner_name').text('Checklist & Download PDF');
                }
            } else {
                $('#sb_proc_btn').hide();
                $('#sb_proc_banner').hide();
            }

            // Generate history with real names
            renderSidebarHistory(status, cleanReq, teknisi, start_time, end_time, wo_type, notif_time);

            const currentViewerTab = 'CNC_SUITE';
            const woLink = 'viewer.htm?tab=' + encodeURIComponent(currentViewerTab) + '&search=' + encodeURIComponent(aufnr);
            $('#sb_wo_link').attr('href', woLink);
            $('#sb_detail_btn').attr('href', woLink);

            // Close all dropdowns before opening sidebar
            document.querySelectorAll('.custom-select-dropdown.open').forEach(dd => dd.classList.remove('open'));
            document.querySelectorAll('[id$="Chevron"]').forEach(c => c.className = 'fas fa-chevron-down text-slate-400 text-[10px]');

            $('#sidebarOverlay').removeClass('hidden');
            document.body.style.overflow = 'hidden';
            setTimeout(() => {
                $('#sidebarOverlay').removeClass('opacity-0');
                $('#woSidebar').removeClass('translate-x-full');
            }, 10);
        }

        function closeSidebar() {
            $('#woSidebar').addClass('translate-x-full');
            $('#sidebarOverlay').addClass('opacity-0');
            document.body.style.overflow = '';
            setTimeout(() => { $('#sidebarOverlay').addClass('hidden'); }, 300);
        }

        // --- REQUEST CARD SIDEBAR ---
        function openReqSidebar(el) {
            const qmnum  = el.dataset.qmnum || '';
            const qmnumRaw = el.dataset.qmnumRaw || qmnum;
            const qmtxt  = el.dataset.qmtxt || '';
            const status = el.dataset.status || '';
            const priok  = el.dataset.priok || '';
            const date   = el.dataset.date || '';
            const loc    = el.dataset.loc || '-';
            const aufnr  = el.dataset.aufnr || '';

            $('#rs_qmnum').text(qmnum);
            $('#rs_qmtxt').text(qmtxt);
            $('#rs_date').text(date);
            $('#rs_loc').text(loc);
            $('#rs_aufnr').text(aufnr || 'Not assigned');

            // Status badge
            const statusColors = {
                'Open': 'bg-amber-50 text-amber-700 border-amber-200',
                'In Progress': 'bg-blue-50 text-blue-700 border-blue-200',
                'Completed': 'bg-emerald-50 text-emerald-700 border-emerald-200'
            };
            $('#rs_status').text(status).removeClass().addClass('px-2 py-0.5 rounded text-[9px] font-extrabold uppercase tracking-wide border shadow-sm ' + (statusColors[status] || 'bg-slate-50 text-slate-600 border-slate-200'));

            // Priority
            const priLabels = {'1':'Very High','2':'High','3':'Medium','4':'Low'};
            const priColors = {'1':'text-rose-600 bg-rose-50 border-rose-200','2':'text-orange-600 bg-orange-50 border-orange-200','3':'text-amber-600 bg-amber-50 border-amber-200','4':'text-emerald-600 bg-emerald-50 border-emerald-200'};
            const priText = priLabels[priok] || '-';
            $('#rs_pri').text(priText);
            $('#rs_pri_badge').text(priText).removeClass().addClass('px-1.5 py-0.5 rounded text-[9px] font-bold border ' + (priColors[priok] || 'text-slate-500 bg-slate-50 border-slate-200'));

            // Detail link
            $('#rs_detail_btn').attr('href', 'req_detail.htm?notif=' + encodeURIComponent(qmnumRaw));

            // Status log
            const logHtml = (window.reqLogMap && window.reqLogMap[qmnum]) || '';
            if (logHtml) {
                $('#rs_log_content').html(logHtml);
                $('#rs_log_section').show();
            } else {
                $('#rs_log_content').html('<p class="text-[11px] text-slate-400 italic">No status history.</p>');
                if (status === 'Open') { $('#rs_log_section').hide(); } else { $('#rs_log_section').show(); }
            }

            // Show sidebar
            $('#reqSidebar').removeClass('translate-x-full');
            $('#sidebarOverlay').removeClass('hidden opacity-0');
            document.body.style.overflow = 'hidden';
        }
        function closeReqSidebar() {
            $('#reqSidebar').addClass('translate-x-full');
            $('#sidebarOverlay').addClass('opacity-0');
            document.body.style.overflow = '';
            setTimeout(() => { $('#sidebarOverlay').addClass('hidden'); }, 300);
        }

        // --- REQUEST FILTER LOGIC ---
        let reqActiveFilters = new Set(['ALL']);
        function filterReqStatus(status) {
            if (status === 'ALL') {
                reqActiveFilters.clear();
                reqActiveFilters.add('ALL');
            } else {
                reqActiveFilters.delete('ALL');
                if (reqActiveFilters.has(status)) {
                    reqActiveFilters.delete(status);
                } else {
                    reqActiveFilters.add(status);
                }
                if (reqActiveFilters.size === 0) reqActiveFilters.add('ALL');
            }
            // Update button UI
            $('.req-status-btn').removeClass('ring-2 ring-offset-1 ring-slate-700 ring-amber-500 ring-blue-500 ring-emerald-500 bg-slate-700 bg-amber-100 bg-blue-100 bg-emerald-100 text-white');
            $('.req-status-btn').addClass('bg-white');
            if (reqActiveFilters.has('ALL')) {
                const btn = document.getElementById('btnReq_ALL');
                if (btn) { btn.classList.remove('bg-white'); btn.classList.add('bg-slate-700','text-white','ring-2','ring-offset-1','ring-slate-700'); }
            } else {
                const colorMap = {'OPEN':'amber','PROGRESS':'blue','COMPLETED':'emerald'};
                reqActiveFilters.forEach(function(f) {
                    const btn = document.getElementById('btnReq_' + f);
                    const c = colorMap[f];
                    if (btn && c) { btn.classList.remove('bg-white'); btn.classList.add('bg-'+c+'-100','ring-2','ring-offset-1','ring-'+c+'-500'); }
                });
            }
            filterReqCards();
        }
        function filterReqCards() {
            const search = ($('#reqSearch').val() || '').toLowerCase();
            const pri = $('#reqPriFilter').val() || 'ALL';
            const statusMap = {'OPEN':'Open','PROGRESS':'In Progress','COMPLETED':'Completed'};
            const showAll = reqActiveFilters.has('ALL');

            $('.req-card').each(function() {
                const card = $(this);
                const cardStatus = card.data('status') || '';
                const cardPri = String(card.data('priok') || '');
                const cardText = (card.text() || '').toLowerCase();

                let show = true;
                if (!showAll) {
                    let matchStatus = false;
                    reqActiveFilters.forEach(function(f) { if (cardStatus === statusMap[f]) matchStatus = true; });
                    if (!matchStatus) show = false;
                }
                if (pri !== 'ALL' && cardPri !== pri) show = false;
                if (search && cardText.indexOf(search) === -1) show = false;

                card.toggle(show);
            });

            if (!reqActiveFilters.has('ALL') && reqActiveFilters.size === 1) {
                $('#reqKanbanBoard').addClass('single-col-mode');
            } else {
                $('#reqKanbanBoard').removeClass('single-col-mode');
            }
            // Update column counters
            ['reqOpenCol','reqProgressCol','reqCompletedCol'].forEach(function(colId) {
                const col = document.getElementById(colId);
                if (col) {
                    const visible = $(col).find('.req-card:visible').length;
                    $(col).find('.col-counter').text(visible);
                }
            });
        }

        // --- MULTIPLE STATUS FILTER LOGIC ---
        window.filterStatus = function(status) {
            
            window.activeFilters.clear();
            window.activeFilters.add('casegood');
            
            if (status === 'ALL') {
                window.activeFilters.clear();
                window.activeFilters.add('ALL');
            } else {
                window.activeFilters.delete('ALL');
                if (window.activeFilters.has(status)) {
                    window.activeFilters.delete(status);
                } else {
                    window.activeFilters.add(status);
                }
                if (window.activeFilters.size === 0) {
                    window.activeFilters.add('ALL');
                }
            }
            
            updateFilterButtonsUI();
            applyFilters();
        }

        function updateFilterButtonsUI() {
            $('.status-filter-btn').each(function() {
                this.className = this.className.replace(/\bring-\S+|\bbg-slate-\S+/g, '').trim();
            });

            
            $('#btnFilter_casegood').addClass('ring-2 ring-offset-1 ring-indigo-500 bg-slate-100');
            
            if (window.activeFilters.has('ALL')) $('#btnFilter_ALL').addClass('ring-2 ring-offset-1 ring-slate-700');
            if (window.activeFilters.has('sawmill')) $('#btnFilter_sawmill').addClass('ring-2 ring-offset-1 ring-amber-500 bg-slate-100');
            if (window.activeFilters.has('paneling')) $('#btnFilter_paneling').addClass('ring-2 ring-offset-1 ring-teal-500 bg-slate-100');
            if (window.activeFilters.has('WW')) $('#btnFilter_WW').addClass('ring-2 ring-offset-1 ring-blue-500 bg-slate-100');
            if (window.activeFilters.has('metal')) $('#btnFilter_metal').addClass('ring-2 ring-offset-1 ring-slate-400 bg-slate-100');
            if (window.activeFilters.has('casegood')) $('#btnFilter_casegood').addClass('ring-2 ring-offset-1 ring-indigo-500 bg-slate-100');
            if (window.activeFilters.has('chair')) $('#btnFilter_chair').addClass('ring-2 ring-offset-1 ring-pink-500 bg-slate-100');
            if (window.activeFilters.has('finishing')) $('#btnFilter_finishing').addClass('ring-2 ring-offset-1 ring-violet-500 bg-slate-100');
            if (window.activeFilters.has('packing')) $('#btnFilter_packing').addClass('ring-2 ring-offset-1 ring-cyan-500 bg-slate-100');
            if (window.activeFilters.has('fwh')) $('#btnFilter_fwh').addClass('ring-2 ring-offset-1 ring-lime-500 bg-slate-100');
            if (window.activeFilters.has('office')) $('#btnFilter_office').addClass('ring-2 ring-offset-1 ring-emerald-500 bg-slate-100');
            
        }

        // --- PLANT FILTER ---
        // activePlant is now global
        const plantAreas = {
            '1000': ['sawmill', 'paneling', 'WW', 'metal', 'office'],
            '2000': ['metal', 'casegood', 'chair', 'finishing', 'packing', 'fwh', 'office']
        };

        function applyFilters() {
            
            $('#kanbanBoard').addClass('single-col-mode');
            
            if (!window.activeFilters.has('ALL') && window.activeFilters.size === 1) {
                $('#kanbanBoard').addClass('single-col-mode');
            } else {
                $('#kanbanBoard').removeClass('single-col-mode');
            }
            
            let limit = $('#cardLimit').val();
            let limitNum = limit === 'ALL' ? 999999 : parseInt(limit);
            let searchVal = ($('#globalSearch').val() || '').toLowerCase().trim();

            $('.kanban-col').each(function() {
                let colArea = $(this).data('area') || $(this).data('status');
                let colPlantList = ($(this).attr('data-plant') || '').split(',');

                // Plant filter: hide columns not matching selected plant
                if (window.activePlant !== 'ALL' && colPlantList.indexOf(window.activePlant) === -1) {
                    $(this).hide();
                    return;
                }

                // Area filter: show if 'ALL' is selected OR if the column's area is in activeFilters
                if (!window.activeFilters.has('ALL') && !window.activeFilters.has(colArea)) {
                    $(this).hide();
                } else {
                    $(this).show();
                    let visibleCount = 0, totalCount = 0;
                    $(this).find('.wo-card').each(function() {
                        let aufnr = ($(this).attr('data-aufnr') || '').toLowerCase();
                        let ktext = ($(this).attr('data-ktext') || '').toLowerCase();
                        let requester = ($(this).attr('data-requester') || '').toLowerCase();
                        let teknisi = ($(this).attr('data-teknisi') || '').toLowerCase();
                        let tplnr = ($(this).attr('data-tplnr') || '').toLowerCase();
                        let equnr = ($(this).attr('data-equnr') || '').toLowerCase();
                        let eqktx = ($(this).attr('data-eqktx') || '').toLowerCase();
                        let invnr = ($(this).attr('data-invnr') || '').toLowerCase();
                        let text = $(this).text().toLowerCase();

                        let fullTarget = aufnr + ' ' + ktext + ' ' + requester + ' ' + teknisi + ' ' + tplnr + ' ' + equnr + ' ' + eqktx + ' ' + invnr + ' ' + text;

                        let matchesSearch = searchVal === '' || fullTarget.indexOf(searchVal) > -1;
                        if (matchesSearch) {
                            totalCount++;
                            if (visibleCount < limitNum) {
                                $(this).css('display', 'block');
                                visibleCount++;
                            } else {
                                $(this).hide();
                            }
                        } else {
                            $(this).hide();
                        }
                    });
                    $(this).find('.col-counter').text(totalCount);
                }
            });
        }

        // --- BUGFIX DROPDOWN TEKNISI ---
        function buildMekanikOptions() {
            const realSelect = document.getElementById('realMekanikSelect');
            if (!realSelect) return;
            const list = document.getElementById('mekanikOptionsList');
            if (!list) return;

            list.innerHTML = '';
            for (let opt of realSelect.options) {
                const div = document.createElement('div');
                div.className = 'custom-select-option text-[11px]' + (opt.selected ? ' selected' : '');
                div.dataset.value = opt.value;
                div.dataset.label = opt.text;
                div.textContent = opt.text;
                div.onclick = function(e) {
                    e.stopPropagation();
                    selectMekanik(opt.value, opt.text);
                };
                list.appendChild(div);

                if (opt.selected) {
                    document.getElementById('mekanikDisplayText').textContent = opt.text;
                }
            }
        }

        window.toggleMekanikDropdown = function(event) {
            if (event) event.stopPropagation();
            const dd = document.getElementById('mekanikDropdown');
            const chevron = document.getElementById('mekanikChevron');
            dd.classList.toggle('open');
            if (dd.classList.contains('open')) {
                chevron.className = 'fas fa-chevron-up text-slate-400 text-[10px]';
                document.getElementById('mekanikSearchInput').focus();
            } else {
                chevron.className = 'fas fa-chevron-down text-slate-400 text-[10px]';
            }
        }

        function filterMekanikOptions(query) {
            const opts = document.querySelectorAll('#mekanikOptionsList .custom-select-option');
            const q = query.toLowerCase();
            opts.forEach(o => {
                o.style.display = o.dataset.label.toLowerCase().includes(q) ? '' : 'none';
            });
        }

        function selectMekanik(value, label) {
            const realSelect = document.getElementById('realMekanikSelect');
            if (realSelect) {
                for (let opt of realSelect.options) {
                    opt.selected = (opt.value === value);
                }
            }
            document.getElementById('mekanikDisplayText').textContent = label;
            document.querySelectorAll('#mekanikOptionsList .custom-select-option').forEach(o => {
                o.classList.toggle('selected', o.dataset.value === value);
            });
            document.getElementById('mekanikDropdown').classList.remove('open');
            document.getElementById('mekanikChevron').className = 'fas fa-chevron-down text-slate-400 text-[10px]';
            showLoading();
            document.querySelector('form').submit();
        }

        document.addEventListener('click', function(e) {
            const wrapper = document.getElementById('customMekanikWrapper');
            if (wrapper && !wrapper.contains(e.target)) {
                const dd = document.getElementById('mekanikDropdown');
                if (dd && dd.classList.contains('open')) {
                    dd.classList.remove('open');
                    const chevron = document.getElementById('mekanikChevron');
                    if (chevron) chevron.className = 'fas fa-chevron-down text-slate-400 text-[10px]';
                }
            }
            // Kategori dropdown outside click
            const katWrapper = document.getElementById('customKategoriWrapper');
            if (katWrapper && !katWrapper.contains(e.target)) {
                const katDd = document.getElementById('kategoriDropdown');
                if (katDd && katDd.classList.contains('open')) {
                    katDd.classList.remove('open');
                    const katChevron = document.getElementById('kategoriChevron');
                    if (katChevron) katChevron.className = 'fas fa-chevron-down text-slate-400 text-[10px]';
                }
            }
            // Order Type dropdown outside click
            const otWrapper = document.getElementById('customOrderTypeWrapper');
            if (otWrapper && !otWrapper.contains(e.target)) {
                const otDd = document.getElementById('orderTypeDropdown');
                if (otDd && otDd.classList.contains('open')) {
                    otDd.classList.remove('open');
                    const otChevron = document.getElementById('orderTypeChevron');
                    if (otChevron) otChevron.className = 'fas fa-chevron-down text-slate-400 text-[10px]';
                }
            }
        });

        // --- KATEGORI FILTER DROPDOWN ---
        window.toggleKategoriDropdown = function(event) {
            if (event) event.stopPropagation();
            const dd = document.getElementById('kategoriDropdown');
            const chevron = document.getElementById('kategoriChevron');
            dd.classList.toggle('open');
            if (dd.classList.contains('open')) {
                chevron.className = 'fas fa-chevron-up text-slate-400 text-[10px]';
                document.getElementById('kategoriSearchInput').focus();
            } else {
                chevron.className = 'fas fa-chevron-down text-slate-400 text-[10px]';
            }
        }

        function filterKategoriOptions(query) {
            const opts = document.querySelectorAll('#kategoriOptionsList .custom-select-option');
            const q = query.toLowerCase();
            opts.forEach(o => {
                const label = (o.dataset.label || o.textContent).toLowerCase();
                o.style.display = label.includes(q) ? '' : 'none';
            });
        }

        function selectKategori(value, label) {
            const realSelect = document.getElementById('realKategoriSelect');
            if (realSelect) {
                for (let opt of realSelect.options) {
                    opt.selected = (opt.value === value);
                }
            }
            document.getElementById('kategoriDisplayText').textContent = label;
            document.querySelectorAll('#kategoriOptionsList .custom-select-option').forEach(o => {
                o.classList.toggle('selected', o.dataset.value === value);
            });
            document.getElementById('kategoriDropdown').classList.remove('open');
            document.getElementById('kategoriChevron').className = 'fas fa-chevron-down text-slate-400 text-[10px]';

            // Client-side filter - no reload
            applyAllFilters();
        }

        // --- ORDER TYPE FILTER DROPDOWN ---
        function toggleOrderTypeDropdown(event) {
            if (event) event.stopPropagation();
            const dd = document.getElementById('orderTypeDropdown');
            const chevron = document.getElementById('orderTypeChevron');
            dd.classList.toggle('open');
            if (dd.classList.contains('open')) {
                chevron.className = 'fas fa-chevron-up text-slate-400 text-[10px]';
                document.getElementById('orderTypeSearchInput').focus();
            } else {
                chevron.className = 'fas fa-chevron-down text-slate-400 text-[10px]';
            }
        }

        function filterOrderTypeOptions(query) {
            const opts = document.querySelectorAll('#orderTypeOptionsList .custom-select-option');
            const q = query.toLowerCase();
            opts.forEach(o => {
                const label = (o.dataset.label || o.textContent).toLowerCase();
                o.style.display = label.includes(q) ? '' : 'none';
            });
        }

        function selectOrderType(value, label) {
            const realSelect = document.getElementById('realOrderTypeSelect');
            if (realSelect) {
                for (let opt of realSelect.options) {
                    opt.selected = (opt.value === value);
                }
            }
            document.getElementById('orderTypeDisplayText').textContent = label;
            document.querySelectorAll('#orderTypeOptionsList .custom-select-option').forEach(o => {
                o.classList.toggle('selected', o.dataset.value === value);
            });
            document.getElementById('orderTypeDropdown').classList.remove('open');
            document.getElementById('orderTypeChevron').className = 'fas fa-chevron-down text-slate-400 text-[10px]';

            // Client-side filter - no reload
            applyAllFilters();
        }

        // --- CHART INITIALIZATION FUNCTIONS ---
        const chartColors = {
            blue: '#3b82f6', blueLight: '#93c5fd',
            emerald: '#10b981', emeraldLight: '#6ee7b7',
            rose: '#f43f5e', roseLight: '#fda4af',
            amber: '#f59e0b', amberLight: '#fcd34d',
            indigo: '#6366f1', indigoLight: '#a5b4fc',
            slate: '#64748b',
            palette: ['#3b82f6','#10b981','#f59e0b','#f43f5e','#6366f1','#8b5cf6','#06b6d4','#ec4899','#14b8a6','#f97316']
        };

        function initFinancialCharts() {
            const finCtx = document.getElementById('finPieChart');
            if (finCtx) {
                let matVal = parseFloat('0') || 0;
                let jasaVal = parseFloat('0') || 0;
                let totalVal = matVal + jasaVal;

                let matPct = totalVal > 0 ? Math.round((matVal / totalVal) * 100) : 0;
                let jasaPct = totalVal > 0 ? (100 - matPct) : 0;

                const elMat = document.getElementById('finPctMat');
                const elJasa = document.getElementById('finPctJasa');
                const elBarMat = document.getElementById('finBarMat');
                const elBarJasa = document.getElementById('finBarJasa');

                if (elMat) elMat.innerText = matPct + '%';
                if (elJasa) elJasa.innerText = jasaPct + '%';
                if (elBarMat) elBarMat.style.width = (totalVal > 0 ? matPct : 50) + '%';
                if (elBarJasa) elBarJasa.style.width = (totalVal > 0 ? jasaPct : 50) + '%';

                let chartData = totalVal > 0 ? [matVal, jasaVal] : [1];
                let chartColorsList = totalVal > 0 ? ['#f97316', '#8b5cf6'] : ['#e2e8f0'];
                let chartLabels = totalVal > 0 ? ['Material', 'Labor'] : ['No Cost Yet'];

                new Chart(finCtx, {
                    type: 'doughnut',
                    data: {
                        labels: chartLabels,
                        datasets: [{
                            data: chartData,
                            backgroundColor: chartColorsList,
                            borderWidth: 2,
                            borderColor: '#ffffff',
                            hoverOffset: 6
                        }]
                    },
                    options: {  
                        responsive: true,
                        maintainAspectRatio: false,
                        plugins: {
                            legend: {
                                display: false
                            },
                            tooltip: {
                                enabled: totalVal > 0,
                                callbacks: {
                                    label: function(context) {
                                        let val = context.raw || 0;
                                        let pct = totalVal > 0 ? Math.round((val / totalVal) * 100) : 0;
                                        return ' ' + context.label + ': Rp ' + val.toLocaleString('id-ID') + ' (' + pct + '%)';
                                    }
                                }
                            }
                        },
                        cutout: '74%'
                    }
                });
            }
        }

        function initReliabilityCharts() {
            const scatterCanvas = document.getElementById('wcScatterPlot');
            if (scatterCanvas) {
                const scatterRawData = [ [] ];
                const pointColors = scatterRawData.map(d => {
                    if (d.health === 'Critical') return '#f43f5e';
                    if (d.health === 'Warning') return '#f59e0b';
                    if (d.health === 'Normal') return '#3b82f6';
                    return '#10b981';
                });

                window.wcScatterChart = new Chart(scatterCanvas, {
                    type: 'scatter',
                    data: {
                        datasets: [{
                            label: 'Work Centers',
                            data: scatterRawData,
                            backgroundColor: pointColors,
                            borderColor: pointColors,
                            pointRadius: 6,
                            pointHoverRadius: 9
                        }]
                    },
                    options: {
                        responsive: true,
                        maintainAspectRatio: false,
                        plugins: {
                            legend: { display: false },
                            tooltip: {
                                backgroundColor: '#1e293b',
                                titleColor: '#f8fafc',
                                bodyColor: '#cbd5e1',
                                borderColor: '#e2e8f0',
                                borderWidth: 1,
                                padding: 10,
                                callbacks: {
                                    label: function(ctx) {
                                        const item = ctx.raw;
                                        let quadName = item.quadrant;
                                        if (quadName === 'CHRONIC') quadName = 'Kronis (Prioritas)';
                                        else if (quadName === 'FREQUENT') quadName = 'Sering, Singkat';
                                        else if (quadName === 'SPORADIC') quadName = 'Jarang, Lama';
                                        else if (quadName === 'STABLE') quadName = 'Stabil (Baik)';
                                        return [
                                            item.name + ' (' + item.code + ')',
                                            'Kuadran: ' + (quadName || '-'),
                                            'Breakdown: ' + item.x + ' kali',
                                            'Downtime: ' + item.y + ' Jam',
                                            'Status: ' + item.health
                                        ];
                                    }
                                }
                            }
                        },
                        scales: {
                            x: {
                                title: { display: true, text: 'Breakdown Count (Frequency)', color: '#64748b', font: { weight: 'bold', size: 11, family: 'Plus Jakarta Sans' } },
                                grid: { color: '#f1f5f9' },
                                ticks: { color: '#64748b', stepSize: 1, font: { family: 'Plus Jakarta Sans' } }
                            },
                            y: {
                                title: { display: true, text: 'Total Down Time (Jam)', color: '#64748b', font: { weight: 'bold', size: 11, family: 'Plus Jakarta Sans' } },
                                grid: { color: '#f1f5f9' },
                                ticks: { color: '#64748b', font: { family: 'Plus Jakarta Sans' } }
                            }
                        }
                    }
                });
            }
        }

        // --- RELIABILITY QUADRANT & SECTION FILTER LOGIC ---
        window.activeQuadrantFilter = 'ALL';
        window.activeSectionFilter = 'ALL';

        $.fn.dataTable.ext.search.push(function(settings, data, dataIndex) {
            if (settings.nTable.id !== 'wcTable') {
                return true;
            }
            var rowNode = settings.aoData[dataIndex].nTr;
            if (!rowNode) return true;

            if (window.activeQuadrantFilter &&
                window.activeQuadrantFilter !== 'ALL') {
                var q = rowNode.getAttribute('data-quadrant');
                if (q !== window.activeQuadrantFilter) return false;
            }

            if (window.activeSectionFilter &&
                window.activeSectionFilter !== 'ALL') {
                var s = rowNode.getAttribute('data-section');
                if (s !== window.activeSectionFilter) return false;
            }

            return true;
        });

        window.filterTableByQuadrant = function(quadrant) {
            if (window.activeQuadrantFilter === quadrant) {
                quadrant = 'ALL';
            }
            window.activeQuadrantFilter = quadrant;

            // UI Cards highlight
            const cards = {
                'CHRONIC': document.getElementById('cardQuadChronic'),
                'FREQUENT': document.getElementById('cardQuadFrequent'),
                'SPORADIC': document.getElementById('cardQuadSporadic'),
                'STABLE': document.getElementById('cardQuadStable')
            };

            const activeStyles = {
                'CHRONIC': ['ring-2', 'ring-rose-500', 'bg-rose-50/40', 'shadow-md'],
                'FREQUENT': ['ring-2', 'ring-amber-500', 'bg-amber-50/40', 'shadow-md'],
                'SPORADIC': ['ring-2', 'ring-blue-500', 'bg-blue-50/40', 'shadow-md'],
                'STABLE': ['ring-2', 'ring-emerald-500', 'bg-emerald-50/40', 'shadow-md']
            };

            const allActiveClasses = [
                'ring-2', 'ring-rose-500', 'ring-amber-500', 'ring-blue-500', 'ring-emerald-500',
                'bg-rose-50/40', 'bg-amber-50/40', 'bg-blue-50/40', 'bg-emerald-50/40',
                'shadow-md', 'opacity-40'
            ];

            Object.keys(cards).forEach(function(k) {
                const card = cards[k];
                if (card) {
                    allActiveClasses.forEach(function(cls) { card.classList.remove(cls); });
                    if (quadrant !== 'ALL') {
                        if (k === quadrant) {
                            activeStyles[k].forEach(function(cls) { card.classList.add(cls); });
                        } else {
                            card.classList.add('opacity-40');
                        }
                    }
                }
            });

            const resetBtn = document.getElementById('btnResetQuadrant');
            if (resetBtn) {
                if (quadrant !== 'ALL') {
                    resetBtn.classList.remove('hidden');
                    resetBtn.classList.add('inline-flex');
                } else {
                    resetBtn.classList.add('hidden');
                    resetBtn.classList.remove('inline-flex');
                }
            }

            // Scatter Plot Highlight (dim non-selected quadrant dots)
            if (window.wcScatterChart) {
                const chartData = window.wcScatterChart.data.datasets[0].data;
                const newColors = chartData.map(function(d) {
                    const matches = (quadrant === 'ALL' || d.quadrant === quadrant);
                    let baseCol = '#10b981';
                    if (d.health === 'Critical') baseCol = '#f43f5e';
                    else if (d.health === 'Warning') baseCol = '#f59e0b';
                    else if (d.health === 'Normal') baseCol = '#3b82f6';
                    return matches ? baseCol : 'rgba(148, 163, 184, 0.2)';
                });
                window.wcScatterChart.data.datasets[0].backgroundColor = newColors;
                window.wcScatterChart.data.datasets[0].borderColor = newColors;
                window.wcScatterChart.update();
            }

            // DataTable redraw
            if (window.wcTableInstance) {
                window.wcTableInstance.draw();
                if (quadrant !== 'ALL') {
                    const tableEl = document.getElementById('wcTable');
                    if (tableEl) {
                        tableEl.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
                    }
                }
            }
        };

        window.filterTableBySection = function(secKey) {
            if (window.activeSectionFilter === secKey) {
                secKey = 'ALL';
            }
            window.activeSectionFilter = secKey;

            var allCards = document.querySelectorAll('.sec-health-card');
            allCards.forEach(function(card) {
                card.classList.remove('ring-2', 'ring-blue-500',
                                      'bg-blue-50/20', 'shadow-md',
                                      'opacity-40');
                if (secKey !== 'ALL') {
                    if (card.id === 'sec_card_' + secKey) {
                        card.classList.add('ring-2', 'ring-blue-500',
                                           'bg-blue-50/20', 'shadow-md');
                    } else {
                        card.classList.add('opacity-40');
                    }
                }
            });

            var resetSecBtn = document.getElementById('btnResetSection');
            if (resetSecBtn) {
                if (secKey !== 'ALL') {
                    resetSecBtn.classList.remove('hidden');
                    resetSecBtn.classList.add('inline-flex');
                } else {
                    resetSecBtn.classList.add('hidden');
                    resetSecBtn.classList.remove('inline-flex');
                }
            }

            if (window.wcTableInstance) {
                window.wcTableInstance.draw();
                if (secKey !== 'ALL') {
                    var tableEl = document.getElementById('wcTable');
                    if (tableEl) {
                        tableEl.scrollIntoView({
                            behavior: 'smooth',
                            block: 'nearest'
                        });
                    }
                }
            }
        };

        function initPMCharts() {
            const pmCtx = document.getElementById('pmChart');
            if (pmCtx) {
                let pmLabels = [][];
                let pmData = [][];
                new Chart(pmCtx, {
                    type: 'bar',
                    data: {
                        labels: pmLabels,
                        datasets: [{
                            label: 'WO Count',
                            data: pmData,
                            backgroundColor: chartColors.blue,
                            borderRadius: 4,
                            barThickness: 20
                        }]
                    },
                    options: {
                        responsive: true,
                        maintainAspectRatio: false,
                        plugins: { legend: { display: false } },
                        scales: {
                            x: { ticks: { font: { size: 9, family: 'Plus Jakarta Sans' }, maxRotation: 45 }, grid: { display: false } },
                            y: { ticks: { font: { size: 10 }, stepSize: 1 }, beginAtZero: true, grid: { color: '#f1f5f9' } }
                        }
                    }
                });
            }
        }

        function initPerformanceCharts() {
            const perfBarCtx = document.getElementById('perfBarChart');
            if (perfBarCtx) {
                let perfLabels = [][];
                let perfData = [][];
                new Chart(perfBarCtx, {
                    type: 'bar',
                    data: {
                        labels: perfLabels,
                        datasets: [{
                            label: 'Completed WO',
                            data: perfData,
                            backgroundColor: chartColors.blue,
                            borderRadius: 4,
                            barThickness: 20
                        }]
                    },
                    options: {
                        responsive: true,
                        maintainAspectRatio: false,
                        plugins: { legend: { display: false } },
                        scales: {
                            x: { ticks: { font: { size: 9, family: 'Plus Jakarta Sans' }, maxRotation: 45 }, grid: { display: false } },
                            y: { ticks: { font: { size: 10 }, stepSize: 1 }, beginAtZero: true, grid: { color: '#f1f5f9' } }
                        }
                    }
                });
            }

            // Performance Duration Chart (Avg per Technician)
            const perfDurCtx = document.getElementById('perfDurChart');
            if (perfDurCtx) {
                let perfDurLabels = [][];
                let perfDurData = [][];
                new Chart(perfDurCtx, {
                    type: 'bar',
                    data: {
                        labels: perfDurLabels,
                        datasets: [{
                            label: 'Avg Duration (hrs)',
                            data: perfDurData.map(v => parseFloat(v) || 0),
                            backgroundColor: chartColors.emerald,
                            borderRadius: 4,
                            barThickness: 20
                        }]
                    },
                    options: {
                        responsive: true,
                        maintainAspectRatio: false,
                        plugins: { legend: { display: false } },
                        scales: {
                            x: { ticks: { font: { size: 9, family: 'Plus Jakarta Sans' }, maxRotation: 45 }, grid: { display: false } },
                            y: { ticks: { font: { size: 10 } }, beginAtZero: true, grid: { color: '#f1f5f9' } }
                        }
                    }
                });
            }

            // Request Trend Line Chart
            const perfReqCtx = document.getElementById('perfReqChart');
            if (perfReqCtx) {
                let reqLabels = [][];
                let reqData = [][];
                new Chart(perfReqCtx, {
                    type: 'line',
                    data: {
                        labels: reqLabels,
                        datasets: [{
                            label: 'Requests',
                            data: reqData,
                            borderColor: chartColors.indigo,
                            backgroundColor: chartColors.indigoLight + '30',
                            fill: true,
                            tension: 0.4,
                            pointRadius: 3,
                            pointBackgroundColor: chartColors.indigo,
                            borderWidth: 2
                        }]
                    },
                    options: {
                        responsive: true,
                        maintainAspectRatio: false,
                        plugins: { legend: { display: false } },
                        scales: {
                            x: { ticks: { font: { size: 9, family: 'Plus Jakarta Sans' }, maxRotation: 45 }, grid: { display: false } },
                            y: { ticks: { font: { size: 10 }, stepSize: 1 }, beginAtZero: true, grid: { color: '#f1f5f9' } }
                        }
                    }
                });
            }
        }

        // --- CLIENT-SIDE FILTER FUNCTION ---
        function applyAllFilters() {
            const kategoriVal = document.getElementById('realKategoriSelect')?.value || 'ALL';
            const orderTypeVal = document.getElementById('realOrderTypeSelect')?.value || 'ALL';

            $('.wo-card').each(function() {
                const card = $(this);
                const cardKat = card.attr('data-kategori') || '';
                const cardType = card.attr('data-wo-type') || '';

                let show = true;

                // Kategori filter - compare with text values
                if (kategoriVal !== 'ALL') {
                    if (kategoriVal === '11' && cardKat !== 'Airmatic') show = false;
                    if (kategoriVal === '12' && cardKat !== 'Electrical') show = false;
                    if (kategoriVal === '13' && cardKat !== 'Mechanic') show = false;
                    if (kategoriVal === '14' && cardKat !== 'Electronic') show = false;
                    if (kategoriVal === '15' && cardKat !== 'Electrometer') show = false;
                }

                // Order Type filter
                if (orderTypeVal !== 'ALL') {
                    if (orderTypeVal === 'Z002' && cardType !== 'Z002') show = false;
                    if (orderTypeVal === 'Z001' && cardType !== 'Z001') show = false;
                    if (orderTypeVal === 'Z004' && cardType !== 'Z004') show = false;
                }

                if (show) {
                    card.removeClass('hidden-by-filter').fadeIn(150);
                } else {
                    card.addClass('hidden-by-filter').fadeOut(150);
                }
            });

            // Update card counts per column
            $('.kanban-col').each(function() {
                const col = $(this);
                const total = col.find('.wo-card:not(.hidden-by-filter)').length;
                col.find('.col-counter').text(total);
            });
        }

        // --- READY FUNCTION ---

        // activeFilters is now global
        window.activePlant = '2000';  // Initialize from ABAP
        
        window.activeFilters = new Set(["casegood"]);
        window.updateAreaFilterVisibility = function(plant) {
            $('.status-filter-btn').hide();
            $('#btnFilter_casegood').show();
        };
        
        window.activeFilters = new Set(["ALL"]);  // Global for onclick access
        // Initialize area filter visibility based on current plant
        window.updateAreaFilterVisibility = function(plant) {
            // Define which areas belong to which plant
            const plant1000Areas = ['sawmill', 'paneling', 'WW', 'metal', 'office'];
            const plant2000Areas = ['metal', 'casegood', 'chair', 'finishing', 'packing', 'fwh', 'office'];
            const plant3000Areas = ['metal', 'casegood', 'WW', 'packing', 'fwh', 'office'];

            // Hide all area filter buttons first
            $('.status-filter-btn').hide();

            // Show buttons based on plant
            if (plant === '1000') {
                $('#btnFilter_ALL').show();
                plant1000Areas.forEach(area => $('#btnFilter_' + area).show());
            } else if (plant === '2000') {
                $('#btnFilter_ALL').show();
                plant2000Areas.forEach(area => $('#btnFilter_' + area).show());
            } else if (plant === '3000') {
                $('#btnFilter_ALL').show();
                plant3000Areas.forEach(area => $('#btnFilter_' + area).show());
            } else {
                // ALL - show all
                $('.status-filter-btn').show();
            }
        };
        
        // Call immediately after definition
        window.updateAreaFilterVisibility(window.activePlant);
        // --- GLOBAL VARIABLES ---
        $(document).ready(function() {
            syncQuickPeriodDropdown();
            // Apply minus 25 mins globally before anything else!
            applyTimeAdjustments();

            // Clean BPK prefix dynamically for elements with req-name-value class
            $('.req-name-value').each(function() {
                let text = $(this).text().trim();
                $(this).text(text.replace(/^BPK\s+/i, '').replace(/^BAPAK\s+/i, ''));
            });

            // Calculate Outstanding Logic
            let totalCreated = parseInt('0'.replace(/\D/g, '')) || 0;
            let totalCompleted = parseInt('0'.replace(/\D/g, '')) || 0;
            $('#calc_outstanding').text(totalCreated - totalCompleted);

            buildMekanikOptions();

            if ($('#kanbanBoard').length) {
                window.updateAreaFilterVisibility(window.activePlant);
                updateFilterButtonsUI();
                applyFilters();
            }

            // --- Format Rupiah numbers ---
            $('.format-rupiah').each(function() {
                let val = $(this).text().trim();
                let num = parseFloat(val.replace(/[^\d.-]/g, ''));
                if (!isNaN(num)) {
                    $(this).text('Rp ' + num.toLocaleString('id-ID'));
                }
            });

            // --- Initialize DataTables on non-dashboard tabs ---
            let currentTab = 'CNC_SUITE';

            if (currentTab === 'FINANSIAL') {
                initFinancialCharts();
                if ($('#finCostTable').length) {
                    var finTable = $('#finCostTable').DataTable({
                        "pageLength": 10,
                        "order": [[6, 'desc']],
                        "dom": 'rt<"p-4 border-t border-slate-100 bg-slate-50/70 flex flex-col sm:flex-row items-center justify-between gap-3 text-xs font-medium text-slate-500"ip>',
                        "language": {
                            "emptyTable": "No cost detail data available.",
                            "info": "Menampilkan <span class='font-bold text-slate-700'>_START_</span> - <span class='font-bold text-slate-700'>_END_</span> dari <span class='font-bold text-slate-700'>_TOTAL_</span> Work Order",
                            "infoEmpty": "Menampilkan 0 data",
                            "paginate": {
                                "first": "Awal",
                                "last": "Akhir",
                                "next": "Next <i class='fas fa-chevron-right ml-1'></i>",
                                "previous": "<i class='fas fa-chevron-left mr-1'></i> Prev"
                            }
                        }
                    });
                    $('#finCostSearchInput').on('keyup input', function() {
                        finTable.search(this.value).draw();
                    });
                }
            }

            if (currentTab === 'RELIABILITY') {
                initReliabilityCharts();
                if ($('#wcTable').length > 0) {
                    window.wcTableInstance = $('#wcTable').DataTable({
                        "dom": 'rt<"p-4 lg:px-6 lg:py-4 border-t border-slate-200 bg-slate-50 flex flex-col sm:flex-row items-center justify-between gap-4"ip>',
                        "pageLength": 10,
                        "ordering": true,
                        "order": [[2, "desc"], [4, "desc"]],
                        "columnDefs": [
                            { "targets": [2, 3, 4, 5,
                                          6, 7, 8], "type": "num" }
                        ],
                        "info": true,
                        "lengthChange": false,
                        "responsive": false,
                        "scrollX": true,
                        "language": {
                            "emptyTable": "Tidak ada data Work Center pada filter ini.",
                            "info": "Menampilkan <span class='font-bold text-slate-800'>_START_</span> - <span class='font-bold text-slate-800'>_END_</span> dari <span class='font-bold text-slate-800'>_TOTAL_</span> Work Center",
                            "infoEmpty": "Menampilkan 0 data",
                            "paginate": { "first": "Awal", "last": "Akhir", "next": "Next <i class='fas fa-chevron-right ml-1'></i>", "previous": "<i class='fas fa-chevron-left mr-1'></i> Prev" }
                        }
                    });

                    $('#searchWcTable').on('keyup', function() { window.wcTableInstance.search(this.value).draw(); });
                }
            }

            if (currentTab === 'PROCEDURE') {
                initPMCharts();
                if ($('#pmTable').length) {
                    $('#pmTable').DataTable({ pageLength: 10, dom: `<"flex justify-between items-center mb-2"<"text-[10px] font-bold text-slate-500"i><"text-[10px]"p>>t<"flex justify-between items-center mt-2"<"text-[10px] font-bold text-slate-500"i><"text-[10px]"p>>` });
                }
                if ($('#pmOverdueTable').length) {
                    $('#pmOverdueTable').DataTable({ pageLength: 10, order: [[4, 'desc']], dom: `<"flex justify-between items-center mb-2"<"text-[10px] font-bold text-slate-500"i><"text-[10px]"p>>t<"flex justify-between items-center mt-2"<"text-[10px] font-bold text-slate-500"i><"text-[10px]"p>>` });
                }
            }

            if (currentTab === 'PERFORMANCE') {
                initPerformanceCharts();
                if ($('#perfTable').length) {
                    $('#perfTable').DataTable({ pageLength: 10, order: [[2, 'desc'], [3, 'desc']], dom: `<"flex justify-between items-center mb-2"<"text-[10px] font-bold text-slate-500"i><"text-[10px]"p>>t<"flex justify-between items-center mt-2"<"text-[10px] font-bold text-slate-500"i><"text-[10px]"p>>`, columnDefs: [{ targets: 0, orderable: false }] });
                }
            }

            if (currentTab === 'REQUEST') {
                // Kanban board - no DataTable needed
                // Initialize req status filter
                window.reqActiveFilter = 'ALL';
            }

            (function applySearchParamFromUrl() {
                const urlParams = new URLSearchParams(window.location.search);
                const searchParam = urlParams.get('search');
                if (!searchParam) return;

                $('#globalSearch').val(searchParam);

                if ($('#kanbanBoard').length) applyFilters();

                setTimeout(function() {
                    const target = document.querySelector('.wo-card[data-aufnr="' + searchParam + '"]');
                    if (target) {
                        target.scrollIntoView({ behavior: 'smooth', block: 'center' });
                        target.classList.add('ring-2', 'ring-offset-1', 'ring-blue-500');
                        if (typeof openSidebarFromCard === 'function') {
                            openSidebarFromCard(target);
                        }
                        setTimeout(function() {
                            target.classList.remove('ring-2', 'ring-offset-1', 'ring-blue-500');
                        }, 3000);
                    }
                }, 400);
            })();

            $('#globalSearch').on('keyup input', function() {
                if ($('#kanbanBoard').length) {
                    applyFilters();
                }
                // DataTables search for non-kanban tabs (RELIABILITY, FINANSIAL, PROCEDURE, PERFORMANCE)
                var searchVal = $(this).val();
                $('table.dataTable').each(function() {
                    var dt = $(this).DataTable();
                    if (dt) dt.search(searchVal).draw();
                });
            });
        });

        // ==========================================
        // MODAL PERFORMA & BREAKDOWN TERBANYAK
        // ==========================================
        let currentModalType = '';

        function openRankModal(type) {
            showLoading('Memuat Ranking Mesin...', 'Menyiapkan data availability...');
            setTimeout(() => {
                currentModalType = type;
                const modal = document.getElementById('rankModal');
                const modalCard = document.getElementById('rankModalCard');
                const modalIcon = document.getElementById('rankModalIcon');
                const modalTitle = document.getElementById('rankModalTitle');
                const modalSubtitle = document.getElementById('rankModalSubtitle');
                const modalContent = document.getElementById('rankModalContent');
                const modalCount = document.getElementById('rankModalCount');
                const searchInput = document.getElementById('modalSearchInput');

                if (searchInput) searchInput.value = '';

                if (type === 'TOP') {
                    modalIcon.className = "w-10 h-10 rounded-xl flex items-center justify-center text-white text-lg shadow-sm bg-emerald-600";
                    modalIcon.innerHTML = '<i class="fas fa-trophy"></i>';
                    modalTitle.innerText = "Top Availability Machine Rankings";
                    modalSubtitle.innerText = "All machines in prime condition (100% Zero Breakdown)";
                    modalContent.innerHTML = document.getElementById('rawTopAllHtml').innerHTML;
                    modalCount.innerText = "Showing 0 machines";
                } else {
                    modalIcon.className = "w-10 h-10 rounded-xl flex items-center justify-center text-white text-lg shadow-sm bg-rose-600";
                    modalIcon.innerHTML = '<i class="fas fa-triangle-exclamation"></i>';
                    modalTitle.innerText = "Complete List of Breakdown Machines";
                    modalSubtitle.innerText = "Sorted by highest breakdown incidents & total downtime hours";
                    modalContent.innerHTML = document.getElementById('rawWorstAllHtml').innerHTML;
                    modalCount.innerText = "Showing 0 machines";
                }

                modal.classList.remove('hidden');
                modal.classList.add('flex');
                setTimeout(() => {
                    modal.classList.remove('opacity-0');
                    modalCard.classList.remove('scale-95');
                    modalCard.classList.add('scale-100');
                    hideLoading();
                }, 40);
            }, 120);
        }

        function closeRankModal() {
            const modal = document.getElementById('rankModal');
            const modalCard = document.getElementById('rankModalCard');
            modal.classList.add('opacity-0');
            modalCard.classList.remove('scale-100');
            modalCard.classList.add('scale-95');
            setTimeout(() => {
                modal.classList.remove('flex');
                modal.classList.add('hidden');
            }, 200);
        }

        function filterModalItems() {
            const query = (document.getElementById('modalSearchInput').value || '').toUpperCase();
            const items = document.querySelectorAll('#rankModalContent .rank-modal-item');
            let visibleCount = 0;

            items.forEach(function(el) {
                const name = (el.getAttribute('data-name') || '').toUpperCase();
                const code = (el.getAttribute('data-code') || '').toUpperCase();
                if (name.includes(query) || code.includes(query)) {
                    el.style.display = 'flex';
                    visibleCount++;
                } else {
                    el.style.display = 'none';
                }
            });

            document.getElementById('rankModalCount').innerText = "Showing " + visibleCount + " machines";
        }

        function jumpToFullTable() {
            closeRankModal();
            setTimeout(() => {
                const target = document.getElementById('searchWcTable');
                if (target) {
                    target.scrollIntoView({ behavior: 'smooth', block: 'center' });
                    target.focus();
                }
            }, 250);
        }

        // ==========================================
        // MODAL DETAIL COMPLETED WO PER TEKNISI
        // ==========================================
        window.tekWoDataMap = {}{};
        window.woProcData = {}{};

        function openTechnicianWoModal(nik, nama, totalCount) {
            showLoading('Memuat Detail Teknisi...', 'Menyiapkan riwayat Work Order...');
            setTimeout(() => {
                const modal = document.getElementById('tekWoModal');
                const modalCard = document.getElementById('tekWoModalCard');
                const title = document.getElementById('tekWoModalTitle');
                const subtitle = document.getElementById('tekWoModalSubtitle');
                const container = document.getElementById('tekWoModalContent');
                const searchInput = document.getElementById('tekWoSearchInput');
                const badgeCount = document.getElementById('tekWoBadgeCount');
                const footerCount = document.getElementById('tekWoFooterCount');

            if (searchInput) searchInput.value = '';

            title.innerText = nama;
            subtitle.innerText = 'Details ' + (totalCount || 0) + ' Completed Work Orders';
            badgeCount.innerText = (totalCount || 0) + ' WOs';

            const rawItems = window.tekWoDataMap[nik] || [];
            const items = rawItems.slice().sort((a, b) => {
                const durA = parseFloat(a.dur) || 0;
                const durB = parseFloat(b.dur) || 0;
                if (durB !== durA) return durB - durA;
                return (b.aufnr || '').localeCompare(a.aufnr || '');
            });
            if (items.length === 0) {
                container.innerHTML = `
                    <div class="p-8 text-center text-slate-400 flex flex-col items-center justify-center gap-2">
                        <i class="fas fa-inbox text-3xl opacity-40"></i>
                        <p class="text-xs font-bold">No Completed WO details found for this technician in the selected date rangeerpilih.</p>
                    </div>
                `;
                footerCount.innerText = 'Showing 0 work orders';
            } else {
                let html = '';
                items.forEach((wo) => {
                    let typeBadgeClass = 'bg-blue-50 text-blue-700 border-blue-200';
                    let typeIcon = 'fa-wrench';
                    if (wo.auart === 'Z001') {
                        typeBadgeClass = 'bg-rose-50 text-rose-700 border-rose-200';
                        typeIcon = 'fa-triangle-exclamation';
                    } else if (wo.auart === 'Z002') {
                        typeBadgeClass = 'bg-emerald-50 text-emerald-700 border-emerald-200';
                        typeIcon = 'fa-calendar-check';
                    } else if (wo.auart === 'Z004') {
                        typeBadgeClass = 'bg-purple-50 text-purple-700 border-purple-200';
                        typeIcon = 'fa-arrows-split-up-and-left';
                    }

                    let assetTxt = '';
                    const cleanEq = (wo.equnr || '').replace(/^0+/, '');
                    if (wo.eqktx && wo.eqktx !== '-' && cleanEq) {
                        assetTxt = `${wo.eqktx} <span class="text-slate-400 font-mono text-[10px] font-normal">(#${cleanEq})</span>`;
                    } else if (wo.eqktx && wo.eqktx !== '-') {
                        assetTxt = wo.eqktx;
                    } else if (cleanEq) {
                        assetTxt = `Machine #${cleanEq}`;
                    }

                    const targetPlant = wo.plant || '2000';
                    const plantLabel = targetPlant === '1000' ? 'KMI 1' : (targetPlant === '2000' ? 'KMI 2' : (targetPlant === '3000' ? 'KMI 3' : ''));
                    const plantBadge = plantLabel ? `<span class="px-1.5 py-0.5 rounded text-[9px] font-black uppercase tracking-wider bg-slate-100 text-slate-600 border border-slate-300 flex items-center gap-1"><i class="fas fa-industry text-[8px] text-slate-400"></i>${plantLabel}</span>` : '';

                    const startDate = document.querySelector('input[name="filter_start"]')?.value || '';
                    const endDate = document.querySelector('input[name="filter_end"]')?.value || '';
                    let woUrl = 'viewer.htm?tab=WORKORDER&plant=' + encodeURIComponent(targetPlant) + '&search=' + encodeURIComponent(wo.aufnr);
                    if (startDate) woUrl += '&filter_start=' + encodeURIComponent(startDate);
                    if (endDate) woUrl += '&filter_end=' + encodeURIComponent(endDate);

                    html += `
                    <div class="tek-wo-item p-3.5 rounded-xl bg-white hover:bg-slate-50/80 border border-slate-200/80 hover:border-blue-300 transition-all flex flex-col sm:flex-row sm:items-center justify-between gap-3 group shadow-2xs"
                         data-aufnr="${wo.aufnr}" data-ktext="${wo.ktext}" data-asset="${wo.eqktx || ''} ${cleanEq}" data-type="${wo.auart_txt}" data-plant="${targetPlant}">
                        <div class="min-w-0 flex-1">
                            <div class="flex items-center gap-2 flex-wrap mb-1">
                                <span class="font-mono font-black text-xs text-slate-800">#${wo.aufnr}</span>
                                ${plantBadge}
                                <span class="px-2 py-0.5 rounded-md text-[10px] font-extrabold border ${typeBadgeClass} flex items-center gap-1">
                                    <i class="fas ${typeIcon} text-[9px]"></i> ${wo.auart_txt}
                                </span>
                                ${wo.date && wo.date !== '-' ? `<span class="text-[11px] text-slate-400 font-medium"><i class="far fa-clock mr-1"></i>${wo.date}</span>` : ''}
                            </div>
                            <h4 class="text-xs font-bold text-slate-800 leading-snug group-hover:text-blue-600 transition-colors">${wo.ktext}</h4>
                            ${assetTxt ? `<p class="text-[11px] text-slate-500 font-medium mt-1 flex items-center gap-1.5 truncate"><i class="fas fa-cog text-slate-400 text-[10px]"></i> ${assetTxt}</p>` : ''}
                        </div>
                        <div class="flex sm:flex-col items-center sm:items-end justify-between sm:justify-center gap-2 shrink-0 border-t sm:border-t-0 pt-2 sm:pt-0 border-slate-100">
                            <span class="font-mono font-black text-xs text-indigo-700 bg-indigo-50 border border-indigo-100 px-2.5 py-1 rounded-lg">
                                ${wo.dur} Jam
                            </span>
                            <a href="${woUrl}" target="_blank"
                               onclick="document.cookie = 'ACTIVE_PLANT=' + encodeURIComponent('${targetPlant}') + '; path=/; max-age=86400';"
                               class="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-bold bg-blue-600 hover:bg-blue-700 text-white shadow-xs hover:shadow transition-all group/btn">
                               <span>Detail WO</span>
                               <i class="fas fa-arrow-up-right-from-square text-[9px] group-hover/btn:translate-x-0.5 group-hover/btn:-translate-y-0.5 transition-transform"></i>
                            </a>
                        </div>
                    </div>`;
                });
                container.innerHTML = html;
                footerCount.innerText = 'Showing ' + items.length + ' work orders';
            }

            modal.classList.remove('hidden');
            modal.classList.add('flex');
            setTimeout(() => {
                modal.classList.remove('opacity-0');
                modalCard.classList.remove('scale-95');
                modalCard.classList.add('scale-100');
                hideLoading();
            }, 30);
            }, 120);
        }

        function closeTechnicianWoModal() {
            const modal = document.getElementById('tekWoModal');
            const modalCard = document.getElementById('tekWoModalCard');
            modal.classList.add('opacity-0');
            modalCard.classList.remove('scale-100');
            modalCard.classList.add('scale-95');
            setTimeout(() => {
                modal.classList.remove('flex');
                modal.classList.add('hidden');
            }, 200);
        }

        function filterTekWoItems() {
            const query = (document.getElementById('tekWoSearchInput').value || '').toUpperCase();
            const items = document.querySelectorAll('#tekWoModalContent .tek-wo-item');
            let visibleCount = 0;

            items.forEach(function(el) {
                const aufnr = (el.getAttribute('data-aufnr') || '').toUpperCase();
                const ktext = (el.getAttribute('data-ktext') || '').toUpperCase();
                const asset = (el.getAttribute('data-asset') || '').toUpperCase();
                const type = (el.getAttribute('data-type') || '').toUpperCase();
                if (aufnr.includes(query) || ktext.includes(query) || asset.includes(query) || type.includes(query)) {
                    el.style.display = 'flex';
                    visibleCount++;
                } else {
                    el.style.display = 'none';
                }
            });

            document.getElementById('tekWoFooterCount').innerText = 'Showing ' + visibleCount + ' work orders';
        }

        // ==========================================
        // MODAL DETAIL BREAKDOWN WO PER MESIN (RELIABILITY)
        // ==========================================
        window.eqWoDataMap = {}{};

        function openEquipmentWoModal(cleanEq, eqName, arbpl, totalCount) {
            const modal = document.getElementById('eqWoModal');
            const modalCard = document.getElementById('eqWoModalCard');
            const title = document.getElementById('eqWoModalTitle');
            const subtitle = document.getElementById('eqWoModalSubtitle');
            const container = document.getElementById('eqWoModalContent');
            const searchInput = document.getElementById('eqWoSearchInput');
            const badgeCount = document.getElementById('eqWoBadgeCount');
            const footerCount = document.getElementById('eqWoFooterCount');

            if (!modal) return;
            if (searchInput) searchInput.value = '';

            title.innerText = eqName || 'Machine Breakdown';
            const arbplTxt = arbpl ? `Work Center: ${arbpl} &bull; ` : '';
            subtitle.innerHTML = `${arbplTxt}Details ${totalCount || 0} Insiden Breakdown`;
            if (badgeCount) badgeCount.innerText = `${totalCount || 0} Breakdown`;

            const cleanKey = (cleanEq || '').replace(/^0+/, '');
            const dataMap = window.eqWoDataMap || {};
            const rawItems = dataMap[cleanKey] || dataMap[cleanEq] || [];

            const items = rawItems.slice().sort((a, b) => {
                const durA = parseFloat(a.dur) || 0;
                const durB = parseFloat(b.dur) || 0;
                if (durB !== durA) return durB - durA;
                return (b.aufnr || '').localeCompare(a.aufnr || '');
            });

            if (items.length === 0) {
                container.innerHTML = `
                    <div class="p-8 text-center text-slate-400 flex flex-col items-center justify-center gap-2">
                        <i class="fas fa-circle-check text-3xl text-emerald-400 opacity-60"></i>
                        <p class="text-xs font-bold text-slate-600">No specific breakdown details recorded for this machine ini pada rentang filter saat ini.</p>
                    </div>
                `;
                if (footerCount) footerCount.innerText = 'Showing 0 incidents';
            } else {
                let html = '';
                items.forEach((wo) => {
                    const isAct = (wo.is_act == 1 || wo.is_act === true || wo.is_act === '1');
                    const actBadge = isAct
                        ? `<span class="px-2 py-0.5 rounded-md text-[10px] font-black border bg-rose-100 text-rose-800 border-rose-300 flex items-center gap-1"><span class="w-1.5 h-1.5 rounded-full bg-rose-500 animate-pulse"></span>Aktif</span>`
                        : `<span class="px-2 py-0.5 rounded-md text-[10px] font-bold border bg-emerald-50 text-emerald-700 border-emerald-200 flex items-center gap-1"><i class="fas fa-check text-[9px]"></i>Completed</span>`;

                    const catBadge = wo.cat_name ? `<span class="px-2 py-0.5 rounded-md text-[10px] font-bold border bg-slate-100 text-slate-600 border-slate-200">${wo.cat_name}</span>` : '';
                    const subKatBadge = (wo.sub_kat && wo.sub_kat.trim() !== '') ? `<span class="px-2 py-0.5 rounded-md text-[10px] font-bold border bg-indigo-50 text-indigo-700 border-indigo-200 flex items-center gap-1"><i class="fas fa-tag text-[8px] text-indigo-500"></i>${wo.sub_kat}</span>` : '';
                    const catatanHtml = (wo.catatan && wo.catatan.trim() !== '') ? `<p class="text-[11px] text-amber-800 bg-amber-50 border border-amber-200/80 rounded-lg px-2.5 py-1 mt-1.5 font-medium flex items-center gap-1.5"><i class="fas fa-wrench text-[10px] text-amber-500 shrink-0"></i><span>${wo.catatan}</span></p>` : '';

                    let woNoHtml = '';
                    let detailBtnHtml = '';
                    if (wo.aufnr) {
                        woNoHtml = `<span class="font-mono font-black text-xs text-slate-800">#${wo.aufnr}</span>`;
                        if (wo.qmnum) {
                            woNoHtml += `<span class="text-[10px] font-mono text-slate-400 font-medium">(Notif #${wo.qmnum})</span>`;
                        }
                        const targetPlant = wo.plant || '2000';
                        const startDate = document.querySelector('input[name="filter_start"]')?.value || '';
                        const endDate = document.querySelector('input[name="filter_end"]')?.value || '';
                        let woUrl = 'viewer.htm?tab=WORKORDER&plant=' + encodeURIComponent(targetPlant) + '&search=' + encodeURIComponent(wo.aufnr);
                        if (startDate) woUrl += '&filter_start=' + encodeURIComponent(startDate);
                        if (endDate) woUrl += '&filter_end=' + encodeURIComponent(endDate);
                        detailBtnHtml = `
                            <a href="${woUrl}" target="_blank"
                               class="inline-flex items-center gap-1 px-2.5 py-1 rounded-lg text-[11px] font-bold bg-blue-600 hover:bg-blue-700 text-white shadow-2xs hover:shadow transition-all">
                               <span>Detail WO</span>
                               <i class="fas fa-arrow-up-right-from-square text-[8px]"></i>
                            </a>
                        `;
                    } else if (wo.qmnum) {
                        woNoHtml = `<span class="font-mono font-black text-xs text-amber-700 bg-amber-50 border border-amber-200 px-1.5 py-0.5 rounded">Notif #${wo.qmnum}</span>`;
                    }

                    html += `
                    <div class="eq-wo-item p-3.5 rounded-xl bg-white hover:bg-rose-50/40 border border-slate-200/80 hover:border-rose-300 transition-all flex flex-col sm:flex-row sm:items-center justify-between gap-3 group shadow-2xs"
                         data-aufnr="${wo.aufnr || ''}" data-qmnum="${wo.qmnum || ''}" data-ktext="${wo.ktext || ''}" data-cat="${wo.cat_name || ''}" data-tech="${wo.tech || ''}">
                        <div class="min-w-0 flex-1">
                            <div class="flex items-center gap-2 flex-wrap mb-1">
                                ${woNoHtml}
                                <span class="px-2 py-0.5 rounded-md text-[10px] font-extrabold border bg-rose-50 text-rose-700 border-rose-200 flex items-center gap-1">
                                    <i class="fas fa-triangle-exclamation text-[9px]"></i> Breakdown
                                </span>
                                ${actBadge}
                                ${catBadge}
                                ${subKatBadge}
                                ${wo.date && wo.date !== '-' ? `<span class="text-[11px] text-slate-400 font-medium"><i class="far fa-clock mr-1"></i>${wo.date}</span>` : ''}
                            </div>
                            <h4 class="text-xs font-bold text-slate-800 leading-snug group-hover:text-rose-600 transition-colors">${wo.ktext}</h4>
                            ${catatanHtml}
                            <p class="text-[11px] text-slate-600 font-semibold mt-1 flex items-center gap-1.5">
                                <i class="fas fa-user-gear text-slate-400 text-[10px]"></i>
                                <span class="text-slate-700">${wo.tech && wo.tech !== '-' ? wo.tech : 'Unassigned'}</span>
                            </p>
                        </div>
                        <div class="flex sm:flex-col items-center sm:items-end justify-between sm:justify-center gap-2 shrink-0 border-t sm:border-t-0 pt-2 sm:pt-0 border-slate-100">
                            <span class="font-mono font-black text-xs text-rose-700 bg-rose-50 border border-rose-100 px-2.5 py-1 rounded-lg">
                                ${wo.dur} Jam
                            </span>
                            ${detailBtnHtml}
                        </div>
                    </div>`;
                });
                container.innerHTML = html;
                if (footerCount) footerCount.innerText = 'Showing ' + items.length + ' breakdown incidents';
            }

            modal.classList.remove('hidden');
            modal.classList.add('flex');
            setTimeout(() => {
                modal.classList.remove('opacity-0');
                if (modalCard) {
                    modalCard.classList.remove('scale-95');
                    modalCard.classList.add('scale-100');
                }
            }, 10);
        }

        function closeEquipmentWoModal() {
            const modal = document.getElementById('eqWoModal');
            const modalCard = document.getElementById('eqWoModalCard');
            if (!modal) return;
            modal.classList.add('opacity-0');
            if (modalCard) {
                modalCard.classList.remove('scale-100');
                modalCard.classList.add('scale-95');
            }
            setTimeout(() => {
                modal.classList.remove('flex');
                modal.classList.add('hidden');
            }, 200);
        }

        function filterEqWoItems() {
            const query = (document.getElementById('eqWoSearchInput')?.value || '').toUpperCase();
            const items = document.querySelectorAll('#eqWoModalContent .eq-wo-item');
            let visibleCount = 0;

            items.forEach(function(el) {
                const aufnr = (el.getAttribute('data-aufnr') || '').toUpperCase();
                const qmnum = (el.getAttribute('data-qmnum') || '').toUpperCase();
                const ktext = (el.getAttribute('data-ktext') || '').toUpperCase();
                const cat = (el.getAttribute('data-cat') || '').toUpperCase();
                const tech = (el.getAttribute('data-tech') || '').toUpperCase();
                if (aufnr.includes(query) || qmnum.includes(query) || ktext.includes(query) || cat.includes(query) || tech.includes(query)) {
                    el.style.display = 'flex';
                    visibleCount++;
                } else {
                    el.style.display = 'none';
                }
            });

            const footerCount = document.getElementById('eqWoFooterCount');
            if (footerCount) footerCount.innerText = 'Showing ' + visibleCount + ' breakdown incidents';
        }

        // ============================================================
        // QUICK PERIOD SELECTOR & DATE HELPERS
        // ============================================================
        function fmtDateYMD(d) {
            var y = d.getFullYear();
            var m = ('0' + (d.getMonth() + 1)).slice(-2);
            var day = ('0' + d.getDate()).slice(-2);
            return y + '-' + m + '-' + day;
        }

        function applyQuickPeriod(val) {
            if (!val || val === 'custom') return;
            var fStart = document.querySelector('input[name="filter_start"]');
            var fEnd = document.querySelector('input[name="filter_end"]');
            if (!fStart || !fEnd) return;

            var sStr = '', eStr = '';
            var curYear = new Date().getFullYear();

            if (val === 'ytd') {
                var endD = new Date();
                var startD = new Date(curYear, 0, 1);
                sStr = fmtDateYMD(startD);
                eStr = fmtDateYMD(endD);
            } else if (val === 'rolling') {
                var endD = new Date();
                var startD = new Date();
                startD.setDate(endD.getDate() - 30);
                sStr = fmtDateYMD(startD);
                eStr = fmtDateYMD(endD);
            } else if (val.indexOf('m') === 0) {
                var mIdx = parseInt(val.substring(1), 10);
                var startD = new Date(curYear, mIdx - 1, 1);
                var endD = new Date(curYear, mIdx, 0);
                sStr = fmtDateYMD(startD);
                eStr = fmtDateYMD(endD);
            } else if (val === 'year') {
                var startD = new Date(curYear, 0, 1);
                var endD = new Date(curYear, 11, 31);
                sStr = fmtDateYMD(startD);
                eStr = fmtDateYMD(endD);
            }

            if (sStr && eStr) {
                fStart.value = sStr;
                fEnd.value = eStr;
                if (typeof handleViewerFilterSubmit === 'function') {
                    handleViewerFilterSubmit(fStart.form);
                }
                if (typeof showLoading === 'function') showLoading();
                fStart.form.submit();
            }
        }

        function onManualDateChange() {
            var sel = document.getElementById('quickPeriodSelect');
            if (sel) sel.value = 'custom';
        }

                function exportViewerDataToExcel() {
            showLoading('Mengekspor ke Excel...', 'Menyiapkan file spreadsheet...');
            setTimeout(function() {
                var activeTab = 'CNC_SUITE';
                var cards = document.querySelectorAll('.wo-card');

                if (cards && cards.length > 0 &&
                    (activeTab === 'DASHBOARD' || activeTab === 'WORKORDER' ||
                     activeTab === 'OPERASIONAL')) {
                    var excelData = [];
                    var idx = 1;
                    cards.forEach(function(card) {
                        if (card.offsetParent !== null) {
                            excelData.push({
                                'No': idx++,
                                'No. Work Order': card.getAttribute('data-aufnr') ?
                                    ('#' + card.getAttribute('data-aufnr')) : '-',
                                'Deskripsi': card.getAttribute('data-ktext') || '-',
                                'Area Kanban': card.getAttribute('data-area') || '-',
                                'Status': card.getAttribute('data-status') || '-',
                                'Requester': card.getAttribute('data-requester') || '-',
                                'Technician': card.getAttribute('data-teknisi') || '-',
                                'Start Time': card.getAttribute('data-start') || '-',
                                'End Time': card.getAttribute('data-end') || '-',
                                'Durasi Kerja':
                                    card.getAttribute('data-durasi') || '-',
                                'Durasi Purch':
                                    card.getAttribute('data-durasi-purch') || '-',
                                'Tipe WO': card.getAttribute('data-wo-type') || '-',
                                'Lokasi (TPLNR)': card.getAttribute('data-tplnr') || '-',
                                'No. Equipment': card.getAttribute('data-equnr') || '-',
                                'No. Inventaris': card.getAttribute('data-invnr') || '-',
                                'Nama Equipment': card.getAttribute('data-eqktx') || '-',
                                'Notif Time': card.getAttribute('data-notif-time') || '-'
                            });
                        }
                    });

                    if (excelData.length === 0) {
                        hideLoading();
                        Swal.fire({
                            icon: 'warning',
                            title: 'Data Kosong',
                            text: 'Tidak ada data kartu yang tampil sesuai filter.',
                            confirmButtonColor: '#059669'
                        });
                        return;
                    }

                    var plantC = (typeof getCookie === 'function' ?
                                  getCookie('ACTIVE_PLANT') : '') || '2000';
                    var dStr = new Date().toISOString().slice(0, 10);
                    var fName = 'Viewer_WO_' + plantC + '_' +
                                dStr + '.xlsx';

                    if (typeof XLSX !== 'undefined') {
                        var ws = XLSX.utils.json_to_sheet(excelData);
                        ws['!cols'] = [
                            { wch: 6 },  { wch: 18 }, { wch: 45 }, { wch: 15 },
                            { wch: 15 }, { wch: 20 }, { wch: 22 }, { wch: 18 },
                            { wch: 18 }, { wch: 18 }, { wch: 18 }, { wch: 12 },
                            { wch: 20 }, { wch: 16 }, { wch: 18 }, { wch: 30 },
                            { wch: 18 }
                        ];
                        var wb = XLSX.utils.book_new();
                        XLSX.utils.book_append_sheet(wb, ws, 'Work Orders');
                        XLSX.writeFile(wb, fName);
                    } else {
                        var keys = Object.keys(excelData[0]);
                        var csv = '\uFEFF' + keys.join(';') + '\r\n';
                        excelData.forEach(function(r) {
                            var l = keys.map(function(k) {
                                var val = '' + (r[k] || '');
                                return '"' + val.replace(/"/g, '""') + '"';
                            }).join(';');
                            csv += l + '\r\n';
                        });
                        var blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
                        var a = document.createElement('a');
                        a.href = URL.createObjectURL(blob);
                        a.download = fName.replace('.xlsx', '.csv');
                        a.click();
                    }

                    hideLoading();
                    Swal.fire({
                        icon: 'success',
                        title: 'Expor
                              ' data Work Order berhasil di-export.',
                        timer: 2000,
                        showConfirmButton: false
                    });
                    return;
                }

                var tableEl = document.querySelector('table.dataTable') ||
                              document.querySelector('table');
                if (tableEl && typeof XLSX !== 'undefined') {
                    var wb = XLSX.utils.table_to_book(tableEl, { sheet: activeTab });
                    var dStr = new Date().toISOString().slice(0, 10);
                    var fName = 'Viewer_' + activeTab + '_' + dStr + '.xlsx';
                    XLSX.writeFile(wb, fName);
                    hideLoading();
                    Swal.fire({
                        icon: 'success',
                        title: 'Export Berhasil!',
                        text: 'Tabel ' + activeTab +
                              ' berhasil di-export ke Excel.',
                        timer: 2000,
                        showConfirmButton: false
                    });
                } else {
                    hideLoading();
                    Swal.fire({
                        icon: 'info',
                        title: 'Info Export',
                        text: 'Tab ini tidak memiliki data tabel untuk diekspor.',
                        confirmButtonColor: '#059669'
                    });
                }
            }, 80);
        }

        
        function formatIndoDate(dateStr) {
            if (!dateStr) return '';
            var p = dateStr.split('-');
            if (p.length !== 3) return dateStr;
            var mNames = [
                '', 'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
                'Juli', 'Agustus', 'September', 'Oktober', 'November',
                'Desember'
            ];
            var mIdx = parseInt(p[1], 10);
            var mName = mNames[mIdx] || p[1];
            return p[2] + ' ' + mName + ' ' + p[0];
        }

        function downloadChartAsPng(canvasId, title) {
            var canvas = document.getElementById(canvasId);
            if (!canvas) {
                Swal.fire({
                    icon: 'warning',
                    title: 'Grafik Tidak Ditemukan',
                    text: 'Chart element is not ready to download.',
                    confirmButtonColor: '#059669'
                });
                return;
            }

            var chart = (typeof Chart !== 'undefined' && Chart.getChart) ?
                Chart.getChart(canvas) : null;
            var items = [];
            var totalVal = 0;
            var isCost = (canvasId === 'finPieChart');
            var isDur = (canvasId === 'perfDurChart');

            if (chart && chart.data && chart.data.labels &&
                chart.data.labels.length > 0) {
                var labels = chart.data.labels;
                var ds = (chart.data.datasets && chart.data.datasets[0]) || {};
                var dArr = ds.data || [];
                var cArr = ds.backgroundColor || [];

                for (var i = 0; i < labels.length; i++) {
                    totalVal += (Number(dArr[i]) || 0);
                }

                for (var i = 0; i < labels.length; i++) {
                    var v = Number(dArr[i]) || 0;
                    var col = Array.isArray(cArr) ?
                        (cArr[i] || '#3b82f6') : (cArr || '#3b82f6');
                    var pct = (!isDur && totalVal > 0) ?
                        ((v / totalVal) * 100).toFixed(1) : '';
                    items.push({
                        label: String(labels[i]),
                        val: v,
                        pct: pct,
                        color: col
                    });
                }
            } else if (canvasId === 'wcScatterPlot') {
                items = [
                    { label: 'Critical Risk', val: '0',
                      color: '#ef4444' },
                    { label: 'Warning Risk', val: '0',
                      color: '#f59e0b' },
                    { label: 'Normal Risk', val: '0',
                      color: '#3b82f6' },
                    { label: 'Good Health', val: '0',
                      color: '#10b981' }
                ];
            }

            var fStart = document.querySelector('input[name="filter_start"]');
            var fEnd = document.querySelector('input[name="filter_end"]');
            var sVal = fStart ? fStart.value : '';
            var eVal = fEnd ? fEnd.value : '';
            var periodText = (sVal && eVal) ?
                (formatIndoDate(sVal) + ' s/d ' +
                 formatIndoDate(eVal)) :
                'All Date Periods';

            var plantC = (typeof getCookie === 'function' ?
                          getCookie('ACTIVE_PLANT') : '') || '2000';
            var plantLabel = 'Plant ' + plantC;
            if (plantC === '1000') {
                plantLabel = 'Plant 1000 (KMI 1 - Sidoarjo)';
            } else if (plantC === '2000') {
                plantLabel = 'Plant 2000 (KMI 2 - Sidoarjo)';
            } else if (plantC === '3000') {
                plantLabel = 'Plant 3000 (KMI 3 - Semarang)';
            }

            var displayTitle = (title || 'GRAFIK')
                .replace(/^Grafik_/, '')
                .replace(/_/g, ' ')
                .toUpperCase();
            if (canvasId === 'finPieChart') {
                displayTitle = 'ACTUAL COST COMPOSITION (MATERIAL VS LABOR)';
            } else if (canvasId === 'pmChart') {
                displayTitle = 'PM SCHEDULE OVERVIEW';
            } else if (canvasId === 'wcScatterPlot') {
                displayTitle = 'RISK MATRIX (FREKUENSI VS DOWNTIME)';
            } else if (canvasId === 'perfBarChart') {
                displayTitle = 'WORK ORDER COUNT PER TECHNICIAN';
            } else if (canvasId === 'perfDurChart') {
                displayTitle = 'AVERAGE WORK DURATION PER TECHNICIAN (HOURS)';
            } else if (canvasId === 'perfReqChart') {
                displayTitle = 'BREAKDOWN REQUEST TREND';
            }

            var cardWidth = Math.max(canvas.width + 80, 780);
            var padX = 32;
            var headerHeight = 90;
            var chartHeight = canvas.height;
            var statsBoxHeight = 0;

            if (items.length > 0) {
                var rowsCount = Math.ceil(items.length / 2);
                statsBoxHeight = 44 + (rowsCount * 28) + 14;
            }

            var cardHeight = headerHeight + chartHeight + statsBoxHeight + 65;

            var mem = document.createElement('canvas');
            mem.width = cardWidth;
            mem.height = cardHeight;
            var ctx = mem.getContext('2d');

            ctx.fillStyle = '#ffffff';
            ctx.fillRect(0, 0, cardWidth, cardHeight);

            ctx.strokeStyle = '#e2e8f0';
            ctx.lineWidth = 2;
            ctx.strokeRect(1, 1, cardWidth - 2, cardHeight - 2);

            ctx.fillStyle = '#f8fafc';
            ctx.fillRect(2, 2, cardWidth - 4, headerHeight - 4);

            ctx.fillStyle = '#0f172a';
            ctx.font = 'bold 17px "Plus Jakarta Sans", Arial, sans-serif';
            ctx.fillText(displayTitle, padX, 36);

            ctx.fillStyle = '#475569';
            ctx.font = '600 11.5px "Plus Jakarta Sans", Arial, sans-serif';
            var subLine = 'Plant: ' + plantLabel + '   |   Periode: ' +
                          periodText;
            ctx.fillText(subLine, padX, 58);

            ctx.fillStyle = '#eff6ff';
            ctx.strokeStyle = '#bfdbfe';
            ctx.lineWidth = 1;
            var badgeW = 150, badgeH = 24;
            var badgeX = cardWidth - padX - badgeW, badgeY = 22;
            if (ctx.roundRect) {
                ctx.beginPath();
                ctx.roundRect(badgeX, badgeY, badgeW, badgeH, 6);
                ctx.fill();
                ctx.stroke();
            } else {
                ctx.fillRect(badgeX, badgeY, badgeW, badgeH);
                ctx.strokeRect(badgeX, badgeY, badgeW, badgeH);
            }
            ctx.fillStyle = '#1d4ed8';
            ctx.font = 'bold 10px "Plus Jakarta Sans", Arial, sans-serif';
            ctx.fillText('SAP MAINTENANCE REPORT', badgeX + 10, badgeY + 16);

            ctx.strokeStyle = '#e2e8f0';
            ctx.lineWidth = 1;
            ctx.beginPath();
            ctx.moveTo(2, headerHeight);
            ctx.lineTo(cardWidth - 2, headerHeight);
            ctx.stroke();

            var chartX = Math.round((cardWidth - canvas.width) / 2);
            var chartY = headerHeight + 15;
            ctx.drawImage(canvas, chartX, chartY);

            if (items.length > 0) {
                var boxY = chartY + chartHeight + 15;
                var boxW = cardWidth - (padX * 2);

                ctx.fillStyle = '#f8fafc';
                ctx.strokeStyle = '#e2e8f0';
                ctx.lineWidth = 1;
                if (ctx.roundRect) {
                    ctx.beginPath();
                    ctx.roundRect(padX, boxY, boxW, statsBoxHeight, 8);
                    ctx.fill();
                    ctx.stroke();
                } else {
                    ctx.fillRect(padX, boxY, boxW, statsBoxHeight);
                    ctx.strokeRect(padX, boxY, boxW, statsBoxHeight);
                }

                ctx.fillStyle = '#475569';
                ctx.font = 'bold 11px "Plus Jakarta Sans", Arial, sans-serif';
                ctx.fillText('RINGKASAN DATA & ANGKA DETAIL', padX + 16, boxY + 24);

                var totLabel = isCost ?
                    ('TOTAL COST: Rp ' +
                     Math.round(totalVal).toLocaleString('id-ID')) :
                    (isDur ? 'RATA-RATA DURASI KERJA' :
                     ('TOTAL: ' + totalVal.toLocaleString('id-ID') +
                      ' WORK ORDERS'));
                if (canvasId === 'wcScatterPlot') {
                    totLabel = 'MATRIKS RESIKO WORK CENTER';
                }

                ctx.fillStyle = '#0f172a';
                ctx.font = 'bold 11.5px "Plus Jakarta Sans", Arial, sans-serif';
                var totW = ctx.measureText(totLabel).width;
                ctx.fillText(totLabel, padX + boxW - totW - 16, boxY + 24);

                ctx.strokeStyle = '#e2e8f0';
                ctx.beginPath();
                ctx.moveTo(padX + 12, boxY + 34);
                ctx.lineTo(padX + boxW - 12, boxY + 34);
                ctx.stroke();

                var colW = (boxW - 32) / 2;
                for (var idx = 0; idx < items.length; idx++) {
                    var itm = items[idx];
                    var colIdx = idx % 2;
                    var rowIdx = Math.floor(idx / 2);
                    var itmX = padX + 16 + (colIdx * colW);
                    var itmY = boxY + 54 + (rowIdx * 28);

                    ctx.fillStyle = itm.color || '#3b82f6';
                    ctx.beginPath();
                    ctx.arc(itmX + 6, itmY - 4, 5, 0, 2 * Math.PI);
                    ctx.fill();

                    ctx.fillStyle = '#334155';
                    ctx.font = '600 12px "Plus Jakarta Sans", Arial, sans-serif';
                    var lblStr = itm.label + ': ';
                    ctx.fillText(lblStr, itmX + 18, itmY);
                    var lblW = ctx.measureText(lblStr).width;

                    var valFormatted = '';
                    if (isCost) {
                        valFormatted = 'Rp ' +
                            Math.round(itm.val).toLocaleString('id-ID');
                    } else if (isDur) {
                        valFormatted = itm.val + ' Jam';
                    } else if (itm.pct !== undefined && itm.pct !== '') {
                        valFormatted = itm.val.toLocaleString('id-ID') +
                            ' WO (' + itm.pct + '%)';
                    } else {
                        valFormatted = itm.val + ' WC';
                    }

                    ctx.fillStyle = '#0f172a';
                    ctx.font = 'bold 12px "Plus Jakarta Sans", Arial, sans-serif';
                    ctx.fillText(valFormatted, itmX + 18 + lblW, itmY);
                }
            }

            var nowStr = new Date().toISOString().slice(0, 10);
            ctx.fillStyle = '#94a3b8';
            ctx.font = '500 10px "Plus Jakarta Sans", Arial, sans-serif';
            ctx.fillText('Generated on ' + nowStr +
                         ' • PT Kayu Mebel Indonesia (Fiori Maintenance)',
                         padX, cardHeight - 14);

            var dStr = new Date().toISOString().slice(0, 10);
            var safeTitle = (title || 'Grafik_' + canvasId)
                .replace(/[^a-zA-Z0-9_-]/g, '_');
            var fName = safeTitle + '_Plant_' + plantC + '_' + dStr + '.png';

            var a = document.createElement('a');
            a.href = mem.toDataURL('image/png', 1.0);
            a.download = fName;
            document.body.appendChild(a);
            a.click();
            document.body.removeChild(a);

            if (typeof Swal !== 'undefined') {
                Swal.fire({
                    icon: 'success',
                    title: 'Grafik Berhasil Diunduh!',
                    text: fName + ' saved successfully with complete information.',
                    timer: 2000,
                    showConfirmButton: false
                });
            }
        }

        function syncQuickPeriodDropdown() {
            var sel = document.getElementById('quickPeriodSelect');
            var fStart = document.querySelector('input[name="filter_start"]');
            var fEnd = document.querySelector('input[name="filter_end"]');
            if (!sel || !fStart || !fEnd) return;

            var s = fStart.value;
            var e = fEnd.value;
            if (!s || !e) return;

            var curYear = new Date().getFullYear();
            var todayStr = fmtDateYMD(new Date());

            // YTD: dari 1 Jan tahun berjalan s/d hari ini / tanggal saat ini
            var isEndToday = (e === todayStr || Math.abs(new Date(e) - new Date(todayStr)) <= 86400000 * 2);
            if (s === curYear + '-01-01' && isEndToday) {
                sel.value = 'ytd';
                return;
            }

            if (s === curYear + '-01-01' && e === curYear + '-12-31') {
                sel.value = 'year';
                return;
            }

            for (var m = 1; m <= 12; m++) {
                var mStr = ('0' + m).slice(-2);
                var startM = curYear + '-' + mStr + '-01';
                var lastDay = new Date(curYear, m, 0).getDate();
                var endM = curYear + '-' + mStr + '-' + ('0' + lastDay).slice(-2);
                if (s === startM && e === endM) {
                    sel.value = 'm' + m;
                    return;
                }
            }

            var dS = new Date(s), dE = new Date(e);
            var diff = Math.round((dE - dS) / (1000 * 3600 * 24));
            if (diff >= 28 && diff <= 32) {
                sel.value = 'rolling';
            } else {
                sel.value = 'custom';
            }
        }

        function handleViewerFilterSubmit(form) {
            if (typeof showLoading === 'function') showLoading();
            var curTab = 'CNC_SUITE';
            if (curTab === 'CNC_SUITE') {
                var st = localStorage.getItem('cnc_suite_subtab') || 'live';
                var hInp = document.getElementById('header_form_subtab');
                if (hInp) hInp.value = st;
                form.action = 'viewer.htm?tab=CNC_SUITE&subtab=' + encodeURIComponent(st);
            }
        }
    
$content = Get-Content 'c:\Users\user\Documents\dep\BSP PM - Copy\Z_MAINT_APP\pages\test_admin_asset_create\layout.htm' -Raw
$content = $content.Replace('<%@page language="abap"%>', '')
$content = $content.Replace('<%@include file="sidebar.htm" %>', '<div id="sidebar" style="width:240px;background:#eee;">Sidebar</div>')
$content = $content.Replace('<%@include file="header.htm" %>', '<div id="header" style="height:60px;background:#f5f5f5;">Header</div>')
$content = $content.Replace('<%= gv_plant_desc %>', 'KMI 2 - Sidoarjo')
$content = $content.Replace('<%= gv_active_plant %>', '2000')
$content = $content.Replace('<%= gv_eqtyp_options %>', '<option value="">-- Pilih Kategori --</option><option value="M">M - Machines</option>')
$content = $content.Replace('<%= gv_wc_options %>', '<option value="">-- Pilih Work Center --</option><option value="PMKM002">PMKM002</option>')
$content = $content.Replace('<%= gv_floc_options %>', '<option value="">-- Pilih Lokasi --</option>')
$content = $content.Replace("<% IF gv_active_plant = '2000'. %>selected<% ENDIF. %>", 'selected')
$content = $content.Replace("<% IF gv_active_plant = '1000'. %>selected<% ENDIF. %>", '')
$content = $content.Replace("<% IF gv_active_plant = '3000'. %>selected<% ENDIF. %>", '')

Set-Content -Path 'c:\Users\user\Documents\dep\BSP PM - Copy\Z_MAINT_APP\scratch\test_view.html' -Value $content
Write-Output "Successfully generated scratch\test_view.html"

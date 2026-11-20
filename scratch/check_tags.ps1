$html = Get-Content 'c:\Users\user\Documents\dep\BSP PM - Copy\Z_MAINT_APP\pages\test_admin_asset_create\layout.htm' -Raw

# Count div tags
$openDivs = ([regex]::Matches($html, '<div\b')).Count
$closeDivs = ([regex]::Matches($html, '</div>')).Count
Write-Output "Open divs: $openDivs, Close divs: $closeDivs"

# Count main tags
$openMain = ([regex]::Matches($html, '<main\b')).Count
$closeMain = ([regex]::Matches($html, '</main>')).Count
Write-Output "Open main: $openMain, Close main: $closeMain"

# Count form tags
$openForm = ([regex]::Matches($html, '<form\b')).Count
$closeForm = ([regex]::Matches($html, '</form>')).Count
Write-Output "Open form: $openForm, Close form: $closeForm"

# Count button tags
$openBtn = ([regex]::Matches($html, '<button\b')).Count
$closeBtn = ([regex]::Matches($html, '</button>')).Count
Write-Output "Open buttons: $openBtn, Close buttons: $closeBtn"

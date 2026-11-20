$html = Get-Content 'c:\Users\user\Documents\dep\BSP PM - Copy\Z_MAINT_APP\pages\test_admin_asset_create\layout.htm' -Raw

# Replace ABAP expressions inside JS
$html = $html.Replace('<%= gv_active_plant %>', '2000')
$html = $html.Replace('<%= gv_plant_desc %>', 'KMI 2 - Sidoarjo')

# Extract script content
$pattern = '(?s)<script\b[^>]*>(.*?)</script>'
$matches = [regex]::Matches($html, $pattern)

$i = 0
foreach ($m in $matches) {
    $i++
    $src = $m.Groups[1].Value
    if ($src.Trim().Length -gt 0) {
        $outFile = "c:\Users\user\Documents\dep\BSP PM - Copy\Z_MAINT_APP\scratch\extracted_script_$i.js"
        Set-Content -Path $outFile -Value $src
        Write-Output "Extracted script $i ($($src.Trim().Length) chars)"
    }
}

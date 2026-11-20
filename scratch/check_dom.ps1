# Launch Edge with remote debugging
$port = 9222
$edgeProcess = Start-Process -FilePath "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" -ArgumentList @(
    "--headless",
    "--remote-debugging-port=$port",
    "--disable-gpu",
    "file:///c:/Users/user/Documents/dep/BSP PM - Copy/Z_MAINT_APP/scratch/test_view.html"
) -PassThru

Start-Sleep -Seconds 3

try {
    # Query DevTools list
    $tabs = Invoke-RestMethod -Uri "http://localhost:$port/json"
    $wsUrl = $tabs[0].webSocketDebuggerUrl
    Write-Output "Tab found: $($tabs[0].title)"
} catch {
    Write-Output "Failed to connect to Edge DevTools: $_"
} finally {
    Stop-Process -Id $edgeProcess.Id -Force -ErrorAction SilentlyContinue
}

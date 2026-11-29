# Used by start-fast.bat: waits until the site answers on the port (up to 3 minutes; the first start downloads
# the data), then opens the login page. Microsoft Edge first (Jarvis speaks Tamil with Edge's own voice),
# else the default browser.
param([int]$Port = 3000, [string]$Path = "/login")
$url = "http://127.0.0.1:$Port$Path"
for ($i = 0; $i -lt 180; $i++) {
  try {
    $r = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 5 -MaximumRedirection 0 -ErrorAction Stop
    break
  } catch {
    # an HTTP error or redirect still means the server is up
    if ($_.Exception.Response) { break }
    Start-Sleep -Seconds 1
  }
}
try { Start-Process "msedge" $url -ErrorAction Stop } catch { Start-Process $url }

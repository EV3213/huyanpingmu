# ============================================================
#  护眼管家 · 在线安装器  EyeGuard online installer
#  由 EyeGuard-Setup.cmd 调用：联网取 GitHub 最新版本 → 装到本机
#  用法：powershell -NoProfile -ExecutionPolicy Bypass -File online_install.ps1
# ============================================================
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
try { $Host.UI.RawUI.WindowTitle = '护眼管家 · 在线安装' } catch {}

$RepoSlug    = 'EV3213/huyanpingmu'
$ApiUrl      = "https://api.github.com/repos/$RepoSlug/releases/latest"
$ReleasesUrl = "https://github.com/$RepoSlug/releases/latest"
$InstallDir  = Join-Path $env:PUBLIC 'EyeGuard'
$TmpRoot     = Join-Path $env:TEMP 'EyeGuardSetup'
$KeepFiles   = @('config.json', 'state.json', 'eyeguard.log')

function Say  { param($t, $c = 'Gray') Write-Host $t -ForegroundColor $c }
function Step { param($n, $t) Write-Host ("  [{0}/4] " -f $n) -NoNewline -ForegroundColor DarkGray; Write-Host $t -ForegroundColor White }
function Ok   { param($t) Write-Host ("         [OK] " + $t) -ForegroundColor Green }
function Tip  { param($t) Write-Host ("         [!]  " + $t) -ForegroundColor Yellow }
function Bad  { param($t) Write-Host ("         [x]  " + $t) -ForegroundColor Red }

function Finish {
    param([int]$code = 0)
    Say ''
    if ($code -eq 0) { Say '  按回车键关闭窗口' DarkGray }
    else { Say '  按回车键关闭窗口（配置和已装文件没有被破坏）' DarkGray }
    try { $null = Read-Host } catch {}
    exit $code
}

try { Clear-Host } catch {}
Say ''
Say '  ==========================================================' DarkGray
Say '    护眼管家 · 在线安装' White
Say '    自动联网获取 GitHub 上最新的 Windows 版本' DarkGray
Say '  ==========================================================' DarkGray
Say ''

# ---------- 1. 查询最新版本 ----------
Step 1 '查询最新版本...'
$rel = $null
for ($i = 1; $i -le 3; $i++) {
    try {
        $rel = Invoke-RestMethod -Uri $ApiUrl -UseBasicParsing -TimeoutSec 25 -Headers @{ 'User-Agent' = 'EyeGuard-Setup' }
        break
    } catch {
        if ($i -lt 3) { Start-Sleep -Seconds 2 }
    }
}
if (-not $rel) {
    Bad '连不上 GitHub（网络或代理问题）'
    Say ''
    Say '  可以改用完整安装包：' Yellow
    Say "  $ReleasesUrl" Cyan
    Finish 1
}

$asset = $rel.assets | Where-Object { $_.name -like '*-windows.zip' } | Select-Object -First 1
if (-not $asset) {
    Bad "最新版本 $($rel.tag_name) 里没有 Windows 安装包"
    Say "  请到 $ReleasesUrl 看一下" Yellow
    Finish 1
}
$ver    = $rel.tag_name
$sizeMB = [math]::Round($asset.size / 1MB, 1)
Ok "最新版本 $ver · $($asset.name) · $sizeMB MB"

# ---------- 2. 停掉正在运行的旧版本 ----------
Step 2 '检查正在运行的旧版本...'
$killed = 0
try {
    Get-CimInstance Win32_Process -Filter "Name = 'pythonw.exe' OR Name = 'python.exe'" -ErrorAction SilentlyContinue |
        Where-Object { $_.CommandLine -and $_.CommandLine -match 'EyeGuard\.py' } |
        ForEach-Object {
            try { Stop-Process -Id $_.ProcessId -Force -ErrorAction Stop; $killed++ } catch {}
        }
} catch {}
if ($killed -gt 0) { Ok "已停止 $killed 个旧进程（装完自动重新启动）" }
else { Ok '没有正在运行的实例' }

# ---------- 3. 下载 ----------
Step 3 "下载 $($asset.name)（$sizeMB MB）..."
if (Test-Path $TmpRoot) { Remove-Item $TmpRoot -Recurse -Force -ErrorAction SilentlyContinue }
$null = New-Item -ItemType Directory -Force -Path $TmpRoot
function Download-File {
    param($Url, $Dest)
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $req = [Net.HttpWebRequest]::Create($Url)
    $req.UserAgent = 'EyeGuard-Setup'
    $req.Timeout = 60000
    $req.ReadWriteTimeout = 300000
    $resp = $req.GetResponse()
    $total = $resp.ContentLength
    $in = $resp.GetResponseStream()
    $out = [IO.File]::Create($Dest)
    $buf = New-Object byte[] 65536
    $done = 0
    $last = -5
    while (($n = $in.Read($buf, 0, $buf.Length)) -gt 0) {
        $out.Write($buf, 0, $n)
        $done += $n
        if ($total -gt 0) {
            $pct = [int]($done * 100 / $total)
            if ($pct -ge $last + 5) {
                Write-Host ("`r         下载中 {0}%   {1} / {2} MB   " -f $pct, [math]::Round($done / 1MB, 1), [math]::Round($total / 1MB, 1)) -NoNewline
                $last = $pct
            }
        }
    }
    $out.Close(); $in.Close(); $resp.Close()
    Write-Host ''
}

$zip = Join-Path $TmpRoot $asset.name
$url = $asset.browser_download_url
$downloaded = $false
try {
    Download-File -Url $url -Dest $zip
    if ((Test-Path $zip) -and ((Get-Item $zip).Length -gt 1MB)) { $downloaded = $true }
} catch {
    Tip '直连下载失败，改用 curl 重试...'
    $curl = Join-Path $env:SystemRoot 'System32\curl.exe'
    if (Test-Path $curl) {
        $null = & $curl -L --fail --silent --show-error -o $zip $url 2>&1
        if ((Test-Path $zip) -and ((Get-Item $zip).Length -gt 1MB)) { $downloaded = $true }
    }
}
if (-not $downloaded) {
    Bad '下载失败'
    Say "  请手动下载完整包：$ReleasesUrl" Yellow
    Finish 1
}
Ok "已下载 $([math]::Round((Get-Item $zip).Length / 1MB, 2)) MB"

# ---------- 4. 解压安装 ----------
Step 4 '解压并安装到本机...'
$pkg = Join-Path $TmpRoot 'pkg'
Add-Type -AssemblyName System.IO.Compression.FileSystem
[System.IO.Compression.ZipFile]::ExtractToDirectory($zip, $pkg)

$hit = Get-ChildItem -Path $pkg -Recurse -Filter 'install.py' -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $hit) { Bad '安装包结构不对（找不到 install.py）'; Finish 1 }
$src = $hit.DirectoryName
if (-not (Test-Path (Join-Path $src 'EyeGuard.pyw'))) { Bad '安装包结构不对（找不到 EyeGuard.pyw）'; Finish 1 }

if (-not (Test-Path $InstallDir)) { $null = New-Item -ItemType Directory -Force -Path $InstallDir }

# 先把用户数据挪出来，装完再放回去
$keepDir = Join-Path $TmpRoot 'keep'
$null = New-Item -ItemType Directory -Force -Path $keepDir
foreach ($f in $KeepFiles) {
    $p = Join-Path $InstallDir $f
    if (Test-Path $p) { Copy-Item $p (Join-Path $keepDir $f) -Force -ErrorAction SilentlyContinue }
}

# 覆盖程序文件
Get-ChildItem -Path $src -Force | ForEach-Object {
    Copy-Item $_.FullName -Destination $InstallDir -Recurse -Force
}

# 还原用户数据
foreach ($f in $KeepFiles) {
    $p = Join-Path $keepDir $f
    if (Test-Path $p) { Copy-Item $p (Join-Path $InstallDir $f) -Force -ErrorAction SilentlyContinue }
}
Ok "程序文件已更新到 $InstallDir"

# ---------- 找解释器：优先用安装包自带的 runtime ----------
$pyw = $null
$cands = @()
$cands += (Join-Path $InstallDir 'runtime\pythonw.exe')
$cands += (Join-Path $InstallDir 'python\pythonw.exe')
$wbPython = Join-Path $env:USERPROFILE '.workbuddy\binaries\python\versions'
if (Test-Path $wbPython) {
    Get-ChildItem $wbPython -Directory -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending |
        ForEach-Object { $cands += (Join-Path $_.FullName 'pythonw.exe') }
}
$cands += (Join-Path $InstallDir 'python\pythonw.exe')
$g = Get-Command 'pythonw.exe' -ErrorAction SilentlyContinue
if ($g) { $cands += $g.Source }
$g2 = Get-Command 'python.exe' -ErrorAction SilentlyContinue
if ($g2) { $cands += (Join-Path (Split-Path $g2.Source) 'pythonw.exe') }
foreach ($c in $cands) { if ($c -and (Test-Path $c)) { $pyw = $c; break } }

if (-not $pyw) {
    Tip '这台电脑上没找到 Python 运行环境'
    Say ''
    Say '  护眼管家需要 Python 3.9+ 才能运行。装好 Python 后重新双击 EyeGuard-Setup.cmd 即可。' Yellow
    Say '  下载地址：https://www.python.org/downloads/  （安装时勾选 Add Python to PATH）' Cyan
    try { Start-Process 'https://www.python.org/downloads/' } catch {}
    Finish 1
}
$py = Join-Path (Split-Path $pyw) 'python.exe'
if (-not (Test-Path $py)) { $py = $pyw }

# ---------- 写配置 / 注册自启 ----------
$env:PYTHONIOENCODING = 'utf-8'
$langArg = '1'
$cfgPath = Join-Path $InstallDir 'config.json'
if (Test-Path $cfgPath) {
    try {
        $c = Get-Content $cfgPath -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($c.lang -eq 'en') { $langArg = '2' }
    } catch {}
}
Say '         正在写配置、注册开机自启...' DarkGray
$cfgOk = $false
try {
    & $py (Join-Path $InstallDir 'install.py') '--lang' $langArg '--dry' | Out-Null
    if ($LASTEXITCODE -eq 0) { $cfgOk = $true }
} catch {}
if ($cfgOk) { Ok '配置已写入，开机自启已注册' }
else { Tip '安装脚本报错，程序文件已就位，可手动运行 install.py 补注册自启' }

# ---------- 启动 ----------
Say '         正在启动护眼管家...' DarkGray
$main = Join-Path $InstallDir 'EyeGuard.pyw'
$started = $false
try {
    $cmdline = '"{0}" "{1}"' -f $pyw, $main
    $r = ([wmiclass]'Win32_Process').Create($cmdline, $InstallDir, $null)
    if ($r.ReturnValue -eq 0) { $started = $true }
} catch {}
if (-not $started) {
    try { Start-Process -FilePath $pyw -ArgumentList @("`"$main`"") -WorkingDirectory $InstallDir; $started = $true } catch {}
}
if ($started) { Ok '已启动，右下角托盘区能看到小绿点' }
else { Tip '自动启动没成功，双击安装目录里的 EyeGuard.pyw 即可' }

Remove-Item $TmpRoot -Recurse -Force -ErrorAction SilentlyContinue

Say ''
Say '  ----------------------------------------------------------' DarkGray
Ok "安装完成：护眼管家 $ver"
Say ''
Say "  安装目录：$InstallDir" DarkGray
Say '  家长设置：双击安装目录里的「家长端.bat」，首次会要求设置家长密码' DarkGray
Say '  以后升级：再双击一次 EyeGuard-Setup.cmd 就行，配置和统计都会保留' DarkGray
Finish 0


# ===============================
# ULTIMATE C++ SETUP (STABLE) MAKE BY CA_VOTREE
# ===============================

# -------- ADMIN CHECK --------
if (-not ([Security.Principal.WindowsPrincipal] 
    [Security.Principal.WindowsIdentity]::GetCurrent()
).IsInRole([Security.Principal.WindowsBuiltinRole]::Administrator)) {

    Write-Host "❌ Run as Administrator!" -ForegroundColor Red
    exit
}

# -------- UTILS --------
function Step($msg) { Write-Host "`n🔹 $msg" -ForegroundColor Cyan }
function Ok($msg) { Write-Host "✅ $msg" -ForegroundColor Green }
function Warn($msg) { Write-Host "⚠️ $msg" -ForegroundColor Yellow }
function Fail($msg) { Write-Host "❌ $msg" -ForegroundColor Red }

# -------- DOWNLOAD (WITH RETRY + PROGRESS) --------
function Download-File {
    param ($url, $out)

    for ($i=1; $i -le 3; $i++) {
        try {
            Step "Downloading (attempt $i)..."

            $wc = New-Object System.Net.WebClient
            $wc.DownloadProgressChanged += {
                Write-Progress -Activity "Downloading MSYS2" `
                    -Status "$($_.ProgressPercentage)% Complete" `
                    -PercentComplete $_.ProgressPercentage
            }

            $wc.DownloadFileAsync($url, $out)

            while ($wc.IsBusy) { Start-Sleep -Milliseconds 200 }

            if (Test-Path $out) {
                Ok "Download success"
                return $true
            }
        } catch {
            Warn "Download failed, retrying..."
        }
    }

    Fail "Download failed after 3 attempts"
    return $false
}

# ===============================
Write-Host "=== C++ AUTO INSTALLER (SAFE MODE) ===" -ForegroundColor Magenta

# -------------------------------
# 1. CHECK VS CODE
# -------------------------------
Step "Checking VS Code..."

$vsCodeInstalled = $false

if (Get-Command "code" -ErrorAction SilentlyContinue) {
    $vsCodeInstalled = $true
    Ok "VS Code CLI found"
} else {
    Warn "VS Code not in PATH"

    # check common install path
    $paths = @(
        "$env:LOCALAPPDATA\Programs\Microsoft VS Code\bin\code.cmd",
        "C:\Program Files\Microsoft VS Code\bin\code.cmd"
    )

    foreach ($p in $paths) {
        if (Test-Path $p) {
            $env:PATH += ";" + (Split-Path $p)
            $vsCodeInstalled = $true
            Ok "VS Code found (manual path fix)"
            break
        }
    }
}

if ($vsCodeInstalled) {
    Step "Installing extensions..."
    code --install-extension ms-vscode.cpptools --force
    code --install-extension ms-vscode.cpptools-extension-pack --force
    Ok "Extensions ready"
} else {
    Warn "Skip extension install (VS Code missing)"
}

# -------------------------------
# 2. CHECK MSYS2
# -------------------------------
Step "Checking MSYS2..."

$msysPath = "C:\msys64"
$bash = "$msysPath\usr\bin\bash.exe"
$msysValid = $false

if (Test-Path $bash) {
    $msysValid = $true
    Ok "MSYS2 OK"
} elseif (Test-Path $msysPath) {
    Warn "MSYS2 folder exists but broken → reinstall"
    Remove-Item $msysPath -Recurse -Force
}

# install if needed
if (-not $msysValid) {

    $url = "https://github.com/msys2/msys2-installer/releases/latest/download/msys2-x86_64-latest.exe"
    $installer = "$env:TEMP\msys2.exe"

    if (Download-File $url $installer) {
        Step "Installing MSYS2..."
        Start-Process $installer -ArgumentList "--silent" -Wait

        if (Test-Path $bash) {
            Ok "MSYS2 installed"
        } else {
            Fail "MSYS2 install failed"
            exit
        }
    } else {
        exit
    }
}

# -------------------------------
# 3. CHECK G++
# -------------------------------
Step "Checking g++..."

$gccOk = $false

try {
    $gpp = Get-Command g++ -ErrorAction Stop
    if ($gpp.Source -like "*msys64*") {
        $gccOk = $true
        Ok "g++ already installed (MSYS2)"
    } else {
        Warn "g++ exists but not from MSYS2"
    }
} catch {
    Warn "g++ not found"
}

# install gcc if needed
if (-not $gccOk) {
    Step "Installing GCC..."

    & $bash -lc "pacman -Syu --noconfirm"
    & $bash -lc "pacman -S --noconfirm mingw-w64-ucrt-x86_64-toolchain"

    Ok "GCC installed"
}

# -------------------------------
# 4. FIX PATH
# -------------------------------
Step "Checking PATH..."

$newPath = "C:\msys64\ucrt64\bin"
$currentPath = [Environment]::GetEnvironmentVariable("Path", "Machine")

if ($currentPath -notlike "*$newPath*") {
    [Environment]::SetEnvironmentVariable("Path", "$currentPath;$newPath", "Machine")
    Ok "PATH added"
} else {
    Ok "PATH already exists"
}

# -------------------------------
# 5. VERIFY FINAL
# -------------------------------
Step "Final verification..."

$env:PATH += ";$newPath"

try {
    g++ --version
    Ok "C++ READY 🚀"
} catch {
    Warn "g++ not detected → restart terminal"
}

Write-Host "`n🎉 DONE - SAFE INSTALL COMPLETE!" -ForegroundColor Green

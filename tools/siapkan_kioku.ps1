# Menyiapkan koneksi aplikasi SIMPUL ke backend Kioku.
#
# Jalankan dari folder simpul_mobile SETELAH backend Kioku menyala
# (docker compose up -d --build) dan emulator/HP sudah tersambung:
#
#   powershell -ExecutionPolicy Bypass -File tools\siapkan_kioku.ps1
#
# Port backend di laptop dideteksi otomatis (8000 atau 8001). Bisa juga dipaksa:
#   powershell -ExecutionPolicy Bypass -File tools\siapkan_kioku.ps1 -Port 8001
#
# Yang dilakukan:
#   1. adb reverse: port 8000 di HP/emulator → port backend di laptop, sehingga
#      aplikasi (yang selalu memanggil http://localhost:8000) sampai ke Kioku.
#   2. Mendaftarkan akun uji dosen ke Kioku (dilewati bila sudah ada).

param([int]$Port = 0)

$ErrorActionPreference = 'Stop'

$Name     = 'Dosen'
$Email    = 'dosen@dosen.ac.id'
$Password = '123456'

function Test-Backend([int]$p) {
    try {
        Invoke-WebRequest -UseBasicParsing -Uri "http://localhost:$p/docs" -TimeoutSec 3 | Out-Null
        return $true
    } catch { return $false }
}

# ---- 0. Cari port backend --------------------------------------------------
if ($Port -eq 0) {
    foreach ($p in 8000, 8001) {
        if (Test-Backend $p) { $Port = $p; break }
    }
}
if ($Port -eq 0 -or -not (Test-Backend $Port)) {
    Write-Warning 'Backend Kioku tidak ditemukan di localhost:8000 maupun :8001. Nyalakan Docker Desktop lalu "docker compose up -d --build" di folder Kioku.'
    exit 1
}
$ApiBase = "http://localhost:$Port/api/v1"
Write-Host "0) Backend Kioku ditemukan di port $Port."

# ---- 1. adb reverse ---------------------------------------------------------
$adb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
if (-not (Test-Path $adb)) { $adb = 'adb' }

Write-Host "1) Menghubungkan port 8000 perangkat ke port $Port laptop (adb reverse)..."
& $adb reverse tcp:8000 "tcp:$Port"
if ($LASTEXITCODE -ne 0) {
    Write-Warning 'adb reverse gagal. Pastikan emulator menyala / HP tersambung dengan USB debugging aktif (cek: adb devices).'
} else {
    Write-Host '   OK - aplikasi di perangkat bisa mengakses http://localhost:8000'
}

# ---- 2. Akun uji ------------------------------------------------------------
Write-Host '2) Menyiapkan akun uji di Kioku...'
$body = @{ name = $Name; email = $Email; password = $Password } | ConvertTo-Json
try {
    Invoke-RestMethod -Method Post -Uri "$ApiBase/auth/register" -ContentType 'application/json' -Body $body | Out-Null
    Write-Host "   Akun $Email dibuat."
} catch {
    $code = $_.Exception.Response.StatusCode.value__
    if ($code -eq 400 -or $code -eq 409) {
        Write-Host "   Akun $Email sudah ada, dilewati."
    } else {
        throw
    }
}

# Tandai status "Dosen" di profil (dipakai halaman Profil/Akun).
$login = Invoke-RestMethod -Method Post -Uri "$ApiBase/auth/login" -ContentType 'application/json' `
    -Body (@{ email = $Email; password = $Password } | ConvertTo-Json)
$headers = @{ Authorization = "Bearer $($login.access_token)" }
Invoke-RestMethod -Method Patch -Uri "$ApiBase/auth/me" -Headers $headers -ContentType 'application/json' `
    -Body (@{ job_title = 'Dosen' } | ConvertTo-Json) | Out-Null

Write-Host ''
Write-Host 'Selesai. Buka aplikasi SIMPUL dan login dengan akun di atas.'

$ErrorActionPreference = "Stop"

$ProjectRoot = Split-Path -Parent $PSScriptRoot
Set-Location $ProjectRoot

Write-Host "==================================================================" -ForegroundColor Cyan
Write-Host "   DONG GOI UNG DUNG HAPPY TAILS PETSHOP (JDK 17 jpackage)        " -ForegroundColor Cyan
Write-Host "==================================================================" -ForegroundColor Cyan

# 1. Bien dich va gom thu vien qua Maven neu chua co
if (-not (Test-Path "target\jpackage-input")) {
    Write-Host "[1/6] Dang bien dich du an va gom thu vien voi Maven..." -ForegroundColor Yellow
    mvn package -DskipTests
} else {
    Write-Host "[1/6] Da san sang thu muc target\jpackage-input." -ForegroundColor Green
}

# Copy JAR chinh (thin jar) vao thu muc dau vao cua jpackage
$MainJarSource = Get-ChildItem "target\petshop-management-*.jar" | Where-Object { $_.Name -notlike "*original*" } | Select-Object -First 1
if (-not $MainJarSource) {
    throw "Khong tim thay file JAR chinh trong thu muc target!"
}
Copy-Item $MainJarSource.FullName "target\jpackage-input\HappyTails.jar" -Force

# 2. Chuyen doi logo.png sang logo.ico chuan Windows (256x256 PNG-in-ICO)
Write-Host "[2/6] Dang tao bieu tuong Windows (logo.ico) tu logo.png..." -ForegroundColor Yellow
Add-Type -AssemblyName System.Drawing
$PngPath = Resolve-Path "src\main\resources\com\petshop\gui\logo.png"
$IcoPath = Join-Path (Resolve-Path "target") "logo.ico"

$srcImg = [System.Drawing.Image]::FromFile($PngPath)
$bmp = New-Object System.Drawing.Bitmap(256, 256)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
$g.Clear([System.Drawing.Color]::Transparent)
$g.DrawImage($srcImg, 0, 0, 256, 256)
$g.Dispose()
$srcImg.Dispose()

$msPng = New-Object System.IO.MemoryStream
$bmp.Save($msPng, [System.Drawing.Imaging.ImageFormat]::Png)
$pngBytes = $msPng.ToArray()
$msPng.Dispose()
$bmp.Dispose()

$fsIco = [System.IO.File]::Create($IcoPath)
$bw = New-Object System.IO.BinaryWriter($fsIco)
$bw.Write([uint16]0)
$bw.Write([uint16]1)
$bw.Write([uint16]1)
$bw.Write([byte]0)
$bw.Write([byte]0)
$bw.Write([byte]0)
$bw.Write([byte]0)
$bw.Write([uint16]1)
$bw.Write([uint16]32)
$bw.Write([uint32]$pngBytes.Length)
$bw.Write([uint32]22)
$bw.Write($pngBytes)
$bw.Flush()
$bw.Close()
$fsIco.Close()

# 3. Chay jpackage tao bo ung dung Windows doc lap kem JRE 17
Write-Host "[3/6] Dang chay jpackage dong goi HappyTails.exe kem nen tang JRE 17..." -ForegroundColor Yellow
if (Test-Path "dist\HappyTails") {
    Remove-Item "dist\HappyTails" -Recurse -Force
}
New-Item -ItemType Directory -Path "dist" -Force | Out-Null

jpackage `
  --type app-image `
  --dest "dist" `
  --input "target\jpackage-input" `
  --name "HappyTails" `
  --main-jar "HappyTails.jar" `
  --main-class "com.petshop.main.AppLauncher" `
  --icon "$IcoPath" `
  --app-version "1.0.0" `
  --vendor "IUH - Nhom 01 DHKTPM20B" `
  --description "He thong quan ly cua hang thu cung Happy Tails" `
  --add-modules "java.se,jdk.unsupported,jdk.unsupported.desktop,jdk.crypto.ec,jdk.crypto.mscapi,jdk.localedata,jdk.charsets" `
  --java-options "-Dfile.encoding=UTF-8"

# 4. Sao chep file cau hinh CSDL, du lieu phan quyen, script SQL va huong dan vao app-image
Write-Host "[4/6] Dang bo sung cau hinh ket noi CSDL, script SQL va tai lieu huong dan..." -ForegroundColor Yellow
New-Item -ItemType Directory -Path "dist\HappyTails\config" -Force | Out-Null
New-Item -ItemType Directory -Path "dist\HappyTails\data" -Force | Out-Null
New-Item -ItemType Directory -Path "dist\HappyTails\database" -Force | Out-Null

Copy-Item "config\db.properties" "dist\HappyTails\config\db.properties" -Force
if (Test-Path "data\phan_quyen.properties") {
    Copy-Item "data\phan_quyen.properties" "dist\HappyTails\data\phan_quyen.properties" -Force
}
Copy-Item "QLCH_HappyTails_Database_Full.sql" "dist\HappyTails\database\QLCH_HappyTails_Database_Full.sql" -Force
Copy-Item "packaging\CaiDat_CSDL.bat" "dist\HappyTails\database\CaiDat_CSDL.bat" -Force
Copy-Item "packaging\Tao_Shortcut_Desktop.bat" "dist\HappyTails\Tao_Shortcut_Desktop.bat" -Force
Copy-Item "packaging\HUONG_DAN_CAI_DAT.txt" "dist\HappyTails\HUONG_DAN_CAI_DAT.txt" -Force

if (Test-Path "target\HappyTails-Standalone.jar") {
    Copy-Item "target\HappyTails-Standalone.jar" "dist\HappyTails-Standalone.jar" -Force
}

# 5. Tao goi payload va bien dich trinh cai dat giao dien Setup Wizard (HappyTails_Setup_v1.0.0.exe)
Write-Host "[5/6] Dang tao bo cai dat giao dien Windows: dist\HappyTails_Setup_v1.0.0.exe..." -ForegroundColor Yellow
$PayloadZip = "target\payload.zip"
if (Test-Path $PayloadZip) {
    Remove-Item $PayloadZip -Force
}
Compress-Archive -Path "dist\HappyTails" -DestinationPath $PayloadZip -CompressionLevel Optimal

$CscPath = "C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
$SetupExePath = "dist\HappyTails_Setup_v1.0.0.exe"
if (-not (Test-Path $CscPath)) {
    throw "Khong tim thay trinh bien dich C# tai $CscPath"
}
& $CscPath /nologo /target:winexe /optimize+ `
    /out:"$SetupExePath" `
    /win32icon:"$IcoPath" `
    /r:System.dll /r:System.Drawing.dll /r:System.Windows.Forms.dll `
    /r:System.IO.Compression.dll /r:System.IO.Compression.FileSystem.dll /r:Microsoft.CSharp.dll `
    /res:"$PayloadZip,payload.zip" `
    "packaging\SetupWizard.cs"

# 6. Dong goi file ZIP phat hanh chuan (chua HappyTails_Setup_v1.0.0.exe + database + HUONG_DAN_CAI_DAT.txt)
Write-Host "[6/6] Dang dong goi tep ZIP nop bai: dist\HappyTails_Windows_x64_v1.0.0.zip..." -ForegroundColor Yellow
$StageDir = "target\HappyTails_Windows_x64_v1.0.0"
if (Test-Path $StageDir) {
    Remove-Item $StageDir -Recurse -Force
}
New-Item -ItemType Directory -Path "$StageDir\database" -Force | Out-Null
Copy-Item $SetupExePath "$StageDir\HappyTails_Setup_v1.0.0.exe" -Force
Copy-Item "packaging\HUONG_DAN_CAI_DAT.txt" "$StageDir\HUONG_DAN_CAI_DAT.txt" -Force
Copy-Item "packaging\CaiDat_CSDL.bat" "$StageDir\database\CaiDat_CSDL.bat" -Force
Copy-Item "QLCH_HappyTails_Database_Full.sql" "$StageDir\database\QLCH_HappyTails_Database_Full.sql" -Force

$ZipPath = "dist\HappyTails_Windows_x64_v1.0.0.zip"
if (Test-Path $ZipPath) {
    Remove-Item $ZipPath -Force
}
Compress-Archive -Path $StageDir -DestinationPath $ZipPath -CompressionLevel Optimal
Remove-Item $StageDir -Recurse -Force
Remove-Item $PayloadZip -Force -ErrorAction SilentlyContinue

Write-Host ""
Write-Host "HOAN TAT DONG GOI UNG DUNG THANH CONG!" -ForegroundColor Green
Write-Host "  - Bo cai dat Setup (.exe) : dist\HappyTails_Setup_v1.0.0.exe"
Write-Host "  - Goi nen nop bai (.zip)  : dist\HappyTails_Windows_x64_v1.0.0.zip"
Write-Host "  - Thu muc chay ngay (.exe): dist\HappyTails\HappyTails.exe"
Write-Host "  - File Fat JAR doc lap    : dist\HappyTails-Standalone.jar"

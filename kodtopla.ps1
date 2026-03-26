# ==========================================
# Dinamik Flutter Proje Toplayıcı
# ==========================================

# 1. Çıktı Dosyası Adı
$OutputFile = "flutter_proje_tam_kod.txt"

# 2. Kritik Dosyaları Tanımla (Otomatik olarak eklenecekler)
$CriticalFiles = @(
    "pubspec.yaml",
    "android/app/src/main/AndroidManifest.xml",
    "android/app/build.gradle",
    "ios/Runner/Info.plist"
)

Write-Host "🔍 Proje taranıyor..." -ForegroundColor Green

# 3. Tüm .dart dosyalarını (lib klasörü altındaki) bul
$DartFiles = Get-ChildItem -Path "lib" -Filter "*.dart" -Recurse | ForEach-Object { $_.FullName.Replace((Get-Location).FullName + "\", "") }

# 4. Tüm dosyaları tek bir listede birleştir
$AllFiles = $CriticalFiles + $DartFiles

$ReportContent = "# FLUTTER PROJE ÖZETİ`r`n# Tarih: $(Get-Date)`r`n# Klasör: $((Get-Location).Leaf)`r`n`r`n"

foreach ($FilePath in $AllFiles) {
    if (Test-Path $FilePath) {
        try {
            # İçeriği oku (UTF8 ile Türkçe karakter desteği)
            $Content = Get-Content -Path $FilePath -Raw -Encoding UTF8
            $Separator = "=" * 60
            $ReportContent += "$Separator`r`nDOSYA: $FilePath`r`n$Separator`r`n$Content`r`n`r`n"
            Write-Host "✅ Eklendi: $FilePath" -ForegroundColor Cyan
        }
        catch {
            Write-Host "⚠️ Okunamadı: $FilePath" -ForegroundColor Red
        }
    } else {
        # Sadece kritik dosyalarda uyarı ver (belki iOS klasörü yoktur)
        if ($CriticalFiles -contains $FilePath) {
            Write-Host "ℹ️ Atlandı (Dosya Yok): $FilePath" -ForegroundColor Gray
        }
    }
}

# 5. Dosyaya Yaz
try {
    $ReportContent | Set-Content -Path $OutputFile -Encoding UTF8
    Write-Host "`n✨ BAŞARILI! Tüm proje tek dosyada toplandı." -ForegroundColor Green
    Write-Host "📄 Sonuç dosyası: $OutputFile" -ForegroundColor Yellow
}
catch {
    Write-Host "❌ Dosya yazma hatası: $_" -ForegroundColor Red
}
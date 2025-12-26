# Script để lấy SHA-1 và SHA-256 fingerprint cho Firebase
Write-Host "Đang lấy SHA-1 và SHA-256 fingerprint..." -ForegroundColor Green
Write-Host ""

cd android
.\gradlew signingReport

Write-Host ""
Write-Host "========================================" -ForegroundColor Yellow
Write-Host "HƯỚNG DẪN THÊM SHA VÀO FIREBASE:" -ForegroundColor Yellow
Write-Host "========================================" -ForegroundColor Yellow
Write-Host "1. Copy SHA-1 và SHA-256 từ kết quả trên" -ForegroundColor Cyan
Write-Host "2. Vào Firebase Console: https://console.firebase.google.com" -ForegroundColor Cyan
Write-Host "3. Chọn project của bạn" -ForegroundColor Cyan
Write-Host "4. Vào Project Settings > Your apps > Android app" -ForegroundColor Cyan
Write-Host "5. Thêm SHA-1 và SHA-256 vào phần 'SHA certificate fingerprints'" -ForegroundColor Cyan
Write-Host "6. Tải lại google-services.json và thay thế file cũ" -ForegroundColor Cyan
Write-Host "7. Rebuild app: flutter clean && flutter pub get && flutter run" -ForegroundColor Cyan
Write-Host ""



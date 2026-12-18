# SentinelScan iOS — başlangıç projesi

Bu paket, yüklediğiniz Android SentinelScan projesinin iOS için SwiftUI ile hazırlanmış başlangıç uyarlamasıdır. Android/Kotlin kodu iOS'ta çalıştırılamadığı için arayüz ve temel tarama akışı yeniden yazılmıştır.

## Mevcut prototipte olanlar
- SwiftUI arayüzü, Koruma ve Ayarlar sekmeleri
- iOS dosya seçicisiyle kullanıcının seçtiği dosyada SHA-256 hesaplama
- Basit, yerel statik metin göstergesi kontrolü
- Tarama raporu ve rapor detay ekranı; rapor geçmişi cihazda saklanır\n- Bildirime dokunulduğunda ilgili raporu açma
- Bildirim izni isteme ve tehdit raporu bildirimi
- Uygulama sandbox'ında karantina kopyası oluşturma

## Henüz üretim özelliği olmayanlar
- Gerçek antivirüs motoru / bulut itibar API'si yoktur. Basit statik eşleşme, malware tespiti olarak kabul edilmemelidir.
- Gerçek VPN/DNS filtreleme veya Network Extension sağlayıcısı bu pakette etkin değildir.
- iOS diğer uygulamaların özel dosyalarını taramaya veya onları otomatik kaldırmaya izin vermez.
- iOS uygulamanın her zaman arka planda çalışmasını garanti etmez. Yeniden başlatma sonrası uygulama otomatik açılmaz.
- Karantina şu an kaynak dosyayı silmez; uygulamanın kendi alanına kopya alır.

## Codemagic ile IPA alma
1. ZIP'i çıkarın ve içindeki `SentinelScan-iOS` klasörünü GitHub'a yeni bir repository olarak yükleyin.
2. Codemagic hesabınıza girin, **Add application** seçin ve GitHub repository'nizi bağlayın.
3. Proje türü olarak iOS/Xcode seçin. Repository kökünde `codemagic.yaml` bulunmalı.
4. Apple Developer hesabınızda `com.sentinelscan.ios` Bundle ID'sini oluşturun.
5. Apple Developer portalında Ad Hoc dağıtımı için iOS Distribution sertifikası ve Ad Hoc provisioning profile oluşturun. Cihaz UDID'lerini profile ekleyin.
6. Codemagic > Teams > Code signing identities bölümünden sertifikayı (.p12) ve provisioning profile'ı (.mobileprovision) yükleyin.
7. App Store Connect API key eklemek istenirse Codemagic integrations bölümünden issuer ID, key ID ve `.p8` dosyasını tanımlayın.
8. Codemagic uygulamasında **Start new build** seçin ve `ios-sentinelscan` workflow'unu çalıştırın.
9. Başarılı derlemede Artifacts bölümünden `.ipa` dosyasını indirin.

## Önemli imzalama notu
`ad_hoc` IPA yalnızca provisioning profile içine eklenmiş cihazlara yüklenebilir. App Store/TestFlight dağıtımı için `distribution_type: app_store` ve App Store Connect imzalama ayarları gerekir. Ücretsiz Apple hesabı genellikle dağıtılabilir IPA imzalama için yeterli değildir.

## Geliştirme notu
Network Extension tabanlı sürekli ağ koruması için Apple Developer hesabında ilgili entitlement onayı, ayrı Network Extension target/provider, VPN/DNS yapılandırması ve gerçek tehdit istihbaratı servisi gerekir. Bu yetkiler onaylanmadan "7/24 koruma" iddiasında bulunmayın.

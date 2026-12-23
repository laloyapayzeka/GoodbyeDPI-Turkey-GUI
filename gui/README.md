# GoodbyeDPI-Turkey GUI: geliştirici notları

[GoodbyeDPI-Turkey](https://github.com/cagritaskn/GoodbyeDPI-Turkey) için Windows arayüzü: `.cmd` dosyalarıyla uğraşmadan hizmeti açıp kapatır, profil seçer ve Windows ile başlatmayı ayarlar. Profiller `windows\service_install_dnsredir_turkey*.cmd` betikleriyle birebir aynı parametreleri kullanır.

Son kullanıcı indirme bağlantısı, kurulum, SHA-256 doğrulaması ve profil listesi için ana [README.md](../README.md) dosyasına bakın.

## Arayüz

Uygulamaları tek pencerede toplayan modüler panel yapısındadır. Koyu, siyah-beyaz bir arayüz kullanır; solda kenar çubuğu her zaman görünür, şu an yalnızca `GoodbyeDPI` modülü vardır. Bildirim alanında simgesi yoktur; pencere kapatılınca arayüz kapanır, `GoodbyeDPI` Windows hizmeti çalışmaya devam eder.

| Modül | Ne yapar |
|---|---|
| GoodbyeDPI | `GoodbyeDPI` Windows hizmetini açar/kapatır, profil ve otomatik başlatmayı yönetir |

## Yetki ve açılış

Arayüz yönetici olarak çalışır (`GoodbyeDPI` hizmeti için). Her açılışta UAC sormamak için Görev Zamanlayıcı'da tetikleyicisiz bir `GoodbyeDPI-Turkey GUI` görevi kullanır (`Core\Elevation.cs`). Kısayol normal yetkiyle `GoodbyeDPI-Turkey-GUI.exe`'yi açar; program bu görevi tetikleyip yönetici kopyayı başlatır.

Yönetici kopya her açılışta `Core\Acl.cs` (`Acl.AdminOnly`) denetiminden geçerse görevi güncel yoluna göre yeniler; klasör yönetici dışına yazılabilir durumdaysa görevi kurmaz, varsa siler ve UAC her açılışta sorulur. Güncellemede kurulum betiği (`installer\setup.iss`) önceki sürümden kalan `GoodbyeDPI-Turkey GUI Autostart` görevini, kurulum klasöründe eski v1.0 `Hub.exe` bulunuyorsa eski `Hub` görevlerini de kaldırır.

## Klasör yapısı

```text
GoodbyeDPI-Turkey-GUI.csproj  proje tanımı (.NET Framework 4.8, WPF)
app.manifest                  uygulama bildirimi
App.xaml(.cs)                 açılış, tek kopya, modül listesi
MainWindow.xaml               pencere: kenar çubuğu + sayfa alanı
Assets\Fonts\                 Geist yazı tipi ve OFL lisansı
Core\Theme.xaml               ortak renkler ve stiller (anahtar, kart, düğme, menü…)
Core\Acl.cs                   klasör ve dosya yetki denetimi (AdminOnly)
Core\Elevation.cs             UAC ve Görev Zamanlayıcı yönetimi
Core\Polyfills.cs             .NET Framework 4.8 uyumluluk yardımcıları
Core\                         IModule, ikon üretici, halka, komut çalıştırıcı
Modules\<Ad>\                 her modül kendi klasöründe (ör. Modules\GoodbyeDpi\)
engine\goodbyedpi\            üst projeden alınan GoodbyeDPI ikilileri ve lisansları
tools\                        make-icon.ps1, install.ps1 (geliştirme kurulumu)
installer\setup.iss           kurulum paketi betiği (Inno Setup 6)
dist\                         derleme çıktısı (GoodbyeDPI-Turkey-GUI.exe, repoda tutulmaz)
```

## Yeni uygulama eklemek

1. `Modules\Yeni\YeniModule.cs` içinde `IModule` arayüzünü uygulayın (başlık, `Start`/`Stop`, `CreatePage`).
2. `Modules\Yeni\YeniPage.xaml` sayfasını mevcut sayfalar gibi kurun: üstte `Title` + `Chip` durum kapsülü, altında yalnızca işlevsel satırlar. Açılışta belirecek öğelere `hub:Motion.Reveal="True"` verin. Renk yalnızca durum için (`Ok`, `Danger`); stiller `Core\Theme.xaml` dosyasındadır.
3. `App.xaml.cs` içinde `Modules = [ ..., new YeniModule() ];` listesine ekleyin.

Klavye kısayolları: `Ctrl+1…9` sayfa seçer, `Esc` pencereyi kapatır.

## Derleme ve kurulum

**Gereksinimler:**
- Windows 10 veya Windows 11 (WPF ve `net48` hedefi Windows üzerinde derlenir)
- .NET 8 SDK veya üstü (CI .NET 10 kullanır; C# 12 sözdizimi için gerekir, hedef .NET Framework 4.8 çalışma zamanı Windows'ta hazır gelir)
- Kurulum paketi için Inno Setup 6 (`iscc` komutunun `PATH`'te olması gerekir)

`gui\` klasöründe derleme ve kurulum paketi üretimi:

```powershell
dotnet publish GoodbyeDPI-Turkey-GUI.csproj -c Release -o dist
iscc /DAppVersion=1.1 installer\setup.iss
```

Geliştirme kurulumu için (yönetici olarak):

```powershell
powershell -ExecutionPolicy Bypass -File tools\install.ps1
```

Kurulum paketi GitHub Actions üzerinden **Build GUI** iş akışıyla (`release` seçeneği işaretli olarak ya da `v*` etiketi push'lanınca) derlenip [Releases](https://github.com/laloyapayzeka/GoodbyeDPI-Turkey-GUI/releases) sayfasına eklenir.

**Güvenlik kuralı:** `GoodbyeDPI` hizmeti `SYSTEM` olarak, arayüz de görevle yönetici olarak çalışır. Bu yüzden program, dosyaları yönetici olmayanların (ya da kendi hesabınızın yükseltilmemiş süreçlerinin) değiştirebildiği bir klasörden çalışıyorsa hizmeti kurmayı veya değiştirmeyi reddeder ve UAC'siz açılış görevini kurmaz (`Core\Acl.cs`). `dist\` gibi yazılabilir kullanıcı klasörlerindeki kopyalar yalnızca arayüzü denemek içindir; hizmeti yönetmek için kurulum dosyasıyla `Program Files` altına kurun.

Yetki gerekmeden çalıştırılabilen komut satırı seçenekleri:
- `dist\GoodbyeDPI-Turkey-GUI.exe --snapshot <klasör>` her sayfayı PNG olarak kaydeder (hata olursa `error.txt`).
- `dist\GoodbyeDPI-Turkey-GUI.exe --preview` pencereyi yetki istemeden açar. Anahtarlar sahte değildir; mevcut hizmet üzerinde gerçek işlem dener (`dist\` gibi yazılabilir klasörden kurulum veya yapılandırma değişikliği `Core\Acl.cs` tarafından reddedilir).
- `GoodbyeDPI-Turkey-GUI.exe --check-install` kurulum klasörünün izinlerini denetler; çıkış kodu `0` güvenli, `3` güvensiz anlamına gelir.

## Sürüm çıkarma

Yeni bir sürüm çıkarırken sürüm numarasını aşağıdaki yerlerde birlikte güncelleyin:

1. `.github/workflows/gui.yml` içindeki `APP_VERSION` değeri
2. `gui/installer/setup.iss` içindeki varsayılan `#define AppVersion` değeri
3. `gui/GoodbyeDPI-Turkey-GUI.csproj` içindeki sürüm alanları
4. `gui/app.manifest` içindeki sürüm değeri
5. Kök [CHANGELOG.md](../CHANGELOG.md) dosyasına yeni sürüm notları

Değişiklikleri birleştirip `v<sürüm>` etiketini push'layın (veya **Build GUI** iş akışını `release` seçeneğiyle çalıştırın). Aynı sürüm numarası ikinci kez yayınlanamaz; iş akışı durur. Derleme adımı motor dosyalarının SHA-256 değerlerini denetler, kurulum dosyasını üretir ve GitHub Releases sayfasına yükler.

Yayınlanan kurulum dosyasının SHA-256 değerini hesaplayıp kök [README.md](../README.md) içindeki indirme bağlantısını ve [Güvenlik ve doğrulama](../README.md#güvenlik-ve-doğrulama) bölümündeki SHA-256 özetini güncelleyin.

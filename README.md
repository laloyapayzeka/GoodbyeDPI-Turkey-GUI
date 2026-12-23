<p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/kapi-koyu.svg"><img src="docs/kapi-acik.svg" alt="Bütün paket kapıdan geri döner; ikiye bölünen paket geçer ve birleşir" width="100%"></picture></p>

<h1 align="center">GoodbyeDPI-Turkey GUI</h1>

<p align="center">
  <b>Adını okuyamayan görevli seni durduramaz.</b><br>
  <a href="https://github.com/cagritaskn/GoodbyeDPI-Turkey">GoodbyeDPI-Turkey</a> hizmetini <code>.cmd</code> betikleriyle uğraşmadan tek pencereden yöneten Windows arayüzü.
</p>

<p align="center">
  <a href="https://github.com/laloyapayzeka/GoodbyeDPI-Turkey-GUI/releases/latest/download/GoodbyeDPI-Turkey-GUI-v1.2-Setup.exe"><strong>GoodbyeDPI-Turkey-GUI-v1.2-Setup.exe indir</strong></a><br>
  <sub>Windows 10 (1903+) veya Windows 11 (64/32 bit), yönetici hesabı ve .NET Framework 4.8 gerekir (bu Windows sürümlerinde hazır gelir; yoksa kurulum indirme sayfasına yönlendirir).</sub>
</p>

<p align="center">
  <a href="https://github.com/laloyapayzeka/GoodbyeDPI-Turkey-GUI/releases/latest"><img src="https://img.shields.io/github/v/release/laloyapayzeka/GoodbyeDPI-Turkey-GUI?label=s%C3%BCr%C3%BCm" alt="Sürüm"></a>
  <a href="https://github.com/laloyapayzeka/GoodbyeDPI-Turkey-GUI/actions/workflows/gui.yml"><img src="https://github.com/laloyapayzeka/GoodbyeDPI-Turkey-GUI/actions/workflows/gui.yml/badge.svg" alt="Build GUI"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/lisans-Apache%202.0-blue.svg" alt="Lisans"></a>
</p>

## Kapıda ne oluyor?

İnternet trafiğiniz bir kapıdan geçer; orada her paketin etiketini okuyan bir görevli bekler. Listesinde yasaklı bir isim görürse bütün paketi kapıdan geri çevirir. GoodbyeDPI o etiketi ikiye bölüp ayrı ayrı gönderir. Görevli yarım parçalarda aradığı ismi bulamaz ve yolu açar. Parçalar kapının ötesinde yeniden birleşir. Seçili profile göre bunu paket parçalama, düşük TTL değerli sahte paketler ve gerekirse DNS yönlendirmeyle yapar.

```text
[goodbyedpi]  ->  | kapı |  ->  geri
[good]        ->  | kapı |  ->  geçti  \
[byedpi]      ->  | kapı |  ->  geçti  /  ->  birleşti: [goodbyedpi]
```

**Ne değildir?**

- **VPN değildir:** Trafiğinizi başka bir sunucudan geçirmez.
- **Gizlemez, şifrelemez:** IP adresinizi saklamaz ve bağlantıya ek şifreleme katmanı eklemez.
- **Garanti vermez:** Her internet sağlayıcısında veya her sitede çalışmayabilir; TTL kullanan profiller bazı siteleri yavaşlatabilir.

## Kullanım

<p align="center"><img src="docs/arayuz.png" alt="GoodbyeDPI-Turkey GUI arayüzü" width="760"></p>

1. **Kurun:** Kurulum dosyasını çalıştırın (`C:\Program Files\GoodbyeDPI-Turkey` klasörüne kurulur; Başlat menüsüne kaldırıcıyla birlikte ve seçiliyse masaüstüne kısayol eklenir).
2. **Başlatın:** Programı açın, bir profil seçip güç düğmesine basın. İsterseniz **Windows ile başlat** anahtarını açın.
3. **Kapatın:** Pencereyi kapatmak yalnızca arayüzü kapatır; `GoodbyeDPI` hizmeti çalışmayı sürdürür. Durdurmak için arayüzü yeniden açıp güç düğmesine basın.

## Profiller

**Standart** ile başlayın; çoğu bağlantıda yeterlidir. Superonline'daysanız **Alternatif 1**'den itibaren sırayla deneyin.<br>
Siteler yavaş açılıyor ya da hiç açılmıyorsa TTL içermeyen **Alternatif 2** ya da **Alternatif 4**'e geçin.

| Profil | GoodbyeDPI parametreleri | DNS | Ne zaman? |
|---|---|---|---|
| **Standart** | `-5 --set-ttl 5` | Yandex DNS (otomatik) | Önerilen, ilk deneyeceğiniz profil |
| Alternatif 1 | `--set-ttl 3` | Windows ayarı | Superonline |
| Alternatif 2 | `-5` | Windows ayarı | Superonline · bazı siteler yavaşsa |
| Alternatif 3 | `--set-ttl 3` | Yandex DNS (otomatik) | Superonline |
| Alternatif 4 | `-5` | Yandex DNS (otomatik) | Superonline · bazı siteler yavaşsa |
| Alternatif 5 | `-9` | Yandex DNS (otomatik) | Superonline |
| Alternatif 6 | `-9` | Windows ayarı | Superonline |

- **Yandex DNS (otomatik):** DNS sorguları GoodbyeDPI tarafından Yandex DNS'e (IPv4 `77.88.8.8`, IPv6 `2a02:6b8::feed:0ff`, port `1253`) yönlendirilir; ayrıca DNS ayarı gerekmez.
- **Windows ayarı (Alternatif 1, 2, 6):** Windows ağ ayarlarından DNS'i kendiniz belirleyin (örneğin Yandex `77.88.8.8 / 77.88.8.1` veya Cloudflare `1.1.1.1 / 1.0.0.1`).
- Profiller, orijinal projedeki `service_install_dnsredir_turkey*.cmd` betikleriyle birebir aynı parametreleri kullanır. Farklı parametrelerle daha önce kurulmuş bir hizmet varsa hazır profillerden hiçbiri seçili görünmez, listenin altında **Özel profil** yazar.

## Güvenlik ve doğrulama

> [!WARNING]
> **v1.0 geri çekildi:** `v1.0` paketindeki 64 bit `goodbyedpi.exe` dosyasının virüslü olduğu tespit edildi. `v1.0` kurduysanız hemen `v1.2` sürümünü kurun ve sisteminizde tam antivirüs taraması yapın.

Kurulum dosyası şu an dijital olarak imzalı **değildir**; bu nedenle Windows SmartScreen uyarısı çıkabilir. Artık derleme süreci paketteki motor dosyalarının SHA-256 değerlerini denetler. Kurulumu çalıştırmadan önce indirdiğiniz dosyanın özetini kontrol edin:

```powershell
Get-FileHash .\GoodbyeDPI-Turkey-GUI-v1.2-Setup.exe -Algorithm SHA256
```

Beklenen `v1.2` SHA-256 değeri:

```text
664f6dc6066b9e3d31e77214953518950bc00032b5a5ff4d52db1920b84eba1e
```

**Yönetici ve SYSTEM yetkisi neden gerekli?** `GoodbyeDPI` Windows hizmeti ve `WinDivert` çekirdek sürücüsü ağ paketlerini işlemek için `SYSTEM` yetkisiyle çalışır. Hizmeti kurmak, başlatmak ve değiştirmek yönetici izni ister.

<details>
<summary><b>Her açılışta UAC penceresi neden çıkmıyor?</b></summary>

Her açılışta UAC penceresi çıkmaması için program, yalnızca yöneticilerin yazabildiği `Program Files` klasöründen çalışırken Görev Zamanlayıcı'ya `GoodbyeDPI-Turkey GUI` görevini kaydeder (`gui/Core/Elevation.cs`). Kısayol normal yetkiyle `GoodbyeDPI-Turkey-GUI.exe`'yi açar; program bu görevi tetikleyip yönetici kopyayı başlatır. Klasör yönetici dışına yazılabilir durumdaysa görev kurulmaz, varsa silinir ve UAC her açılışta sorulur. Bu yüzden kurulum klasörü seçimi kapalıdır.
</details>

## Sorun giderme

<details>
<summary><b>Antivirüs programım uyarı veriyor</b></summary>

Önce indirdiğiniz kurulum dosyasının SHA-256 değerini [Güvenlik ve doğrulama](#güvenlik-ve-doğrulama) bölümündeki değerle karşılaştırın. Değer uyuşmuyorsa dosyayı çalıştırmadan silin ve tam tarama yapın. Değer uyuşuyorsa uyarının nedeni muhtemelen ağ paketlerine erişen `WinDivert.dll` ve `WinDivert64.sys` sürücüleridir; hem GoodbyeDPI hem de [WinDivert](https://github.com/basil00/WinDivert) açık kaynaklıdır.
</details>

<details>
<summary><b>Kaspersky kullanıyorum, çalışmıyor</b></summary>

Kaspersky, `WinDivert` sürücüsünü engeller. Devre dışı bırakmak veya dışlama eklemek genellikle yetmez; GoodbyeDPI'ı kullanmak için Kaspersky'yi kaldırmak gerekir.
</details>

<details>
<summary><b>"GoodbyeDPI açıldı ama hemen kapandı" hatası alıyorum</b></summary>

Seçili profil bağlantınızda çalışmıyor ya da `WinDivert` sürücüsü başka bir program tarafından kullanılıyor olabilir. Başka bir profil seçip deneyin. Elle açılmış `goodbyedpi.exe` süreçleri otomatik kapatılır; ancak `WinDivert` kullanan başka bir hizmet veya ağ yazılımı çalışıyorsa önce onu durdurun.
</details>

<details>
<summary><b>Discord tarayıcıda açılıyor ama uygulama "update failed" diyor</b></summary>

Genellikle Superonline fiber hatlarda görülür. Alternatif profilleri sırayla deneyin ve her denemeden sonra Discord'u tamamen kapatıp yeniden açın. Sorun sürerse [orijinal rehberdeki](GOODBYEDPI.md#superonline-alternatif-yöntemler) ek yöntemlere bakın.
</details>

<details>
<summary><b>Daha önce .cmd dosyalarıyla hizmet kurmuştum</b></summary>

Program mevcut `GoodbyeDPI` hizmetini tanır (standart dışındaki parametrelerde hazır profillerden hiçbiri seçili görünmez, listenin altında **Özel profil** yazar) ve hizmet yolunu kendi kopyasına yönlendirir. Yeni yol, hizmetin bir sonraki başlatmasında geçerli olur; eski ZIP klasörünü ancak hizmeti kapatıp yeniden başlattıktan (veya profil değiştirdikten) sonra silebilirsiniz.
</details>

<details>
<summary><b>DNS ayarlarımı eski haline nasıl getiririm?</b></summary>

Programı kaldırmak GoodbyeDPI'ı siler. Windows'ta DNS'i elle değiştirdiyseniz geri almak için [Kaldırma Rehberi](REVERT.md#dns-atamasını-geri-almak) adımlarını izleyin.
</details>

## Kaldırma

**Ayarlar → Uygulamalar → Yüklü uygulamalar → GoodbyeDPI-Turkey → Kaldır** yolunu izleyin. Kaldırıcı arayüzü kapatır; `GoodbyeDPI` hizmetini, `WinDivert` sürücüsünü, zamanlanmış görevleri (`GoodbyeDPI-Turkey GUI` ve eski `Autostart`) ve program dosyalarını siler. Ayrıntılı adımlar ve DNS sıfırlama için [REVERT.md](REVERT.md) dosyasına bakın.

## Gizlilik

This program will not transfer any information to other networked systems unless specifically requested by the user or the person installing or operating it.

Program kullanım verisi, kişisel bilgi veya istatistik toplamaz. Tek ağ etkisi GoodbyeDPI'ın kendi işlevidir: "Yandex DNS (otomatik)" profillerinden birini seçerseniz DNS sorgularınız Yandex DNS'e (IPv4 `77.88.8.8`, IPv6 `2a02:6b8::feed:0ff`, port `1253`) yönlendirilir. Bu davranış [profil tablosunda](#profiller) belirtilmiştir ve "Windows ayarı" profilleriyle kapatılabilir.

## Geliştirme

Bu depo yalnızca `gui/` altındaki Windows arayüzünü geliştirir; `src/`, `windows/` ve `macos/` klasörleri üst proje `cagritaskn/GoodbyeDPI-Turkey`'den korunmuştur.

- Derleme, klasör yapısı ve sürüm çıkarma: [gui/README.md](gui/README.md)
- Katkı rehberi: [CONTRIBUTING.md](CONTRIBUTING.md)
- Güvenlik bildirimi: [SECURITY.md](SECURITY.md)
- Sürüm geçmişi: [CHANGELOG.md](CHANGELOG.md)

Kurulum dosyaları GitHub Actions üzerindeki **Build GUI** iş akışıyla derlenip [Releases](https://github.com/laloyapayzeka/GoodbyeDPI-Turkey-GUI/releases) sayfasına eklenir.

## Kod imzalama politikası

Free code signing provided by [SignPath.io](https://about.signpath.io), certificate by [SignPath Foundation](https://signpath.org).

**Durum:** Kod imzalama henüz devrede değildir; aşağıdaki politika imzalama etkinleştirildiğinde geçerli olacaktır.

İmzalama devreye girdiğinde yalnızca bu repodaki `gui/` kaynak kodundan GitHub Actions üzerinde derlenen arayüz ve kurulum dosyaları imzalanır; her imzalama isteği onaylayıcı tarafından elle onaylanır. Paketteki `goodbyedpi.exe` ve `WinDivert` motor dosyaları üst projeden hazır olarak gelir (`gui/engine/goodbyedpi/`).

| Rol | Kişi |
|---|---|
| Katkıcılar ve gözden geçirenler (Committers and reviewers) | [laloyapayzeka](https://github.com/laloyapayzeka) |
| Onaylayıcılar (Approvers) | [laloyapayzeka](https://github.com/laloyapayzeka) |

## Teşekkür ve lisans

- **[GoodbyeDPI](https://github.com/ValdikSS/GoodbyeDPI):** ValdikSS (asıl proje)
- **[GoodbyeDPI-Turkey](https://github.com/cagritaskn/GoodbyeDPI-Turkey):** cagritaskn (Türkiye uyarlaması ve profiller; komut dosyaları ve macOS için [GOODBYEDPI.md](GOODBYEDPI.md)). Destek: [GitHub Sponsor](https://github.com/sponsors/cagritaskn) · [Patreon](https://www.patreon.com/cagritaskn/membership)
- **[WinDivert](https://github.com/basil00/WinDivert):** basil00
- **[Geist](https://vercel.com/font):** arayüz yazı tipi, OFL lisanslı (`gui/Assets/Fonts/OFL.txt`)

GoodbyeDPI kaynak kodu [Apache 2.0](LICENSE) lisanslıdır. Paketteki diğer bileşenlerin lisansları `gui/engine/goodbyedpi/licenses/` klasöründedir.

> [!IMPORTANT]
> **Yasal uyarı:** Bu uygulamanın kullanımından doğan her türlü yasal sorumluluk kullanan kişiye aittir. Uygulama eğitim ve araştırma amacıyla geliştirilmiştir. Kullanıp kullanmamak kullanıcının kendi seçimidir.

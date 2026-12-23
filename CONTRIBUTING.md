# Katkıda Bulunma

Bu depo, [GoodbyeDPI-Turkey](https://github.com/cagritaskn/GoodbyeDPI-Turkey) için geliştirilen Windows arayüzünü ve kurulum paketini içerir.

## Neye katkı yapılır

- `gui/` altındaki Windows arayüzü, modüller ve kurulum betiği (`gui/installer/setup.iss`)
- Hata düzeltmeleri, arayüz iyileştirmeleri ve belgeler

GoodbyeDPI motorunun (`src/`, `goodbyedpi.exe`, `WinDivert`) kendisi veya profil davranışlarıyla ilgili sorunlar ve değişiklikler bu depoda değil, üst projede ele alınır: [cagritaskn/GoodbyeDPI-Turkey](https://github.com/cagritaskn/GoodbyeDPI-Turkey).

## Temel kurallar

- **Motor dosyalarına dokunulmaz:** `gui/engine/` altındaki motor dosyalarına (`.exe`, `.dll`, `.sys`) dokunan pull request kabul edilmez. `Build GUI` iş akışındaki SHA-256 hash denetimi, listede olmayan bir ikili dosya bulursa veya hash `cagritaskn/GoodbyeDPI-Turkey` (`release-0.2.3rc3-turkey`) ile uyuşmazsa derlemeyi durdurur.
- **Profil parametreleri değiştirilmez:** Arayüzün kullandığı profil parametreleri `windows/*.cmd` (`windows\service_install_dnsredir_turkey*.cmd`) betikleriyle birebir aynı kalmalıdır.

## Geliştirme ortamı

- Windows 10 veya 11 (hedef `.NET Framework 4.8` sistemde hazır gelir)
- .NET SDK (CI derlemesinde `.NET 10.0.x` kullanılır)
- Kurulum paketini yerel olarak derlemek isterseniz Inno Setup 6 (`ISCC.exe`)

## Derleme

Aşağıdaki komutları `gui\` klasörü içinde çalıştırın:

```powershell
dotnet publish GoodbyeDPI-Turkey-GUI.csproj -c Release -o dist
```

Kurulum paketini yerel olarak derlemek için `publish` adımından sonra:

```powershell
iscc installer\setup.iss
```

Geliştirme kurulumu için (yönetici olarak açılmış PowerShell'de):

```powershell
powershell -ExecutionPolicy Bypass -File tools\install.ps1
```

> Not: Güvenlik kuralı (`Core\Acl.cs`) gereği program, yönetici olmayan kullanıcıların yazabildiği `dist\` gibi bir klasörden çalıştırıldığında hizmeti kurmayı/değiştirmeyi ve UAC'siz açılış görevini oluşturmayı reddeder. `dist\` çıktısı yalnızca arayüzü denemek içindir; hizmeti yönetmek için Program Files kurulumu gerekir.

## Arayüzü deneme (`--preview` ve `--snapshot`)

Yönetici yetkisi gerekmeden tasarım ve açılış kontrolü yapabilirsiniz (`gui\` klasöründe):

- Pencereyi modülleri başlatmadan açmak için (anahtarlar yine gerçek komut çalıştırır):
  ```powershell
  dist\GoodbyeDPI-Turkey-GUI.exe --preview
  ```
- Her sayfayı PNG olarak kaydetmek ve açılış hatası olup olmadığını kontrol etmek için (hata oluşursa belirtilen klasöre `error.txt` yazılır):
  ```powershell
  dist\GoodbyeDPI-Turkey-GUI.exe --snapshot snap
  ```

## Pull Request adımları

1. [Depoyu](https://github.com/laloyapayzeka/GoodbyeDPI-Turkey-GUI) forklayın ve değişikliğiniz için yeni bir dal açın.
2. Değişikliği yalnızca ilgili dosyalarda yapın; motor dosyalarına dokunmayın.
3. `gui\` altında `dotnet publish` ile derleyip `--preview` ve `--snapshot` ile deneyin.
4. Pull request açın, şablondaki alanları doldurun ve `Build GUI` iş akışının hatasız geçtiğini doğrulayın.

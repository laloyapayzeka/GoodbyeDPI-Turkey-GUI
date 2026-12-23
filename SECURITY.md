# Güvenlik Politikası

## Desteklenen sürümler

Yalnızca en son yayımlanan sürüm desteklenir.

| Sürüm | Durum |
|-------|-------|
| En son sürüm | Destekleniyor |
| v1.0 | Geri çekildi (desteklenmiyor) |

## v1.0 güvenlik uyarısı

`v1.0` sürümü geri çekilmiştir. Bu paketin içinde yer alan 64 bit `goodbyedpi.exe` dosyasının virüslü olduğu (`Trojan:Win64/Tedy`) tespit edilmiştir.

`v1.0` sürümünü kurmuş olan kullanıcılar:

1. [Sürümler](https://github.com/laloyapayzeka/GoodbyeDPI-Turkey-GUI/releases) sayfasından en son sürümü indirip kurmalıdır.
2. Sistemlerinde tam virüs taraması yapmalıdır.

## Kurulum dosyasını doğrulama (SHA-256)

İndirdiğiniz kurulum dosyasının SHA-256 değerini PowerShell ile hesaplayıp [sürüm sayfasında](https://github.com/laloyapayzeka/GoodbyeDPI-Turkey-GUI/releases) paylaşılan değerle karşılaştırın:

```powershell
Get-FileHash .\GoodbyeDPI-Turkey-GUI-v<sürüm>-Setup.exe -Algorithm SHA256
```

Çıktıdaki `Hash` değeri sürüm sayfasındaki SHA-256 değeriyle birebir eşleşmiyorsa dosyayı çalıştırmayın.

## Kapsam

Bu güvenlik politikası yalnızca Windows arayüzünü (`gui/`) ve kurulum paketini kapsar. GoodbyeDPI motoru veya WinDivert sürücüsüyle ilgili güvenlik bildirimleri üst projeyi ([cagritaskn/GoodbyeDPI-Turkey](https://github.com/cagritaskn/GoodbyeDPI-Turkey)) ilgilendirir.

## Güvenlik açığı bildirimi

Güvenlik açıkları için herkese açık issue açmayın. Bildirimleri GitHub üzerindeki gizli bildirim özelliği olan **Report a vulnerability** bağlantısıyla iletin:

https://github.com/laloyapayzeka/GoodbyeDPI-Turkey-GUI/security/advisories/new

Bildirime etkilenen sürümü, sorunun nasıl yeniden üretildiğini ve mümkünse etki bilgisini ekleyin.

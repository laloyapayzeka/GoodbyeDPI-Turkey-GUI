# Değişiklik Günlüğü

## Yayınlanmadı

## 1.2

- Kurulum klasörü izin denetimi artık yalnızca bilinen yönetici hesaplarına güveniyor.
- Görev dosyası artık geçici klasöre yazılmıyor.
- Hizmet geçişlerindeki yarış ve çökme hataları giderildi.
- Klavye ve ekran okuyucu desteği eklendi, renk kontrastı iyileştirildi. Anahtarlar yardımcı araçlardan da çalışıyor.
- Hazır profillerin dışındaki parametreler arayüzde gösteriliyor.
- Güncelleme kurulumu, hizmetin gerçekten durmasını bekliyor.
- Sürümlere `SHA256SUMS.txt` ve kaynak kanıtı eklendi.
- Intel macOS ve Linux derleme işleri onarıldı.
- Derlemeye, kurulu programı Windows üzerinde açıp kapatan ve profil değiştiren test eklendi.

## 1.1

- `v1.0` paketindeki virüslü 64 bit `goodbyedpi.exe` dosyası, `cagritaskn/GoodbyeDPI-Turkey` (`release-0.2.3rc3-turkey`) kaynağındaki temiz dosyayla değiştirildi.
- Derleme sürecine (`Build GUI`) motor dosyaları (`.exe`, `.dll`, `.sys`) için SHA-256 hash denetimi eklendi; hash uyuşmazsa veya listede olmayan bir ikili dosya varsa derleme durdurulur.
- Kurulum dosyalarının sürüm sayfasından SHA-256 ile doğrulanması eklendi.

## 1.0 (Geri çekildi)

- İlk sürüm.
- Paket içindeki 64 bit `goodbyedpi.exe` dosyasında zararlı yazılım (`Trojan:Win64/Tedy`) tespit edildiği için geri çekildi.

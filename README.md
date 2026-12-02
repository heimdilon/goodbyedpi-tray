# GoodbyeDPI Tray

Türkiye'de engelli olan **Discord**'a girebilmek için [GoodbyeDPI](https://github.com/ValdikSS/GoodbyeDPI)'ı tek tıkla kuran küçük bir araç. GoodbyeDPI'ı sağ alttaki bir simgeden açıp kapatırsın.

- Sağ altta bir simge çıkar: **gri D** kapalı, **yeşil D** açık demek. Tıklayıp **Aç / Kapat** dersin.
- Bilgisayar açılınca GoodbyeDPI **kapalı** başlar. İstersen menüden "Windows açılınca otomatik aç"ı işaretlersin.
- Çalışan ayar operatöre göre değişiyor. Kurulum, senin internet hattında çalışan ayarı kendisi bulur.

## Kurulum

1. Bu sayfada **Code → Download ZIP** ile indir ve bir klasöre çıkar.
2. `install.cmd` dosyasına çift tıkla. Windows izin isteyince **Evet** de.
3. Kurulum bitince sağ alttaki **^** panelinde **D** simgesine tıkla ve **Aç**'ı seç.

> Windows "Bilgisayarınız korundu" uyarısı verirse **Ek bilgi → Yine de çalıştır**'a bas.
> Simge hep görünsün istersen onu ^ panelinden görev çubuğuna sürükle.

## Discord yine açılmazsa

Operatör engelleme yöntemini değiştirmiş olabilir. Simgeye tıkla, **Discord açılmıyorsa: ayarı yeniden bul**'u seç. Araç GoodbyeDPI modlarını sırayla dener ve çalışanı kaydeder.

Bu da işe yaramazsa Issues'a yaz. Mesajına operatörünü ve `C:\Program Files\GoodbyeDPI` içindeki `install.log` ile `find-mode.log` dosyalarını ekle.

## Kaldırma

**Ayarlar → Uygulamalar → Yüklü uygulamalar → GoodbyeDPI Tray → Kaldır**

## Güvenli mi?

- Repoda hiç `.exe` yok. Simge uygulaması kurulum sırasında senin bilgisayarında, Windows'un kendi derleyicisiyle [kaynak koddan](GoodbyeDPITray.cs) derlenir.
- GoodbyeDPI yalnızca [resmi GitHub sürümünden](https://github.com/ValdikSS/GoodbyeDPI/releases/tag/0.2.3rc3) indirilir. Dosyanın SHA256 özeti koda sabitlenmiştir; özet tutmazsa kurulum durur.
- Dosyalar `C:\Program Files\GoodbyeDPI` içine kurulur. Yönetici olmayan programlar bu dosyaları değiştiremez.
- Simge GoodbyeDPI servisini sadece başlatıp durdurabilir, ayarlarını değiştiremez. Bu yüzden her açıp kapatışta yönetici izni sormaz.
- GoodbyeDPI açıkken DNS sorguları Yandex DNS'e (77.88.8.8, port 1253) gider. Bu, DNS engelini aşmak için GoodbyeDPI'ın resmi varsayılan ayarı. Kapatınca her şey normale döner.

## Nasıl çalışıyor?

| Dosya | Ne yapar |
|---|---|
| `install.cmd`, `install.ps1` | GoodbyeDPI'ı indirip doğrular, simgeyi derler, `GoodbyeDPI` servisini elle başlatılacak şekilde kurar, çalışan ayarı bulur |
| `find-mode.ps1` | `-9`, `-5`, `--set-ttl` gibi modları sırayla dener; Discord'u açan ve diğer siteleri bozmayan ilk modu servise yazar |
| `GoodbyeDPITray.cs` | Sağ alttaki simge |
| `uninstall.ps1` | Her şeyi kaldırır |

Şu ana kadar Türk Telekom'da test edildi ve orada `-5` modu çalıştı. Başka bir operatörde denediysen hangi modun çalıştığını Issues'a yazabilirsin.

Gereksinimler: Windows 10 veya 11 (64-bit) ve yönetici hesabı.

## Lisans

Bu reponun kodu MIT lisanslıdır. [GoodbyeDPI](https://github.com/ValdikSS/GoodbyeDPI) (ValdikSS, Apache-2.0) ve [WinDivert](https://github.com/basil00/WinDivert) (basil00, LGPL-3.0/GPL-2.0) bu repoda yer almaz; kurulum sırasında resmi kaynaklarından indirilir. Bu proje GoodbyeDPI'ın resmi bir parçası değildir. Kullanım sorumluluğu kullanıcıya aittir.

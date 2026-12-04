# Kılıçhane

2D piksel, üstten bakışlı bir demirci dükkânı tycoon oyunu. İlk oynanabilir dilim: demir al, kısa kılıcı örste 3–5 vuruşluk ısı+ritim minioyunu ile döv, savaşçıya sat, örsü Sv.2’ye yükselt.

**Depo:** özel, `https://github.com/FatihCuhadar/kilichane`  
**Motor:** Godot 4.7.2, yalnızca GDScript (C# yok; Godot 4 C# webe aktarılamaz).  
**Maliyet:** sıfır. Ücretsiz motor + CC0 asset’ler (ve atıflı tek CC-BY örs seti). itch.io hesabı açılmaz, yayın yapılmaz.

Ayrıntılı plan: [`PLAN.md`](PLAN.md). Lisanslar: [`LICENSES.md`](LICENSES.md), krediler: [`CREDITS.md`](CREDITS.md).

## Nasıl oynanır

**Amaç.** Küçük bir demirci dükkânı işlet: cevher al, silahı örste döv, müşteriye sat, kazancını örs yükseltmesine ve yeni tariflere yatır.

**Hikâye.** Nesli, babasından kalan soğuk örsü Demirköprü Çarşısı’nda yeniden yakar. Beş bölüm: *Soğuk Örs*, *Çarşı Sözü*, *Bakır Ateşi*, *Sefer Çağrısı*, *Usta İşareti*. Her bölüm kısa bir kartla açılır; hedef üst çubukta yazar. Rakip Usta Cihan yalnızca çarşı dedikodusunda geçer. Bölüm metinleri `data/story.json` içindedir.

**İtibar.** Üst çubuktaki yıldız. İyi iş +1, Mükemmel +2. Bazı tarifler ve 4. bölüm itibar ister. Daha önce gelen savaşçılar dönünce son işine göre kısa bir söz söyler.

**Vitrin.** Dövülen son işler sağdaki silah askısında asılı durur; satılan her tarif türünden bir örnek tezgâhta sergilenir. Dükkân oynadıkça dolar.

**Kontroller**

- Dükkân: alttaki düğmeler — **Demir** (ve açılınca Bakır / Kömür), **Döv**, **Teslim**, **Örs**. Tarif seçmek için **<** **>**.
- Dövme: **F** veya **Körük** — ısıyı yeşil (tatlı) bölgeye getir. **Boşluk** veya **Vur** — yeşil ritim penceresinde vur (tarifine göre 3–5 vuruş).
- **Ses** düğmesi veya ayarlar paneli — müzik / efekt sesi.
- Başlık: **Enter** veya **Boşluk** — kayıt varsa devam, yoksa yeni oyun.

**Oyun döngüsü**

1. Soldaki toptancıdan **demir al** (5 altın; Kısa Kılıç 2 demir ister).
2. **Örste döv.** Isı + ritim kaliteyi belirler (Kötü / Normal / İyi / Mükemmel). Kötü işte fire olabilir (cevher kaybı). Mükemmel, örs Sv.3’e kadar kapalıdır.
3. Kapıdan gelen müşteriye **Teslim et**. Fiyat kaliteye göre değişir.
4. **60 altın** birikince **Örsü Sv.2’ye yükselt.** İsabet penceresi genişler, ısı daha yavaş kaçar, yeni tarifler açılır.

Başlangıç: 50 altın, gün başına 4 müşteri (Sv.2’den sonra 5). Kayıt web sürümünde tarayıcıda tutulur; başlıktaki **Devam et** ile geri dönülür. Diğer tarifler `data/recipes.json` içindedir; çoğu örs ve satışlarla açılır.

## Geliştirme

Godot 4.7.2 standart (`.NET` değil) ile `project.godot` dosyasını aç. Renderer: Compatibility / WebGL 2.0.

Başsız doğrulama (ekonomi, tarifler, `OrderSource`, hikâye/itibar/kayıt, sprite boyutları):

```
godot --headless --path . res://tools/Verify.tscn
```

Web dışa aktarım (tek iş parçacıklı, yerel; yayın yok):

- Export şablonları 4.7.2.stable, `variant/thread_support=false`
- Çıktı: `export/web/index.html` (bu klasör git’e girmez)

Dövme sanatı (elle çizilmiş kılıç/bıçak/mızrak/nal/kalkan/kazan aşamaları, ısı rampası, çekiç vuruşu, kütüklü dükkân örsü): `python3 tools/compose_pass12.py all`. Sanat üretimi: `python3 tools/compose_pass11.py all` — 16×32 karakterler, LPC örsleri, karo karo dükkân zemini, dövme arka planı ve tüm PNG’lerin Endesga 32’ye kilitlenmesi (`tools/e32.py`). Kaynak sayfalar `assets/third_party/` altında (Godot içe aktarmaz).

İlerideki TikTok LIVE siparişleri için `OrderSource` soyutlaması vardır (`systems/order/`). Dilimde yalnızca `LocalOrderSource` bağlıdır.

## Kapsam dışı (bilerek)

Çırak, canlı yayın kipi, depo, işçi ordusu, Steam / Google Play, itch yayını.

## Silah açılış tablosu

| Silah | Ne zaman açılır |
|---|---|
| Kısa Kılıç | Başlangıç (Bölüm 1) |
| Demir Bıçak | Bölüm 2 (4 iş teslim) |
| Bakır Hançer | Bölüm 3 (Örs Sv.2) |
| Nal | Bölüm 3 + itibar 2 |
| Mızrak | Bölüm 4 (Sv.2) |
| Kalkan | Bölüm 4 + itibar 3 |
| Pala | Örs Sv.3 (Bölüm 4) |
| Kazan | Örs Sv.3 + itibar 4 |
| Sefer Mızrağı | Bölüm 5 (Sv.3, itibar 5) |
| Yatağan | Bölüm 5 + itibar 6 |

Müşteriler yalnızca açık tariflerden sipariş verir; takılan durumlarda "Elindekini alırım", Halil'in veresiyesi, sipariş değişimi ya da **Gönder** (itibar −1) devreye girer.

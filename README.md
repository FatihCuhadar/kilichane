# Kılıçhane

2D piksel, üstten bakışlı bir demirci dükkânı tycoon oyunu. İlk oynanabilir dilim: demir al, kısa kılıcı örste 3–5 vuruşluk ısı+ritim minioyunu ile döv, savaşçıya sat, örsü Sv.2’ye yükselt.

**Depo:** özel, `https://github.com/FatihCuhadar/kilichane`  
**Motor:** Godot 4.7.2, yalnızca GDScript (C# yok; Godot 4 C# webe aktarılamaz).  
**Maliyet:** sıfır. Ücretsiz motor + CC0 asset’ler. itch.io hesabı açılmaz, yayın yapılmaz.

Ayrıntılı plan: [`PLAN.md`](PLAN.md). Lisanslar: [`LICENSES.md`](LICENSES.md), krediler: [`CREDITS.md`](CREDITS.md).

## Nasıl oynanır

**Amaç.** Küçük bir demirci dükkânı işlet: cevher al, silahı örste döv, müşteriye sat, kazancını örs yükseltmesine ve yeni tariflere yatır.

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

Başsız doğrulama (ekonomi, tarifler, `OrderSource`):

```
godot --headless --path . res://tools/Verify.tscn
```

Web dışa aktarım (tek iş parçacıklı, yerel; yayın yok):

- Export şablonları 4.7.2.stable, `variant/thread_support=false`
- Çıktı: `export/web/index.html` (bu klasör git’e girmez)

İlerideki TikTok LIVE siparişleri için `OrderSource` soyutlaması vardır (`systems/order/`). Dilimde yalnızca `LocalOrderSource` bağlıdır.

## Kapsam dışı (bilerek)

Çırak, canlı yayın kipi, depo, işçi ordusu, Steam / Google Play, itch yayını.

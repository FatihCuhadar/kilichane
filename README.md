# Kılıçhane

2D piksel, üstten bakışlı bir demirci dükkânı tycoon oyunu. İlk oynanabilir dilim: demir al, kısa kılıcı örste 3–5 vuruşluk ısı+ritim minioyunu ile döv, savaşçıya sat, örsü Sv.2’ye yükselt.

**Depo:** özel, `https://github.com/FatihCuhadar/kilichane`  
**Motor:** Godot 4.7.2, yalnızca GDScript (C# yok; Godot 4 C# webe aktarılamaz).  
**Maliyet:** sıfır. Ücretsiz motor + CC0 asset’ler. itch.io hesabı açılmaz, yayın yapılmaz.

Ayrıntılı plan: [`PLAN.md`](PLAN.md). Lisanslar: [`LICENSES.md`](LICENSES.md), krediler: [`CREDITS.md`](CREDITS.md).

## Nasıl oynanır

1. **Demir al** (5 altın) — en az 2 adet.
2. **Örste döv** — kızağın ısısını F / sağ tık ile tatlı (yeşil) bölgeye getir, Boşluk / sol tık ile yeşil pencerede 4 kez vur. Kalite (Kötü / Normal / İyi) fiyatı belirler. Kötü işte fire olabilir.
3. Kapıdan gelen savaşçıya **Teslim et**.
4. 90 altın birikince **Örsü yükselt**. Sv.2’de isabet penceresi genişler, ısı daha yavaş kaçar, fire düşer.

Başlangıç: 50 altın. 10 tarif `data/recipes.json` içinde durur; dilimde yalnızca Kısa Kılıç açıktır.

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

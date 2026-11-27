# Kılıçhane — İlk oynanabilir dilim planı

**Durum:** Plan 28 Kasım 2026 (Avrupa/Istanbul, TSİ) itibarıyla onaylandı; ilk dilim uygulanıyor.

**Tarih:** 28 Kasım 2026 (Avrupa/Istanbul, TSİ)  
**Hedef:** 3–5 günde dikey dilim; ücretsiz HTML5 altyapısı. itch.io yükleme zamanı henüz kararlaştırılmadı — yayın yok, itch hesabı açılmaz.  
**Bütçe:** Sıfır maliyet. Yalnızca ücretsiz araçlar ve ücretsiz/CC0 lisanslar. Özel alan adı, ücretli servis, faturalı hesap yok. Steam ve Google Play bu turda kapalı.  
**Depo:** Özel GitHub, `https://github.com/FatihCuhadar/kilichane` (ücretsiz; ücretli özellik yok).

### Onaylanan kararlar

1. **Art stili:** Üstten bakış. Pixel Village Pack (CC0, AI açıklamalı) onaylıdır; uyduğu yerde diğer CC0 üstten paketler (Kenney Tiny Town, Tiny Dungeon / roguelike) tercih edilir. Her lisans `LICENSES.md`’de kayıtlıdır. İlk dilimde görsel tutarlılık için 16×16 Kenney Tiny Dungeon + Tiny Town (+ CC0 örs) kullanıldı; Pixel Village itch’ten oturumsuz indirilemedi ve karakter oranı farklı.
2. **Çekiç minioyunu:** Sırayla 3–5 vuruş, ısı + ritim (körükle tatlı ısı, yeşil pencerede vur). Kısa Kılıç 4 vuruş.
3. **Depo:** `FatihCuhadar/kilichane`, **özel**.
4. **itch.io:** Zamanı henüz belli değil. Yayın yapılmaz, itch hesabı açılmaz. Yerel tek iş parçacıklı Web export yalnızca derlemeyi doğrulamak içindir.

Kaynak araştırma: fikir-araştırma sayfası [Dükkan ve Üretim Tycoon Fikirleri (Kasım 2026)](https://cursor.com/canvas/store-15ce900e-439d-4f80-9a0c-e305b0520523/b07e64f1-e90e-4a69-b951-19f6ab0fd0e7).

---

## 0. Motor seçimi (kısa gerekçe)

**Karar: Godot 4.7.2 stable (18 Ağustos 2026), standart (GDScript) derleme — .NET/C# değil.**

| Seçenek | Neden evet / hayır |
| --- | --- |
| **Godot 4.7.2** | MIT lisanslı, resmi 2D editör, resmi HTML5/Web dışa aktarım, hesap zorunluluğu yok, sahne/UI/kaynak işleri 3–5 günlük dilime uyar. Resmî belge: C# projeleri Godot 4’te **webe aktarılamaz**; bu yüzden GDScript. |
| Phaser (MIT) | Tarayıcıya doğrudur ama görsel sahne editörü zayıf kalır; tycoon arayüzü ve örs minioyunu için daha çok iskele kodu ister. |
| Unity Personal | Ücretsiz katman olsa da hesap, ağır WebGL çıktısı ve gereksiz karmaşa getirir. Godot 4 C# yolu da web için kapalıdır. |
| GDevelop / Construct | Hızlı prototip için uygun, fakat ilerideki `OrderSource` soyutlaması ve veri odaklı tarifler için geliştirici kontrolü zayıf kalır. |

Godot 4.3’ten beri **tek iş parçacıklı (single-threaded) Web export varsayılan ve önerilen yoldur.** itch.io ile uyumlu olması, SharedArrayBuffer / COOP-COEP başlık derdini ortadan kaldırması ve macOS/iOS tarayıcılarında daha az sürpriz vermesi bu dilim için yeterlidir. Çok iş parçacıklı export bilinçli olarak kapalı tutulacak.

İndirme: [Godot 4.7.2 stable](https://godotengine.org/download/archive/4.7.2-stable/). Lisans (kredide durmalı): [MIT](https://godotengine.org/license/). Web notları: [Exporting for the Web](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html).

---

## 1. Çekirdek döngü

Kılıçhane, üstten bakışlı 2D piksel bir demirci dükkânıdır: solda ocak ve örs, sağda tezgâh. Oyuncu toptancıdan cevher alır, örste kısa bir dövme (zamanlama) ile silah üretir; kalite vuruş isabetine bağlıdır. Savaşçı kapıdan girer, isteğini söyler; doğru iş teslim edilince altın ve itibar gelir, kötü iş ucuza gider veya iade olur. Kazanç örse, körüğe, vitrine ve yeni tariflere yatar. Bu bir parti/ritim oyunu değil: minioyun kısa tutulur, asıl derinlik üretim ekonomisi ve hissedilir yükseltmelerdedir. Blacksmith Master kopyalanmaz: çok katlı depo, çalışan ordusu, kuşatma makineleri ve bant otomasyonu yoktur. İlk model Monkey Mart’ın ilk reyonu ile Recettear’ın kısa gün hedefidir — bir tezgâh, bir kuyruk, bir yükseltme çizgisi. Referanslar (kapsam değil, döngü dersi): Blacksmith Master (cevher–satış zinciri; kapsamı alma), Weapon Shop Fantasy (2D silah dükkânı), Potion Craft (üretimin elde görünmesi), Recettear / Moonlighter (müşteri, fiyat, gün).

---

## 2. Dilim kapsamı (1–5. gün)

Araştırma sayfasındaki kural: **ilk dikey dilimin minimumu bir cevher, bir kılıç tarifi, bir müşteri ve bir satıştır.** Bunun üstüne, Fatih’in istediği tycoon hissi için **tek bir örs yükseltmesi** de dilime dahildir (somut üretim farkı olmadan “yükselt” düğmesi sayılmaz). 8–12 tariflik tablo şimdiden veri olarak yazılır; çoğu kapalı kalır, zaman kalırsa gün 4’te birkaç tanesi açılır.

### İçinde (IN)

- Bir malzeme: **Demir Cevheri** (satın alınır).
- Bir tarif: **Kısa Kılıç** (aşağıdaki tablonun dilim satırı).
- Kısa dövme minioyunu + kalite (Kötü / Normal / İyi; Mükemmel örs 3+ için saklanabilir).
- Bir müşteri tipi, satış, altın ve basit envanter.
- **Örs Sv.1 → Sv.2:** bozulma düşer, isabet penceresi biraz genişler, ısı daha yavaş kaçar — yükseltme hemen oynanışta hissedilir.
- Zaman kalırsa: sabah 3–4 savaşçı, akşam kapanış ve gün defteri (gelir, gider, ortalama kalite, sonraki yükseltmeye kalan).
- `OrderSource` arayüzü + `LocalOrderSource` (yapay savaşçılar). Canlı yayın kipi yazılmaz.
- Başlık (Başla) + dükkân + dövme katmanı + yükseltme paneli + gün özeti.
- CREDITS / LICENSES dosyası; tek iş parçacıklı HTML5 denemesi.

### Dışında (OUT)

- Çırak (geç oyun; araştırma da sonraya bırakıyor).
- TikTok LIVE sipariş kipi (yalnızca mimari kanca; ayrıntı yok).
- Depo, işçi ordusu, çok katlı atölye, bant, kuşatma makineleri (Blacksmith Master değil).
- Zindan / savaş (Moonlighter gecesi yok), geniş pazarlık ağacı, 200+ ekipman.
- İkinci dükkân, harita, hikâye bölümleri.
- Steam (başvuru başına 100 ABD doları) ve Google Play (25 ABD doları) — sonra, ayrı karar.
- Ücretli asset, font, analitik, özel alan adı, faturalı API.

6–10 haftalık “tam itch sürümü” (tariflerin çoğu, körük/vitrin kolları, itibarlı sefer siparişi) bu dilimin *sonrasıdır*; dilim bitince içerik açılır.

---

## 3. Tarif taslağı (10 adet; dilimde yalnızca biri)

Fiyatlar **altın**, denge için başlangıç noktasıdır (oynayınca kaydırılır). Başlangıç bakiyesi önerisi: **50 altın**. Demir 5, bakır 7, kömür 3 (kömür ve çelik dilimden sonra). Çelik külçe: körük/ocak yükseltmesiyle `2 Demir + 1 Kömür` (depo değil, ikinci üretim adımı).

Dilimde kodlanan tek satır: **Kısa Kılıç**. Diğerleri `data/recipes.json` (veya `.tres`) içinde durur, kilitli kalır.

| # | Tarif | Girdiler | Açılma koşulu | Taban fiyat | Normal kâr (yaklaşık) |
| --- | --- | --- | ---: | ---: | ---: |
| 1 | **Kısa Kılıç** | 2 Demir | Başlangıç (dilim tarifi) | 18 | 8 |
| 2 | Demir Bıçak | 1 Demir | 3 başarılı satış *veya* Örs Sv.2 | 12 | 7 |
| 3 | Nal | 1 Demir | Örs Sv.2 | 11 | 6 |
| 4 | Bakır Hançer | 2 Bakır | Bakır stoğu açılır (Örs Sv.2 + 8 satış) | 22 | 8 |
| 5 | Mızrak | 3 Demir | Örs Sv.2 ve Kısa Kılıç açık | 28 | 13 |
| 6 | Kalkan | 3 Demir + 1 Bakır | İtibar 2 *veya* 12 satış | 36 | 14 |
| 7 | Pala | 2 Demir + 1 Çelik | Örs Sv.3 | 44 | ~15 |
| 8 | Kazan | 4 Bakır | Örs Sv.3 | 40 | 12 |
| 9 | Yatağan | 3 Çelik | Örs Sv.3 ve Pala açık | 62 | ~20 |
| 10 | Sefer Mızrağı | 3 Çelik + 1 Bakır | İtibar eşiği (sefer siparişleri) | 90 | ~30 |

Kalite çarpanı (taslak): Kötü ×0,5 (çok kötüyse iade / satış yok), Normal ×1,0, İyi ×1,25 + az itibar, Mükemmel ×1,6 + daha çok itibar. Ağaç üç kolda durur: kesici (kılıç–pala–yatağan), sap/savunma (nal–mızrak–kalkan–sefer), bakır işi (hançer–kazan). Yüzlerce düğüm yok.

---

## 4. Ekonomi ve yükseltme taslağı

Amaç: her yükseltme **üretimi** değiştirsin (hız, fire, kalite tavanı, yeni tarif kapısı) — sadece sayı şişmesin. Depo slotu veya işçi alımı yok. Kuyruk bilerek küçük (2–3 savaşçı); tıkanırsan örsü ve körüğü yükseltirsin, raf çentiği açmazsın.

**Başlangıç:** 50 altın, boş stok, Örs Sv.1, körük/vitrin yok. Kısa Kılıç maliyeti 10, taban satış 18 → normalde +8. Örs Sv.2 maliyeti **90 altın** civarı: kabaca 8–12 başarılı satış, yani kısa bir oturumda kazanılmış his.

| Yükseltme | Maliyet (taslak) | Oyuncunun hemen hissettiği fark |
| --- | ---: | --- |
| **Örs Sv.1** (başlangıç) | — | Kalite tavanı İyi; dar isabet penceresi; %15 fire (cevher kaybı); Mükemmel yok |
| **Örs Sv.2** (dilimde var) | ~90 | Fire ~%5; pencere biraz geniş; ısı yavaş düşer; Nal / Mızrak / Bakır kapıları |
| **Örs Sv.3** (sonra) | ~220 | Mükemmel kalite düzenli mümkün; Pala / Yatağan / Kazan; ısı tutma |
| **Örs Sv.4** (sonra) | ~400 | Daha az vuruşla aynı kalite (iş hacmi); üst tarifler rahatlar |
| **Örs Sv.5** (sonra) | ~700 | Fire yok; prestij / sefer işi; usta işi tavanı |
| **Körük** (dilim sonrası, 1–2 kademe) | orta | Kızdırma süresi kısalır; Sv.2’de çelik eritme açılır |
| **Vitrin** (dilim sonrası, 1 kademe) | orta | Müşteri gelişi / sabır biraz artar (kuyruk hâlâ 2–3) |
| **İtibar** (pasif) | — | İyi/mükemmel iş biriktirir; sefer siparişi ve bazı tarifleri açar |

Gün defteri (zaman kalırsa dilimde): ciro, cevher gideri, net, ortalama kalite, örs yükseltmesine kalan altın. Recettear’daki gün hedefinin küçük hali — parti skoru değil, dükkân muhasebesi.

---

## 5. Ekranlar, sahneler ve proje yapısı

**Ekranlar:** Başlık (yalnızca Başla) → Dükkân (ana sahne) → Dövme katmanı (örs minioyunu, üstte veya yan panel) → Yükseltme paneli → Gün özeti. Harita, zindan, ayrı depo sahnesi yok.

Dükkân yerleşimi (araştırma ile aynı): sol ocak/örs, sağ tezgâh, kapıdan giren savaşçı.

Önerilen klasörler (Godot 4, GDScript):

```
res://
  scenes/
    Title.tscn
    Shop.tscn              # ana mekân
    forge/ForgeMinigame.tscn
    ui/HUD.tscn
    ui/UpgradePanel.tscn
    ui/DaySummary.tscn
  autoload/
    GameState.gd           # altın, stok, örs, itibar, gün
    EventBus.gd
  data/
    recipes.json           # veya Recipe.gd + .tres
    upgrades.json
    customers.json
  systems/
    order/Order.gd
    order/OrderSource.gd       # soyut arayüz
    order/LocalOrderSource.gd  # dilim: yapay savaşçılar
    # order/LiveOrderSource.gd  # SONRA, aynı Order şemasını yer
    Inventory.gd
    Quality.gd
    Economy.gd
  assets/                  # sparayt, ses; lisans notu LICENSES.md’de
  LICENSES.md
  CREDITS.md
```

**Veri:** tarifler ve yükseltmeler kodda sabitlenmez; JSON veya Godot Resource (`.tres`). Yeni kılıç eklemek veri satırı + ikon olmalı.

**Kayıt:** `ConfigFile` veya JSON ile tarayıcı `user://` kaydı (itch yeniden yüklemesinde kaybolabilir; dilim için kabul).

### TikTok LIVE için bırakılan yer (ayrıntısız)

Canlı kip sonradır; oyun onlarsız tamdır. Tek kanca: siparişler `OrderSource` üzerinden gelir.

`Order` taslağı: `customer_name`, `recipe_id`, `urgency`, `patience`, `source` (`shop_day` | `live`).  
`OrderSource`: `has_pending()`, `next_order() -> Order`.  
Dilimde yalnızca `LocalOrderSource`. İleride aynı arayüzü uygulayan bir kaynak yorum/hediyeyi `Order`’a çevirir; dükkân, örs ve ekonomi değişmez. Oda boşsa yerel kaynak devreye girer. Kazanmak hediyeye bağlanmaz (araştırma kuralı). Bu plan canlı protokol, bot veya hesap işi içermez.

---

## 6. Günlük takvim (3 veya 5 gün)

Üç güne sıkışırsa 1–3 yeter (minimum dilim + örs Sv.2 + mümkünse gün defteri). 5 gün varsa 4–5 ile içerik, ses ve itch hazırlığı eklenir.

**Gün 1 — Döngünün kemikleri.** 4.7.2 (standart) proje, klasörler, autoload’lar. Placeholder veya Kenney sparaytlarıyla dükkân sahnesi. Demir satın al → Kısa Kılıç döv (minioyun iskeleti) → tek müşteriye sat. Hedef: bir kez “al–döv–sat” tamamlanacak. Kod yoksa bile sahne ve veri şeması net duracak.

**Gün 2 — Üretim derinliği.** Kalite notu fiyata ve itibara işlesin. Örs Sv.2 satın alınır ve **hemen** fark edilsin (fire, pencere, ısı). HUD: altın, demir, örs seviyesi, son kalite. `OrderSource` + `LocalOrderSource`. Yükseltme fiyatı 8–12 satış mesafesinde kalsın.

**Gün 3 — Dükkân günü.** Sabah açılış, 3–4 savaşçı, akşam kapanış, gün defteri. Yanlış teslim / sabır tükenmesi (tek tarifte bile “geç kaldın” olabilir). İsteğe bağlı kayıt. Bu günün sonunda dilim *oynanabilir* sayılır.

**Gün 4 — Cilâ ve kontrollü genişleme.** Tablodan 2–4 kilitli tarif (Bıçak, Nal, Mızrak…), mümkünse bakır. Tek ek yükseltme kolu (körük *veya* vitrin, ikisi birden değil). Kenney sesleri, UI paketi, `LICENSES.md` / `CREDITS.md`. Erken Web export (sürprizleri son güne bırakma).

**Gün 5 — HTML5 ve itch kontrol listesi.** Tek iş parçacıklı export, Chrome ve Firefox’ta dene, sesin ilk tıklamayla açıldığını doğrula, ekran görüntüsü ve Türkçe kısa açıklama taslağı. Yükleme Fatih’in kendi itch hesabından, onayından sonra yapılır — bu planda hesap açılmaz.

---

## 7. Asset’ler, lisanslar ve CREDITS dosyası

Tüm görsel/işitsel kaynaklar ücretsiz ve açık lisanslıdır (ağırlık CC0). Karışık çözünürlük (16×16 ile 18×18) açık sorudur. Eksik yan görünüş örs/ocak sparaytı gerekirse **LibreSprite** veya **Piskel** ile birkaç kare çizilir (araç ücretsiz; çizilen sparayt projeye aittir).

Aşağıdaki paketler 28 Kasım 2026’da sayfaları açılarak doğrulandı. Kullanılan her dosya `LICENSES.md`’ye işlenecek; itch sayfası ve oyun içi kredi de aynı listeyi özetleyecek.

### Önerilen paketler (dilim)

| Paket | Ne işe yarar | Lisans | Kaynak | Not |
| --- | --- | --- | --- | --- |
| **Kenney Tiny Dungeon** (16×16, 130+ sparayt) | Kılıç/eşya ikonları, savaşçı / karakter başlangıcı | CC0 1.0 (atıf zorunlu değil, önerilir) | [kenney.nl/assets/tiny-dungeon](https://kenney.nl/assets/tiny-dungeon) — ayna: [itch.io](https://kenney-assets.itch.io/tiny-dungeon), [OpenGameArt](https://opengameart.org/content/tiny-dungeon) | Resmî sayfada “License: Creative Commons CC0” yazıyor. |
| **Kenney Pixel Platformer** (18×18, 200 dosya) | Yan görünüş zemin, duvar, karakter iskeleti (araştırmanın “yan görünüş” önerisiyle uyumlu) | CC0 1.0 | [kenney.nl/assets/pixel-platformer](https://kenney.nl/assets/pixel-platformer) | Araştırma sayfasında da geçen başlangıç seti. |
| **Kenney UI Pack** (430+ panel, düğme, kaydırıcı) | HUD, yükseltme paneli, gün defteri | CC0 1.0 | [kenney.nl/assets/ui-pack](https://kenney.nl/assets/ui-pack) — ayna: [OpenGameArt](https://opengameart.org/content/ui-pack) | v2.0 yeniden çizilmiş set. |
| **Kenney Impact Sounds** (130 dosya) | Çekiç, vuruş, teslim geri bildirimi | CC0 1.0 | [kenney.nl/assets/impact-sounds](https://kenney.nl/assets/impact-sounds) | Resmî sayfada CC0. |
| **Kenney Interface Sounds** (100 dosya) | Tıklama, onay, satın alma | CC0 1.0 | [kenney.nl/assets/interface-sounds](https://kenney.nl/assets/interface-sounds) | Kenney’nin tüm asset sayfaları CC0 politikası: [kenney.nl/support](https://kenney.nl/support). |
| **16×16 Beginner Pixel Art Item Pack** (benjaminkford) | Cevher, sikke, kılıç, basit UI kutuları | CC0 1.0 (atıf zorunlu değil) | [benjaminkford.itch.io/16x16-beginner-pixel-art-item-pack](https://benjaminkford.itch.io/16x16-beginner-pixel-art-item-pack) | itch “Asset license: CC0”; yazar yorumda public domain olduğunu doğrulamış. |

### Tamamlayıcı / isteğe bağlı

| Paket | Ne işe yarar | Lisans | Kaynak | Dikkat |
| --- | --- | --- | --- | --- |
| **Anvil** (AntumDeluge / nightowl / Momentmal) | Örs sparaytı (16–64 px) | CC0 | [opengameart.org/content/anvil-2](https://opengameart.org/content/anvil-2) | Atıf zorunlu değil; kredide isimler durabilir. |
| **Kenney Medieval RTS** | Ortaçağ yapı / çevre (dış görünüm) | CC0 | [kenney.nl/assets/medieval-rts](https://kenney.nl/assets/medieval-rts), [OpenGameArt](https://opengameart.org/content/medieval-rts-120) | Üstten RTS bakışı; yan görünüş dükkânla stil çakışabilir. |
| **Kenney 1-Bit Pack** | Ek ikon / prototip | CC0 1.0 | [kenney.nl/assets/1-bit-pack](https://kenney.nl/assets/1-bit-pack) | Monokrom; asıl stil değil, yedek. |
| **Pixel Village Pack** (lazydev_OH) | Demirci binası, ocak, örs, tezgâh, silah rafı (770+ PNG) | CC0 1.0 | [lazydev-oh.itch.io/pixel-village-pack](https://lazydev-oh.itch.io/pixel-village-pack) | Tematik olarak en dolu set **ama** üstten / 3/4 bakış (yan görünüş araştırmasıyla çelişir) ve sayfada **tüm piksellerin AI ile üretildiği** açıkça yazıyor. Kullanım kararı Fatih’te; kullanılırsa bu açıklama CREDITS’te durmalı. |

**Kullanılmayacak (lisans veya kapsam):** `[LPC] Blacksmith` (OpenGameArt) — demirci iç mekânı uygun olsa da CC-BY / GPL / OGA-BY karışımı, CC0 değil. MedievalMore kılıç ikonları “ticari kullanım serbest, ham set satışı yasak” diye özel izin metni taşıyor; CC0 değil, dilimde durmayacak.

**Motor ve araçlar (ücretsiz):**

| Araç | Rol | Lisans | Kaynak |
| --- | --- | --- | --- |
| Godot 4.7.2 | Motor, HTML5 | MIT (kredide bildirim gerekir) | [godotengine.org/license](https://godotengine.org/license/) |
| LibreSprite | Eksik piksel / animasyon | GPLv2 (araç); çizdiğin sparayt senin | [libresprite.github.io](https://libresprite.github.io/) |
| Piskel | Tarayıcıda sparayt | Açık kaynak | [piskelapp.com](https://www.piskelapp.com/) |
| itch.io | HTML5 yayını | Yükleme ücretsiz | [itch.io/direct](https://itch.io/direct) |

### Önerilen `LICENSES.md` / `CREDITS.md`

Projede bu iki dosya (veya birleşik tek dosya) duracak. Şablon:

- Oyun: Kılıçhane — Fatih Çuhadar.
- Motor: Godot Engine, MIT, https://godotengine.org/license/
- Her asset satırı: paket adı, yazar, URL, lisans (ör. CC0 1.0), atıf zorunlu mu, (varsa) AI açıklaması.
- “CC0 atıf istemez; yine de teşekkür için Kenney, … listelenmiştir.”
- Kullanılmayan paket yazılmaz. İndirilen ZIP içindeki `License.txt` olduğu gibi arşivlenir (`assets/licenses/`).

---

## 8. itch.io HTML5 dışa aktarım / yayın kontrol listesi

Godot 4.7 resmi web belgesi ve 2026 itch rehberlerine göre. **Hesap bu planda açılmaz;** yayın Fatih onay verince, kendi itch hesabından yapılır.

**Editör / proje**

- [ ] Godot **4.7.2 standart** (`.NET` değil). Dil: GDScript. Renderer: web için **Compatibility** (Godot 4 web yalnızca **WebGL 2.0**; Forward+/Mobile webde yok).
- [ ] Export şablonu 4.7.2 ile eşleşsin (`Editor → Manage Export Templates`).
- [ ] `Project → Export → Add → Web`.
- [ ] **Variant → Thread Support: kapalı** (`variant/thread_support=false`). 4.3+ varsayılanı bu; SharedArrayBuffer gerekmez.
- [ ] **Variant → Extensions Support: kapalı** (GDExtension yok; bu da izolasyon başlığı ister).
- [ ] Çıktı yolu bir **dosya** olsun: örn. `export/web/index.html` (klasör değil). Godot 4, export adıyla aynı dosya adlarını bekler; `index.html` / `.wasm` / `.pck` **yeniden adlandırılmasın**.
- [ ] Tüm çıktı (html, js, wasm, pck, ses, png) tek ZIP; ZIP’in kökünde `index.html` dursun (üst klasör sarmayın).
- [ ] `audio/general/default_playback_type.web` varsayılan **Sample** kalsın (iş parçacığı olmadan düşük gecikme). Uzun müzik takılırsa yalnızca müzik `Stream`’e alınır; dilimde kısa efekt yeter.
- [ ] PWA / service worker kasten açılmasın (itch’te eski önbellek şaşırtır).

**itch.io sayfa ayarları (yükleme anında)**

- [ ] Kind of project: **HTML**. “This file will be played in the browser” işaretli.
- [ ] **SharedArrayBuffer support: işaretlenmesin.** (Yalnızca Thread/Extensions açıksa gerekir; itch bunu deneysel sayar, oyunu `html.itch.zone`’a taşır, çapraz köken istekleri ve yorumlardaki iframe’ler bozulabilir.)
- [ ] **Click to play: açık** — tarayıcı sesi ilk tıklamayla açar.
- [ ] Gömme boyutu oyun en-boyuna göre (ör. 320×180 veya 640×360 sahne → 2× / 1280×720).
- [ ] Fullscreen düğmesi: oyunda yoksa işaretle. “Mobile friendly” yalnızca telefonda denendikten sonra.
- [ ] Açıklama ve kredi: kısa Türkçe özet + Godot MIT + asset listesi (veya `CREDITS.md` linki / metni).
- [ ] Ücretsiz; “pay what you want” isteğe bağlı ve sonra açılabilir. Özel alan adı yok (`kullanici.itch.io/kilichane` yeterli).

**Yerel doğrulama**

- [ ] Chrome ve Firefox’ta oyna (Safari/WebGL 2.0 sorunları belgede geçiyor; birincil hedef Chromium + Firefox).
- [ ] Konsolda `SharedArrayBuffer` / `crossOriginIsolated` hatası olmamalı.
- [ ] Siyah ekran: genelde yanlış yol, yeniden adlandırılmış dosya veya iş parçacıklı export + kapalı itch kutusu.
- [ ] Ses, satış ve örs yükseltmesi bir tur oynanarak doğrulansın.

---

## 9. Fatih’e açık sorular (en fazla 4)

Fatih 28 Kasım 2026’da yanıtladı:

1. **Art stili ve çözünürlük:** Üstten bakış. Pixel Village Pack (CC0) tamam; uyduğu yerde Kenney Tiny Town / roguelike (Tiny Dungeon) tercih edilecek. Her lisans kaydedilecek.
2. **Çekiç minioyunu tipi:** Ardışık 3–5 vuruş, ısı + ritim.
3. **Depo:** GitHub `FatihCuhadar` altında **özel** repo (`kilichane`). Ücretsiz; ücretli özellik yok.
4. **İlk itch yüklemesi:** Henüz karar verilmedi. itch’e yayın yok, itch hesabı açılmaz.

---

## Onay kapısı

Plan onaylandı (28 Kasım 2026, Avrupa/Istanbul). Dilim uygulaması bu kararlara bağlıdır.

Hâlâ kapalı:

- itch.io veya başka bir mağazada hesap açmak / sayfa oluşturmak / yayınlamak (itch zamanı kararlaştırılmadı),
- Steam / Google Play,
- ücretli servis, özel alan adı, canlı yayın entegrasyonu,
- depo veya işçi ordusu kapsamı.

# XIB Tutorial

Bu proje, UIKit içerisinde XIB (XML Interface Builder) dosyalarının kullanımını ve arayüz bileşenlerinin ayrı dosyalarda tasarlanmasını göstermek amacıyla hazırlanmıştır.

Projede mavi arka plana sahip, görsel ve iki `UILabel` içeren bir header bileşeni hem Storyboard üzerinde hem de ayrı bir XIB dosyasında tasarlanmıştır.

## Ekran Görüntüsü

<table align="center">
  <tr>
    <td align="center">
      <img src="./screenshots/home.png" alt="Storyboard ve XIB ile oluşturulan header görünümleri" width="300" />
      <br />
      <strong>Storyboard ve XIB ile Header</strong>
    </td>
  </tr>
</table>

## Kullanılan Konseptler

### XIB (XML Interface Builder)

XIB, UIKit arayüz bileşenlerini Interface Builder üzerinden görsel olarak tasarlamaya olanak sağlayan dosya formatıdır.

Storyboard'dan farklı olarak XIB dosyaları genellikle bağımsız view bileşenlerini veya tekil ekranları tanımlamak için kullanılır. Bu projede `V_Header.xib` dosyasında bağımsız bir header görünümü oluşturulmuştur.

Header bileşeninde:

- `UIImageView`: Görsel göstermek için kullanılır.
- `UILabel`: Ad Soyad bilgisini göstermek için kullanılır.
- `UILabel`: Süre bilgisini göstermek için kullanılır.
- `UIView`: Bileşenin mavi arka planını oluşturur.

### View Controller İçerisinde XIB Kullanımı

Bu projede `V_Header.xib`, `ViewController` içindeki `viewDidLoad()` metodunda yüklenerek ekrana eklenmiştir. `Bundle.main.loadNibNamed` metoduna XIB dosyasının adı uzantısız olarak (`V_Header`) verilir. Metot, XIB içindeki üst seviye nesneleri döndürür; bu projede ilk nesne `UIView` türüne dönüştürülür.

```swift
guard let header = Bundle.main
    .loadNibNamed("V_Header", owner: nil)?
    .first as? UIView else {
    assertionFailure("V_Header.xib yüklenemedi veya kök nesne UIView değil.")
    return
}
```

XIB'den yüklenen görünümü Auto Layout ile konumlandırabilmek için `translatesAutoresizingMaskIntoConstraints` özelliği kapatılır. Ardından `addSubview(_:)` ile ana View Controller'ın görünüm hiyerarşisine eklenir ve kısıtları tanımlanır:

```swift
header.translatesAutoresizingMaskIntoConstraints = false
view.addSubview(header)

let staticHeaderHeight: CGFloat = 80

NSLayoutConstraint.activate([
    header.topAnchor.constraint(
        equalTo: view.safeAreaLayoutGuide.topAnchor,
        constant: staticHeaderHeight + 24
    ),
    header.leadingAnchor.constraint(equalTo: view.leadingAnchor),
    header.trailingAnchor.constraint(equalTo: view.trailingAnchor),
    header.heightAnchor.constraint(equalToConstant: 80)
])
```

Bu şekilde XIB'de tasarlanan header, Storyboard'daki ekrandan bağımsız olarak kod içinden yüklenip mevcut ekrana yerleştirilir.

### Storyboard ve XIB

Storyboard ve XIB, UIKit arayüzlerini Interface Builder üzerinden tasarlamak için kullanılan iki farklı yaklaşımdır.

**Storyboard:**

- Bir veya daha fazla View Controller içerebilir.
- Ekranlar arasındaki geçişler ve ilişkiler görsel olarak tanımlanabilir.
- Uygulamanın ekran akışını yönetmek için kullanılabilir.

**XIB:**

- Genellikle bağımsız view bileşenleri oluşturmak için kullanılır.
- Bir arayüz bileşeninin kendi dosyasında tasarlanmasını sağlar.
- Tekrar kullanılabilir UI bileşenleri geliştirmek için tercih edilebilir.

Bu projede benzer header tasarımı hem `Main.storyboard` hem de `V_Header.xib` içerisinde oluşturularak iki yaklaşım karşılaştırılmıştır.

### UIView ve UI Components

Hem Storyboard hem de XIB içerisinde `UIView` tabanlı bir header alanı tasarlanmıştır.

Header içerisinde `UIImageView` ve `UILabel` bileşenleri kullanılmıştır. Böylece arayüzün farklı elemanlardan oluşan bir `UIView` hiyerarşisi şeklinde düzenlenmesi gösterilmiştir.

## Proje Yapısı

```text
XIBTutorial/
├── XIBTutorial.xcodeproj/
└── XIBTutorial/
    ├── Assets.xcassets/
    ├── Base.lproj/
    │   ├── LaunchScreen.storyboard
    │   └── Main.storyboard
    ├── V_Header.xib
    ├── AppDelegate.swift
    ├── SceneDelegate.swift
    └── ViewController.swift
```

- `Main.storyboard`: İki farklı View Controller içerisinde header benzeri arayüzler barındırır.
- `V_Header.xib`: Bağımsız header görünümünün tasarımını içerir.
- `ViewController.swift`: `V_Header.xib` dosyasını yükleyip ekrana ekler.

## Teknolojiler

- Swift
- UIKit
- Storyboard
- XIB
- UIView
- UIImageView
- UILabel
- Auto Layout
- Interface Builder

## Kazanımlar

- XIB dosyalarının kullanım amacını öğrenmek.
- Storyboard ve XIB arasındaki farkları anlamak.
- Arayüz bileşenlerini ayrı dosyalarda tasarlamak.
- `Bundle.main.loadNibNamed` ile XIB dosyasını yüklemek.
- XIB'den yüklenen bir görünümü View Controller'a eklemek ve Auto Layout ile konumlandırmak.
- `UIView` hiyerarşisini ve alt bileşenlerini düzenlemek.
- Tekrar kullanılabilir arayüz bileşenlerinin nasıl tasarlanabileceğini öğrenmek.

## Kaynaklar

- [`Bundle.loadNibNamed(_:owner:options:)` API referansı | Apple Developer](https://developer.apple.com/documentation/foundation/bundle/loadnibnamed%28_%3Aowner%3Aoptions%3A%29)
- [`UIView.addSubview(_:)` API referansı | Apple Developer](https://developer.apple.com/documentation/uikit/uiview/addsubview%28_%3A%29)
- [`UIView` API referansı | Apple Developer](https://developer.apple.com/documentation/uikit/uiview)
- [View controller ile arayüzü yönetme | Apple Developer](https://developer.apple.com/documentation/uikit/displaying-and-managing-views-with-a-view-controller)
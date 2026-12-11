# File Manager Basics

Swift ve UIKit kullanılarak geliştirilen bu uygulama, iOS’ta dosya sistemiyle çalışmanın temel yöntemlerini gösterir. Uygulamanın kendi `Documents` dizininde metin dosyası oluşturma, dosyaya yazma, dosyayı okuma ve silme işlemleri yapılır. Ayrıca sistem dosya seçicisiyle seçilen metin dosyasının içeriği okunarak ekranda gösterilir.

## Ekran Görüntüsü

<p align="center">
  <img src="./screenshots/home.png" alt="File Manager Basics uygulamasının ana ekranı" width="300" />
</p>

## Özellikler

- Uygulamanın `Documents` dizinine erişme
- Metin dosyası oluşturma ve içerik yazma
- Uygulamanın oluşturduğu dosyayı okuma
- Okunan metni uygulama arayüzünde gösterme
- İşlem sonunda oluşturulan dosyayı silme
- Sistem dosya seçicisiyle metin dosyası seçme
- Seçilen dosyayı kopya olarak açıp içeriğini ekranda gösterme
- Dosya işlemlerinde oluşabilecek hataları yakalama

## iOS’ta Dosya Sistemi ve Sandbox

iOS uygulamaları, diğer uygulamaların dosyalarına doğrudan erişemeyecek şekilde kendi **sandbox** alanlarında çalışır. Uygulamalar kendi sandbox’ları içindeki `Documents`, `Library` ve `tmp` gibi dizinleri kullanabilir.

Bu projede, uygulamanın oluşturduğu dosyalar için `Documents` dizini kullanılır. Dosya seçiciyle başka bir konumdan seçilen dosyaya erişim ise kullanıcının sistem arayüzü üzerinden verdiği seçimle sağlanır.

## FileManager ve Documents Dizini

Foundation içindeki `FileManager`, dosya ve dizin oluşturma, taşıma, kopyalama ve silme gibi işlemleri yönetir.

Projede `Documents` dizinine `FileManager.default.urls(for:in:)` ile erişilir:

```swift
let directoryURL = FileManager.default.urls(
    for: .documentDirectory,
    in: .userDomainMask
).first
```

`documentDirectory`, uygulamanın belgeler dizinini; `userDomainMask` ise uygulamanın kullanıcıya ait sandbox alanını belirtir.

Dosya URL’si, dizin URL’sine dosya adı eklenerek oluşturulur:

```swift
let fileURL = directoryURL.appendingPathComponent("fileName.txt")
```

Foundation, `Documents` dizinine ulaşmak için `URL.documentsDirectory` özelliğini de sunar. Bu proje, öğrenme amacıyla `FileManager` üzerinden dizin arama yöntemini kullanır.

## Dosyaya Yazma, Okuma ve Silme

**Dosya İşlemleri** düğmesine basıldığında uygulama `Documents` dizininde `fileName.txt` dosyasını oluşturur, `"Dosya içeriği"` metnini dosyaya yazar, içeriği tekrar okur ve ekrandaki metin alanında gösterir. Ardından oluşturduğu dosyayı siler.

İşlemlerin özeti:

| İşlem | Kullanılan API | Uygulamadaki davranış |
|---|---|---|
| Yazma | `String.write(to:atomically:encoding:)` | Metni UTF-8 kodlamasıyla dosyaya yazar. |
| Okuma | `String(contentsOf:encoding:)` | Dosya içeriğini UTF-8 metin olarak okur. |
| Silme | `FileManager.removeItem(at:)` | Oluşturulan dosyayı siler. |

Dosya işlemleri `do-catch` bloğunda yürütülür. Bir işlem başarısız olursa hata yakalanıp Xcode konsoluna yazdırılır.

**Not:** Dosya bu örnekte okunduktan sonra silinir. Bu nedenle uygulama kapatılıp yeniden açıldığında dosya içeriği kalıcı olarak saklanmaz.

## UIDocumentPickerViewController ile Dosya Seçme

`UIDocumentPickerViewController`, kullanıcının sistem dosya seçicisi aracılığıyla dosya seçmesini sağlar. Uygulama, dosya seçicisini yalnızca düz metin dosyalarını gösterecek şekilde açar:

```swift
let documentPickerViewController = UIDocumentPickerViewController(
    forOpeningContentTypes: [.plainText],
    asCopy: true
)

documentPickerViewController.delegate = self
documentPickerViewController.modalPresentationStyle = .formSheet

present(documentPickerViewController, animated: true)
```

- `.plainText`, seçilebilir dosya türünü düz metinle sınırlar.
- `asCopy: true`, seçilen belgenin uygulamaya kopya olarak aktarılmasını ister.
- `delegate`, dosya seçimi ve seçicinin iptal edilmesi gibi sonuçları bildirir.
- `.formSheet`, dosya seçicisinin sunum biçimini belirler.

### Seçilen Dosyanın İçeriğini Okuma

Kullanıcı dosya seçtiğinde `documentPicker(_:didPickDocumentsAt:)` çağrılır. Uygulama seçilen ilk URL’den `Data` oluşturur, veriyi UTF-8 metne dönüştürür ve `UITextView` içinde gösterir:

```swift
func documentPicker(
    _ controller: UIDocumentPickerViewController,
    didPickDocumentsAt urls: [URL]
) {
    guard let fileURL = urls.first else { return }

    do {
        let data = try Data(contentsOf: fileURL)

        guard let content = String(data: data, encoding: .utf8) else {
            print("Dosya içeriği UTF-8 metne dönüştürülemedi.")
            return
        }

        updateContentText(content)
    } catch {
        print("Dosya okunamadı: \(error.localizedDescription)")
    }
}
```

Kullanıcı dosya seçicisini kapatırsa `documentPickerWasCancelled(_:)` çağrılır.

### Ekran İçeriğini Güncelleme

Ekrandaki `UITextView`, uygulama açıldığında `"Henüz okunacak bir içerik yok."` metnini gösterir. Uygulamanın oluşturduğu dosya veya dosya seçicisinden alınan dosya başarıyla okunduğunda `updateContentText(_:)` çağrılır ve metin ekranda güncellenir.

## Uygulamanın Çalışma Akışı

1. Uygulama açıldığında içerik alanında başlangıç mesajı gösterilir.
2. Kullanıcı **Dosya İşlemleri** düğmesine basarsa uygulama `Documents` dizininde `fileName.txt` oluşturur.
3. Uygulama `"Dosya içeriği"` metnini yazar, dosyayı okur ve metni ekranda gösterir.
4. Okuma işleminden sonra oluşturulan dosya silinir.
5. Kullanıcı **Dosya Seç** düğmesine basarsa sistem dosya seçicisi açılır.
6. Kullanıcı bir metin dosyası seçerse uygulama dosyanın kopyasını alır, içeriğini UTF-8 metne dönüştürür ve ekranda gösterir.
7. Dosya işlemlerinde hata oluşursa hata Xcode konsoluna yazdırılır.

## Kullanılan Teknolojiler

- Swift
- UIKit
- Foundation
- `FileManager`
- `URL`
- `Data`
- `UIDocumentPickerViewController`
- `UIDocumentPickerDelegate`
- Uniform Type Identifiers
- Storyboard

## Öğrenilen Konular

- iOS sandbox ve uygulama dosya alanı
- `Documents` dizinine erişme
- `URL` ile dosya konumu oluşturma
- Metin dosyasına yazma, dosyadan okuma ve dosyayı silme
- Sistem dosya seçicisiyle belge seçme
- `UIDocumentPickerDelegate` metotları
- `Data` içeriğini UTF-8 `String` değerine dönüştürme
- Dosya hatalarını `do-catch` ile yakalama
- Okunan dosya içeriğini arayüzde gösterme

## Kaynaklar

- [Dosya sistemini verimli kullanma](https://developer.apple.com/documentation/foundation/using-the-file-system-effectively) — Uygulama dizinleri ve dosya saklama yaklaşımları
- [`FileManager` API referansı](https://developer.apple.com/documentation/foundation/filemanager) — Dosya ve dizin işlemleri
- [`URL.documentsDirectory` API referansı](https://developer.apple.com/documentation/foundation/url/documentsdirectory) — Uygulamanın Documents dizininin URL’sini alma
- [`UIDocumentPickerViewController` API referansı](https://developer.apple.com/documentation/uikit/uidocumentpickerviewcontroller) — Sistem dosya seçicisini sunma
- [`UIDocumentPickerDelegate` API referansı](https://developer.apple.com/documentation/uikit/uidocumentpickerdelegate) — Dosya seçimi ve iptal sonuçlarını alma
- [`String.write(to:atomically:encoding:)` API referansı](https://developer.apple.com/documentation/swift/stringprotocol/write(to:atomically:encoding:)) — Metni bir dosya URL’sine yazma
- [`Data(contentsOf:options:)` API referansı](https://developer.apple.com/documentation/foundation/data/init(contentsOf:options:)) — URL’deki dosya verisini okuma
# Camera And Gallery

Bu uygulama, iOS’ta kameradan fotoğraf çekmeyi ve fotoğraf arşivinden görsel seçmeyi gösterir. Seçilen veya çekilen görsel uygulama ekranındaki `UIImageView` bileşeninde görüntülenir.

Uygulama UIKit ve AVFoundation framework’leriyle, Storyboard tabanlı bir arayüz kullanılarak geliştirilmiştir.

## Ekran Görüntüsü

\<p align="center">   \<img src="./screenshots/home.png" alt="Camera And Gallery ana ekranı" width="300"> \</p>

## Konu: Kamera ve Galeri Kullanımı

Kamera veya fotoğraf arşivi gibi kişisel kaynaklara erişirken kullanıcı gizliliğini gözetmek gerekir. iOS, kamera erişimini izin durumlarıyla yönetir ve izin açıklamalarını uygulamanın `Info.plist` yapılandırmasından alır.

Bu uygulamada kullanıcı ana ekrandaki **Kamera Aç** veya **Galeri Aç** butonuna basarak ilgili sistem arayüzünü açar.

### Kamera İzin Durumunu Kontrol Etme

AVFoundation içindeki `AVCaptureDevice`, kamera ve mikrofon gibi medya yakalama kaynaklarının izin durumlarını kontrol etmek için kullanılır.

Uygulama kamera durumunu şu şekilde alır:

```swift
let status = AVCaptureDevice.authorizationStatus(for: .video)
```

Kamera için `.video` medya türü kullanılır. İzin durumu `AVAuthorizationStatus` değerlerinden biri olabilir:

| Durum            | Açıklama                                                    |
| ---------------- | ----------------------------------------------------------- |
| `.notDetermined` | Kullanıcı henüz izin isteğine yanıt vermemiştir.            |
| `.restricted`    | Sistem kısıtlamaları nedeniyle kamera erişimi kullanılamaz. |
| `.denied`        | Kullanıcı kamera erişimini reddetmiştir.                    |
| `.authorized`    | Kullanıcı kamera erişimine izin vermiştir.                  |

Uygulama kamera butonuna basıldığında bu durumu kontrol eder. İzin verilmişse veya henüz karara bağlanmamışsa kamera arayüzünü açmayı dener. Erişim kısıtlıysa ya da reddedilmişse kullanıcıya bilgi veren bir uyarı gösterir.

### Kamera ve Fotoğraf Arşivi Kullanım Açıklamaları

Uygulama, kamera ve fotoğraf arşivi kullanım açıklamalarını Xcode proje ayarlarında tanımlar. Xcode bu değerleri oluşturulan uygulamanın `Info.plist` dosyasına ekler.

Kullanılan anahtarlar:

| `Info.plist` anahtarı            | Kullanım amacı                                             |
| -------------------------------- | ---------------------------------------------------------- |
| `NSCameraUsageDescription`       | Kameraya neden erişileceğini kullanıcıya açıklar.          |
| `NSPhotoLibraryUsageDescription` | Fotoğraf arşivine neden erişileceğini kullanıcıya açıklar. |

Örnek açıklamalar:

```xml
<key>NSCameraUsageDescription</key>
<string>Kamera erişimine izin vermelisiniz</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>Galeri erişimine izin vermelisiniz</string>
```

Bu açıklamalar uygulamanın ne için erişim istediğini açık ve anlaşılır biçimde belirtmelidir. Gerekli kullanım açıklaması olmadan korumalı bir kaynağa erişmeye çalışmak uygulamanın çalışmasını engelleyebilir.

### UIImagePickerController ile Kamera Açma

UIKit içindeki `UIImagePickerController`, fotoğraf çekmek veya medya arşivinden görsel seçmek için sistem arayüzü sunar.

Uygulama kamera kaynağının cihazda kullanılabilir olup olmadığını kontrol eder ve kullanılabiliyorsa picker’ı kamera modunda açar:

```swift
func openCamera() {
    if UIImagePickerController.isSourceTypeAvailable(.camera) {
        let imagePicker = UIImagePickerController()
        imagePicker.delegate = self
        imagePicker.sourceType = .camera
        present(imagePicker, animated: true)
    }
}
```

Kamera erişimi için `AVCaptureDevice.authorizationStatus(for: .video)` ile mevcut durum kontrol edilir. Kamera arayüzü açıldığında, ilk kullanımda sistem kullanıcıdan izin isteyebilir.

### Fotoğraf Arşivinden Görsel Seçme

**Galeri Aç** butonu, `UIImagePickerController` nesnesini `.photoLibrary` kaynağıyla açar:

```swift
func openGallery() {
    let imagePicker = UIImagePickerController()
    imagePicker.delegate = self
    imagePicker.sourceType = .photoLibrary
    present(imagePicker, animated: true)
}
```

Kullanıcı sistem arayüzünden bir görsel seçtiğinde picker sonucu delegate metoduna iletir. Seçilen görsel `UIImageView` bileşeninde gösterilir.

### Seçilen Görseli Ekranda Gösterme

View controller, picker’dan dönen görseli `UIImagePickerControllerDelegate` aracılığıyla alır:

```swift
func imagePickerController(
    _ picker: UIImagePickerController,
    didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
) {
    if let image = info[.originalImage] as? UIImage {
        selectedImageView.image = image
    }

    dismiss(animated: true)
}
```

Bu metotta `.originalImage` anahtarıyla alınan görsel, ekrandaki `selectedImageView` bileşenine atanır ve picker kapatılır.

### Kamera Erişimi Reddedildiğinde

Kullanıcı kamera erişimini daha önce reddetmişse uygulama kendi içinden sistem izin penceresini yeniden gösteremez. Bu durumda uygulama, erişimin Ayarlar üzerinden açılması gerektiğini belirten bir uyarı gösterir.

Uyarıdaki **Ayarlar** seçeneği uygulamanın kendi ayarlar sayfasını açar:

```swift
guard let settingsURL = URL(string: UIApplication.openSettingsURLString) else {
    return
}

UIApplication.shared.open(settingsURL)
```

Kullanıcı kamera erişimini cihaz ayarlarından değiştirebilir.

### Güncel Fotoğraf Seçici Yaklaşımı

Bu uygulama öğrenme amacıyla UIKit’in `UIImagePickerController` bileşenini kullanır. Apple, yalnızca fotoğraf veya video seçmeye ihtiyaç duyan yeni uygulamalarda daha güncel ve gizlilik odaklı `PHPickerViewController` yaklaşımını önerir. Sistem tarafından yönetilen bu seçici, uygulamanın kullanıcının tüm fotoğraf arşivine erişmesini gerektirmeden seçilen öğeleri uygulamaya iletebilir.

Kamera arayüzünü açmak için `UIImagePickerController` bu projede kullanılmaya devam eder; fotoğraf arşivi seçimi içinse yeni projelerde `PHPickerViewController` değerlendirilmelidir.

## Uygulamanın Çalışma Akışı

1. Kullanıcı ana ekrandan **Kamera Aç** veya **Galeri Aç** seçeneğine dokunur.
2. **Kamera Aç** seçildiğinde uygulama, `AVCaptureDevice.authorizationStatus(for: .video)` ile kamera iznini kontrol eder.
3. Kamera kullanılabilir ve erişim uygunsa kamera arayüzü açılır; izin reddedilmiş veya kısıtlanmışsa kullanıcı bilgilendirilir.
4. **Galeri Aç** seçildiğinde fotoğraf arşivi seçicisi açılır.
5. Kullanıcı fotoğraf çektiğinde veya bir görsel seçtiğinde sonuç delegate metoduna iletilir.
6. Görsel ekrandaki `UIImageView` bileşeninde gösterilir.

## Kullanılan Teknolojiler

- Swift
- UIKit
- AVFoundation
- `UIImagePickerController`
- Xcode
- Interface Builder (Storyboard)

## Öğrenilenler

- iOS’ta kamera izin durumlarını kontrol etme
- `AVCaptureDevice` ve `AVAuthorizationStatus` kullanımı
- Kamera ve fotoğraf arşivi için gizlilik açıklamalarını yapılandırma
- `UIImagePickerController` ile kamera arayüzünü açma
- Fotoğraf arşivinden görsel seçme
- `UIImagePickerControllerDelegate` ile seçilen görseli alma
- `UIImageView` üzerinde görsel gösterme
- Kamera erişimi reddedildiğinde kullanıcıyı uygulama ayarlarına yönlendirme
- `UIImagePickerController` ile `PHPickerViewController` arasındaki güncel kullanım farkı

## Kaynaklar

- [Kamera ve medya yakalama için izin isteme](https://developer.apple.com/documentation/avfoundation/requesting-authorization-to-capture-and-save-media)
- [`AVCaptureDevice` API referansı](https://developer.apple.com/documentation/avfoundation/avcapturedevice)
- [`AVAuthorizationStatus` API referansı](https://developer.apple.com/documentation/avfoundation/avauthorizationstatus)
- [`UIImagePickerController` API referansı](https://developer.apple.com/documentation/uikit/uiimagepickercontroller)
- [Fotoğraflar uygulamasında gizliliği iyileştirme](https://developer.apple.com/documentation/photokit/delivering-an-enhanced-privacy-experience-in-your-photos-app)

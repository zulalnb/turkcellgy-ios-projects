# Map Basics

Bu proje, iOS uygulamalarında harita görüntüleme ve mevcut konumu kullanma yöntemlerini gösterir. Kullanıcı, aynı ekranda Google Maps ve Apple Maps arasında geçiş yapabilir.

Google Maps SDK, MapKit ve Core Location kullanılan uygulamada Google Maps başlangıç haritası olarak açılır. Apple Maps seçildiğinde uygulama konum izni ister ve izin verildiyse cihazın mevcut konumunu gösterir.

## Ekran Görüntüleri

<table align="center">
  <tr>
    <td align="center" width="50%">
      <img src="./screenshots/apple-maps.png" alt="Apple Maps üzerinde mevcut konum" width="300" />
      <br />
      <strong>Apple Maps</strong>
    </td>
    <td align="center" width="50%">
      <img src="./screenshots/google-maps.png" alt="Google Maps üzerinde Topkapı Sarayı işaretçisi" width="300" />
      <br />
      <strong>Google Maps</strong>
    </td>
  </tr>
</table>

## Uygulama Akışı

1. Uygulama açıldığında Google Maps haritası hazırlanıp gösterilir.
2. Google Maps, `41.012102, 28.981644` koordinatlarına ve `14.0` yakınlaştırma seviyesine odaklanır.
3. Bu koordinat üzerinde **Topkapı Sarayı** başlıklı ve **İstanbul** açıklamalı bir marker gösterilir.
4. Kullanıcı üstteki `UISegmentedControl` ile **Apple Maps** seçeneğine geçtiğinde Apple haritası ilk kez oluşturulur.
5. Core Location, konum izni durumunu kontrol eder. Kullanıcı henüz seçim yapmadıysa izin penceresi gösterilir.
6. İzin verilirse mevcut konum alınır, haritaya işaretçi eklenir ve haritanın görünür bölgesi bu konuma göre ayarlanır.
7. İzin reddedilmiş veya kısıtlanmışsa kullanıcıya uyarı gösterilir. Kullanıcı Ayarlar’a gidebilir veya Google Maps ekranına dönebilir.

## Harita Görünümünü Değiştirme

Storyboard’daki `UISegmentedControl`, seçilen harita sağlayıcısını belirler. Harita görünümleri ilk kullanımda oluşturulur ve aynı `mapContainerView` içine Auto Layout ile kenarlara sabitlenir.

- `GMSMapView`, Google Maps görünümünü sağlar.
- `MKMapView`, Apple Maps görünümünü sağlar.
- `isHidden` özelliği, seçili olmayan harita görünümünü gizler.

Apple Maps görünümü ilk seçimde oluşturulur. Sonraki geçişlerde mevcut görünüm tekrar kullanılır ve uygulama izin durumunu kontrol eder.

## Google Maps SDK

Google Maps, Swift Package Manager üzerinden projeye eklenen Google Maps SDK ile görüntülenir.

Projede:

- `GMSMapView` harita görünümünü oluşturur.
- `GMSCameraPosition` başlangıç koordinatını ve yakınlaştırma seviyesini ayarlar.
- `GMSMarker` Topkapı Sarayı için işaretçi oluşturur.
- Marker’ın `title` ve `snippet` özellikleri işaretçiye dokunulduğunda görünen başlık ve açıklamayı belirler.
- `GMSServices.provideAPIKey(_:)` Google Maps SDK’yı API anahtarıyla başlatır.

### Google Maps API Anahtarını Yapılandırma

Uygulama, `GOOGLE_MAPS_API_KEY` isimli ortam değişkenini okur. Değer bulunamazsa uygulama başlangıçta hata vererek durur.

Xcode’da anahtarı çalıştırma ayarına eklemek için:

1. **Product > Scheme > Edit Scheme** menüsünü açın.
2. **Run > Arguments > Environment Variables** bölümüne gidin.
3. `GOOGLE_MAPS_API_KEY` adında yeni bir değişken oluşturup kendi anahtarınızı girin.

Gerçek API anahtarlarını kaynak koduna veya Git deposuna eklemeyin. Google Cloud Console’da Maps SDK for iOS’u etkinleştirin ve anahtarı gerekli uygulama/API kısıtlamalarıyla sınırlandırın.

## Core Location ve İzin Yönetimi

Core Location, uygulamanın cihaz konumuna erişmesini ve konum güncellemelerini almasını sağlar. Projede bu işlemler `CLLocationManager` ile yürütülür.

Apple Maps ilk kez seçildiğinde `setupAppleMap()`:

- `CLLocationManager` oluşturur.
- View Controller’ı konum yöneticisinin delegate’i olarak atar.
- İstenen doğruluğu `kCLLocationAccuracyBest` olarak ayarlar.
- Mevcut kodda `requestAlwaysAuthorization()` çağrısıyla izin ister.

İzin durumundaki değişiklik `locationManagerDidChangeAuthorization(_:)` üzerinden ele alınır. Yetki verildiğinde `startUpdatingLocation()` çağrılır; izin reddedildiğinde veya erişim kısıtlandığında kullanıcı bilgilendirilir.

Konum açıklamaları Xcode proje ayarlarında tanımlıdır ve uygulamanın oluşturulan `Info.plist` dosyasına eklenir:

- `NSLocationWhenInUseUsageDescription`
- `NSLocationAlwaysAndWhenInUseUsageDescription`

**İzin düzeyi hakkında:** Mevcut kod `Always` yetkisi istiyor. Uygulama yalnızca kullanıcı Apple Maps ekranını açık tutarken konum gösterecekse Apple, daha sınırlı ve gizlilik odaklı `When In Use` yetkisini tercih etmenizi öneriyor. Arka planda konum güncellemesi gerekmiyorsa `requestWhenInUseAuthorization()` yeterlidir; izin açıklaması ve Xcode ayarları da buna göre düzenlenmelidir.

## MapKit ile Mevcut Konumu Gösterme

MapKit, Apple haritalarını uygulama içinde görüntülemek için kullanılır. Projede `MKMapView` oluşturulur ve Core Location’dan gelen koordinat bu haritada gösterilir.

`locationManager(_:didUpdateLocations:)` yeni konum geldiğinde:

1. Son `CLLocation` değeri alınır.
2. Koordinat, `MapAnnotation` nesnesiyle haritaya eklenir.
3. `MKCoordinateRegion` oluşturularak harita bu konuma odaklanır.
4. `setRegion(_:animated:)` ile görünür harita alanı güncellenir.

`MapAnnotation`, `MKAnnotation` protokolünü uygulayan ve koordinatı MapKit’e sağlayan özel bir sınıftır.

## İzin Reddedildiğinde

Kullanıcı konum erişimini reddeder veya erişim sistem tarafından kısıtlanırsa uygulama `UIAlertController` ile kullanıcıyı bilgilendirir.

- **Ayarları Aç** seçeneği `UIApplication.openSettingsURLString` üzerinden uygulamanın Ayarlar sayfasını açar.
- **Vazgeç** seçeneği harita seçimini Google Maps’e döndürür.

## Uygulamadaki Mevcut Davranışlar

- Her yeni konum güncellemesinde `didUpdateLocations` yeni bir `MapAnnotation` ekler. Uzun süre konum güncellemesi alınırsa haritada birden fazla işaretçi birikebilir.
- Apple Maps’ten Google Maps’e geçildiğinde mevcut kod `stopUpdatingLocation()` çağırmaz; konum güncellemeleri devam edebilir. Gerçek uygulamada harita gizlendiğinde konum gerekmiyorsa güncellemeler durdurulmalıdır.

## Kullanılan Teknolojiler

- Swift
- UIKit
- Core Location
- MapKit
- Google Maps SDK for iOS
- Swift Package Manager
- Storyboard
- Auto Layout

## Öğrenilen Konular

- `MKMapView` ve `GMSMapView` ile harita görüntüleme
- `UISegmentedControl` ile harita sağlayıcıları arasında geçiş
- Google Maps kamerasını koordinat ve yakınlaştırma seviyesiyle başlatma
- `GMSMarker` ile haritada işaretçi gösterme
- `CLLocationManager` ile konum izni ve konum güncellemelerini yönetme
- `locationManagerDidChangeAuthorization(_:)` ile izin durumunu izleme
- `MKAnnotation` ile Apple Maps üzerinde özel konum işaretleme
- Google Maps API anahtarını çalıştırma yapılandırmasından sağlama

## Kaynaklar

- [Konum servislerini kullanmak için izin isteme](https://developer.apple.com/documentation/corelocation/requesting-authorization-to-use-location-services)
- [`CLLocationManager` API referansı](https://developer.apple.com/documentation/corelocation/cllocationmanager)
- [`locationManagerDidChangeAuthorization(_:)` API referansı](https://developer.apple.com/documentation/corelocation/cllocationmanagerdelegate/locationmanagerdidchangeauthorization(_:))
- [`MKMapView` API referansı](https://developer.apple.com/documentation/mapkit/mkmapview)
- [Apple MapKit](https://developer.apple.com/documentation/mapkit)
- [Google Maps SDK ile iOS uygulamasına harita ekleme](https://developers.google.com/maps/documentation/ios-sdk/map)
- [`GMSMarker` API referansı](https://developers.google.com/maps/documentation/ios-sdk/reference/objc/Classes/GMSMarker)
- [Google Maps SDK for iOS API anahtarı kurulum rehberi](https://developers.google.com/maps/documentation/ios-sdk/get-api-key)
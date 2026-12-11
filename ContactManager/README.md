# Contact Manager

Swift ve UIKit kullanılarak geliştirilen bu uygulama, kişileri Core Data ile cihazda saklamayı ve yönetmeyi gösterir. Kullanıcılar kişi ekleyebilir, kişi bilgilerini düzenleyebilir, kayıtları silebilir ve kişi listesinde aşağı kaydırdıkça yeni kayıtların yüklenmesini sağlayabilir.

## Ekran Görüntüleri

<table align="center">
  <tr>
    <td align="center" width="50%">
      <img src="./screenshots/home.png" alt="Kişi listesi" width="300" />
      <br />
      <strong>Kişi Listesi</strong>
    </td>
    <td align="center" width="50%">
      <img src="./screenshots/contact-form.png" alt="Kişi ekleme ve düzenleme formu" width="300" />
      <br />
      <strong>Kişi Formu</strong>
    </td>
  </tr>
</table>

## Özellikler

- Kişi ekleme, düzenleme ve silme
- Ad, soyad ve e-posta bilgilerini saklama
- E-posta alanının biçimini kontrol etme ve tekrar kullanılmasını engelleme
- Kişileri ad ve soyada göre sıralama
- Listeyi aşağı kaydırdıkça kayıtları sayfalar hâlinde yükleme
- Kişi listesi boşken açıklama ve ekleme butonu gösterme
- Core Data ile cihazda kalıcı veri saklama

## Core Data

Core Data, uygulama verilerini model nesneleri olarak yönetmek ve kalıcı olarak saklamak için kullanılan Apple framework’üdür.

Bu projede `ContactManager.xcdatamodeld` veri modeli içinde `Contact` Entity’si tanımlanmıştır:

| Attribute | Type |
|---|---|
| `firstName` | String |
| `lastName` | String |
| `email` | String |

Projede kullanılan temel Core Data bileşenleri:

- **`NSPersistentContainer`:** Core Data modelini, context’i ve persistent store’u bir arada yönetir.
- **`NSManagedObjectContext`:** Kayıtlar üzerinde yapılan değişiklikleri takip eder; ekleme, düzenleme ve silme işlemleri bu context üzerinden yürütülür.
- **`NSFetchRequest`:** Veri deposundan hangi kayıtların getirileceğini tanımlar.
- **`NSSortDescriptor`:** Sorgu sonucundaki kayıtların hangi alanlara göre sıralanacağını belirtir.

## Kişi Yönetimi

Uygulama, kişi kayıtları için temel CRUD işlemlerini gerçekleştirir:

| İşlem | Uygulamadaki karşılığı |
|---|---|
| Create | Yeni kişi kaydı oluşturma |
| Read | Kişileri Core Data’dan getirip listede gösterme |
| Update | Var olan kişinin bilgilerini düzenleme |
| Delete | Kişi kaydını silme |

### Kişi Ekleme ve Düzenleme

Kişi ekleme ve düzenleme işlemlerinde `ContactFormViewController` kullanılır.

- Yeni kişi eklenirken form boş açılır.
- Listeden bir kişi seçildiğinde o kaydın `NSManagedObjectID` değeri forma iletilir ve kişi bilgileri doldurulur.
- Form kaydedilmeden önce ad, soyad ve e-posta alanlarının boş olmadığı kontrol edilir.
- E-posta biçimi doğrulanır.
- E-posta adresinin başka bir kişide kullanılıp kullanılmadığı büyük/küçük harf duyarsız bir sorguyla kontrol edilir.
- Kayıt başarılı olduğunda form, liste ekranını bilgilendirir. Liste ekranı tekrar görünür olduğunda verileri yeniler.

### Kişi Silme

Kullanıcı bir kişiyi silmek istediğinde önce onay penceresi gösterilir. Silme onaylanırsa kayıt mevcut `NSManagedObjectContext` üzerinden silinir, değişiklikler kaydedilir ve liste baştan yüklenir.

## Listeleme ve Alfabetik Sıralama

Kişiler `UITableView` içinde gösterilir. Liste verisini hazırlama ve hücreleri sağlama sorumluluğu `UITableViewDataSource` protokolünü uygulayan `ViewController` tarafından yürütülür. Hücre seçimi, kaydırma ve silme gibi etkileşimler de ilgili tablo görünümü ve kaydırma callback’leri üzerinden yönetilir.

Core Data sorgusunda sıralama iki aşamada yapılır:

1. Kayıtlar `firstName` alanına göre artan sırada düzenlenir.
2. Adlar aynı olduğunda `lastName` alanına göre artan sıra kullanılır.

Yeni kişi ekleme veya mevcut kişiyi güncelleme sonrasında liste ekranına dönüldüğünde `fetchContacts(isRefreshing: true)` çağrılır. Bu işlem kayıtları Core Data’dan yeniden getirir ve tabloyu yeni veriyle günceller.

## Infinite Scroll ve Sayfalama

Kişiler tek seferde topluca yüklenmek yerine 20 kayıtlık sayfalar hâlinde getirilir. Kullanıcı listenin alt kısmına yaklaşınca sonraki sayfa Core Data’dan alınarak mevcut listeye eklenir.

Sayfalama için kullanılan durum değişkenleri:

| Değişken | Görevi |
|---|---|
| `pageSize` | Her sayfada getirilecek kayıt sayısı; bu projede `20` |
| `currentPage` | Sıradaki isteğin sayfa numarası |
| `isLoading` | Devam eden bir yükleme varken yeni sorgu başlatılmasını önler |
| `hasMoreData` | Getirilecek başka kayıt olup olmadığını belirtir |

Akış şu şekilde işler:

1. `scrollViewDidScroll(_:)`, tablonun kaydırma konumunu takip eder.
2. Listenin altına yaklaşık bir ekran yüksekliği kala yeni sayfa istenir. Eşikte `contentHeight - scrollViewHeight * 1.5` hesabı kullanılır.
3. `isLoading` kontrolü, aynı anda birden fazla sorgu başlatılmasını önler.
4. `NSFetchRequest.fetchLimit` her sorgunun en fazla 20 kayıt getirmesini sağlar.
5. `NSFetchRequest.fetchOffset`, sayfanın başlangıç kaydını belirler. Hesaplama `currentPage * pageSize` şeklindedir.
6. Gelen kayıtlar `contacts` dizisinin sonuna eklenir ve tablo yenilenir.
7. Sayfa numarası arttırılır. Gelen kayıt sayısı 20’den azsa `hasMoreData` kapatılır ve yeni sayfa isteği yapılmaz.

Liste yenilenirken sayfa numarası sıfırlanır, mevcut kayıtlar temizlenir ve ilk sayfadan yeniden yükleme başlatılır. Böylece kişi ekleme, düzenleme veya silme sonrasında güncel sıralı liste gösterilir.

## Boş Liste Durumu

İlk Core Data sorgusu tamamlandıktan sonra listede kayıt yoksa boş durum arayüzü gösterilir. Bu arayüzde bilgilendirici bir ikon, **Henüz Kişi Yok** başlığı, açıklama metni ve **Kişi Ekle** butonu bulunur.

İlk sorgu tamamlanmadan boş durum gösterilmez. Böylece veri yüklenirken kullanıcıya yanlışlıkla listenin boş olduğu izlenimi verilmez.

## Uygulama Akışı

1. Uygulama açıldığında ilk 20 kişi Core Data’dan istenir.
2. Kayıtlar ad ve soyada göre sıralanarak listelenir.
3. Liste boşsa kullanıcıya kişi eklemesini sağlayan boş durum ekranı gösterilir.
4. Artı butonu veya boş durumdaki **Kişi Ekle** butonu yeni kişi formunu açar.
5. Bir kişiye dokunmak, seçilen kaydın bilgileriyle düzenleme formunu açar.
6. Form doğrulamaları geçerse kişi Core Data’ya kaydedilir ve liste yenilenir.
7. Kullanıcı alt kısma yaklaştıkça sonraki 20 kayıt yüklenir.
8. Satırdaki silme işlemi başlatıldığında onay istenir; onaydan sonra kayıt silinir ve liste yeniden yüklenir.

## Proje Yapısı

```text
ContactManager/
├── ContactManager.xcodeproj/
└── ContactManager/
    ├── AppDelegate.swift
    ├── SceneDelegate.swift
    ├── ViewController.swift
    ├── ContactFormViewController.swift
    ├── ContactManager.xcdatamodeld/
    ├── Assets.xcassets/
    └── Base.lproj/
        └── Main.storyboard
```

## Kullanılan Teknolojiler

- Swift
- UIKit
- Core Data
- `UITableView`
- `NSPersistentContainer`
- `NSManagedObjectContext`
- `NSFetchRequest`
- `NSSortDescriptor`
- Storyboard

## Öğrenilen Konular

- Core Data ile kalıcı veri saklama
- Entity ve Attribute kavramları
- Core Data CRUD işlemleri
- `NSFetchRequest` ile veri sorgulama
- `fetchLimit` ve `fetchOffset` ile sayfalama
- Kaydırma konumuna göre infinite scroll uygulama
- `UITableView` veri kaynağı ve etkileşimlerini yönetme
- Kişi listesinde sıralama ve yenileme
- Ekleme ve düzenleme için aynı form ekranını kullanma
- Form alanlarını ve e-posta adresini doğrulama
- E-posta adresinin benzersiz olmasını kontrol etme
- Boş liste durumu tasarlama

## Kaynaklar

- [Core Data’ya genel bakış](https://developer.apple.com/documentation/coredata)
- [Core Data yapısını kurma](https://developer.apple.com/documentation/coredata/setting-up-a-core-data-stack)
- [`NSPersistentContainer` API referansı](https://developer.apple.com/documentation/coredata/nspersistentcontainer)
- [`NSFetchRequest` API referansı](https://developer.apple.com/documentation/coredata/nsfetchrequest)
- [`fetchLimit` ile sorgu sonuçlarını sınırlama](https://developer.apple.com/documentation/coredata/nsfetchrequest/fetchlimit)
- [`fetchOffset` ile sorgu sonucunda başlangıç konumunu belirleme](https://developer.apple.com/documentation/coredata/nsfetchrequest/fetchoffset)
- [`UITableViewDataSource` API referansı](https://developer.apple.com/documentation/uikit/uitableviewdatasource)
- [`UITableViewDelegate` API referansı](https://developer.apple.com/documentation/uikit/uitableviewdelegate)
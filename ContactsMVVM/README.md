# Contacts MVVM

Bu proje, iOS uygulamalarında **MVVM (Model-View-ViewModel)** mimarisinin temel kullanımını göstermek amacıyla hazırlanmıştır. Kişi verileri Model katmanında tanımlanır, ViewModel katmanında ekrana sunulmaya hazırlanır ve UIKit ile bir `UITableView` içinde gösterilir.

Uygulama örnek olarak üç sabit kişiyi listeler. Veriler çalışma sırasında bellekte tutulur; Core Data veya başka bir kalıcı depolama yöntemi kullanılmaz.

## MVVM Nedir?

MVVM, uygulama sorumluluklarını üç parçaya ayıran bir mimari yaklaşımdır:

- **Model:** Uygulamanın kullandığı veriyi ve veri yapısını temsil eder.
- **View:** Kullanıcı arayüzünü ve kullanıcı etkileşimlerini yönetir. Bu UIKit projesinde View rolünü `ViewController` üstlenir.
- **ViewModel:** Model verilerini View’ın sunabileceği bir arayüzle sağlar ve ekrana özel sunum mantığını taşır.

<p align="center">
  <img src="./assets/mvvm-architecture.jpg" alt="Model, View ve ViewModel arasındaki MVVM ilişkisi" width="600" />
</p>

Bu ayrım, her tür kodu tek bir View Controller içinde toplamak yerine sorumlulukları ilgili katmanlara yerleştirmeye yardımcı olur. MVVM, UIKit tarafından zorunlu kılınan bir yapı değil, uygulamada benimsenen bir mimari desendir. View ile ViewModel arasındaki iletişimin nasıl kurulacağı da projeye göre değişebilir.

### Model — `Contact`

`Contact`, bir kişinin ad ve soyadını tutan Swift `struct` türüdür:

- `firstName`: Kişinin adı
- `lastName`: Kişinin soyadı

Model, arayüz bileşenlerinden bağımsız olarak kişi verisinin yapısını tanımlar.

### ViewModel — `ContactViewModel` ve `ContactsViewModel`

Projede iki ViewModel bulunur:

**`ContactViewModel`**

Bir `Contact` nesnesini kapsar ve ad ile soyad bilgilerini View’a sunar. Bu örnekte değerler Model’den doğrudan okunur; ek bir biçimlendirme veya iş kuralı uygulanmaz.

**`ContactsViewModel`**

Kişi listesini bellekte tutar ve View’ın listeyle çalışması için şu arayüzü sağlar:

- `contacts`: Kişi modellerini saklar. Dışarıdan doğrudan değiştirilmesini engellemek için `private(set)` olarak tanımlanmıştır.
- `contactCount`: Listedeki kişi sayısını döndürür.
- `contactViewModel(at:)`: Belirtilen sıradaki kişi için `ContactViewModel` oluşturur.
- `populateContacts()`: Örnek üç kişiyi listeye ekler.

### View — `ViewController`

`ViewController`, arayüz ile tablo görünümünü yönetir ve `UITableViewDataSource` ile `UITableViewDelegate` protokollerini uygular.

- `viewDidLoad()` içinde örnek verileri yüklemek için `populateContacts()` çağrılır.
- `numberOfRowsInSection` satır sayısını ViewModel’in `contactCount` özelliğinden alır.
- `cellForRowAt` ilgili kişi için `ContactViewModel` alır ve ad ile soyadı hücrede gösterir.
- `reloadData()` çağrısı, veriler yüklendikten sonra tabloyu yeniden çizdirir.

Hücre içeriği UIKit’in `defaultContentConfiguration()` API’si ile ayarlanır.

## Proje Yapısı

```text
ContactsMVVM/
├── ContactsMVVM.xcodeproj/
└── ContactsMVVM/
    ├── Model/
    │   └── Contact.swift
    ├── View/
    │   └── ViewController.swift
    ├── ViewModel/
    │   └── ContactViewModel.swift
    ├── Assets.xcassets/
    └── Base.lproj/
        └── Main.storyboard
assets/
└── mvvm-architecture.jpg
```

## Veri Akışı

1. `ViewController`, `viewDidLoad()` içinde `populateContacts()` metodunu çağırır.
2. `ContactsViewModel`, üç örnek `Contact` nesnesini bellekteki `contacts` dizisine ekler.
3. `ViewController`, `reloadData()` ile `UITableView`’in verisini yeniler.
4. Tablo, satır sayısını `contactCount` özelliğinden öğrenir.
5. Her satır için View Controller, `contactViewModel(at:)` çağrısıyla ilgili kişinin ViewModel’ini alır.
6. Kişinin ad ve soyadı tablo hücresinde görüntülenir.

Bu örnekte View ile ViewModel arasındaki güncelleme elle yapılır: View Controller verileri yükledikten sonra tabloyu `reloadData()` ile yeniler. Otomatik bağlama, gözlemci veya Combine akışı kullanılmamıştır.

## Kapsam ve Sınırlar

Bu proje MVVM katmanlarının temel görevlerini tanıtmak üzere sade tutulmuştur:

- Kişi verileri sabit örneklerden oluşur ve uygulama yeniden başlatıldığında kalıcı olarak saklanmaz.
- Kişi ekleme, silme veya düzenleme akışı bulunmaz.
- View ile ViewModel arasında otomatik veri bağlama yapılmaz.
- ViewModel’in sorumluluğu örnek verileri sağlamak ve View’ın liste verisine erişmesine yardımcı olmaktır.

## Kullanılan Teknolojiler

- Swift
- UIKit
- MVVM mimarisi
- `UITableView`
- `UITableViewDataSource`
- `UITableViewDelegate`
- Storyboard

## Öğrenilen Konular

- MVVM mimarisinin temel sorumlulukları
- Model, View ve ViewModel katmanlarını ayırma
- Swift `struct` ile veri modeli oluşturma
- ViewModel aracılığıyla veriyi View’a sunma
- `UITableView` için satır sayısını ve hücre içeriğini sağlama
- View Controller ile ViewModel arasındaki elle yönetilen veri akışı

## Kaynaklar

- [Sunum Modeli ve MVVM yaklaşımı — Martin Fowler](https://martinfowler.com/eaaDev/PresentationModel.html)
- [Swift’te yapılar ve sınıflar — The Swift Programming Language](https://docs.swift.org/swift-book/LanguageGuide/ClassesAndStructures.html)
- [Tablo görünümünü verilerle doldurma — Apple Developer](https://developer.apple.com/documentation/uikit/filling-a-table-with-data)
- [`UITableViewDataSource` API referansı — Apple Developer](https://developer.apple.com/documentation/uikit/uitableviewdatasource)
- [`UITableViewDelegate` API referansı — Apple Developer](https://developer.apple.com/documentation/uikit/uitableviewdelegate)
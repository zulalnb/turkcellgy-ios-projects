# Service Hub

ServiceHub, kullanıcıların hizmet sağlayıcı profili oluşturabildiği ve diğer sağlayıcıları görüntüleyebildiği bir iOS uygulamasıdır. **Firebase Authentication** kullanıcı hesabı ve oturum işlemlerini, **Firebase Realtime Database** ise hizmet sağlayıcı profillerini saklamak ve güncel tutmak için kullanılır.

Ana ekrandaki hizmet sağlayıcı listesi yeni kayıtlar geldikçe güncellenir. Liste, tüm kayıtları tek seferde indirmek yerine sonsuz kaydırma ile parça parça yüklenir.

## Ekran Görüntüleri

<table align="center">
  <tr>
    <td align="center" width="50%">
      <img src="./screenshots/home.png" alt="Hizmet sağlayıcıların listelendiği ana ekran" width="300" />
      <br />
      <strong>Ana Sayfa</strong>
    </td>
    <td align="center" width="50%">
      <img src="./screenshots/sign-in.png" alt="Hizmet sağlayıcı kayıt ekranı" width="300" />
      <br />
      <strong>Kayıt Ekranı</strong>
    </td>
  </tr>
</table>

## Firebase

Firebase, Google tarafından sunulan ve mobil veya web uygulamalarının geliştirilmesini kolaylaştıran bir uygulama geliştirme platformudur. Uygulamaların ihtiyaç duyduğu sunucu tarafı işlevleri hazır servisler aracılığıyla sunar. Bu yaklaşım **Backend as a Service (BaaS)** olarak adlandırılır.

Firebase kullanılarak birçok farklı ihtiyaç karşılanabilir:

- **Kimlik doğrulama:** E-posta, şifre veya farklı kimlik sağlayıcılarıyla kullanıcı kaydı ve oturum yönetimi.
- **Veritabanı:** Kullanıcı bilgileri ve uygulama verilerinin saklanması; gerçek zamanlı veri senkronizasyonu.
- **Dosya depolama:** Profil fotoğrafları, görseller, videolar ve belgelerin bulutta saklanması.
- **Bildirimler:** Firebase Cloud Messaging ile uygulamalara push notification gönderilmesi.
- **Analiz ve hata takibi:** Kullanıcı etkileşimlerinin analiz edilmesi ve uygulama hatalarının izlenmesi.

Firebase; sohbet uygulamaları, sosyal medya platformları, e-ticaret uygulamaları, etkinlik ve rezervasyon sistemleri gibi pek çok farklı projede kullanılabilir.

Bu projede Firebase Authentication ve Firebase Realtime Database kullanılır.

## Uygulama Akışı

1. Ana ekran, Realtime Database’den hizmet sağlayıcıları yükler ve en yeni kayıtları listenin başında gösterir.
2. Kullanıcı **Giriş Yap** butonuyla kayıt ekranını açıp ad, soyad, hizmet kategorisi, e-posta ve şifre bilgilerini girer.
3. Form doğrulandıktan sonra Firebase Authentication’da hesap oluşturulur; kullanıcının UID’siyle hizmet sağlayıcı profili Realtime Database’e kaydedilir.
4. Liste, aşağı kaydırıldıkça yeni sayfaları yükler. Yeni kayıtlar da eklenmiş listeye yansıtılır.
5. Giriş yapmış kullanıcı **Çıkış Yap** butonuna bastığında onay verir ve Firebase oturumu kapatılır.

## Firebase Entegrasyonu

### Firebase Authentication

Kayıt ekranındaki form, tüm alanların doldurulup doldurulmadığını ve e-posta biçimini kontrol eder. Gönderim sırasında buton devre dışı bırakılır ve yüklenme göstergesi sunulur; böylece aynı kayıt isteğinin tekrar gönderilmesi önlenir.

Hesap oluşturmak için `createUser(withEmail:password:)` metodu kullanılır. Başarılı kayıt sonrasında Firebase kullanıcıya özel bir UID üretir ve kullanıcı otomatik olarak oturum açmış olur.

Ana ekrandaki butonun metni `Auth.auth().currentUser` üzerinden belirlenir. Kullanıcı oturum açmışsa buton **Çıkış Yap** olarak görünür; bu butona basıldığında çıkış işlemi onay diyaloğuyla tamamlanır. Oturumu olmayan kullanıcı **Giriş Yap** butonuyla bu uygulamadaki kayıt formunu açar.

### Firebase Realtime Database

Kullanıcı profilleri, Authentication tarafından üretilen UID kullanılarak `users` altında saklanır:

```text
users
 ├── userID_1
 │    ├── firstName
 │    ├── lastName
 │    ├── serviceCategory
 │    └── createdAt
 │
 └── userID_2
      ├── firstName
      ├── lastName
      ├── serviceCategory
      └── createdAt

metadata
 ├── latestUserCreatedAt
 └── latestUserId
```

`createdAt`, Firebase sunucu zaman damgası kullanılarak oluşturulur. Yeni profil ve `metadata` bilgileri tek bir `updateChildValues` çağrısıyla yazılır. Veritabanına kayıt başarısız olursa yarım kalmış profil ve Authentication hesabı temizlenmeye çalışılır.

## UITableView ve Sonsuz Kaydırma

Hizmet sağlayıcıları ana ekranda özel hücre kullanan bir `UITableView` içerisinde listelenir. Hücre, kişinin adını, soyadını ve hizmet kategorisini gösterir.

- `numberOfRowsInSection`, yüklü kullanıcı sayısını döndürür.
- `cellForRowAt`, kullanıcı bilgilerini hücreye aktarır.
- `willDisplay`, listenin sonuna yaklaşılınca sonraki sayfanın yüklenmesini başlatır.

### Cursor Tabanlı Sayfalama

Uygulama her istekte 20 kayıt yükler ve daha fazla kayıt olup olmadığını anlamak için bir kayıt fazladan ister. Sorgular `createdAt` değerine göre sıralanır. Firebase’den sıralı gelen kayıtlar, en yeniler başta olacak şekilde ekranda gösterilir.

İlk sayfadan sonra uygulama son yüklenen kaydın `createdAt` değeri ve anahtarını cursor olarak saklar. Kullanıcı listenin son üç satırına yaklaştığında bu cursor kullanılarak önceki kayıtları içeren sonraki sayfa yüklenir. Yeni sayfa yüklenirken alt kısımda bir gösterge görünür; hata olursa yeniden deneme seçeneği sunulur.

Sayfalama ile canlı güncellemelerin aynı kaydı iki kez eklememesi için yüklenen kullanıcı anahtarları bir `Set` içinde tutulur.

### Yeni Kayıtların Canlı Takibi

Uygulama `users` düğümünün tamamını sürekli dinlemek yerine `metadata/latestUserCreatedAt` değerini izler. Yeni kayıt bilgisi geldiğinde yalnızca ekrandaki en yeni kayıttan daha yeni profiller sorgulanır.

Yeni kayıtlar listeye eklenirken kullanıcı deneyimi korunur:

- Kullanıcı listenin başındaysa yeni kayıtlar üstte görünür.
- Kullanıcı listenin aşağısındaysa mevcut okuma konumu sabit tutulur; liste kaydırılıp kullanıcının baktığı satırın yeri değiştirilmez.
- Görülmemiş yeni kayıtlar varsa **Yeni kayıtlar** butonu görünür. Butona dokunmak listeyi başa kaydırır.
- Kullanıcının kendi kaydı oluşturulduğunda liste başa kaydırılır.

Yüklenmiş profillerin verileri de ayrı dinleyicilerle takip edilir; değişiklikler ekrandaki ilgili satıra yansıtılır, silinen kayıtlar listeden kaldırılır. Ana ekran görünmez olduğunda metadata ve kullanıcı dinleyicileri durdurulur, ekran tekrar açıldığında yeniden başlatılır.

## Kayıt Hatası ve Boş Durumlar

Liste henüz kayıt içermiyorsa kullanıcıya boş durum mesajı gösterilir. İlk yükleme sırasında gösterge, daha sonraki sayfalarda ise tablo altındaki yükleme göstergesi kullanılır.

İlk yükleme başarısız olursa hata mesajı ve tekrar deneme seçeneği görünür. Daha önce kayıtlar yüklenmişse sonraki sayfanın yüklenme hatası listenin altındaki alanda gösterilir; kullanıcı yeniden deneyebilir.

## Kullanılan Teknolojiler

- Swift
- UIKit
- `UITableView`, özel Table View Cell ve XIB
- Firebase Authentication
- Firebase Realtime Database
- Firebase SDK ve Swift Package Manager
- Cursor tabanlı sayfalama ve sonsuz kaydırma
- Storyboard

## Kaynaklar

- [Firebase Dokümantasyonu](https://firebase.google.com/docs)
- [Firebase Authentication – Apple platformlarında başlangıç](https://firebase.google.com/docs/auth/ios/start)
- [Firebase Realtime Database – Verileri okuma ve yazma](https://firebase.google.com/docs/database/ios/read-and-write)
- [Firebase Realtime Database – Listeler, sorgular ve sayfalama](https://firebase.google.com/docs/database/ios/lists-of-data)
- [Firebase Realtime Database – Verileri indeksleme](https://firebase.google.com/docs/database/security/indexing-data)
- [Firebase Cloud Messaging](https://firebase.google.com/docs/cloud-messaging)
- [`UITableView` API referansı | Apple Developer](https://developer.apple.com/documentation/uikit/uitableview)
- [`UITableViewDelegate` API referansı | Apple Developer](https://developer.apple.com/documentation/uikit/uitableviewdelegate)
//
//  SignInViewController.swift
//  ServiceHub
//
//  Created by Zülal Nebin on 10.11.2026.
//

import UIKit
import FirebaseAuth
import FirebaseDatabase

class SignInViewController: UIViewController {
    
    // MARK: - Outlets

       @IBOutlet weak var firstNameTextField: UITextField!
       @IBOutlet weak var lastNameTextField: UITextField!
       @IBOutlet weak var serviceCategoryTextField: UITextField!
       @IBOutlet weak var emailTextField: UITextField!
       @IBOutlet weak var passwordTextField: UITextField!
       @IBOutlet weak var saveButton: UIButton!

       // MARK: - Properties

       private var isSubmitting = false
       private var originalButtonConfiguration: UIButton.Configuration?

       // MARK: - Lifecycle

       override func viewDidLoad() {
           super.viewDidLoad()

           originalButtonConfiguration = saveButton.configuration
       }

       // MARK: - Loading State

       private func setLoading(_ isLoading: Bool) {
           isSubmitting = isLoading
           saveButton.isEnabled = !isLoading

           guard var configuration = saveButton.configuration else {
               return
           }

           if isLoading {
               configuration.showsActivityIndicator = true
               configuration.title = "Kaydediliyor..."
           } else if let originalConfiguration = originalButtonConfiguration {
               configuration = originalConfiguration
           }

           saveButton.configuration = configuration
       }

       // MARK: - Account Creation

       private func createAccount(
           email: String,
           password: String,
           firstName: String,
           lastName: String,
           serviceCategory: String
       ) {
           Auth.auth().createUser(withEmail: email, password: password) {
               [weak self] authResult, error in

               guard let self else { return }

               if let error {
                   DispatchQueue.main.async {
                       self.setLoading(false)
                       self.showAlert(message: error.localizedDescription)
                   }
                   return
               }

               guard let user = authResult?.user else {
                   DispatchQueue.main.async {
                       self.setLoading(false)
                       self.showAlert(message: "Kullanıcı kimliği alınamadı.")
                   }
                   return
               }

               self.saveService(
                   user: user,
                   firstName: firstName,
                   lastName: lastName,
                   serviceCategory: serviceCategory
               )
           }
       }

       // MARK: - Save Service

       private func saveService(
           user: FirebaseAuth.User,
           firstName: String,
           lastName: String,
           serviceCategory: String
       ) {
           let userID = user.uid

           // Profil ve metadata tek atomik yazmayla güncellenir; metadata ana ekranda canlı güncellemeyi tetikler.
           let updates: [String: Any] = [
               "users/\(userID)/firstName": firstName,
               "users/\(userID)/lastName": lastName,
               "users/\(userID)/serviceCategory": serviceCategory,
               "users/\(userID)/createdAt": ServerValue.timestamp(),
               "metadata/latestUserCreatedAt": ServerValue.timestamp(),
               "metadata/latestUserId": userID
           ]

           let ref = Database.database().reference()

           ref.updateChildValues(updates) { [weak self] error, _ in
               guard let self else { return }

               if let error {
                   // Veritabanı kaydı başarısız olursa sahipsiz Auth hesabı kalmaması için geri alma başlatılır.
                   self.rollbackAccountCreation(user: user) { cleanupError in
                       DispatchQueue.main.async {
                           self.setLoading(false)

                           var message = """
                           Hesap bilgileri kaydedilemedi:
                           \(error.localizedDescription)
                           """

                           if let cleanupError {
                               message += """

                               Hesap temizlenirken de bir hata oluştu:
                               \(cleanupError)
                               """
                           }

                           self.showAlert(message: message)
                       }
                   }

                   return
               }

               DispatchQueue.main.async {
                   self.setLoading(false)
                   self.view.endEditing(true)
                   self.dismiss(animated: true)
               }
           }
       }

       // MARK: - Rollback

       // Önce yarım kalan veritabanı kaydını, ardından Auth hesabını siler.
       private func rollbackAccountCreation(
           user: FirebaseAuth.User,
           completion: @escaping (String?) -> Void
       ) {
           let userID = user.uid

           let userRef = Database.database()
               .reference()
               .child("users")
               .child(userID)

           userRef.removeValue { error, _ in

               let databaseError = error?.localizedDescription

               user.delete { authError in

                   let authErrorMessage = authError?.localizedDescription

                   var errors: [String] = []

                   if let databaseError {
                       errors.append("Profil silinemedi: \(databaseError)")
                   }

                   if let authErrorMessage {
                       errors.append("Authentication hesabı silinemedi: \(authErrorMessage)")
                   }

                   completion(
                       errors.isEmpty ? nil : errors.joined(separator: "\n")
                   )
               }
           }
       }

       // MARK: - Validation

       private func isValidEmail(_ email: String) -> Bool {
           let emailRegex = #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#

           return email.range(
               of: emailRegex,
               options: .regularExpression
           ) != nil
       }

       // MARK: - Alerts

       private func showAlert(message: String) {
           let alert = UIAlertController(
               title: "Service Hub",
               message: message,
               preferredStyle: .alert
           )

           alert.addAction(
               UIAlertAction(title: "Tamam", style: .default)
           )

           present(alert, animated: true)
       }

       // MARK: - Actions

       @IBAction func saveButtonTapped(_ sender: Any) {
           // Çift tıklamayla aynı kayıt isteğinin tekrar gönderilmesini engeller.
           guard !isSubmitting else { return }

           guard
               let firstName = firstNameTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
               let lastName = lastNameTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
               let serviceCategory = serviceCategoryTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
               let email = emailTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
               let password = passwordTextField.text,
               !firstName.isEmpty,
               !lastName.isEmpty,
               !serviceCategory.isEmpty,
               !email.isEmpty,
               !password.isEmpty
           else {
               showAlert(message: "Lütfen tüm alanları doldurun.")
               return
           }

           guard isValidEmail(email) else {
               showAlert(message: "Lütfen geçerli bir e-posta adresi girin.")
               return
           }

           setLoading(true)

           createAccount(
               email: email,
               password: password,
               firstName: firstName,
               lastName: lastName,
               serviceCategory: serviceCategory
           )
       }

       @IBAction func backButtonTapped(_ sender: Any) {
           dismiss(animated: true)
       }
    
    
    /*
     // MARK: - Navigation
     
     // In a storyboard-based application, you will often want to do a little preparation before navigation
     override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
     // Get the new view controller using segue.destination.
     // Pass the selected object to the new view controller.
     }
     */
    
}

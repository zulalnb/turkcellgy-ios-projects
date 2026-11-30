
//
//  ViewController.swift
//  ContactManager
//
//  Created by Zülal Nebin on 5.11.2026.
//

import UIKit
import CoreData

class ViewController: UIViewController,
                      UITableViewDataSource,
                      UITableViewDelegate,
                      ContactFormViewControllerDelegate {

    /*
     Giriş ekranında kişi listesi bulunacak.
     Giriş ekranındaki + butonuyla yeni kişi eklenebilecek.
     Kişiler alfabetik olarak sıralanacak.
     Kişiye basıldığında düzenleme ekranı açılacak.
     Kişi sola çekildiğinde silinebilecek.
     */

    @IBOutlet weak var contactsTableView: UITableView!

    var contacts: [Contact] = []

    // MARK: - Pagination

    private let pageSize = 20
    private var currentPage = 0
    private var isLoading = false
    private var hasMoreData = true

    // MARK: - List State

    private var hasPendingChanges = false
    private var hasCompletedInitialFetch = false

    // MARK: - Empty State

    private let emptyStateView = UIView()
    private let emptyStateImageView = UIImageView()
    private let emptyStateTitleLabel = UILabel()
    private let emptyStateDescriptionLabel = UILabel()
    private let addContactButton = UIButton(type: .system)

    // MARK: - Core Data Context

    private var context: NSManagedObjectContext {
        (UIApplication.shared.delegate as! AppDelegate)
            .persistentContainer
            .viewContext
    }

    // MARK: - View Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        setupEmptyState()
        fetchContacts(isRefreshing: true)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)

        guard hasPendingChanges else { return }

        hasPendingChanges = false
        fetchContacts(isRefreshing: true)
    }

    // MARK: - ContactFormViewControllerDelegate

    func contactFormDidSave() {
        hasPendingChanges = true
    }

    // MARK: - UITableViewDataSource

    func tableView(
        _ tableView: UITableView,
        numberOfRowsInSection section: Int
    ) -> Int {
        contacts.count
    }

    func tableView(
        _ tableView: UITableView,
        cellForRowAt indexPath: IndexPath
    ) -> UITableViewCell {

        let cell = UITableViewCell(
            style: .default,
            reuseIdentifier: nil
        )

        let contact = contacts[indexPath.row]

        cell.textLabel?.text =
            "\(contact.firstName ?? "") \(contact.lastName ?? "")"

        return cell
    }

    // MARK: - UITableViewDelegate

    func tableView(
        _ tableView: UITableView,
        didSelectRowAt indexPath: IndexPath
    ) {
        performSegue(
            withIdentifier: "sgEditContact",
            sender: contacts[indexPath.row].objectID
        )
    }

    // MARK: - Navigation

    override func prepare(
        for segue: UIStoryboardSegue,
        sender: Any?
    ) {
        if let destinationViewController =
            segue.destination as? ContactFormViewController {

            destinationViewController.delegate = self

            if segue.identifier == "sgEditContact" {
                destinationViewController.contactId =
                    sender as? NSManagedObjectID
            }
        }
    }

    // MARK: - Add Contact

    private func showContactForm() {

        let storyboard = UIStoryboard(
            name: "Main",
            bundle: nil
        )

        guard let viewController = storyboard.instantiateViewController(
            withIdentifier: "ContactFormViewController"
        ) as? ContactFormViewController else {
            return
        }

        viewController.delegate = self

        present(viewController, animated: true)
    }

    // MARK: - Delete Contact

    func tableView(
        _ tableView: UITableView,
        commit editingStyle: UITableViewCell.EditingStyle,
        forRowAt indexPath: IndexPath
    ) {
        guard editingStyle == .delete else { return }

        let contactToDelete = contacts[indexPath.row]

        let alert = UIAlertController(
            title: "Kişiyi Sil",
            message: "Bu kişiyi silmek istediğinizden emin misiniz?",
            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(title: "Vazgeç", style: .cancel)
        )

        alert.addAction(
            UIAlertAction(title: "Sil", style: .destructive) { _ in

                self.context.delete(contactToDelete)

                (UIApplication.shared.delegate as! AppDelegate)
                    .saveContext()

                self.fetchContacts(isRefreshing: true)
            }
        )

        present(alert, animated: true)
    }

    // MARK: - Pagination

    func scrollViewDidScroll(_ scrollView: UIScrollView) {

        let contentHeight = scrollView.contentSize.height
        let scrollViewHeight = scrollView.frame.height
        let offsetY = scrollView.contentOffset.y

        // Load next page when approaching the bottom.
        if offsetY > contentHeight - scrollViewHeight * 1.5 {
            fetchContacts()
        }
    }

    // MARK: - Fetch Contacts

    func fetchContacts(isRefreshing: Bool = false) {

        guard !isLoading else { return }

        if isRefreshing {
            currentPage = 0
            hasMoreData = true
            contacts.removeAll()

            contactsTableView.reloadData()

            // Reset scroll position to the top.
            contactsTableView.setContentOffset(
                CGPoint(
                    x: 0,
                    y: -contactsTableView.adjustedContentInset.top
                ),
                animated: false
            )
        }

        guard hasMoreData else { return }

        isLoading = true

        let fetchRequest: NSFetchRequest<Contact> =
            Contact.fetchRequest()

        // Sort contacts alphabetically.
        fetchRequest.sortDescriptors = [
            NSSortDescriptor(key: "firstName", ascending: true),
            NSSortDescriptor(key: "lastName", ascending: true)
        ]

        // Pagination.
        fetchRequest.fetchLimit = pageSize
        fetchRequest.fetchOffset = currentPage * pageSize

        do {
            let fetchedContacts = try context.fetch(fetchRequest)

            contacts.append(contentsOf: fetchedContacts)

            currentPage += 1

            // Stop pagination when no more records are available.
            hasMoreData = fetchedContacts.count == pageSize

            hasCompletedInitialFetch = true

            contactsTableView.reloadData()

            updateEmptyState()

        } catch {
            print(
                "Failed to fetch contacts: \(error.localizedDescription)"
            )
        }

        isLoading = false
    }

    // MARK: - Empty State

    private func setupEmptyState() {

        // Configure empty state view.
        emptyStateView.backgroundColor = .clear

        // Configure empty state image.
        emptyStateImageView.image = UIImage(
            systemName: "person.crop.rectangle.stack"
        )

        emptyStateImageView.contentMode = .scaleAspectFit
        emptyStateImageView.tintColor = .secondaryLabel
        emptyStateImageView.translatesAutoresizingMaskIntoConstraints = false

        // Configure title.
        emptyStateTitleLabel.text = "Henüz Kişi Yok"

        emptyStateTitleLabel.font = .systemFont(
            ofSize: 20,
            weight: .semibold
        )

        emptyStateTitleLabel.textAlignment = .center

        // Configure description.
        emptyStateDescriptionLabel.text =
            "Kişi listeniz boş. İlk kişinizi ekleyerek başlayın."

        emptyStateDescriptionLabel.font = .systemFont(ofSize: 15)
        emptyStateDescriptionLabel.textColor = .secondaryLabel
        emptyStateDescriptionLabel.textAlignment = .center
        emptyStateDescriptionLabel.numberOfLines = 0

        // Configure button.
        var configuration = UIButton.Configuration.filled()

        configuration.title = "Kişi Ekle"
        configuration.image = UIImage(systemName: "plus")
        configuration.imagePadding = 8
        configuration.cornerStyle = .medium

        addContactButton.configuration = configuration

        // Handle button action.
        addContactButton.addAction(
            UIAction { [weak self] _ in
                self?.showContactForm()
            },
            for: .touchUpInside
        )

        // Create stack view.
        let stackView = UIStackView(
            arrangedSubviews: [
                emptyStateImageView,
                emptyStateTitleLabel,
                emptyStateDescriptionLabel,
                addContactButton
            ]
        )

        stackView.axis = .vertical
        stackView.alignment = .center
        stackView.spacing = 16
        stackView.translatesAutoresizingMaskIntoConstraints = false

        emptyStateView.addSubview(stackView)

        NSLayoutConstraint.activate([

            emptyStateImageView.widthAnchor.constraint(
                equalToConstant: 80
            ),

            emptyStateImageView.heightAnchor.constraint(
                equalToConstant: 80
            ),

            stackView.centerXAnchor.constraint(
                equalTo: emptyStateView.centerXAnchor
            ),

            stackView.centerYAnchor.constraint(
                equalTo: emptyStateView.centerYAnchor
            ),

            stackView.leadingAnchor.constraint(
                greaterThanOrEqualTo: emptyStateView.leadingAnchor,
                constant: 32
            ),

            stackView.trailingAnchor.constraint(
                lessThanOrEqualTo: emptyStateView.trailingAnchor,
                constant: -32
            ),

            emptyStateDescriptionLabel.widthAnchor.constraint(
                lessThanOrEqualToConstant: 280
            )
        ])

        updateEmptyState()
    }

    private func updateEmptyState() {
        contactsTableView.backgroundView =
            hasCompletedInitialFetch && contacts.isEmpty
            ? emptyStateView
            : nil
    }

    // MARK: - Test Data

    // Call this method once to create 100 test contacts.
    // Do not call it every time the application launches.

    func createTestContacts() {

        for index in 1...100 {

            let contact = Contact(context: context)

            contact.firstName = "Contact \(index)"
            contact.lastName = "Test"
            contact.email = "contact\(index)@example.com"
        }

        (UIApplication.shared.delegate as! AppDelegate)
            .saveContext()

        fetchContacts(isRefreshing: true)
    }
}


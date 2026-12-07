//
//  ViewController.swift
//  ServiceHub
//
//  Created by Zülal Nebin on 10.11.2026.
//

import UIKit
import FirebaseAuth
import FirebaseDatabase

// Uygulama açılışında tüm hizmet veren kişilerin adı, soyadı ve hizmet konusu listelenecektir.
// Eğer kullanıcı hizmet vermek isterse giriş yapması gerekecektir.
// Ekranda giriş yap butonu bulunacaktır. Bu butona basıldığında kullanıcı giriş ekranı açılacaktır.
// Giriş eposta ve şifre ile olacaktır.
// Giriş ekranında kullanıcıdan ad, soyad ve hizmet bilgileri alınacaktır.
// Giriş yaptıktan sonra ana ekrana geri dönülecek ve giriş yap butonu kaybolacaktır.
// Uygulama açıldığında kullanıcı daha önce giriş yapmışsa otomatik giriş yapmış olacaktır.

class ViewController: UIViewController {
    
    @IBOutlet weak var serviceProvidersTableView: UITableView!
    @IBOutlet weak var signInButton: UIButton!
    
    var users: [User] = []
    
    private let pageSize: UInt = 20
    private let cellReuseIdentifier = "ServiceProviderTableViewCell"
    
    private lazy var usersRef = Database.database().reference().child("users")
    private lazy var metadataRef = Database.database().reference().child("metadata")
    
    private var loadedUserKeys: Set<String> = []
    private var displayedUserKeys: [String] = []
    private var userCreatedAtByKey: [String: Double] = [:]
    private var lastLoadedKey: String?
    private var lastLoadedCreatedAt: Double?
    private var newestLoadedKey: String?
    private var newestLoadedCreatedAt: Double?
    private var isLoadingPage = false
    private var hasLoadedFirstPage = false
    private var hasMoreData = true
    private var lastPageErrorMessage: String?

    private var metadataObserverHandle: DatabaseHandle?
    private var userObserverHandles: [String: DatabaseHandle] = [:]
    private var isObservingUsers = false
    private var isFetchingNewProviders = false
    private var latestKnownCreatedAt: Double?
    private var lastHandledLatestCreatedAt: Double?
    private var hasUnseenNewProviders = false
    private var isViewVisible = false
    private var pendingScrollToTop = false
    
    private lazy var newProvidersOverlayButton: UIButton = {
        var configuration = UIButton.Configuration.filled()
        configuration.title = "Yeni kayıtlar"
        configuration.image = UIImage(systemName: "arrow.up")
        configuration.imagePadding = 6
        configuration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 12, weight: .semibold)
        configuration.cornerStyle = .capsule
        configuration.baseBackgroundColor = .systemBlue
        configuration.baseForegroundColor = .white
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 14, bottom: 8, trailing: 14)
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = UIFont.systemFont(ofSize: 13, weight: .semibold)
            return outgoing
        }
        
        let button = UIButton(configuration: configuration)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.isHidden = true
        button.alpha = 0
        button.layer.shadowColor = UIColor.black.cgColor
        button.layer.shadowOpacity = 0.16
        button.layer.shadowOffset = CGSize(width: 0, height: 3)
        button.layer.shadowRadius = 6
        button.addTarget(self, action: #selector(newProvidersOverlayButtonTapped), for: .touchUpInside)
        return button
    }()
    
    // Ekran bellekten silinirken Firebase dinleyicilerini kapatarak sızıntıyı önler.
    deinit {
        stopObservingMetadata()
        stopObservingLoadedUsers()
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupTableView()
        setupNewProvidersOverlayButton()
        loadNextPage()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateSignInButton()
        startObservingMetadata()
        startObservingLoadedUsers()
        checkUserProfile()
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        isViewVisible = true
        if pendingScrollToTop {
            pendingScrollToTop = false
            scrollToFirstRow()
        }
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        isViewVisible = false
        // Ekran görünmezken gereksiz ağ dinlemesini durdurur.
        stopObservingMetadata()
        stopObservingLoadedUsers()
    }
    
    // MARK: - Setup
    
    private func setupTableView() {
        let cellNib = UINib(nibName: "ServiceProviderTableViewCell", bundle: nil)
        serviceProvidersTableView.register(cellNib, forCellReuseIdentifier: cellReuseIdentifier)
        serviceProvidersTableView.rowHeight = 68
        // Üste ekleme/silme sırasında contentOffset hesabının sapmaması için tahmini yükseklik kapatılır.
        serviceProvidersTableView.estimatedRowHeight = 0
        serviceProvidersTableView.estimatedSectionHeaderHeight = 0
        serviceProvidersTableView.estimatedSectionFooterHeight = 0
        serviceProvidersTableView.separatorInset = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)
        serviceProvidersTableView.tableFooterView = UIView(frame: .zero)
    }
    
    private func setupNewProvidersOverlayButton() {
        view.addSubview(newProvidersOverlayButton)
        view.bringSubviewToFront(newProvidersOverlayButton)
        
        NSLayoutConstraint.activate([
            newProvidersOverlayButton.centerXAnchor.constraint(equalTo: serviceProvidersTableView.centerXAnchor),
            newProvidersOverlayButton.topAnchor.constraint(equalTo: signInButton.bottomAnchor, constant: 8),
            newProvidersOverlayButton.leadingAnchor.constraint(greaterThanOrEqualTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            newProvidersOverlayButton.trailingAnchor.constraint(lessThanOrEqualTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16)
        ])
    }

    // MARK: - Pagination
    
    private func loadNextPage() {
        guard !isLoadingPage, hasMoreData else { return }
        
        isLoadingPage = true
        lastPageErrorMessage = nil
        updateTableState()
        
        let orderedQuery = usersRef.queryOrdered(byChild: "createdAt")
        // Ek sorgu atmadan devamında veri olup olmadığını anlamak için 1 fazla kayıt çekilir.
        let fetchLimit = pageSize + 1
        let query: DatabaseQuery
        if let lastKey = lastLoadedKey, let lastCreatedAt = lastLoadedCreatedAt {
            // En son yüklenen kayıttan önceki sayfayı cursor bazlı çeker.
            query = orderedQuery
                .queryEnding(beforeValue: lastCreatedAt, childKey: lastKey)
                .queryLimited(toLast: fetchLimit)
        } else {
            query = orderedQuery
                .queryLimited(toLast: fetchLimit)
        }
        
        query.observeSingleEvent(of: .value, with: { [weak self] snapshot in
            DispatchQueue.main.async {
                guard let self else { return }
                
                self.isLoadingPage = false
                
                let childSnapshots = self.newestFirstChildren(of: snapshot)
                let hasMore = childSnapshots.count > Int(self.pageSize)
                let pageSnapshots = hasMore ? Array(childSnapshots.prefix(Int(self.pageSize))) : childSnapshots
                let (newUsers, newUserKeys) = self.makeUsers(from: pageSnapshots)
                
                if let oldest = pageSnapshots.last {
                    self.lastLoadedKey = oldest.key
                    self.lastLoadedCreatedAt = self.createdAt(from: oldest)
                }
                
                self.hasMoreData = hasMore
                
                if !newUsers.isEmpty {
                    self.users.append(contentsOf: newUsers)
                    self.displayedUserKeys.append(contentsOf: newUserKeys)
                    self.serviceProvidersTableView.reloadData()
                    self.observeUsers(forKeys: newUserKeys)
                }
                
                if !self.hasLoadedFirstPage {
                    self.hasLoadedFirstPage = true
                    if let newest = pageSnapshots.first {
                        self.updateNewestLoaded(with: newest)
                    }
                }
                
                self.updateTableState()
                self.fetchNewProvidersIfNeeded()
            }
        }, withCancel: { [weak self] error in
            DispatchQueue.main.async {
                guard let self else { return }
                
                self.isLoadingPage = false
                self.lastPageErrorMessage = error.localizedDescription
                self.updateTableState()
                self.showRetryAlert(message: error.localizedDescription) { [weak self] in
                    self?.loadNextPage()
                }
            }
        })
    }
    
    // Firebase artan sırada döndüğü için en yeni kayıtlar başa gelecek şekilde ters çevrilir.
    private func newestFirstChildren(of snapshot: DataSnapshot?) -> [DataSnapshot] {
        Array(((snapshot?.children.allObjects as? [DataSnapshot]) ?? []).reversed())
    }
    
    private func makeUsers(from childSnapshots: [DataSnapshot]) -> ([User], [String]) {
        var newUsers: [User] = []
        var newUserKeys: [String] = []
        
        for childSnapshot in childSnapshots {
            let key = childSnapshot.key
            // Sayfalama ve canlı güncelleme çakışmalarında mükerrer kaydı engeller.
            guard !loadedUserKeys.contains(key) else { continue }
            guard let value = childSnapshot.value as? [String: Any] else { continue }
            
            let user = User(
                firstName: value["firstName"] as? String ?? "",
                lastName: value["lastName"] as? String ?? "",
                serviceCategory: value["serviceCategory"] as? String ?? ""
            )
            
            loadedUserKeys.insert(key)
            userCreatedAtByKey[key] = createdAt(from: childSnapshot)
            newUsers.append(user)
            newUserKeys.append(key)
        }
        
        return (newUsers, newUserKeys)
    }
    
    private func updateNewestLoaded(with snapshot: DataSnapshot) {
        let snapshotCreatedAt = createdAt(from: snapshot)
        if let newestLoadedCreatedAt, snapshotCreatedAt < newestLoadedCreatedAt { return }
        newestLoadedKey = snapshot.key
        newestLoadedCreatedAt = snapshotCreatedAt
    }
    
    // MARK: - Live Updates
    
    private func fetchNewProvidersIfNeeded() {
        guard hasLoadedFirstPage, !isFetchingNewProviders, let latestKnownCreatedAt else { return }
        guard latestKnownCreatedAt != lastHandledLatestCreatedAt else { return }
        if let newestLoadedCreatedAt, latestKnownCreatedAt <= newestLoadedCreatedAt { return }
        
        lastHandledLatestCreatedAt = latestKnownCreatedAt
        fetchNewProviders()
    }
    
    // Yalnızca yüklü en yeni kayıttan (newestLoadedCreatedAt) daha yeni kayıtları çeker.
    private func fetchNewProviders() {
        isFetchingNewProviders = true
        
        let orderedQuery = usersRef.queryOrdered(byChild: "createdAt")
        let isInitialFill = newestLoadedCreatedAt == nil
        let query: DatabaseQuery
        if let newestLoadedCreatedAt, let newestLoadedKey {
            query = orderedQuery.queryStarting(afterValue: newestLoadedCreatedAt, childKey: newestLoadedKey)
        } else {
            query = orderedQuery.queryLimited(toLast: pageSize + 1)
        }
        
        query.observeSingleEvent(of: .value, with: { [weak self] snapshot in
            DispatchQueue.main.async {
                guard let self else { return }
                
                self.isFetchingNewProviders = false
                
                let childSnapshots = self.newestFirstChildren(of: snapshot)
                let hasMoreInitial = isInitialFill && childSnapshots.count > Int(self.pageSize)
                let targetSnapshots = hasMoreInitial ? Array(childSnapshots.prefix(Int(self.pageSize))) : childSnapshots
                
                if let newest = targetSnapshots.first {
                    self.updateNewestLoaded(with: newest)
                }
                if isInitialFill, self.lastLoadedKey == nil, let oldest = targetSnapshots.last {
                    self.lastLoadedKey = oldest.key
                    self.lastLoadedCreatedAt = self.createdAt(from: oldest)
                    self.hasMoreData = hasMoreInitial
                }
                
                let (newUsers, newUserKeys) = self.makeUsers(from: targetSnapshots)
                let containsOwnRecord = Auth.auth().currentUser.map { newUserKeys.contains($0.uid) } ?? false
                self.insertNewProvidersAtTop(newUsers, keys: newUserKeys, scrollToTop: containsOwnRecord)
                self.fetchNewProvidersIfNeeded()
            }
        }, withCancel: { [weak self] error in
            DispatchQueue.main.async {
                guard let self else { return }
                
                self.isFetchingNewProviders = false
                self.lastHandledLatestCreatedAt = nil
                self.showAlert(message: "Yeni hizmet sağlayıcılar yüklenemedi: \(error.localizedDescription)")
            }
        })
    }
    
    private func insertNewProvidersAtTop(_ newUsers: [User], keys: [String], scrollToTop: Bool) {
        guard !newUsers.isEmpty else { return }
        
        let tableView: UITableView = serviceProvidersTableView
        let wasEmpty = users.isEmpty
        let wasFirstRowVisible = isFirstRowMoreThanHalfVisible
        let anchorIndexPath = tableView.indexPathsForVisibleRows?.first
        let anchorOffset = anchorIndexPath.map { tableView.rectForRow(at: $0).minY - tableView.contentOffset.y }
        
        users.insert(contentsOf: newUsers, at: 0)
        displayedUserKeys.insert(contentsOf: keys, at: 0)
        defer { observeUsers(forKeys: keys) }
        
        guard !wasEmpty else {
            tableView.reloadData()
            updateTableState()
            return
        }
        
        let insertedRows = newUsers.indices.map { IndexPath(row: $0, section: 0) }
        
        // Kullanıcının kendi kaydıysa başa kaydırılır; ekran henüz görünmüyorsa viewDidAppear'a ertelenir.
        if scrollToTop {
            if isViewVisible {
                UIView.performWithoutAnimation {
                    tableView.insertRows(at: insertedRows, with: .none)
                }
                updateTableState()
                scrollToFirstRow()
            } else {
                tableView.reloadData()
                updateTableState()
                pendingScrollToTop = true
            }
            return
        }
        
        if wasFirstRowVisible {
            tableView.insertRows(at: insertedRows, with: .automatic)
            updateTableState()
            return
        }
        
        // Kullanıcı aşağıda geziniyorsa okuduğu satırın kaymaması için scroll konumu sabit tutulur.
        UIView.performWithoutAnimation {
            tableView.insertRows(at: insertedRows, with: .none)
            tableView.layoutIfNeeded()
            if let anchorIndexPath, let anchorOffset {
                let shiftedIndexPath = IndexPath(row: anchorIndexPath.row + newUsers.count, section: 0)
                tableView.contentOffset.y = tableView.rectForRow(at: shiftedIndexPath).minY - anchorOffset
            }
        }
        updateTableState()
        
        hasUnseenNewProviders = true
        setNewProvidersOverlayVisible(true)
    }
    
    private func scrollToFirstRow() {
        hasUnseenNewProviders = false
        setNewProvidersOverlayVisible(false)
        serviceProvidersTableView.setContentOffset(
            CGPoint(x: 0, y: -serviceProvidersTableView.adjustedContentInset.top),
            animated: true
        )
    }
    
    // MARK: - Metadata Listener
    
    // Tüm users düğümü yerine yalnızca metadata izlenir; yeni kayıt geldiğinde fark çekilir.
    private func startObservingMetadata() {
        guard metadataObserverHandle == nil else { return }
        
        metadataObserverHandle = metadataRef.observe(.value, with: { [weak self] snapshot in
            DispatchQueue.main.async {
                guard let self else { return }
                self.latestKnownCreatedAt = self.extractTimestamp(from: snapshot)
                self.fetchNewProvidersIfNeeded()
            }
        }, withCancel: { [weak self] error in
            DispatchQueue.main.async {
                guard let self else { return }
                self.metadataObserverHandle = nil
                self.showAlert(message: "Yeni kayıt bildirimleri dinlenemedi: \(error.localizedDescription)")
            }
        })
    }
    
    private func stopObservingMetadata() {
        guard let handle = metadataObserverHandle else { return }
        metadataRef.removeObserver(withHandle: handle)
        metadataObserverHandle = nil
    }
    
    // MARK: - Loaded User Listeners
    
    private func startObservingLoadedUsers() {
        isObservingUsers = true
        observeUsers(forKeys: displayedUserKeys)
    }
    
    private func stopObservingLoadedUsers() {
        isObservingUsers = false
        guard !userObserverHandles.isEmpty else { return }
        
        for (key, handle) in userObserverHandles {
            usersRef.child(key).removeObserver(withHandle: handle)
        }
        userObserverHandles.removeAll()
    }
    
    private func observeUsers(forKeys keys: [String]) {
        guard isObservingUsers else { return }
        
        for key in keys {
            observeUser(forKey: key)
        }
    }
    
    private func observeUser(forKey key: String) {
        guard isObservingUsers, userObserverHandles[key] == nil else { return }
        
        let userRef = usersRef.child(key)
        let handle = userRef.observe(.value, with: { [weak self] snapshot in
            DispatchQueue.main.async {
                guard let self, self.userObserverHandles[key] != nil else { return }
                self.handleObservedUserSnapshot(snapshot, forKey: key)
            }
        }, withCancel: { [weak self] _ in
            DispatchQueue.main.async {
                self?.userObserverHandles.removeValue(forKey: key)
            }
        })
        
        userObserverHandles[key] = handle
    }
    
    private func stopObservingUser(forKey key: String) {
        guard let handle = userObserverHandles.removeValue(forKey: key) else { return }
        usersRef.child(key).removeObserver(withHandle: handle)
    }
    
    private func handleObservedUserSnapshot(_ snapshot: DataSnapshot, forKey key: String) {
        guard snapshot.exists(), let value = snapshot.value as? [String: Any] else {
            handleDeletedUser(forKey: key)
            return
        }
        
        handleUpdatedUser(forKey: key, value: value, snapshot: snapshot)
    }
    
    private func handleUpdatedUser(forKey key: String, value: [String: Any], snapshot: DataSnapshot) {
        guard let index = displayedUserKeys.firstIndex(of: key), index < users.count else {
            stopObservingUser(forKey: key)
            return
        }
        
        // Cursor olarak tutulan kaydın createdAt değeri değiştiyse ilgili cursor güncellenir.
        let updatedCreatedAt = createdAt(from: snapshot)
        userCreatedAtByKey[key] = updatedCreatedAt
        if key == newestLoadedKey {
            newestLoadedCreatedAt = updatedCreatedAt
        }
        if key == lastLoadedKey {
            lastLoadedCreatedAt = updatedCreatedAt
        }
        
        let updatedUser = User(
            firstName: value["firstName"] as? String ?? "",
            lastName: value["lastName"] as? String ?? "",
            serviceCategory: value["serviceCategory"] as? String ?? ""
        )
        
        let currentUser = users[index]
        guard currentUser.firstName != updatedUser.firstName ||
              currentUser.lastName != updatedUser.lastName ||
              currentUser.serviceCategory != updatedUser.serviceCategory else {
            return
        }
        
        users[index] = updatedUser
        
        let indexPath = IndexPath(row: index, section: 0)
        // Performans için yalnızca ekranda görünür satır yenilenir.
        if serviceProvidersTableView.indexPathsForVisibleRows?.contains(indexPath) == true {
            serviceProvidersTableView.reloadRows(at: [indexPath], with: .fade)
        }
    }
    
    private func handleDeletedUser(forKey key: String) {
        stopObservingUser(forKey: key)
        loadedUserKeys.remove(key)
        userCreatedAtByKey.removeValue(forKey: key)
        
        guard let index = displayedUserKeys.firstIndex(of: key), index < users.count else {
            return
        }
        
        let tableView: UITableView = serviceProvidersTableView
        let anchorIndexPath = tableView.indexPathsForVisibleRows?.first
        let anchorOffset = anchorIndexPath.map { tableView.rectForRow(at: $0).minY - tableView.contentOffset.y }
        
        users.remove(at: index)
        displayedUserKeys.remove(at: index)
        updateCursorsAfterDeleting(key: key)
        
        let deletedIndexPath = IndexPath(row: index, section: 0)
        
        // Görünen ilk satırın üstünden kayıt silinirse scroll zıplamasını önlemek için offset telafi edilir.
        if let anchorIndexPath, let anchorOffset, index < anchorIndexPath.row {
            UIView.performWithoutAnimation {
                tableView.deleteRows(at: [deletedIndexPath], with: .none)
                tableView.layoutIfNeeded()
                let shiftedIndexPath = IndexPath(row: anchorIndexPath.row - 1, section: 0)
                let targetY = tableView.rectForRow(at: shiftedIndexPath).minY - anchorOffset
                let minY = -tableView.adjustedContentInset.top
                let maxY = max(minY, tableView.contentSize.height - tableView.bounds.height + tableView.adjustedContentInset.bottom)
                tableView.contentOffset.y = min(max(targetY, minY), maxY)
            }
        } else {
            tableView.deleteRows(at: [deletedIndexPath], with: .automatic)
        }
        
        updateTableState()
        
        if users.isEmpty || (hasUnseenNewProviders && isFirstRowMoreThanHalfVisible) {
            hasUnseenNewProviders = false
            setNewProvidersOverlayVisible(false)
        }
        
        // Silmeler sonrası listede az kayıt kaldıysa sonraki sayfa otomatik yüklenir.
        if hasMoreData, !isLoadingPage, lastPageErrorMessage == nil, users.count <= 3 {
            loadNextPage()
        }
    }
    
    // En yeni kayıt silinirse üst cursor yeni ilk elemana taşınır; alt cursor sayfalama sürerken korunur.
    private func updateCursorsAfterDeleting(key: String) {
        if key == newestLoadedKey {
            if let firstKey = displayedUserKeys.first {
                newestLoadedKey = firstKey
                newestLoadedCreatedAt = userCreatedAtByKey[firstKey]
            } else {
                newestLoadedKey = nil
                newestLoadedCreatedAt = nil
            }
        }
        
        if displayedUserKeys.isEmpty && !hasMoreData {
            lastLoadedKey = nil
            lastLoadedCreatedAt = nil
        }
    }
    
    private func extractTimestamp(from snapshot: DataSnapshot) -> Double? {
        if let number = snapshot.childSnapshot(forPath: "latestUserCreatedAt").value as? NSNumber {
            return number.doubleValue
        }
        return nil
    }

    private func createdAt(from snapshot: DataSnapshot?) -> Double {
        guard let number = snapshot?.childSnapshot(forPath: "createdAt").value as? NSNumber else {
            return 0
        }
        return number.doubleValue
    }

    private var isFirstRowMoreThanHalfVisible: Bool {
        guard !users.isEmpty else { return true }

        let firstRowIndexPath = IndexPath(row: 0, section: 0)
        let firstRowRect = serviceProvidersTableView.rectForRow(at: firstRowIndexPath)
        let visibleRowRect = serviceProvidersTableView.bounds.intersection(firstRowRect)

        return visibleRowRect.height > firstRowRect.height / 2
    }
    
    // MARK: - Overlay Button & Table State
    
    private func setNewProvidersOverlayVisible(_ visible: Bool) {
        if visible {
            guard newProvidersOverlayButton.isHidden || newProvidersOverlayButton.alpha < 1 else { return }
            newProvidersOverlayButton.isHidden = false
            view.bringSubviewToFront(newProvidersOverlayButton)
            UIView.animate(withDuration: 0.25) {
                self.newProvidersOverlayButton.alpha = 1
            }
        } else {
            guard !newProvidersOverlayButton.isHidden else { return }
            UIView.animate(withDuration: 0.2, animations: {
                self.newProvidersOverlayButton.alpha = 0
            }, completion: { _ in
                if !self.hasUnseenNewProviders {
                    self.newProvidersOverlayButton.isHidden = true
                }
            })
        }
    }
    
    @objc private func newProvidersOverlayButtonTapped() {
        scrollToFirstRow()
    }
    
    @objc private func retryButtonTapped() {
        lastPageErrorMessage = nil
        loadNextPage()
    }
    
    private func updateTableState() {
        if users.isEmpty {
            if serviceProvidersTableView.tableFooterView?.frame.height != 0 {
                serviceProvidersTableView.tableFooterView = UIView(frame: .zero)
            }
            
            if isLoadingPage {
                serviceProvidersTableView.backgroundView = makeLoadingBackgroundView()
            } else if let errorMessage = lastPageErrorMessage {
                serviceProvidersTableView.backgroundView = makeMessageView(
                    message: "Veriler yüklenemedi.\n\(errorMessage)",
                    includeRetryButton: true
                )
            } else {
                serviceProvidersTableView.backgroundView = makeMessageView(
                    message: "Henüz kayıtlı hizmet sağlayıcı bulunmuyor.",
                    includeRetryButton: false
                )
            }
        } else {
            serviceProvidersTableView.backgroundView = nil
            
            if isLoadingPage {
                serviceProvidersTableView.tableFooterView = makeLoadingFooterView()
            } else if let errorMessage = lastPageErrorMessage {
                serviceProvidersTableView.tableFooterView = makeRetryFooterView(message: errorMessage)
            } else if serviceProvidersTableView.tableFooterView?.frame.height != 0 {
                serviceProvidersTableView.tableFooterView = UIView(frame: .zero)
            }
        }
    }
    
    private func makeLoadingBackgroundView() -> UIView {
        let container = UIView()
        let indicator = UIActivityIndicatorView(style: .medium)
        indicator.translatesAutoresizingMaskIntoConstraints = false
        indicator.startAnimating()
        container.addSubview(indicator)
        
        NSLayoutConstraint.activate([
            indicator.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            indicator.centerYAnchor.constraint(equalTo: container.centerYAnchor)
        ])
        return container
    }
    
    private func makeMessageView(message: String, includeRetryButton: Bool) -> UIView {
        let container = UIView()
        let stack = UIStackView()
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        
        let label = UILabel()
        label.text = message
        label.textColor = .secondaryLabel
        label.font = .systemFont(ofSize: 15)
        label.textAlignment = .center
        label.numberOfLines = 0
        stack.addArrangedSubview(label)
        
        if includeRetryButton {
            var config = UIButton.Configuration.tinted()
            config.title = "Tekrar Dene"
            config.cornerStyle = .capsule
            let retryButton = UIButton(configuration: config)
            retryButton.addTarget(self, action: #selector(retryButtonTapped), for: .touchUpInside)
            stack.addArrangedSubview(retryButton)
        }
        
        container.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: container.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: container.trailingAnchor, constant: -24)
        ])
        return container
    }
    
    private func makeLoadingFooterView() -> UIView {
        let width = serviceProvidersTableView.bounds.width
        let footer = UIView(frame: CGRect(x: 0, y: 0, width: width, height: 56))
        let indicator = UIActivityIndicatorView(style: .medium)
        indicator.translatesAutoresizingMaskIntoConstraints = false
        indicator.startAnimating()
        footer.addSubview(indicator)
        
        NSLayoutConstraint.activate([
            indicator.centerXAnchor.constraint(equalTo: footer.centerXAnchor),
            indicator.centerYAnchor.constraint(equalTo: footer.centerYAnchor)
        ])
        return footer
    }
    
    private func makeRetryFooterView(message: String) -> UIView {
        let width = serviceProvidersTableView.bounds.width
        let footer = UIView(frame: CGRect(x: 0, y: 0, width: width, height: 88))
        
        let stack = UIStackView()
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        
        let label = UILabel()
        label.text = "Yükleme başarısız: \(message)"
        label.textColor = .secondaryLabel
        label.font = .systemFont(ofSize: 13)
        label.textAlignment = .center
        label.numberOfLines = 2
        stack.addArrangedSubview(label)
        
        var config = UIButton.Configuration.tinted()
        config.title = "Tekrar Dene"
        config.cornerStyle = .capsule
        config.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 14, bottom: 6, trailing: 14)
        let retryButton = UIButton(configuration: config)
        retryButton.addTarget(self, action: #selector(retryButtonTapped), for: .touchUpInside)
        stack.addArrangedSubview(retryButton)
        
        footer.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: footer.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: footer.centerYAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: footer.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: footer.trailingAnchor, constant: -16)
        ])
        return footer
    }
    
    // MARK: - Auth & Alerts
    
    func updateSignInButton() {
        var configuration = signInButton.configuration
        
        configuration?.title = Auth.auth().currentUser == nil
        ? "Giriş Yap"
        : "Çıkış Yap"
        
        signInButton.configuration = configuration
    }
    
    func showAlert(message: String) {
        guard presentedViewController == nil else { return }
        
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
    
    private func showRetryAlert(message: String, retryAction: @escaping () -> Void) {
        guard presentedViewController == nil else { return }
        
        let alert = UIAlertController(
            title: "Service Hub",
            message: message,
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: "Tekrar Dene", style: .default) { _ in
            retryAction()
        })
        alert.addAction(UIAlertAction(title: "Tamam", style: .cancel))
        
        present(alert, animated: true)
    }
    
    private func checkUserProfile() {
        guard let user = Auth.auth().currentUser else {
            return
        }

        let userRef = Database.database()
            .reference()
            .child("users")
            .child(user.uid)

        userRef.observeSingleEvent(of: .value) { snapshot in
            if !snapshot.exists() {
                print("Kullanıcı hesabı var ama profili eksik.")
            }
        }
    }
    
    @IBAction func signInButtonTapped(_ sender: Any) {
        guard Auth.auth().currentUser != nil else {
            performSegue(
                withIdentifier: "showSignIn",
                sender: self
            )
            return
        }

        let alert = UIAlertController(
            title: "Çıkış Yap",
            message: "Hesabınızdan çıkış yapmak istediğinize emin misiniz?",
            preferredStyle: .alert
        )

        alert.addAction(
            UIAlertAction(title: "Vazgeç", style: .cancel)
        )

        alert.addAction(
            UIAlertAction(title: "Çıkış Yap", style: .destructive) { [weak self] _ in
                do {
                    try Auth.auth().signOut()
                    self?.updateSignInButton()
                } catch {
                    self?.showAlert(message: error.localizedDescription)
                }
            }
        )

        present(alert, animated: true)
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate

extension ViewController: UITableViewDataSource, UITableViewDelegate {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        users.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: cellReuseIdentifier, for: indexPath) as? ServiceProviderTableViewCell else {
            return UITableViewCell()
        }
        
        let user = users[indexPath.row]
        cell.fullNameLabel.text = "\(user.firstName) \(user.lastName)"
        cell.serviceCategoryLabel.text = user.serviceCategory
        
        return cell
    }
    
    // Listenin sonuna 3 satır kala sonraki sayfayı önceden yükler.
    func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        let thresholdIndex = max(0, users.count - 3)
        if indexPath.row >= thresholdIndex, !isLoadingPage, hasMoreData, lastPageErrorMessage == nil {
            loadNextPage()
        }
    }
    
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        guard hasUnseenNewProviders, isFirstRowMoreThanHalfVisible else { return }
        hasUnseenNewProviders = false
        setNewProvidersOverlayVisible(false)
    }
}

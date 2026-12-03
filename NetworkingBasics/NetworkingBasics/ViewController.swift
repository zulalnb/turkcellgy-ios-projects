//
//  ViewController.swift
//  NetworkingBasics
//
//  Created by Zülal Nebin on 15.11.2026.
//

import UIKit
import Alamofire
import SwiftyJSON

class ViewController: UIViewController {
    
    // MARK: - IBOutlets
    
    @IBOutlet private weak var urlSessionCardView: UIView!
    @IBOutlet private weak var alamofireCardView: UIView!
    @IBOutlet private weak var outputCardView: UIView!
    @IBOutlet private weak var outputStatusLabel: UILabel!
    @IBOutlet private weak var outputLoadingIndicator: UIActivityIndicatorView!
    @IBOutlet private weak var outputTextView: UITextView!
    @IBOutlet private weak var outputTextViewHeightConstraint: NSLayoutConstraint!
    
    private let baseURL = "https://jsonplaceholder.typicode.com/posts"
    private let minOutputHeight: CGFloat = 96
    private let maxOutputHeight: CGFloat = 280
    private var lastOutputTextViewWidth: CGFloat = 0
    
    private let postParameters: [String: Any] = [
        "title": "Networking Basics",
        "body": "CRUD operations example",
        "userId": 1
    ]
    
    // MARK: - Active Request Management
    
    private var activeURLSessionTask: URLSessionDataTask?
    private var activeAlamofireRequest: DataRequest?
    private var activeRequestID: UUID?
    private var activeRequestTitle: String?
    
    // MARK: - Lifecycle
    
    override func viewDidLoad() {
        super.viewDidLoad()
        configureUI()
        observeAppLifecycle()
        
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (self: Self, _) in
            self.updateBorderColors()
        }
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let currentWidth = outputTextView.bounds.width
        if currentWidth > 0, abs(currentWidth - lastOutputTextViewWidth) > 0.5 {
            lastOutputTextViewWidth = currentWidth
            updateOutputTextViewHeight()
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    // MARK: - UI Configuration
    
    private func configureUI() {
        [urlSessionCardView, alamofireCardView, outputCardView].forEach { cardView in
            cardView?.layer.cornerRadius = 16
            cardView?.layer.borderWidth = 1
        }
        
        outputTextView.layer.cornerRadius = 12
        outputTextView.layer.borderWidth = 1
        outputTextView.textContainerInset = UIEdgeInsets(top: 12, left: 10, bottom: 12, right: 10)
        outputTextView.font = .monospacedSystemFont(ofSize: 13, weight: .regular)
        outputTextView.text = "Bir butona dokunarak istek gönderin."
        outputTextView.textColor = .secondaryLabel
        
        outputStatusLabel.text = "Henüz istek yapılmadı"
        outputStatusLabel.textColor = .secondaryLabel
        
        updateBorderColors()
        updateOutputTextViewHeight()
    }
    
    private func updateOutputTextViewHeight() {
        let width = outputTextView.bounds.width > 0
            ? outputTextView.bounds.width
            : max(view.bounds.width - 72, 200)
        
        let fittingHeight = ceil(
            outputTextView.sizeThatFits(
                CGSize(width: width, height: .greatestFiniteMagnitude)
            ).height
        )
        let targetHeight = min(max(fittingHeight, minOutputHeight), maxOutputHeight)
        let shouldScroll = fittingHeight > maxOutputHeight
        
        if outputTextView.isScrollEnabled != shouldScroll {
            outputTextView.isScrollEnabled = shouldScroll
        }
        if abs(outputTextViewHeightConstraint.constant - targetHeight) > 0.5 {
            outputTextViewHeightConstraint.constant = targetHeight
        }
    }
    
    private func updateBorderColors() {
        let borderColor = UIColor.separator.resolvedColor(with: traitCollection).cgColor
        [urlSessionCardView, alamofireCardView, outputCardView].forEach { cardView in
            cardView?.layer.borderColor = borderColor
        }
        outputTextView?.layer.borderColor = borderColor
    }
    
    // MARK: - Background & Cancellation Handling
    
    private func observeAppLifecycle() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAppDidEnterBackground),
            name: UIApplication.didEnterBackgroundNotification,
            object: nil
        )
    }
    
    @objc private func handleAppDidEnterBackground() {
        guard activeURLSessionTask != nil || activeAlamofireRequest != nil else { return }
        
        let title = activeRequestTitle ?? "İstek"
        cancelActiveRequest()
        showCancelled(
            title: title,
            message: "Uygulama arka plana geçtiği için aktif istek iptal edildi."
        )
    }
    
    private func beginRequest(title: String) -> UUID {
        cancelActiveRequest()
        
        let requestID = UUID()
        activeRequestID = requestID
        activeRequestTitle = title
        
        showLoading(title: title)
        return requestID
    }
    
    private func cancelActiveRequest() {
        activeRequestID = nil
        activeRequestTitle = nil
        
        activeURLSessionTask?.cancel()
        activeURLSessionTask = nil
        
        activeAlamofireRequest?.cancel()
        activeAlamofireRequest = nil
    }
    
    private func finishRequestIfActive(_ requestID: UUID) -> Bool {
        guard activeRequestID == requestID else { return false }
        
        activeRequestID = nil
        activeRequestTitle = nil
        activeURLSessionTask = nil
        activeAlamofireRequest = nil
        return true
    }
    
    // MARK: - Output Card State Updates
    
    private func showLoading(title: String) {
        outputLoadingIndicator.startAnimating()
        outputStatusLabel.text = "\(title) - İstek gönderiliyor..."
        outputStatusLabel.textColor = .secondaryLabel
        outputTextView.text = "İstek gönderiliyor..."
        outputTextView.textColor = .secondaryLabel
        updateOutputTextViewHeight()
        outputTextView.setContentOffset(.zero, animated: false)
    }
    
    private func showSuccess(title: String, statusCode: Int, output: String) {
        outputLoadingIndicator.stopAnimating()
        outputStatusLabel.text = "\(title) (HTTP \(statusCode))"
        outputStatusLabel.textColor = .systemGreen
        outputTextView.text = output
        outputTextView.textColor = .label
        updateOutputTextViewHeight()
        outputTextView.setContentOffset(.zero, animated: false)
    }
    
    private func showError(title: String, statusCode: Int? = nil, message: String) {
        outputLoadingIndicator.stopAnimating()
        if let statusCode {
            outputStatusLabel.text = "\(title) (HTTP \(statusCode))"
        } else {
            outputStatusLabel.text = "\(title) (Hata)"
        }
        outputStatusLabel.textColor = .systemRed
        outputTextView.text = message
        outputTextView.textColor = .label
        updateOutputTextViewHeight()
        outputTextView.setContentOffset(.zero, animated: false)
    }
    
    private func showCancelled(title: String, message: String) {
        outputLoadingIndicator.stopAnimating()
        outputStatusLabel.text = "\(title) (İptal edildi)"
        outputStatusLabel.textColor = .systemOrange
        outputTextView.text = message
        outputTextView.textColor = .secondaryLabel
        updateOutputTextViewHeight()
        outputTextView.setContentOffset(.zero, animated: false)
    }
    
    // MARK: - JSON Formatting
    
    /// Formats JSON data using Foundation's built-in `JSONSerialization`.
    private func formatJSONWithFoundation(
        from data: Data,
        includeArrayCount: Bool = false
    ) -> String {
        guard !data.isEmpty else {
            return "Response body is empty."
        }
        
        if let jsonObject = try? JSONSerialization.jsonObject(with: data, options: []),
           let prettyData = try? JSONSerialization.data(
               withJSONObject: jsonObject,
               options: [.prettyPrinted, .sortedKeys]
           ),
           let prettyString = String(data: prettyData, encoding: .utf8) {
            if includeArrayCount, let array = jsonObject as? [Any] {
                return "Toplam \(array.count) kayıt alındı.\n\n\(prettyString)"
            }
            return prettyString
        }
        
        return String(data: data, encoding: .utf8)
            ?? "Data not found or not in correct format."
    }
    
    /// Formats JSON data using `SwiftyJSON`.
    private func formatJSONWithSwiftyJSON(
        from data: Data,
        includeArrayCount: Bool = false
    ) -> String {
        guard !data.isEmpty else {
            return "Response body is empty."
        }
        
        if let json = try? JSON(data: data),
           let prettyString = json.rawString(.utf8, options: [.prettyPrinted, .sortedKeys]) {
            if includeArrayCount, let array = json.array {
                return "Toplam \(array.count) kayıt alındı.\n\n\(prettyString)"
            }
            return prettyString
        }
        
        return String(data: data, encoding: .utf8)
            ?? "Data not found or not in correct format."
    }
    
    
    // MARK: - URLSession
    
    // MARK: Request Body
    
    private enum RequestBody {
        case json([String: Any])
        case urlEncoded([String: Any])
        case plainText(String)
        
        var contentType: String {
            switch self {
            case .json:
                return "application/json"
                
            case .urlEncoded:
                return "application/x-www-form-urlencoded"
                
            case .plainText:
                return "text/plain"
            }
        }
    }
    
    
    // MARK: HTTP Request
    
    private func performURLSessionRequest(
        path: String = "",
        method: String,
        operationTitle: String,
        body: RequestBody? = nil,
        isArrayRequest: Bool = false
    ) {
        let requestTitle = "URLSession • \(operationTitle)"
        let requestID = beginRequest(title: requestTitle)
        
        // Create URL
        guard let url = URL(string: baseURL + path) else {
            print("Invalid URL")
            _ = finishRequestIfActive(requestID)
            showError(title: requestTitle, message: "Invalid URL")
            return
        }
        
        // Configure HTTP Request
        var request = URLRequest(url: url)
        request.httpMethod = method
        
        // MARK: HTTP Headers
        
        // Define the maximum time allowed for the request to complete.
        request.timeoutInterval = 30
        
        // Specify the expected response format.
        request.setValue(
            "application/json",
            forHTTPHeaderField: "Accept"
        )
        
        // Add Authorization header when required.
        // request.setValue("Bearer token", forHTTPHeaderField: "Authorization")
        
        // MARK: Request Body
        
        if let body = body {
            
            // Set Content-Type according to the request body format.
            request.setValue(
                body.contentType,
                forHTTPHeaderField: "Content-Type"
            )
            
            do {
                request.httpBody = try makeRequestBody(from: body)
            } catch {
                print("Request body error:", error.localizedDescription)
                _ = finishRequestIfActive(requestID)
                showError(title: requestTitle, message: "Request body error: \(error.localizedDescription)")
                return
            }
        }
        
        // MARK: URLSession Data Task
        
        let task = URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            DispatchQueue.main.async {
                guard let self, self.finishRequestIfActive(requestID) else { return }
                
                // Handle Network Error
                if let error = error {
                    if (error as NSError).code == NSURLErrorCancelled {
                        self.showCancelled(title: requestTitle, message: "İstek iptal edildi.")
                        return
                    }
                    print("Request Error:", error)
                    self.showError(title: requestTitle, message: error.localizedDescription)
                    return
                }
                
                // Handle HTTP Response
                guard let httpResponse = response as? HTTPURLResponse else {
                    print("Invalid response")
                    self.showError(title: requestTitle, message: "Invalid response")
                    return
                }
                
                print("Status Code:", httpResponse.statusCode)
                
                // Check HTTP Status Code
                guard (200..<300).contains(httpResponse.statusCode) else {
                    let errorOutput = data.map { self.formatJSONWithFoundation(from: $0) }
                        ?? "HTTP \(httpResponse.statusCode)"
                    print(errorOutput)
                    self.showError(
                        title: requestTitle,
                        statusCode: httpResponse.statusCode,
                        message: errorOutput
                    )
                    return
                }
                
                // Handle Response Data
                if method.uppercased() == "DELETE" {
                    let message = "Silme işlemi başarılı."
                    print(message)
                    self.showSuccess(
                        title: requestTitle,
                        statusCode: httpResponse.statusCode,
                        output: message
                    )
                    return
                }
                
                guard let data = data else {
                    print("No Data Received")
                    self.showSuccess(
                        title: requestTitle,
                        statusCode: httpResponse.statusCode,
                        output: "No Data Received"
                    )
                    return
                }
                
                let formattedOutput = self.formatJSONWithFoundation(
                    from: data,
                    includeArrayCount: isArrayRequest
                )
                print(formattedOutput)
                self.showSuccess(
                    title: requestTitle,
                    statusCode: httpResponse.statusCode,
                    output: formattedOutput
                )
            }
        }
        
        activeURLSessionTask = task
        
        // Start Data Task
        task.resume()
    }
    
    
    // MARK: Request Body Serialization
    
    private func makeRequestBody(from body: RequestBody) throws -> Data {
        
        switch body {
            
        case .json(let parameters):
            
            // Convert Dictionary into JSON Data.
            return try JSONSerialization.data(
                withJSONObject: parameters
            )
            
        case .urlEncoded(let parameters):
            
            // Convert Dictionary into URL-Encoded Data.
            return Data(
                urlEncodedString(from: parameters).utf8
            )
            
        case .plainText(let text):
            
            // Convert String into UTF-8 Data.
            return Data(text.utf8)
        }
    }
    
    
    // MARK: URL-Encoded Parameters
    
    private func urlEncodedString(
        from parameters: [String: Any]
    ) -> String {
        
        let allowedCharacters = CharacterSet(
            charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._*"
        )
        
        return parameters.map { key, value in
            
            let encodedKey = String(describing: key)
                .addingPercentEncoding(
                    withAllowedCharacters: allowedCharacters
                ) ?? ""
            
            let encodedValue = String(describing: value)
                .addingPercentEncoding(
                    withAllowedCharacters: allowedCharacters
                ) ?? ""
            
            return "\(encodedKey)=\(encodedValue)"
            
        }
        .joined(separator: "&")
        .replacingOccurrences(of: "%20", with: "+")
    }
    
    
    // MARK: GET Object - Fetch Single Post
    
    func fetchObjectWithURLSession() {
        performURLSessionRequest(
            path: "/1",
            method: "GET",
            operationTitle: "GET Object"
        )
    }
    
    
    // MARK: GET Array - Fetch All Posts
    
    func fetchArrayWithURLSession() {
        performURLSessionRequest(
            method: "GET",
            operationTitle: "GET Array",
            isArrayRequest: true
        )
    }
    
    
    // MARK: POST - Create Data
    
    func createWithURLSession() {
        
        performURLSessionRequest(
            method: "POST",
            operationTitle: "POST",
            body: .json(postParameters)
        )
    }
    
    
    // MARK: PUT - Update Data
    
    func updateWithURLSession() {
        
        performURLSessionRequest(
            path: "/1",
            method: "PUT",
            operationTitle: "PUT",
            body: .json(postParameters)
        )
    }
    
    
    // MARK: DELETE - Delete Data
    
    func deleteWithURLSession() {
        
        performURLSessionRequest(
            path: "/1",
            method: "DELETE",
            operationTitle: "DELETE"
        )
    }
    
    // MARK: - Alamofire
    
    // MARK: Request Configuration
    
    private func performAlamofireRequest(
        path: String = "",
        method: HTTPMethod,
        operationTitle: String,
        body: [String: Any]? = nil,
        isArrayRequest: Bool = false
    ) {
        let requestTitle = "Alamofire • \(operationTitle)"
        let requestID = beginRequest(title: requestTitle)
        
        let request = AF.request(
            baseURL + path,
            method: method,
            parameters: body,
            encoding: JSONEncoding.default
        )
        .validate()
        .responseData { [weak self] response in
            DispatchQueue.main.async {
                guard let self, self.finishRequestIfActive(requestID) else { return }
                
                // Handle HTTP Response
                let statusCode = response.response?.statusCode
                if let statusCode {
                    print("Status Code:", statusCode)
                }
                
                // Handle Response Result
                switch response.result {
                case .success(let data):
                    let formattedOutput = method == .delete
                        ? "Silme işlemi başarılı."
                        : self.formatJSONWithSwiftyJSON(
                            from: data,
                            includeArrayCount: isArrayRequest
                        )
                    print("Response:", formattedOutput)
                    self.showSuccess(
                        title: requestTitle,
                        statusCode: statusCode ?? 200,
                        output: formattedOutput
                    )
                    
                case .failure(let error):
                    if error.isExplicitlyCancelledError {
                        self.showCancelled(title: requestTitle, message: "İstek iptal edildi.")
                        return
                    }
                    print("Request Error:", error)
                    let message: String
                    if let data = response.data, !data.isEmpty {
                        message = self.formatJSONWithSwiftyJSON(from: data)
                    } else {
                        message = error.localizedDescription
                    }
                    self.showError(
                        title: requestTitle,
                        statusCode: statusCode,
                        message: message
                    )
                }
            }
        }
        
        activeAlamofireRequest = request
    }
    
    
    // MARK: GET Object - Fetch Single Post
    
    func fetchObjectWithAlamofire() {
        performAlamofireRequest(
            path: "/1",
            method: .get,
            operationTitle: "GET Object"
        )
    }
    
    
    // MARK: GET Array - Fetch All Posts
    
    func fetchArrayWithAlamofire() {
        performAlamofireRequest(
            method: .get,
            operationTitle: "GET Array",
            isArrayRequest: true
        )
    }
    
    
    // MARK: POST - Create Data
    
    func createWithAlamofire() {
        performAlamofireRequest(
            method: .post,
            operationTitle: "POST",
            body: postParameters
        )
    }
    
    
    // MARK: PUT - Update Data
    
    func updateWithAlamofire() {
        performAlamofireRequest(
            path: "/1",
            method: .put,
            operationTitle: "PUT",
            body: postParameters
        )
    }
    
    
    // MARK: DELETE - Delete Data
    
    func deleteWithAlamofire() {
        performAlamofireRequest(
            path: "/1",
            method: .delete,
            operationTitle: "DELETE"
        )
    }
    
    
    // MARK: - IBActions
    
    // MARK: URLSession Actions
    
    @IBAction func fetchObjectWithURLSessionButtonTapped(_ sender: Any) {
        fetchObjectWithURLSession()
    }
    
    @IBAction func fetchArrayWithURLSessionButtonTapped(_ sender: Any) {
        fetchArrayWithURLSession()
    }
    
    @IBAction func createWithURLSessionButtonTapped(_ sender: Any) {
        createWithURLSession()
    }
    
    @IBAction func updateWithURLSessionButtonTapped(_ sender: Any) {
        updateWithURLSession()
    }
    
    @IBAction func deleteWithURLSessionButtonTapped(_ sender: Any) {
        deleteWithURLSession()
    }
    
    
    // MARK: Alamofire Actions
    
    @IBAction func fetchObjectWithAlamofireButtonTapped(_ sender: Any) {
        fetchObjectWithAlamofire()
    }
    
    @IBAction func fetchArrayWithAlamofireButtonTapped(_ sender: Any) {
        fetchArrayWithAlamofire()
    }
    
    @IBAction func createWithAlamofireButtonTapped(_ sender: Any) {
        createWithAlamofire()
    }
    
    @IBAction func updateWithAlamofireButtonTapped(_ sender: Any) {
        updateWithAlamofire()
    }
    
    @IBAction func deleteWithAlamofireButtonTapped(_ sender: Any) {
        deleteWithAlamofire()
    }
    
    
}

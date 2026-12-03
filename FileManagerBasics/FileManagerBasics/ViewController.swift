//
//  ViewController.swift
//  FileManagerBasics
//
//  Created by Zülal Nebin on 9.11.2026.
//

import UIKit
import UniformTypeIdentifiers

class ViewController: UIViewController, UIDocumentPickerDelegate {
    
    @IBOutlet private weak var contentTextView: UITextView!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        configureContentTextView()
    }
    
    private func configureContentTextView() {
        contentTextView.textContainerInset = UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 16)
        contentTextView.textContainer.lineFragmentPadding = 0
        updateContentText("Henüz okunacak bir içerik yok.")
    }
    
    private func updateContentText(_ text: String) {
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineSpacing = 4
        
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 15),
            .foregroundColor: UIColor(
                red: 69 / 255,
                green: 90 / 255,
                blue: 100 / 255,
                alpha: 1
            ),
            .paragraphStyle: paragraphStyle
        ]
        
        contentTextView.attributedText = NSAttributedString(string: text, attributes: attributes)
    }
    
    // Dosya Oluşturma Yazma Okuma
    // Dosya uygulama içinde oluşturulur ve okunur.
    @IBAction func fileOperationsButtonTapped(_ sender: Any) {
        if let directoryURL = FileManager.default.urls(for: .documentDirectory,
                                                       in: .userDomainMask).first {
            let fileName = "fileName.txt"
            let fileURL = directoryURL.appendingPathComponent(fileName)
            
            // let tempFileURL = URL(
            //     fileURLWithPath: "fileName",
            //     relativeTo: directoryURL
            // ).appendingPathExtension("txt")
            
            let text = "Dosya içeriği"
            
            do {
                // Write
                try text.write(to: fileURL, atomically: false, encoding: .utf8)
                
                // let data = text.data(using: .utf8)!
                // try data?.write(to: fileURL)
                
                // Read
                let textToRead = try String(contentsOf: fileURL, encoding: .utf8)
                print(textToRead)
                updateContentText(textToRead)
                
                // Delete
                try FileManager.default.removeItem(at: fileURL)
                
            } catch {
                print("File operation error: \(error.localizedDescription)")
            }
        }
    }
    
    // Dosya Erişimi
    // Dosyalara erişim adımlar halinde iOS sistemi üzerinden yapılır.
    // Bunun için DocumentPicker yapısı kullanılır.
    @IBAction func documentPickerButtonTapped(_ sender: Any) {
        let documentPickerViewController = UIDocumentPickerViewController(
            forOpeningContentTypes: [.plainText],
            asCopy: true
        )
        
        documentPickerViewController.delegate = self
        
        documentPickerViewController.modalPresentationStyle = .formSheet
        present(documentPickerViewController, animated: true, completion: nil)
    }
    
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let fileURL = urls.first else { return }
        
        do {
            let data = try Data(contentsOf: fileURL)
            
            guard let content = String(data: data, encoding: .utf8) else {
                print("File content could not be converted to UTF-8.")
                return
            }
            
            print(content)
            updateContentText(content)
            
        } catch {
            print("File reading error: \(error.localizedDescription)")
        }
    }
    
    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        print("Vazgeçildi")
    }
}


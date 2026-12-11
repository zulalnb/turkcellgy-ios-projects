//
//  ViewController.swift
//  XIBTutorial
//
//  Created by Zülal Nebin on 28.10.2026.
//

import UIKit

class ViewController: UIViewController {

    override func viewDidLoad() {
        super.viewDidLoad()

        guard let header = Bundle.main
            .loadNibNamed("V_Header", owner: nil)?
            .first as? UIView else {
            assertionFailure("V_Header.xib yüklenemedi veya kök nesne UIView değil.")
            return
        }

        header.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(header)

        let staticHeaderHeight: CGFloat = 80

        NSLayoutConstraint.activate([
            header.topAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.topAnchor,
                constant: staticHeaderHeight + 24
            ),
            header.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            header.heightAnchor.constraint(equalToConstant: 80)
        ])
    }
}

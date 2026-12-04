//
//  User.swift
//  ServiceHub
//
//  Created by Zülal Nebin on 11.11.2026.
//

import Foundation

class User {
    let firstName: String
    let lastName: String
    let serviceCategory: String
    
    init(firstName: String, lastName: String, serviceCategory: String) {
        self.firstName = firstName
        self.lastName = lastName
        self.serviceCategory = serviceCategory
    }
}

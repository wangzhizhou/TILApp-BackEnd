//
//  Token.swift
//  App
//
//  Created by joker on 2018/11/10.
//

import Foundation
import Fluent
import Vapor

final class Token: Model, Content {
    static let schema = "tokens"

    @ID
    var id: UUID?

    @Field(key: "token")
    var token: String

    @Parent(key: "userID")
    var user: User

    init(token: String, userID: User.IDValue) {
        self.token = token
        self.$user.id = userID
    }

    init() {}
}

extension Token {
    static func generate(for user: User) throws -> Token {
        let random = Data((0..<16).map { _ in UInt8.random(in: .min ... .max) })
        return try Token(token: random.base64EncodedString(), userID: user.requireID())
    }
}

extension Token: ModelTokenAuthenticatable {
    static let valueKey = \Token.$token
    static let userKey = \Token.$user
    var isValid: Bool { true }
}

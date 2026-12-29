//
//  User.swift
//  App
//
//  Created by joker on 2018/10/21.
//

import Fluent
import Vapor

final class User: Model, Content {
    static let schema = "users"

    @ID
    var id: UUID?

    @Field(key: "name")
    var name: String

    @Field(key: "username")
    var username: String

    @Field(key: "password")
    var password: String

    @OptionalField(key: "twitterURL")
    var twitterURL: String?

    @Children(for: \.$user)
    var acronyms: [Acronym]

    init(name: String, username: String, password: String, twitterURL: String? = nil) {
        self.name = name
        self.username = username
        self.password = password
        self.twitterURL = twitterURL
    }

    init() {}

    final class Public: Content {
        var id: UUID?
        var name: String
        var username: String
        var twitterURL: String?

        init(id: UUID?, name: String, username: String, twitterURL: String? = nil) {
            self.id = id
            self.name = name
            self.username = username
            self.twitterURL = twitterURL
        }
    }
}

// 获取子数据信息
extension User {
    func convertToPublic() -> User.Public {
        return User.Public(id: self.id, name: self.name, username: self.username, twitterURL: self.twitterURL)
    }
}

extension User: ModelAuthenticatable {
    static let usernameKey = \User.$username
    static let passwordHashKey = \User.$password

    func verify(password: String) throws -> Bool {
        try Bcrypt.verify(password, created: self.password)
    }
}

extension User: SessionAuthenticatable {
    var sessionID: String {
        self.id?.uuidString ?? ""
    }
}

struct UserSessionAuthenticator: SessionAuthenticator {
    typealias User = App.User

    func authenticate(sessionID: String, for request: Request) -> EventLoopFuture<Void> {
        guard let id = UUID(uuidString: sessionID) else {
            return request.eventLoop.makeSucceededFuture(())
        }
        return User.find(id, on: request.db).map { user in
            if let user = user {
                request.auth.login(user)
            }
        }
    }
}

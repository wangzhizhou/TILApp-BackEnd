//
//  User.swift
//
//
//  Created by joker on 3/1/24.
//

import Fluent

final class User: Model {
    
    static var schema: String = "users"
    
    @ID
    var id: UUID?
    
    @Field(key: "name")
    var name: String
    
    @Field(key: "username")
    var username: String

    @Field(key: "password")
    var password: String

    @Children(for: \.$user)
    var acronyms: [Acronym]
    
    init(id: UUID? = nil, name: String, username: String, password: String) {
        self.id = id
        self.name = name
        self.username = username
        self.password = password
    }
    
    init() {}

    final class Public: Content {
        var id: UUID?
        var name: String
        var username: String
        init(id: UUID? = nil, name: String, username: String) {
            self.id = id
            self.name = name
            self.username = username
        }
    }
}

import Vapor

extension User: Content {}

extension User {
    func convertToPublic() -> User.Public {
        return User.Public(id: id, name: name, username: username)
    }
}

extension Collection where Element: User {
    func convertToPublic() -> [User.Public] {
        return self.map { $0.convertToPublic() }
    }
}

///
/// 创建一个带身份认证功能的curl请求示例
///
/// ```bash
/// curl -X POST -u joker:123456 \
///      -H 'content-type:application/json' \
///      -d '{"short": "WTF", "long":"what the fuck","userID":"640368AB-AC34-4BE0-8269-9319F701DEDE"}' \
///     http://localhost:8080/api/acronyms
/// ```
extension User: ModelAuthenticatable {
    
    static let usernameKey = \User.$username
    
    static let passwordHashKey = \User.$password

    func verify(password: String) throws -> Bool {
        try Bcrypt.verify(password, created: self.password)
    }

}

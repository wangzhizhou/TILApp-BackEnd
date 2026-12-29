//
//  Application+Testable.swift
//  App
//
//  Created by joker on 2018/10/24.
//
@testable import App
import Vapor
import XCTVapor
import Fluent

extension Application {
    static func testable() throws -> Application {
        let app = Application(.testing)
        try configure(app)
        try app.autoRevert().wait()
        try app.autoMigrate().wait()
        return app
    }

    struct EmptyContent: Content {}

    func sendRequest(
        to path: String,
        method: HTTPMethod,
        headers: HTTPHeaders = .init(),
        loggedInRequest: Bool = false,
        loggedInUser: User? = nil
    ) throws -> TestingHTTPResponse {
        let emptyContent: EmptyContent? = nil
        return try sendRequest(to: path,
                               method: method,
                               headers: headers,
                               body: emptyContent,
                               loggedInRequest: loggedInRequest,
                               loggedInUser: loggedInUser)
    }

    func sendRequest<T>(
        to path: String,
        method: HTTPMethod,
        headers: HTTPHeaders = .init(),
        body: T? = nil,
        loggedInRequest: Bool = false,
        loggedInUser: User? = nil
    ) throws -> TestingHTTPResponse where T: Content {
        var headers = headers
        if loggedInRequest || loggedInUser != nil {
            let username: String
            if let user = loggedInUser {
                username = user.username
            } else {
                username = "admin"
            }
            var tokenHeaders = HTTPHeaders()
            tokenHeaders.basicAuthorization = BasicAuthorization(username: username, password: "password")

            let tokenResponse = try sendRequest(to: "/api/users/login",
                                                method: .POST,
                                                headers: tokenHeaders)
            let token = try tokenResponse.content.decode(Token.self)
            headers.add(name: .authorization, value: "Bearer \(token.token)")
        }

        let tester = try self.testable()
        return try tester.sendRequest(method, path, headers: headers) { req in
            if let body = body {
                try req.content.encode(body)
            }
        }
    }

    func sendRequest<T>(
        to path: String,
        method: HTTPMethod,
        headers: HTTPHeaders = .init(),
        data: T,
        loggedInRequest: Bool = false,
        loggedInUser: User? = nil
    ) throws -> TestingHTTPResponse where T: Content {
        return try sendRequest(to: path,
                               method: method,
                               headers: headers,
                               body: data,
                               loggedInRequest: loggedInRequest,
                               loggedInUser: loggedInUser)
    }

    func getResponse<C, T>(
        to path: String,
        method: HTTPMethod = .GET,
        headers: HTTPHeaders = .init(),
        data: C? = nil,
        decodeTo type: T.Type,
        loggedInRequest: Bool = false,
        loggedInUser: User? = nil
    ) throws -> T where C: Content, T: Decodable {
        let response = try sendRequest(to: path,
                                       method: method,
                                       headers: headers,
                                       body: data,
                                       loggedInRequest: loggedInRequest,
                                       loggedInUser: loggedInUser)
        return try response.content.decode(type)
    }

    func getResponse<T>(
        to path: String,
        method: HTTPMethod = .GET,
        headers: HTTPHeaders = .init(),
        decodeTo type: T.Type,
        loggedInRequest: Bool = false,
        loggedInUser: User? = nil
    ) throws -> T where T: Decodable {
        let emptyContent: EmptyContent? = nil
        return try getResponse(to: path,
                               method: method,
                               headers: headers,
                               data: emptyContent,
                               decodeTo: type,
                               loggedInRequest: loggedInRequest,
                               loggedInUser: loggedInUser)
    }
}

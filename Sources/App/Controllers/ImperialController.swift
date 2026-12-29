//
//  ImperialController.swift
//  App
//
//  Created by joker on 2018/12/16.
//

import Vapor
import Fluent
import ImperialGoogle

struct GoogleUserInfo: Content {
    let email: String
    let name: String
}

extension Google {
    static func getUser(on req: Request) async throws -> GoogleUserInfo {
        var headers = HTTPHeaders()
        let accessToken = try req.accessToken
        headers.bearerAuthorization = BearerAuthorization(token: accessToken)

        let googleAPIURL = "https://www.googleapis.com/oauth2/v1/userinfo?alt=json"

        let res = try await req.client.get(URI(string: googleAPIURL), headers: headers)
        guard res.status == .ok else {
            if res.status == .unauthorized {
                throw Abort.redirect(to: "/login-google")
            } else {
                throw Abort(.internalServerError)
            }
        }
        return try res.content.decode(GoogleUserInfo.self)
    }
}

struct ImperialController: RouteCollection {
    func boot(routes: RoutesBuilder) throws {
        guard let callbackURL = Environment.get("GOOGLE_CALLBACK_URL") else {
            fatalError("Callback URL not set")
        }

        try routes.oAuth(
            from: Google.self,
            authenticate: "login-google",
            callback: callbackURL,
            scope: ["profile", "email"]
        ) { req, token in
            try await processGoogleLogin(req, token: token)
        }
    }

    func processGoogleLogin(_ req: Request, token: String) async throws -> Response {
        let userInfo = try await Google.getUser(on: req)
        if let existingUser = try await User.query(on: req.db).filter(\.$username == userInfo.email).first() {
            req.auth.login(existingUser)
            req.session.authenticate(existingUser)
            return req.redirect(to: "/")
        }

        let user = User(name: userInfo.name, username: userInfo.email, password: "")
        try await user.save(on: req.db)
        req.auth.login(user)
        req.session.authenticate(user)
        return req.redirect(to: "/")
    }
}

//
//  WebsiteController.swift
//  App
//
//  Created by joker on 2018/10/28.
//

import Vapor
import Leaf
import Fluent

struct IndexContext: Encodable {
    let title: String
    let acronyms: [Acronym]?
    let userLoggedIn: Bool
    let showCookieMessage: Bool
}

struct AcronymContext: Encodable {
    let title: String
    let acronym: Acronym
    let user: User
    let categories: [Category]
}

struct UserContext: Encodable {
    let title: String
    let user: User
    let acronyms: [Acronym]
}

struct AllUsersContext: Encodable {
    let title: String
    let users: [User]
}

struct AllCategoriesContext: Encodable {
    let title = "All Categories"
    let categories: [Category]
}

struct CategoryConext: Encodable {
    let title: String
    let category: Category
    let acronyms: [Acronym]
}

struct CreateAcronymContext: Encodable {
    let title = "Create An Acronym"
    let csrfToken: String
}

struct EditAcronymContext: Encodable {
    let title = "Edit Acronym"
    let acronym: Acronym
    let editing = true
    let categories: [Category]
}

struct CreateAcronymData: Content {
    let short: String
    let long: String
    let categories: [String]?
    let csrfToken: String
}

struct LoginContext: Encodable {
    let title = "Log In"
    let loginError: Bool

    init(loginError: Bool = false) {
        self.loginError = loginError
    }
}

struct LoginPostData: Content {
    let username: String
    let password: String
}

struct RegisterContext: Encodable {
    let title = "Register"
    let message: String?

    init(message: String? = nil) {
        self.message = message
    }
}

struct RegisterData: Content {
    let name: String
    let username: String
    let password: String
    let confirmPassword: String
    let twitterURL: String?
}

extension RegisterData: Validatable {
    static func validations(_ validations: inout Validations) {
        validations.add("name", as: String.self, is: .ascii)
        validations.add("username", as: String.self, is: .alphanumeric && .count(3...))
        validations.add("password", as: String.self, is: .count(8...))
    }
}

struct WebsiteController: RouteCollection {

    func boot(routes: RoutesBuilder) throws {
        routes.get(use: indexHandler)
        routes.get("acronyms", ":acronymID", use: acronymHandler)
        routes.get("users", ":userID", use: userHandler)
        routes.get("users", use: allUsersHandler)
        routes.get("categories", use: allCategoriesHandler)
        routes.get("categories", ":categoryID", use: categoryHandler)
        routes.get("login", use: loginHandler)
        routes.post("logout", use: logoutHandler)
        routes.get("register", use: registerHandler)
        routes.post("register", use: registerPostHandler)

        let protectedGroup = routes.grouped(User.redirectMiddleware(path: "/login"))
        protectedGroup.get("acronyms", "create", use: createAcronymHandler)
        protectedGroup.get("acronyms", ":acronymID", "edit", use: editAcronymHandler)
        protectedGroup.post("acronyms", ":acronymID", "edit", use: editAcronymPostHandler)
        protectedGroup.post("acronyms", ":acronymID", "delete", use: deleteAcronymHandler)
        protectedGroup.post("acronyms", "create", use: createAcronymPostHandler)

        routes.post("login", use: loginPostHandler)
    }

    private func findAcronym(_ req: Request) async throws -> Acronym {
        guard let id = req.parameters.get("acronymID", as: Int.self),
              let acronym = try await Acronym.find(id, on: req.db) else {
            throw Abort(.notFound)
        }
        return acronym
    }

    private func findUser(_ req: Request) async throws -> User {
        guard let id = req.parameters.get("userID", as: UUID.self),
              let user = try await User.find(id, on: req.db) else {
            throw Abort(.notFound)
        }
        return user
    }

    private func findCategory(_ req: Request) async throws -> Category {
        guard let id = req.parameters.get("categoryID", as: Int.self),
              let category = try await Category.find(id, on: req.db) else {
            throw Abort(.notFound)
        }
        return category
    }

    func indexHandler(_ req: Request) async throws -> View {
        let acronyms = try await Acronym.query(on: req.db).all()
        let userLoggedIn = req.auth.has(User.self)
        let acronymsData: [Acronym]? = acronyms.isEmpty ? nil : acronyms
        let showCookieMessage = req.cookies["cookies-accepted"] == nil

        let context = IndexContext(title: "Homepage",
                                   acronyms: acronymsData,
                                   userLoggedIn: userLoggedIn,
                                   showCookieMessage: showCookieMessage)

        return try await req.view.render("index", context).get()
    }

    func acronymHandler(_ req: Request) async throws -> View {
        let acronym = try await findAcronym(req)
        let user = try await acronym.$user.get(on: req.db)
        let categories = try await acronym.$categories.query(on: req.db).all()
        let context = AcronymContext(
            title: acronym.short,
            acronym: acronym,
            user: user,
            categories: categories)
        return try await req.view.render("acronym", context).get()
    }

    func userHandler(_ req: Request) async throws -> View {
        let user = try await findUser(req)
        let acronyms = try await user.$acronyms.query(on: req.db).all()
        let context = UserContext(title: user.name, user: user, acronyms: acronyms)
        return try await req.view.render("user", context).get()
    }

    func allUsersHandler(_ req: Request) async throws -> View {
        let users = try await User.query(on: req.db).all()
        let context = AllUsersContext(title: "All Users", users: users)
        return try await req.view.render("allUsers", context).get()
    }

    func allCategoriesHandler(_ req: Request) async throws -> View {
        let categories = try await Category.query(on: req.db).all()
        let context = AllCategoriesContext(categories: categories)
        return try await req.view.render("allCategories", context).get()
    }

    func categoryHandler(_ req: Request) async throws -> View {
        let category = try await findCategory(req)
        let acronyms = try await category.$acronyms.query(on: req.db).all()
        let context = CategoryConext(title: category.name, category: category, acronyms: acronyms)
        return try await req.view.render("category", context).get()
    }

    func createAcronymHandler(_ req: Request) async throws -> View {
        let token = UUID().uuidString
        let context = CreateAcronymContext(csrfToken: token)
        req.session.data["CSRF_TOKEN"] = token
        return try await req.view.render("createAcronym", context).get()
    }

    func createAcronymPostHandler(_ req: Request) async throws -> Response {
        let data = try req.content.decode(CreateAcronymData.self)

        let expectedToken = req.session.data["CSRF_TOKEN"]
        req.session.data["CSRF_TOKEN"] = nil
        guard expectedToken == data.csrfToken else {
            throw Abort(.badRequest)
        }

        let user = try req.auth.require(User.self)
        let acronym = Acronym(short: data.short, long: data.long, userID: try user.requireID())
        try await acronym.save(on: req.db)
        let id = try acronym.requireID()

        for category in data.categories ?? [] {
            try await Category.addCategory(category, to: acronym, on: req)
        }
        return req.redirect(to: "/acronyms/\(id)")
    }

    func editAcronymHandler(_ req: Request) async throws -> View {
        let acronym = try await findAcronym(req)
        let categories = try await acronym.$categories.query(on: req.db).all()
        let context = EditAcronymContext(acronym: acronym,
                                         categories: categories)
        return try await req.view.render("createAcronym", context).get()
    }

    func editAcronymPostHandler(_ req: Request) async throws -> Response {
        let acronym = try await findAcronym(req)
        let data = try req.content.decode(CreateAcronymData.self)

        acronym.short = data.short
        acronym.long = data.long

        let user = try req.auth.require(User.self)
        acronym.$user.id = try user.requireID()

        try await acronym.save(on: req.db)
        let id = try acronym.requireID()

        let existingCategories = try await acronym.$categories.query(on: req.db).all()
        let existingSet = Set(existingCategories.map { $0.name })
        let newSet = Set(data.categories ?? [])
        let categoriesToAdd = newSet.subtracting(existingSet)
        let categoriesToRemove = existingSet.subtracting(newSet)

        for newCategory in categoriesToAdd {
            try await Category.addCategory(newCategory, to: acronym, on: req)
        }
        for categoryNameToRemove in categoriesToRemove {
            if let category = existingCategories.first(where: { $0.name == categoryNameToRemove }) {
                try await acronym.$categories.detach(category, on: req.db)
            }
        }
        return req.redirect(to: "/acronyms/\(id)")
    }

    func deleteAcronymHandler(_ req: Request) async throws -> Response {
        let acronym = try await findAcronym(req)
        try await acronym.delete(on: req.db)
        return req.redirect(to: "/")
    }

    func loginHandler(_ req: Request) async throws -> View {
        let context: LoginContext
        if req.query[Bool.self, at: "error"] != nil {
            context = LoginContext(loginError: true)
        } else {
            context = LoginContext()
        }
        return try await req.view.render("login", context).get()
    }

    func loginPostHandler(_ req: Request) async throws -> Response {
        let userData = try req.content.decode(LoginPostData.self)
        let user = try await User.query(on: req.db)
            .filter(\.$username == userData.username)
            .first()
        guard let user = user, try Bcrypt.verify(userData.password, created: user.password) else {
            return req.redirect(to: "/login?error")
        }

        req.auth.login(user)
        req.session.authenticate(user)
        return req.redirect(to: "/")
    }

    func logoutHandler(_ req: Request) throws -> Response {
        req.auth.logout(User.self)
        req.session.unauthenticate(User.self)
        return req.redirect(to: "/")
    }

    func registerHandler(_ req: Request) async throws -> View {
        let context: RegisterContext
        if let message = req.query[String.self, at: "message"] {
            context = RegisterContext(message: message)
        } else {
            context = RegisterContext()
        }
        return try await req.view.render("register", context).get()
    }

    func registerPostHandler(_ req: Request) async throws -> Response {
        let data = try req.content.decode(RegisterData.self)
        do {
            try RegisterData.validate(content: req)
            guard data.password == data.confirmPassword else {
                throw Abort(.badRequest, reason: "passwords don't match")
            }
        } catch let error {
            let reason: String
            if let abort = error as? AbortError {
                reason = abort.reason
            } else {
                reason = "Unknown error"
            }
            let encoded = reason.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "Unknown+error"
            return req.redirect(to: "/register?message=\(encoded)")
        }

        let password = try Bcrypt.hash(data.password)
        var twitterURL: String?
        if let twitter = data.twitterURL, !twitter.isEmpty {
            twitterURL = twitter
        }
        let user = User(name: data.name, username: data.username, password: password, twitterURL: twitterURL)
        try await user.save(on: req.db)

        req.auth.login(user)
        req.session.authenticate(user)
        return req.redirect(to: "/")
    }
}

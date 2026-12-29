import Vapor
import Fluent

struct UserCreateData: Content {
    let name: String
    let username: String
    let password: String
    let twitterURL: String?
}

struct UserUpdateData: Content {
    let name: String
    let username: String
}

struct UsersController: RouteCollection {
    func boot(routes: RoutesBuilder) throws {
        let usersGroup = routes.grouped("api", "users")

        let basicAuthMiddleware = User.authenticator()
        let basicGuardMiddleware = User.guardMiddleware()
        let basicAuthGroup = usersGroup.grouped(basicAuthMiddleware, basicGuardMiddleware)
        basicAuthGroup.post("login", use: login)

        let tokenAuthMiddleware = Token.authenticator()
        let guardAuthMiddleware = User.guardMiddleware()
        let tokenAuthGroup = usersGroup.grouped(tokenAuthMiddleware, guardAuthMiddleware)
        tokenAuthGroup.post(use: createHandler)

        usersGroup.get(use: getAllHandler)
        usersGroup.get(":userID", "acronyms", use: getAcronymsHandler)
        usersGroup.get(":userID", use: getHandler)
        usersGroup.put(":userID", use: updateHandler)
        usersGroup.delete(":userID", use: deleteHandler)
    }

    private func findUser(_ req: Request) async throws -> User {
        guard let id = req.parameters.get("userID", as: UUID.self),
              let user = try await User.find(id, on: req.db) else {
            throw Abort(.notFound)
        }
        return user
    }

    func login(_ req: Request) async throws -> Token {
        let user = try req.auth.require(User.self)
        let token = try Token.generate(for: user)
        try await token.save(on: req.db)
        return token
    }

    func createHandler(_ req: Request) async throws -> User.Public {
        let data = try req.content.decode(UserCreateData.self)
        let user = User(name: data.name,
                        username: data.username,
                        password: try Bcrypt.hash(data.password),
                        twitterURL: data.twitterURL)
        try await user.save(on: req.db)
        return user.convertToPublic()
    }

    func getAllHandler(_ req: Request) async throws -> [User.Public] {
        let users = try await User.query(on: req.db).all()
        return users.map { $0.convertToPublic() }
    }

    func getHandler(_ req: Request) async throws -> User.Public {
        return try await findUser(req).convertToPublic()
    }

    func updateHandler(_ req: Request) async throws -> User.Public {
        let user = try await findUser(req)
        let updatedUser = try req.content.decode(UserUpdateData.self)
        user.name = updatedUser.name
        user.username = updatedUser.username
        try await user.save(on: req.db)
        return user.convertToPublic()
    }

    func deleteHandler(_ req: Request) async throws -> HTTPStatus {
        let user = try await findUser(req)
        try await user.delete(on: req.db)
        return .noContent
    }

    func getAcronymsHandler(_ req: Request) async throws -> [Acronym] {
        let user = try await findUser(req)
        return try await user.$acronyms.query(on: req.db).all()
    }
}

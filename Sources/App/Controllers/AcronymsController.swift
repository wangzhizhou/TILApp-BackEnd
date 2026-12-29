import Vapor
import Fluent

struct AcronymCreateData: Content {
    let short: String
    let long: String
}

struct AcronymsController: RouteCollection {
    func boot(routes: RoutesBuilder) throws {
        let routeGroup = routes.grouped("api", "acronyms")

        let tokenAuthMiddleware = Token.authenticator()
        let guardAuthMiddleware = User.guardMiddleware()
        let protectd = routeGroup.grouped(tokenAuthMiddleware, guardAuthMiddleware)
        protectd.post(use: createHandler)
        protectd.put(":acronymID", use: updateHandler)
        protectd.delete(":acronymID", use: deleteHandler)
        protectd.post(":acronymID", "categories", ":categoryID", use: addCategoriesHandler)
        protectd.delete(":acronymID", "categories", ":categoryID", use: removeCategoriesHandler)

        routeGroup.get(use: getAllHandler)
        routeGroup.get("search", use: searchHandler)
        routeGroup.get("first", use: firstHandler)
        routeGroup.get("sorted", use: sortedHandler)
        routeGroup.get(":acronymID", use: getHandler)
        routeGroup.get(":acronymID", "user", use: getUserHandler)
        routeGroup.get(":acronymID", "categories", use: getCategoriesHandler)
    }

    private func findAcronym(_ req: Request) async throws -> Acronym {
        guard let id = req.parameters.get("acronymID", as: Int.self),
              let acronym = try await Acronym.find(id, on: req.db) else {
            throw Abort(.notFound)
        }
        return acronym
    }

    private func findCategory(_ req: Request) async throws -> Category {
        guard let id = req.parameters.get("categoryID", as: Int.self),
              let category = try await Category.find(id, on: req.db) else {
            throw Abort(.notFound)
        }
        return category
    }

    func createHandler(_ req: Request) async throws -> Acronym {
        let data = try req.content.decode(AcronymCreateData.self)
        let user = try req.auth.require(User.self)
        let acronym = try Acronym(short: data.short, long: data.long, userID: user.requireID())
        try await acronym.save(on: req.db)
        return acronym
    }

    func getAllHandler(_ req: Request) async throws -> [Acronym] {
        return try await Acronym.query(on: req.db).all()
    }

    func getHandler(_ req: Request) async throws -> Acronym {
        return try await findAcronym(req)
    }

    func updateHandler(_ req: Request) async throws -> Acronym {
        let acronym = try await findAcronym(req)
        let updateData = try req.content.decode(AcronymCreateData.self)
        acronym.short = updateData.short
        acronym.long = updateData.long

        let user = try req.auth.require(User.self)
        acronym.$user.id = try user.requireID()

        try await acronym.save(on: req.db)
        return acronym
    }

    func deleteHandler(_ req: Request) async throws -> HTTPStatus {
        let acronym = try await findAcronym(req)
        try await acronym.delete(on: req.db)
        return .noContent
    }

    func searchHandler(_ req: Request) async throws -> [Acronym] {
        guard let searchItem = req.query[String.self, at: "term"] else {
            throw Abort(.badRequest)
        }
        return try await Acronym.query(on: req.db).group(.or) { or in
            or.filter(\.$short == searchItem)
            or.filter(\.$long == searchItem)
        }.all()
    }

    func firstHandler(_ req: Request) async throws -> Acronym {
        guard let acronym = try await Acronym.query(on: req.db).first() else {
            throw Abort(.notFound)
        }
        return acronym
    }

    func sortedHandler(_ req: Request) async throws -> [Acronym] {
        return try await Acronym.query(on: req.db).sort(\.$short, .ascending).all()
    }

    func getUserHandler(_ req: Request) async throws -> User.Public {
        let acronym = try await findAcronym(req)
        return try await acronym.$user.get(on: req.db).convertToPublic()
    }

    func addCategoriesHandler(_ req: Request) async throws -> HTTPStatus {
        let acronym = try await findAcronym(req)
        let category = try await findCategory(req)
        try await acronym.$categories.attach(category, on: req.db)
        return .created
    }

    func removeCategoriesHandler(_ req: Request) async throws -> HTTPStatus {
        let acronym = try await findAcronym(req)
        let category = try await findCategory(req)
        try await acronym.$categories.detach(category, on: req.db)
        return .noContent
    }

    func getCategoriesHandler(_ req: Request) async throws -> [Category] {
        let acronym = try await findAcronym(req)
        return try await acronym.$categories.query(on: req.db).all()
    }
}

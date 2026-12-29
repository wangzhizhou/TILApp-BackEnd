//
//  CategoriesController.swift
//  App
//
//  Created by joker on 2018/10/22.
//

import Vapor
import Fluent

struct CategoriesController: RouteCollection {
    func boot(routes: RoutesBuilder) throws {
        let categoriesRoute = routes.grouped("api", "categories")
        categoriesRoute.get(use: getAllHandler)
        categoriesRoute.get(":categoryID", "acronyms", use: getAcronymsHandler)
        categoriesRoute.get(":categoryID", use: getHandler)

        let tokenAuthMiddleware = Token.authenticator()
        let guardAuthMiddleware = User.guardMiddleware()
        let tokenAuthGroup = categoriesRoute.grouped(tokenAuthMiddleware, guardAuthMiddleware)
        tokenAuthGroup.post(use: createHandler)
    }

    private func findCategory(_ req: Request) async throws -> Category {
        guard let id = req.parameters.get("categoryID", as: Int.self),
              let category = try await Category.find(id, on: req.db) else {
            throw Abort(.notFound)
        }
        return category
    }

    func createHandler(_ req: Request) async throws -> Category {
        let category = try req.content.decode(Category.self)
        try await category.save(on: req.db)
        return category
    }

    func getAllHandler(_ req: Request) async throws -> [Category] {
        return try await Category.query(on: req.db).all()
    }

    func getHandler(_ req: Request) async throws -> Category {
        return try await findCategory(req)
    }

    func getAcronymsHandler(_ req: Request) async throws -> [Acronym] {
        let category = try await findCategory(req)
        return try await category.$acronyms.query(on: req.db).all()
    }
}

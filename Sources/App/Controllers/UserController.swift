//
//  UserController.swift
//  
//
//  Created by joker on 3/1/24.
//

import Vapor

struct UserController: RouteCollection {
    
    func boot(routes: Vapor.RoutesBuilder) throws {
        
        let userRoutes = routes.grouped("api", "users")
        
        userRoutes.post(use: createHandler)
        
        userRoutes.get(use: getAllHandler)
        
        userRoutes.get(":userID", use: getHandler)
        
        userRoutes.get(":userID", "acronyms", use: getAcronymsHandler)
    }
    
    func createHandler(_ req: Request) async throws -> User.Public {

        let user = try req.content.decode(User.self)

        // 密码入库前，进行单向hash,保证密码安全
        user.password = try Bcrypt.hash(user.password)

        try await user.save(on: req.db)
        
        return user.convertToPublic()

    }
    
    func getAllHandler(_ req: Request) async throws -> [User.Public] {

        return try await User.query(on: req.db).all().convertToPublic()
    }
    
    func getHandler(_ req: Request) async throws -> User.Public {

        guard let user = try await User.find(req.parameters.get("userID"), on: req.db)
        else {
            throw Abort(.notFound)
        }
        
        return user.convertToPublic()
        
    }
    
    func getAcronymsHandler(_ req: Request) async throws -> [Acronym] {
        
        guard let user = try await User.find(req.parameters.get("userID"), on: req.db)
        else {
            throw Abort(.notFound)
        }
        
        let acronyms = try await user.$acronyms.get(on: req.db)
        
        return acronyms
        
    }
}

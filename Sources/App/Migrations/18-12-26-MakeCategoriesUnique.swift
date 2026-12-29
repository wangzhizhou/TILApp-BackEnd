//
//  18-12-26-MakeCategoriesUnique.swift
//  App
//
//  Created by joker on 2018/12/27.
//

import Fluent

struct MakeCategoriesUnique: AsyncMigration {
    func prepare(on database: Database) async throws {
        try await database.schema(Category.schema)
            .unique(on: "name")
            .update()
    }

    func revert(on database: Database) async throws {
        try await database.schema(Category.schema)
            .deleteUnique(on: "name")
            .update()
    }
}

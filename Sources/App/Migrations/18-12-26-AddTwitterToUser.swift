//
//  18-12-26-AddTwitterToUser.swift
//  App
//
//  Created by joker on 2018/12/26.
//

import Fluent

struct AddTwitterURLToUser: AsyncMigration {
    func prepare(on database: Database) async throws {
        try await database.schema(User.schema)
            .field("twitterURL", .string)
            .update()
    }

    func revert(on database: Database) async throws {
        try await database.schema(User.schema)
            .deleteField("twitterURL")
            .update()
    }
}

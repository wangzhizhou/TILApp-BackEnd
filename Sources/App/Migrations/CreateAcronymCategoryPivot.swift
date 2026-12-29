import Fluent

struct CreateAcronymCategoryPivot: AsyncMigration {
    func prepare(on database: Database) async throws {
        try await database.schema(AcronymCategoryPivot.schema)
            .id()
            .field("acronymID", .int, .required, .references(Acronym.schema, "id", onDelete: .cascade))
            .field("categoryID", .int, .required, .references(Category.schema, "id", onDelete: .cascade))
            .create()
    }

    func revert(on database: Database) async throws {
        try await database.schema(AcronymCategoryPivot.schema).delete()
    }
}

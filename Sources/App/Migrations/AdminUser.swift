import Fluent
import Vapor

struct AdminUser: AsyncMigration {
    func prepare(on database: Database) async throws {
        let password = try Bcrypt.hash("password")
        let user = User(name: "admin", username: "admin", password: password)
        try await user.save(on: database)
    }

    func revert(on database: Database) async throws {
        // The admin user is removed together with the users table during revert.
    }
}

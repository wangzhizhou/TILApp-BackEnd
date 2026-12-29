import Fluent
import FluentPostgresDriver
import Vapor
import Leaf

/// Called before your application initializes.
public func configure(_ app: Application) throws {
    /// Register middleware
    app.middleware.use(ErrorMiddleware.default(environment: app.environment))
    app.middleware.use(FileMiddleware(publicDirectory: app.directory.publicDirectory))
    app.sessions.use(.memory)
    app.middleware.use(app.sessions.middleware)
    app.middleware.use(UserSessionAuthenticator())

    let databaseName: String
    let databasePort: Int

    if app.environment == .testing {
        databaseName = "vapor-test"
        if let testPort = Environment.get("DATABASE_PORT") {
            databasePort = Int(testPort) ?? 5433
        } else {
            databasePort = 5433
        }
    } else {
        databaseName = Environment.get("DATABASE_NAME") ?? "vapor"
        databasePort = Int(Environment.get("DATABASE_PORT") ?? "") ?? 5432
    }

    let username = Environment.get("DATABASE_USERNAME") ?? "vapor"
    let password = Environment.get("DATABASE_PASSWORD") ?? "password"
    let hostname = Environment.get("DATABASE_HOSTNAME") ?? "localhost"

    let databaseURL = "postgres://\(username):\(password)@\(hostname):\(databasePort)/\(databaseName)"
    app.databases.use(try .postgres(url: databaseURL), as: .psql)

    /// Configure migrations
    app.migrations.add(CreateUser())
    app.migrations.add(AddTwitterURLToUser())
    app.migrations.add(CreateToken())
    app.migrations.add(CreateAcronym())
    app.migrations.add(CreateCategory())
    app.migrations.add(MakeCategoriesUnique())
    app.migrations.add(CreateAcronymCategoryPivot())
    if app.environment == .development || app.environment == .testing {
        app.migrations.add(AdminUser())
    }

    /// Register routes to the router
    try routes(app)

    /// Configure Leaf
    app.views.use(.leaf)
}

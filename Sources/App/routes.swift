import Vapor

/// Register your application's routes here.
public func routes(_ routes: RoutesBuilder) throws {
    try routes.register(collection: AcronymsController())
    try routes.register(collection: UsersController())
    try routes.register(collection: CategoriesController())
    try routes.register(collection: WebsiteController())

    // ImperialController requires GOOGLE_CALLBACK_URL to be configured before registration.
    // try routes.register(collection: ImperialController())
}

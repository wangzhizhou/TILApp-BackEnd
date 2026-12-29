@testable import App
import Vapor
import XCTVapor
import XCTest

final class CategoryTests: XCTestCase {

    let categoriesURI = "/api/categories/"
    let categoryName = "Teenager"
    var app: Application!

    override func setUpWithError() throws {
        try super.setUpWithError()
        app = try Application.testable()
    }

    override func tearDownWithError() throws {
        app.shutdown()
        app = nil
        try super.tearDownWithError()
    }

    func testCategoriesCanBeRetrievedFromAPI() throws {
        let category = try Category.create(name: categoryName, on: app.db)
        _ = try Category.create(on: app.db)

        let categories = try app.getResponse(to: categoriesURI, decodeTo: [App.Category].self)

        XCTAssertEqual(categories.count, 2)
        XCTAssertEqual(categories[0].name, categoryName)
        XCTAssertEqual(categories[0].id, category.id)
    }

    func testCategoryCanBeSavedWithAPI() throws {
        let category = Category(name: categoryName)
        let receivedCategory = try app.getResponse(to: categoriesURI, method: .POST, headers: ["Content-Type": "application/json"], data: category, decodeTo: Category.self, loggedInRequest: true)

        XCTAssertEqual(receivedCategory.name, categoryName)
        XCTAssertNotNil(receivedCategory.id)

        let categories = try app.getResponse(to: categoriesURI, decodeTo: [App.Category].self)

        XCTAssertEqual(categories.count, 1)
        XCTAssertEqual(categories[0].name, categoryName)
        XCTAssertEqual(categories[0].id, receivedCategory.id)
    }

    func testGettingASingleCategoryFromTheAPI() throws {
        let category = try Category.create(name: categoryName, on: app.db)
        let returnedCategory = try app.getResponse(to: "\(categoriesURI)\(category.id!)", decodeTo: Category.self)

        XCTAssertEqual(returnedCategory.name, categoryName)
        XCTAssertEqual(returnedCategory.id, category.id)
    }

    func testGettingACategoriesAcronymsFromTheAPI() throws {
        let acronymShort = "OMG"
        let acronymLong = "Oh My God"
        let acronym = try Acronym.create(short: acronymShort, long: acronymLong, on: app.db)
        let acronym2 = try Acronym.create(on: app.db)

        let category = try Category.create(name: categoryName, on: app.db)

        let acronym1URL = "/api/acronyms/\(acronym.id!)/categories/\(category.id!)"
        _ = try app.sendRequest(to: acronym1URL, method: .POST, loggedInRequest: true)

        let acronym2URL = "/api/acronyms/\(acronym2.id!)/categories/\(category.id!)"
        _ = try app.sendRequest(to: acronym2URL, method: .POST, loggedInRequest: true)

        let acronyms = try app.getResponse(to: "\(categoriesURI)\(category.id!)/acronyms", decodeTo: [Acronym].self, loggedInRequest: true)

        XCTAssertEqual(acronyms.count, 2)
        XCTAssertEqual(acronyms[0].id, acronym.id)
        XCTAssertEqual(acronyms[0].short, acronymShort)
        XCTAssertEqual(acronyms[0].long, acronymLong)
    }
}

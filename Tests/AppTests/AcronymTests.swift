@testable import App
import Vapor
import XCTVapor
import XCTest

final class AcronymTests: XCTestCase {

    let acronymsURI = "/api/acronyms/"
    let acronymShort = "OMG"
    let acronymLong = "Oh My God"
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

    func testAcronymsCanBeRetrievedFromAPI() throws {
        let acronym1 = try Acronym.create(short: acronymShort, long: acronymLong, on: app.db)
        _ = try Acronym.create(on: app.db)

        let acronyms = try app.getResponse(to: acronymsURI, decodeTo: [Acronym].self)

        XCTAssertEqual(acronyms.count, 2)
        XCTAssertEqual(acronyms[0].short, acronymShort)
        XCTAssertEqual(acronyms[0].long, acronymLong)
        XCTAssertEqual(acronyms[0].id, acronym1.id)
    }

    func testAcronymCanBeSavedWithAPI() throws {
        let user = try User.create(on: app.db)
        let acronym = Acronym(short: acronymShort, long: acronymLong, userID: user.id!)
        let receivedAcronym = try app.getResponse(to: acronymsURI, method: .POST, headers: ["Content-Type": "application/json"], data: acronym, decodeTo: Acronym.self, loggedInRequest: true)

        XCTAssertEqual(receivedAcronym.short, acronymShort)
        XCTAssertEqual(receivedAcronym.long, acronymLong)
        XCTAssertNotNil(receivedAcronym.id)

        let acronyms = try app.getResponse(to: acronymsURI, decodeTo: [Acronym].self)

        XCTAssertEqual(acronyms.count, 1)
        XCTAssertEqual(acronyms[0].short, acronymShort)
        XCTAssertEqual(acronyms[0].long, acronymLong)
        XCTAssertEqual(acronyms[0].id, receivedAcronym.id)
    }

    func testGettingASingleAcronymFromTheAPI() throws {
        let acronym = try Acronym.create(short: acronymShort, long: acronymLong, on: app.db)

        let returnedAcronym = try app.getResponse(to: "\(acronymsURI)\(acronym.id!)", decodeTo: Acronym.self)

        XCTAssertEqual(returnedAcronym.short, acronymShort)
        XCTAssertEqual(returnedAcronym.long, acronymLong)
        XCTAssertEqual(returnedAcronym.id, acronym.id)
    }

    func testUpdatingAnAcronym() throws {
        let acronym = try Acronym.create(short: acronymShort, long: acronymLong, on: app.db)
        let newUser = try User.create(on: app.db)
        let newLong = "Oh My Gosh"
        let updatedAcronym = Acronym(short: acronymShort, long: newLong, userID: newUser.id!)

        _ = try app.sendRequest(to: "\(acronymsURI)\(acronym.id!)", method: .PUT, headers: ["Content-Type": "application/json"], data: updatedAcronym, loggedInUser: newUser)

        let returnedAcronym = try app.getResponse(to: "\(acronymsURI)\(acronym.id!)", decodeTo: Acronym.self)

        XCTAssertEqual(returnedAcronym.short, acronymShort)
        XCTAssertEqual(returnedAcronym.long, newLong)
        XCTAssertEqual(returnedAcronym.userID, newUser.id)
    }

    func testDeletingAnAcronym() throws {
        let acronym = try Acronym.create(on: app.db)
        var acronyms = try app.getResponse(to: acronymsURI, decodeTo: [Acronym].self)

        XCTAssertEqual(acronyms.count, 1)

        _ = try app.sendRequest(to: "\(acronymsURI)\(acronym.id!)", method: .DELETE, loggedInRequest: true)
        acronyms = try app.getResponse(to: acronymsURI, decodeTo: [Acronym].self)

        XCTAssertEqual(acronyms.count, 0)
    }

    func testSearchAcronymShort() throws {
        let acronym = try Acronym.create(short: acronymShort, long: acronymLong, on: app.db)
        let acronyms = try app.getResponse(to: "\(acronymsURI)?term=OMG", decodeTo: [Acronym].self)

        XCTAssertEqual(acronyms.count, 1)
        XCTAssertEqual(acronyms[0].id, acronym.id)
        XCTAssertEqual(acronyms[0].short, acronymShort)
        XCTAssertEqual(acronyms[0].long, acronymLong)
    }

    func testSearchAcronymLong() throws {
        let acronym = try Acronym.create(short: acronymShort, long: acronymLong, on: app.db)
        let acronyms = try app.getResponse(to: "\(acronymsURI)?term=Oh+My+God", decodeTo: [Acronym].self)

        XCTAssertEqual(acronyms.count, 1)
        XCTAssertEqual(acronyms[0].id, acronym.id)
        XCTAssertEqual(acronyms[0].short, acronymShort)
        XCTAssertEqual(acronyms[0].long, acronymLong)
    }

    func testGetFirstAcronym() throws {
        let acronym = try Acronym.create(short: acronymShort, long: acronymLong, on: app.db)
        _ = try Acronym.create(on: app.db)
        _ = try Acronym.create(on: app.db)

        let firstAcronym = try app.getResponse(to: "\(acronymsURI)first", decodeTo: Acronym.self)

        XCTAssertEqual(firstAcronym.id, acronym.id)
        XCTAssertEqual(firstAcronym.short, acronymShort)
        XCTAssertEqual(firstAcronym.long, acronymLong)
    }

    func testSortingAcronyms() throws {
        let short2 = "LOL"
        let long2 = "Laugh Out Loud"
        let acronym1 = try Acronym.create(short: acronymShort, long: acronymLong, on: app.db)
        let acronym2 = try Acronym.create(short: short2, long: long2, on: app.db)

        let sortedAcronyms = try app.getResponse(to: "\(acronymsURI)sorted", decodeTo: [Acronym].self)

        XCTAssertEqual(sortedAcronyms[0].id, acronym2.id)
        XCTAssertEqual(sortedAcronyms[1].id, acronym1.id)
    }

    func testGettingAnAcronymsUser() throws {
        let user = try User.create(on: app.db)
        let acronym = try Acronym.create(user: user, on: app.db)

        let acronymsUser = try app.getResponse(to: "\(acronymsURI)\(acronym.id!)/user", decodeTo: User.Public.self)
        XCTAssertEqual(acronymsUser.id, user.id)
        XCTAssertEqual(acronymsUser.name, user.name)
        XCTAssertEqual(acronymsUser.username, user.username)
    }

    func testAcronymsCategories() throws {
        let category = try Category.create(on: app.db)
        let category2 = try Category.create(name: "Funny", on: app.db)
        let acronym = try Acronym.create(on: app.db)

        let request1URL = "\(acronymsURI)\(acronym.id!)/categories/\(category.id!)"
        _ = try app.sendRequest(to: request1URL, method: .POST, loggedInRequest: true)

        let request2URL = "\(acronymsURI)\(acronym.id!)/categories/\(category2.id!)"
        _ = try app.sendRequest(to: request2URL, method: .POST, loggedInRequest: true)

        let categories = try app.getResponse(to: "\(acronymsURI)\(acronym.id!)/categories", decodeTo: [App.Category].self, loggedInRequest: true)

        XCTAssertEqual(categories.count, 2)
        XCTAssertEqual(categories[0].id, category.id)
        XCTAssertEqual(categories[0].name, category.name)
        XCTAssertEqual(categories[1].id, category2.id)
        XCTAssertEqual(categories[1].name, category2.name)

        let request3URL = "\(acronymsURI)\(acronym.id!)/categories/\(category.id!)"
        _ = try app.sendRequest(to: request3URL, method: .DELETE, loggedInRequest: true)

        let newCategories = try app.getResponse(to: "\(acronymsURI)\(acronym.id!)/categories", decodeTo: [App.Category].self)

        XCTAssertEqual(newCategories.count, 1)
    }
}

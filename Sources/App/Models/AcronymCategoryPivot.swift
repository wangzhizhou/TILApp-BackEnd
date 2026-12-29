//
//  AcronymCategoryPivot.swift
//  App
//
//  Created by joker on 2018/10/22.
//

import Fluent
import Foundation

final class AcronymCategoryPivot: Model {
    static let schema = "acronym-category-pivot"

    @ID
    var id: UUID?

    @Parent(key: "acronymID")
    var acronym: Acronym

    @Parent(key: "categoryID")
    var category: Category

    init(_ acronym: Acronym, _ category: Category) throws {
        self.$acronym.id = try acronym.requireID()
        self.$category.id = try category.requireID()
    }

    init() {}
}

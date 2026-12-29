//
//  Category.swift
//  App
//
//  Created by joker on 2018/10/22.
//

import Fluent
import Vapor

final class Category: Model, Content {
    static let schema = "categories"

    @ID(custom: "id", generatedBy: .database)
    var id: Int?

    @Field(key: "name")
    var name: String

    @Siblings(through: AcronymCategoryPivot.self, from: \.$category, to: \.$acronym)
    var acronyms: [Acronym]

    init(name: String) {
        self.name = name
    }

    init() {}
}

extension Category {
    static func addCategory(_ name: String,
                            to acronym: Acronym,
                            on req: Request) async throws {
        if let existingCategory = try await Category.query(on: req.db).filter(\.$name == name).first() {
            try await acronym.$categories.attach(existingCategory, on: req.db)
        } else {
            let category = Category(name: name)
            try await category.save(on: req.db)
            try await acronym.$categories.attach(category, on: req.db)
        }
    }
}

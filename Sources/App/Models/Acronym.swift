import Fluent
import Vapor

// 负责对数据的编解码存储，例如：持久化
final class Acronym: Model, Content {
    static let schema = "acronyms"

    @ID(custom: "id", generatedBy: .database)
    var id: Int?

    @Field(key: "short")
    var short: String

    @Field(key: "long")
    var long: String

    @Parent(key: "userID")
    var user: User

    @Siblings(through: AcronymCategoryPivot.self, from: \.$acronym, to: \.$category)
    var categories: [Category]

    var userID: User.IDValue {
        get { self.$user.id }
        set { self.$user.id = newValue }
    }

    init(short: String, long: String, userID: User.IDValue) {
        self.short = short
        self.long = long
        self.$user.id = userID
    }

    init() {}
}

import Testing
@testable import Miago

@Test func schemaListsEveryModel() {
    #expect(MiagoSchema.models.count == 17)
}

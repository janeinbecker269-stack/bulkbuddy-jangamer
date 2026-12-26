import Foundation
import Testing
@testable import BulkBuddyCore

@Suite struct ProductTests {
    @Test func checkDigit() {
        for good in ["3017620422003", "96385074", "036000291452"] { #expect(Barcode.isValid(good)) }
        for bad in ["3017620422004", "", "123", "abcdefgh", "30176204220033333", "٣٠١٧٦٢٠٤"] { #expect(!Barcode.isValid(bad), "\(bad)") }
    }
    private func parse(_ s: String) -> Product? { Product.parse(Data(s.utf8)) }

    @Test func readsValues() {
        #expect(parse(#"{"product":{"product_name":"Nutella","brands":"Ferrero, Nutella","nutriments":{"energy-kcal_100g":539,"proteins_100g":6.3,"fat_100g":30.9,"carbohydrates_100g":57.5}}}"#)
            == Product(name: "Nutella (Ferrero)", kcal: 539, p: 6.3, f: 30.9, c: 57.5))
    }
    @Test func guessesNothing() {
        #expect(parse(#"{"product":{"product_name":"X","nutriments":{"energy_100g":1000}}}"#) == Product(name: "X", kcal: 239, p: nil, f: nil, c: nil))
        #expect(parse(#"{"product":{}}"#) == Product(name: "", kcal: nil, p: nil, f: nil, c: nil))
        #expect(parse(#"{"product":{"nutriments":{"proteins_100g":"viel","fat_100g":-3,"carbohydrates_100g":"12.5"}}}"#) == Product(name: "", kcal: nil, p: nil, f: nil, c: 12.5))
    }
    @Test func survivesGarbage() { for s in ["", "null", "5", "[]", "{}", "<html>"] { #expect(parse(s) == nil) } }
}

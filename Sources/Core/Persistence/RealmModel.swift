import Foundation
import RealmSwift

public class HoldingObject: Object {
    @Persisted(primaryKey: true) public var id: String = "" // using symbol as id for simplicity; change if not unique
    @Persisted public var symbol: String = ""
    @Persisted public var quantity: Int = 0
    @Persisted public var ltp: Double = 0.0
    @Persisted public var avgPrice: Double = 0.0
    @Persisted public var close: Double = 0.0

    public convenience init(from domain: Holding) {
        self.init()
        self.symbol = domain.symbol
        self.id = domain.symbol
        self.quantity = domain.quantity
        self.ltp = domain.ltp
        self.avgPrice = domain.avgPrice
        self.close = domain.close
    }

    public func toDomain() -> Holding {
        return Holding(symbol: symbol, quantity: quantity, ltp: ltp, avgPrice: avgPrice, close: close)
    }
}

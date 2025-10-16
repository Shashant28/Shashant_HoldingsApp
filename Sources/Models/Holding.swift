import Foundation

struct Holding: Codable, Identifiable, Equatable {
    let id: UUID
    let symbol: String
    let quantity: Int
    let ltp: Double
    let avgPrice: Double
    let close: Double

    init(id: UUID = UUID(), symbol: String, quantity: Int, ltp: Double, avgPrice: Double, close: Double) {
        self.id = id
        self.symbol = symbol
        self.quantity = quantity
        self.ltp = ltp
        self.avgPrice = avgPrice
        self.close = close
    }

    enum CodingKeys: String, CodingKey {
        case symbol, quantity, ltp, avgPrice, close
    }
}

import Foundation

struct HoldingsResponse: Codable {
    let data: UserHoldingContainer

    struct UserHoldingContainer: Codable {
        let userHolding: [Holding]
    }
}

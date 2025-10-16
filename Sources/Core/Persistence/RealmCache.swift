import Foundation
import RealmSwift

public final class RealmCache: Cache {
    private let configuration: Realm.Configuration
    private let queue = DispatchQueue(label: "com.app.realmcache", qos: .utility)

    public init(configuration: Realm.Configuration = Realm.Configuration.defaultConfiguration) {
        self.configuration = configuration
    }

    public func get<T: Codable>(key: String) -> T? {
        if T.self == [Holding].self {
            return queue.sync {
                do {
                    let realm = try Realm(configuration: configuration)
                    let objs = realm.objects(HoldingObject.self)
                    let domains = objs.map { $0.toDomain() }
                    return Array(domains) as? T
                } catch {
                    return nil
                }
            }
        }
        return nil
    }

    public func set<T: Codable>(_ value: T, key: String) {
        if let holdings = value as? [Holding] {
            queue.async {
                do {
                    let realm = try Realm(configuration: self.configuration)
                    try realm.write {
                        for h in holdings {
                            let obj = HoldingObject(from: h)
                            realm.add(obj, update: .modified)
                        }
                    }
                } catch {
                    // logging can be added
                }
            }
            return
        }
        // For other codable types: fallback not implemented (keep FileCache if you need generic)
    }

    public func remove(key: String) {
        queue.async {
            do {
                let realm = try Realm(configuration: self.configuration)
                let all = realm.objects(HoldingObject.self)
                try realm.write {
                    realm.delete(all)
                }
            } catch {
                // ignore or log
            }
        }
    }
}

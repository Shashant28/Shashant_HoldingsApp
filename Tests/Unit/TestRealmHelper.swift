import RealmSwift

enum TestRealm {
    static func inMemoryConfig(identifier: String = "TestRealm") -> Realm.Configuration {
        var cfg = Realm.Configuration.defaultConfiguration
        cfg.inMemoryIdentifier = identifier
        cfg.schemaVersion = 1
        cfg.objectTypes = [HoldingObject.self]
        return cfg
    }

    static func realm(using config: Realm.Configuration = inMemoryConfig()) throws -> Realm {
        return try Realm(configuration: config)
    }
}

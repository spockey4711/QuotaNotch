struct LatestMediaRefreshGate {
    struct Token: Sendable {
        fileprivate let generation: UInt
    }

    private var generation: UInt = 0

    mutating func begin() -> Token {
        generation &+= 1
        return Token(generation: generation)
    }

    func accept<Value>(_ value: Value, from token: Token) -> Value? {
        token.generation == generation ? value : nil
    }
}

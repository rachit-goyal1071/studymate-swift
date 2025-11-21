import SwiftUI

struct User: Codable {
    let id: String
    let email: String
    let name: String
    let joined: TimeInterval
}

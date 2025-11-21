import Foundation
import FirebaseFirestore

struct UploadedPDF: Identifiable, Codable {
    @DocumentID var id: String?
    var fileUrl: String
    var fileName: String
    var createdAt: Date
}

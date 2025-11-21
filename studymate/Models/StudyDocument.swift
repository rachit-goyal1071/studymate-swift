import Foundation
import FirebaseFirestore

struct StudyDocument: Identifiable, Codable {
    @DocumentID var id: String?
    var title: String
    var fileURL: String
    var summary: String?
    var keywords: [String]?
    var subject: String?
    var createdAt: Date
    var lastOpened: Date?
    
    init(
        title: String,
        fileURL: String,
        summary: String? = nil,
        keywords: [String]? = nil,
        subject: String? = nil
    ) {
        self.title = title
        self.fileURL = fileURL
        self.summary = summary
        self.keywords = keywords
        self.subject = subject
        self.createdAt = Date()
    }
}

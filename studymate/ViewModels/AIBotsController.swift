import Foundation

func getPdfSummary(text: String) async throws -> PdfSummaryOutput {
    // Try to read API key from Info.plist, otherwise fallback to your variable
    let apiKey: String
    if let key = Bundle.main.object(forInfoDictionaryKey: "OPENAI_API_KEY") as? String,
       !key.isEmpty {
        apiKey = key
    } else {
        // fallback to your custom variable (e.g. a constant or secret from config)
        apiKey = new_openai_key
    }

    // 2) Build a strong system + user prompt that instructs the model to return strict JSON matching PdfSummaryOutput.
    let systemPrompt = """
    You are an expert university-level teacher. The user will paste the *full extracted text* of a PDF (lecture notes / textbook chapter / article).
    Produce a strict JSON object (no leading/trailing text) with this exact structure:
    {
      "title": string,
      "estimatedReadingTimeMinutes": number | null,
      "summary": string, // 4-6 sentence high-level summary
      "topics": [
        {
          "title": string,
          "overview": string, // a detailed explanation like a teacher
          "keyConcepts": [string],
          "definitions": { "term": "long definition", ... },
          "examples": [string], // 3-5 short examples
          "stepByStepStudyPlan": [string], // concrete steps student can follow
          "requiredPriorKnowledge": [string],
          "suggestedVisuals": [string], // e.g. "mermaid: graph TD; A-->B" or "mindmap: ...", or descriptive hints
          "importantFormulasOrDiagrams": [string],
          "practiceProblems": [string] // 2-4 practice problems
        }
      ],
      "additionalResources": [string] | null,
      "revisionChecklist": [string] | null
    }
    Make answers detailed and complete. For suggestedVisuals you may produce small mermaid diagrams or explain images to draw.
    If any field does not apply, use null (for scalars) or empty arrays/objects accordingly.
    The user wants to present these topic entries in an interactive UI — keep each topic focused and actionable.
    """

    // The user content: provide the PDF text and a hint about depth
    let userPrompt = """
    Here is the PDF text (may be long). Create the JSON described above. Depth: explain each topic at an undergraduate-friendly level with examples and 2-4 practice problems each.
    PDF TEXT START:
    \(text)
    PDF TEXT END.
    """

    let messages = [
        ChatMessage(role: "system", content: systemPrompt),
        ChatMessage(role: "user", content: userPrompt)
    ]

    let requestBody = ChatRequest(model: "gpt-4o", messages: messages, temperature: 0.2, max_tokens: 2000)
    let jsonData = try JSONEncoder().encode(requestBody)

    // 3) Build URLRequest to the Chat Completions endpoint
    guard let url = URL(string: "https://api.openai.com/v1/chat/completions") else {
        throw URLError(.badURL)
    }

    var req = URLRequest(url: url)
    req.httpMethod = "POST"
    req.setValue("application/json", forHTTPHeaderField: "Content-Type")
    req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
    req.httpBody = jsonData

    // 4) Perform HTTP call
    let (data, response) = try await URLSession.shared.data(for: req)
    // 5) Basic HTTP checks
    if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
        let serverText = String(data: data, encoding: .utf8) ?? ""
        throw NSError(domain: "OpenAI", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: "OpenAI HTTP \(http.statusCode): \(serverText)"])
    }

    // 6) Decode the Chat response and then the assistant content (we expect assistant to return JSON body as text)
    let chatResp = try JSONDecoder().decode(ChatResponse.self, from: data)
    guard let assistantText = chatResp.choices.first?.message.content else {
        throw NSError(domain: "OpenAI", code: 0, userInfo: [NSLocalizedDescriptionKey: "No assistant content returned"])
    }

    // 7) The assistantText should be strict JSON as requested. Try decoding directly.
    // If the assistant returned extraneous text, try to extract the JSON substring.
    let trimmed = assistantText.trimmingCharacters(in: .whitespacesAndNewlines)
    let jsonString: String
    if trimmed.first == "{" || trimmed.first == "[" {
        jsonString = trimmed
    } else if let startRange = trimmed.range(of: "{"), let endRange = trimmed.range(of: "}", options: .backwards) {
        jsonString = String(trimmed[startRange.lowerBound...endRange.upperBound])
    } else {
        // fallback: attempt to find a JSON block via regex-like scan
        jsonString = trimmed
    }

    guard let jsonDataOutput = jsonString.data(using: .utf8) else {
        throw NSError(domain: "OpenAI", code: 0, userInfo: [NSLocalizedDescriptionKey: "Unable to convert assistant text to data"])
    }

    // 8) Decode final PdfSummaryOutput
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    let summaryOutput = try decoder.decode(PdfSummaryOutput.self, from: jsonDataOutput)

    return summaryOutput
}

func uploadPDFToOpenAI(fileURL: URL, apiKey: String) async throws -> String {
    var request = URLRequest(url: URL(string: "https://api.openai.com/v1/files")!)
    request.httpMethod = "POST"
    request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
    
    let boundary = UUID().uuidString
    request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

    var body = Data()

    // Add purpose field
    body.append("--\(boundary)\r\n".data(using: .utf8)!)
    body.append("Content-Disposition: form-data; name=\"purpose\"\r\n\r\n".data(using: .utf8)!)
    body.append("assistants\r\n".data(using: .utf8)!)

    // Add file
    let fileData = try Data(contentsOf: fileURL)
    body.append("--\(boundary)\r\n".data(using: .utf8)!)
    body.append("Content-Disposition: form-data; name=\"file\"; filename=\"file.pdf\"\r\n".data(using: .utf8)!)
    body.append("Content-Type: application/pdf\r\n\r\n".data(using: .utf8)!)
    body.append(fileData)
    body.append("\r\n".data(using: .utf8)!)

    body.append("--\(boundary)--\r\n".data(using: .utf8)!)

    request.httpBody = body

    let (data, response) = try await URLSession.shared.data(for: request)
    let fileResp = try JSONDecoder().decode(OpenAIFileResponse.self, from: data)
    return fileResp.id
}

func summarizePDF(fileID: String, apiKey: String) async throws -> PdfSummaryOutput {
    var req = URLRequest(url: URL(string: "https://api.openai.com/v1/responses")!)
        req.httpMethod = "POST"
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")


    let payload: [String: Any] = [
        "model": "gpt-4o",
        "input": [
            [
                "role": "system",
                "content": [
                    [
                        "type": "input_text",
                        "text": """
                        You are an expert university-level teacher.
                        Return ONLY a JSON object with this exact structure:

                        {
                          "title": string,
                          "estimatedReadingTimeMinutes": number | null,
                          "summary": string,
                          "topics": [
                            {
                              "title": string,
                              "overview": string,
                              "keyConcepts": [string],
                              "definitions": { "term": "detailed definition" },
                              "examples": [string],
                              "stepByStepStudyPlan": [string],
                              "requiredPriorKnowledge": [string],
                              "suggestedVisuals": [string],
                              "importantFormulasOrDiagrams": [string],
                              "practiceProblems": [string]
                            }
                          ],
                          "additionalResources": [string] | null,
                          "revisionChecklist": [string] | null
                        }

                        If information is unavailable, produce empty arrays or null.
                        NO text outside the JSON.
                        """
                    ]
                ]
            ],
            [
                "role": "user",
                "content": [
                    [
                        "type": "input_text",
                        "text": "Summarize this PDF in STRICT JSON following the required structure."
                    ],
                    [
                        "type": "input_file",
                        "file_id": fileID
                    ]
                ]
            ]
        ]
    ]
    req.httpBody = try JSONSerialization.data(withJSONObject: payload)

    // 🔥 Custom long timeout
    let config = URLSessionConfiguration.default
    config.timeoutIntervalForRequest = 300      // 5 minutes
    config.timeoutIntervalForResource = 600     // 10 minutes
    let session = URLSession(configuration: config)

    let (data, _) = try await session.data(for: req)

    // 🔍 Debug
    print(String(data: data, encoding: .utf8)!)

    let wrapper = try JSONDecoder().decode(OpenAIResponseWrapper.self, from: data)

    guard let raw = wrapper.output.first?.content.first?.text else {
        throw NSError(domain: "OpenAI", code: 0, userInfo: [
            NSLocalizedDescriptionKey: "No JSON returned in text"
        ])
    }

    // remove ```json ... ```
    let cleaned = raw
        .replacingOccurrences(of: "```json", with: "")
        .replacingOccurrences(of: "```", with: "")
        .trimmingCharacters(in: .whitespacesAndNewlines)

    let jsonData = cleaned.data(using: .utf8)!

    return try JSONDecoder().decode(PdfSummaryOutput.self, from: jsonData)
}


func summarizePdfFromFirebaseUrl(_ url: String) async throws -> PdfSummaryOutput {
    // 1. Download your PDF from S3 URL
    let pdfData = try await URLSession.shared.data(from: URL(string: url)! ).0
    let localUrl = FileManager.default.temporaryDirectory.appendingPathComponent("temp.pdf")
    try pdfData.write(to: localUrl)

    // 2. Upload to OpenAI and get file_id
    let fileID = try await uploadPDFToOpenAI(fileURL: localUrl, apiKey: new_openai_key)

    // 3. Ask GPT to summarize the PDF directly
    let summary = try await summarizePDF(fileID: fileID, apiKey: new_openai_key)

    return summary
}


struct TopicSummary: Codable {
    let title: String
    let overview: String
    let keyConcepts: [String]
    let definitions: [String: String]        // term: definition
    let examples: [String]                  // short bullet examples
    let stepByStepStudyPlan: [String]       // small steps for a student
    let requiredPriorKnowledge: [String]
    let suggestedVisuals: [String]          // markdown, mermaid, or descriptions
    let importantFormulasOrDiagrams: [String]
    let practiceProblems: [String]
}

struct PdfSummaryOutput: Codable, Identifiable {
    var id: String { title }
    let title: String
    let estimatedReadingTimeMinutes: Int?
    let summary: String
    let topics: [TopicSummary]
    let additionalResources: [String]?
    let revisionChecklist: [String]?
}

// MARK: - Chat request models (Chat Completions format)

struct ChatMessage: Codable {
    let role: String
    let content: String
}

struct ChatRequest: Codable {
    let model: String
    let messages: [ChatMessage]
    let temperature: Double?
    let max_tokens: Int?
    // If you want streaming, add "stream": true and handle chunked responses
}

struct ChatChoice: Codable {
    struct Message: Codable {
        let role: String
        let content: String
    }
    let message: Message
}

struct ChatResponse: Codable {
    let id: String
    let object: String
    let created: Int
    let choices: [ChatChoice]
}

struct OpenAIFileResponse: Codable {
    let id: String
}

struct OpenAIResponseWrapper: Codable {
    let output: [OutputMessage]
    
    struct OutputMessage: Codable {
        let content: [OutputContent]
    }

    struct OutputContent: Codable {
        let type: String
        let text: String?
    }
}


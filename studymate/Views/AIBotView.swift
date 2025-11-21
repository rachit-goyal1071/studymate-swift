import SwiftUI

struct AIBotView: View {
    let summary: PdfSummaryOutput
    
    @State private var chatMessages: [ChatBubble] = []
    @State private var userInput: String = ""
    @State private var isSending: Bool = false
    @FocusState private var isInputFocused: Bool
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                
                // MARK: Summary Header
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            Text(summary.title)
                                .font(.title.bold())
                                .padding(.top)
                            
                            Text(summary.summary)
                                .font(.body)
                                .foregroundColor(.secondary)
                            
                            if let est = summary.estimatedReadingTimeMinutes {
                                Text("⏱ Estimated Reading Time: \(est) min")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            }
                            
                            Divider()
                            
                            // MARK: Topics Section
                            ForEach(summary.topics, id: \.title) { topic in
                                DisclosureGroup {
                                    VStack(alignment: .leading, spacing: 8) {
                                        Text(topic.overview)
                                            .font(.subheadline)
                                        
                                        if !topic.keyConcepts.isEmpty {
                                            Group {
                                                Text("📘 **Key Concepts:**")
                                                ForEach(topic.keyConcepts, id: \.self) { Text("• \($0)") }
                                            }
                                            .padding(.top, 4)
                                        }
                                        
                                        if !topic.examples.isEmpty {
                                            Group {
                                                Text("🧩 **Examples:**")
                                                ForEach(topic.examples, id: \.self) { Text("• \($0)") }
                                            }
                                            .padding(.top, 4)
                                        }
                                        
                                        if !topic.practiceProblems.isEmpty {
                                            Group {
                                                Text("🧠 **Practice Problems:**")
                                                ForEach(topic.practiceProblems, id: \.self) { Text("• \($0)") }
                                            }
                                            .padding(.top, 4)
                                        }
                                    }
                                    .padding(.vertical, 8)
                                } label: {
                                    Text(topic.title)
                                        .font(.headline)
                                }
                            }
                            
                            Divider()
                            Text("💬 Ask me anything below to clarify or learn more!")
                                .font(.footnote)
                                .foregroundColor(.gray)
                                .padding(.bottom, 6)
                            
                            // MARK: Chat Messages
                            ForEach(chatMessages) { msg in
                                ChatBubbleView(message: msg)
                            }
                            .id(chatMessages.last?.id)
                        }
                        .padding()
                    }
                    .onChange(of: chatMessages.count) { _ in
                        withAnimation { proxy.scrollTo(chatMessages.last?.id) }
                    }
                }
                
                // MARK: Input Field
                HStack(spacing: 8) {
                    TextField("Ask a question...", text: $userInput)
                        .padding(10)
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                        .focused($isInputFocused)
                        .submitLabel(.send)
                        .onSubmit { sendMessage() }
                    
                    Button(action: sendMessage) {
                        if isSending {
                            ProgressView()
                        } else {
                            Image(systemName: "paperplane.fill")
                                .foregroundColor(.white)
                                .padding(10)
                                .background(Color.green)
                                .cornerRadius(8)
                        }
                    }
                    .disabled(userInput.isEmpty || isSending)
                }
                .padding()
                .background(Color(.systemBackground))
            }
            .navigationBarTitleDisplayMode(.inline)
            .navigationTitle("AI Tutor")
        }
    }
    
    // MARK: - Send Message
    func sendMessage() {
        guard !userInput.isEmpty else { return }
        
        let userMsg = ChatBubble(role: .user, content: userInput)
        chatMessages.append(userMsg)
        let question = userInput
        userInput = ""
        isSending = true
        
        Task {
            do {
                let answer = try await askBot(question: question)
                let botMsg = ChatBubble(role: .assistant, content: answer)
                await MainActor.run {
                    chatMessages.append(botMsg)
                    isSending = false
                }
            } catch {
                let err = ChatBubble(role: .assistant, content: "⚠️ Error: \(error.localizedDescription)")
                await MainActor.run {
                    chatMessages.append(err)
                    isSending = false
                }
            }
        }
    }
    
    // MARK: - Ask Bot (OpenAI call)
    func askBot(question: String) async throws -> String {
        let apiKey = openai_key // Securely stored
        
        let messages = [
            ChatMessage(role: "system", content: "You are an expert teacher. The user will ask questions based on the following summary. Use examples and analogies to make it easy."),
            ChatMessage(role: "user", content: "Summary: \(summary.summary)"),
            ChatMessage(role: "user", content: question)
        ]
        
        let body = ChatRequest(model: "gpt-4o-mini", messages: messages, temperature: 0.6, max_tokens: 500)
        let data = try JSONEncoder().encode(body)
        
        var req = URLRequest(url: URL(string: "https://api.openai.com/v1/chat/completions")!)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        req.httpBody = data
        
        let (responseData, _) = try await URLSession.shared.data(for: req)
        let chatResp = try JSONDecoder().decode(ChatResponse.self, from: responseData)
        return chatResp.choices.first?.message.content ?? "No response from AI."
    }
}

// MARK: - ChatBubble Model

struct ChatBubble: Identifiable {
    enum Role { case user, assistant }
    let id = UUID()
    let role: Role
    let content: String
}

// MARK: - ChatBubbleView

struct ChatBubbleView: View {
    let message: ChatBubble
    
    var body: some View {
        HStack {
            if message.role == .assistant {
                Text(message.content)
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    .frame(maxWidth: UIScreen.main.bounds.width * 0.75, alignment: .leading)
                    .padding(.leading)
                Spacer()
            } else {
                Spacer()
                Text(message.content)
                    .foregroundColor(.white)
                    .padding()
                    .background(Color.green)
                    .cornerRadius(12)
                    .frame(maxWidth: UIScreen.main.bounds.width * 0.75, alignment: .trailing)
                    .padding(.trailing)
            }
        }
        .padding(.vertical, 2)
    }
}

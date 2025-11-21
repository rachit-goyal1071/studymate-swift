import SwiftUI
import PDFKit

struct ImportPDFView: View {
    @State private var showPicker: Bool = false
    @State private var pdfText: String = ""
    @State private var showAISheet = false
    @State private var pdfSummary: PdfSummaryOutput?
    @State private var isLoading = false
    
    var body: some View {
        VStack {
            VStack(spacing: 20) {
                VStack(spacing: 16) {
                    Text("Import PDF")
                        .font(.headline)
                        .fontWeight(.semibold)
                        .padding(.top, 12)

                    Button(action: {
                        self.showPicker.toggle()
                    }) {
                        Text("Select PDF")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.white)
                            .padding(.vertical, 12)
                            .padding(.horizontal, 24)
                            .background(
                                LinearGradient(
                                    gradient: Gradient(colors: [Color.blue.opacity(0.8), Color.purple.opacity(0.8)]),
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .cornerRadius(10)
                            .shadow(color: Color.black.opacity(0.2), radius: 4, x: 0, y: 3)
                    }
                    .sheet(isPresented: $showPicker) {
                        DocumentPicker { url in
                            Task {
                                await extractText(from: url)
                            }
                        }
                    }

                    Spacer().frame(height: 12)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(.systemBackground))
                        .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: 4)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                        )
                )
                .padding(.horizontal, 24)
            }

            
            ScrollView {
                Text(pdfText)
                    .padding()
            }
            if pdfText != "" {
                        TLButton(
                            title: isLoading ? "Generating..." : "Show Summary",
                            background: .green,
                            action: {
                                Task {
                                    isLoading = true
                                    do {
                                        let summary = try await getPdfSummary(text: pdfText)
                                        pdfSummary = summary
                                        showAISheet = true
                                    } catch {
                                        print("Error fetching summary: \(error.localizedDescription)")
                                    }
                                    isLoading = false
                                }
                            },
                            textColor: .white
                        )
                        .padding()
                        .disabled(isLoading)
                        .sheet(isPresented: $showAISheet) {
                            if let summary = pdfSummary {
                                AIBotView(summary: summary)
                            } else {
                                ProgressView("Preparing summary...")
                            }
                        }
                    }
        }
    }
    
    @MainActor
    func extractText(from url: URL) async {
        guard let doc = PDFDocument(url: url) else { return }

        var fullText = ""

        for i in 0..<doc.pageCount {
            guard let page = doc.page(at: i) else { continue }

            if let text = page.string?.trimmingCharacters(in: .whitespacesAndNewlines),
               !text.isEmpty {
                fullText += text + "\n"
            } else {
                let image = page.thumbnail(of: CGSize(width: 1200, height: 1600), for: .mediaBox)
                let ocr = await performOCR(on: image)
                fullText += ocr + "\n"
            }
        }

        pdfText = fullText.cleanedText()
    }

}

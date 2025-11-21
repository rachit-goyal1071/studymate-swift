import SwiftUI
import PDFKit

struct PDFViewerView: View {
    let pdfUrl: String
    @State private var showAISheet = false
    @State private var pdfSummary: PdfSummaryOutput?
    @State private var isLoading = false
    
    var body: some View {
        if let url = URL(string: pdfUrl) {
            ZStack{
                PDFKitView(url: url)
                    .navigationTitle("Preview")
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        
                        Button(action: {
                            Task {
                                isLoading = true
                                do {
                                    let summary = try await summarizePdfFromFirebaseUrl(pdfUrl)
                                    pdfSummary = summary
                                } catch {
                                    print("Error fetching summary: \(error.localizedDescription)")
                                }
                                isLoading = false
                            }
                        }) {
                            ZStack {
                                if isLoading {
                                    ProgressView()
                                        .progressViewStyle(
                                            CircularProgressViewStyle(tint: .white)
                                        )
                                } else {
                                    Image(systemName: "pencil")
                                        .font(.system(size: 24))
                                }
                            }
                            .frame(width: 55, height: 55) // fixed button size
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .clipShape(Circle())
                            .shadow(radius: 4)
                        }
                        .padding(.trailing, 20)
                        .padding(.bottom, 30)
                        .disabled(isLoading) // prevent tapping during loading
                        .sheet(item: $pdfSummary) { summary in
                            AIBotView(summary: summary)
                        }
                    }

                }
            }
            
        } else {
            Text("Invalid PDF URL")
                .foregroundColor(.red)
        }
    }
}

struct PDFKitView: UIViewRepresentable {
    let url: URL
    
    func makeUIView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.autoScales = true
        pdfView.displayMode = .singlePageContinuous
        pdfView.backgroundColor = .systemBackground
        
        // Add loader
        let spinner = UIActivityIndicatorView(style: .large)
        spinner.startAnimating()
        spinner.translatesAutoresizingMaskIntoConstraints = false
        
        pdfView.addSubview(spinner)
        
        // Center loader
        NSLayoutConstraint.activate([
            spinner.centerXAnchor.constraint(equalTo: pdfView.centerXAnchor),
            spinner.centerYAnchor.constraint(equalTo: pdfView.centerYAnchor)
        ])
        
        // Load PDF async
        loadPDFAsync(into: pdfView, spinner: spinner)
        
        return pdfView
    }
    
    func updateUIView(_ uiView: PDFView, context: Context) {}
    
    private func loadPDFAsync(into pdfView: PDFView, spinner: UIActivityIndicatorView) {
        URLSession.shared.dataTask(with: url) { data, response, error in
            guard let data = data,
                  let document = PDFDocument(data: data) else {
                print("PDF loading error:", error?.localizedDescription ?? "Unknown error")
                DispatchQueue.main.async {
                    spinner.stopAnimating()
                }
                return
            }
            
            DispatchQueue.main.async {
                spinner.stopAnimating()
                spinner.removeFromSuperview()
                pdfView.document = document
            }
        }.resume()
    }
}


import SwiftUI

struct PDFLibraryView: View {
    @StateObject private var viewModel = LibraryViewController()
    @State private var showPicker: Bool = false
    
    var body: some View {
        NavigationView {
            ZStack {
                //            NavigationView {
                List(viewModel.pdfs) { pdf in
                    NavigationLink(destination: PDFViewerView(pdfUrl: pdf.fileUrl)) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(pdf.fileName)
                                .font(.headline)
                            Text(pdf.createdAt.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                    }
                }
                .listStyle(.plain)
                .navigationTitle("My PDFs")
                .task {
                    await viewModel.fetchUserPDFs()
                }
                //            }
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Button(action: {
                            self.showPicker.toggle()
                        }) {
                            Image(systemName: "plus")
                                .font(.system(size: 24))
                                .padding()
                                .background(.blue)
                                .foregroundColor(.white)
                                .clipShape(.circle)
                                .shadow(radius: 4)
                        }
                        .padding(.trailing,20)
                        .padding(.bottom, 30)
                        .sheet(isPresented: $showPicker) {
                            DocumentPicker(onPick: {url in
                                Task {
                                    print("picking")
                                }
                                
                            }, onUploadComplete: {
                                Task {
                                    await viewModel.fetchUserPDFs()
                                }
                            })
                        }
                        
                    }
                }
            }
        }
        
    }
}

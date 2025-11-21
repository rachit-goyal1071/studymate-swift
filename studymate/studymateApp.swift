import SwiftUI
import FirebaseCore
import AWSCore

@main
struct studymateApp: App {
    init() {
        FirebaseApp.configure()
        let credentialsProvider = AWSStaticCredentialsProvider(
            accessKey: aws_access_key,
            secretKey: aws_secret
        )
        
        let configuration = AWSServiceConfiguration(
            region: .EUNorth1,
            credentialsProvider: credentialsProvider
        )
        
        AWSServiceManager.default().defaultServiceConfiguration = configuration
    }
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

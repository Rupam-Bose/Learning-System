//
//  BlogApp.swift
//  Learning_System
//

import SwiftUI
import FirebaseCore
import FirebaseAuth
import FirebaseFirestore

#if canImport(FirebaseAppCheck)
import FirebaseAppCheck
#endif

@main
struct BlogApp: App {
    @StateObject private var authViewModel = AuthViewModel()
    @StateObject private var firestoreManager = FirestoreManager()

    init() {
        #if DEBUG && canImport(FirebaseAppCheck)
        AppCheck.setAppCheckProviderFactory(AppCheckDebugProviderFactory())
        #endif

        FirebaseApp.configure()

        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-useEmulator") {
            Auth.auth().useEmulator(withHost: "localhost", port: 9099)
            Firestore.firestore().useEmulator(withHost: "localhost", port: 8080)
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(authViewModel)
                .environmentObject(firestoreManager)
        }
    }
}

private struct RootView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var firestoreManager: FirestoreManager

    var body: some View {
        Group {
            if authViewModel.isSignedIn {
                TabView {
                    MainFeedView()
                        .tabItem {
                            Label("Feed", systemImage: "doc.text")
                        }

                    NavigationStack {
                        ProfileAndRequestsView()
                    }
                    .tabItem {
                        Label("Profile", systemImage: "person")
                    }
                    .badge(firestoreManager.pendingIncomingRequestsCount)
                }
            } else {
                AuthView()
            }
        }
        .onAppear {
            authViewModel.startAuthStateListener()
            if let uid = authViewModel.currentUserId {
                firestoreManager.startListening(for: uid)
            }
        }
        .onChange(of: authViewModel.user?.uid) { newUid in
            if let uid = newUid {
                firestoreManager.startListening(for: uid)
            } else {
                firestoreManager.stopListening()
            }
        }
    }
}

struct RootView_Previews: PreviewProvider {
    static var previews: some View {
        RootView()
            .environmentObject(AuthViewModel.preview)
            .environmentObject(FirestoreManager.preview)
            .previewDisplayName("Signed In")

        RootView()
            .environmentObject(AuthViewModel())
            .environmentObject(FirestoreManager())
            .previewDisplayName("Signed Out")
    }
}


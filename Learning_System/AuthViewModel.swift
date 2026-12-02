//
//  AuthViewModel.swift
//  Learning_System
//

import SwiftUI
import FirebaseCore
import FirebaseAuth
import FirebaseFirestore

final class AuthViewModel: ObservableObject {
    @Published var user: User?
    @Published var isSignedIn: Bool = false
    @Published var userProfile: UserProfile?
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    static let minimumPasswordLength = 6

    private lazy var auth = Auth.auth()
    private lazy var db = Firestore.firestore()
    private var authStateHandle: AuthStateDidChangeListenerHandle?

    var currentUserId: String? { user?.uid ?? userProfile?.uid }
    var currentUserEmail: String { user?.email ?? userProfile?.email ?? "" }
    var currentDisplayName: String {
        userProfile?.displayName ?? user?.displayName ?? currentUserEmail
    }

    static var preview: AuthViewModel {
        let vm = AuthViewModel()
        vm.isSignedIn = true
        vm.userProfile = UserProfile(
            id: "preview-user-1",
            uid: "preview-user-1",
            email: "alice@example.com",
            displayName: "Alice"
        )
        return vm
    }

    deinit {
        if let handle = authStateHandle {
            auth.removeStateDidChangeListener(handle)
        }
    }

    func startAuthStateListener() {
        guard authStateHandle == nil, FirebaseApp.app() != nil else { return }

        authStateHandle = auth.addStateDidChangeListener { [weak self] _, firebaseUser in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.user = firebaseUser
                self.isSignedIn = (firebaseUser != nil)
                if let uid = firebaseUser?.uid {
                    self.fetchUserProfile(uid: uid)
                } else {
                    self.userProfile = nil
                }
            }
        }
    }

    func signUp(email: String, password: String, displayName: String) {
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !cleanName.isEmpty, !cleanEmail.isEmpty, password.count >= Self.minimumPasswordLength else {
            errorMessage = "Enter a name, valid email, and password (\(Self.minimumPasswordLength)+ chars)."
            return
        }

        isLoading = true
        errorMessage = nil

        auth.createUser(withEmail: cleanEmail, password: password) { [weak self] result, error in
            DispatchQueue.main.async {
                guard let self = self else { return }
                if let error = error {
                    self.isLoading = false
                    self.errorMessage = error.localizedDescription
                    return
                }
                guard let firebaseUser = result?.user else {
                    self.isLoading = false
                    return
                }

                self.user = firebaseUser
                self.isSignedIn = true

                let profile = UserProfile(uid: firebaseUser.uid, email: cleanEmail, displayName: cleanName)
                do {
                    try self.db.collection(FirestoreCollections.users)
                        .document(firebaseUser.uid)
                        .setData(from: profile) { err in
                            DispatchQueue.main.async {
                                self.isLoading = false
                                if let err = err {
                                    self.errorMessage = err.localizedDescription
                                } else {
                                    self.userProfile = profile
                                }
                            }
                        }
                } catch {
                    self.isLoading = false
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }

    func signIn(email: String, password: String) {
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanEmail.isEmpty, !password.isEmpty else {
            errorMessage = "Enter both email and password."
            return
        }

        isLoading = true
        errorMessage = nil

        auth.signIn(withEmail: cleanEmail, password: password) { [weak self] result, error in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.isLoading = false
                if let error = error {
                    self.errorMessage = error.localizedDescription
                    return
                }
                if let firebaseUser = result?.user {
                    self.user = firebaseUser
                    self.isSignedIn = true
                    self.fetchUserProfile(uid: firebaseUser.uid)
                }
            }
        }
    }

    func signOut() {
        do {
            try auth.signOut()
            user = nil
            userProfile = nil
            isSignedIn = false
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func fetchUserProfile(uid: String) {
        guard FirebaseApp.app() != nil else { return }

        db.collection(FirestoreCollections.users).document(uid).getDocument { [weak self] snapshot, _ in
            DispatchQueue.main.async {
                guard let self = self else { return }
                if let profile = try? snapshot?.data(as: UserProfile.self) {
                    self.userProfile = profile
                }
            }
        }
    }
}

//
//  AddBlogView.swift
//  Learning_System
//

import SwiftUI

struct AddBlogView: View {
    @ObservedObject var firestoreManager: FirestoreManager
    @ObservedObject var authViewModel: AuthViewModel
    @Binding var isPresented: Bool

    @State private var title = ""
    @State private var content = ""
    @State private var isSubmitting = false

    private var canPublish: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !isSubmitting
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Title") {
                    TextField("Blog title", text: $title)
                }

                Section("Content") {
                    TextEditor(text: $content)
                        .frame(minHeight: 160)
                }
            }
            .navigationTitle("New Blog")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { isPresented = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Publish") { publish() }
                        .disabled(!canPublish)
                }
            }
        }
    }

    private func publish() {
        guard let authorId = authViewModel.currentUserId else { return }
        isSubmitting = true

        firestoreManager.addBlog(
            title: title,
            content: content,
            authorId: authorId,
            authorEmail: authViewModel.currentUserEmail
        ) { success in
            isSubmitting = false
            if success { isPresented = false }
        }
    }
}

struct AddBlogView_Previews: PreviewProvider {
    static var previews: some View {
        AddBlogView(
            firestoreManager: FirestoreManager.preview,
            authViewModel: AuthViewModel.preview,
            isPresented: .constant(true)
        )
    }
}

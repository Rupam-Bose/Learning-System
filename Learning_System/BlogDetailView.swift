//
//  BlogDetailView.swift
//  Learning_System
//

import SwiftUI

struct BlogDetailView: View {
    let blog: Blog

    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var firestoreManager: FirestoreManager
    @Environment(\.dismiss) private var dismiss

    private var liveBlog: Blog {
        firestoreManager.blogs.first(where: { $0.id == blog.id }) ?? blog
    }

    private var userId: String? { authViewModel.currentUserId }
    private var isAuthor: Bool { liveBlog.isOwned(by: userId) }
    private var canRead: Bool { liveBlog.canRead(userId: userId) }
    private var existingRequest: ReadRequest? {
        firestoreManager.existingRequest(for: liveBlog.id, requesterId: userId)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(liveBlog.title)
                    .font(.title2)
                    .bold()

                Text("By \(liveBlog.authorEmail)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Divider()

                if canRead {
                    Text(liveBlog.content)
                        .font(.body)
                } else {
                    Text(liveBlog.previewExcerpt)
                        .font(.body)
                        .foregroundColor(.secondary)

                    Text("Full content is locked. Request permission from the author to read.")
                        .font(.footnote)
                        .foregroundColor(.orange)

                    if let request = existingRequest {
                        Text("Request status: \(request.status.capitalized)")
                            .font(.subheadline)
                            .bold()
                            .foregroundColor(request.isRejected ? .red : .orange)
                    } else {
                        Button("Request to Read") {
                            guard let requesterId = userId else { return }
                            firestoreManager.requestToRead(
                                blog: liveBlog,
                                requesterId: requesterId,
                                requesterEmail: authViewModel.currentUserEmail
                            )
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
            }
            .padding()
        }
        .navigationTitle("Article")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if isAuthor {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(role: .destructive) {
                        firestoreManager.deleteBlog(liveBlog, currentUserId: userId)
                        dismiss()
                    } label: {
                        Image(systemName: "trash")
                    }
                }
            }
        }
    }
}

struct BlogDetailView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationStack {
            BlogDetailView(blog: FirestoreManager.preview.blogs[0])
                .environmentObject(AuthViewModel.preview)
                .environmentObject(FirestoreManager.preview)
        }
        .previewDisplayName("Full Access (Author)")

        NavigationStack {
            BlogDetailView(blog: FirestoreManager.preview.blogs[2])
                .environmentObject(AuthViewModel.preview)
                .environmentObject(FirestoreManager.preview)
        }
        .previewDisplayName("Locked Preview")
    }
}

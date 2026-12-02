//
//  ProfileAndRequestsView.swift
//  Learning_System
//

import SwiftUI

struct ProfileAndRequestsView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @EnvironmentObject var firestoreManager: FirestoreManager

    private var myBlogs: [Blog] {
        firestoreManager.blogsAuthored(by: authViewModel.currentUserId)
    }

    var body: some View {
        List {
            Section("Profile") {
                Text(authViewModel.currentDisplayName)
                    .font(.headline)
                Text(authViewModel.currentUserEmail)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            Section("Read Requests (\(firestoreManager.pendingIncomingRequestsCount) pending)") {
                NavigationLink("All Requests") {
                    PendingRequestsView()
                }

                ForEach(firestoreManager.pendingIncomingRequests) { request in
                    RequestRow(
                        request: request,
                        onApprove: { firestoreManager.approveReadRequest(request) },
                        onReject: { firestoreManager.rejectReadRequest(request) }
                    )
                }
            }

            Section("My Blogs (\(myBlogs.count))") {
                if myBlogs.isEmpty {
                    Text("No published blogs yet.")
                        .foregroundColor(.secondary)
                } else {
                    ForEach(myBlogs) { blog in
                        NavigationLink(value: blog) {
                            Text(blog.title)
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                firestoreManager.deleteBlog(blog, currentUserId: authViewModel.currentUserId)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
            }

            Section {
                Button("Sign Out", role: .destructive) {
                    firestoreManager.stopListening()
                    authViewModel.signOut()
                }
            }
        }
        .navigationTitle("Profile")
        .navigationDestination(for: Blog.self) { blog in
            BlogDetailView(blog: blog)
        }
    }
}

struct PendingRequestsView: View {
    @EnvironmentObject var firestoreManager: FirestoreManager

    var body: some View {
        List(firestoreManager.incomingReadRequests) { request in
            RequestRow(
                request: request,
                onApprove: { firestoreManager.approveReadRequest(request) },
                onReject: { firestoreManager.rejectReadRequest(request) }
            )
        }
        .navigationTitle("Requests")
    }
}

private struct RequestRow: View {
    let request: ReadRequest
    let onApprove: () -> Void
    let onReject: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(request.blogTitle)
                .font(.headline)
            Text("\(request.requesterEmail) • \(request.status.capitalized)")
                .font(.caption)
                .foregroundColor(.secondary)

            if request.isPending {
                HStack {
                    Button("Permit / Approve", action: onApprove)
                        .buttonStyle(.borderedProminent)
                        .tint(.green)

                    Button("Decline", role: .destructive, action: onReject)
                        .buttonStyle(.bordered)
                }
                .font(.caption)
            }
        }
        .padding(.vertical, 2)
    }
}

struct ProfileAndRequestsView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationStack {
            ProfileAndRequestsView()
                .environmentObject(AuthViewModel.preview)
                .environmentObject(FirestoreManager.preview)
        }
        .previewDisplayName("Profile & Requests")

        NavigationStack {
            PendingRequestsView()
                .environmentObject(FirestoreManager.preview)
        }
        .previewDisplayName("All Requests")
    }
}

import Foundation

/// A single dictated/processed result captured for the in-memory clipboard history.
/// Intentionally not `Codable`: the history lives only in RAM and is never written to
/// disk, consistent with the app's sensitive-clipboard handling.
struct ClipboardHistoryItem: Identifiable, Equatable {
    let id = UUID()
    let text: String
    let workflowType: WorkflowType
    let createdAt: Date
}

import Foundation

/// Live-probed macOS `Gemini.app` Accessibility anchors and multi-bubble isolation helpers
/// for the persistent single-stream `Your Gemini` / `智能体` personal Agent view.
enum YourGeminiAgent {
  static let taskPillAnchorID = "your_gemini_current_task_pill_accessibility"
  static let presenceSparkAnchorID = "your_gemini_presence_spark"
  static let reactionThumbsUpID = "your_gemini_reply_reaction_thumbs_up"
  static let reactionThumbsDownID = "your_gemini_reply_reaction_thumbs_down"

  static let agentAnchorIDs: Set<String> = [
    taskPillAnchorID,
    presenceSparkAnchorID,
  ]

  static let reactionIDs: Set<String> = [
    reactionThumbsUpID,
    reactionThumbsDownID,
  ]

  /// Quiet grace period after text stabilizes + reaction buttons appear so consecutive
  /// multi-bubble replies (e.g. main summary + follow-up question bubble) merge cleanly.
  static let multiBubbleQuietGraceSeconds: TimeInterval = 3.5

  private static let exactNoiseStrings: Set<String> = [
    "答得好",
    "答得不好",
    "打开 Gemini 正在处理的内容。",
    "打开 Gemini 正在处理的内容",
    "good response",
    "bad response",
  ]

  private static let timestampPatterns: [String] = [
    #"^(今天|昨天|前天)\s*(上午|下午|凌晨|中午|晚上)?\s*\d{1,2}:\d{2}$"#,
    #"^\d{1,2}月\d{1,2}日\s*(上午|下午|凌晨|中午|晚上)?\s*\d{1,2}:\d{2}$"#,
    #"^\d{4}年\d{1,2}月\d{1,2}日\s*(上午|下午|凌晨|中午|晚上)?\s*\d{1,2}:\d{2}$"#,
    #"^(上午|下午|凌晨|中午|晚上)?\s*\d{1,2}:\d{2}(\s*(AM|PM|am|pm))?$"#,
    #"^(today|yesterday)\s+(at\s+)?\d{1,2}:\d{2}(\s*(am|pm))?$"#,
    #"^(jan|feb|mar|apr|may|jun|jul|aug|sep|sept|oct|nov|dec)[a-z]*\s+\d{1,2}(,\s*\d{4})?\s+(at\s+)?\d{1,2}:\d{2}(\s*(am|pm))?$"#,
  ]

  // MARK: - Live-Probed AX Matchers

  /// Matches the sidebar button that opens the persistent `Your Gemini` / `智能体` view (`⇧⌘X`).
  static func isAgentSidebarButton(id: String, description: String, help: String) -> Bool {
    _ = id
    let trimmedDesc = description.trimmingCharacters(in: .whitespacesAndNewlines)
    if trimmedDesc == "智能体" || trimmedDesc.lowercased() == "agent" {
      return true
    }
    if help.contains("⇧⌘X") || help.lowercased().contains("shift+cmd+x") {
      return true
    }
    return false
  }

  /// Matches active-screen anchors proving the `Your Gemini` / `智能体` view is mounted.
  static func isYourGeminiAgentAnchor(id: String) -> Bool {
    agentAnchorIDs.contains(id.trimmingCharacters(in: .whitespacesAndNewlines))
  }

  /// Matches thumbs-up / thumbs-down reply reaction controls inside the `Your Gemini` stream.
  static func isYourGeminiReactionID(_ id: String) -> Bool {
    reactionIDs.contains(id.trimmingCharacters(in: .whitespacesAndNewlines))
  }

  // MARK: - Multi-Bubble Isolation & Merge

  /// Returns true when a scraped text node is UI reaction chrome, status boilerplate, or a pure timestamp.
  static func isNoiseBubbleText(_ raw: String) -> Bool {
    let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return true }

    if exactNoiseStrings.contains(trimmed) || exactNoiseStrings.contains(trimmed.lowercased()) {
      return true
    }

    for pattern in timestampPatterns {
      if let range = trimmed.range(
        of: pattern,
        options: [.regularExpression, .caseInsensitive]
      ),
        range.lowerBound == trimmed.startIndex && range.upperBound == trimmed.endIndex
      {
        return true
      }
    }
    return false
  }

  /// Isolates strictly the newly appended assistant reply bubbles after `sentPrompt`
  /// in the persistent single-stream `Your Gemini` scroll area.
  ///
  /// Handles both append-only snapshots and virtualized scroll areas where older top bubbles
  /// drop out of `currentTexts`, while stripping reaction chrome, pure timestamps, and the
  /// echoed `sentPrompt` bubble.
  static func extractNewAgentBubbles(
    baselineTexts: [String],
    currentTexts: [String],
    sentPrompt: String
  ) -> [String] {
    let base = baselineTexts
      .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
      .filter { !isNoiseBubbleText($0) }
    let current = currentTexts
      .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
      .filter { !isNoiseBubbleText($0) }

    guard !current.isEmpty else { return [] }

    let normalizedPrompt = collapseWhitespace(sentPrompt)
    let candidateSlice: ArraySlice<String>

    if base.isEmpty {
      candidateSlice = current[...]
    } else if current.starts(with: base) {
      candidateSlice = current.dropFirst(base.count)
    } else if let overlapLen = longestTailPrefixOverlap(baseline: base, current: current) {
      candidateSlice = current.dropFirst(overlapLen)
    } else if !normalizedPrompt.isEmpty,
      let promptIdx = current.lastIndex(where: { collapseWhitespace($0) == normalizedPrompt })
    {
      candidateSlice = current.suffix(from: current.index(after: promptIdx))
    } else {
      // Fallback: advance past the longest matching prefix to avoid re-emitting old bubbles.
      var prefixMatches = 0
      let limit = min(base.count, current.count)
      while prefixMatches < limit && base[prefixMatches] == current[prefixMatches] {
        prefixMatches += 1
      }
      candidateSlice = current.dropFirst(prefixMatches)
    }

    var result: [String] = []
    var skippedEchoedPrompt = false
    for bubble in candidateSlice {
      if !skippedEchoedPrompt && !normalizedPrompt.isEmpty
        && collapseWhitespace(bubble) == normalizedPrompt
      {
        skippedEchoedPrompt = true
        continue
      }
      result.append(bubble)
    }
    return result
  }

  /// Merges consecutive non-noise assistant bubbles with blank-line separation (`\n\n`).
  static func mergeAgentBubbles(_ bubbles: [String]) -> String {
    bubbles
      .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
      .filter { !isNoiseBubbleText($0) }
      .joined(separator: "\n\n")
  }

  private static func longestTailPrefixOverlap(baseline: [String], current: [String]) -> Int? {
    let maxK = min(baseline.count, current.count)
    guard maxK > 0 else { return nil }
    for k in stride(from: maxK, through: 1, by: -1) {
      if baseline.suffix(k).elementsEqual(current.prefix(k)) {
        return k
      }
    }
    return nil
  }

  private static func collapseWhitespace(_ raw: String) -> String {
    raw
      .split(whereSeparator: { $0.isWhitespace })
      .joined(separator: " ")
      .trimmingCharacters(in: .whitespacesAndNewlines)
  }
}

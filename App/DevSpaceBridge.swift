import Foundation

// MARK: - DevSpace Snapshot & Config Reader

struct DevSpaceSnapshot: Equatable, Sendable {
  let enabled: Bool
  let configPath: String
  let allowedRoots: [String]

  init(enabled: Bool, configPath: String, allowedRoots: [String]) {
    self.enabled = enabled
    self.configPath = configPath
    self.allowedRoots = allowedRoots
  }
}

enum DevSpaceConfig {
  static let envConfigPathKey = "DEVSPACE_CONFIG_PATH"

  static func configPath(
    environment: [String: String] = ProcessInfo.processInfo.environment
  ) -> String {
    if let override = environment[envConfigPathKey]?
      .trimmingCharacters(in: .whitespacesAndNewlines),
      !override.isEmpty
    {
      return normalizePath(override)
    }
    return normalizePath("~/.devspace/config.jsonc")
  }

  /// Strips JSONC comments (`// ...` and `/* ... */`) and trailing commas before `}` or `]`
  /// while preserving string literals containing `//`, `/*`, `*/`, or commas verbatim.
  static func stripJSONC(_ raw: String) -> String {
    let chars = Array(raw.unicodeScalars)
    let count = chars.count
    var withoutComments = String.UnicodeScalarView()
    withoutComments.reserveCapacity(count)

    var i = 0
    var inString = false
    var escaped = false
    var inLineComment = false
    var inBlockComment = false

    while i < count {
      let c = chars[i]
      if inLineComment {
        if c == "\n" || c == "\r" {
          inLineComment = false
          withoutComments.append(c)
        }
        i += 1
        continue
      }
      if inBlockComment {
        if c == "*" && i + 1 < count && chars[i + 1] == "/" {
          inBlockComment = false
          i += 2
        } else {
          if c == "\n" || c == "\r" {
            withoutComments.append(c)
          }
          i += 1
        }
        continue
      }
      if inString {
        withoutComments.append(c)
        if escaped {
          escaped = false
        } else if c == "\\" {
          escaped = true
        } else if c == "\"" {
          inString = false
        }
        i += 1
        continue
      }
      if c == "\"" {
        inString = true
        withoutComments.append(c)
        i += 1
        continue
      }
      if c == "/" && i + 1 < count {
        let next = chars[i + 1]
        if next == "/" {
          inLineComment = true
          i += 2
          continue
        }
        if next == "*" {
          inBlockComment = true
          i += 2
          continue
        }
      }
      withoutComments.append(c)
      i += 1
    }

    return stripTrailingCommas(String(withoutComments))
  }

  private static func stripTrailingCommas(_ input: String) -> String {
    let chars = Array(input.unicodeScalars)
    let count = chars.count
    var out = String.UnicodeScalarView()
    out.reserveCapacity(count)

    var i = 0
    var inString = false
    var escaped = false

    while i < count {
      let c = chars[i]
      if inString {
        out.append(c)
        if escaped {
          escaped = false
        } else if c == "\\" {
          escaped = true
        } else if c == "\"" {
          inString = false
        }
        i += 1
        continue
      }
      if c == "\"" {
        inString = true
        out.append(c)
        i += 1
        continue
      }
      if c == "," {
        var j = i + 1
        while j < count && isJSONWhitespace(chars[j]) {
          j += 1
        }
        if j < count && (chars[j] == "}" || chars[j] == "]") {
          i += 1
          continue
        }
      }
      out.append(c)
      i += 1
    }

    return String(out)
  }

  private static func isJSONWhitespace(_ s: UnicodeScalar) -> Bool {
    s == " " || s == "\t" || s == "\n" || s == "\r"
  }

  static func parseAllowedRoots(fromJSONC raw: String) -> [String] {
    let cleaned = stripJSONC(raw)
    guard let data = cleaned.data(using: .utf8),
      let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
      let workspaces = obj["workspaces"] as? [String: Any],
      let rawRoots = workspaces["allowedRoots"] as? [Any]
    else {
      return []
    }

    var seen = Set<String>()
    var roots: [String] = []
    for item in rawRoots {
      guard let rawStr = item as? String else { continue }
      let trimmed = rawStr.trimmingCharacters(in: .whitespacesAndNewlines)
      guard !trimmed.isEmpty, !trimmed.contains("\0") else { continue }
      let expanded = (trimmed as NSString).expandingTildeInPath
      guard expanded.hasPrefix("/") else { continue }
      let normalized = normalizePath(expanded)
      if seen.insert(normalized).inserted {
        roots.append(normalized)
      }
    }
    return roots
  }

  static func normalizePath(_ raw: String) -> String {
    let expanded = (raw as NSString).expandingTildeInPath
    let standardized = URL(fileURLWithPath: expanded).standardizedFileURL.path
    if standardized.count > 1 && standardized.hasSuffix("/") {
      return String(standardized.dropLast())
    }
    return standardized
  }
}

enum DevSpaceBridge {
  static func load(
    environment: [String: String] = ProcessInfo.processInfo.environment
  ) -> DevSpaceSnapshot {
    let path = DevSpaceConfig.configPath(environment: environment)
    guard let content = try? String(contentsOfFile: path, encoding: .utf8) else {
      return DevSpaceSnapshot(enabled: false, configPath: path, allowedRoots: [])
    }
    let roots = DevSpaceConfig.parseAllowedRoots(fromJSONC: content)
    return DevSpaceSnapshot(enabled: !roots.isEmpty, configPath: path, allowedRoots: roots)
  }

  /// Finds the most specific (longest) DevSpace allowedRoot covering `rawProject`
  /// using strict path-component boundaries (e.g. `/Volumes/Workspace2` does NOT match `/Volumes/Workspace`).
  static func matchingRoot(
    for rawProject: String,
    allowedRoots: [String]
  ) -> (project: String, root: String)? {
    let trimmed = rawProject.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty, !trimmed.contains("\0") else { return nil }
    let expanded = (trimmed as NSString).expandingTildeInPath
    guard expanded.hasPrefix("/") else { return nil }

    let canonicalProject = canonicalBoundaryPath(expanded)
    var bestMatch: (canonicalRoot: String, originalRoot: String)?

    for root in allowedRoots {
      let rootTrimmed = root.trimmingCharacters(in: .whitespacesAndNewlines)
      guard !rootTrimmed.isEmpty, !rootTrimmed.contains("\0") else { continue }
      let rootExpanded = (rootTrimmed as NSString).expandingTildeInPath
      guard rootExpanded.hasPrefix("/") else { continue }

      let canonicalRoot = canonicalBoundaryPath(rootExpanded)
      let matches: Bool
      if canonicalRoot == "/" {
        matches = true
      } else {
        matches = canonicalProject == canonicalRoot
          || canonicalProject.hasPrefix(canonicalRoot + "/")
      }

      if matches {
        if let current = bestMatch {
          if canonicalRoot.count > current.canonicalRoot.count {
            bestMatch = (canonicalRoot, DevSpaceConfig.normalizePath(rootExpanded))
          }
        } else {
          bestMatch = (canonicalRoot, DevSpaceConfig.normalizePath(rootExpanded))
        }
      }
    }

    guard let best = bestMatch else { return nil }
    return (project: canonicalProject, root: best.originalRoot)
  }

  static func devSpaceChatPrompt(
    userPrompt: String,
    project: String,
    matchedRoot: String,
    language: String = "zh"
  ) -> String {
    let isChinese = language.trimmingCharacters(in: .whitespacesAndNewlines)
      .lowercased()
      .hasPrefix("zh")

    let preamble: String
    if isChinese {
      preamble = """
        [DevSpace 工作区上下文]
        - 目标本地工作区：`\(project)`（位于 DevSpace allowedRoot `\(matchedRoot)` 下）
        - 请直接通过 DevSpace 工具访问并操作该目录（例如 `open_workspace("\(project)")`、读取/编辑文件、执行命令、使用 worktree），不要要求挂载本地文件夹附件。
        - 反递归护栏：严禁通过 DevSpace 或 shell 反向调用 `gemini_worker`（`submit` / `gemini_chat` / `gemini_task` / `followup` / `generate_image` / `generate_video`）。
        """
    } else {
      preamble = """
        [DevSpace Workspace Context]
        - Target local workspace: `\(project)` (covered by DevSpace allowedRoot `\(matchedRoot)`)
        - Use DevSpace tools directly (e.g., `open_workspace("\(project)")`, file read/edit, commands, worktrees) instead of asking for a local folder attachment.
        - Anti-recursion guardrail: Do NOT call `gemini_worker` (`submit`, `gemini_chat`, `gemini_task`, `followup`, `generate_image`, `generate_video`) back through DevSpace or shell.
        """
    }
    return "\(preamble)\n\n\(userPrompt)"
  }

  private static func canonicalBoundaryPath(_ expandedAbsolutePath: String) -> String {
    let resolved = URL(fileURLWithPath: expandedAbsolutePath)
      .standardizedFileURL
      .resolvingSymlinksInPath()
      .standardizedFileURL
      .path
    if resolved.count > 1 && resolved.hasSuffix("/") {
      return String(resolved.dropLast())
    }
    return resolved
  }
}

// MARK: - Anti-Recursion Guard

enum GeminiWorkerGuard {
  static let envKey = "GEMINI_WORKER_SUBAGENT"
  private static let truthyValues: Set<String> = ["1", "true", "yes", "on"]

  static func isRecursionGuardActive(
    environment: [String: String] = ProcessInfo.processInfo.environment
  ) -> Bool {
    guard let raw = environment[envKey]?
      .trimmingCharacters(in: .whitespacesAndNewlines)
      .lowercased(),
      !raw.isEmpty
    else {
      return false
    }
    return truthyValues.contains(raw)
  }

  static func assertNotRecursiveDispatch(
    environment: [String: String] = ProcessInfo.processInfo.environment
  ) throws {
    if isRecursionGuardActive(environment: environment) {
      throw Problem(
        "recursion_blocked: Refusing to dispatch back to gemini_worker while GEMINI_WORKER_SUBAGENT=1 is set (anti-recursion guard). Complete the task locally or use read-only query tools."
      )
    }
  }
}

// MARK: - Card Skin Registry

enum GeminiWorkerCardSkin {
  static let defaultSkin = "studio"
  static let validSkins: [String] = ["studio", "kimi", "rail", "terminal"]
  private static let validSkinSet: Set<String> = Set(validSkins)

  static func normalize(_ raw: String?) -> String {
    guard let cleaned = raw?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
      validSkinSet.contains(cleaned)
    else {
      return defaultSkin
    }
    return cleaned
  }
}

import Foundation

enum DiffSegment: Equatable {
    case unchanged(String)
    case added(String)
    case removed(String)
}

enum TextDiff {
    static func compute(old: String, new: String) -> [DiffSegment] {
        let oldWords = tokenize(old)
        let newWords = tokenize(new)
        let lcs = longestCommonSubsequence(oldWords, newWords)
        var segments: [DiffSegment] = []
        var oi = 0, ni = 0, li = 0

        while oi < oldWords.count || ni < newWords.count {
            if li < lcs.count {
                var removedBuf = ""
                while oi < oldWords.count && oldWords[oi] != lcs[li] {
                    removedBuf += oldWords[oi]
                    oi += 1
                }
                if !removedBuf.isEmpty {
                    segments.append(.removed(removedBuf))
                }

                var addedBuf = ""
                while ni < newWords.count && newWords[ni] != lcs[li] {
                    addedBuf += newWords[ni]
                    ni += 1
                }
                if !addedBuf.isEmpty {
                    segments.append(.added(addedBuf))
                }

                segments.append(.unchanged(lcs[li]))
                oi += 1
                ni += 1
                li += 1
            } else {
                var removedBuf = ""
                while oi < oldWords.count {
                    removedBuf += oldWords[oi]
                    oi += 1
                }
                if !removedBuf.isEmpty {
                    segments.append(.removed(removedBuf))
                }

                var addedBuf = ""
                while ni < newWords.count {
                    addedBuf += newWords[ni]
                    ni += 1
                }
                if !addedBuf.isEmpty {
                    segments.append(.added(addedBuf))
                }
            }
        }

        return segments
    }

    private static func tokenize(_ text: String) -> [String] {
        var tokens: [String] = []
        var current = ""
        for char in text {
            if char == " " {
                current.append(char)
                tokens.append(current)
                current = ""
            } else {
                current.append(char)
            }
        }
        if !current.isEmpty {
            tokens.append(current)
        }
        return tokens
    }

    private static func longestCommonSubsequence(_ a: [String], _ b: [String]) -> [String] {
        let m = a.count, n = b.count
        var dp = Array(repeating: Array(repeating: 0, count: n + 1), count: m + 1)
        for i in 1...max(m, 1) {
            for j in 1...max(n, 1) {
                if i <= m && j <= n && a[i - 1] == b[j - 1] {
                    dp[i][j] = dp[i - 1][j - 1] + 1
                } else if i <= m && j <= n {
                    dp[i][j] = max(dp[i - 1][j], dp[i][j - 1])
                }
            }
        }
        var result: [String] = []
        var i = m, j = n
        while i > 0 && j > 0 {
            if a[i - 1] == b[j - 1] {
                result.append(a[i - 1])
                i -= 1
                j -= 1
            } else if dp[i - 1][j] > dp[i][j - 1] {
                i -= 1
            } else {
                j -= 1
            }
        }
        return result.reversed()
    }
}

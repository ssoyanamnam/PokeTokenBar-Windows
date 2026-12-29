#if os(Windows)
import XCTest
@testable import PokeTokenBar

final class WindowsWebPopupTests: XCTestCase {
    func testDexDateUsesLocalDay() {
        let d = Date(timeIntervalSince1970: 1_798_385_400)   // 2026-12-27 15:30 UTC = 12-28 00:30 KST
        XCTAssertEqual(WindowsWebState.dateText(d, zone: TimeZone(secondsFromGMT: 9 * 3600)!), "2026.12.28")
        XCTAssertEqual(WindowsWebState.dateText(nil, zone: .current), "")
    }

    func testItemIconFilesMatchSpriteCacheNames() {
        func card(_ icon: String?, _ emoji: String) -> ShopCardEntry {
            ShopCardEntry(icon: icon, emoji: emoji, name: "", desc: "", priceText: "", ownedText: "", button: "", enabled: true, action: 0)
        }
        XCTAssertEqual(WindowsWebState.iconFile(card("rare-candy", "🍬")), "item-rare-candy.png")
        XCTAssertEqual(WindowsWebState.iconFile(card("egg", "🥚")), "egg.png")
        XCTAssertEqual(WindowsWebState.iconFile(card(nil, "🌿")), "noto-emoji_u1f33f.png")
    }

    func testLimitShowsWhatIsLeft() {
        let reset = Date(timeIntervalSince1970: 1_798_385_400)
        XCTAssertEqual(WindowsWebState.limit(used: 28, reset: reset), .init(left: 72, reset: 1_798_385_400))
        XCTAssertEqual(WindowsWebState.limit(used: 104, reset: nil), .init(left: 0, reset: nil))
        XCTAssertNil(WindowsWebState.limit(used: nil, reset: reset))
    }

    func testSavedLimitsDropFinishedWindows() {
        let now = Date(timeIntervalSince1970: 1_000_000)
        let s = SavedLimits(h5: 28, h5Reset: now.addingTimeInterval(-1), d7: 52, d7Reset: now.addingTimeInterval(60))
        XCTAssertEqual(s.dropping(expiredAt: now), SavedLimits(h5: nil, h5Reset: nil, d7: 52, d7Reset: s.d7Reset))
    }

    func testNoteResetTimeAndMarkup() {
        let kst = TimeZone(secondsFromGMT: 9 * 3600)!
        let now = Date(timeIntervalSince1970: 1_798_385_400)   // 2026-12-28 (Mon) 00:30 KST
        XCTAssertEqual(WindowsObsidianExport.resetText(1_798_385_400 + 3600, now: now, zone: kst, lang: "ko"), "01:30 초기화")
        XCTAssertEqual(WindowsObsidianExport.resetText(1_798_385_400 + 2 * 86400, now: now, zone: kst, lang: "ko"), "수 00:30 초기화")
        XCTAssertEqual(WindowsObsidianExport.resetText(1_798_385_399, now: now, zone: kst, lang: "ko"), "")
        var u = UsageSnapshot(); u.claudeUsed = true; u.claude5h = 33
        let s = WindowsWebState(disp: CompanionDisplay(), usage: u, update: nil, updating: false, dexTotal: nil, next: "", stageFallback: "")
        let html = WindowsObsidianExport.card(s, spriteData: nil, now: now, zone: kst)
        XCTAssertTrue(html.contains(">67%<"))
        XCTAssertFalse(html.dropLast().contains("\n"), "a line break could end the HTML block in Markdown")
        XCTAssertEqual(html.components(separatedBy: "<div").count, html.components(separatedBy: "</div>").count)
    }

    func testMeadowFollowsOfficeHours() {
        let kst = TimeZone(secondsFromGMT: 9 * 3600)!
        var cal = Calendar(identifier: .gregorian); cal.timeZone = kst
        func look(_ day: Int, _ h: Int, _ m: Int) -> Int {   // 2026-12-28 is a Monday
            WindowsObsidianExport.sceneLook(cal.date(from: DateComponents(year: 2026, month: 12, day: day, hour: h, minute: m))!, kst)
        }
        for d in [21, 22, 24] {
            XCTAssertEqual([look(d, 5, 59), look(d, 6, 0), look(d, 14, 59), look(d, 15, 0), look(d, 17, 0), look(d, 17, 59), look(d, 18, 0)], [3, 0, 0, 1, 2, 2, 3])
        }
        for d in [23, 25] {
            XCTAssertEqual([look(d, 0, 0), look(d, 13, 59), look(d, 14, 0), look(d, 16, 0), look(d, 16, 59), look(d, 17, 0)], [3, 0, 1, 2, 2, 3])
        }
    }

    func testReleaseParsingAndDailySnooze() throws {
        func json(_ tag: String, _ url: String) -> Data {
            Data("""
            {"tag_name":"\(tag)","html_url":"https://github.com/ssoya-nomnom/PokeTokenBar-Windows/releases/tag/x","body":"## 새 기능\\r\\n\\r\\n- **도감** 스킨 `3종`\\n- 둘째 줄",
             "assets":[{"name":"notes.txt"},{"name":"PokeTokenBar-Setup-1.0.5.exe","digest":"sha256:ABCD","browser_download_url":"\(url)"}]}
            """.utf8)
        }
        let good = "https://github.com/ssoya-nomnom/PokeTokenBar-Windows/releases/download/v1.0.5/PokeTokenBar-Setup-1.0.5.exe"
        let u = try XCTUnwrap(WindowsUpdate.parse(json("v1.0.5", good)))
        XCTAssertEqual([u.version, u.notes, u.setup, u.sha256], ["1.0.5", "도감 스킨 3종", good, "abcd"])
        XCTAssertNil(WindowsUpdate.parse(json("v1.0.5", "https://evil.example/x.exe"))?.setup)
        XCTAssertNil(WindowsUpdate.parse(json("v1/../../x", good)))
        XCTAssertEqual(WindowsUpdate.sha256(Data("abc".utf8)), "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
        let now = Date()
        XCTAssertEqual(WindowsUpdate.dayKey("1.0.5", now: now), WindowsUpdate.dayKey("1.0.5", now: now))
        XCTAssertNotEqual(WindowsUpdate.dayKey("1.0.5", now: now), WindowsUpdate.dayKey("1.0.5", now: now.addingTimeInterval(86400)))
        XCTAssertNotEqual(WindowsUpdate.dayKey("1.0.5", now: now), WindowsUpdate.dayKey("1.0.6", now: now))
    }

    func testUpdaterScriptIsPlainAsciiWithoutPaths() {
        let s = WindowsTray.updaterScript(pid: 4321)
        XCTAssertTrue(s.allSatisfy { $0.isASCII })
        XCTAssertFalse(s.replacingOccurrences(of: "\r\n", with: "").contains("\n"))
        XCTAssertTrue(s.contains("\"%~dp0dl\\PokeTokenBar-Setup.exe\" /VERYSILENT"))
        XCTAssertTrue(s.contains("|| start \"\" \"%PTB_EXE%\""), "a failed install must bring the old app back")
    }

    func testShellOutlineStaysInsideAndRectilinear() {
        let p = WindowsWebPopup.outline(476, 784)
        XCTAssertTrue(p.allSatisfy { (0...476).contains($0.x) && (0...784).contains($0.y) })
        for (a, b) in zip(p, p.dropFirst() + p.prefix(1)) { XCTAssertTrue(a.x == b.x || a.y == b.y, "\(a) \(b)") }
    }

    func testProgressCountsLinesNotEntries() {
        var disp = CompanionDisplay()
        let item = DexItem(speciesID: 68, name: "Machamp", rarity: "common", isShiny: false, baseID: 66, caughtAt: nil)
        disp.dex = [item, item]
        let s = WindowsWebState(disp: disp, usage: UsageSnapshot(), update: nil, updating: false, dexTotal: 328, next: "", stageFallback: "")
        XCTAssertEqual(s.dexLines, 1)
        XCTAssertEqual(s.dex.count, 2)
    }
}
#endif

import XCTest

final class LocalisationUITests: XCTestCase {
    private let timeout: TimeInterval = 20

    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(tab: String? = nil, pet: String? = "Mochi", open route: String? = nil, seed: String? = "sample", extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        var arguments = ["-MiagoInMemory", "-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        if let seed { arguments += ["-MiagoSeed", seed] }
        if let pet, seed != nil { arguments += ["-MiagoPet", pet] }
        if let tab { arguments += ["-MiagoTab", tab] }
        if let route { arguments += ["-MiagoOpen", route] }
        app.launchArguments = arguments + extra
        app.launch()
        return app
    }

    @MainActor
    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    private func element(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    @MainActor
    private func anything(containing text: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    @MainActor
    private func assertShows(_ texts: [String], in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        for text in texts {
            XCTAssertTrue(anything(containing: text, in: app).waitForExistence(timeout: timeout), "Missing “\(text)”", file: file, line: line)
        }
    }

    @MainActor
    private func assertHides(_ texts: [String], in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        for text in texts {
            XCTAssertFalse(anything(containing: text, in: app).exists, "Still in English: “\(text)”", file: file, line: line)
        }
    }

    @MainActor
    private func scrollTo(_ element: XCUIElement, in app: XCUIApplication) {
        var attempts = 0
        while !(element.exists && element.isHittable) && attempts < 10 {
            app.surface.swipeUp(velocity: .slow)
            attempts += 1
        }
        element.waitUntilSettled()
        app.liftClearOfBottomBar(element)
    }

    private func labels(in snapshot: XCUIElementSnapshot) -> [String] {
        var found: [String] = []
        if !snapshot.label.isEmpty { found.append(snapshot.label) }
        for child in snapshot.children {
            found += labels(in: child)
        }
        return found
    }

    @MainActor
    private func assertNoEnglishSentences(in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) throws {
        let sentence = /[A-Za-z][a-z’']+ [a-z’']+ [a-z’']+/
        let snapshot = try app.snapshot()
        let offenders = Set(labels(in: snapshot)).filter { $0.firstMatch(of: sentence) != nil }
        XCTAssertTrue(offenders.isEmpty, "English wording on screen: \(offenders.sorted())", file: file, line: line)
    }

    @MainActor
    func testTabsAndTodayReadInChinese() throws {
        let app = launch(tab: "today")
        for name in ["今天", "健康", "照护", "旅程"] {
            XCTAssertTrue(app.buttons[name].firstMatch.waitForExistence(timeout: timeout), "Missing tab \(name)")
        }
        for name in ["Today", "Health", "Care", "Journey"] {
            XCTAssertFalse(app.buttons[name].firstMatch.exists, "Tab still in English: \(name)")
        }
        let greeting = element("today.greeting", in: app)
        XCTAssertTrue(greeting.waitForExistence(timeout: timeout))
        XCTAssertTrue(greeting.label.hasSuffix("好，Mochi"), greeting.label)
        XCTAssertTrue(element("today.summary", in: app).label.hasPrefix("今天"), element("today.summary", in: app).label)
        assertShows(["需要处理", "今天的照护", "跳蚤和蜱虫驱虫", "今天到期", "原因："], in: app)
        assertHides(["Needs attention", "Today’s care", "Good morning", "Good afternoon", "Good evening", "Flea and tick", "Why:"], in: app)
        try assertNoEnglishSentences(in: app)
        capture("zh-today")
        app.surface.swipeUp()
        try assertNoEnglishSentences(in: app)
        capture("zh-today-lower")
    }

    @MainActor
    func testHealthAndHealthCheckResultReadInChinese() throws {
        let app = launch(tab: "health")
        assertShows(["健康检查", "担心某个症状？", "趋势", "体重", "体况", "食欲", "饮水"], in: app)
        assertHides(["Health check", "Worried about a symptom", "Trends", "Body condition", "Appetite"], in: app)
        assertShows(["成年猫"], in: app)
        try assertNoEnglishSentences(in: app)
        capture("zh-health")

        let run = app.buttons["health.runCheck"]
        XCTAssertTrue(run.waitForExistence(timeout: timeout))
        XCTAssertEqual(run.label, "开始检查")
        run.tap()
        let header = element("assessment.header", in: app)
        XCTAssertTrue(header.waitForExistence(timeout: timeout))
        XCTAssertTrue(header.label.contains("来自它的资料"), header.label)
        XCTAssertTrue(header.label.contains("3次体重"), header.label)
        assertShows(["仅供参考，不能替代诊断", "需留意"], in: app)
        assertHides(["Guidance, not a diagnosis", "To watch", "On track", "From her profile"], in: app)
        capture("zh-health-check-result")
        let finding = app.buttons["assessment.finding.bodyCondition"]
        scrollTo(finding, in: app)
        XCTAssertTrue(finding.label.contains("体重比理想高出约10%"), finding.label)
        XCTAssertTrue(finding.label.contains("预估理想体重约为"), finding.label)
        capture("zh-health-check-findings")
    }

    @MainActor
    func testSymptomCheckAndUrgentResultReadInChinese() throws {
        let app = launch(tab: "health", open: "symptomCheck")
        let straining = app.buttons["symptom.strainingToUrinate"]
        XCTAssertTrue(straining.waitForExistence(timeout: timeout))
        XCTAssertTrue(straining.label.contains("在猫砂盆里用力或叫唤"), straining.label)
        XCTAssertTrue(straining.label.contains("紧急征兆"), straining.label)
        XCTAssertTrue(element("symptom.callNow", in: app).label.contains("请立即联系宠物医生"), element("symptom.callNow", in: app).label)
        assertShows(["你注意到了什么？", "排泄", "仅供参考。"], in: app)
        assertHides(["What have you noticed", "Urgent sign", "Call a vet now", "Guidance only"], in: app)
        try assertNoEnglishSentences(in: app)
        capture("zh-symptom-check")
        straining.tap()
        app.buttons["symptom.check"].tap()

        let title = app.staticTexts["symptomResult.title"]
        XCTAssertTrue(title.waitForExistence(timeout: timeout))
        XCTAssertEqual(title.label, "立即就医")
        assertShows(["尿道堵塞", "可能在一两天内危及生命", "单独出现就属于紧急征兆"], in: app)
        XCTAssertTrue(app.buttons["symptomResult.findVet"].label.contains("查找附近的急诊宠物医院"), app.buttons["symptomResult.findVet"].label)
        assertHides(["See a vet now", "blocked bladder", "Urgent sign on its own", "Find an emergency vet"], in: app)
        capture("zh-symptom-urgent")
        let brief = element("symptomResult.brief", in: app)
        scrollTo(brief, in: app)
        XCTAssertTrue(brief.label.hasPrefix("Mochi，母猫，3岁，"), brief.label)
        XCTAssertTrue(brief.label.contains("在猫砂盆里用力或叫唤，从今天开始"), brief.label)
        XCTAssertTrue(brief.label.contains("跳蚤和蜱虫驱虫"), brief.label)
        XCTAssertFalse(brief.label.contains("female"), brief.label)
        assertShows(["不能替代诊断"], in: app)
        capture("zh-symptom-urgent-lower")
    }

    @MainActor
    func testCareSegmentsReadInChinese() throws {
        let app = launch(tab: "care")
        for name in ["医疗", "零食", "日常护理"] {
            XCTAssertTrue(app.buttons[name].firstMatch.waitForExistence(timeout: timeout), "Missing segment \(name)")
        }
        assertShows(["记录用药", "即将到来", "添加治疗", "跳蚤和蜱虫驱虫", "已安排"], in: app)
        assertHides(["Log dose", "Coming up", "Add treatment", "Scheduled", "Medical", "Snacks", "Routine"], in: app)
        try assertNoEnglishSentences(in: app)
        capture("zh-care-medical")

        app.buttons["零食"].firstMatch.tap()
        assertShows(["今天还剩", "千卡", "记录零食", "冻干鸡肉", "洁齿棒", "超出额度"], in: app)
        assertHides(["kcal left today", "Log a snack", "Freeze-dried chicken", "Over the allowance"], in: app)
        try assertNoEnglishSentences(in: app)
        capture("zh-care-snacks")

        app.buttons["日常护理"].firstMatch.tap()
        assertShows(["梳毛", "玩耍", "剪指甲", "刷牙", "添加提醒", "原因："], in: app)
        assertHides(["Brushing", "Play session", "Nail trim", "Add a reminder", "Why:"], in: app)
        try assertNoEnglishSentences(in: app)
        capture("zh-care-routine")
    }

    @MainActor
    func testVaccinePlanReadsInChinese() throws {
        let app = launch(tab: "care", open: "vaccinePlan")
        assertShows(["疫苗计划", "以宠物医生的方案为准", "核心疫苗，第一剂", "狂犬病疫苗", "记录疫苗"], in: app)
        assertHides(["Vaccine plan", "Your vet’s plan comes first", "Core vaccine", "Rabies vaccine", "Log a vaccine"], in: app)
        capture("zh-vaccine-plan")
    }

    @MainActor
    func testJourneyReadsInChinese() throws {
        let app = launch(tab: "journey")
        assertShows(["旅程", "Mochi的故事", "相伴", "成年阶段指南", "宠物资料", "生命阶段", "欢迎回家"], in: app)
        assertHides(["Life stages", "Mochi’s story", "together", "Adult guide", "Pet profile", "Welcome home"], in: app)
        try assertNoEnglishSentences(in: app)
        capture("zh-journey")
        app.surface.swipeUp()
        assertShows(["安宁照护", "纪念"], in: app)
        try assertNoEnglishSentences(in: app)
        capture("zh-journey-lower")
    }

    @MainActor
    func testComfortCareSayingGoodbyeAndRemembranceReadInChinese() throws {
        let app = launch(tab: "journey", pet: "Sunny", open: "comfortCare")
        let card = element("comfort.petCard", in: app)
        XCTAssertTrue(card.waitForExistence(timeout: timeout))
        XCTAssertTrue(card.label.contains("Sunny，13岁"), card.label)
        XCTAssertTrue(element("comfort.pausedBanner", in: app).label.contains("日常护理提醒已暂停"), element("comfort.pausedBanner", in: app).label)
        XCTAssertTrue(element("comfort.diary.dots", in: app).label.contains("最近14天：8天状态好、3天一般、2天艰难。"), element("comfort.diary.dots", in: app).label)
        assertShows(["安宁照护", "过好每一天。", "状态好的日子和艰难的日子", "今天过得怎么样？", "安宁计划"], in: app)
        assertHides(["Comfort care", "Routine reminders are paused", "Good days and hard days", "How was today", "Comfort plan", "good,"], in: app)
        try assertNoEnglishSentences(in: app)
        capture("zh-comfort-care")
        app.surface.swipeUp()
        try assertNoEnglishSentences(in: app)
        capture("zh-comfort-care-lower")
        app.terminate()

        let goodbye = launch(tab: "journey", pet: "Sunny", open: "sayingGoodbye")
        XCTAssertTrue(goodbye.staticTexts["当那一天来临"].waitForExistence(timeout: timeout))
        XCTAssertEqual(element("goodbye.diarySentence", in: goodbye).label, "最近14天：8天状态好、3天一般、2天艰难。两个艰难的日子都在本周。")
        XCTAssertTrue(goodbye.staticTexts["慢慢来。这里没有任何需要着急的事。"].exists)
        try assertNoEnglishSentences(in: goodbye)
        capture("zh-saying-goodbye")
        let passed = goodbye.buttons["goodbye.passedAway"]
        XCTAssertEqual(passed.label, "Sunny已经离开")
        passed.tap()
        let alert = goodbye.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        XCTAssertTrue(alert.staticTexts["标记Sunny已经离开？"].exists)
        XCTAssertTrue(alert.staticTexts["它的提醒将会停止。它的记录和照片会保留，你可以在它的资料页中撤销。"].exists)
        capture("zh-saying-goodbye-confirm")
        alert.buttons["是的"].tap()

        let hero = element("remembrance.hero", in: goodbye)
        XCTAssertTrue(hero.waitForExistence(timeout: timeout))
        XCTAssertTrue(hero.label.contains("Sunny"), hero.label)
        XCTAssertTrue(hero.label.contains("相伴十三年"), hero.label)
        let banner = element("remembrance.banner", in: goodbye)
        XCTAssertTrue(banner.label.contains("Sunny的提醒已经停止"), banner.label)
        XCTAssertTrue(banner.label.contains("它的记录、照片和日记会一直保留"), banner.label)
        XCTAssertTrue(goodbye.staticTexts["它的故事"].exists)
        XCTAssertTrue(goodbye.buttons["remembrance.writeNote"].label.contains("给Sunny写封信"), goodbye.buttons["remembrance.writeNote"].label)
        assertHides(["has passed away", "reminders have stopped", "Her story", "Write a note"], in: goodbye)
        try assertNoEnglishSentences(in: goodbye)
        capture("zh-remembrance")
        goodbye.swipeUp()
        try assertNoEnglishSentences(in: goodbye)
        capture("zh-remembrance-lower")
    }

    @MainActor
    func testProfileAndSettingsReadInChinese() throws {
        let app = launch(tab: "today", open: "petProfile")
        assertShows(["资料", "品种", "生日", "性别", "母，已绝育", "生活环境", "室内", "地区", "中国大陆", "照护团队"], in: app)
        assertHides(["Breed", "Birthday", "Female, neutered", "Indoors", "Mainland China", "Care team"], in: app)
        try assertNoEnglishSentences(in: app)
        capture("zh-profile")
        app.terminate()

        let settings = launch(tab: "today", open: "settings")
        assertShows(["设置", "你的宠物", "通知", "偏好设置", "单位", "千克、千卡", "语言", "外观", "信任", "AI 与隐私", "参考资料", "数据与导出"], in: settings)
        assertHides(["Settings", "Your pets", "Notifications", "Preferences", "Units", "Language", "Appearance", "Trust", "AI and privacy", "References", "Data and export"], in: settings)
        try assertNoEnglishSentences(in: settings)
        capture("zh-settings")
        settings.swipeUp()
        assertShows(["健康免责声明", "开源许可", "版本"], in: settings)
        try assertNoEnglishSentences(in: settings)
        capture("zh-settings-lower")
        settings.terminate()

        let privacy = launch(tab: "today", open: "settingsAI")
        assertShows(["AI 与隐私", "品种建议", "健康检查", "智能提醒", "在这台 iPhone 上", "iCloud 同步"], in: privacy)
        assertHides(["Breed suggestions", "Smart reminders", "On this iPhone", "iCloud sync"], in: privacy)
        try assertNoEnglishSentences(in: privacy)
        capture("zh-ai-privacy")
    }

    @MainActor
    func testOnboardingReadsInChinese() throws {
        let app = launch(pet: nil, seed: nil)
        let add = app.buttons["onboarding.addPet"]
        XCTAssertTrue(add.waitForExistence(timeout: timeout))
        XCTAssertEqual(add.label, "添加我的宠物")
        assertShows(["陪它走过生命的每一章", "我正在为迎接宠物做准备", "宠物的记录保存在你自己的设备上。"], in: app)
        assertHides(["Add my pet", "Care for every chapter", "preparing for a pet"], in: app)
        try assertNoEnglishSentences(in: app)
        capture("zh-onboarding-welcome")
        add.tap()
        assertShows(["从一张照片开始", "尽量用自然光", "照片在这台 iPhone 上分析", "从相册选择", "跳过，我自己选品种"], in: app)
        assertHides(["Start with a photo", "Use daylight", "Choose from library", "Skip and choose"], in: app)
        try assertNoEnglishSentences(in: app)
        capture("zh-onboarding-photo")
        app.terminate()

        let result = launch(open: "sheet:addPet", extra: ["-MiagoOnboardingStep", "result", "-MiagoOnboardingPhoto", "SampleMochi", "-MiagoBreedOutcome", "match"])
        assertShows(["品种建议", "看起来最像", "最接近的品种", "很像", "照片只能给出品种建议", "是混种，或者我不确定"], in: result)
        assertHides(["Looks most like", "Closest matches", "Strong match", "A photo can only suggest"], in: result)
        try assertNoEnglishSentences(in: result)
        capture("zh-onboarding-breed-result")
        result.terminate()

        let details = launch(open: "sheet:addPet", extra: ["-MiagoOnboardingStep", "details", "-MiagoOnboardingPhoto", "SampleMochi", "-MiagoBreedOutcome", "match"])
        assertShows(["关于你的宠物", "名字", "性别", "已绝育", "生日", "继续"], in: details)
        assertHides(["About your pet", "Neutered", "Birthday", "Continue"], in: details)
        try assertNoEnglishSentences(in: details)
        capture("zh-onboarding-details")
    }
}

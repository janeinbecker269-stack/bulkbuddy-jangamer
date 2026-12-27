import XCTest

/// Spielt die wichtigsten Wege durch, so wie ein Nutzer sie geht.
final class WalkthroughTests: XCTestCase {
    private var app: XCUIApplication!

    @MainActor
    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-uitest", "-reset", "-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
    }

    @MainActor
    func testOnboarding() {
        app.launch()
        waitFor(app.staticTexts["Wie viel musst du essen?"], seconds: 120)
        shot("01-start")
        XCTAssertFalse(app.buttons["Ziel berechnen"].isEnabled)
        type("2015", into: "Geburtsjahr")
        type("180", into: "Größe")
        type("70,5", into: "Gewicht")
        XCTAssertFalse(app.buttons["Ziel berechnen"].isEnabled, "Unter 18 darf es kein automatisches Ziel geben")

        replace("Geburtsjahr", with: "2008")
        dismissKeyboard()
        scrollTo(app.buttons["Ziel berechnen"]).tap()
        waitFor(app.staticTexts["Dein Tagesziel"])
        shot("02-ziel")
        scrollTo(app.buttons["Los geht’s"]).tap()
        waitFor(app.staticTexts["0 von 2.980 kcal gegessen"])
    }

    @MainActor
    func testDiaryFromSearchToUndoAndRelaunch() {
        startWithSampleData()
        shot("03-heute-leer")
        addFood("haferfl", pick: "Haferflocken", grams: "80", meal: "Frühstück", shots: true)
        XCTAssertTrue(app.staticTexts["278 von 2.980 kcal gegessen"].waitForExistence(timeout: 5))
        addFood("banane", pick: "Banane", grams: nil, meal: "Mittagessen", shots: false)
        waitFor(app.staticTexts["373 von 2.980 kcal gegessen"])
        shot("06-heute")

        mealButton("Mittagessen").tap()
        entryButton("Banane").tap()
        replace("Menge", with: "240")
        app.buttons["Speichern"].tap()
        waitFor(app.staticTexts["468 von 2.980 kcal gegessen"])
        entryButton("Banane").tap()
        scrollTo(app.buttons["Eintrag löschen"]).tap()
        waitFor(app.staticTexts["278 von 2.980 kcal gegessen"])
        app.buttons["Rückgängig"].tap()
        waitFor(app.staticTexts["468 von 2.980 kcal gegessen"])

        // Neustart: Alles muss gespeichert sein.
        app.terminate()
        app.launchArguments.removeAll { $0 == "-reset" || $0 == "-seed" }
        app.launch()
        waitFor(app.staticTexts["468 von 2.980 kcal gegessen"])

        // Als Mahlzeit speichern und am Tag davor mit einem Tippen eintragen.
        mealButton("Mittagessen").tap()
        app.buttons["Als Mahlzeit speichern"].tap()
        let name = app.alerts.textFields.firstMatch
        waitFor(name)
        focus(name)
        name.typeText("Bananensnack")
        app.alerts.buttons["Speichern"].tap()
        waitFor(app.staticTexts["Bananensnack gespeichert"])
        app.buttons["Tag zurück"].tap()
        waitFor(app.staticTexts["0 von 2.980 kcal gegessen"])
        app.buttons["Snacks: Lebensmittel hinzufügen"].tap()
        let saved = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Bananensnack'")).firstMatch
        waitFor(saved)
        shot("11-gespeichert")
        saved.tap()
        waitFor(app.staticTexts["190 von 2.980 kcal gegessen"])

        // Über die Wochenleiste zurück, dann den Vortag übernehmen. Montags liegt gestern in der Vorwoche.
        let back = app.buttons["Zurück zu heute"]
        (back.exists ? back : app.buttons.matching(NSPredicate(format: "value == '468 von 2.980 Kilokalorien'")).firstMatch).tap()
        waitFor(app.staticTexts["468 von 2.980 kcal gegessen"])
        app.buttons["Snacks: Lebensmittel hinzufügen"].tap()
        let dayBefore = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Snacks vom Vortag'")).firstMatch
        waitFor(dayBefore)
        dayBefore.tap()
        waitFor(app.staticTexts["658 von 2.980 kcal gegessen"])
    }

    @MainActor
    func testSuggestionAndOwnFood() {
        startWithSampleData()
        app.buttons["Was fehlt mir noch?"].tap()
        waitFor(app.staticTexts["Was fehlt mir noch?"])
        app.buttons["Shake"].tap()
        let add = app.buttons.matching(NSPredicate(format: "label ENDSWITH ' eintragen'")).firstMatch
        waitFor(add)
        shot("07-vorschlag")
        scrollTo(add).tap()
        waitFor(app.buttons["Was fehlt mir noch?"])
        XCTAssertFalse(app.staticTexts["0 von 2.980 kcal gegessen"].exists)

        app.buttons["Snacks: Lebensmittel hinzufügen"].tap()
        waitFor(app.staticTexts["Zuletzt gegessen"])
        shot("24-zuletzt")
        // Ein Tippen trägt die Menge vom letzten Mal ein, ein zweites nimmt es zurück.
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Sofort eintragen: '")).firstMatch.tap()
        waitFor(app.buttons["Rückgängig"])
        app.buttons["Rückgängig"].tap()
        app.buttons["Snacks: Lebensmittel hinzufügen"].tap()
        search("whey")
        waitFor(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Nichts zu'")).firstMatch)
        app.buttons["Eigenes Lebensmittel anlegen"].tap()
        for (field, value) in [("Kalorien", "700"), ("Protein", "75"), ("Kohlenhydrate", "7"), ("Fett", "6")] { type(value, into: field) }
        waitFor(app.staticTexts["Die Kalorien passen nicht zu den Makros. Bitte mit der Packung vergleichen."])
        replace("Kalorien", with: "380")
        dismissKeyboard()
        shot("08-eigenes")
        scrollTo(app.buttons["Speichern und Menge wählen"]).tap()
        waitFor(app.navigationBars["Menge"])
        replace("Menge", with: "30")
        dismissKeyboard()
        scrollTo(app.buttons["Eintragen"]).tap()
        // Den Eintrag prüfen, nicht den Hinweis: Der verschwindet nach 2,5 Sekunden, auf langsamen Macs zu früh für den Test.
        XCTAssertTrue(app.navigationBars["Menge"].waitForNonExistence(timeout: 30))
        waitFor(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Snacks, ' AND label CONTAINS 'whey'")).firstMatch)
    }

    @MainActor
    func testWeight() {
        startWithSampleData()
        app.buttons["Fortschritt"].firstMatch.tap()
        waitFor(app.navigationBars["Fortschritt"])
        shot("09-verlauf")
        type("73,4", into: "Gewicht")
        dismissKeyboard()
        app.buttons["Speichern"].tap()
        waitFor(app.staticTexts["73,4 kg"].firstMatch)
        shot("09-gewicht")
    }

    /// Vorlage starten, Vorschlag übernehmen, Rekord aufstellen, App neu starten, beenden, auswerten.
    @MainActor
    func testTrainingFromStartToStatistics() {
        startWithSampleData()
        app.buttons["Training"].firstMatch.tap()
        waitFor(app.navigationBars["Training"])
        shot("12-training")
        app.buttons["Push starten"].tap()
        let weight = app.textFields["Bankdrücken Satz 1 Gewicht"]
        waitFor(weight)
        XCTAssertEqual(weight.value as? String, "70", "Es stehen die Werte vom letzten Mal da")
        let third = app.textFields["Bankdrücken Satz 3 Wiederholungen"]
        XCTAssertEqual(third.value as? String, "8", "Ohne Bestätigung keine Steigerung")
        shot("13-laufend")
        app.buttons["Vorschlag übernehmen, Bankdrücken"].tap()
        XCTAssertEqual(third.value as? String, "9")

        replace("Bankdrücken Satz 1 Gewicht", with: "72,5")
        dismissKeyboard()
        app.buttons["Bankdrücken Satz 1 abhaken"].tap()
        waitFor(app.staticTexts["Rekord: Gewicht"])
        app.buttons["Bankdrücken Satz 2 abhaken"].tap()
        shot("14-rekord")

        // Mitten im Training schließen: Nichts darf fehlen.
        app.terminate()
        app.launchArguments.removeAll { $0 == "-reset" || $0 == "-seed" }
        app.launch()
        let running = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Push läuft'")).firstMatch
        scrollTo(running).tap()
        waitFor(app.textFields["Bankdrücken Satz 1 Gewicht"])
        XCTAssertEqual(app.textFields["Bankdrücken Satz 1 Gewicht"].value as? String, "72,5")

        app.buttons["Beenden"].firstMatch.tap()
        let confirm = app.buttons.matching(NSPredicate(format: "label == 'Beenden'"))
        if app.staticTexts["Training beenden?"].waitForExistence(timeout: 10) { confirm.element(boundBy: confirm.count - 1).tap() }
        waitFor(app.navigationBars["Geschafft"])
        waitFor(app.staticTexts["1 neuer Rekord"])
        shot("15-geschafft")
        scrollTo(app.buttons["Fertig"]).tap()

        app.buttons["Fortschritt"].firstMatch.tap()
        waitFor(app.navigationBars["Fortschritt"])
        app.segmentedControls.buttons["Training"].firstMatch.tap()
        waitFor(app.staticTexts["Volumen pro Woche"])
        shot("16-statistik")
        app.swipeUp()
        shot("17-statistik")
        app.swipeDown()
        app.swipeDown()
        let press = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Bankdrücken, 72,5'")).firstMatch
        scrollTo(press).tap()
        waitFor(app.staticTexts["Entwicklung"])
        shot("18-uebung")
        app.buttons["Volumen"].firstMatch.tap()
        app.swipeUp()
        shot("19-vergleich")
    }

    @MainActor
    func testEditAndDeletePastWorkout() {
        startWithSampleData()
        app.buttons["Training"].firstMatch.tap()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Push,' AND label CONTAINS 'Sätze'")).firstMatch
        scrollTo(row).tap()
        waitFor(app.navigationBars["Push"])
        app.buttons["Optionen"].tap()
        app.buttons["Bearbeiten"].tap()
        replace("Bankdrücken Satz 1 Gewicht", with: "80")
        dismissKeyboard()
        shot("22-bearbeiten")
        app.navigationBars["Bearbeiten"].buttons["Speichern"].tap()
        let changed = app.buttons.matching(NSPredicate(format: "label CONTAINS '80 kg × 9' AND label CONTAINS 'Rekord: Gewicht'")).firstMatch
        waitFor(changed)
        shot("23-verlauf")

        app.buttons["Optionen"].tap()
        app.buttons["Löschen"].firstMatch.tap()
        waitFor(app.staticTexts["Training löschen?"])
        app.buttons["Löschen"].firstMatch.tap()
        waitFor(app.staticTexts["Training gelöscht"].firstMatch)
        app.buttons["Rückgängig"].tap()
        waitFor(app.navigationBars["Training"])
        scrollTo(row).tap()
        waitFor(changed)
    }

    /// Verschieben, Satz löschen, durch Alternative ersetzen, entfernen und zurückholen, verwerfen.
    @MainActor
    func testRearrangeAndDiscardWorkout() {
        startWithSampleData()
        app.buttons["Training"].firstMatch.tap()
        app.buttons["Push starten"].tap()
        waitFor(app.textFields["Bankdrücken Satz 1 Gewicht"])
        let (press, incline) = (app.buttons["Bankdrücken"], app.buttons["Kurzhantel-Schrägbankdrücken"])
        XCTAssertLessThan(press.frame.minY, incline.frame.minY)

        app.buttons["Bankdrücken Satz 3: Optionen"].tap()
        app.buttons["Satz löschen"].tap()
        XCTAssertTrue(app.textFields["Bankdrücken Satz 3 Gewicht"].waitForNonExistence(timeout: 15))
        app.buttons["Satz hinzufügen, Bankdrücken"].tap()
        waitFor(app.textFields["Bankdrücken Satz 3 Gewicht"])

        app.buttons["Bankdrücken: Optionen"].tap()
        app.buttons["Nach unten"].tap()
        let end = Date.now.addingTimeInterval(30)
        while press.frame.minY < incline.frame.minY && Date.now < end { RunLoop.current.run(until: .now.addingTimeInterval(0.5)) }
        XCTAssertGreaterThan(press.frame.minY, incline.frame.minY)

        app.buttons["Kurzhantel-Schrägbankdrücken: Optionen"].tap()
        app.buttons["Ersetzen: Schrägbankdrücken"].tap()
        waitFor(app.textFields["Schrägbankdrücken Satz 1 Gewicht"])
        XCTAssertFalse(app.textFields["Kurzhantel-Schrägbankdrücken Satz 1 Gewicht"].exists)

        app.buttons["Schrägbankdrücken: Optionen"].tap()
        app.buttons["Entfernen"].tap()
        waitFor(app.staticTexts["Schrägbankdrücken entfernt"])
        app.buttons["Rückgängig"].tap()
        waitFor(app.textFields["Schrägbankdrücken Satz 1 Gewicht"])

        app.navigationBars["Push"].buttons.matching(NSPredicate(format: "NOT label IN %@", ["Einklappen", "Beenden"])).firstMatch.tap()
        app.buttons["Training verwerfen"].tap()
        app.buttons["Verwerfen"].firstMatch.tap()
        waitFor(app.buttons["Leeres Training starten"])
    }

    @MainActor
    func testOwnExerciseAndPlan() {
        startWithSampleData()
        app.buttons["Training"].firstMatch.tap()
        scrollTo(app.buttons["Plan erstellen"]).tap()
        type("Mein Tag", into: "Name des Plans")
        scrollTo(app.buttons["Übung hinzufügen"]).tap()
        search("Seilheben")
        waitFor(app.staticTexts["Nichts zu „Seilheben“ gefunden."])
        app.buttons["Eigene Übung anlegen"].tap()
        let name = app.textFields["Name der Übung"]
        waitFor(name)
        XCTAssertEqual(name.value as? String, "Seilheben")
        app.navigationBars["Eigene Übung"].buttons["Speichern"].tap()
        scrollTo(app.buttons["1 Übung hinzufügen"]).tap()
        waitFor(app.staticTexts["Seilheben"])
        scrollTo(app.buttons["Übung hinzufügen"]).tap()
        search("latzieh")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Latziehen'")).firstMatch.tap()
        shot("20-auswahl")
        app.buttons["1 Übung hinzufügen"].tap()
        waitFor(app.staticTexts["Latziehen"])
        shot("21-plan")
        app.navigationBars["Neuer Plan"].buttons["Speichern"].tap()
        let start = app.buttons["Mein Tag starten"]
        scrollTo(start).tap()
        type("20", into: "Seilheben Satz 1 Gewicht")
        type("12", into: "Seilheben Satz 1 Wiederholungen")
        dismissKeyboard()
        app.buttons["Seilheben Satz 1 abhaken"].tap()
        app.buttons["Beenden"].firstMatch.tap()
        waitFor(app.navigationBars["Geschafft"])
        scrollTo(app.buttons["Fertig"]).tap()
        app.buttons["Heute"].firstMatch.tap()
        let today = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Mein Tag'")).firstMatch
        scrollTo(today).tap()
        waitFor(app.staticTexts["20 kg × 12"])
    }

    @MainActor
    func testProfile() {
        startWithSampleData()
        app.buttons["Profil"].firstMatch.tap()
        waitFor(app.staticTexts["2.980 kcal"])
        shot("10-profil")
        app.buttons["Selbst festlegen"].tap()
        replace("Kalorien", with: "3200")
        dismissKeyboard()
        app.buttons["Speichern"].tap()
        waitFor(app.staticTexts["3.200 kcal"])
        app.swipeUp()
        app.buttons["Alle Daten löschen"].tap()
        app.buttons["Alles löschen"].tap()
        waitFor(app.staticTexts["Wie viel musst du essen?"])
    }

    /// Alle wichtigen Bildschirme im Dunkelmodus
    @MainActor
    func testDarkMode() throws {
        startWithSampleData()
        // Am Bild messen: Ohne diese Prüfung wäre der Test auch im hellen Design grün.
        let light = try brightness()
        XCTAssertLessThan(light, 0.25, "Der Simulator ist nicht im Dunkelmodus. Vorher: xcrun simctl ui <Simulator> appearance dark")
        tour("dunkel")
    }

    /// Helligkeit des Hintergrunds am linken Rand, 0 schwarz bis 1 weiß
    @MainActor
    private func brightness() throws -> Double {
        let image = try XCTUnwrap(app.screenshot().image.cgImage)
        let spot = try XCTUnwrap(image.cropping(to: CGRect(x: 2, y: image.height / 2, width: 4, height: 4)))
        var pixel = [UInt8](repeating: 0, count: 4)
        let context = try XCTUnwrap(CGContext(data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(spot, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return Double(Int(pixel[0]) + Int(pixel[1]) + Int(pixel[2])) / 765
    }

    /// Dieselben Bildschirme mit sehr großer Schrift
    @MainActor
    func testLargeText() {
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"]
        startWithSampleData()
        tour("gross")
    }

    /// Einmal durch die App: eintragen, trainieren, auswerten. Jeder Bildschirm wird fotografiert.
    @MainActor
    private func tour(_ name: String) {
        shot("\(name)-01-heute")
        scrollTo(app.buttons["Was fehlt mir noch?"]).tap()
        let add = app.buttons.matching(NSPredicate(format: "label ENDSWITH ' eintragen'")).firstMatch
        waitFor(add)
        shot("\(name)-02-vorschlag")
        scrollTo(add).tap()
        waitFor(app.buttons["Was fehlt mir noch?"])
        app.swipeUp()
        shot("\(name)-03-mahlzeiten")
        let snacks = scrollTo(app.buttons["Snacks: Lebensmittel hinzufügen"])
        // Der Hinweis mit „Rückgängig“ bleibt im Test lange stehen. Weiterscrollen, bis der Knopf darüber liegt.
        let notice = app.staticTexts.matching(NSPredicate(format: "label ENDSWITH ' eingetragen'")).firstMatch
        for _ in 0..<3 where notice.exists && snacks.frame.maxY > notice.frame.minY - 8 { app.swipeUp() }
        snacks.tap()
        waitFor(app.staticTexts["Zuletzt gegessen"])
        shot("\(name)-04-eintragen")
        let quick = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Sofort eintragen: '")).firstMatch
        waitFor(quick)
        let food = app.buttons.matching(NSPredicate(format: "label CONTAINS ' g · ' AND label CONTAINS 'Protein'")).firstMatch
        scrollTo(food).tap()
        waitFor(app.navigationBars["Menge"])
        shot("\(name)-05-menge")
        scrollTo(app.buttons["Eintragen"]).tap()

        app.buttons["Training"].firstMatch.tap()
        waitFor(app.navigationBars["Training"])
        shot("\(name)-06-training")
        scrollTo(app.buttons["Push starten"]).tap()
        waitFor(app.textFields["Bankdrücken Satz 1 Gewicht"])
        shot("\(name)-07-laufend")
        scrollGently(to: app.buttons["Bankdrücken Satz 1 abhaken"]).tap()
        waitFor(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH '1 von 15 Sätzen'")).firstMatch)
        shot("\(name)-08-abgehakt")
        app.buttons["Beenden"].firstMatch.tap()
        let confirm = app.buttons.matching(NSPredicate(format: "label == 'Beenden'"))
        if app.staticTexts["Training beenden?"].waitForExistence(timeout: 10) { confirm.element(boundBy: confirm.count - 1).tap() }
        waitFor(app.navigationBars["Geschafft"])
        shot("\(name)-09-geschafft")
        app.buttons["Fertig"].tap()

        app.buttons["Fortschritt"].firstMatch.tap()
        waitFor(app.navigationBars["Fortschritt"])
        shot("\(name)-10-gewicht")
        app.segmentedControls.buttons["Training"].firstMatch.tap()
        waitFor(app.staticTexts["Volumen pro Woche"])
        shot("\(name)-11-statistik")
        let press = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Bankdrücken, '")).firstMatch
        scrollTo(press).tap()
        waitFor(app.staticTexts["Entwicklung"])
        shot("\(name)-12-uebung")
        app.buttons["Profil"].firstMatch.tap()
        waitFor(app.staticTexts["2.980 kcal"])
        shot("\(name)-13-profil")
    }

    /// Der Name sorgt dafür, dass die Prüfung nicht als erste läuft: Direkt nach dem Start des Simulators ist der Mac noch zu ausgelastet.
    /// Für jeden Bildschirm frisch gestartet: Nach einer Prüfung reagiert die App auf langsamen Macs minutenlang zäh.
    @MainActor
    func testVoiceOverAudit() throws {
        startWithSampleData()
        try audit()

        app.terminate()
        startWithSampleData()
        app.buttons["Training"].firstMatch.tap()
        waitFor(app.navigationBars["Training"])
        try audit()

        app.terminate()
        startWithSampleData()
        app.buttons["Training"].firstMatch.tap()
        scrollTo(app.buttons["Push starten"]).tap()
        waitFor(app.textFields["Bankdrücken Satz 1 Gewicht"])
        try audit()

        app.terminate()
        startWithSampleData()
        app.buttons["Fortschritt"].firstMatch.tap()
        waitFor(app.navigationBars["Fortschritt"])
        try audit()

        app.terminate()
        startWithSampleData()
        app.buttons["Profil"].firstMatch.tap()
        waitFor(app.staticTexts["2.980 kcal"])
        try audit()
    }

    @MainActor
    private func audit() throws {
        let checks: XCUIAccessibilityAuditType = [.sufficientElementDescription, .hitRegion, .elementDetection]
        // Auf langsamen Rechnern läuft die Prüfung manchmal in eine Zeitgrenze (-56). Nur dann neu versuchen.
        for attempt in 1...4 {
            do { return try app.performAccessibilityAudit(for: checks) { issue in
                print("BARRIERE: \(issue.compactDescription) | \(issue.element?.debugDescription.prefix(300).replacingOccurrences(of: "\n", with: " ") ?? "ohne Element") | \(issue.detailedDescription.prefix(200))")
                return false
            } } catch let error as NSError where error.code == -56 && attempt < 4 { continue }
        }
    }

    // MARK: Helfer

    /// Beginnt mit fertigem Ziel und Gewichtsverlauf. Den echten ersten Start prüft testOnboarding.
    @MainActor
    private func startWithSampleData() {
        if !app.launchArguments.contains("-seed") { app.launchArguments.append("-seed") }
        app.launch()
        waitFor(app.staticTexts["0 von 2.980 kcal gegessen"], seconds: 120)
    }

    @MainActor
    private func addFood(_ text: String, pick: String, grams: String?, meal: String, shots: Bool) {
        app.buttons["\(meal): Lebensmittel hinzufügen"].tap()
        search(text)
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "\(pick), ")).firstMatch
        waitFor(row)
        if shots { shot("04-suche") }
        row.tap()
        waitFor(app.navigationBars["Menge"])
        if let grams { replace("Menge", with: grams); dismissKeyboard() }
        if shots { shot("05-menge") }
        scrollTo(app.buttons["Eintragen"]).tap()
    }

    @MainActor
    private func search(_ text: String) {
        let field = app.searchFields.firstMatch
        waitFor(field)
        focus(field)
        field.typeText(text)
    }

    @MainActor
    private func mealButton(_ meal: String) -> XCUIElement { app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ AND label ENDSWITH 'kcal'", meal)).firstMatch }
    @MainActor
    private func entryButton(_ name: String) -> XCUIElement {
        let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ AND label CONTAINS ' g · '", name)).firstMatch
        waitFor(b)
        return b
    }

    /// Antippen und warten, bis genau dieses Feld die Eingabe bekommt. Auf langsamen Rechnern dauert das.
    @MainActor
    private func focus(_ field: XCUIElement) {
        for _ in 1...3 {
            field.tap()
            let end = Date.now.addingTimeInterval(12)
            while Date.now < end {
                if field.value(forKey: "hasKeyboardFocus") as? Bool == true { return }
                RunLoop.current.run(until: .now.addingTimeInterval(0.3))
            }
        }
    }

    @MainActor
    private func type(_ text: String, into field: String) {
        let f = app.textFields[field]
        focus(scrollTo(f))
        f.typeText(text)
    }

    @MainActor
    private func replace(_ field: String, with text: String) {
        let f = app.textFields[field]
        focus(scrollTo(f))
        let old = (f.value as? String) ?? ""
        f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count + 1) + text)
    }

    @MainActor
    private func dismissKeyboard() {
        let done = app.buttons["Fertig"].firstMatch
        if done.waitForExistence(timeout: 2) { done.tap() }
    }

    @MainActor @discardableResult
    private func scrollTo(_ element: XCUIElement) -> XCUIElement {
        waitFor(element)
        var tries = 0
        while !element.isHittable && tries < 6 {
            app.swipeUp()
            tries += 1
        }
        return element
    }

    /// In kleinen Schritten ohne Schwung. Ein Wischen schiebt bei großer Schrift das Ziel sonst bis hinter die Kopfzeile.
    @MainActor
    private func scrollGently(to element: XCUIElement) -> XCUIElement {
        waitFor(element)
        var tries = 0
        while !element.isHittable && tries < 12 {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.03, dy: 0.75))
            start.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.03, dy: 0.45)), withVelocity: .slow, thenHoldForDuration: 0.2)
            tries += 1
        }
        return element
    }

    @MainActor
    private func waitFor(_ element: XCUIElement, seconds: Double = 30, file: StaticString = #filePath, line: UInt = #line) {
        if !element.waitForExistence(timeout: seconds) {
            shot("fehler")
            XCTFail("Nicht gefunden: \(element)", file: file, line: line)
        }
    }

    @MainActor
    private func shot(_ name: String) {
        // Ein fehlendes Bild sagt nichts über die App aus. Auf langsamen Macs dauert die Aufnahme manchmal zu lange.
        let options = XCTExpectedFailure.Options()
        options.isStrict = false
        XCTExpectFailure("Bildschirmfoto \(name)", options: options) {
            let a = XCTAttachment(screenshot: app.screenshot())
            a.name = name
            a.lifetime = .keepAlways
            add(a)
        }
    }
}

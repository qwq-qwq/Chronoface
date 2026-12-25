import AppKit
import UniformTypeIdentifiers

// MARK: - Theme definition

enum ThemeName: String, CaseIterable {
    case white = "White"
    case turquoise = "Turquoise"
    case glacier = "Glacier"
    case ocean = "Ocean"
    case tennis = "Tennis"
    case signalBlue = "Signal Blue"
    case salmon = "Salmon"
    case yellow = "Yellow"
    case beige = "Beige"
    case pistachio = "Pistachio"
    case lavender = "Lavender"
    case rose = "Rose"
    case skyBlue = "Sky Blue"
    case cream = "Cream"
    case slate = "Slate"
    case noir = "Noir"
}

// MARK: - Lume color for night mode

enum LumeColorName: String, CaseIterable {
    case red = "Red"
    case amber = "Amber"
    case lavender = "Lavender"
    case pink = "Pink"
    case sage = "Sage"
    case skyBlue = "Sky Blue"
    case cyan = "Cyan"
    case peach = "Peach"
    case green = "Green"
    case teal = "Teal"
    case yellow = "Yellow"
    case mint = "Mint"
    case iceCyan = "Ice Cyan"
    case white = "White"

    var color: NSColor {
        switch self {
        case .red:      return NSColor(displayP3Red: 0.988, green: 0.012, blue: 0.012, alpha: 1.0)
        case .amber:    return NSColor(displayP3Red: 1.0, green: 0.533, blue: 0.0, alpha: 1.0)
        case .lavender: return NSColor(displayP3Red: 0.671, green: 0.635, blue: 0.976, alpha: 1.0)
        case .pink:     return NSColor(displayP3Red: 1.0, green: 0.596, blue: 0.714, alpha: 1.0)
        case .sage:     return NSColor(displayP3Red: 0.541, green: 0.796, blue: 0.71, alpha: 1.0)
        case .skyBlue:  return NSColor(displayP3Red: 0.443, green: 0.847, blue: 0.973, alpha: 1.0)
        case .cyan:     return NSColor(displayP3Red: 0.004, green: 0.906, blue: 1.0, alpha: 1.0)
        case .peach:    return NSColor(displayP3Red: 1.0, green: 0.8, blue: 0.604, alpha: 1.0)
        case .green:    return NSColor(displayP3Red: 0.122, green: 0.98, blue: 0.098, alpha: 1.0)
        case .teal:     return NSColor(displayP3Red: 0.0, green: 0.98, blue: 0.765, alpha: 1.0)
        case .yellow:   return NSColor(displayP3Red: 0.996, green: 0.875, blue: 0.267, alpha: 1.0)
        case .mint:     return NSColor(displayP3Red: 0.588, green: 1.0, blue: 0.655, alpha: 1.0)
        case .iceCyan:  return NSColor(displayP3Red: 0.451, green: 1.0, blue: 1.0, alpha: 1.0)
        case .white:    return NSColor(displayP3Red: 0.957, green: 0.957, blue: 0.957, alpha: 1.0)
        }
    }
}

// MARK: - Night mode option

enum NightModeOption: String, CaseIterable {
    case day = "Day"
    case night = "Night"
    case auto = "Auto"
}

// MARK: - Sunrise / Sunset calculator
//
// Реализация на основе упрощённого алгоритма NOAA (National Oceanic and Atmospheric Administration).
// Источник: https://gml.noaa.gov/grad/solcalc/solareqns.PDF
//
// Общий принцип:
//   Солнце восходит и заходит, когда его центр находится на 90.833° от зенита
//   (90° + поправка 0.833° на атмосферную рефракцию и видимый радиус диска).
//   Зная склонение Солнца (зависит от дня года) и широту наблюдателя,
//   можно вычислить часовой угол — время до/после солнечного полудня,
//   когда Солнце пересекает этот порог.
//
// Шаги алгоритма:
//   1. gamma (дробный год) — переводим день года в угол (радианы).
//      Используется как аргумент для всех дальнейших тригонометрических рядов.
//
//   2. Equation of Time (уравнение времени, минуты) — поправка между
//      средним солнечным временем и истинным. Учитывает эллиптичность
//      орбиты Земли и наклон оси. Отклонение ±16 минут в течение года.
//
//   3. Solar declination (склонение Солнца, радианы) — угол между
//      направлением на Солнце и плоскостью экватора. Меняется от −23.44°
//      (зимнее солнцестояние) до +23.44° (летнее). Определяет длину дня.
//
//   4. Hour angle (часовой угол, градусы) — угловое расстояние от солнечного
//      полудня до момента восхода/заката. Вычисляется через cos(HA):
//        cos(HA) = cos(90.833°) / (cos(lat) · cos(decl)) − tan(lat) · tan(decl)
//      Если |cos(HA)| > 1 — солнце не заходит (полярный день) или не восходит
//      (полярная ночь); в этом случае используем fallback.
//
//   5. Sunrise / Sunset (часы UTC) — солнечный полдень смещается на ±HA:
//        sunrise = (720 − 4·(lon + HA) − eqTime) / 60
//        sunset  = (720 − 4·(lon − HA) − eqTime) / 60
//      где 720 = полдень в минутах, 4 мин/градус = скорость вращения Земли.
//
//   6. Локальное время — прибавляем смещение часового пояса (включая DST).
//
// Точность: ±2 минуты для широт < 65°. Достаточно для переключения режимов.

/// Returns (sunrise, sunset) as fractional hours in the city's local time for a given date and coordinates.
private func solarTimes(lat: Double, lon: Double, tz: TimeZone, date: Date = Date()) -> (sunrise: Double, sunset: Double) {
    var calendar = Calendar.current
    calendar.timeZone = tz
    let dayOfYear = Double(calendar.ordinality(of: .day, in: .year, for: date) ?? 1)

    // Шаг 1: Дробный год (радианы) — позиция Земли на орбите
    let gamma = 2.0 * .pi / 365.0 * (dayOfYear - 1)

    // Шаг 2: Уравнение времени (минуты) — разница между средним и истинным солнечным временем.
    // Коэффициенты — ряд Фурье, аппроксимирующий эффект эксцентриситета орбиты и наклона оси.
    let eqTime = 229.18 * (0.000075
        + 0.001868 * cos(gamma)
        - 0.032077 * sin(gamma)
        - 0.014615 * cos(2 * gamma)
        - 0.040849 * sin(2 * gamma))

    // Шаг 3: Склонение Солнца (радианы) — угол Солнца над/под экватором.
    // Аналогичный ряд Фурье; максимум ≈ +0.409 рад (23.44°) в июне.
    let decl = 0.006918
        - 0.399912 * cos(gamma)
        + 0.070257 * sin(gamma)
        - 0.006758 * cos(2 * gamma)
        + 0.000907 * sin(2 * gamma)
        - 0.002697 * cos(3 * gamma)
        + 0.00148  * sin(3 * gamma)

    let latRad = lat * .pi / 180.0

    // Шаг 4: Часовой угол — при каком угле от полудня Солнце на горизонте (90.833°).
    let cosHA = (cos(90.833 * .pi / 180.0) / (cos(latRad) * cos(decl))) - tan(latRad) * tan(decl)

    // Полярный день/ночь — |cosHA| > 1, восход/закат не существует
    guard cosHA >= -1.0 && cosHA <= 1.0 else {
        return (sunrise: 6.0, sunset: 22.0)
    }

    let ha = acos(cosHA) * 180.0 / .pi  // градусы

    // Шаг 5–6: Время восхода/заката (UTC → локальное время города).
    // 720 мин = полдень UTC, 4 мин на градус долготы.
    let tzOffset = Double(tz.secondsFromGMT(for: date)) / 3600.0

    let sunrise = (720.0 - 4.0 * (lon + ha) - eqTime) / 60.0 + tzOffset
    let sunset  = (720.0 - 4.0 * (lon - ha) - eqTime) / 60.0 + tzOffset

    return (sunrise: sunrise, sunset: sunset)
}

struct Theme {
    let background: NSColor
    let tickColor: NSColor
    let numberColor: NSColor
    let handColor: NSColor
    let handHighlight: NSColor
    let handShadow: NSColor
    let centerDot: NSColor
    let secondHand: NSColor
    /// Цвет полоски люма поверх стрелок и отметок вместе с прозрачностью (nil = считается от цвета стрелок).
    var lumeStrip: NSColor? = nil

    static func named(_ name: ThemeName) -> Theme {
        switch name {
        case .white:
            return Theme(
                background: NSColor(displayP3Red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0),
                tickColor: NSColor(white: 0.15, alpha: 1.0),
                numberColor: NSColor(white: 0.15, alpha: 1.0),
                // Стальные стрелки и отметки со светлой полоской: почти белые на белом фоне держались только на тени.
                handColor: NSColor(red: 0.66, green: 0.68, blue: 0.70, alpha: 1.0),
                handHighlight: NSColor(white: 1.0, alpha: 0.6),
                handShadow: NSColor(white: 0.0, alpha: 0.20),
                centerDot: NSColor(white: 0.75, alpha: 1.0),
                secondHand: NSColor(red: 0.80, green: 0.12, blue: 0.12, alpha: 1.0),
                lumeStrip: NSColor(red: 0.90, green: 0.96, blue: 0.92, alpha: 0.55)
            )
        case .turquoise:
            return Theme(
                background: NSColor(displayP3Red: 0.69, green: 0.89, blue: 0.89, alpha: 1.0),
                tickColor: NSColor(red: 0.08, green: 0.24, blue: 0.28, alpha: 1.0),
                numberColor: NSColor(red: 0.08, green: 0.24, blue: 0.28, alpha: 1.0),
                handColor: NSColor(white: 0.91, alpha: 1.0),
                handHighlight: NSColor(white: 1.0, alpha: 0.6),
                handShadow: NSColor(white: 0.0, alpha: 0.15),
                centerDot: NSColor(white: 0.75, alpha: 1.0),
                secondHand: NSColor(red: 0.80, green: 0.12, blue: 0.12, alpha: 1.0)
            )
        case .glacier:
            return Theme(
                background: NSColor(displayP3Red: 0.659, green: 0.718, blue: 0.749, alpha: 1.0),
                tickColor: NSColor(red: 0.12, green: 0.16, blue: 0.20, alpha: 0.8),
                numberColor: NSColor(red: 0.12, green: 0.16, blue: 0.20, alpha: 1.0),
                handColor: NSColor(white: 0.91, alpha: 1.0),
                handHighlight: NSColor(white: 1.0, alpha: 0.6),
                handShadow: NSColor(white: 0.0, alpha: 0.15),
                centerDot: NSColor(white: 0.75, alpha: 1.0),
                secondHand: NSColor(red: 0.80, green: 0.12, blue: 0.12, alpha: 1.0)
            )
        case .ocean:
            return Theme(
                background: NSColor(displayP3Red: 0.055, green: 0.125, blue: 0.271, alpha: 1.0),
                tickColor: NSColor(displayP3Red: 0.50, green: 0.88, blue: 0.80, alpha: 0.7),
                numberColor: NSColor(displayP3Red: 0.50, green: 0.88, blue: 0.80, alpha: 0.9),
                handColor: NSColor(white: 0.93, alpha: 1.0),
                handHighlight: NSColor(white: 1.0, alpha: 0.5),
                handShadow: NSColor(white: 0.0, alpha: 0.4),
                centerDot: NSColor(white: 0.75, alpha: 1.0),
                secondHand: NSColor(red: 0.80, green: 0.12, blue: 0.12, alpha: 1.0)
            )
        case .tennis:
            return Theme(
                background: NSColor(displayP3Red: 0.0, green: 0.451, blue: 0.263, alpha: 1.0),
                tickColor: NSColor(red: 0.45, green: 0.72, blue: 0.35, alpha: 0.7),
                numberColor: NSColor(red: 0.75, green: 0.86, blue: 0.12, alpha: 1.0),
                handColor: NSColor(white: 0.93, alpha: 1.0),
                handHighlight: NSColor(white: 1.0, alpha: 0.5),
                handShadow: NSColor(white: 0.0, alpha: 0.35),
                centerDot: NSColor(white: 0.75, alpha: 1.0),
                secondHand: NSColor(red: 0.80, green: 0.12, blue: 0.12, alpha: 1.0)
            )
        case .signalBlue:
            return Theme(
                background: NSColor(displayP3Red: 0.0, green: 0.624, blue: 0.851, alpha: 1.0),
                tickColor: NSColor(white: 1.0, alpha: 0.65),
                numberColor: NSColor(white: 1.0, alpha: 0.85),
                handColor: NSColor(white: 0.93, alpha: 1.0),
                handHighlight: NSColor(white: 1.0, alpha: 0.5),
                handShadow: NSColor(white: 0.0, alpha: 0.3),
                centerDot: NSColor(white: 0.75, alpha: 1.0),
                secondHand: NSColor(red: 0.80, green: 0.12, blue: 0.12, alpha: 1.0)
            )
        case .salmon:
            return Theme(
                background: NSColor(displayP3Red: 0.890, green: 0.694, blue: 0.561, alpha: 1.0),
                tickColor: NSColor(red: 0.28, green: 0.13, blue: 0.08, alpha: 0.8),
                numberColor: NSColor(red: 0.28, green: 0.13, blue: 0.08, alpha: 1.0),
                handColor: NSColor(white: 0.91, alpha: 1.0),
                handHighlight: NSColor(white: 1.0, alpha: 0.6),
                handShadow: NSColor(white: 0.0, alpha: 0.15),
                centerDot: NSColor(white: 0.75, alpha: 1.0),
                secondHand: NSColor(red: 0.80, green: 0.12, blue: 0.12, alpha: 1.0)
            )
        case .yellow:
            return Theme(
                background: NSColor(displayP3Red: 0.949, green: 0.745, blue: 0.0, alpha: 1.0),
                tickColor: NSColor(red: 0.30, green: 0.16, blue: 0.0, alpha: 0.85),
                numberColor: NSColor(red: 0.30, green: 0.16, blue: 0.0, alpha: 1.0),
                handColor: NSColor(white: 0.91, alpha: 1.0),
                handHighlight: NSColor(white: 1.0, alpha: 0.6),
                handShadow: NSColor(white: 0.0, alpha: 0.15),
                centerDot: NSColor(white: 0.75, alpha: 1.0),
                secondHand: NSColor(red: 0.80, green: 0.12, blue: 0.12, alpha: 1.0)
            )
        case .beige:
            return Theme(
                background: NSColor(displayP3Red: 0.878, green: 0.808, blue: 0.624, alpha: 1.0),
                tickColor: NSColor(red: 0.25, green: 0.18, blue: 0.08, alpha: 0.8),
                numberColor: NSColor(red: 0.25, green: 0.18, blue: 0.08, alpha: 1.0),
                handColor: NSColor(white: 0.91, alpha: 1.0),
                handHighlight: NSColor(white: 1.0, alpha: 0.6),
                handShadow: NSColor(white: 0.0, alpha: 0.15),
                centerDot: NSColor(white: 0.75, alpha: 1.0),
                secondHand: NSColor(red: 0.80, green: 0.12, blue: 0.12, alpha: 1.0)
            )
        case .pistachio:
            return Theme(
                background: NSColor(displayP3Red: 0.714, green: 0.769, blue: 0.639, alpha: 1.0),
                tickColor: NSColor(red: 0.14, green: 0.20, blue: 0.10, alpha: 0.8),
                numberColor: NSColor(red: 0.14, green: 0.20, blue: 0.10, alpha: 1.0),
                handColor: NSColor(white: 0.91, alpha: 1.0),
                handHighlight: NSColor(white: 1.0, alpha: 0.6),
                handShadow: NSColor(white: 0.0, alpha: 0.15),
                centerDot: NSColor(white: 0.75, alpha: 1.0),
                secondHand: NSColor(red: 0.80, green: 0.12, blue: 0.12, alpha: 1.0)
            )
        case .lavender:
            return Theme(
                background: NSColor(displayP3Red: 0.765, green: 0.788, blue: 0.898, alpha: 1.0),
                tickColor: NSColor(red: 0.12, green: 0.12, blue: 0.28, alpha: 0.8),
                numberColor: NSColor(red: 0.12, green: 0.12, blue: 0.28, alpha: 1.0),
                handColor: NSColor(white: 0.91, alpha: 1.0),
                handHighlight: NSColor(white: 1.0, alpha: 0.6),
                handShadow: NSColor(white: 0.0, alpha: 0.15),
                centerDot: NSColor(white: 0.75, alpha: 1.0),
                secondHand: NSColor(red: 0.80, green: 0.12, blue: 0.12, alpha: 1.0)
            )
        case .rose:
            return Theme(
                background: NSColor(displayP3Red: 0.898, green: 0.757, blue: 0.796, alpha: 1.0),
                tickColor: NSColor(red: 0.28, green: 0.08, blue: 0.12, alpha: 0.8),
                numberColor: NSColor(red: 0.28, green: 0.08, blue: 0.12, alpha: 1.0),
                handColor: NSColor(white: 0.91, alpha: 1.0),
                handHighlight: NSColor(white: 1.0, alpha: 0.6),
                handShadow: NSColor(white: 0.0, alpha: 0.15),
                centerDot: NSColor(white: 0.75, alpha: 1.0),
                secondHand: NSColor(red: 0.80, green: 0.12, blue: 0.12, alpha: 1.0)
            )
        case .skyBlue:
            return Theme(
                background: NSColor(displayP3Red: 0.733, green: 0.851, blue: 0.941, alpha: 1.0),
                tickColor: NSColor(red: 0.22, green: 0.32, blue: 0.50, alpha: 0.7),
                numberColor: NSColor(red: 0.12, green: 0.20, blue: 0.38, alpha: 1.0),
                handColor: NSColor(white: 0.91, alpha: 1.0),
                handHighlight: NSColor(white: 1.0, alpha: 0.6),
                handShadow: NSColor(white: 0.0, alpha: 0.15),
                centerDot: NSColor(white: 0.75, alpha: 1.0),
                secondHand: NSColor(red: 0.80, green: 0.12, blue: 0.12, alpha: 1.0)
            )
        case .cream:
            return Theme(
                background: NSColor(displayP3Red: 0.859, green: 0.851, blue: 0.827, alpha: 1.0),
                tickColor: NSColor(red: 0.20, green: 0.18, blue: 0.14, alpha: 0.8),
                numberColor: NSColor(red: 0.20, green: 0.18, blue: 0.14, alpha: 1.0),
                handColor: NSColor(white: 0.91, alpha: 1.0),
                handHighlight: NSColor(white: 1.0, alpha: 0.6),
                handShadow: NSColor(white: 0.0, alpha: 0.15),
                centerDot: NSColor(white: 0.75, alpha: 1.0),
                secondHand: NSColor(red: 0.80, green: 0.12, blue: 0.12, alpha: 1.0)
            )
        case .slate:
            return Theme(
                background: NSColor(displayP3Red: 0.275, green: 0.278, blue: 0.290, alpha: 1.0),
                tickColor: NSColor(white: 0.75, alpha: 0.6),
                numberColor: NSColor(white: 0.85, alpha: 1.0),
                handColor: NSColor(white: 0.93, alpha: 1.0),
                handHighlight: NSColor(white: 1.0, alpha: 0.5),
                handShadow: NSColor(white: 0.0, alpha: 0.4),
                centerDot: NSColor(white: 0.75, alpha: 1.0),
                secondHand: NSColor(red: 0.80, green: 0.12, blue: 0.12, alpha: 1.0)
            )
        case .noir:
            return Theme(
                background: NSColor(displayP3Red: 0.055, green: 0.055, blue: 0.059, alpha: 1.0),
                tickColor: NSColor(white: 0.70, alpha: 0.6),
                numberColor: NSColor(white: 0.85, alpha: 1.0),
                handColor: NSColor(white: 0.93, alpha: 1.0),
                handHighlight: NSColor(white: 1.0, alpha: 0.4),
                handShadow: NSColor(white: 0.0, alpha: 0.5),
                centerDot: NSColor(white: 0.75, alpha: 1.0),
                secondHand: NSColor(red: 0.80, green: 0.12, blue: 0.12, alpha: 1.0)
            )
        }
    }
}

// MARK: - Movement type

enum MovementType: String, CaseIterable {
    case quartz = "Quartz"
    case mechanical = "Mechanical"
    case digital = "Digital"
}

// MARK: - Settings persistence

enum SettingsStore {
    static let changedNotification = Notification.Name("com.chronoface.settingsChanged")

    /// Shared plist в /Users/Shared/Chronoface/settings.plist - видим из App и Extension
    /// БЕЗ App Groups (которые triggerят TCC prompt каждое чтение/запись).
    /// App не sandboxed - пишет напрямую. Extension через temporary-exception entitlement.
    /// Подход скопирован у Aerial v4.
    static let sharedDir = "/Users/Shared/Chronoface"
    static let settingsFilePath = sharedDir + "/settings.plist"

    private static let queue = DispatchQueue(label: "com.chronoface.settings")
    private static var cache: [String: Any] = loadFromDisk()

    private static func loadFromDisk() -> [String: Any] {
        guard let dict = NSDictionary(contentsOfFile: settingsFilePath) as? [String: Any] else {
            return [:]
        }
        return dict
    }

    private static func writeToDisk() {
        let fm = FileManager.default
        if !fm.fileExists(atPath: sharedDir) {
            try? fm.createDirectory(atPath: sharedDir, withIntermediateDirectories: true)
        }
        (cache as NSDictionary).write(toFile: settingsFilePath, atomically: true)
    }

    /// Перезагружает cache с диска (вызывается из reloadSettings когда пришла
    /// DistributedNotification что settings изменились в другом процессе).
    static func reloadFromDisk() {
        queue.sync { cache = loadFromDisk() }
    }

    private static func get(_ key: String) -> Any? {
        queue.sync { cache[key] }
    }

    private static func set(_ value: Any?, key: String) {
        queue.sync {
            if let v = value {
                cache[key] = v
            } else {
                cache.removeValue(forKey: key)
            }
            writeToDisk()
        }
        postChange()
    }

    /// Уведомляет другие процессы (App ↔ Extension) что настройка изменилась.
    static func postChange() {
        DistributedNotificationCenter.default().postNotificationName(
            changedNotification,
            object: nil,
            userInfo: nil,
            deliverImmediately: true
        )
    }

    private static let themeKey = "ChronofaceTheme"
    private static let movementKey = "ChronofaceMovement"
    private static let showDateKey = "ChronofaceShowDate"

    static var currentTheme: ThemeName {
        get {
            if let raw = (get(themeKey) as? String),
               let name = ThemeName(rawValue: raw) {
                return name
            }
            return .turquoise
        }
        set {
            set(newValue.rawValue, key: themeKey)
        }
    }

    static var currentMovement: MovementType {
        get {
            if let raw = (get(movementKey) as? String),
               let m = MovementType(rawValue: raw) {
                return m
            }
            return .digital
        }
        set {
            set(newValue.rawValue, key: movementKey)
        }
    }

    static var showDate: Bool {
        get {
            if get(showDateKey) == nil {
                return true
            }
            return ((get(showDateKey) as? Bool) ?? false)
        }
        set {
            set(newValue, key: showDateKey)
        }
    }

    private static let showTempKey = "ChronofaceShowTemp"
    private static let cityKey = "ChronofaceCity"

    static var showTemperature: Bool {
        get {
            if get(showTempKey) == nil {
                return true
            }
            return ((get(showTempKey) as? Bool) ?? false)
        }
        set {
            set(newValue, key: showTempKey)
        }
    }

    /// Прежний ключ: название города из таблицы `cities`. Читается только для миграции
    /// в `location`, новые версии его не пишут.
    static var selectedCity: String {
        return (get(cityKey) as? String) ?? "Kyiv"
    }

    private static let locationKey = "ChronofaceLocation"

    /// Место для погоды и авторежима день/ночь: выбирается поиском в настройках или
    /// геопозицией в Chronoface.app, хранится словарём name/lat/lon/tz.
    /// Пока место не выбрано, берётся старый `ChronofaceCity` по таблице `cities`.
    static var location: LocationInfo {
        get {
            if let dict = get(locationKey) as? [String: Any],
               let name = dict["name"] as? String,
               let lat = dict["lat"] as? Double,
               let lon = dict["lon"] as? Double,
               let tz = dict["tz"] as? String {
                return LocationInfo(name: name, lat: lat, lon: lon, timeZoneID: tz)
            }
            let city = cities.first(where: { $0.name == selectedCity }) ?? cities[0]
            return LocationInfo(name: city.name, lat: city.lat, lon: city.lon, timeZoneID: city.tz.identifier)
        }
        set {
            let dict: [String: Any] = [
                "name": newValue.name,
                "lat": newValue.lat,
                "lon": newValue.lon,
                "tz": newValue.timeZoneID,
            ]
            set(dict, key: locationKey)
        }
    }

    private static let nightModeKey = "ChronofaceNightMode"
    private static let nightModeOptionKey = "ChronofaceNightModeOption"
    private static let lumeColorKey = "ChronofaceLumeColor"

    static var nightModeOption: NightModeOption {
        get {
            if let raw = (get(nightModeOptionKey) as? String),
               let opt = NightModeOption(rawValue: raw) {
                return opt
            }
            // Migrate from old bool setting
            if get(nightModeKey) != nil {
                return ((get(nightModeKey) as? Bool) ?? false) ? .night : .day
            }
            return .day
        }
        set {
            set(newValue.rawValue, key: nightModeOptionKey)
        }
    }

    static var lumeColor: LumeColorName {
        get {
            if let raw = (get(lumeColorKey) as? String),
               let c = LumeColorName(rawValue: raw) {
                return c
            }
            return .cyan
        }
        set {
            set(newValue.rawValue, key: lumeColorKey)
        }
    }

    private static let glowIntensityKey = "ChronofaceGlowIntensity"

    /// 0.0 … 1.0, default 0.7
    static var glowIntensity: CGFloat {
        get {
            if get(glowIntensityKey) == nil {
                return 0.7
            }
            return CGFloat(((get(glowIntensityKey) as? Double) ?? 0))
        }
        set {
            set(Double(newValue), key: glowIntensityKey)
        }
    }

    private static let useCustomBgKey = "ChronofaceUseCustomBackground"
    private static let dimAmountKey = "ChronofaceBackgroundDim"

    static var useCustomBackground: Bool {
        get { ((get(useCustomBgKey) as? Bool) ?? false) }
        set { set(newValue, key: useCustomBgKey) }
    }

    /// 0.0 … 0.8, default 0.4
    static var backgroundDim: CGFloat {
        get {
            if get(dimAmountKey) == nil {
                return 0.4
            }
            return CGFloat(((get(dimAmountKey) as? Double) ?? 0))
        }
        set {
            set(Double(newValue), key: dimAmountKey)
        }
    }

    private static let accentColorHexKey = "ChronofaceAccentColorHex"
    private static let digitsColorHexKey = "ChronofaceDigitsColorHex"
    private static let backgroundColorHexKey = "ChronofaceBackgroundColorHex"

    /// Свободный цвет стрелок + пилюль. nil = брать handColor из темы.
    static var accentColor: NSColor? {
        get { return loadHexColor(forKey: accentColorHexKey) }
        set { saveHexColor(newValue, forKey: accentColorHexKey) }
    }

    /// Свободный цвет цифр + минутных засечек + температуры. nil = брать из темы.
    static var digitsColor: NSColor? {
        get { return loadHexColor(forKey: digitsColorHexKey) }
        set { saveHexColor(newValue, forKey: digitsColorHexKey) }
    }

    /// Свободный цвет фона. nil = брать background из темы. Перекрывается custom bg image.
    static var backgroundColor: NSColor? {
        get { return loadHexColor(forKey: backgroundColorHexKey) }
        set { saveHexColor(newValue, forKey: backgroundColorHexKey) }
    }

    private static func loadHexColor(forKey key: String) -> NSColor? {
        guard let hex = (get(key) as? String) else { return nil }
        return NSColor(chronofaceHex: hex)
    }

    private static func saveHexColor(_ color: NSColor?, forKey key: String) {
        if let c = color {
            set(c.chronofaceHex, key: key)
        } else {
            set(nil, key: key)
        }
    }
}

// MARK: - NSColor hex helpers

fileprivate extension NSColor {
    /// "#RRGGBB" в sRGB. Пробуем несколько color space на случай если NSColorPanel
    /// возвращает HSB/Lab/calibrated - они могут не конвертироваться в первый попавшийся.
    var chronofaceHex: String {
        let rgb = self.usingColorSpace(.sRGB)
            ?? self.usingColorSpace(.deviceRGB)
            ?? self.usingColorSpace(.genericRGB)
            ?? self.usingColorSpace(.displayP3)
        guard let c = rgb else {
            // Fallback: hash объекта, чтобы кеш как минимум инвалидировался при смене инстанса.
            return "obj-\(ObjectIdentifier(self).hashValue)"
        }
        let r = max(0, min(1, c.redComponent))
        let g = max(0, min(1, c.greenComponent))
        let b = max(0, min(1, c.blueComponent))
        return String(format: "#%02X%02X%02X",
                      Int(round(r * 255)),
                      Int(round(g * 255)),
                      Int(round(b * 255)))
    }

    convenience init?(chronofaceHex: String) {
        var s = chronofaceHex
        if s.hasPrefix("#") { s.removeFirst() }
        guard s.count == 6, let v = UInt32(s, radix: 16) else { return nil }
        let r = CGFloat((v >> 16) & 0xFF) / 255.0
        let g = CGFloat((v >> 8) & 0xFF) / 255.0
        let b = CGFloat(v & 0xFF) / 255.0
        self.init(srgbRed: r, green: g, blue: b, alpha: 1.0)
    }
}

// MARK: - Custom background storage

enum BackgroundStore {
    /// Shared location: /Users/Shared/Chronoface/ - видим из App и Extension
    /// без TCC prompt'ов App Groups. App не sandboxed, Extension через
    /// temporary-exception entitlement. Подход скопирован у Aerial v4.
    static func directory() -> URL? {
        let dir = URL(fileURLWithPath: SettingsStore.sharedDir, isDirectory: true)
        let fm = FileManager.default
        if !fm.fileExists(atPath: dir.path) {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    static func backgroundFileURL() -> URL? {
        return directory()?.appendingPathComponent("background.jpg")
    }

    /// Возвращает URL волпейпера для главного экрана. На Sonoma+ может вернуть nil
    /// для динамических обоев либо файл, к которому screensaver-процессу нет доступа.
    static func currentWallpaperURL() -> URL? {
        guard let screen = NSScreen.main else { return nil }
        return NSWorkspace.shared.desktopImageURL(for: screen)
    }

    /// Целевой размер: пиксельный размер главного экрана (учитывает Retina).
    private static func targetPixelSize() -> NSSize {
        let screen = NSScreen.main ?? NSScreen.screens.first
        let pts = screen?.frame.size ?? NSSize(width: 2560, height: 1440)
        let scale = screen?.backingScaleFactor ?? 2.0
        return NSSize(width: pts.width * scale, height: pts.height * scale)
    }

    /// Копирует и ресайзит картинку под размер главного экрана (aspectFill, центр).
    /// Сохраняет как JPEG quality 0.9. Возвращает URL результата или nil.
    @discardableResult
    static func importImage(from sourceURL: URL) -> URL? {
        guard let dst = backgroundFileURL() else { return nil }
        guard let image = NSImage(contentsOf: sourceURL) else { return nil }

        let target = targetPixelSize()
        let src = image.size
        guard src.width > 0, src.height > 0 else { return nil }

        let scale = max(target.width / src.width, target.height / src.height)
        let drawn = NSSize(width: src.width * scale, height: src.height * scale)
        let originX = (target.width - drawn.width) / 2.0
        let originY = (target.height - drawn.height) / 2.0

        guard let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(target.width),
            pixelsHigh: Int(target.height),
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else { return nil }

        NSGraphicsContext.saveGraphicsState()
        guard let ctx = NSGraphicsContext(bitmapImageRep: bitmap) else {
            NSGraphicsContext.restoreGraphicsState()
            return nil
        }
        NSGraphicsContext.current = ctx
        ctx.imageInterpolation = .high
        image.draw(
            in: NSRect(x: originX, y: originY, width: drawn.width, height: drawn.height),
            from: .zero,
            operation: .copy,
            fraction: 1.0
        )
        NSGraphicsContext.restoreGraphicsState()

        guard let data = bitmap.representation(using: .jpeg, properties: [.compressionFactor: 0.9]) else {
            return nil
        }
        do {
            try data.write(to: dst, options: .atomic)
            return dst
        } catch {
            return nil
        }
    }

    static func loadCachedImage() -> NSImage? {
        guard let url = backgroundFileURL(),
              FileManager.default.fileExists(atPath: url.path),
              let data = try? Data(contentsOf: url) else {
            return nil
        }
        // Через NSImage(data:) - byPasses NSImage's URL cache (NSImage(contentsOf:)
        // может вернуть закэшированную версию когда файл изменился на диске).
        return NSImage(data: data)
    }
}

// MARK: - Location

/// Выбранное место: название для подписи на циферблате, координаты для погоды
/// и восхода/заката, IANA-идентификатор часового пояса.
struct LocationInfo: Equatable {
    let name: String
    let lat: Double
    let lon: Double
    let timeZoneID: String

    var timeZone: TimeZone { TimeZone(identifier: timeZoneID) ?? .current }

    /// Координаты проходят через plist, поэтому сравниваем с допуском, а не побитово.
    static func == (a: LocationInfo, b: LocationInfo) -> Bool {
        return a.name == b.name && a.timeZoneID == b.timeZoneID
            && abs(a.lat - b.lat) < 1e-6 && abs(a.lon - b.lon) < 1e-6
    }
}

/// Ошибка определения геопозиции. `settingsURL` открывает нужный раздел System Settings,
/// когда исправить проблему может только пользователь.
struct LocationLookupError: LocalizedError {
    let message: String
    var settingsURL: URL?

    var errorDescription: String? { message }
}

// MARK: - City database

/// Прежний фиксированный список городов: нужен только для миграции сохранённого
/// `ChronofaceCity` в `SettingsStore.location`.
struct CityInfo {
    let name: String
    let lat: Double
    let lon: Double
    let tz: TimeZone
}

let cities: [CityInfo] = [
    CityInfo(name: "Kyiv",         lat: 50.4501,  lon: 30.5234,   tz: TimeZone(identifier: "Europe/Kyiv")!),
    CityInfo(name: "Lviv",         lat: 49.8397,  lon: 24.0297,   tz: TimeZone(identifier: "Europe/Kyiv")!),
    CityInfo(name: "London",       lat: 51.5074,  lon: -0.1278,   tz: TimeZone(identifier: "Europe/London")!),
    CityInfo(name: "New York",     lat: 40.7128,  lon: -74.0060,  tz: TimeZone(identifier: "America/New_York")!),
    CityInfo(name: "Los Angeles",  lat: 34.0522,  lon: -118.2437, tz: TimeZone(identifier: "America/Los_Angeles")!),
    CityInfo(name: "Paris",        lat: 48.8566,  lon: 2.3522,    tz: TimeZone(identifier: "Europe/Paris")!),
    CityInfo(name: "Berlin",       lat: 52.5200,  lon: 13.4050,   tz: TimeZone(identifier: "Europe/Berlin")!),
    CityInfo(name: "Tokyo",        lat: 35.6762,  lon: 139.6503,  tz: TimeZone(identifier: "Asia/Tokyo")!),
    CityInfo(name: "Dubai",        lat: 25.2048,  lon: 55.2708,   tz: TimeZone(identifier: "Asia/Dubai")!),
    CityInfo(name: "Istanbul",     lat: 41.0082,  lon: 28.9784,   tz: TimeZone(identifier: "Europe/Istanbul")!),
    CityInfo(name: "Bangkok",      lat: 13.7563,  lon: 100.5018,  tz: TimeZone(identifier: "Asia/Bangkok")!),
    CityInfo(name: "Singapore",    lat: 1.3521,   lon: 103.8198,  tz: TimeZone(identifier: "Asia/Singapore")!),
    CityInfo(name: "Sydney",       lat: -33.8688, lon: 151.2093,  tz: TimeZone(identifier: "Australia/Sydney")!),
    CityInfo(name: "Toronto",      lat: 43.6532,  lon: -79.3832,  tz: TimeZone(identifier: "America/Toronto")!),
    CityInfo(name: "Barcelona",    lat: 41.3874,  lon: 2.1686,    tz: TimeZone(identifier: "Europe/Madrid")!),
    CityInfo(name: "Rome",         lat: 41.9028,  lon: 12.4964,   tz: TimeZone(identifier: "Europe/Rome")!),
    CityInfo(name: "Beijing",      lat: 39.9042,  lon: 116.4074,  tz: TimeZone(identifier: "Asia/Shanghai")!),
    CityInfo(name: "Seoul",        lat: 37.5665,  lon: 126.9780,  tz: TimeZone(identifier: "Asia/Seoul")!),
    CityInfo(name: "Tel Aviv",     lat: 32.0853,  lon: 34.7818,   tz: TimeZone(identifier: "Asia/Tel_Aviv")!),
    CityInfo(name: "Buenos Aires", lat: -34.6037, lon: -58.3816,  tz: TimeZone(identifier: "America/Argentina/Buenos_Aires")!),
    CityInfo(name: "Baku",         lat: 40.4093,  lon: 49.8671,   tz: TimeZone(identifier: "Asia/Baku")!),
    CityInfo(name: "Brussels",     lat: 50.8503,  lon: 4.3517,    tz: TimeZone(identifier: "Europe/Brussels")!),
]

// MARK: - City search

/// Поиск города в настройках через Open-Meteo geocoding (тот же сервис, что и погода,
/// без ключей). Результаты показываются в дочернем окне под полем: фокус остаётся
/// в поле, стрелки листают список, Enter выбирает, Esc отменяет.
final class CitySearchController: NSObject, NSSearchFieldDelegate, NSTableViewDataSource, NSTableViewDelegate {
    private struct Match {
        let id: Int
        let location: LocationInfo
        let detail: String
        let isEnglish: Bool
    }

    /// Ответы параллельных запросов на разных языках: URLSession отдаёт их с разных потоков.
    private final class SearchBatch {
        let lock = NSLock()
        var matches: [[Match]]
        var failures = 0

        init(languages: Int) {
            matches = Array(repeating: [], count: languages)
        }
    }

    let field: NSSearchField
    var onPick: ((LocationInfo) -> Void)?

    private var current: LocationInfo
    private var matches: [Match] = []
    private var emptyMessage: String?
    private var pendingSearch: DispatchWorkItem?
    private var activeBatch: SearchBatch?
    private var tasks: [URLSessionDataTask] = []
    private var keyMonitor: Any?
    private var panel: NSPanel?
    private let table = CityResultsTableView()

    /// Open-Meteo ищет по названиям на языке запроса: «Київ» находится только с `uk`.
    /// Поэтому нелатинский запрос дублируем на языки системы.
    private static let systemLanguages: [String] = {
        var codes: [String] = []
        for identifier in Locale.preferredLanguages {
            let code = String(identifier.prefix(while: { $0 != "-" && $0 != "_" })).lowercased()
            if !code.isEmpty, code != "en", !codes.contains(code) {
                codes.append(code)
            }
        }
        return Array(codes.prefix(2))
    }()

    init(frame: NSRect, current: LocationInfo) {
        self.current = current
        let searchField = CitySearchField(frame: frame)
        field = searchField
        super.init()

        searchField.onFocus = { [weak self] in
            self?.prepareForTyping()
        }
        field.placeholderString = "Search city"
        field.stringValue = current.name
        field.delegate = self
        field.target = self
        field.action = #selector(searchFieldAction(_:))

        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("city"))
        column.resizingMask = .autoresizingMask
        table.addTableColumn(column)
        table.headerView = nil
        table.style = .plain
        table.rowHeight = 22
        table.intercellSpacing = .zero
        table.backgroundColor = .clear
        table.dataSource = self
        table.delegate = self
        table.target = self
        table.action = #selector(resultClicked(_:))
    }

    deinit {
        removeKeyMonitor()
        cancelRequests()
        if let panel = panel {
            panel.parent?.removeChildWindow(panel)
            panel.orderOut(nil)
        }
    }

    func setCurrent(_ location: LocationInfo) {
        current = location
        if field.currentEditor() != nil {
            // Конец редактирования сам подставит новое название.
            field.window?.makeFirstResponder(nil)
        } else {
            field.stringValue = location.name
        }
    }

    // MARK: Editing

    private func prepareForTyping() {
        field.placeholderString = current.name
        field.stringValue = ""
    }

    func controlTextDidBeginEditing(_ obj: Notification) {
        installKeyMonitor()
    }

    func controlTextDidChange(_ obj: Notification) {
        pendingSearch?.cancel()
        cancelRequests()
        let query = trimmedQuery
        guard query.count >= 2 else {
            hideResults()
            return
        }
        let work = DispatchWorkItem { [weak self] in
            self?.search(query)
        }
        pendingSearch = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: work)
    }

    func controlTextDidEndEditing(_ obj: Notification) {
        removeKeyMonitor()
        pendingSearch?.cancel()
        cancelRequests()
        hideResults()
        field.placeholderString = "Search city"
        field.stringValue = current.name
    }

    @objc private func searchFieldAction(_ sender: NSSearchField) {
        // Крестик очистки не присылает controlTextDidChange.
        guard trimmedQuery.isEmpty else { return }
        pendingSearch?.cancel()
        cancelRequests()
        hideResults()
    }

    private var trimmedQuery: String {
        return field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Клавиши ловим локальным монитором, а не через doCommandBy: иначе Enter раньше
    /// поля перехватывает кнопка OK с keyEquivalent "\r".
    private func installKeyMonitor() {
        guard keyMonitor == nil else { return }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self, event.window === self.field.window, self.field.currentEditor() != nil else {
                return event
            }
            return self.handleKey(event) ? nil : event
        }
    }

    private func removeKeyMonitor() {
        guard let monitor = keyMonitor else { return }
        NSEvent.removeMonitor(monitor)
        keyMonitor = nil
    }

    private func handleKey(_ event: NSEvent) -> Bool {
        let hasResults = panel?.isVisible == true && !matches.isEmpty
        switch event.keyCode {
        case 125, 126: // ↓ ↑
            guard hasResults else { return false }
            moveSelection(by: event.keyCode == 125 ? 1 : -1)
            return true
        case 36, 76: // Return, Enter
            if hasResults {
                pick(max(table.selectedRow, 0))
                return true
            }
            // Ответ ещё не пришёл: ищем сразу, а не закрываем окно кнопкой OK.
            let query = trimmedQuery
            guard query.count >= 2 else { return false }
            pendingSearch?.cancel()
            search(query)
            return true
        case 53: // Esc
            field.window?.makeFirstResponder(nil)
            return true
        default:
            return false
        }
    }

    // MARK: Search

    private func search(_ query: String) {
        cancelRequests()
        let nonLatin = query.unicodeScalars.contains { $0.value > 0x024F && $0.properties.isAlphabetic }
        let languages = ["en"] + (nonLatin ? CitySearchController.systemLanguages : [])
        let batch = SearchBatch(languages: languages.count)
        activeBatch = batch
        let group = DispatchGroup()

        for (index, language) in languages.enumerated() {
            var components = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")
            components?.queryItems = [
                URLQueryItem(name: "name", value: query),
                URLQueryItem(name: "count", value: "12"),
                URLQueryItem(name: "language", value: language),
                URLQueryItem(name: "format", value: "json"),
            ]
            guard let url = components?.url else { continue }
            group.enter()
            let task = URLSession.shared.dataTask(with: url) { data, _, _ in
                let parsed = data.flatMap { CitySearchController.parseMatches($0, language: language) }
                batch.lock.lock()
                if let parsed = parsed {
                    batch.matches[index] = parsed
                } else {
                    batch.failures += 1
                }
                batch.lock.unlock()
                group.leave()
            }
            tasks.append(task)
            task.resume()
        }

        group.notify(queue: .main) { [weak self] in
            // Пока ждали ответ, запрос сменился или редактирование закончилось.
            guard let self = self, self.activeBatch === batch, self.field.currentEditor() != nil else { return }
            // Один id приходит с разных языков, а одноимённые сёла одного региона
            // в списке всё равно не отличить: оставляем первое.
            var seenIDs = Set<Int>()
            var seenLabels = Set<String>()
            let unique = batch.matches.joined().filter { match in
                seenIDs.insert(match.id).inserted && seenLabels.insert(match.location.name + "|" + match.detail).inserted
            }
            self.matches = Array(unique.prefix(8))
            if self.matches.isEmpty {
                self.emptyMessage = batch.failures == languages.count ? "Search is unavailable offline" : "No matching cities"
            }
            self.showResults()
        }
    }

    private static func parseMatches(_ data: Data, language: String) -> [Match]? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        let items = json["results"] as? [[String: Any]] ?? []
        return items.compactMap { item -> Match? in
            guard let id = item["id"] as? Int,
                  let name = item["name"] as? String,
                  let lat = item["latitude"] as? Double,
                  let lon = item["longitude"] as? Double,
                  let timeZoneID = item["timezone"] as? String else {
                return nil
            }
            let detail = [item["admin1"] as? String, item["country"] as? String]
                .compactMap { $0 }
                .filter { !$0.isEmpty && $0 != name }
                .joined(separator: ", ")
            return Match(id: id,
                         location: LocationInfo(name: name, lat: lat, lon: lon, timeZoneID: timeZoneID),
                         detail: detail,
                         isEnglish: language == "en")
        }
    }

    private func cancelRequests() {
        activeBatch = nil
        tasks.forEach { $0.cancel() }
        tasks.removeAll()
    }

    // MARK: Picking

    private func pick(_ row: Int) {
        guard matches.indices.contains(row) else { return }
        let match = matches[row]
        // Сначала запоминаем выбор: конец редактирования подставит в поле уже его.
        current = match.location
        field.window?.makeFirstResponder(nil)
        if match.isEnglish {
            onPick?(match.location)
        } else {
            resolveEnglishName(match) { [weak self] location in
                self?.onPick?(location)
            }
        }
    }

    /// Шрифт циферблата (Futura) без кириллицы и CJK, поэтому для подписи берём
    /// английское название, даже если место нашли по запросу на другом языке.
    private func resolveEnglishName(_ match: Match, completion: @escaping (LocationInfo) -> Void) {
        var components = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/get")
        components?.queryItems = [
            URLQueryItem(name: "id", value: String(match.id)),
            URLQueryItem(name: "language", value: "en"),
        ]
        guard let url = components?.url else {
            completion(match.location)
            return
        }
        URLSession.shared.dataTask(with: url) { data, _, _ in
            var name = match.location.name
            if let data = data,
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let english = json["name"] as? String, !english.isEmpty {
                name = english
            }
            let location = LocationInfo(name: name, lat: match.location.lat, lon: match.location.lon,
                                        timeZoneID: match.location.timeZoneID)
            DispatchQueue.main.async {
                completion(location)
            }
        }.resume()
    }

    // MARK: Results list

    private func showResults() {
        guard let window = field.window else { return }
        let panel = self.panel ?? makePanel()
        self.panel = panel

        let height = CGFloat(max(matches.count, 1)) * table.rowHeight + 8
        let fieldFrame = window.convertToScreen(field.convert(field.bounds, to: nil))
        panel.setFrame(NSRect(x: fieldFrame.minX, y: fieldFrame.minY - height - 4,
                              width: max(fieldFrame.width, 300), height: height), display: false)
        table.reloadData()
        table.sizeLastColumnToFit()
        if !matches.isEmpty {
            table.selectRowIndexes(IndexSet(integer: 0), byExtendingSelection: false)
        }
        if panel.parent == nil {
            window.addChildWindow(panel, ordered: .above)
        }
        panel.orderFront(nil)
    }

    private func hideResults() {
        guard let panel = panel, panel.isVisible else { return }
        panel.parent?.removeChildWindow(panel)
        panel.orderOut(nil)
    }

    private func makePanel() -> NSPanel {
        let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 300, height: 100),
                            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.isReleasedWhenClosed = false
        panel.hasShadow = true
        panel.isOpaque = false
        panel.backgroundColor = .clear

        let background = NSVisualEffectView(frame: NSRect(x: 0, y: 0, width: 300, height: 100))
        background.material = .menu
        background.state = .active
        background.wantsLayer = true
        background.layer?.cornerRadius = 6
        background.layer?.masksToBounds = true
        panel.contentView = background

        let scroll = NSScrollView(frame: background.bounds.insetBy(dx: 0, dy: 4))
        scroll.autoresizingMask = [.width, .height]
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = false
        scroll.documentView = table
        background.addSubview(scroll)
        return panel
    }

    // MARK: NSTableViewDataSource, NSTableViewDelegate

    func numberOfRows(in tableView: NSTableView) -> Int {
        return matches.isEmpty ? 1 : matches.count
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let identifier = NSUserInterfaceItemIdentifier("cityCell")
        let cell: NSTableCellView
        if let reused = tableView.makeView(withIdentifier: identifier, owner: nil) as? NSTableCellView {
            cell = reused
        } else {
            cell = NSTableCellView(frame: NSRect(x: 0, y: 0, width: tableView.bounds.width, height: tableView.rowHeight))
            cell.identifier = identifier
            let label = NSTextField(labelWithString: "")
            label.lineBreakMode = .byTruncatingTail
            label.frame = NSRect(x: 8, y: 3, width: cell.bounds.width - 16, height: 16)
            label.autoresizingMask = [.width]
            cell.addSubview(label)
            cell.textField = label
        }

        let text = NSMutableAttributedString()
        if matches.isEmpty {
            text.append(NSAttributedString(string: emptyMessage ?? "", attributes: [
                .font: NSFont.systemFont(ofSize: 13),
                .foregroundColor: NSColor.secondaryLabelColor,
            ]))
        } else {
            let match = matches[row]
            text.append(NSAttributedString(string: match.location.name, attributes: [
                .font: NSFont.systemFont(ofSize: 13),
                .foregroundColor: NSColor.labelColor,
            ]))
            if !match.detail.isEmpty {
                text.append(NSAttributedString(string: "  " + match.detail, attributes: [
                    .font: NSFont.systemFont(ofSize: 11),
                    .foregroundColor: NSColor.secondaryLabelColor,
                ]))
            }
        }
        cell.textField?.attributedStringValue = text
        return cell
    }

    func tableView(_ tableView: NSTableView, shouldSelectRow row: Int) -> Bool {
        return !matches.isEmpty
    }

    @objc private func resultClicked(_ sender: NSTableView) {
        pick(sender.clickedRow)
    }

    private func moveSelection(by delta: Int) {
        let row = min(max(table.selectedRow + delta, 0), matches.count - 1)
        table.selectRowIndexes(IndexSet(integer: row), byExtendingSelection: false)
        table.scrollRowToVisible(row)
    }
}

/// При фокусе поле очищается, а название текущего города уходит в placeholder:
/// новый запрос не надо дописывать к старому названию. Фокус принимается только
/// от пользователя (клик или Tab): при первом показе окно само ставит фокус
/// в первое текстовое поле, и настройки открывались бы с пустым полем поиска.
private final class CitySearchField: NSSearchField {
    var onFocus: (() -> Void)?

    override func becomeFirstResponder() -> Bool {
        guard let event = NSApp?.currentEvent, event.type == .leftMouseDown || event.type == .keyDown else {
            return false
        }
        onFocus?()
        return super.becomeFirstResponder()
    }
}

/// Список результатов живёт в окне, которое не становится key: принимаем первый
/// же клик, иначе он уйдёт на активацию окна.
private final class CityResultsTableView: NSTableView {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        return true
    }
}

// MARK: - Main screensaver view

class ChronofaceRendererView: NSView {

    let isPreview: Bool
    private var animationTimer: Timer?
    private var animationTimeInterval: TimeInterval = 1.0 / 24.0


    private(set) var theme: Theme
    private(set) var movement: MovementType
    private(set) var showDate: Bool
    private(set) var showTemperature: Bool
    private(set) var nightModeOption: NightModeOption
    private(set) var lumeColorName: LumeColorName
    private(set) var glowIntensity: CGFloat
    private(set) var useCustomBackground: Bool
    private(set) var backgroundDim: CGFloat
    private(set) var accentColor: NSColor?
    private(set) var digitsColor: NSColor?
    private(set) var backgroundColor: NSColor?
    private var customBackgroundImage: NSImage?
    private var customBackgroundVersion: Int = 0

    private weak var nightSegmentControl: NSSegmentedControl?
    private weak var glowSliderControl: NSSlider?
    private weak var accentColorWell: NSColorWell?
    private weak var digitsColorWell: NSColorWell?
    private weak var backgroundColorWell: NSColorWell?
    private var citySearch: CitySearchController?

    /// Определение геопозиции для кнопки «My Location». Задаёт Chronoface.app, где есть
    /// CoreLocation; в extension остаётся nil, и кнопка не показывается.
    static var locationProvider: ((@escaping (Result<LocationInfo, Error>) -> Void) -> Void)?

    // Cached static layer: everything that doesn't move frame-to-frame
    // (фон, картинка, тики, цифры, окошко даты, температура).
    private var staticLayer: CGImage?
    private var staticLayerKey: StaticLayerKey?

    // Hand sprites: пре-рендеренные стрелки с уже запечённой тенью / lume-свечением.
    // Это убирает шадоу-блюр из горячего пути (он идёт через Metal-кернел на GPU).
    private struct HandSprite {
        let image: CGImage
        let spriteSize: CGSize  // в point-юнитах (как в bounds)
        let pivotY: CGFloat     // расстояние от нижнего края спрайта до точки вращения
    }

    private struct HandSpritesKey: Equatable {
        let radius: CGFloat
        let theme: String
        let lume: String
        let night: Bool
        let glow: CGFloat
        let scale: CGFloat
        let accentColor: String  // единый цвет hands + pills
    }

    private var hourSprite: HandSprite?
    private var minuteSprite: HandSprite?
    private var handSpritesKey: HandSpritesKey?

    private struct StaticLayerKey: Equatable {
        let width: CGFloat
        let height: CGFloat
        let scale: CGFloat
        let theme: String
        let lume: String
        let night: Bool
        let showDate: Bool
        let dayNumber: Int
        let showTemp: Bool
        let tempText: String
        let glow: CGFloat
        let useCustomBg: Bool
        let dim: CGFloat
        let bgVersion: Int
        let accentColor: String  // hands + pills
        let digitsColor: String  // numbers + minute ticks
        let backgroundColor: String  // фон
    }

    /// Effective night mode: resolves `.auto` using sunrise/sunset for the selected location.
    /// Кешируется поминутно: solar trig дорогое, считать на каждом из ~30 кадров/сек незачем.
    private var nightModeCache: (minute: Int, value: Bool)?
    private var isNightMode: Bool {
        // Кастомный фон форсит дневной режим: ночная подсветка с lume-цветом
        // не имеет смысла поверх пользовательской картинки.
        if useCustomBackground { return false }
        switch nightModeOption {
        case .day:   return false
        case .night: return true
        case .auto:
            let nowEpoch = Date().timeIntervalSince1970
            let minute = Int(nowEpoch / 60.0)
            if let cache = nightModeCache, cache.minute == minute {
                return cache.value
            }
            let location = SettingsStore.location
            let times = solarTimes(lat: location.lat, lon: location.lon, tz: location.timeZone)
            var calendar = Calendar.current
            calendar.timeZone = location.timeZone
            let now = Date()
            let hour = Double(calendar.component(.hour, from: now))
                     + Double(calendar.component(.minute, from: now)) / 60.0
            let value = hour < times.sunrise || hour >= times.sunset
            nightModeCache = (minute, value)
            return value
        }
    }

    /// Accent: единый цвет стрелок + пилюль (часовых меток). Hands и Pills всегда совпадают.
    private var effectiveAccentColor: NSColor {
        return accentColor ?? theme.handColor
    }

    /// Цвет цифр (часовых и минутных) + минутных засечек + температуры.
    private var effectiveDigitsColor: NSColor {
        return digitsColor ?? theme.numberColor
    }

    /// Цвет минутных засечек. По умолчанию theme.tickColor; при override - digits color.
    private var effectiveTickColor: NSColor {
        return digitsColor ?? theme.tickColor
    }

    /// Цвет фона. nil-override = theme.background.
    private var effectiveBackgroundColor: NSColor {
        return backgroundColor ?? theme.background
    }

    /// Цвет "lume-полосок" поверх стрелок и пилюль. Даёт эффект тонкой "фосфорной"
    /// линии в центре стрелки/метки.
    /// - Для белых/серых стрелок: натуральный greenish Super-LumiNova C3 оттенок
    ///   (затемнённый вариант accent для белого = серый, что не похоже на lume).
    /// - Для цветного accent: затемнённая версия accent в той же палитре.
    private var effectiveLumeStripColor: NSColor {
        // Полоска темы действует, пока пользователь не задал свой accent.
        if accentColor == nil, let strip = theme.lumeStrip {
            return strip
        }
        let base = effectiveAccentColor.usingColorSpace(.deviceRGB) ?? effectiveAccentColor
        if base.saturationComponent < 0.15 && base.brightnessComponent > 0.85 {
            return NSColor(red: 0.78, green: 0.90, blue: 0.72, alpha: 0.275)
        }
        return (base.blended(withFraction: 0.35, of: .black) ?? base).withAlphaComponent(0.275)
    }

    // Weather data
    private var currentTemperature: String?
    private var currentCity: String?
    /// Место, для которого загружена или загружается температура.
    private var weatherLocation: LocationInfo?
    private var lastWeatherFetch: Date?
    private var isFetchingWeather = false

    // MARK: - Initialization

    init(frame: NSRect, isPreview: Bool) {
        self.isPreview = isPreview
        theme = Theme.named(SettingsStore.currentTheme)
        movement = SettingsStore.currentMovement
        showDate = SettingsStore.showDate
        showTemperature = SettingsStore.showTemperature
        nightModeOption = SettingsStore.nightModeOption
        lumeColorName = SettingsStore.lumeColor
        glowIntensity = SettingsStore.glowIntensity
        useCustomBackground = SettingsStore.useCustomBackground
        backgroundDim = SettingsStore.backgroundDim
        accentColor = SettingsStore.accentColor
        digitsColor = SettingsStore.digitsColor
        backgroundColor = SettingsStore.backgroundColor
        customBackgroundImage = SettingsStore.useCustomBackground ? BackgroundStore.loadCachedImage() : nil
        super.init(frame: frame)
        animationTimeInterval = ChronofaceRendererView.animationInterval(for: SettingsStore.currentMovement)

        // Слушаем cross-process notification: когда App меняет настройку, мы
        // перечитываем SettingsStore + invalidate caches + перерисовываем preview.
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(settingsChangedExternally),
            name: SettingsStore.changedNotification,
            object: nil
        )
    }

    deinit {
        DistributedNotificationCenter.default().removeObserver(self)
    }

    @objc private func settingsChangedExternally() {
        DispatchQueue.main.async { [weak self] in
            self?.reloadSettings()
        }
    }

    /// Перечитывает все настройки из SettingsStore и помечает view к перерисовке.
    /// Вызывается и при cross-process change, и из @objc setters внутри Settings UI.
    func reloadSettings() {
        SettingsStore.reloadFromDisk()
        theme = Theme.named(SettingsStore.currentTheme)
        movement = SettingsStore.currentMovement
        showDate = SettingsStore.showDate
        showTemperature = SettingsStore.showTemperature
        nightModeOption = SettingsStore.nightModeOption
        lumeColorName = SettingsStore.lumeColor
        glowIntensity = SettingsStore.glowIntensity
        useCustomBackground = SettingsStore.useCustomBackground
        backgroundDim = SettingsStore.backgroundDim
        accentColor = SettingsStore.accentColor
        digitsColor = SettingsStore.digitsColor
        backgroundColor = SettingsStore.backgroundColor
        customBackgroundImage = useCustomBackground ? BackgroundStore.loadCachedImage() : nil
        customBackgroundVersion &+= 1
        // Место могли сменить в другом процессе: пересчитать день/ночь и погоду.
        nightModeCache = nil
        if let shown = weatherLocation, shown != SettingsStore.location {
            locationDidChange()
        }
        let newInterval = ChronofaceRendererView.animationInterval(for: movement)
        if newInterval != animationTimeInterval {
            animationTimeInterval = newInterval
            if animationTimer != nil {
                stopAnimation()
                startAnimation()
            }
        }
        invalidateColorCaches()
        setNeedsDisplay(bounds)
    }

    /// Адаптивная частота: Quartz и Mechanical не нуждаются в 30 FPS, секундная стрелка
    /// у них дискретная. Digital оставляем плавным, но 24 FPS визуально неотличим от 30.
    private static func animationInterval(for movement: MovementType) -> TimeInterval {
        switch movement {
        case .quartz: return 1.0 / 2.0      // двойная частота от тика, чтобы не было фазового сдвига
        case .mechanical: return 1.0 / 24.0 // 8 beats/sec: 10 FPS давал биты по 100/200 мс (рывки), 24 = 3 кадра на бит
        case .digital: return 1.0 / 24.0    // плавный sweep, 24 FPS неотличим от 30
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func applyTheme(_ name: ThemeName) {
        SettingsStore.currentTheme = name
        theme = Theme.named(name)
        setNeedsDisplay(bounds)
    }

    // MARK: - Lifecycle

    func startAnimation() {
        guard animationTimer == nil else { return }
        animationTimer = Timer.scheduledTimer(withTimeInterval: animationTimeInterval, repeats: true) { [weak self] _ in
            self?.animateOneFrame()
        }
        if showTemperature {
            fetchWeatherIfNeeded()
        }
    }

    func stopAnimation() {
        animationTimer?.invalidate()
        animationTimer = nil
    }

    /// Строит свежий contentView с кнопками, target которых указывает на текущий self.
    /// Возвращает view + желаемый размер окна.
    func buildConfigureContent() -> (NSView, NSSize) {
        let cols = 8
        let circleSize: CGFloat = 36
        let lumeCircleSize: CGFloat = 20
        let hSpacing: CGFloat = 10
        let lumeHSpacing: CGFloat = 3
        let labelHeight: CGFloat = 12
        let marginX: CGFloat = 24
        let gap: CGFloat = 18
        let windowWidth = marginX * 2 + CGFloat(cols) * circleSize + CGFloat(cols - 1) * hSpacing

        // Layout from bottom: OK, BgDim, BgButtons, Movement, City, Checkboxes,
        //   DigitsRow, AccentRow, LumeRow, Glow, NightMode, Row1, Row0, ThemeLabel.
        let okH: CGFloat = 28, movH: CGFloat = 24, cityH: CGFloat = 26, cbH: CGFloat = 20, themeH: CGFloat = 20
        let nightH: CGFloat = 28, lumeRowH: CGFloat = lumeCircleSize, glowH: CGFloat = 24
        let bgButtonsH: CGFloat = 24, bgDimH: CGFloat = 22
        // Все три color well (Hands / Digits / Background) в одну строку.
        let colorsRowH: CGFloat = 22
        let rowH = circleSize + 1 + labelHeight
        let windowHeight = 10 + okH + gap + bgDimH + gap + bgButtonsH + gap + movH + gap + cityH + gap + cbH + gap + colorsRowH + gap + lumeRowH + gap + glowH + gap + nightH + gap + rowH + gap + rowH + gap + themeH + 10

        let contentView = NSView(frame: NSRect(x: 0, y: 0, width: windowWidth, height: windowHeight))

        // Positions from bottom up
        let okY: CGFloat = 10
        let bgDimY = okY + okH + gap
        let bgButtonsY = bgDimY + bgDimH + gap
        let movY = bgButtonsY + bgButtonsH + gap
        let cityY = movY + movH + gap
        let cbY = cityY + cityH + gap
        let colorsRowY = cbY + cbH + gap
        let lumeRowY = colorsRowY + colorsRowH + gap
        let glowY = lumeRowY + lumeRowH + gap
        let nightY = glowY + glowH + gap
        let row1LabelY = nightY + nightH + gap
        let row1CircleY = row1LabelY + labelHeight + 1
        let row0LabelY = row1CircleY + circleSize + gap
        let row0CircleY = row0LabelY + labelHeight + 1
        let themeLabelY = row0CircleY + circleSize + gap

        // Theme label
        let label = NSTextField(labelWithString: "Theme:")
        label.font = NSFont.systemFont(ofSize: 13, weight: .medium)
        label.frame = NSRect(x: 20, y: themeLabelY, width: 380, height: themeH)
        contentView.addSubview(label)

        // Theme circles — 2 rows of 8
        let allThemes = ThemeName.allCases
        let rowWidth = CGFloat(cols) * circleSize + CGFloat(cols - 1) * hSpacing
        let startX = (windowWidth - rowWidth) / 2
        let circleYForRow = [row0CircleY, row1CircleY]
        let labelYForRow = [row0LabelY, row1LabelY]

        for (i, name) in allThemes.enumerated() {
            let t = Theme.named(name)
            let col = i % cols
            let row = i / cols
            let x = startX + CGFloat(col) * (circleSize + hSpacing)

            let button = NSButton(frame: NSRect(x: x, y: circleYForRow[row], width: circleSize, height: circleSize))
            button.bezelStyle = .regularSquare
            button.isBordered = false
            button.title = ""
            button.tag = i
            button.target = self
            button.action = #selector(themeButtonClicked(_:))
            button.wantsLayer = true
            button.layer?.cornerRadius = circleSize / 2
            button.layer?.backgroundColor = t.background.cgColor
            button.layer?.borderWidth = name == SettingsStore.currentTheme ? 3 : 1
            button.layer?.borderColor = name == SettingsStore.currentTheme
                ? NSColor.controlAccentColor.cgColor
                : NSColor.separatorColor.cgColor
            contentView.addSubview(button)

            let nameLabel = NSTextField(labelWithString: name.rawValue)
            nameLabel.font = NSFont.systemFont(ofSize: 8)
            nameLabel.alignment = .center
            nameLabel.frame = NSRect(x: x - 6, y: labelYForRow[row], width: circleSize + 12, height: labelHeight)
            contentView.addSubview(nameLabel)
        }

        // Night mode segmented control (sun/moon)
        let nightLabel = NSTextField(labelWithString: "Mode:")
        nightLabel.font = NSFont.systemFont(ofSize: 13, weight: .medium)
        nightLabel.frame = NSRect(x: 20, y: nightY + 4, width: 50, height: 20)
        contentView.addSubview(nightLabel)

        let nightSegment = NSSegmentedControl(labels: ["Day", "Night", "Auto"],
                                               trackingMode: .selectOne,
                                               target: self,
                                               action: #selector(nightModeChanged(_:)))
        nightSegment.frame = NSRect(x: 75, y: nightY, width: 180, height: nightH)
        if SettingsStore.useCustomBackground {
            // Кастомный фон форсит Day; сегмент только показывает это, действия игнорируются.
            nightSegment.selectedSegment = 0
            nightSegment.isEnabled = false
        } else {
            nightSegment.selectedSegment = NightModeOption.allCases.firstIndex(of: SettingsStore.nightModeOption) ?? 0
        }
        contentView.addSubview(nightSegment)
        self.nightSegmentControl = nightSegment

        // Lume color label
        let lumeLabel = NSTextField(labelWithString: "Lume:")
        lumeLabel.font = NSFont.systemFont(ofSize: 13, weight: .medium)
        lumeLabel.frame = NSRect(x: 20, y: lumeRowY + (lumeCircleSize - 20) / 2, width: 50, height: 20)
        contentView.addSubview(lumeLabel)

        // Lume color circles
        let allLumeColors = LumeColorName.allCases
        let lumeCols = allLumeColors.count
        let lumeRowWidth = CGFloat(lumeCols) * lumeCircleSize + CGFloat(lumeCols - 1) * lumeHSpacing
        let lumeStartX = max(75, (windowWidth - lumeRowWidth) / 2)

        for (i, lumeName) in allLumeColors.enumerated() {
            let x = lumeStartX + CGFloat(i) * (lumeCircleSize + lumeHSpacing)
            let button = NSButton(frame: NSRect(x: x, y: lumeRowY, width: lumeCircleSize, height: lumeCircleSize))
            button.bezelStyle = .regularSquare
            button.isBordered = false
            button.title = ""
            button.tag = 1000 + i // offset to distinguish from theme buttons
            button.target = self
            button.action = #selector(lumeColorClicked(_:))
            button.wantsLayer = true
            button.layer?.cornerRadius = lumeCircleSize / 2
            button.layer?.backgroundColor = lumeName.color.cgColor
            button.layer?.borderWidth = lumeName == SettingsStore.lumeColor ? 3 : 1
            button.layer?.borderColor = lumeName == SettingsStore.lumeColor
                ? NSColor.controlAccentColor.cgColor
                : NSColor.separatorColor.cgColor
            contentView.addSubview(button)
        }

        // Glow intensity slider
        let glowLabel = NSTextField(labelWithString: "Glow:")
        glowLabel.font = NSFont.systemFont(ofSize: 13, weight: .medium)
        glowLabel.frame = NSRect(x: 20, y: glowY + 2, width: 50, height: 20)
        contentView.addSubview(glowLabel)

        let glowSlider = NSSlider(value: Double(SettingsStore.glowIntensity),
                                   minValue: 0.0, maxValue: 1.0,
                                   target: self, action: #selector(glowIntensityChanged(_:)))
        glowSlider.frame = NSRect(x: 75, y: glowY, width: windowWidth - 95, height: glowH)
        contentView.addSubview(glowSlider)
        self.glowSliderControl = glowSlider

        // Три color well в одну строку: Hands (стрелки + пилюли), Digits (цифры + засечки + температура), Bg (фон).
        let wellSize = NSSize(width: 56, height: colorsRowH)
        let wellLabelY = colorsRowY + 2

        // Hands
        let accentLabel = NSTextField(labelWithString: "Hands:")
        accentLabel.font = NSFont.systemFont(ofSize: 12, weight: .medium)
        accentLabel.frame = NSRect(x: 20, y: wellLabelY, width: 50, height: 18)
        contentView.addSubview(accentLabel)

        let accentWell = NSColorWell(frame: NSRect(x: 70, y: colorsRowY, width: wellSize.width, height: wellSize.height))
        accentWell.color = SettingsStore.accentColor ?? theme.handColor
        accentWell.isContinuous = true
        if #available(macOS 13.0, *) {
            accentWell.colorWellStyle = .default
        }
        accentWell.target = self
        accentWell.action = #selector(accentColorWellChanged(_:))
        contentView.addSubview(accentWell)
        self.accentColorWell = accentWell

        // Digits
        let digitsLabel = NSTextField(labelWithString: "Digits:")
        digitsLabel.font = NSFont.systemFont(ofSize: 12, weight: .medium)
        digitsLabel.frame = NSRect(x: 145, y: wellLabelY, width: 50, height: 18)
        contentView.addSubview(digitsLabel)

        let digitsWell = NSColorWell(frame: NSRect(x: 195, y: colorsRowY, width: wellSize.width, height: wellSize.height))
        digitsWell.color = SettingsStore.digitsColor ?? theme.numberColor
        digitsWell.isContinuous = true
        if #available(macOS 13.0, *) {
            digitsWell.colorWellStyle = .default
        }
        digitsWell.target = self
        digitsWell.action = #selector(digitsColorWellChanged(_:))
        contentView.addSubview(digitsWell)
        self.digitsColorWell = digitsWell

        // Background
        let bgLabel = NSTextField(labelWithString: "Bg:")
        bgLabel.font = NSFont.systemFont(ofSize: 12, weight: .medium)
        bgLabel.frame = NSRect(x: 270, y: wellLabelY, width: 30, height: 18)
        contentView.addSubview(bgLabel)

        let bgWell = NSColorWell(frame: NSRect(x: 300, y: colorsRowY, width: wellSize.width, height: wellSize.height))
        bgWell.color = SettingsStore.backgroundColor ?? theme.background
        bgWell.isContinuous = true
        if #available(macOS 13.0, *) {
            bgWell.colorWellStyle = .default
        }
        bgWell.target = self
        bgWell.action = #selector(backgroundColorWellChanged(_:))
        contentView.addSubview(bgWell)
        self.backgroundColorWell = bgWell

        // Show date checkbox
        let dateCheckbox = NSButton(checkboxWithTitle: "Show date", target: self, action: #selector(showDateChanged(_:)))
        dateCheckbox.state = SettingsStore.showDate ? .on : .off
        dateCheckbox.frame = NSRect(x: 20, y: cbY, width: 120, height: cbH)
        contentView.addSubview(dateCheckbox)

        // Show temperature checkbox
        let tempCheckbox = NSButton(checkboxWithTitle: "Show temperature", target: self, action: #selector(showTempChanged(_:)))
        tempCheckbox.state = SettingsStore.showTemperature ? .on : .off
        tempCheckbox.frame = NSRect(x: 160, y: cbY, width: 200, height: cbH)
        contentView.addSubview(tempCheckbox)

        // City: поиск по Open-Meteo, а в Chronoface.app ещё и кнопка геопозиции
        let cityLabel = NSTextField(labelWithString: "City:")
        cityLabel.font = NSFont.systemFont(ofSize: 13, weight: .medium)
        cityLabel.frame = NSRect(x: 20, y: cityY + 3, width: 40, height: 20)
        contentView.addSubview(cityLabel)

        let locateWidth: CGFloat = ChronofaceRendererView.locationProvider == nil ? 0 : 120
        let searchRight = windowWidth - marginX - (locateWidth > 0 ? locateWidth + 8 : 0)
        let search = CitySearchController(frame: NSRect(x: 60, y: cityY + 2, width: searchRight - 60, height: 22),
                                          current: SettingsStore.location)
        search.onPick = { [weak self] location in
            self?.applyLocation(location)
        }
        contentView.addSubview(search.field)
        citySearch = search

        if locateWidth > 0 {
            let locateButton = NSButton(title: "My Location", target: self, action: #selector(useMyLocation(_:)))
            locateButton.bezelStyle = .rounded
            locateButton.image = NSImage(systemSymbolName: "location", accessibilityDescription: nil)
            locateButton.imagePosition = .imageLeading
            locateButton.frame = NSRect(x: windowWidth - marginX - locateWidth, y: cityY, width: locateWidth, height: cityH)
            contentView.addSubview(locateButton)
        }

        // Movement label
        let movementLabel = NSTextField(labelWithString: "Movement:")
        movementLabel.font = NSFont.systemFont(ofSize: 13, weight: .medium)
        movementLabel.frame = NSRect(x: 20, y: movY + 2, width: 80, height: 20)
        contentView.addSubview(movementLabel)

        // Movement segmented control
        let segment = NSSegmentedControl(labels: MovementType.allCases.map { $0.rawValue },
                                         trackingMode: .selectOne,
                                         target: self,
                                         action: #selector(movementChanged(_:)))
        segment.frame = NSRect(x: 105, y: movY, width: windowWidth - 125, height: movH)
        segment.selectedSegment = MovementType.allCases.firstIndex(of: SettingsStore.currentMovement) ?? 2
        contentView.addSubview(segment)

        // Background section, row 1: checkbox + Choose + Use current wallpaper
        let bgCheckbox = NSButton(checkboxWithTitle: "Custom background",
                                   target: self,
                                   action: #selector(useCustomBackgroundChanged(_:)))
        bgCheckbox.state = SettingsStore.useCustomBackground ? .on : .off
        bgCheckbox.frame = NSRect(x: 20, y: bgButtonsY + 2, width: 150, height: bgButtonsH)
        contentView.addSubview(bgCheckbox)

        let chooseButton = NSButton(title: "Choose…",
                                     target: self,
                                     action: #selector(chooseBackgroundFile(_:)))
        chooseButton.bezelStyle = .rounded
        chooseButton.frame = NSRect(x: 175, y: bgButtonsY, width: 90, height: bgButtonsH)
        contentView.addSubview(chooseButton)

        // The full "Use current wallpaper" does not fit the 116 pt left in this row.
        let wallpaperButton = NSButton(title: "Use wallpaper",
                                        target: self,
                                        action: #selector(useCurrentWallpaper(_:)))
        wallpaperButton.bezelStyle = .rounded
        wallpaperButton.toolTip = "Use the current desktop wallpaper"
        wallpaperButton.frame = NSRect(x: 270, y: bgButtonsY, width: windowWidth - 290, height: bgButtonsH)
        contentView.addSubview(wallpaperButton)

        // Background section, row 2: Dim slider
        let dimLabel = NSTextField(labelWithString: "Dim:")
        dimLabel.font = NSFont.systemFont(ofSize: 13, weight: .medium)
        dimLabel.frame = NSRect(x: 20, y: bgDimY + 2, width: 40, height: 20)
        contentView.addSubview(dimLabel)

        let dimSlider = NSSlider(value: Double(SettingsStore.backgroundDim),
                                  minValue: 0.0, maxValue: 0.8,
                                  target: self, action: #selector(dimAmountChanged(_:)))
        dimSlider.frame = NSRect(x: 75, y: bgDimY, width: windowWidth - 95, height: bgDimH)
        contentView.addSubview(dimSlider)

        // OK button
        let okButton = NSButton(title: "OK", target: self, action: #selector(closeConfigSheet(_:)))
        okButton.bezelStyle = .rounded
        okButton.keyEquivalent = "\r"
        okButton.frame = NSRect(x: windowWidth - 92, y: okY, width: 72, height: okH)
        contentView.addSubview(okButton)

        // Версия и ссылка «Star on GitHub»: пара по центру нижнего ряда, между Preview/краем и OK
        let versionString = (Bundle(for: type(of: self))
            .object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "dev"
        let versionLabel = NSTextField(labelWithString: "v\(versionString)")
        versionLabel.font = NSFont.systemFont(ofSize: 11)
        versionLabel.textColor = .secondaryLabelColor
        versionLabel.sizeToFit()

        let starButton = NSButton(title: "", target: self, action: #selector(openGitHubRepo(_:)))
        starButton.isBordered = false
        starButton.attributedTitle = NSAttributedString(
            string: "\u{2605} Star on GitHub",
            attributes: [.font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.linkColor]
        )
        starButton.toolTip = Self.gitHubRepoURL
        starButton.sizeToFit()

        let footerGap: CGFloat = 10
        let footerWidth = versionLabel.frame.width + footerGap + starButton.frame.width
        let footerX = ((windowWidth - footerWidth) / 2).rounded()
        versionLabel.setFrameOrigin(NSPoint(
            x: footerX,
            y: okY + ((okH - versionLabel.frame.height) / 2).rounded()))
        starButton.setFrameOrigin(NSPoint(
            x: footerX + versionLabel.frame.width + footerGap,
            y: okY + ((okH - starButton.frame.height) / 2).rounded()))
        contentView.addSubview(versionLabel)
        contentView.addSubview(starButton)

        return (contentView, NSSize(width: windowWidth, height: windowHeight))
    }

    @objc private func themeButtonClicked(_ sender: NSButton) {
        let allThemes = ThemeName.allCases
        guard sender.tag < allThemes.count else { return }
        let name = allThemes[sender.tag]
        applyTheme(name)

        // Клик по теме сбрасывает все три color override и подтягивает в пиккеры новые
        // цвета темы - даже если пользователь предварительно менял цвета вручную.
        accentColor = nil
        digitsColor = nil
        backgroundColor = nil
        SettingsStore.accentColor = nil
        SettingsStore.digitsColor = nil
        SettingsStore.backgroundColor = nil
        accentColorWell?.color = theme.handColor
        digitsColorWell?.color = theme.numberColor
        backgroundColorWell?.color = theme.background
        invalidateColorCaches()
        setNeedsDisplay(bounds)

        // Update circle borders
        if let contentView = sender.superview {
            for case let button as NSButton in contentView.subviews where button.layer?.cornerRadius == 18 {
                let isSelected = button.tag == sender.tag
                button.layer?.borderWidth = isSelected ? 3 : 1
                button.layer?.borderColor = isSelected
                    ? NSColor.controlAccentColor.cgColor
                    : NSColor.separatorColor.cgColor
            }
        }
    }

    @objc private func showDateChanged(_ sender: NSButton) {
        showDate = sender.state == .on
        SettingsStore.showDate = showDate
    }

    @objc private func movementChanged(_ sender: NSSegmentedControl) {
        let allMovements = MovementType.allCases
        guard sender.selectedSegment < allMovements.count else { return }
        let m = allMovements[sender.selectedSegment]
        movement = m
        SettingsStore.currentMovement = m
        animationTimeInterval = ChronofaceRendererView.animationInterval(for: m)
        // Перезапустим таймер с новой частотой, если он был активен.
        if animationTimer != nil {
            stopAnimation()
            startAnimation()
        }
    }

    @objc private func showTempChanged(_ sender: NSButton) {
        showTemperature = sender.state == .on
        SettingsStore.showTemperature = showTemperature
        if showTemperature {
            lastWeatherFetch = nil
            fetchWeatherIfNeeded()
        }
    }

    private func applyLocation(_ location: LocationInfo) {
        SettingsStore.location = location
        citySearch?.setCurrent(location)
        locationDidChange()
        setNeedsDisplay(bounds)
    }

    /// Сбрасывает погоду и кэш день/ночь после смены места. Температура обнуляется
    /// и ради ключа статического слоя: подписи города в нём нет.
    private func locationDidChange() {
        currentTemperature = nil
        currentCity = nil
        weatherLocation = nil
        lastWeatherFetch = nil
        nightModeCache = nil
        if showTemperature {
            fetchWeatherIfNeeded()
        }
    }

    @objc private func useMyLocation(_ sender: NSButton) {
        guard let provider = ChronofaceRendererView.locationProvider else { return }
        let title = sender.title
        sender.title = "Locating…"
        sender.isEnabled = false
        provider { [weak self, weak sender] result in
            sender?.title = title
            sender?.isEnabled = true
            switch result {
            case .success(let location):
                self?.applyLocation(location)
            case .failure(let error):
                let settingsURL = (error as? LocationLookupError)?.settingsURL
                let alert = NSAlert()
                alert.messageText = "Couldn't find your location"
                alert.informativeText = error.localizedDescription
                alert.alertStyle = .warning
                alert.addButton(withTitle: "OK")
                if settingsURL != nil {
                    alert.addButton(withTitle: "Open System Settings")
                }
                let handler: (NSApplication.ModalResponse) -> Void = { response in
                    if response == .alertSecondButtonReturn, let url = settingsURL {
                        NSWorkspace.shared.open(url)
                    }
                }
                if let window = sender?.window {
                    alert.beginSheetModal(for: window, completionHandler: handler)
                } else {
                    handler(alert.runModal())
                }
            }
        }
    }

    @objc private func glowIntensityChanged(_ sender: NSSlider) {
        glowIntensity = CGFloat(sender.doubleValue)
        SettingsStore.glowIntensity = glowIntensity
        setNeedsDisplay(bounds)
    }

    @objc private func nightModeChanged(_ sender: NSSegmentedControl) {
        let allOptions = NightModeOption.allCases
        let idx = sender.selectedSegment
        guard idx >= 0, idx < allOptions.count else { return }
        nightModeOption = allOptions[idx]
        SettingsStore.nightModeOption = nightModeOption
        setNeedsDisplay(bounds)
    }

    /// Принудительный сброс кешей слоёв - чтобы изменение цвета гарантированно
    /// приводило к перерисовке, даже если hex-строка случайно совпала со старой.
    private func invalidateColorCaches() {
        staticLayer = nil
        staticLayerKey = nil
        hourSprite = nil
        minuteSprite = nil
        handSpritesKey = nil
    }

    @objc private func accentColorWellChanged(_ sender: NSColorWell) {
        accentColor = sender.color
        SettingsStore.accentColor = sender.color
        invalidateColorCaches()
        setNeedsDisplay(bounds)
        displayIfNeeded()
    }

    @objc private func digitsColorWellChanged(_ sender: NSColorWell) {
        digitsColor = sender.color
        SettingsStore.digitsColor = sender.color
        invalidateColorCaches()
        setNeedsDisplay(bounds)
        displayIfNeeded()
    }

    @objc private func backgroundColorWellChanged(_ sender: NSColorWell) {
        backgroundColor = sender.color
        SettingsStore.backgroundColor = sender.color
        invalidateColorCaches()
        setNeedsDisplay(bounds)
        displayIfNeeded()
    }

    @objc private func lumeColorClicked(_ sender: NSButton) {
        let allLumeColors = LumeColorName.allCases
        let idx = sender.tag - 1000
        guard idx >= 0, idx < allLumeColors.count else { return }
        let name = allLumeColors[idx]
        lumeColorName = name
        SettingsStore.lumeColor = name
        setNeedsDisplay(bounds)

        // Update lume circle borders (только tag 1000..1013, не задеваем pills/hands)
        if let contentView = sender.superview {
            for case let button as NSButton in contentView.subviews where (1000..<2000).contains(button.tag) {
                let isSelected = button.tag == sender.tag
                button.layer?.borderWidth = isSelected ? 3 : 1
                button.layer?.borderColor = isSelected
                    ? NSColor.controlAccentColor.cgColor
                    : NSColor.separatorColor.cgColor
            }
        }
    }

    @objc private func useCustomBackgroundChanged(_ sender: NSButton) {
        let enabled = sender.state == .on
        useCustomBackground = enabled
        SettingsStore.useCustomBackground = enabled
        customBackgroundVersion &+= 1
        if enabled {
            customBackgroundImage = BackgroundStore.loadCachedImage()
            if customBackgroundImage == nil {
                // Нет картинки: подскажем пользователю
                let alert = NSAlert()
                alert.messageText = "No background image yet"
                alert.informativeText = "Use \"Choose…\" to pick an image, or \"Use wallpaper\" to grab the current desktop background."
                alert.alertStyle = .informational
                if let window = sender.window {
                    alert.beginSheetModal(for: window, completionHandler: nil)
                } else {
                    alert.runModal()
                }
            }
        } else {
            customBackgroundImage = nil
        }
        refreshNightSegmentForCustomBg()
        setNeedsDisplay(bounds)
    }

    private func refreshNightSegmentForCustomBg() {
        guard let seg = nightSegmentControl else { return }
        if useCustomBackground {
            seg.selectedSegment = 0
            seg.isEnabled = false
        } else {
            seg.isEnabled = true
            seg.selectedSegment = NightModeOption.allCases.firstIndex(of: nightModeOption) ?? 0
        }
        refreshCustomBgDependentControls()
    }

    /// Поведение при включённой картинке: только night-segment форсится в Day и дизейблится.
    /// Theme/Lume/Glow остаются активными (пользователь может менять их в любой момент).
    private func refreshCustomBgDependentControls() {
        // намеренно пусто - вся логика теперь в refreshNightSegmentForCustomBg
    }

    @objc private func chooseBackgroundFile(_ sender: NSButton) {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.image]
        panel.prompt = "Use"

        let complete: (NSApplication.ModalResponse) -> Void = { [weak self] response in
            guard response == .OK, let url = panel.url, let self = self else { return }
            self.confirmAndImportBackground(from: url,
                                            parentWindow: sender.window,
                                            container: sender.superview,
                                            failureMessage: "Couldn't read the selected image.")
        }

        if let window = sender.window {
            panel.beginSheetModal(for: window, completionHandler: complete)
        } else {
            complete(panel.runModal())
        }
    }

    @objc private func useCurrentWallpaper(_ sender: NSButton) {
        guard let url = BackgroundStore.currentWallpaperURL() else {
            showImportFailureAlert(window: sender.window,
                                   message: "Couldn't locate the current wallpaper. It may be a dynamic wallpaper; pick a file manually with Choose…")
            return
        }
        confirmAndImportBackground(from: url,
                                   parentWindow: sender.window,
                                   container: sender.superview,
                                   failureMessage: "Couldn't read the current wallpaper file. Screensaver may not have access; pick a file manually with Choose…")
    }

    /// Показывает preview выбранной картинки и просит подтвердить. На "Use" вызывает import.
    private func confirmAndImportBackground(from sourceURL: URL,
                                            parentWindow: NSWindow?,
                                            container: NSView?,
                                            failureMessage: String) {
        let needsScope = sourceURL.startAccessingSecurityScopedResource()
        guard let preview = NSImage(contentsOf: sourceURL) else {
            if needsScope { sourceURL.stopAccessingSecurityScopedResource() }
            showImportFailureAlert(window: parentWindow, message: failureMessage)
            return
        }

        let alert = NSAlert()
        alert.messageText = "Use this image as background?"
        alert.informativeText = sourceURL.lastPathComponent
        alert.alertStyle = .informational
        let previewView = NSImageView(frame: NSRect(x: 0, y: 0, width: 320, height: 180))
        previewView.image = preview
        previewView.imageScaling = .scaleProportionallyDown
        previewView.imageAlignment = .alignCenter
        alert.accessoryView = previewView
        alert.addButton(withTitle: "Use")
        alert.addButton(withTitle: "Cancel")

        let handler: (NSApplication.ModalResponse) -> Void = { [weak self] response in
            defer { if needsScope { sourceURL.stopAccessingSecurityScopedResource() } }
            guard response == .alertFirstButtonReturn, let self = self else { return }
            if BackgroundStore.importImage(from: sourceURL) != nil {
                self.customBackgroundImage = BackgroundStore.loadCachedImage()
                self.customBackgroundVersion &+= 1
                if !self.useCustomBackground {
                    self.useCustomBackground = true
                    SettingsStore.useCustomBackground = true
                    self.refreshBackgroundCheckbox(in: container, on: true)
                    self.refreshNightSegmentForCustomBg()
                }
                // Уведомляем extension даже если useCustomBackground не менялся -
                // файл картинки изменился, надо перерисовать preview.
                SettingsStore.postChange()
                self.setNeedsDisplay(self.bounds)
            } else {
                self.showImportFailureAlert(window: parentWindow, message: failureMessage)
            }
        }

        if let window = parentWindow {
            alert.beginSheetModal(for: window, completionHandler: handler)
        } else {
            handler(alert.runModal())
        }
    }

    @objc private func dimAmountChanged(_ sender: NSSlider) {
        backgroundDim = CGFloat(sender.doubleValue)
        SettingsStore.backgroundDim = backgroundDim
        setNeedsDisplay(bounds)
    }

    private func refreshBackgroundCheckbox(in container: NSView?, on: Bool) {
        guard let container = container else { return }
        for case let button as NSButton in container.subviews
            where button.title == "Custom background" {
            button.state = on ? .on : .off
        }
    }

    private func showImportFailureAlert(window: NSWindow?, message: String) {
        let alert = NSAlert()
        alert.messageText = "Background not loaded"
        alert.informativeText = message
        alert.alertStyle = .warning
        if let window = window {
            alert.beginSheetModal(for: window, completionHandler: nil)
        } else {
            alert.runModal()
        }
    }

    static let gitHubRepoURL = "https://github.com/qwq-qwq/Chronoface"

    @objc private func openGitHubRepo(_ sender: NSButton) {
        guard let url = URL(string: Self.gitHubRepoURL) else { return }
        NSWorkspace.shared.open(url)
    }

    @objc private func closeConfigSheet(_ sender: NSButton) {
        guard let window = sender.window else { return }
        if let parent = window.sheetParent {
            parent.endSheet(window)
        }
        window.orderOut(nil)
    }

    // MARK: - Weather fetching

    private func fetchWeatherIfNeeded() {
        if let last = lastWeatherFetch, Date().timeIntervalSince(last) < 30 * 60 {
            return
        }
        guard !isFetchingWeather else { return }
        isFetchingWeather = true

        let location = SettingsStore.location
        weatherLocation = location
        currentCity = location.name
        fetchTemperature(for: location)
    }

    private func fetchTemperature(for location: LocationInfo) {
        let urlStr = "https://api.open-meteo.com/v1/forecast?latitude=\(location.lat)&longitude=\(location.lon)&current=temperature_2m"
        guard let url = URL(string: urlStr) else {
            isFetchingWeather = false
            return
        }
        URLSession.shared.dataTask(with: url) { [weak self] data, _, error in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.isFetchingWeather = false
                // Пока шёл запрос, место сменили: ответ устарел, загружаем для нового.
                guard self.weatherLocation == location else {
                    if self.showTemperature {
                        self.fetchWeatherIfNeeded()
                    }
                    return
                }
                guard let data = data, error == nil,
                      let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let current = json["current"] as? [String: Any],
                      let temp = current["temperature_2m"] as? Double else {
                    return
                }
                self.currentTemperature = "\(Int(temp.rounded()))°"
                self.lastWeatherFetch = Date()
            }
        }.resume()
    }

    // MARK: - Drawing

    override func draw(_ rect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }

        let width = bounds.width
        let height = bounds.height
        let cx = width / 2.0
        let cy = height / 2.0
        let radius = min(width, height) * 0.44

        let now = Date()
        let calendar = Calendar.current

        // Backing scale (Retina). При смене экрана пересоберётся через ключ.
        let backingScale = window?.backingScaleFactor
            ?? NSScreen.main?.backingScaleFactor
            ?? 2.0

        // Ключ статического слоя: всё, что может его инвалидировать.
        let dayNumber = showDate ? calendar.component(.day, from: now) : 0
        let key = StaticLayerKey(
            width: width,
            height: height,
            scale: backingScale,
            theme: SettingsStore.currentTheme.rawValue,
            lume: lumeColorName.rawValue,
            night: isNightMode,
            showDate: showDate,
            dayNumber: dayNumber,
            showTemp: showTemperature,
            tempText: showTemperature ? (currentTemperature ?? "") : "",
            glow: glowIntensity,
            useCustomBg: useCustomBackground,
            dim: backgroundDim,
            bgVersion: useCustomBackground ? customBackgroundVersion : 0,
            accentColor: accentColor?.chronofaceHex ?? "",
            digitsColor: digitsColor?.chronofaceHex ?? "",
            backgroundColor: backgroundColor?.chronofaceHex ?? ""
        )
        if staticLayer == nil || staticLayerKey != key {
            staticLayer = renderStaticLayer(scale: backingScale, date: now)
            staticLayerKey = key
        }
        ensureHandSprites(scale: backingScale)

        if let layer = staticLayer {
            ctx.draw(layer, in: bounds)
        } else {
            drawStaticElements(into: ctx, date: now)
        }

        let lumeColor = lumeColorName.color

        let hours = CGFloat(calendar.component(.hour, from: now) % 12)
        let minutes = CGFloat(calendar.component(.minute, from: now))
        let seconds = CGFloat(calendar.component(.second, from: now))
        let nanoseconds = CGFloat(calendar.component(.nanosecond, from: now))
        let fractionalSeconds = nanoseconds / 1_000_000_000.0

        let secondValue: CGFloat
        switch movement {
        case .quartz:
            secondValue = seconds
        case .mechanical:
            let beats = floor(fractionalSeconds * 8.0) / 8.0
            secondValue = seconds + beats
        case .digital:
            secondValue = seconds + fractionalSeconds
        }

        let hourAngle = ((hours + minutes / 60.0) / 12.0) * .pi * 2.0
        let minuteAngle = ((minutes + secondValue / 60.0) / 60.0) * .pi * 2.0
        let secondAngle = (secondValue / 60.0) * .pi * 2.0

        if let sprite = hourSprite {
            drawHandSprite(sprite, cx: cx, cy: cy, angle: hourAngle, in: ctx)
        } else {
            drawHand(ctx: ctx, cx: cx, cy: cy, angle: hourAngle,
                     length: radius * 0.48, width: radius * 0.045, tailLength: 0, lumeColor: lumeColor)
        }
        if let sprite = minuteSprite {
            drawHandSprite(sprite, cx: cx, cy: cy, angle: minuteAngle, in: ctx)
        } else {
            drawHand(ctx: ctx, cx: cx, cy: cy, angle: minuteAngle,
                     length: radius * 0.68, width: radius * 0.045, tailLength: 0, lumeColor: lumeColor)
        }
        drawCenterDot(ctx: ctx, cx: cx, cy: cy, radius: radius)
        drawSecondHand(ctx: ctx, cx: cx, cy: cy, angle: secondAngle, radius: radius)
        drawSecondHandRing(ctx: ctx, cx: cx, cy: cy, radius: radius)
        drawAxisPin(ctx: ctx, cx: cx, cy: cy, radius: radius)

        // Extension-формат (Sonoma+) не показывает кнопку Options в System Settings:
        // ScreenSaverViewController - это XPC remote-view (NSServiceViewController)
        // без configureSheet. Поэтому в маленьком превью System Settings рисуем
        // подсказку-"кнопку", ведущую к настройкам в приложении Chronoface.
        //
        // isPreview здесь ненадёжен: ChronofaceViewController.loadView выводит его
        // из размера главного экрана, а не из размера, который даёт хост, поэтому он
        // почти всегда false. Детектим превью по размеру: реальный полноэкранный
        // скринсейвер близок к размеру экрана, превью в System Settings заметно меньше.
        let screenWidth = NSScreen.main?.frame.width ?? 1920
        if width < screenWidth * 0.7 && min(width, height) >= 120 {
            drawPreviewSettingsHint(ctx: ctx, width: width, height: height)
        }
    }

    /// Подсказка-"кнопка" в режиме превью (System Settings): указывает, что настройки
    /// открываются через приложение Chronoface. У extension-формата нет нативной кнопки
    /// Options, а превью в System Settings не пробрасывает клики (вдобавок extension
    /// в песочнице) - поэтому это визуальный указатель, а не интерактивная кнопка.
    private func drawPreviewSettingsHint(ctx: CGContext, width: CGFloat, height: CGFloat) {
        let minSide = min(width, height)
        let text = "Open Chronoface app for Options" as NSString

        let fontSize = max(9.0, minSide * 0.04)
        let font = NSFont.systemFont(ofSize: fontSize, weight: .semibold)

        // Контраст к фону (ITU-R BT.601 luma), как в drawTemperature.
        var bgBrightness: CGFloat = 1.0
        if let rgb = effectiveBackgroundColor.usingColorSpace(.deviceRGB) {
            bgBrightness = rgb.redComponent * 0.299 + rgb.greenComponent * 0.587 + rgb.blueComponent * 0.114
        }
        let onDark = isNightMode || bgBrightness < 0.45
        let inkColor = onDark ? NSColor.white : NSColor.black

        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: inkColor.withAlphaComponent(0.9)
        ]
        let textSize = text.size(withAttributes: attrs)

        let padX = fontSize * 0.95
        let padY = fontSize * 0.5
        let pillW = textSize.width + padX * 2
        let pillH = textSize.height + padY * 2
        let pillX = (width - pillW) / 2
        let pillY = minSide * 0.07

        let pillRect = CGRect(x: pillX, y: pillY, width: pillW, height: pillH)
        let pill = CGPath(roundedRect: pillRect, cornerWidth: pillH / 2, cornerHeight: pillH / 2, transform: nil)

        ctx.saveGState()
        ctx.addPath(pill)
        ctx.setFillColor(inkColor.withAlphaComponent(0.14).cgColor)
        ctx.fillPath()
        ctx.addPath(pill)
        ctx.setStrokeColor(inkColor.withAlphaComponent(0.28).cgColor)
        ctx.setLineWidth(max(1.0, fontSize * 0.06))
        ctx.strokePath()
        ctx.restoreGState()

        text.draw(at: CGPoint(x: pillX + padX, y: pillY + padY), withAttributes: attrs)
    }

    private func ensureHandSprites(scale: CGFloat) {
        let radius = min(bounds.width, bounds.height) * 0.44
        let key = HandSpritesKey(
            radius: radius,
            theme: SettingsStore.currentTheme.rawValue,
            lume: lumeColorName.rawValue,
            night: isNightMode,
            glow: glowIntensity,
            scale: scale,
            accentColor: accentColor?.chronofaceHex ?? ""
        )
        if handSpritesKey == key, hourSprite != nil, minuteSprite != nil { return }

        let handWidth = radius * 0.045
        hourSprite = renderHandSprite(length: radius * 0.63, width: handWidth, scale: scale)
        minuteSprite = renderHandSprite(length: radius * 0.88, width: handWidth, scale: scale)
        handSpritesKey = key
    }

    /// Рендерит стрелку в собственный bitmap-контекст, стрелка указывает вверх (положительный Y).
    /// Тень / glow запечена в пиксели, чтобы в горячем пути не платить за shadow-blur на каждом кадре.
    private func renderHandSprite(length: CGFloat, width: CGFloat, scale: CGFloat) -> HandSprite? {
        let radius = min(bounds.width, bounds.height) * 0.44
        let neckLength = radius * 0.085
        let shadowPad = max(width * 3.0, radius * 0.05)
        let spriteW = max(width * 5.0, shadowPad * 2.0)
        let spriteH = length + 2.0 * shadowPad
        let pivotY = shadowPad

        let pxW = Int(ceil(spriteW * scale))
        let pxH = Int(ceil(spriteH * scale))
        guard pxW > 0, pxH > 0 else { return nil }

        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGBitmapInfo.byteOrder32Little.rawValue
            | CGImageAlphaInfo.premultipliedFirst.rawValue
        guard let ctx = CGContext(
            data: nil,
            width: pxW,
            height: pxH,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        ) else { return nil }
        ctx.scaleBy(x: scale, y: scale)

        let lumeColor = lumeColorName.color
        let cx = spriteW / 2.0
        let pivot = CGPoint(x: cx, y: pivotY)
        let neckEnd = CGPoint(x: cx, y: pivotY + neckLength)
        let bodyStart = neckEnd
        let tip = CGPoint(x: cx, y: pivotY + length)

        if isNightMode {
            ctx.setStrokeColor(NSColor(white: 0.12, alpha: 0.6).cgColor)
            ctx.setLineWidth(width)
            ctx.setLineCap(.round)
            ctx.move(to: bodyStart)
            ctx.addLine(to: tip)
            ctx.strokePath()

            ctx.setStrokeColor(NSColor(white: 0.12, alpha: 0.6).cgColor)
            ctx.setLineWidth(width * 0.30)
            ctx.setLineCap(.round)
            ctx.move(to: pivot)
            ctx.addLine(to: neckEnd)
            ctx.strokePath()

            ctx.saveGState()
            ctx.setShadow(
                offset: .zero,
                blur: width * 2.5 * glowIntensity,
                color: lumeColor.withAlphaComponent(0.7 * glowIntensity).cgColor
            )
            ctx.setStrokeColor(lumeColor.cgColor)
            ctx.setLineWidth(width * 0.45)
            ctx.setLineCap(.round)
            ctx.move(to: bodyStart)
            ctx.addLine(to: tip)
            ctx.strokePath()
            ctx.restoreGState()

            ctx.setStrokeColor(lumeColor.cgColor)
            ctx.setLineWidth(width * 0.3)
            ctx.setLineCap(.round)
            ctx.move(to: bodyStart)
            ctx.addLine(to: tip)
            ctx.strokePath()
        } else {
            let handsCol = effectiveAccentColor
            ctx.saveGState()
            ctx.setShadow(
                offset: CGSize(width: width * 0.3, height: -width * 0.5),
                blur: width * 1.5,
                color: theme.handShadow.cgColor
            )
            ctx.setStrokeColor(handsCol.cgColor)
            ctx.setLineWidth(width)
            ctx.setLineCap(.round)
            ctx.move(to: bodyStart)
            ctx.addLine(to: tip)
            ctx.strokePath()
            ctx.restoreGState()

            ctx.setStrokeColor(handsCol.cgColor)
            ctx.setLineWidth(width * 0.30)
            ctx.setLineCap(.round)
            ctx.move(to: pivot)
            ctx.addLine(to: neckEnd)
            ctx.strokePath()

            ctx.setStrokeColor(effectiveLumeStripColor.cgColor)
            ctx.setLineWidth(width * 0.4)
            ctx.setLineCap(.round)
            ctx.move(to: bodyStart)
            ctx.addLine(to: tip)
            ctx.strokePath()
        }

        guard let image = ctx.makeImage() else { return nil }
        return HandSprite(
            image: image,
            spriteSize: CGSize(width: spriteW, height: spriteH),
            pivotY: pivotY
        )
    }

    private func drawHandSprite(_ sprite: HandSprite,
                                cx: CGFloat,
                                cy: CGFloat,
                                angle: CGFloat,
                                in ctx: CGContext) {
        ctx.saveGState()
        ctx.translateBy(x: cx, y: cy)
        ctx.rotate(by: -angle)
        ctx.draw(sprite.image, in: CGRect(
            x: -sprite.spriteSize.width / 2.0,
            y: -sprite.pivotY,
            width: sprite.spriteSize.width,
            height: sprite.spriteSize.height
        ))
        ctx.restoreGState()
    }

    /// Рендерит статический слой (всё кроме стрелок и центральной зоны) в offscreen bitmap.
    private func renderStaticLayer(scale: CGFloat, date: Date) -> CGImage? {
        let pxW = Int(bounds.width * scale)
        let pxH = Int(bounds.height * scale)
        guard pxW > 0, pxH > 0 else { return nil }

        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGBitmapInfo.byteOrder32Little.rawValue
            | CGImageAlphaInfo.premultipliedFirst.rawValue
        guard let ctx = CGContext(
            data: nil,
            width: pxW,
            height: pxH,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        ) else { return nil }

        ctx.scaleBy(x: scale, y: scale)

        let nsCtx = NSGraphicsContext(cgContext: ctx, flipped: false)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = nsCtx
        drawStaticElements(into: ctx, date: date)
        NSGraphicsContext.restoreGraphicsState()

        return ctx.makeImage()
    }

    /// Отрисовка статической части: фон, картинка, затемнение, тики, цифры, окошко даты, температура.
    private func drawStaticElements(into ctx: CGContext, date: Date) {
        let width = bounds.width
        let height = bounds.height
        let cx = width / 2.0
        let cy = height / 2.0
        let radius = min(width, height) * 0.44
        let lumeColor = lumeColorName.color

        let effectiveBg = isNightMode ? NSColor.black : effectiveBackgroundColor
        ctx.setFillColor(effectiveBg.cgColor)
        ctx.fill(bounds)

        if useCustomBackground, !isNightMode, let image = customBackgroundImage {
            let imgSize = image.size
            if imgSize.width > 0, imgSize.height > 0 {
                let s = max(bounds.width / imgSize.width, bounds.height / imgSize.height)
                let drawn = NSSize(width: imgSize.width * s, height: imgSize.height * s)
                let originX = bounds.minX + (bounds.width - drawn.width) / 2.0
                let originY = bounds.minY + (bounds.height - drawn.height) / 2.0
                let drawRect = NSRect(x: originX, y: originY, width: drawn.width, height: drawn.height)
                NSGraphicsContext.saveGraphicsState()
                NSGraphicsContext.current?.imageInterpolation = .high
                image.draw(in: drawRect, from: .zero, operation: .copy, fraction: 1.0)
                NSGraphicsContext.restoreGraphicsState()
                let clamped = max(0.0, min(0.85, backgroundDim))
                if clamped > 0.001 {
                    ctx.setFillColor(NSColor(white: 0.0, alpha: clamped).cgColor)
                    ctx.fill(bounds)
                }
            }
        }

        drawMinuteTicks(ctx: ctx, cx: cx, cy: cy, radius: radius, lumeColor: lumeColor)
        drawHourCapsules(ctx: ctx, cx: cx, cy: cy, radius: radius, lumeColor: lumeColor)
        drawHourNumbers(ctx: ctx, cx: cx, cy: cy, radius: radius, lumeColor: lumeColor)
        drawMinuteNumbers(ctx: ctx, cx: cx, cy: cy, radius: radius, lumeColor: lumeColor)
        if showDate {
            drawDateWindow(ctx: ctx, cx: cx, cy: cy, radius: radius, date: date, lumeColor: lumeColor)
        }
        if showTemperature, let temp = currentTemperature {
            drawTemperature(ctx: ctx, width: width, height: height, text: temp, lumeColor: lumeColor)
        }
    }

    /// Тугая bounding-зона циферблата плюс окошко температуры.
    /// На неё ограничиваем `setNeedsDisplay` в анимации, чтобы не дёргать WindowServer
    /// компоновкой полного экрана за каждым тиком.
    private var animationDirtyRect: NSRect {
        let radius = min(bounds.width, bounds.height) * 0.44
        // Циферблат + минутные цифры выходят чуть за radius. Запас 1.15x.
        let size = radius * 2.3
        let cx = bounds.midX
        let cy = bounds.midY
        var dirty = NSRect(x: cx - size / 2, y: cy - size / 2, width: size, height: size)
        if showTemperature, currentTemperature != nil {
            // Зона температуры находится снизу по центру (см. drawTemperature).
            let tempH = radius * 0.18
            let tempArea = NSRect(x: bounds.midX - radius * 0.5,
                                  y: max(0, bounds.midY - radius - tempH * 1.4),
                                  width: radius, height: tempH * 1.5)
            dirty = dirty.union(tempArea)
        }
        return dirty.intersection(bounds).integral
    }

    private var lastNightModeSig: Bool?
    private var lastDaySig: Int?
    private var lastTempSig: String?

    func animateOneFrame() {
        if showTemperature {
            fetchWeatherIfNeeded()
        }

        // Полный invalidation только когда меняется что-то, лежащее в статическом слое.
        let nightNow = isNightMode
        let dayNow = showDate ? Calendar.current.component(.day, from: Date()) : 0
        let tempNow = currentTemperature ?? ""

        let nightChanged = lastNightModeSig != nightNow
        let dayChanged = lastDaySig != dayNow
        let tempChanged = lastTempSig != tempNow

        lastNightModeSig = nightNow
        lastDaySig = dayNow
        lastTempSig = tempNow

        if nightChanged || dayChanged || tempChanged {
            setNeedsDisplay(bounds)
        } else {
            setNeedsDisplay(animationDirtyRect)
        }
    }

    // MARK: - Drawing helpers

    private func polarToPoint(cx: CGFloat, cy: CGFloat, angle: CGFloat, r: CGFloat) -> CGPoint {
        let a = angle - .pi / 2.0
        return CGPoint(x: cx + cos(a) * r, y: cy - sin(a) * r)
    }

    // MARK: - Minute tick marks

    private func drawMinuteTicks(ctx: CGContext, cx: CGFloat, cy: CGFloat, radius: CGFloat, lumeColor: NSColor) {
        for i in 0..<60 {
            if i % 5 == 0 { continue }

            let angle = (CGFloat(i) / 60.0) * .pi * 2.0
            let inner = polarToPoint(cx: cx, cy: cy, angle: angle, r: radius * 0.876)
            let outer = polarToPoint(cx: cx, cy: cy, angle: angle, r: radius * 0.92)

            let tickCol = isNightMode ? lumeColor.withAlphaComponent(0.2) : effectiveTickColor
            ctx.setStrokeColor(tickCol.cgColor)
            ctx.setLineWidth(radius * 0.011)
            ctx.setLineCap(.round)
            ctx.move(to: inner)
            ctx.addLine(to: outer)
            ctx.strokePath()
        }
    }

    // MARK: - Hour capsule markers (3D raised effect)

    private func drawHourCapsules(ctx: CGContext, cx: CGFloat, cy: CGFloat, radius: CGFloat, lumeColor: NSColor) {
        for i in 0..<12 {
            // Отметки на 12, 3, 6 и 9 длиннее и чуть толще остальных восьми.
            let isQuarter = i % 3 == 0
            let capsuleWidth = radius * (isQuarter ? 0.038 : 0.036)
            let angle = (CGFloat(i) / 12.0) * .pi * 2.0
            let inner = polarToPoint(cx: cx, cy: cy, angle: angle, r: radius * (isQuarter ? 0.78 : 0.805))
            let outer = polarToPoint(cx: cx, cy: cy, angle: angle, r: radius * 0.92)

            if isNightMode {
                // Dark capsule body (barely visible)
                ctx.setStrokeColor(NSColor(white: 0.12, alpha: 0.6).cgColor)
                ctx.setLineWidth(capsuleWidth)
                ctx.setLineCap(.round)
                ctx.move(to: inner)
                ctx.addLine(to: outer)
                ctx.strokePath()

                // Glowing lume strip
                ctx.saveGState()
                ctx.setShadow(offset: .zero, blur: capsuleWidth * 3.0 * glowIntensity, color: lumeColor.withAlphaComponent(0.7 * glowIntensity).cgColor)
                ctx.setStrokeColor(lumeColor.cgColor)
                ctx.setLineWidth(capsuleWidth * 0.4)
                ctx.setLineCap(.round)
                ctx.move(to: inner)
                ctx.addLine(to: outer)
                ctx.strokePath()
                ctx.restoreGState()
            } else {
                let pillsCol = effectiveAccentColor
                ctx.saveGState()
                ctx.setShadow(
                    offset: CGSize(width: capsuleWidth * 0.2, height: -capsuleWidth * 0.4),
                    blur: capsuleWidth * 1.2,
                    color: theme.handShadow.cgColor
                )
                ctx.setStrokeColor(pillsCol.cgColor)
                ctx.setLineWidth(capsuleWidth)
                ctx.setLineCap(.round)
                ctx.move(to: inner)
                ctx.addLine(to: outer)
                ctx.strokePath()
                ctx.restoreGState()

                // Lume strip
                ctx.setStrokeColor(effectiveLumeStripColor.cgColor)
                ctx.setLineWidth(capsuleWidth * 0.4)
                ctx.setLineCap(.round)
                ctx.move(to: inner)
                ctx.addLine(to: outer)
                ctx.strokePath()
            }
        }
    }

    // MARK: - Hour numbers

    private func drawHourNumbers(ctx: CGContext, cx: CGFloat, cy: CGFloat, radius: CGFloat, lumeColor: NSColor) {
        let fontSize = radius * 0.14
        let font = NSFont(name: "Futura-Bold", size: fontSize) ?? NSFont.boldSystemFont(ofSize: fontSize)
        let numColor = isNightMode ? lumeColor : effectiveDigitsColor
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: numColor
        ]

        let numbers = [12, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]

        for (i, num) in numbers.enumerated() {
            let angle = (CGFloat(i) / 12.0) * .pi * 2.0
            let pos = polarToPoint(cx: cx, cy: cy, angle: angle, r: radius * 0.65)

            let text = "\(num)"
            let size = (text as NSString).size(withAttributes: attributes)
            let drawPoint = CGPoint(x: pos.x - size.width / 2.0, y: pos.y - size.height / 2.0)

            if isNightMode {
                // Glow behind text
                ctx.saveGState()
                ctx.setShadow(offset: .zero, blur: fontSize * 0.4 * glowIntensity, color: lumeColor.withAlphaComponent(0.6 * glowIntensity).cgColor)
                (text as NSString).draw(at: drawPoint, withAttributes: attributes)
                ctx.restoreGState()
            }
            (text as NSString).draw(at: drawPoint, withAttributes: attributes)
        }
    }

    // MARK: - Minute numbers (outer ring)

    private func drawMinuteNumbers(ctx: CGContext, cx: CGFloat, cy: CGFloat, radius: CGFloat, lumeColor: NSColor) {
        let fontSize = radius * 0.065
        let font = NSFont(name: "Futura-Medium", size: fontSize) ?? NSFont.systemFont(ofSize: fontSize, weight: .medium)
        let minNumColor = isNightMode ? lumeColor.withAlphaComponent(0.25) : effectiveDigitsColor.withAlphaComponent(0.85)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: minNumColor
        ]

        let numbers = [60, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55]

        for (i, num) in numbers.enumerated() {
            let angle = (CGFloat(i) / 12.0) * .pi * 2.0
            let pos = polarToPoint(cx: cx, cy: cy, angle: angle, r: radius * 1.02)

            let text = String(format: "%02d", num)
            let size = (text as NSString).size(withAttributes: attributes)
            let drawPoint = CGPoint(x: pos.x - size.width / 2.0, y: pos.y - size.height / 2.0)
            (text as NSString).draw(at: drawPoint, withAttributes: attributes)
        }
    }

    // MARK: - Clock hands with 3D effect

    private func drawHand(ctx: CGContext, cx: CGFloat, cy: CGFloat,
                          angle:

                          CGFloat, length: CGFloat, width: CGFloat, tailLength: CGFloat,
                          lumeColor: NSColor) {
        let radius = min(bounds.width, bounds.height) * 0.44
        let neckLength = radius * 0.085
        let neckStart = polarToPoint(cx: cx, cy: cy, angle: angle, r: 0)
        let neckEnd = polarToPoint(cx: cx, cy: cy, angle: angle, r: neckLength)
        let bodyStart = neckEnd
        let tip = polarToPoint(cx: cx, cy: cy, angle: angle, r: length)

        if isNightMode {
            // Dark hand body (barely visible)
            ctx.setStrokeColor(NSColor(white: 0.12, alpha: 0.6).cgColor)
            ctx.setLineWidth(width)
            ctx.setLineCap(.round)
            ctx.move(to: bodyStart)
            ctx.addLine(to: tip)
            ctx.strokePath()

            // Dark neck
            ctx.setStrokeColor(NSColor(white: 0.12, alpha: 0.6).cgColor)
            ctx.setLineWidth(width * 0.30)
            ctx.setLineCap(.round)
            ctx.move(to: neckStart)
            ctx.addLine(to: neckEnd)
            ctx.strokePath()

            // Glowing lume strip
            ctx.saveGState()
            ctx.setShadow(offset: .zero, blur: width * 2.5 * glowIntensity, color: lumeColor.withAlphaComponent(0.7 * glowIntensity).cgColor)
            ctx.setStrokeColor(lumeColor.cgColor)
            ctx.setLineWidth(width * 0.45)
            ctx.setLineCap(.round)
            ctx.move(to: bodyStart)
            ctx.addLine(to: tip)
            ctx.strokePath()
            ctx.restoreGState()

            // Bright core
            ctx.setStrokeColor(lumeColor.cgColor)
            ctx.setLineWidth(width * 0.3)
            ctx.setLineCap(.round)
            ctx.move(to: bodyStart)
            ctx.addLine(to: tip)
            ctx.strokePath()
        } else {
            // Main hand body
            let handsCol = effectiveAccentColor
            ctx.saveGState()
            ctx.setShadow(
                offset: CGSize(width: width * 0.3, height: -width * 0.5),
                blur: width * 1.5,
                color: theme.handShadow.cgColor
            )
            ctx.setStrokeColor(handsCol.cgColor)
            ctx.setLineWidth(width)
            ctx.setLineCap(.round)
            ctx.move(to: bodyStart)
            ctx.addLine(to: tip)
            ctx.strokePath()
            ctx.restoreGState()

            // Neck
            ctx.setStrokeColor(handsCol.cgColor)
            ctx.setLineWidth(width * 0.30)
            ctx.setLineCap(.round)
            ctx.move(to: neckStart)
            ctx.addLine(to: neckEnd)
            ctx.strokePath()

            // Lume strip
            ctx.setStrokeColor(effectiveLumeStripColor.cgColor)
            ctx.setLineWidth(width * 0.4)
            ctx.setLineCap(.round)
            ctx.move(to: bodyStart)
            ctx.addLine(to: tip)
            ctx.strokePath()
        }
    }

    // MARK: - Second hand

    /// Night colour of the second hand: the lume colour at 45% of its strength, opaque
    /// (the hand hides what it crosses, as the day one does) and without a glow.
    private func nightSecondHandColor() -> NSColor {
        let lume = lumeColorName.color
        let k: CGFloat = 0.45
        guard let c = lume.usingColorSpace(.displayP3) else { return lume }
        return NSColor(displayP3Red: c.redComponent * k, green: c.greenComponent * k,
                       blue: c.blueComponent * k, alpha: 1.0)
    }

    private func drawSecondHand(ctx: CGContext, cx: CGFloat, cy: CGFloat,
                                angle: CGFloat, radius: CGFloat) {
        let tip = polarToPoint(cx: cx, cy: cy, angle: angle, r: radius * 0.92)
        let tail = polarToPoint(cx: cx, cy: cy, angle: angle + .pi, r: radius * 0.15)

        let secColor = isNightMode ? nightSecondHandColor() : theme.secondHand
        ctx.setStrokeColor(secColor.cgColor)
        ctx.setLineWidth(radius * 0.009)
        ctx.setLineCap(.round)
        ctx.move(to: tail)
        ctx.addLine(to: tip)
        ctx.strokePath()
    }

    // MARK: - Date window at 3 o'clock

    private func drawDateWindow(ctx: CGContext, cx: CGFloat, cy: CGFloat, radius: CGFloat, date: Date, lumeColor: NSColor) {
        let day = Calendar.current.component(.day, from: date)
        let text = "\(day)"

        let fontSize = radius * 0.075
        let font = NSFont(name: "Futura-Medium", size: fontSize) ?? NSFont.systemFont(ofSize: fontSize, weight: .medium)

        let windowW = radius * 0.13
        let windowH = radius * 0.09
        let windowX = cx + radius * 0.38 - windowW / 2
        let windowY = cy - windowH / 2
        let cornerR = radius * 0.012

        // Night mode: glowing date text, no window background
        if isNightMode {
            let glowAttrs: [NSAttributedString.Key: Any] = [
                .font: font,
                .foregroundColor: lumeColor
            ]
            let size = (text as NSString).size(withAttributes: glowAttrs)
            let textPoint = CGPoint(
                x: windowX + (windowW - size.width) / 2,
                y: windowY + (windowH - size.height) / 2
            )
            ctx.saveGState()
            ctx.setShadow(offset: .zero, blur: fontSize * 0.4 * glowIntensity, color: lumeColor.withAlphaComponent(0.6 * glowIntensity).cgColor)
            (text as NSString).draw(at: textPoint, withAttributes: glowAttrs)
            ctx.restoreGState()
            (text as NSString).draw(at: textPoint, withAttributes: glowAttrs)
            return
        }

        // Perceived brightness using ITU-R BT.601 luma formula:
        // Y = R×0.299 + G×0.587 + B×0.114
        // Coefficients reflect human eye sensitivity (green > red > blue).
        // Result 0..1; threshold 0.4 separates dark/light themes.
        var bgBrightness: CGFloat = 1.0
        if let rgb = effectiveBackgroundColor.usingColorSpace(.deviceRGB) {
            bgBrightness = rgb.redComponent * 0.299 + rgb.greenComponent * 0.587 + rgb.blueComponent * 0.114
        }
        let isDark = bgBrightness < 0.4

        let windowRect = CGRect(x: windowX, y: windowY, width: windowW, height: windowH)
        let bgPath = CGPath(roundedRect: windowRect, cornerWidth: cornerR, cornerHeight: cornerR, transform: nil)

        // Window background — adapt for dark/light themes
        let windowBg: CGColor
        let textColor: NSColor
        if isDark {
            // Darker than background — looks recessed, not floating
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
            if let rgb = effectiveBackgroundColor.usingColorSpace(.deviceRGB) {
                r = rgb.redComponent; g = rgb.greenComponent; b = rgb.blueComponent
            }
            windowBg = NSColor(red: r * 0.55, green: g * 0.55, blue: b * 0.55, alpha: 1.0).cgColor
            textColor = NSColor(white: 0.88, alpha: 1.0)
        } else {
            windowBg = NSColor.white.withAlphaComponent(0.92).cgColor
            textColor = NSColor(red: 0.15, green: 0.15, blue: 0.15, alpha: 1.0)
        }

        let colorSpace = CGColorSpaceCreateDeviceRGB()

        if isDark {
            // Dark theme: inset effect — no outer shadow, beveled edges
            ctx.addPath(bgPath)
            ctx.setFillColor(windowBg)
            ctx.fillPath()

            // Inner shadows clipped to window shape
            ctx.saveGState()
            ctx.addPath(bgPath)
            ctx.clip()

            // Top inner shadow (darkness falls into the recess)
            let insetH = windowH * 0.35
            let topShadowColors = [CGColor(gray: 0.0, alpha: 0.4), CGColor(gray: 0.0, alpha: 0.0)]
            if let grad = CGGradient(colorsSpace: colorSpace, colors: topShadowColors as CFArray, locations: [0.0, 1.0]) {
                ctx.drawLinearGradient(grad,
                    start: CGPoint(x: windowX, y: windowY + windowH),
                    end: CGPoint(x: windowX, y: windowY + windowH - insetH),
                    options: [])
            }

            // Bottom inner highlight (light catches the lower lip)
            let bottomH = windowH * 0.25
            let bottomColors = [CGColor(gray: 1.0, alpha: 0.0), CGColor(gray: 1.0, alpha: 0.08)]
            if let grad = CGGradient(colorsSpace: colorSpace, colors: bottomColors as CFArray, locations: [0.0, 1.0]) {
                ctx.drawLinearGradient(grad,
                    start: CGPoint(x: windowX, y: windowY + bottomH),
                    end: CGPoint(x: windowX, y: windowY),
                    options: [])
            }

            // Left inner shadow
            let leftW = windowW * 0.2
            let leftColors = [CGColor(gray: 0.0, alpha: 0.2), CGColor(gray: 0.0, alpha: 0.0)]
            if let grad = CGGradient(colorsSpace: colorSpace, colors: leftColors as CFArray, locations: [0.0, 1.0]) {
                ctx.drawLinearGradient(grad,
                    start: CGPoint(x: windowX, y: windowY),
                    end: CGPoint(x: windowX + leftW, y: windowY),
                    options: [])
            }
            ctx.restoreGState()

            // Beveled border: dark top-left, light bottom-right
            // Top edge (dark)
            ctx.saveGState()
            ctx.addPath(bgPath)
            ctx.clip()
            ctx.setStrokeColor(CGColor(gray: 0.0, alpha: 0.35))
            ctx.setLineWidth(1.0)
            ctx.move(to: CGPoint(x: windowX + cornerR, y: windowY + windowH))
            ctx.addLine(to: CGPoint(x: windowX + windowW - cornerR, y: windowY + windowH))
            ctx.strokePath()
            // Bottom edge (light)
            ctx.setStrokeColor(CGColor(gray: 1.0, alpha: 0.1))
            ctx.move(to: CGPoint(x: windowX + cornerR, y: windowY))
            ctx.addLine(to: CGPoint(x: windowX + windowW - cornerR, y: windowY))
            ctx.strokePath()
            ctx.restoreGState()
        } else {
            // Light theme: outer shadow for subtle depth
            ctx.saveGState()
            ctx.setShadow(
                offset: CGSize(width: radius * 0.003, height: -radius * 0.005),
                blur: radius * 0.012,
                color: theme.handShadow.cgColor
            )
            ctx.addPath(bgPath)
            ctx.setFillColor(windowBg)
            ctx.fillPath()
            ctx.restoreGState()

            // Inner top shadow
            ctx.saveGState()
            ctx.addPath(bgPath)
            ctx.clip()
            let insetH = windowH * 0.3
            let shadowColors = [CGColor(gray: 0.0, alpha: 0.12), CGColor(gray: 0.0, alpha: 0.0)]
            if let grad = CGGradient(colorsSpace: colorSpace, colors: shadowColors as CFArray, locations: [0.0, 1.0]) {
                ctx.drawLinearGradient(grad,
                    start: CGPoint(x: windowX, y: windowY + windowH),
                    end: CGPoint(x: windowX, y: windowY + windowH - insetH),
                    options: [])
            }
            // Bottom highlight
            let bottomH = windowH * 0.25
            let hlColors = [CGColor(gray: 1.0, alpha: 0.0), CGColor(gray: 1.0, alpha: 0.2)]
            if let grad = CGGradient(colorsSpace: colorSpace, colors: hlColors as CFArray, locations: [0.0, 1.0]) {
                ctx.drawLinearGradient(grad,
                    start: CGPoint(x: windowX, y: windowY + bottomH),
                    end: CGPoint(x: windowX, y: windowY),
                    options: [])
            }
            ctx.restoreGState()

            // Border
            ctx.addPath(bgPath)
            ctx.setStrokeColor(theme.numberColor.withAlphaComponent(0.18).cgColor)
            ctx.setLineWidth(0.5)
            ctx.strokePath()
        }

        // Date text
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: textColor
        ]
        let size = (text as NSString).size(withAttributes: attributes)
        let textPoint = CGPoint(
            x: windowX + (windowW - size.width) / 2,
            y: windowY + (windowH - size.height) / 2
        )
        (text as NSString).draw(at: textPoint, withAttributes: attributes)
    }

    // MARK: - Temperature display

    private func drawTemperature(ctx: CGContext, width: CGFloat, height: CGFloat, text: String, lumeColor: NSColor) {
        let minSide = min(width, height)
        let margin = minSide * 0.05
        let rightEdge = width - margin

        let tempFontSize = minSide * 0.032
        let tempFont = NSFont(name: "Futura-Medium", size: tempFontSize) ?? NSFont.systemFont(ofSize: tempFontSize, weight: .medium)

        if isNightMode {
            let tempAttrs: [NSAttributedString.Key: Any] = [
                .font: tempFont,
                .foregroundColor: lumeColor.withAlphaComponent(0.7)
            ]
            let tempSize = (text as NSString).size(withAttributes: tempAttrs)
            let tempPoint = CGPoint(x: rightEdge - tempSize.width, y: margin)
            ctx.saveGState()
            ctx.setShadow(offset: .zero, blur: tempFontSize * 0.3 * glowIntensity, color: lumeColor.withAlphaComponent(0.5 * glowIntensity).cgColor)
            (text as NSString).draw(at: tempPoint, withAttributes: tempAttrs)
            ctx.restoreGState()

            if let city = currentCity {
                let cityFontSize = minSide * 0.018
                let cityFont = NSFont(name: "Futura-Medium", size: cityFontSize) ?? NSFont.systemFont(ofSize: cityFontSize, weight: .medium)
                let cityAttrs: [NSAttributedString.Key: Any] = [
                    .font: cityFont,
                    .foregroundColor: lumeColor.withAlphaComponent(0.4)
                ]
                let citySize = (city as NSString).size(withAttributes: cityAttrs)
                let cityY = margin + tempSize.height + minSide * 0.004
                (city as NSString).draw(at: CGPoint(x: rightEdge - citySize.width, y: cityY), withAttributes: cityAttrs)
            }
            return
        }

        // Perceived brightness (ITU-R BT.601 luma: Y = R×0.299 + G×0.587 + B×0.114).
        var bgBrightness: CGFloat = 1.0
        if let rgb = effectiveBackgroundColor.usingColorSpace(.deviceRGB) {
            bgBrightness = rgb.redComponent * 0.299 + rgb.greenComponent * 0.587 + rgb.blueComponent * 0.114
        }
        let alpha: CGFloat = bgBrightness < 0.4 ? 0.7 : 0.5

        let tempAttrs: [NSAttributedString.Key: Any] = [
            .font: tempFont,
            .foregroundColor: effectiveDigitsColor.withAlphaComponent(alpha)
        ]
        let tempSize = (text as NSString).size(withAttributes: tempAttrs)
        (text as NSString).draw(at: CGPoint(x: rightEdge - tempSize.width, y: margin), withAttributes: tempAttrs)

        // City name (above temperature)
        if let city = currentCity {
            let cityFontSize = minSide * 0.018
            let cityFont = NSFont(name: "Futura-Medium", size: cityFontSize) ?? NSFont.systemFont(ofSize: cityFontSize, weight: .medium)
            let cityAttrs: [NSAttributedString.Key: Any] = [
                .font: cityFont,
                .foregroundColor: effectiveDigitsColor.withAlphaComponent(alpha * 0.7)
            ]
            let citySize = (city as NSString).size(withAttributes: cityAttrs)
            let cityY = margin + tempSize.height + minSide * 0.004
            (city as NSString).draw(at: CGPoint(x: rightEdge - citySize.width, y: cityY), withAttributes: cityAttrs)
        }
    }

    // MARK: - Center dot

    private func drawCenterDot(ctx: CGContext, cx: CGFloat, cy: CGFloat, radius: CGFloat) {
        let dotRadius = radius * 0.035
        let dotRect = CGRect(
            x: cx - dotRadius, y: cy - dotRadius,
            width: dotRadius * 2, height: dotRadius * 2
        )
        let dotColor = isNightMode ? NSColor(white: 0.15, alpha: 1.0) : effectiveAccentColor
        ctx.setFillColor(dotColor.cgColor)
        ctx.fillEllipse(in: dotRect)
    }

    private func drawSecondHandRing(ctx: CGContext, cx: CGFloat, cy: CGFloat, radius: CGFloat) {
        let dotRadius = radius * 0.035
        let ringRadius = dotRadius * 0.8
        let ringRect = CGRect(
            x: cx - ringRadius, y: cy - ringRadius,
            width: ringRadius * 2, height: ringRadius * 2
        )
        let ringColor = isNightMode ? NSColor(white: 0.12, alpha: 1.0) : theme.secondHand
        ctx.setFillColor(ringColor.cgColor)
        ctx.fillEllipse(in: ringRect)
    }

    private func drawAxisPin(ctx: CGContext, cx: CGFloat, cy: CGFloat, radius: CGFloat) {
        let pinRadius = radius * 0.01
        let pinRect = CGRect(
            x: cx - pinRadius, y: cy - pinRadius,
            width: pinRadius * 2, height: pinRadius * 2
        )
        ctx.setFillColor(NSColor(white: 0.41, alpha: 1.0).cgColor)
        ctx.fillEllipse(in: pinRect)
    }
}

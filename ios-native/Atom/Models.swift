import Foundation

struct Celebration: Decodable, Equatable { var rank: String; var img: String; var unlocks: [String]; var tier: Bool? = nil; var old: String? = nil; var big: Int? = nil; var prizes: [Prize]? = nil }
/// Something just won, with its picture, so it can be put on right there.
struct Prize: Decodable, Equatable, Identifiable { var cat: String; var id: String; var name: String; var img: String; var c: [String]; var key: String { cat + ":" + id } }

struct Mission: Decodable, Identifiable { var id: String; var text: String; var have: Int; var of: Int; var done: Bool { have >= of } }

struct HomeInfo: Decodable {
    struct Go: Decodable { var topic: String; var unit: Double; var name: String; var label: String; var first: Bool }
    struct Weekly: Decodable { var name: String; var text: String; var have: Int; var of: Int }
    struct Boss: Decodable { var name: String; var color: String; var beat: Bool; var unit: Double? }
    struct Season: Decodable { var name: String; var color: String; var level: Int; var xp: Double; var need: Double }
    struct Pass: Decodable { var id: String; var name: String; var have: Int; var of: Int }
    var name: String; var hello: String; var rp: Double; var rank: String; var img: String; var lo: Double; var hi: Double; var nextRank: String
    var title: String; var stamp: String; var streak: Int; var shields: Int; var warm: Bool; var started: Bool
    var go: Go?; var pre: Int; var missions: [Mission]; var weekly: Weekly; var mistakes: Int; var canReview: Bool; var mystery: String
    var boss: Boss; var season: Season; var pass: Pass?; var best: Int; var t10: Ten?; var world: Double; var ftest: FullTest
    struct FullTest: Decodable { var ready: Bool; var sub: String; var going: Bool; var last: Int }
    struct Ten: Decodable { var have: Int; var of: Int; var done: Bool }
}

struct Topic: Decodable, Identifiable, Hashable { var id: String; var name: String; var mastered: Bool; var have: Int; var need: Int; var flag: Bool; var right: Int; var lesson: Bool }

struct MathUnit: Decodable, Identifiable, Hashable {
    /// Something that has to be done before the unit opens.
    struct Need: Decodable, Hashable { var text: String; var done: Bool; var unit: Double }
    var open: Bool?; var steps: [Need]?
    var n: Double; var label: String; var name: String; var color: String; var glyph: String; var mastered: Int
    var passed: Bool; var perfect: Bool; var best: Int; var ready: Bool; var testing: Bool; var test: Int; var wait: Bool; var flags: Int; var topics: [Topic]
    var id: Double { n }
    var honors: Bool { n > 10 }
    /// Honors units count from 1 again.
    var number: String { let k = honors ? n - 10 : n; return k == k.rounded() ? "\(Int(k))" : "\(k)" }
}

struct Question: Decodable, Equatable {
    var ask: String; var askES: String; var eq: String; var eq2: String; var vis: String; var type: String; var fmt: String
    var choices: [String]; var choicesES: [String]; var topic: String; var right: Int; var show: String; var rights: [Int]?
}
/// A formula and its picture.
struct Formula: Decodable, Identifiable { var name: String; var text: String; var pic: String; var id: String { name } }
struct Solution: Decodable, Equatable { var lead: String; var steps: [String]; var work: String; var leadES: String?; var stepsES: [String]? }
struct Feedback: Decodable, Equatable { var kind: String; var title: String; var note: String; var rp: String; var sol: Solution?; var why: String; var whyES: String?; var final: Bool; var answer: String? }

struct LessonInfo: Decodable { var mv: Moving?; var id: String; var name: String; var unit: String; var idea: String; var ideaES: String; var keys: [String]; var q: Question; var sol: Solution; var shown: Int; var total: Int; var answer: String }

struct ResultInfo: Decodable {
    struct Row: Decodable, Identifiable { var id: String; var name: String; var ok: Bool; var text: String }
    var kind: String; var good: Bool; var big: String; var title: String; var text: String; var rp: Double?; var note: String?; var unlocks: [String]?; var prizes: [Prize]?; var pct: Int?
    var rows: [Row]; var unit: Double; var topic: String; var again: String; var k: Int?; var a: Int?; var s: Int?; var streak: Int?; var path: [String]?; var solid: [String]?
}

/// Whatever a practice session is showing right now.
struct SessionView: Decodable {
    var screen: String
    var mode: String?; var id: Int?; var un: Double?; var title: String?; var unit: String?; var sub: String?; var i: Int?; var n: Int?
    var q: Question?; var done: Bool?; var tries: Int?; var hint: String?; var hintES: String?; var hintSteps: [String]?; var hintStepsES: [String]?; var hintWork: String?
    var canHint: Bool?; var hintLabel: String?; var skip: Bool?; var lives: Int?; var hp: Double?; var boss: String?; var until: Double?
    var score: Int?; var correct: Int?; var total: Int?; var streak: Int?; var rp: Double?; var mastered: Bool?; var need: Int?; var have: Int?; var warmStart: Bool?
    var fb: Feedback?; var next: String?; var lnKind: String?; var ln: LineInfo?; var drag: DragInfo?; var gapOffer: String?; var skipLabel: String?; var track: [Bool]?; var ms: [Int]?; var fm: Bool?; var calc: Bool?; var pad: Bool?
    var lesson: LessonInfo?; var result: ResultInfo?
    var toasts: [[String]]?; var sounds: [String]?; var celeb: Celebration?
}

/// What Atom is wearing and how things look.
struct Look: Decodable, Equatable {
    struct Sound: Decodable, Equatable { var type: String; var mul: Double; var len: Double; var gap: Double; var vol: Double }
    var theme = "auto"; var hat = ""; var face = ""; var neck = ""; var fire = ""; var color = "g_base_x"; var accent: [String] = []; var celeb = ""; var stamp = ""; var title = "Rookie"
    var sound = Sound(type: "triangle", mul: 1, len: 1, gap: 0, vol: 1)
    var name: [String]? = nil; var font: String? = nil; var pivot: String? = nil; var wfx: String? = nil; var win: [[Double]]? = nil     // Reading only
    /// What Atom wore last time, for the loading screen, which comes before anything else is ready.
    static var worn: Look { var l = Look(); if let w = UserDefaults.standard.stringArray(forKey: "worn"), w.count >= 4 { l.hat = w[0]; l.face = w[1]; l.neck = w[2]; l.color = w[3]; if w.count > 4 { l.fire = w[4] } }; return l }
    func remember() { UserDefaults.standard.set([hat, face, neck, color, fire], forKey: "worn") }
}
struct RewardCat: Decodable, Identifiable, Hashable { var pic: String?; var id: String; var name: String; var sub: String; var have: Int; var of: Int; var using: String }
struct RewardItem: Decodable, Identifiable, Hashable { var id: String; var name: String; var on: Bool; var use: Bool; var need: String; var have: Double; var of: Double; var img: String; var c: [String]; var group: String }

struct SeasonInfo: Decodable {
    struct Item: Decodable, Identifiable { var lvl: Int; var cat: String; var label: String; var id: String; var name: String; var got: Bool; var img: String; var c: [String]? }
    struct Pass: Decodable, Identifiable { struct Reward: Decodable { var need: Int; var name: String; var cat: String; var got: Bool }
        var id: String; var name: String; var state: String; var when: String; var have: Int; var goal: Int?; var unit: String?; var items: [Reward] }
    var name: String; var color: String; var level: Int; var max: Int; var xp: Double; var need: Double; var mins: Int?; var ends: String; var items: [Item]; var passes: [Pass]
}
struct StatsInfo: Decodable {
    struct Day: Decodable { var d: String; var n: Int; var today: Bool }
    var right: Int; var streak: Int; var dayBest: Int; var row: Int; var mastered: Int; var topics: Int; var tests: Int; var units: Int; var quick: Int; var mystery: Int; var week: [Day]; var days: [String: Int]
}
struct Badge: Decodable, Identifiable { var id: String; var name: String; var how: String; var mark: String; var color: String; var on: Bool }
struct Prefs: Decodable, Equatable { var name = ""; var spanish = false; var ramp = true; var sound = true; var haptics = true; var simple = false; var reminder = ""; var lang: String? = nil; var honors: Bool? = nil }
struct WordInfo: Decodable, Identifiable { var def: String; var es: String; var esDef: String; var word: String?; var id: String { (word ?? "") + def } }
struct UnitName: Decodable, Identifiable { var n: Double; var label: String; var name: String; var id: Double { n } }

import AppKit
import Foundation
import RealityKit
struct AppLanguage {}
struct AppLocale { var language = AppLanguage(); func text(_ v: String.LocalizationValue, table: String = "") -> String { String(localized: v) } }
struct Prose {}
struct GuideStep { var text = Prose(); var isRegional = false }
struct GuideDocument { var id = "", version = 0, bundledContent: String? = "", medical = false, discreet = false
  var title = Prose(), scope: Prose? = nil, steps: [GuideStep] = []
  func render(_ p: Prose, _ l: AppLanguage) -> String { "" } }
typealias Guide = GuideDocument
struct GuideLibrary { static let appGuides: Set<String> = []; var guides: [GuideDocument] = [] }

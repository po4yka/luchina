@testable import Luchina
import Testing

@Suite struct PackTests {
    private let app = AppLocale(language: .english, region: "GB")

    private func form() -> PackForm {
        var form = PackForm()
        form.addPerson()
        form.people[0].weight = "50"
        form.people[1].weight = "80"
        form.items[0].amount = "8"
        form.addItem()
        form.items[1].kind = .water
        form.items[1].amount = "3"
        return form
    }

    @Test func `water moves to the person with a free capacity`() throws {
        let output = try #require(form().output(.metric, locale: app.locale).value)
        #expect(output.before.map(\.weight) == [11, 0])
        #expect(output.before[0].excess == 1)
        #expect(output.moves == [PackMove(item: 1, from: 0, to: 1)])
        #expect(output.after.map(\.weight) == [8, 3])
    }

    @Test func `an item without a weight is not zero and not in the plan`() throws {
        var form = form()
        form.items.insert(PackForm.Item(name: "Tent", carrier: form.people[0].id), at: 0)
        let output = try #require(form.output(.metric, locale: app.locale).value)
        #expect(!output.before[0].complete && output.before[1].complete)
        // The position must still give the water and not the item before it.
        let item = form.items[Int(output.moves[0].item)]
        #expect(item.kind == .water && form.name(item, app: app) == "Item 3")
    }

    @Test func `an empty weight gives an unknown limit`() throws {
        var form = form()
        form.people[0].weight = ""
        let output = try #require(form.output(.metric, locale: app.locale).value)
        #expect(output.before[0].limit == nil && output.before[0].excess == nil)
        form.people[0].weight = "x"
        guard case .invalid = form.output(.metric, locale: app.locale) else { Issue.record("Text is not a weight"); return }
        guard case .missing = PackForm().output(.metric, locale: app.locale) else { Issue.record("An empty form has no result"); return }
    }

    @Test func `digits never change their meaning`() {
        var form = form()
        form.people[0].basis = .child
        #expect(form.people[0].weight == "50")
        form.people[0].basis = .own
        #expect(form.people[0].weight.isEmpty)
        form.items[1].kind = .weight
        #expect(form.items[1].amount.isEmpty)
    }

    @Test func `the items of a removed person stay in the sum`() throws {
        var form = form()
        form.items[1].carrier = form.people[1].id
        form.remove(form.people[1])
        let output = try #require(form.output(.metric, locale: app.locale).value)
        #expect(output.before.map(\.weight) == [11])
        form.remove(form.people[0])
        #expect(form.people.count == 1)
    }

    @Test func `US units and a change of units`() throws {
        var form = PackForm()
        form.people[0].weight = "100"
        form.items[0].kind = .water
        form.items[0].amount = "1"
        let output = try #require(form.output(.us, locale: app.locale).value)
        #expect(abs(output.before[0].weight - 3.785411784) < 1e-8)
        #expect(abs(try #require(output.before[0].limit) - 9.0718474) < 1e-8)
        form.items[0].kind = .weight
        form.items[0].amount = "20"
        let load = try #require(form.output(.us, locale: app.locale).value).before[0]
        #expect(load.excess == 0)
        #expect(app.amount(load.weight, .pound, from: .kilogram, .up, digits: 2) == "20 lb")
        form.clearWeights()
        #expect(form.people[0].weight.isEmpty && form.items[0].amount.isEmpty)
    }
}

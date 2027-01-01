import Foundation
@testable import Luchina
import Testing

/// 15 June 2026.
private let today = Date(timeIntervalSince1970: 1_781_524_800)

private func label(_ lines: String...) -> SupplyLabel { SupplyLabel(lines.map { LabelLine(text: $0) }, today: today) }

private func date(_ line: String) -> LabelDate? { label(line).dates.first }

private func day(_ year: Int, _ month: Int, _ day: Int) -> ExpirationDay { ExpirationDay(year: year, month: month, day: day)! }

struct SupplyLabelTests {
    @Test func `a printed day accepts only days in the calendar`() {
        #expect(ExpirationDay(year: 2027, month: 2, day: 29) == nil)
        #expect(ExpirationDay(year: 2028, month: 2, day: 29) != nil)
        #expect(ExpirationDay(year: 2027, month: 13, day: 1) == nil)
        #expect(ExpirationDay(lastDayOf: 2, year: 2028) == day(2028, 2, 29))
        #expect(ExpirationDay(lastDayOf: 4, year: 2027) == day(2027, 4, 30))
        #expect(ExpirationDay(lastDayOf: 0, year: 2027) == nil)
    }

    @Test(arguments: [
        "Best before 03.04.2027", "Best before: 2027-04-03", "Best before end 3 April 2027", "USE BY 03 APR 2027", "EXP APR 03 2027",
        "Best before April 3rd, 2027", "Годен до 03.04.2027", "ГОДЕН ДО: 3 апреля 2027 г.", "Употребить до 03 апр 2027", "Вжити до 03.04.2027", "Придатний до 3 квітня 2027",
        "Mindestens haltbar bis 03. April 2027", "MHD 03.04.2027", "À consommer de préférence avant le 3 avril 2027", "DLC 03.04.2027",
        "Consumir preferentemente antes del 3 de abril de 2027", "Cad. 03-ABR-2027", "Da consumarsi preferibilmente entro il 3 aprile 2027", "Scad. 03.04.2027",
        "Najlepiej spożyć przed 3 kwietnia 2027", "Należy spożyć do: 03.04.2027", "ვარგისია 3 აპრილი 2027", "BBE 03.04.2027 14:35 L2345", "BBE 03APR27",
        "A se consuma de preferință înainte de 3 aprilie 2027",
        "Consumir de preferência antes de 3 de abril de 2027",
        "Ανάλωση κατά προτίμηση πριν από 3 Απριλίου 2027",
        "Minőségét megőrzi: 2027. április 3.",
        "Minimální trvanlivost do 3. dubna 2027",
        "Yaroqlilik muddati: 3 aprel 2027",
        "Жарамдылық мерзімі 3 сәуір 2027",
        "Geriausias iki 2027-04-03",
        "Ieteicams līdz 3. aprīlim 2027",
        "Parim enne 3. aprill 2027",
        "Bäst före 3 april 2027",
        "Bedst før 3. april 2027",
        "Parasta ennen 3. huhtikuuta 2027",
        "Uporabno najmanj do 3. aprila 2027",
        "Պիտանի է մինչև 3 ապրիլի 2027",
        "Son istifadə tarixi: 3 aprel 2027",
        "Жарактуулук мөөнөтү 3 апрель 2027",
        "Мӯҳлати истифода то 3 апрели 2027",
        "Ýaramlylyk möhleti: 3 aprel 2027",
    ])
    func `a clear expiration date has one reading in each language`(_ line: String) throws {
        let found = label(line).dates
        #expect(found.count == 1)
        let date = try #require(found.first)
        #expect(date.readings == [day(2027, 4, 3)])
        #expect(date.meaning == .expiry && date.clear && !date.wholeMonth)
    }

    @Test(arguments: [
        "EXP 04/2027", "Best before end 04.2027", "BBE APR 2027", "Годен до 04.2027", "Годен до конца апреля 2027", "Haltbar bis Ende 04/2027", "EXP 2027-04", "Consumir antes de fin de abril 2027",
        "Najlepiej spożyć przed końcem: 04.2027", "Scadenza aprile 2027",
    ])
    func `a date without a day uses the last day of the month and says so`(_ line: String) throws {
        let date = try #require(date(line))
        #expect(date.readings == [day(2027, 4, 30)])
        #expect(date.wholeMonth && date.clear)
    }

    @Test func `an ambiguous date keeps every reading`() throws {
        for line in ["EXP 03/04/27", "EXP 03-04-27", "Годен до 03/04/2027", "EXP 03 04 27"] {
            let date = try #require(date(line))
            #expect(date.readings == [day(2027, 4, 3), day(2027, 3, 4)], "\(line)")
            #expect(!date.clear)
        }
        // Some countries print the year first.
        let short = try #require(date("EXP 26.03.27"))
        #expect(short.readings == [day(2027, 3, 26), day(2026, 3, 27)] && !short.clear)
        // An old package must not become a new one because one reading is more usual.
        let old = try #require(date("EXP 27.03.15"))
        #expect(old.readings == [day(2015, 3, 27), day(2027, 3, 15)] && !old.clear)
        let named = try #require(date("EXP 26 MAR 27"))
        #expect(named.readings == [day(2027, 3, 26), day(2026, 3, 27)] && !named.clear)
        let compact = try #require(date("EXP 03042027"))
        #expect(compact.readings == [day(2027, 4, 3), day(2027, 3, 4)] && !compact.clear)
        // Packages from the United States can print the month first with points.
        #expect(date("BEST BY 03.04.27")?.readings == [day(2027, 4, 3), day(2027, 3, 4)])
        let month = try #require(date("EXP 042027"))
        #expect(month.readings.contains(day(2027, 4, 30)) && month.unsure && !month.clear)
        #expect(date("EXP 202704")?.readings == [day(2027, 4, 30)] && date("EXP 202704")?.clear == false)
        let line = try #require(date("BBE MAR 27 14"))
        #expect(line.readings == [day(2014, 3, 27), day(2027, 3, 31)] && !line.clear)
        #expect(date("USE BY 03 APR 14.35")?.clear == false)
        #expect(date("EXP 13/04/27")?.readings == [day(2027, 4, 13)])
        #expect(date("EXP 04/13/2027")?.readings == [day(2027, 4, 13)])
        #expect(date("EXP 05/05/2027")?.clear == true)
    }

    @Test func `a pair of short numbers is always a question`() throws {
        for line in ["EXP 03/27", "Годен до 03.27", "EXP MAR 27"] {
            let date = try #require(date(line), "\(line)")
            #expect(date.readings == [day(2027, 3, 31)] && date.unsure && !date.clear)
        }
        #expect(date("EXP 27/28") == nil)
    }

    @Test func `production and expiration dates stay apart`() {
        let both = label("Изготовлено 01.02.2026 Годен до 01.02.2027").dates
        #expect(both.map(\.meaning) == [.production, .expiry])
        #expect(both.map(\.readings) == [[day(2026, 2, 1)], [day(2027, 2, 1)]])
        for line in ["MFG 01.02.2026", "Packed on 01.02.2026", "Дата изготовления: 01.02.2026", "Виготовлено 01.02.2026", "Hergestellt am 01.02.2026", "Fabriqué le 01.02.2026",
                     "Fecha de envasado 01.02.2026", "Prodotto il 01.02.2026", "Data produkcji 01.02.2026", "დამზადებულია 01.02.2026",
                     "Ambalat la 01.02.2026",
                     "Embalado em 01.02.2026",
                     "Συσκευάστηκε στις 01.02.2026",
                     "Csomagolva: 2026.02.01.",
                     "Baleno 01.02.2026",
                     "Qadoqlangan sana: 01.02.2026",
                     "Қапталған күні 01.02.2026",
                     "Supakuota 2026-02-01",
                     "Iepakots 01.02.2026",
                     "Pakendatud 01.02.2026",
                     "Förpackad 01.02.2026",
                     "Pakket den 01.02.2026",
                     "Pakattu 01.02.2026",
                     "Pakirano 01.02.2026",
                     "Փաթեթավորված է 01.02.2026",
                     "Qablaşdırma tarixi: 01.02.2026",
                     "Таңгакталган күнү 01.02.2026",
                     "Санаи бастабандӣ 01.02.2026",
                     "Gaplanan senesi: 01.02.2026"] {
            #expect(date(line)?.meaning == .production, "\(line)")
        }
    }

    @Test(arguments: [
        "01.02.2026", "Sell by 01.02.2026", "Изготовлен / годен до: 01.02.2026", "Годен 12 месяцев 01.02.2026", "Best before 12 months from production 01.02.2026",
        "Срок годности 6 мес. с даты изготовления 01.02.2026", "Export 01.02.2026", "Mindestens 12 Monate haltbar ab 01.02.2026", "12 Monate haltbar: 01.02.2026",
        "Срок годности с 01.02.2026", "Годен с 01.02.2026 до 01.02.2027", "Придатний з 01.02.2026", "Haltbar bis siehe Deckel, Abfülldatum 01.02.2026",
        "Годен до: см. крышку. Изг. 01.02.2026", "EXP see lid, PRD 01.02.2026", "03.04.2027 EXP 03.04.2025 MFD", "01.02.2026 MFD 01.02.2027 EXP",
    ])
    func `a date without a certain meaning is a question`(_ line: String) throws {
        let found = label(line).dates
        #expect(!found.isEmpty && found.allSatisfy { $0.meaning == .unknown && !$0.clear })
    }

    @Test func `words on another line do not give a date its meaning`() {
        let columns = label("Изготовлено", "Годен до", "01.02.2026", "01.02.2027").dates
        #expect(columns.map(\.meaning) == [.unknown, .unknown])
    }

    @Test(arguments: ["8 800 100 12 27", "+49 30 12-03-27-44", "12:30", "Fat 10.5 g", "31.02.2027", "EN 13432", "192.168.10.12", "03/27", "1/2", "Main st. 12"])
    func `other numbers are not dates`(_ line: String) {
        #expect(label(line).dates.isEmpty)
    }

    @Test func `quantities use the units of the inventory`() {
        func values(_ line: String) -> [String] { label(line).quantities.map { "\($0.amount) \($0.unit)" } }
        #expect(values("1.5 L") == ["1.5 litre"])
        #expect(values("Объём 1,5 л") == ["1.5 litre"])
        #expect(values("500ml") == ["0.5 litre"])
        #expect(values("75 cl") == ["0.75 litre"])
        #expect(values("0,330 L") == ["0.33 litre"])
        #expect(values("Масса нетто 800 г") == ["0.8 kilogram"])
        #expect(values("6 x 1,5 L") == ["9.0 litre", "1.5 litre"])
        #expect(values("6х0,5 л") == ["3.0 litre", "0.5 litre"])
        #expect(values("10 шт.") == ["10.0 piece"])
        #expect(values("8 порций") == ["8.0 serving"])
        #expect(values("99 Вт·ч") == ["99.0 wattHour"])
        #expect(label("6 × 1.5 L").quantities.first?.text == "6 × 1.5 L")
    }

    @Test(arguments: ["1.500 ml", "1,000 g", "per 100 g", "на 100 г", "kJ/100 g", "EXP 03.04.27 L2345", "0 L", "0.33 g", "L 1234", "12:30 L", "Годен до конца 2027 г."])
    func `uncertain amounts are not suggested`(_ line: String) {
        #expect(label(line).quantities.isEmpty)
    }

    @Test func `large print comes first in the names`() {
        let found = SupplyLabel([
            LabelLine(text: "Состав: вода", height: 0.02), LabelLine(text: "Вода питьевая", height: 0.1), LabelLine(text: "1,5 л", height: 0.2),
            LabelLine(text: "Годен до 03.04.2027", height: 0.15), LabelLine(text: "ВОДА ПИТЬЕВАЯ", height: 0.05), LabelLine(text: "4600", height: 0.3),
        ], today: today)
        #expect(found.names == ["Вода питьевая", "Состав: вода"])
    }

    @Test func `only a product number identifies a product`() {
        #expect(ProductCode.normalized("4006381333931") == "4006381333931")
        #expect(ProductCode.normalized("4006381333932") == nil)
        // The same package can give 12, 13 or 14 digits.
        #expect(ProductCode.normalized("036000291452") == "0036000291452")
        #expect(ProductCode.normalized("0036000291452") == "0036000291452")
        #expect(ProductCode.normalized("00036000291452") == "0036000291452")
        #expect(ProductCode.normalized("04252614") == "0042100005264")
        #expect(ProductCode.normalized("96385074") == "96385074")
        for other in ["", "https://example.com/1", "00000000", "2000000000008", "0200000000004", "12345", "٤٠٠٦٣٨١٣٣٣٩٣١"] {
            #expect(ProductCode.normalized(other) == nil, "\(other)")
        }
    }

    @Test func `another side adds only new text`() {
        var reading = LabelReading(codes: ["1"], lines: [LabelLine(text: "A", height: 1)])
        reading.add(LabelReading(codes: ["1", "2"], lines: [LabelLine(text: "A", height: 2), LabelLine(text: "B")]))
        #expect(reading.codes == ["1", "2"])
        #expect(reading.lines.map(\.text) == ["A", "B"])
        reading.add(LabelReading(lines: [LabelLine(text: "C"), LabelLine(text: "C", height: 1)]))
        #expect(reading.lines.map(\.text) == ["A", "B", "C"])
        #expect(LabelReading().isEmpty && !reading.isEmpty)
    }
}

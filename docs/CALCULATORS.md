# Household calculators

Open **Now → Tools**. The list has a search field. It finds a tool by its title, its description and other words, in the interface language. One guide step also links to each tool, through `Tool.guides`.

All seven tools work without a network and with a locked plan. They save no input and send no data. A tool must not read the private plan, and a [boundary test](../scripts/tests/test_tools.py) checks this. Thus the user enters each value, and the tools do not offer to read the plan. No specialist has reviewed the tools, and each screen says this.

## Common rules

[CalculatorSupport](../Luchina/Features/Tools/CalculatorSupport.swift) holds the units, the text input, the rounding and the result rows. The calculations are in Rust.

- An empty field is a missing value. It gives no result. Zero is a value where it is possible, for example for a detour or an empty stock. An item without a weight makes the load of its carrier incomplete. The screen says this, and the carrier receives no other item.
- The region selects metric or US units at the start. A change of units clears the values that have a unit, because the same digits then have a different meaning. The digits use the selected number format. The unit symbols use the interface language.
- Loads and needs round up. Ranges, supplies and days round down. Wind chill and heat index round to the nearest degree, because the two weather services publish whole degrees and set the levels for them.
- `MARGIN` in [units.rs](../Core/src/units.rs) is one third. It makes the worse end of a range worse if there is no sourced value. It is our decision and has no source. The screens call it an assumption of the app.
- No text calls a result safe.

All sources were read on 1 January 2027.

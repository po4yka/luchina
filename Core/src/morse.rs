/// One light flash or tone. The caller selects the length of a unit.
#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Record)]
pub struct MorsePulse {
    pub on: bool,
    pub units: u32,
}

#[derive(Debug, Default, PartialEq, Eq, uniffi::Record)]
pub struct Morse {
    pub code: String,
    /// Empty if the text has no characters to send or has an unsupported character.
    pub pulses: Vec<MorsePulse>,
    pub unsupported: Vec<String>,
}

// Rec. ITU-R M.1677-1 defines the characters. Phone keyboards insert the typographic variants.
fn code(character: char) -> Option<&'static str> {
    Some(match character.to_ascii_uppercase() {
        'A' => ".-",
        'B' => "-...",
        'C' => "-.-.",
        'D' => "-..",
        'E' => ".",
        'É' | 'é' => "..-..",
        'F' => "..-.",
        'G' => "--.",
        'H' => "....",
        'I' => "..",
        'J' => ".---",
        'K' => "-.-",
        'L' => ".-..",
        'M' => "--",
        'N' => "-.",
        'O' => "---",
        'P' => ".--.",
        'Q' => "--.-",
        'R' => ".-.",
        'S' => "...",
        'T' => "-",
        'U' => "..-",
        'V' => "...-",
        'W' => ".--",
        'X' | '×' => "-..-",
        'Y' => "-.--",
        'Z' => "--..",
        '1' => ".----",
        '2' => "..---",
        '3' => "...--",
        '4' => "....-",
        '5' => ".....",
        '6' => "-....",
        '7' => "--...",
        '8' => "---..",
        '9' => "----.",
        '0' => "-----",
        '.' => ".-.-.-",
        ',' => "--..--",
        ':' => "---...",
        '?' => "..--..",
        '\'' | '‘' | '’' => ".----.",
        '-' | '–' | '—' | '−' => "-....-",
        '/' => "-..-.",
        '(' => "-.--.",
        ')' => "-.--.-",
        '"' | '“' | '”' | '„' | '«' | '»' => ".-..-.",
        '=' => "-...-",
        '+' => ".-.-.",
        '@' => ".--.-.",
        _ => return None,
    })
}

/// Encodes text for a signal that repeats. The last gap has the length of a word gap.
#[uniffi::export]
pub fn morse(text: String) -> Morse {
    let mut result = Morse::default();
    for character in text.chars().filter(|c| !c.is_whitespace()) {
        let character = character.to_string();
        if code(character.chars().next().unwrap_or(' ')).is_none()
            && !result.unsupported.contains(&character)
        {
            result.unsupported.push(character);
        }
    }
    let words: Vec<Vec<&str>> = text
        .split_whitespace()
        .map(|word| word.chars().filter_map(code).collect())
        .filter(|word: &Vec<&str>| !word.is_empty())
        .collect();
    result.code = words
        .iter()
        .map(|word| word.join(" "))
        .collect::<Vec<_>>()
        .join(" / ");
    if !result.unsupported.is_empty() {
        return result;
    }
    for word in words {
        for letter in word {
            for sign in letter.chars() {
                result.pulses.push(MorsePulse {
                    on: true,
                    units: if sign == '-' { 3 } else { 1 },
                });
                result.pulses.push(MorsePulse {
                    on: false,
                    units: 1,
                });
            }
            set_gap(&mut result.pulses, 3);
        }
        set_gap(&mut result.pulses, 7);
    }
    result
}

fn set_gap(pulses: &mut [MorsePulse], units: u32) {
    if let Some(last) = pulses.last_mut() {
        last.units = units;
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn units(text: &str) -> Vec<u32> {
        morse(text.into()).pulses.iter().map(|p| p.units).collect()
    }

    #[test]
    fn letters_and_words_have_standard_gaps() {
        assert_eq!(morse("Et a".into()).code, ". - / .-");
        assert_eq!(units("Et a"), [1, 3, 3, 7, 1, 1, 3, 7]);
        assert!(
            morse("Et a".into())
                .pulses
                .iter()
                .enumerate()
                .all(|(i, p)| p.on == (i % 2 == 0))
        );
        // The standard word defines the speed and has 50 units with its gap.
        assert_eq!(units("PARIS").iter().sum::<u32>(), 50);
        assert_eq!(units(" PARIS \n PARIS ").iter().sum::<u32>(), 100);
    }

    #[test]
    fn published_codes() {
        assert_eq!(morse("sos".into()).code, "... --- ...");
        assert_eq!(morse("0159".into()).code, "----- .---- ..... ----.");
        assert_eq!(
            morse("The quick brown fox jumps over the lazy dog".into()).code,
            "- .... . / --.- ..- .. -.-. -.- / -... .-. --- .-- -. / ..-. --- -..- / .--- ..- -- .--. ... / --- ...- . .-. / - .... . / .-.. .- --.. -.-- / -.. --- --."
        );
        assert_eq!(morse("é?@".into()).code, "..-.. ..--.. .--.-.");
        assert_eq!(morse("“a—b’".into()).code, morse("\"a-b'".into()).code);
    }

    #[test]
    fn every_supported_character_has_its_own_code() {
        let all = "ABCDEÉFGHIJKLMNOPQRSTUVWXYZ0123456789.,:?'-/()\"=+@";
        let mut codes: Vec<_> = all.chars().map(|c| code(c).unwrap()).collect();
        codes.sort_unstable();
        codes.dedup();
        assert_eq!(codes.len(), all.chars().count());
    }

    #[test]
    fn unsupported_characters_are_listed_and_block_the_signal() {
        let result = morse("SOS Дом №1 Д!".into());
        assert_eq!(result.unsupported, ["Д", "о", "м", "№", "!"]);
        assert!(result.pulses.is_empty());
        assert_eq!(result.code, "... --- ... / .----");
        assert_eq!(morse("ß".into()).unsupported, ["ß"]);
    }

    #[test]
    fn empty_text_has_no_signal() {
        assert_eq!(morse(String::new()), Morse::default());
        assert_eq!(morse(" \n\t".into()), Morse::default());
    }
}

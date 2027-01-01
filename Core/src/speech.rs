use std::panic::{UnwindSafe, catch_unwind};

#[uniffi::export]
pub fn speech_sample_rate() -> u32 {
    tinyasr::SAMPLE_RATE
}

#[derive(Debug, PartialEq, Eq, uniffi::Error)]
pub enum SpeechError {
    Model,
    Language,
}

impl std::fmt::Display for SpeechError {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.write_str(match self {
            Self::Model => "the speech model cannot be read",
            Self::Language => "the speech model does not have this language",
        })
    }
}

impl std::error::Error for SpeechError {}

const THREADS: usize = 2;

#[uniffi::export]
pub fn transcribe(
    model: String,
    voice_detector: String,
    language: String,
    samples: Vec<f32>,
) -> Result<String, SpeechError> {
    guarded(|| write_down(&model, &voice_detector, &language, &samples))
}

fn guarded(
    work: impl FnOnce() -> Result<String, SpeechError> + UnwindSafe,
) -> Result<String, SpeechError> {
    catch_unwind(work).unwrap_or(Err(SpeechError::Model))
}

fn write_down(
    model: &str,
    voice_detector: &str,
    language: &str,
    samples: &[f32],
) -> Result<String, SpeechError> {
    let mut models =
        tinyasr::Models::load_file(model, voice_detector).map_err(|_| SpeechError::Model)?;
    models.set_threads(THREADS);
    let mut recording = tinyasr::Transcription::new(&models, language, tinyasr::DEFAULT_BEAM)
        .map_err(|_| SpeechError::Language)?;
    recording.push(samples);
    recording.finish();
    Ok(join(
        recording
            .flatten()
            .map(|word| (word.text, word.join))
            .collect(),
    ))
}

fn join(words: Vec<(String, bool)>) -> String {
    let mut text = String::new();
    for (word, joined) in words {
        if !joined && !text.is_empty() {
            text.push(' ');
        }
        text.extend(word.chars().map(plain_georgian));
    }
    text
}

fn plain_georgian(letter: char) -> char {
    match letter {
        '\u{1C90}'..='\u{1CBF}' => letter.to_lowercase().next().unwrap_or(letter),
        _ => letter,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn joins_words_and_keeps_capitals_of_other_languages() {
        let words = |list: &[(&str, bool)]| join(list.iter().map(|w| (w.0.into(), w.1)).collect());
        assert_eq!(words(&[]), "");
        assert_eq!(words(&[("Где", false), ("вода?", false)]), "Где вода?");
        assert_eq!(words(&[("你", false), ("好", true)]), "你好");
        assert_eq!(
            words(&[("Სად", false), ("არის", false), ("Tbilisi", false)]),
            "სად არის Tbilisi"
        );
    }

    #[test]
    fn refuses_files_that_are_not_a_model() {
        let file = std::env::temp_dir().join(format!("luchina-speech-{}", std::process::id()));
        std::fs::write(&file, b"not a model").unwrap();
        let path = file.to_str().unwrap().to_string();
        let result = transcribe(path.clone(), path, "ru".into(), vec![0.0; 16_000]);
        std::fs::remove_file(&file).unwrap();
        assert_eq!(result, Err(SpeechError::Model));
    }

    #[test]
    fn a_panic_of_the_decoder_is_a_model_error() {
        let result = guarded(|| panic!("a table of the model is empty"));
        assert_eq!(result, Err(SpeechError::Model));
        assert_eq!(guarded(|| Ok("text".into())), Ok("text".into()));
    }
}

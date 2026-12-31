//! Speech to text with tinyasr. The app gives the files of an installed package, so the core contains no model.

use std::panic::{UnwindSafe, catch_unwind};

/// The rate that `transcribe` expects: one channel, 16 kHz.
#[uniffi::export]
pub fn speech_sample_rate() -> u32 {
    tinyasr::SAMPLE_RATE
}

#[derive(Debug, PartialEq, Eq, uniffi::Error)]
pub enum SpeechError {
    /// The files are not a model that this version can read.
    Model,
    /// The model does not have the language.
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

/// More threads are faster, but each one needs its own buffers.
const THREADS: usize = 2;

/// Writes down a finished recording. The text is empty if nobody speaks.
/// It opens the model for this call only, so no memory stays in use. The call blocks, so do not use the main thread.
#[uniffi::export]
pub fn transcribe(
    model: String,
    voice_detector: String,
    language: String,
    samples: Vec<f32>,
) -> Result<String, SpeechError> {
    guarded(|| write_down(&model, &voice_detector, &language, &samples))
}

/// The decoder expects a complete model. A file with a missing part can stop it with a panic, and the app must show a usual error.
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

/// `true` marks a word that has no space before it.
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

/// The Georgian model starts a sentence with a capital letter (Mtavruli). Georgian text does not do this.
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

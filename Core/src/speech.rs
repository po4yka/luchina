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
    append_words(&mut text, words);
    text
}

fn append_words(text: &mut String, words: impl IntoIterator<Item = (String, bool)>) {
    for (word, joined) in words {
        if !joined && !text.is_empty() {
            text.push(' ');
        }
        text.extend(word.chars().map(plain_georgian));
    }
}

/// The Georgian model starts a sentence with a capital letter (Mtavruli). Georgian text does not do this.
fn plain_georgian(letter: char) -> char {
    match letter {
        '\u{1C90}'..='\u{1CBF}' => letter.to_lowercase().next().unwrap_or(letter),
        _ => letter,
    }
}

#[derive(Default)]
struct Transcript {
    confirmed: String,
    draft: String,
}

impl Transcript {
    fn update(&mut self, events: Vec<tinyasr::Event>) -> String {
        use tinyasr::Event;
        for event in events {
            let replace = matches!(event, Event::Replace(_));
            match event {
                Event::Commit(words) | Event::Replace(words) => {
                    if replace {
                        self.confirmed.clear();
                    }
                    self.draft.clear();
                    append_words(
                        &mut self.confirmed,
                        words.into_iter().map(|w| (w.text, w.join)),
                    );
                }
                Event::Partial { open, tail } => {
                    self.draft = self.confirmed.clone();
                    append_words(
                        &mut self.draft,
                        open.into_iter().chain(tail).map(|w| (w.text, w.join)),
                    );
                }
                Event::Eou { .. } => {}
            }
        }
        if self.draft.is_empty() {
            &self.confirmed
        } else {
            &self.draft
        }
        .clone()
    }
}

type Reply = std::sync::mpsc::Sender<String>;
type Chunk = (Option<Vec<f32>>, Reply);

#[derive(uniffi::Object)]
pub struct LiveSpeech(std::sync::mpsc::SyncSender<Chunk>);

#[uniffi::export]
impl LiveSpeech {
    #[uniffi::constructor]
    pub fn new(
        model: String,
        voice_detector: String,
        language: String,
    ) -> Result<Self, SpeechError> {
        let (send, receive) = std::sync::mpsc::sync_channel::<Chunk>(0);
        let (ready, started) = std::sync::mpsc::channel();
        std::thread::Builder::new()
            .spawn(move || {
                let Ok(mut models) = tinyasr::Models::load_file(model, voice_detector) else {
                    return;
                };
                models.set_threads(THREADS);
                let Ok(mut session) = tinyasr::Session::new(&models, &language, Default::default())
                else {
                    let _ = ready.send(Err(SpeechError::Language));
                    return;
                };
                if ready.send(Ok(())).is_err() {
                    return;
                }
                drop(ready);
                let mut text = Transcript::default();
                for (chunk, reply) in receive {
                    let Some(samples) = chunk else {
                        text.update(session.finish());
                        let _ = reply.send(text.confirmed);
                        break;
                    };
                    if reply.send(text.update(session.push(&samples))).is_err() {
                        break;
                    }
                }
            })
            .map_err(|_| SpeechError::Model)?;
        started.recv().map_err(|_| SpeechError::Model)??;
        Ok(Self(send))
    }

    pub fn push(&self, samples: Vec<f32>) -> Result<String, SpeechError> {
        self.request(Some(samples))
    }

    pub fn finish(&self) -> Result<String, SpeechError> {
        self.request(None)
    }
}

impl LiveSpeech {
    fn request(&self, samples: Option<Vec<f32>>) -> Result<String, SpeechError> {
        let (reply, result) = std::sync::mpsc::channel();
        self.0
            .send((samples, reply))
            .map_err(|_| SpeechError::Model)?;
        result.recv().map_err(|_| SpeechError::Model)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use tinyasr::Event::{Commit, Partial, Replace};

    fn word(text: &str) -> tinyasr::Word {
        tinyasr::Word {
            text: text.into(),
            start: 0.0,
            end: 0.2,
            join: false,
        }
    }

    #[test]
    fn revises_the_draft_and_never_duplicates_committed_words() {
        let mut text = Transcript::default();
        let draft = |tail| Partial {
            open: vec![word("Gate")],
            tail: vec![word(tail)],
        };
        assert_eq!(text.update(vec![draft("two")]), "Gate two");
        assert_eq!(text.update(vec![draft("three")]), "Gate three");
        assert_eq!(
            text.update(vec![Commit(vec![word("Gate"), word("three.")])]),
            "Gate three."
        );
        assert_eq!(text.update(vec![draft("four")]), "Gate three. Gate four");
        assert_eq!(text.update(vec![Replace(vec![word("Სად?")])]), "სად?");
    }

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
        assert!(matches!(
            LiveSpeech::new(path.clone(), path.clone(), "ru".into()),
            Err(SpeechError::Model)
        ));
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

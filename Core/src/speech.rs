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

fn plain_georgian(letter: char) -> char {
    match letter {
        '\u{1C90}'..='\u{1CBF}' => letter.to_lowercase().next().unwrap_or(letter),
        _ => letter,
    }
}

#[derive(Clone, Debug, PartialEq, uniffi::Record)]
pub struct SpeechSpan {
    pub start: f32,
    pub end: f32,
    pub text: String,
}

#[derive(Clone, Default, uniffi::Record)]
pub struct SpeechUpdate {
    pub text: String,
    pub draft: String,
    pub spans: Vec<SpeechSpan>,
}

#[derive(uniffi::Record)]
pub struct SpeechCandidate {
    pub language: String,
    pub probability: f32,
}

#[uniffi::export]
pub fn identify_speech(
    model: String,
    voice_detector: String,
    samples: Vec<f32>,
) -> Result<Vec<SpeechCandidate>, SpeechError> {
    if samples.len() > 30 * tinyasr::SAMPLE_RATE as usize || samples.iter().any(|v| !v.is_finite())
    {
        return Err(SpeechError::Language);
    }
    catch_unwind(|| {
        let read = |path: String| std::fs::read(path).map_err(|_| SpeechError::Model);
        let mut lid =
            tinyasr::lid::Model::from_bytes(&read(model)?).map_err(|_| SpeechError::Model)?;
        lid.set_vad(&read(voice_detector)?)
            .map_err(|_| SpeechError::Model)?;
        lid.set_threads(THREADS);
        let Some(voice) = lid.speech(&samples) else {
            return Ok(vec![]);
        };
        if voice.len() < tinyasr::SAMPLE_RATE as usize / 3 {
            return Ok(vec![]);
        }
        let scores = lid.predict_parallel(&voice, tinyasr::lid::Mode::Fast);
        Ok(lid
            .top(&scores, 3)
            .into_iter()
            .map(|(language, probability)| SpeechCandidate {
                language: language.to_string(),
                probability,
            })
            .collect())
    })
    .unwrap_or(Err(SpeechError::Model))
}

#[derive(Default)]
struct Transcript {
    confirmed: String,
    draft: String,
    spans: Vec<SpeechSpan>,
}

impl Transcript {
    fn update(&mut self, events: Vec<tinyasr::Event>) -> SpeechUpdate {
        use tinyasr::Event;
        for event in events {
            let replace = matches!(event, Event::Replace(_));
            match event {
                Event::Commit(words) | Event::Replace(words) => {
                    if replace {
                        self.confirmed.clear();
                        self.spans.clear();
                    }
                    self.draft.clear();
                    if let (Some(first), Some(last)) = (words.first(), words.last()) {
                        let (start, end, joined) = (first.start, last.end, first.join);
                        let text = join(words.into_iter().map(|w| (w.text, w.join)).collect());
                        if !text.is_empty() {
                            append_words(&mut self.confirmed, [(text.clone(), joined)]);
                            self.spans.push(SpeechSpan { start, end, text });
                        }
                    }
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
        self.snapshot()
    }

    fn snapshot(&self) -> SpeechUpdate {
        SpeechUpdate {
            text: if self.draft.is_empty() {
                self.confirmed.clone()
            } else {
                self.draft.clone()
            },
            draft: self
                .draft
                .strip_prefix(&self.confirmed)
                .unwrap_or_default()
                .trim_start()
                .to_owned(),
            spans: self.spans.clone(),
        }
    }
}

type Reply = std::sync::mpsc::Sender<SpeechUpdate>;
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
                        text.draft.clear();
                        let _ = reply.send(text.snapshot());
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

    pub fn push(&self, samples: Vec<f32>) -> Result<SpeechUpdate, SpeechError> {
        self.request(Some(samples))
    }

    pub fn finish(&self) -> Result<SpeechUpdate, SpeechError> {
        self.request(None)
    }
}

impl LiveSpeech {
    fn request(&self, samples: Option<Vec<f32>>) -> Result<SpeechUpdate, SpeechError> {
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
        assert_eq!(text.update(vec![draft("two")]).text, "Gate two");
        assert_eq!(text.update(vec![draft("three")]).text, "Gate three");
        assert_eq!(
            text.update(vec![Commit(vec![word("Gate"), word("three.")])])
                .text,
            "Gate three."
        );
        assert_eq!(
            text.update(vec![draft("four")]).text,
            "Gate three. Gate four"
        );
        assert_eq!(text.update(vec![Replace(vec![word("Სად?")])]).text, "სად?");
    }

    #[test]
    fn time_codes_only_follow_committed_words() {
        let mut text = Transcript::default();
        let mut tail = word("B");
        tail.end = 2.4;
        let update = text.update(vec![
            Commit(vec![word("A"), tail]),
            Partial {
                open: vec![],
                tail: vec![word("C")],
            },
        ]);
        assert_eq!(
            update.spans,
            vec![SpeechSpan {
                start: 0.0,
                end: 2.4,
                text: "A B".into()
            }]
        );
        assert_eq!(update.text, "A B C");
        assert_eq!(update.draft, "C");
        assert!(text.update(vec![Replace(vec![])]).spans.is_empty());
        assert!(identify_speech(String::new(), String::new(), vec![f32::NAN]).is_err());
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

//! Data in a series of QR codes. The reader restores it from any sufficient set of frames.

use std::sync::{Arc, Mutex, PoisonError};

use ur::{Decoder, Encoder};

/// A frame of this size stays readable on the screen of a small iPhone.
const FRAGMENT: usize = 180;
/// Covers the largest event with its signature, encryption and receipt.
const MAX_FRAMES: usize = 1200;
const MAX_TEXT: usize = 1024;
const KIND: &str = "ur:luchina/";

#[derive(uniffi::Object)]
pub struct CodeWriter(Mutex<Encoder<'static>>);

#[uniffi::export]
pub fn write_codes(data: &[u8]) -> Option<Arc<CodeWriter>> {
    let encoder = Encoder::new(data, FRAGMENT, "luchina").ok()?;
    (encoder.fragment_count() <= MAX_FRAMES).then(|| Arc::new(CodeWriter(Mutex::new(encoder))))
}

#[uniffi::export]
impl CodeWriter {
    /// Upper case lets the QR code use its compact alphanumeric mode.
    pub fn next_frame(&self) -> Option<String> {
        let mut encoder = self.0.lock().unwrap_or_else(PoisonError::into_inner);
        encoder
            .next_part()
            .ok()
            .map(|text| text.to_ascii_uppercase())
    }

    pub fn frames(&self) -> u32 {
        let encoder = self.0.lock().unwrap_or_else(PoisonError::into_inner);
        u32::try_from(encoder.fragment_count()).unwrap_or(u32::MAX)
    }
}

#[derive(Debug, Clone, PartialEq, Eq, uniffi::Record)]
pub struct CodeProgress {
    pub found: u32,
    pub total: u32,
    pub data: Option<Vec<u8>>,
}

#[derive(uniffi::Object)]
pub struct CodeReader(Mutex<Decoder>);

#[uniffi::export]
pub fn read_codes() -> Arc<CodeReader> {
    Arc::new(CodeReader(Mutex::default()))
}

/// The decoder allocates memory for the number of frames that the text claims, so check it first.
fn frame_count(text: &str) -> Option<usize> {
    let (place, _) = text.strip_prefix(KIND)?.split_once('/')?;
    let (_, total) = place.split_once('-')?;
    let total = total.parse().ok()?;
    (1..=MAX_FRAMES).contains(&total).then_some(total)
}

#[uniffi::export]
impl CodeReader {
    /// No value if this is not a Luchina code. A code with other data starts again.
    pub fn read(&self, text: &str) -> Option<CodeProgress> {
        if text.len() > MAX_TEXT {
            return None;
        }
        let text = text.to_ascii_lowercase();
        let total = frame_count(&text)?;
        let mut decoder = self.0.lock().unwrap_or_else(PoisonError::into_inner);
        // A complete decoder ignores new frames, so it cannot tell that the data is different.
        if decoder.complete() || decoder.receive(&text).is_err() {
            let mut next = Decoder::default();
            next.receive(&text).ok()?;
            *decoder = next;
        }
        let data = decoder.message().ok()?;
        Some(CodeProgress {
            found: u32::try_from(decoder.resolved_fragment_count().unwrap_or(0)).ok()?,
            total: u32::try_from(total).ok()?,
            data,
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use proptest::prelude::*;

    fn data(length: usize) -> Vec<u8> {
        (0..length)
            .map(|item| u8::try_from(item * 7 % 251).unwrap())
            .collect()
    }

    #[test]
    fn restores_after_missed_frames() {
        for length in [1, 180, 5000] {
            let writer = write_codes(&data(length)).unwrap();
            let reader = read_codes();
            let mut result = None;
            // The camera misses two of three frames.
            for index in 0..3000 {
                let frame = writer.next_frame().unwrap();
                assert!(frame.len() <= MAX_TEXT);
                if index % 3 == 1 {
                    let progress = reader.read(&frame).unwrap();
                    assert_eq!(progress.total, writer.frames());
                    result = progress.data;
                }
                if result.is_some() {
                    break;
                }
            }
            assert_eq!(result, Some(data(length)));
        }
    }

    #[test]
    fn a_different_code_starts_again() {
        let reader = read_codes();
        let first = write_codes(&data(600)).unwrap();
        reader.read(&first.next_frame().unwrap()).unwrap();
        let second = write_codes(&data(100)).unwrap();
        for _ in 0..2 {
            let progress = reader.read(&second.next_frame().unwrap()).unwrap();
            assert_eq!(progress.data, Some(data(100)));
        }
        assert_eq!(
            reader.read(&first.next_frame().unwrap()).unwrap().data,
            None
        );
    }

    #[test]
    fn refuses_a_claim_of_many_frames() {
        let frame = write_codes(&data(10)).unwrap().next_frame().unwrap();
        let huge = frame.replace("/1-1/", "/1-4000000000/");
        assert_ne!(huge, frame);
        assert_eq!(read_codes().read(&huge), None);
        assert_eq!(read_codes().read("https://example.com"), None);
        assert!(write_codes(&vec![0; FRAGMENT * MAX_FRAMES + 1]).is_none());
        assert!(write_codes(&[]).is_none());
    }

    proptest! {
        #[test]
        fn untrusted_text_never_panics(place in "[0-9]{1,5}-[0-9]{1,4}", body in "[a-z]{0,200}") {
            let _ = read_codes().read(&format!("{KIND}{place}/{body}"));
        }
    }
}

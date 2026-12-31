//! An encrypted connection between two devices that already trust each other (Noise IK).
//! The caller moves the bytes and checks that it trusts `peer` before it answers.

use std::sync::{Arc, Mutex, PoisonError};

use snow::{Builder, HandshakeState, TransportState};

const PATTERN: &str = "Noise_IK_25519_ChaChaPoly_SHA256";
const MAX_PACKET: usize = 65535;
const TAG: usize = 16;
/// One event with its signature fits.
const MAX_MESSAGE: usize = 192 * 1024;
/// Each part has its length and its tag.
const MAX_ENCRYPTED: usize =
    MAX_MESSAGE + MAX_MESSAGE.div_ceil(MAX_PACKET - TAG) * (size_of::<u16>() + TAG);

enum State {
    Handshake(Box<HandshakeState>),
    Open(Box<TransportState>),
    /// An error ends the connection. The keys are gone.
    Closed,
}

/// Both protocols use the same keys. The purpose is a part of the handshake, so nobody can lead a connection of one protocol to the other one.
#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum LinkPurpose {
    /// The events, envelopes and copies of the family.
    Exchange,
    /// One large file.
    File,
}

impl LinkPurpose {
    fn prologue(self) -> &'static [u8] {
        match self {
            Self::Exchange => b"Luchina.link.1",
            Self::File => b"Luchina.file.1",
        }
    }
}

#[derive(uniffi::Object)]
pub struct SecureLink(Mutex<State>);

fn link(purpose: LinkPurpose, own: &[u8], peer: Option<&[u8]>) -> Option<Arc<SecureLink>> {
    let mut builder = Builder::new(PATTERN.parse().ok()?)
        .prologue(purpose.prologue())
        .ok()?
        .local_private_key(own)
        .ok()?;
    let state = match peer {
        Some(key) => {
            builder = builder.remote_public_key(key).ok()?;
            builder.build_initiator()
        }
        None => builder.build_responder(),
    };
    Some(Arc::new(SecureLink(Mutex::new(State::Handshake(
        Box::new(state.ok()?),
    )))))
}

/// Starts a connection. Only the owner of `peer` can read the first message.
#[uniffi::export]
pub fn call_peer(purpose: LinkPurpose, own: &[u8], peer: &[u8]) -> Option<Arc<SecureLink>> {
    link(purpose, own, Some(peer))
}

#[uniffi::export]
pub fn answer_peer(purpose: LinkPurpose, own: &[u8]) -> Option<Arc<SecureLink>> {
    link(purpose, own, None)
}

impl SecureLink {
    /// Runs one operation. A failure closes the connection.
    fn run<T>(&self, work: impl FnOnce(State) -> Option<(State, T)>) -> Option<T> {
        let mut state = self.0.lock().unwrap_or_else(PoisonError::into_inner);
        let (next, value) = work(std::mem::replace(&mut *state, State::Closed))?;
        *state = next;
        Some(value)
    }
}

fn advance(state: Box<HandshakeState>) -> Option<State> {
    if state.is_handshake_finished() {
        Some(State::Open(Box::new(state.into_transport_mode().ok()?)))
    } else {
        Some(State::Handshake(state))
    }
}

#[uniffi::export]
impl SecureLink {
    pub fn write_handshake(&self) -> Option<Vec<u8>> {
        self.run(|state| {
            let State::Handshake(mut state) = state else {
                return None;
            };
            let mut packet = vec![0; 256];
            let length = state.write_message(&[], &mut packet).ok()?;
            packet.truncate(length);
            Some((advance(state)?, packet))
        })
    }

    /// False if the message is damaged or belongs to another device.
    pub fn read_handshake(&self, packet: &[u8]) -> bool {
        self.run(|state| {
            let State::Handshake(mut state) = state else {
                return None;
            };
            let mut payload = vec![0; packet.len()];
            // No version of the app puts data in the handshake.
            let length = state.read_message(packet, &mut payload).ok()?;
            (length == 0).then_some(())?;
            Some((advance(state)?, ()))
        })
        .is_some()
    }

    /// The key of the other device. The responder knows it after the first message.
    pub fn peer(&self) -> Option<Vec<u8>> {
        match &*self.0.lock().unwrap_or_else(PoisonError::into_inner) {
            State::Handshake(state) => state.get_remote_static().map(<[u8]>::to_vec),
            State::Open(state) => state.get_remote_static().map(<[u8]>::to_vec),
            State::Closed => None,
        }
    }

    pub fn encrypt(&self, message: &[u8]) -> Option<Vec<u8>> {
        if message.is_empty() || message.len() > MAX_MESSAGE {
            return None;
        }
        self.run(|state| {
            let State::Open(mut state) = state else {
                return None;
            };
            let mut out = Vec::with_capacity(message.len() + 64);
            for part in message.chunks(MAX_PACKET - TAG) {
                let mut packet = vec![0; part.len() + TAG];
                let length = state.write_message(part, &mut packet).ok()?;
                out.extend_from_slice(&u16::try_from(length).ok()?.to_be_bytes());
                out.extend_from_slice(&packet[..length]);
            }
            Some((State::Open(state), out))
        })
    }

    pub fn decrypt(&self, mut bytes: &[u8]) -> Option<Vec<u8>> {
        if bytes.is_empty() || bytes.len() > MAX_ENCRYPTED {
            return None;
        }
        self.run(|state| {
            let State::Open(mut state) = state else {
                return None;
            };
            let mut message = Vec::with_capacity(bytes.len());
            while !bytes.is_empty() {
                let (length, rest) = bytes.split_at_checked(2)?;
                let length = usize::from(u16::from_be_bytes(length.try_into().ok()?));
                let (packet, rest) = rest.split_at_checked(length)?;
                let mut part = vec![0; length];
                let count = state.read_message(packet, &mut part).ok()?;
                message.extend_from_slice(&part[..count]);
                bytes = rest;
            }
            Some((State::Open(state), message))
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn keys() -> (Vec<u8>, Vec<u8>) {
        let pair = Builder::new(PATTERN.parse().unwrap())
            .generate_keypair()
            .unwrap();
        (pair.private, pair.public)
    }

    fn connected() -> (Arc<SecureLink>, Arc<SecureLink>) {
        let (first, second) = (keys(), keys());
        let caller = call_peer(LinkPurpose::Exchange, &first.0, &second.1).unwrap();
        let answer = answer_peer(LinkPurpose::Exchange, &second.0).unwrap();
        assert!(answer.read_handshake(&caller.write_handshake().unwrap()));
        assert_eq!(answer.peer(), Some(first.1));
        assert!(caller.read_handshake(&answer.write_handshake().unwrap()));
        (caller, answer)
    }

    #[test]
    fn moves_messages_in_both_directions() {
        let (caller, answer) = connected();
        let large = vec![7; 150_000];
        for message in [b"a".as_slice(), &large] {
            let bytes = caller.encrypt(message).unwrap();
            assert_eq!(answer.decrypt(&bytes).unwrap(), message);
            let bytes = answer.encrypt(message).unwrap();
            assert_eq!(caller.decrypt(&bytes).unwrap(), message);
        }
        assert_eq!(caller.encrypt(&vec![0; MAX_MESSAGE + 1]), None);
    }

    #[test]
    fn the_largest_message_arrives_and_the_connection_stays_open() {
        let (caller, answer) = connected();
        for size in [MAX_MESSAGE - 8, MAX_MESSAGE - 7, MAX_MESSAGE, 1] {
            let message = vec![7; size];
            let bytes = caller.encrypt(&message).unwrap();
            assert!(bytes.len() <= MAX_ENCRYPTED);
            assert_eq!(answer.decrypt(&bytes), Some(message), "{size}");
        }
        assert_eq!(answer.decrypt(&vec![0; MAX_ENCRYPTED + 1]), None);
    }

    #[test]
    fn another_device_cannot_answer() {
        let (first, second, other) = (keys(), keys(), keys());
        let caller = call_peer(LinkPurpose::Exchange, &first.0, &second.1).unwrap();
        let answer = answer_peer(LinkPurpose::Exchange, &other.0).unwrap();
        assert!(!answer.read_handshake(&caller.write_handshake().unwrap()));
        assert_eq!(answer.write_handshake(), None);
    }

    #[test]
    fn damage_and_repeats_close_the_connection() {
        let (caller, answer) = connected();
        let bytes = caller.encrypt(b"one").unwrap();
        assert!(answer.decrypt(&bytes).is_some());
        assert_eq!(answer.decrypt(&bytes), None);
        assert_eq!(answer.encrypt(b"two"), None);

        let (caller, answer) = connected();
        let mut bytes = caller.encrypt(b"one").unwrap();
        *bytes.last_mut().unwrap() ^= 1;
        assert_eq!(answer.decrypt(&bytes), None);
        assert!(call_peer(LinkPurpose::Exchange, &[1; 3], &[1; 32]).is_none());
    }

    #[test]
    fn a_connection_for_a_file_cannot_reach_the_exchange() {
        let (first, second) = (keys(), keys());
        for (called, answered) in [
            (LinkPurpose::File, LinkPurpose::Exchange),
            (LinkPurpose::Exchange, LinkPurpose::File),
        ] {
            let caller = call_peer(called, &first.0, &second.1).unwrap();
            let answer = answer_peer(answered, &second.0).unwrap();
            assert!(!answer.read_handshake(&caller.write_handshake().unwrap()));
            assert_eq!(answer.write_handshake(), None);
        }
    }
}

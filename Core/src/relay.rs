//! Sealed envelopes that one trusted device carries from another one to a third one.
//! An envelope takes one step only: the origin gives it to the carrier, and the carrier gives it to the recipient.
//! The caller seals, signs and stores the bytes. This module has no keys and no clock.

use crate::exchange::{ID, Reader};

const ENVELOPE_MAGIC: &[u8; 4] = b"LUV1";
const LETTER_MAGIC: &[u8; 4] = b"LUY1";
const MESSAGE_MAGIC: &[u8; 4] = b"LUM1";
/// The proof that the recipient opened the envelope, and its hash.
const PROOF: usize = 32;
/// The sealed bytes of one envelope, with the padding and the overhead of the seal.
const MAX_SEALED: usize = 64 * 1024 + 256;
/// The clear bytes of one envelope after the padding.
const MAX_CLEAR: usize = 64 * 1024;
const SMALLEST: usize = 1024;
const MAX_FROM_ONE: usize = 16;
const MAX_BYTES_FROM_ONE: usize = 256 * 1024;
const MAX_CARRIED: usize = 64;
const MAX_BYTES: usize = 1024 * 1024;
const HOUR_MS: i64 = 3_600_000;
const LIFETIME_MS: i64 = 72 * HOUR_MS;
/// The clocks of two devices can differ.
const CLOCK_MS: i64 = 24 * HOUR_MS;

/// All that the carrier can see.
#[derive(Debug, Clone, PartialEq, Eq, uniffi::Record)]
pub struct Envelope {
    pub id: Vec<u8>,
    /// Only the origin and the recipient can connect it to the recipient.
    pub tag: Vec<u8>,
    /// The hash of the proof in the letter.
    pub lock: Vec<u8>,
    pub expires_ms: i64,
    pub sealed: Vec<u8>,
}

/// The content of an envelope. The origin signs it. Each packet is a signed event or a signed receipt.
#[derive(Debug, Clone, PartialEq, Eq, uniffi::Record)]
pub struct Letter {
    pub id: Vec<u8>,
    pub sender: Vec<u8>,
    pub recipient: Vec<u8>,
    pub expires_ms: i64,
    pub proof: Vec<u8>,
    pub packets: Vec<Vec<u8>>,
}

#[derive(Debug, Clone, PartialEq, Eq, uniffi::Record)]
pub struct EnvelopeTag {
    pub id: Vec<u8>,
    pub tag: Vec<u8>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, uniffi::Enum)]
pub enum CarryRefusal {
    /// The user of the carrier did not permit it.
    NotWanted,
    Full,
    Expired,
}

#[derive(Debug, Clone, PartialEq, Eq, uniffi::Enum)]
pub enum RelayMessage {
    /// Origin to carrier: the envelopes that are still wanted. The carrier deletes the others of this origin.
    Live {
        ids: Vec<Vec<u8>>,
    },
    /// Carrier to origin: the envelopes of this origin that the carrier has or delivered.
    Held {
        ids: Vec<Vec<u8>>,
    },
    Refused {
        id: Vec<u8>,
        reason: CarryRefusal,
    },
    /// Origin to carrier.
    Give {
        envelope: Envelope,
    },
    /// Carrier to each trusted device.
    Offer {
        tags: Vec<EnvelopeTag>,
    },
    /// Recipient to carrier.
    Fetch {
        ids: Vec<Vec<u8>>,
    },
    /// Carrier to recipient.
    Deliver {
        envelope: Envelope,
    },
    /// Recipient to carrier. Only the recipient can know the proof.
    Done {
        id: Vec<u8>,
        proof: Vec<u8>,
    },
}

/// One envelope in the storage of the carrier.
#[derive(Debug, Clone, PartialEq, Eq, uniffi::Record)]
pub struct Carried {
    pub id: Vec<u8>,
    pub origin: Vec<u8>,
    pub size: u32,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, uniffi::Enum)]
pub enum CarryAnswer {
    Store,
    Known,
    Refused { reason: CarryRefusal },
}

fn sized(value: &[u8], length: usize) -> Option<&[u8]> {
    (value.len() == length).then_some(value)
}

fn put_long(out: &mut Vec<u8>, value: &[u8]) -> Option<()> {
    out.extend_from_slice(&u32::try_from(value.len()).ok()?.to_be_bytes());
    out.extend_from_slice(value);
    Some(())
}

fn long<'a>(reader: &mut Reader<'a>, limit: usize) -> Option<&'a [u8]> {
    let length = usize::try_from(reader.u32()?).ok()?;
    (length <= limit).then_some(())?;
    reader.take(length)
}

fn i64_value(reader: &mut Reader) -> Option<i64> {
    Some(i64::from_be_bytes(reader.take(8)?.try_into().ok()?))
}

/// The part that the carrier reads. The seal covers it, so the recipient sees each change.
#[uniffi::export]
pub fn envelope_header(id: &[u8], tag: &[u8], lock: &[u8], expires_ms: i64) -> Option<Vec<u8>> {
    let mut out = ENVELOPE_MAGIC.to_vec();
    out.extend_from_slice(sized(id, ID)?);
    out.extend_from_slice(sized(tag, ID)?);
    out.extend_from_slice(sized(lock, PROOF)?);
    out.extend_from_slice(&expires_ms.to_be_bytes());
    Some(out)
}

fn put_envelope(out: &mut Vec<u8>, item: &Envelope) -> Option<()> {
    if item.sealed.is_empty() || item.sealed.len() > MAX_SEALED {
        return None;
    }
    out.extend(envelope_header(
        &item.id,
        &item.tag,
        &item.lock,
        item.expires_ms,
    )?);
    put_long(out, &item.sealed)
}

fn read_envelope(reader: &mut Reader) -> Option<Envelope> {
    if reader.take(4)? != ENVELOPE_MAGIC {
        return None;
    }
    let item = Envelope {
        id: reader.id()?,
        tag: reader.id()?,
        lock: reader.take(PROOF)?.to_vec(),
        expires_ms: i64_value(reader)?,
        sealed: long(reader, MAX_SEALED)?.to_vec(),
    };
    (!item.sealed.is_empty()).then_some(item)
}

/// The canonical bytes for the signature.
#[uniffi::export]
pub fn encode_letter(letter: &Letter) -> Option<Vec<u8>> {
    if letter.sender == letter.recipient || letter.packets.is_empty() {
        return None;
    }
    let mut out = LETTER_MAGIC.to_vec();
    for id in [&letter.id, &letter.sender, &letter.recipient] {
        out.extend_from_slice(sized(id, ID)?);
    }
    out.extend_from_slice(&letter.expires_ms.to_be_bytes());
    out.extend_from_slice(sized(&letter.proof, PROOF)?);
    for packet in &letter.packets {
        if packet.is_empty() {
            return None;
        }
        put_long(&mut out, packet)?;
    }
    (out.len() <= MAX_CLEAR).then_some(out)
}

#[uniffi::export]
pub fn decode_letter(bytes: &[u8]) -> Option<Letter> {
    let mut reader = Reader(bytes);
    if reader.take(4)? != LETTER_MAGIC {
        return None;
    }
    let (id, sender, recipient) = (reader.id()?, reader.id()?, reader.id()?);
    let expires_ms = i64_value(&mut reader)?;
    let proof = reader.take(PROOF)?.to_vec();
    let mut packets = vec![];
    while !reader.0.is_empty() {
        let packet = long(&mut reader, MAX_CLEAR)?;
        if packet.is_empty() {
            return None;
        }
        packets.push(packet.to_vec());
    }
    (sender != recipient && !packets.is_empty()).then_some(Letter {
        id,
        sender,
        recipient,
        expires_ms,
        proof,
        packets,
    })
}

/// Hides the exact size: the result has 1, 2, 4, 8, 16, 32 or 64 KiB. No value if the content is too large.
#[uniffi::export]
pub fn pad_letter(content: &[u8]) -> Option<Vec<u8>> {
    let mut out = Vec::new();
    put_long(&mut out, content)?;
    let size = out.len().max(SMALLEST).next_power_of_two();
    (size <= MAX_CLEAR).then(|| {
        out.resize(size, 0);
        out
    })
}

#[uniffi::export]
pub fn unpad_letter(bytes: &[u8]) -> Option<Vec<u8>> {
    let mut reader = Reader(bytes);
    let content = long(&mut reader, MAX_CLEAR)?;
    reader
        .0
        .iter()
        .all(|&byte| byte == 0)
        .then(|| content.to_vec())
}

#[uniffi::export]
pub fn encode_relay(message: &RelayMessage) -> Option<Vec<u8>> {
    let mut out = MESSAGE_MAGIC.to_vec();
    let mut list = |kind: u8, ids: &[Vec<u8>]| {
        out.push(kind);
        (ids.len() <= MAX_CARRIED).then_some(())?;
        for id in ids {
            out.extend_from_slice(sized(id, ID)?);
        }
        Some(())
    };
    match message {
        RelayMessage::Live { ids } => list(1, ids)?,
        RelayMessage::Held { ids } => list(2, ids)?,
        RelayMessage::Fetch { ids } => list(6, ids)?,
        RelayMessage::Refused { id, reason } => {
            out.push(3);
            out.extend_from_slice(sized(id, ID)?);
            out.push(match reason {
                CarryRefusal::NotWanted => 1,
                CarryRefusal::Full => 2,
                CarryRefusal::Expired => 3,
            });
        }
        RelayMessage::Give { envelope } => {
            out.push(4);
            put_envelope(&mut out, envelope)?;
        }
        RelayMessage::Offer { tags } => {
            out.push(5);
            (tags.len() <= MAX_CARRIED).then_some(())?;
            for item in tags {
                out.extend_from_slice(sized(&item.id, ID)?);
                out.extend_from_slice(sized(&item.tag, ID)?);
            }
        }
        RelayMessage::Deliver { envelope } => {
            out.push(7);
            put_envelope(&mut out, envelope)?;
        }
        RelayMessage::Done { id, proof } => {
            out.push(8);
            out.extend_from_slice(sized(id, ID)?);
            out.extend_from_slice(sized(proof, PROOF)?);
        }
    }
    Some(out)
}

#[uniffi::export]
pub fn is_relay(packet: &[u8]) -> bool {
    packet.starts_with(MESSAGE_MAGIC)
}

fn ids(reader: &mut Reader) -> Option<Vec<Vec<u8>>> {
    (reader.0.len() <= MAX_CARRIED * ID).then_some(())?;
    let mut result = vec![];
    while !reader.0.is_empty() {
        result.push(reader.id()?);
    }
    Some(result)
}

#[uniffi::export]
pub fn decode_relay(bytes: &[u8]) -> Option<RelayMessage> {
    let mut reader = Reader(bytes);
    if reader.take(4)? != MESSAGE_MAGIC {
        return None;
    }
    let message = match reader.take(1)?[0] {
        1 => RelayMessage::Live {
            ids: ids(&mut reader)?,
        },
        2 => RelayMessage::Held {
            ids: ids(&mut reader)?,
        },
        3 => RelayMessage::Refused {
            id: reader.id()?,
            reason: match reader.take(1)?[0] {
                1 => CarryRefusal::NotWanted,
                2 => CarryRefusal::Full,
                3 => CarryRefusal::Expired,
                _ => return None,
            },
        },
        4 => RelayMessage::Give {
            envelope: read_envelope(&mut reader)?,
        },
        5 => {
            (reader.0.len() <= MAX_CARRIED * ID * 2).then_some(())?;
            let mut tags = vec![];
            while !reader.0.is_empty() {
                tags.push(EnvelopeTag {
                    id: reader.id()?,
                    tag: reader.id()?,
                });
            }
            RelayMessage::Offer { tags }
        }
        6 => RelayMessage::Fetch {
            ids: ids(&mut reader)?,
        },
        7 => RelayMessage::Deliver {
            envelope: read_envelope(&mut reader)?,
        },
        8 => RelayMessage::Done {
            id: reader.id()?,
            proof: reader.take(PROOF)?.to_vec(),
        },
        _ => return None,
    };
    reader.0.is_empty().then_some(message)
}

/// The end of the life of a new envelope, in full hours, so that it does not show the exact time of the message.
#[uniffi::export]
pub fn envelope_expiry(now_ms: i64) -> i64 {
    now_ms
        .saturating_add(LIFETIME_MS)
        .div_euclid(HOUR_MS)
        .saturating_mul(HOUR_MS)
}

/// False for an envelope that is too old, or that claims a longer life than the rules permit.
#[uniffi::export]
pub fn envelope_is_current(expires_ms: i64, now_ms: i64) -> bool {
    expires_ms > now_ms && expires_ms <= now_ms.saturating_add(LIFETIME_MS + CLOCK_MS)
}

/// Decides if the carrier takes an envelope. `held` also has the delivered envelopes, so a repeat has no effect.
#[uniffi::export]
pub fn carry(held: &[Carried], envelope: &Envelope, origin: &[u8], now_ms: i64) -> CarryAnswer {
    let refused = |reason| CarryAnswer::Refused { reason };
    if let Some(known) = held.iter().find(|item| item.id == envelope.id) {
        // Another device cannot learn that the ID exists.
        return if known.origin == origin {
            CarryAnswer::Known
        } else {
            refused(CarryRefusal::Full)
        };
    }
    if !envelope_is_current(envelope.expires_ms, now_ms) {
        return refused(CarryRefusal::Expired);
    }
    let size = envelope.sealed.len();
    let bytes = |items: &mut dyn Iterator<Item = &Carried>| -> usize {
        items.map(|item| item.size as usize).sum::<usize>() + size
    };
    let own = || held.iter().filter(|item| item.origin == origin);
    if size > MAX_SEALED
        || held.len() >= MAX_CARRIED
        || own().count() >= MAX_FROM_ONE
        || bytes(&mut own()) > MAX_BYTES_FROM_ONE
        || bytes(&mut held.iter()) > MAX_BYTES
    {
        return refused(CarryRefusal::Full);
    }
    CarryAnswer::Store
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::exchange::*;
    use proptest::prelude::*;

    fn id(value: u8) -> Vec<u8> {
        vec![value; ID]
    }

    fn envelope(number: u32, size: usize, expires_ms: i64) -> Envelope {
        let mut name = id(0);
        name[..4].copy_from_slice(&number.to_be_bytes());
        Envelope {
            id: name,
            tag: id(7),
            lock: vec![3; PROOF],
            expires_ms,
            sealed: vec![1; size],
        }
    }

    fn record(item: &Envelope, origin: u8) -> Carried {
        Carried {
            id: item.id.clone(),
            origin: id(origin),
            size: item.sealed.len() as u32,
        }
    }

    #[test]
    fn the_carrier_has_limits() {
        let mut held = vec![];
        let mut take = |number: u32, origin: u8, size: usize| {
            let item = envelope(number, size, 10);
            let answer = carry(&held, &item, &id(origin), 0);
            if answer == CarryAnswer::Store {
                held.push(record(&item, origin));
            }
            answer
        };
        let full = CarryAnswer::Refused {
            reason: CarryRefusal::Full,
        };
        for number in 0..16 {
            assert_eq!(take(number, 1, 100), CarryAnswer::Store);
        }
        assert_eq!(take(16, 1, 100), full);
        assert_eq!(take(3, 1, 100), CarryAnswer::Known);
        // Another origin cannot use this ID, but it still has its own space.
        assert_eq!(take(3, 2, 100), full);
        for number in 20..23 {
            assert_eq!(take(number, 2, 65_536), CarryAnswer::Store);
        }
        assert_eq!(take(23, 2, 65_537), full);
        assert_eq!(take(24, 3, MAX_SEALED + 1), full);
        for origin in 3..40u8 {
            for number in 0..4 {
                take(u32::from(origin) * 100 + number, origin, 60_000);
            }
        }
        assert!(held.len() <= MAX_CARRIED);
        assert!(held.iter().map(|item| item.size as usize).sum::<usize>() <= MAX_BYTES);
    }

    #[test]
    fn an_envelope_has_a_limited_life() {
        let now = 1_800_000_123_456;
        let expires = envelope_expiry(now);
        assert_eq!(expires % HOUR_MS, 0);
        assert!(expires > now + LIFETIME_MS - HOUR_MS && expires <= now + LIFETIME_MS);
        assert!(envelope_is_current(expires, now));
        assert!(envelope_is_current(expires, expires - 1));
        assert!(!envelope_is_current(expires, expires));
        assert!(!envelope_is_current(now + LIFETIME_MS + CLOCK_MS + 1, now));
        assert!(!envelope_is_current(i64::MAX, now));
        assert!(!envelope_is_current(i64::MIN, i64::MAX));
        for expires in [now, now + LIFETIME_MS * 2] {
            assert_eq!(
                carry(&[], &envelope(1, 10, expires), &id(1), now),
                CarryAnswer::Refused {
                    reason: CarryRefusal::Expired
                }
            );
        }
    }

    #[test]
    fn the_padding_hides_the_size() {
        for (size, padded) in [(1, 1024), (1020, 1024), (1021, 2048), (65_532, 65_536)] {
            let content = vec![5; size];
            let bytes = pad_letter(&content).unwrap();
            assert_eq!(bytes.len(), padded);
            assert_eq!(unpad_letter(&bytes), Some(content));
        }
        assert_eq!(pad_letter(&vec![5; 65_533]), None);
        let mut changed = pad_letter(b"text").unwrap();
        changed[1000] = 1;
        assert_eq!(unpad_letter(&changed), None);
    }

    fn letter(expires_ms: i64, packets: Vec<Vec<u8>>) -> Letter {
        Letter {
            id: id(9),
            sender: id(1),
            recipient: id(3),
            expires_ms,
            proof: vec![8; PROOF],
            packets,
        }
    }

    fn messages() -> Vec<RelayMessage> {
        vec![
            RelayMessage::Live { ids: vec![] },
            RelayMessage::Held {
                ids: vec![id(1), id(2)],
            },
            RelayMessage::Refused {
                id: id(1),
                reason: CarryRefusal::Full,
            },
            RelayMessage::Give {
                envelope: envelope(1, 40, -5),
            },
            RelayMessage::Offer {
                tags: vec![EnvelopeTag {
                    id: id(1),
                    tag: id(2),
                }],
            },
            RelayMessage::Fetch { ids: vec![id(1)] },
            RelayMessage::Deliver {
                envelope: envelope(1, 40, 5),
            },
            RelayMessage::Done {
                id: id(1),
                proof: vec![2; PROOF],
            },
        ]
    }

    #[test]
    fn packets_are_canonical() {
        for message in messages() {
            let bytes = encode_relay(&message).unwrap();
            assert!(is_relay(&bytes));
            assert_eq!(decode_relay(&bytes), Some(message));
            assert_eq!(decode_relay(&[bytes, vec![0]].concat()), None);
        }
        let many = vec![id(1); MAX_CARRIED + 1];
        assert_eq!(encode_relay(&RelayMessage::Live { ids: many }), None);
        let value = letter(5, vec![vec![1], vec![2; 300]]);
        let bytes = encode_letter(&value).unwrap();
        assert_eq!(decode_letter(&bytes), Some(value));
        assert_eq!(encode_letter(&letter(5, vec![])), None);
        assert_eq!(encode_letter(&letter(5, vec![vec![0; MAX_CLEAR]])), None);
    }

    /// Stands for the real seal. A change of the header or of the content breaks it.
    fn check(parts: &[&[u8]]) -> Vec<u8> {
        parts
            .concat()
            .iter()
            .fold(0xcbf2_9ce4_8422_2325_u64, |sum, &byte| {
                (sum ^ u64::from(byte)).wrapping_mul(0x0100_0000_01b3)
            })
            .to_be_bytes()
            .to_vec()
    }

    fn lock(proof: &[u8]) -> Vec<u8> {
        check(&[proof]).repeat(4)
    }

    fn seal(letter: &Letter) -> Envelope {
        let (tag, lock) = (letter.recipient.clone(), lock(&letter.proof));
        let header = envelope_header(&letter.id, &tag, &lock, letter.expires_ms).unwrap();
        let clear = pad_letter(&encode_letter(letter).unwrap()).unwrap();
        Envelope {
            id: letter.id.clone(),
            tag,
            lock,
            expires_ms: letter.expires_ms,
            sealed: [check(&[&header, &clear]), clear].concat(),
        }
    }

    fn open(item: &Envelope, now_ms: i64) -> Option<Letter> {
        let header = envelope_header(&item.id, &item.tag, &item.lock, item.expires_ms)?;
        let (sum, clear) = item.sealed.split_at_checked(8)?;
        let letter = decode_letter(&unpad_letter(clear)?)?;
        (sum == check(&[&header, clear])
            && letter.id == item.id
            && letter.expires_ms == item.expires_ms
            && envelope_is_current(item.expires_ms, now_ms))
        .then_some(letter)
    }

    /// The first or the last device. They never have a connection with each other.
    #[derive(Default)]
    struct End {
        name: u8,
        other: u8,
        order: u64,
        letters: u32,
        sent: Vec<(Event, Delivery)>,
        peer: Received,
        received: Received,
        inbox: Vec<Event>,
        given: Option<Envelope>,
        carrier_has_it: bool,
    }

    impl End {
        fn write(&mut self) {
            self.order += 1;
            let event = Event {
                id: id(self.name),
                sender: id(self.name),
                recipient: id(self.other),
                kind: EventKind::Message,
                counter: self.sent.len() as u64 + 1,
                order: self.order,
                created_ms: 0,
                body: vec![self.name, self.sent.len() as u8],
            };
            self.sent.push((event, Delivery::Saved));
        }

        fn give(&mut self, events: bool, now_ms: i64) {
            let receipt = Receipt {
                sender: id(self.name),
                recipient: id(self.other),
                received: self.received.clone(),
            };
            let mut packets = vec![encode_receipt(&receipt).unwrap()];
            if events {
                let missing = self.sent.iter().map(|(event, _)| event);
                packets.extend(
                    missing
                        .filter(|event| !was_received(&self.peer, event.counter))
                        .map(|event| encode_event(event).unwrap()),
                );
            }
            self.letters += 1;
            let mut value = letter(envelope_expiry(now_ms), packets);
            value.id = envelope(self.letters * 2 + u32::from(self.name == 1), 1, 0).id;
            value.sender = id(self.name);
            value.recipient = id(self.other);
            value.proof = lock(&value.id);
            self.given = Some(seal(&value));
            self.carrier_has_it = false;
        }

        /// The proof goes back only if the envelope is complete and current.
        fn read(&mut self, item: &Envelope, now_ms: i64) -> Option<Vec<u8>> {
            let letter = open(item, now_ms)?;
            assert_eq!(letter.recipient, id(self.name));
            let mut answer = false;
            for packet in &letter.packets {
                if let Some(receipt) = decode_receipt(packet) {
                    let last = self.sent.len() as u64;
                    self.peer = merge_receipt(&self.peer, &receipt.received, last).unwrap();
                    for (event, state) in &mut self.sent {
                        if was_received(&self.peer, event.counter) {
                            *state = next_delivery(*state, DeliverySignal::Acknowledged);
                        }
                    }
                } else {
                    let event = decode_event(packet).unwrap();
                    answer = true;
                    if let Arrival::New { received } =
                        arrive(&self.received, self.order, event.counter, event.order)
                    {
                        self.received = received;
                        self.order = self.order.max(event.order);
                        self.inbox.push(event);
                    }
                }
            }
            if answer {
                self.give(true, now_ms);
            }
            Some(letter.proof)
        }
    }

    #[derive(Default)]
    struct Carrier {
        held: Vec<(Carried, Envelope, bool)>,
        /// A bad carrier keeps each envelope for a later repeat.
        copies: Vec<Envelope>,
    }

    impl Carrier {
        /// A connection with one end, in the order of the real messages.
        fn meet(&mut self, end: &mut End, now_ms: i64, honest: bool) {
            let origin = id(end.name);
            let live = end.given.as_ref().map(|item| item.id.clone());
            self.held.retain(|(record, item, _)| {
                envelope_is_current(item.expires_ms, now_ms)
                    && (record.origin != origin || Some(&record.id) == live.as_ref())
            });
            if let Some(item) = &end.given {
                let known: Vec<Carried> = self.held.iter().map(|(it, ..)| it.clone()).collect();
                let answer = carry(&known, item, &origin, now_ms);
                if honest && answer == CarryAnswer::Store {
                    self.held
                        .push((record(item, end.name), item.clone(), false));
                    self.copies.push(item.clone());
                }
                end.carrier_has_it = !honest || !matches!(answer, CarryAnswer::Refused { .. });
            }
            for (record, item, done) in &mut self.held {
                if record.origin != origin && !*done && item.tag == origin {
                    *done = end
                        .read(item, now_ms)
                        .is_some_and(|proof| lock(&proof) == item.lock);
                }
            }
        }
    }

    #[test]
    fn three_devices_exchange_without_a_direct_connection() {
        let (mut first, mut last, mut carrier) = ends();
        first.write();
        first.write();
        first.give(true, 0);
        assert!(!first.carrier_has_it);
        carrier.meet(&mut first, 1, true);
        // The carrier has it. This is not a receipt.
        assert!(first.carrier_has_it);
        assert!(
            first
                .sent
                .iter()
                .all(|(_, state)| *state == Delivery::Saved)
        );
        last.write();
        carrier.meet(&mut last, HOUR_MS, true);
        assert_eq!(last.inbox.len(), 2);
        assert!(
            first
                .sent
                .iter()
                .all(|(_, state)| *state == Delivery::Saved)
        );
        carrier.meet(&mut last, HOUR_MS, true);
        carrier.meet(&mut first, 2 * HOUR_MS, true);
        assert!(
            first
                .sent
                .iter()
                .all(|(_, state)| *state == Delivery::Received)
        );
        assert_eq!(first.inbox.len(), 1);
    }

    #[test]
    fn an_expired_envelope_is_not_delivered() {
        let (mut first, mut last, mut carrier) = ends();
        first.write();
        first.give(true, 0);
        carrier.meet(&mut first, 0, true);
        carrier.meet(&mut last, LIFETIME_MS + 1, true);
        assert!(last.inbox.is_empty() && carrier.held.is_empty());
        // The carrier lies and keeps the envelope.
        assert_eq!(last.read(&carrier.copies[0], LIFETIME_MS + 1), None);
        // The message is still at its author.
        first.give(true, LIFETIME_MS + 1);
        carrier.meet(&mut first, LIFETIME_MS + 1, true);
        carrier.meet(&mut last, LIFETIME_MS + 2, true);
        assert_eq!(last.inbox.len(), 1);
    }

    fn ends() -> (End, End, Carrier) {
        let end = |name, other| End {
            name,
            other,
            ..End::default()
        };
        (end(1, 3), end(3, 1), Carrier::default())
    }

    #[derive(Debug, Clone)]
    enum Step {
        Write(bool),
        Give(bool),
        Meet(bool, bool),
        /// The carrier delivers any old envelope again.
        Repeat(prop::sample::Index),
        /// The carrier changes one byte.
        Change(prop::sample::Index, prop::sample::Index, u8),
        Wait(i64),
        Forget,
    }

    fn step() -> impl Strategy<Value = Step> {
        prop_oneof![
            2 => any::<bool>().prop_map(Step::Write),
            3 => any::<bool>().prop_map(Step::Give),
            6 => (any::<bool>(), prop::bool::weighted(0.8)).prop_map(|(end, honest)| Step::Meet(end, honest)),
            2 => any::<prop::sample::Index>().prop_map(Step::Repeat),
            2 => (any::<prop::sample::Index>(), any::<prop::sample::Index>(), 1u8..).prop_map(|(item, place, change)| Step::Change(item, place, change)),
            1 => (1..LIFETIME_MS).prop_map(Step::Wait),
            1 => Just(Step::Forget),
        ]
    }

    proptest! {
        #[test]
        fn a_bad_carrier_can_only_stop_the_delivery(steps in prop::collection::vec(step(), 0..100)) {
            let (first, last, mut carrier) = ends();
            let mut ends = [first, last];
            let mut now = 1_800_000_000_000;
            for step in steps {
                match step {
                    Step::Write(end) => ends[usize::from(end)].write(),
                    Step::Give(end) => ends[usize::from(end)].give(true, now),
                    Step::Meet(end, honest) => carrier.meet(&mut ends[usize::from(end)], now, honest),
                    Step::Repeat(at) if !carrier.copies.is_empty() => {
                        let item = at.get(&carrier.copies).clone();
                        let end = usize::from(item.tag == id(3));
                        let read = ends[end].read(&item, now);
                        prop_assert_eq!(read.is_some(), envelope_is_current(item.expires_ms, now));
                    }
                    Step::Change(at, place, change) if !carrier.copies.is_empty() => {
                        let mut item = at.get(&carrier.copies).clone();
                        let end = usize::from(item.tag == id(3));
                        let index = place.index(item.sealed.len() + 8);
                        match index.checked_sub(8) {
                            Some(index) => item.sealed[index] ^= change,
                            None => item.expires_ms ^= i64::from(change) << (index * 8),
                        }
                        prop_assert_eq!(ends[end].read(&item, now), None);
                    }
                    Step::Wait(time) => now += time,
                    Step::Forget => carrier.held.clear(),
                    Step::Repeat(_) | Step::Change(..) => {}
                }
                for end in 0..2 {
                    for (event, state) in &ends[end].sent {
                        let copies = ends[1 - end].inbox.iter().filter(|item| *item == event).count();
                        prop_assert!(copies <= 1);
                        prop_assert!(*state != Delivery::Received || copies == 1);
                    }
                }
            }
            // An honest carrier then completes the exchange.
            for end in &mut ends { end.give(true, now); }
            for end in [0, 1, 0, 1, 0, 1] { carrier.meet(&mut ends[end], now, true); }
            for end in 0..2 {
                prop_assert_eq!(ends[end].inbox.len(), ends[1 - end].sent.len());
                prop_assert!(ends[end].sent.iter().all(|(_, state)| *state == Delivery::Received));
            }
        }

        #[test]
        fn untrusted_bytes_never_panic(kind in 0u8..10, bytes in prop::collection::vec(any::<u8>(), 0..400)) {
            let packet = [MESSAGE_MAGIC.as_slice(), &[kind], &bytes].concat();
            if let Some(message) = decode_relay(&packet) {
                prop_assert_eq!(encode_relay(&message).unwrap(), packet);
            }
            let content = [LETTER_MAGIC.as_slice(), &bytes].concat();
            if let Some(letter) = decode_letter(&content) {
                prop_assert_eq!(encode_letter(&letter).unwrap(), content);
            }
            let _ = unpad_letter(&bytes);
        }

        #[test]
        fn changed_messages_stay_canonical(which in 0usize..8, place in any::<prop::sample::Index>(), value in any::<u8>()) {
            let mut bytes = encode_relay(&messages()[which]).unwrap();
            let index = place.index(bytes.len());
            bytes[index] = value;
            if let Some(message) = decode_relay(&bytes) {
                prop_assert_eq!(encode_relay(&message).unwrap(), bytes);
            }
        }
    }
}

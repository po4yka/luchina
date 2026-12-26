//! The part of Astronomy Engine 2.1.19 (`vendor/astronomy`) that the sky tool uses.
//! The declarations copy `astronomy.h`. The library does not check an observer, so `sky.rs` checks all input before a call.
//!
//! Any thread can call these functions. The library changes global tables only in `Astronomy_DefineStar`,
//! `Astronomy_Constellation`, `Astronomy_SetDeltaTFunction`, `Astronomy_Reset` and for Pluto. Its only `exit` is in
//! `Astronomy_VectorObserver`. Do not declare these functions here, and do not use Pluto or a star as a body.

use std::ffi::c_int;

pub(super) const SUN: c_int = 9;
pub(super) const MOON: c_int = 10;
pub(super) const RISE: c_int = 1;
pub(super) const SET: c_int = -1;

const SUCCESS: c_int = 0;
const EQUATOR_OF_DATE: c_int = 1;
const ABERRATION: c_int = 0;
const NORMAL_REFRACTION: c_int = 1;

#[repr(C)]
#[derive(Clone, Copy)]
pub(super) struct Time {
    /// Days since noon on 1 January 2000, UTC.
    ut: f64,
    tt: f64,
    psi: f64,
    eps: f64,
    st: f64,
}

#[repr(C)]
#[derive(Clone, Copy)]
pub(super) struct Observer {
    latitude: f64,
    longitude: f64,
    height: f64,
}

#[repr(C)]
#[derive(Clone, Copy)]
struct Vector {
    status: c_int,
    x: f64,
    y: f64,
    z: f64,
    t: Time,
}

#[repr(C)]
struct Equatorial {
    status: c_int,
    ra: f64,
    dec: f64,
    dist: f64,
    vec: Vector,
}

#[repr(C)]
struct Horizon {
    azimuth: f64,
    altitude: f64,
    ra: f64,
    dec: f64,
}

#[repr(C)]
struct SearchResult {
    status: c_int,
    time: Time,
}

#[repr(C)]
struct AngleResult {
    status: c_int,
    angle: f64,
}

#[repr(C)]
struct Illumination {
    status: c_int,
    time: Time,
    mag: f64,
    phase_angle: f64,
    phase_fraction: f64,
    helio_dist: f64,
    ring_tilt: f64,
}

#[repr(C)]
struct Rotation {
    status: c_int,
    rot: [[f64; 3]; 3],
}

#[repr(C)]
struct Spherical {
    status: c_int,
    lat: f64,
    lon: f64,
    dist: f64,
}

// SAFETY: The types above have the sizes, field offsets and enum values of `astronomy.h` 2.1.19 on arm64. These functions
// take values or a unique reference to a `Time`, keep no pointer and accept any number: `safe` needs no more conditions.
unsafe extern "C" {
    safe fn Astronomy_TimeFromDays(ut: f64) -> Time;
    safe fn Astronomy_MakeObserver(latitude: f64, longitude: f64, height: f64) -> Observer;
    safe fn Astronomy_SearchRiseSetEx(
        body: c_int,
        observer: Observer,
        direction: c_int,
        start: Time,
        limit_days: f64,
        meters_above_ground: f64,
    ) -> SearchResult;
    safe fn Astronomy_Equator(
        body: c_int,
        time: &mut Time,
        observer: Observer,
        equator: c_int,
        aberration: c_int,
    ) -> Equatorial;
    safe fn Astronomy_Horizon(
        time: &mut Time,
        observer: Observer,
        ra: f64,
        dec: f64,
        refraction: c_int,
    ) -> Horizon;
    safe fn Astronomy_MoonPhase(time: Time) -> AngleResult;
    safe fn Astronomy_SearchMoonPhase(target: f64, start: Time, limit_days: f64) -> SearchResult;
    safe fn Astronomy_Illumination(body: c_int, time: Time) -> Illumination;
    safe fn Astronomy_Rotation_EQJ_HOR(time: &mut Time, observer: Observer) -> Rotation;
    safe fn Astronomy_RotateVector(rotation: Rotation, vector: Vector) -> Vector;
    safe fn Astronomy_HorizonFromVector(vector: Vector, refraction: c_int) -> Spherical;
}

const EPOCH: f64 = 946_728_000.;

impl Time {
    pub(super) fn from_unix(seconds: f64) -> Self {
        Astronomy_TimeFromDays((seconds - EPOCH) / 86400.)
    }

    fn unix(self) -> f64 {
        self.ut * 86400. + EPOCH
    }
}

impl SearchResult {
    fn unix(self) -> Option<f64> {
        (self.status == SUCCESS).then(|| self.time.unix())
    }
}

pub(super) fn observer(latitude: f64, longitude: f64) -> Observer {
    Astronomy_MakeObserver(latitude, longitude, 0.)
}

/// The next time when the upper edge of the Sun is at the horizon, with standard refraction.
pub(super) fn next_sun_event(
    place: Observer,
    direction: c_int,
    start: f64,
    days: f64,
) -> Option<f64> {
    Astronomy_SearchRiseSetEx(SUN, place, direction, Time::from_unix(start), days, 0.).unix()
}

/// Azimuth and apparent altitude of the centre, seen from the surface.
pub(super) fn horizontal(body: c_int, place: Observer, mut time: Time) -> Option<(f64, f64)> {
    let position = Astronomy_Equator(body, &mut time, place, EQUATOR_OF_DATE, ABERRATION);
    if position.status != SUCCESS {
        return None;
    }
    let seen = Astronomy_Horizon(
        &mut time,
        place,
        position.ra,
        position.dec,
        NORMAL_REFRACTION,
    );
    Some((seen.azimuth, seen.altitude))
}

/// The same for a star with J2000 coordinates in degrees.
/// shortcut: no proper motion, at most 0.05 degrees until 2050, add it if the catalog needs more precision.
pub(super) fn star(ra: f64, dec: f64, place: Observer, mut time: Time) -> Option<(f64, f64)> {
    let (ra, dec) = (ra.to_radians(), dec.to_radians());
    let vector = Vector {
        status: SUCCESS,
        x: dec.cos() * ra.cos(),
        y: dec.cos() * ra.sin(),
        z: dec.sin(),
        t: time,
    };
    let rotation = Astronomy_Rotation_EQJ_HOR(&mut time, place);
    let seen =
        Astronomy_HorizonFromVector(Astronomy_RotateVector(rotation, vector), NORMAL_REFRACTION);
    (seen.status == SUCCESS).then_some((seen.lon, seen.lat))
}

/// Degrees from the new moon: 90 is the first quarter and 180 is the full moon.
pub(super) fn moon_angle(time: Time) -> Option<f64> {
    let phase = Astronomy_MoonPhase(time);
    (phase.status == SUCCESS).then_some(phase.angle)
}

pub(super) fn next_moon_angle(angle: f64, start: f64) -> Option<f64> {
    Astronomy_SearchMoonPhase(angle, Time::from_unix(start), 40.).unix()
}

/// Visual magnitude and the lit part of the disc from 0 to 1.
pub(super) fn light(body: c_int, time: Time) -> Option<(f64, f64)> {
    let light = Astronomy_Illumination(body, time);
    (light.status == SUCCESS).then_some((light.mag, light.phase_fraction))
}

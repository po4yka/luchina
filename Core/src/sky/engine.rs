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

pub(super) fn next_sun_event(
    place: Observer,
    direction: c_int,
    start: f64,
    days: f64,
) -> Option<f64> {
    Astronomy_SearchRiseSetEx(SUN, place, direction, Time::from_unix(start), days, 0.).unix()
}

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

fn direction(ra: f64, dec: f64, motion: [f64; 2], time: Time) -> Vector {
    let (sin_ra, cos_ra) = ra.to_radians().sin_cos();
    let (sin_dec, cos_dec) = dec.to_radians().sin_cos();
    let years_since_j2000 = time.ut / 365.25;
    let [east, north] = motion.map(|mas| (mas * years_since_j2000 / 3_600_000.).to_radians());
    let radius = cos_dec - north * sin_dec;
    let length = (1. + east * east + north * north).sqrt();
    Vector {
        status: SUCCESS,
        x: (radius * cos_ra - east * sin_ra) / length,
        y: (radius * sin_ra + east * cos_ra) / length,
        z: (sin_dec + north * cos_dec) / length,
        t: time,
    }
}

pub(super) fn star(
    ra: f64,
    dec: f64,
    motion: [f64; 2],
    place: Observer,
    mut time: Time,
) -> Option<(f64, f64)> {
    let vector = direction(ra, dec, motion, time);
    let rotation = Astronomy_Rotation_EQJ_HOR(&mut time, place);
    let seen =
        Astronomy_HorizonFromVector(Astronomy_RotateVector(rotation, vector), NORMAL_REFRACTION);
    (seen.status == SUCCESS).then_some((seen.lon, seen.lat))
}

pub(super) fn moon_angle(time: Time) -> Option<f64> {
    let phase = Astronomy_MoonPhase(time);
    (phase.status == SUCCESS).then_some(phase.angle)
}

pub(super) fn next_moon_angle(angle: f64, start: f64) -> Option<f64> {
    Astronomy_SearchMoonPhase(angle, Time::from_unix(start), 40.).unix()
}

pub(super) fn light(body: c_int, time: Time) -> Option<(f64, f64)> {
    let light = Astronomy_Illumination(body, time);
    (light.status == SUCCESS).then_some((light.mag, light.phase_fraction))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn catalog_directions_match_erfa_at_the_epoch_and_date_limits() {
        const TOLERANCE_ARCSEC: f64 = 0.1;
        for (name, epoch, ra, dec) in [
            ("Arcturus", -2208988800., 213.947469730, 19.237945682),
            ("Arcturus", 946728000., 213.915300150, 19.182410380),
            ("Arcturus", 4102444799., 213.883152259, 19.126869477),
            (
                "Rigil Kentaurus",
                -2208988800.,
                220.111802281,
                -60.847196828,
            ),
            ("Rigil Kentaurus", 946728000., 219.902066850, -60.833975880),
            ("Rigil Kentaurus", 4102444799., 219.692506917, -60.820428485),
            ("Deneb", -2208988800., 310.357916466, 45.280294945),
            ("Deneb", 946728000., 310.357978050, 45.280338000),
            ("Deneb", 4102444799., 310.358039634, 45.280381055),
            ("Polaris", -2208988800., 37.858834432, 89.264434571),
            ("Polaris", 946728000., 37.954515000, 89.264109490),
            ("Polaris", 4102444799., 38.050110810, 89.263782359),
        ] {
            let entry = super::super::stars::STARS
                .iter()
                .find(|s| s.0 == name)
                .unwrap();
            let v = direction(entry.1, entry.2, entry.4, Time::from_unix(epoch));
            let (ra, dec) = (f64::to_radians(ra), f64::to_radians(dec));
            let chord = (v.x - dec.cos() * ra.cos())
                .hypot(v.y - dec.cos() * ra.sin())
                .hypot(v.z - dec.sin());
            let error = 2. * (chord / 2.).asin().to_degrees() * 3600.;
            assert!(
                error < TOLERANCE_ARCSEC,
                "{name} at {epoch}: {error} arcsec"
            );
        }
    }
}

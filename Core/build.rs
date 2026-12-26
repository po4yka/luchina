fn main() {
    println!("cargo::rerun-if-changed=vendor/astronomy");
    cc::Build::new()
        .file("vendor/astronomy/astronomy.c")
        .include("vendor/astronomy")
        .warnings(false)
        .compile("astronomy");
}

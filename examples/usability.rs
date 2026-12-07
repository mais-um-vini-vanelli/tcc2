mod common;

use std::{fs, sync::Arc};

use minifb::{Window, WindowOptions};
use tcc2::{io::Reader, prelude::*};

fn main() {
    let scene_file_path = std::env::args().skip(1).next();

    let (scene, params) = if let Some(path) = scene_file_path {
        let bytes = fs::read(&path).expect(&format!("couldn't open file '{path}'"));
        Reader::read(&bytes).unwrap()
    } else {
        let old_wood = Material {
            albedo: Channel::Map(Arc::new(
                Texture::open(
                    "examples/assets/textures/OldWood/OldWood_Albedo.jpg",
                    Encoding::Srgb,
                )
                .unwrap(),
            )),
            normal: Some(Arc::new(
                Texture::open(
                    "examples/assets/textures/OldWood/OldWood_Normal.png",
                    Encoding::Linear,
                )
                .unwrap(),
            )),
            ..Material::default()
        };

        let scene = Scene {
            objects: vec![
                Object::camera(
                    Camera::Perspective {
                        fov: 45.0,
                        near: 0.01,
                        far: 1000.0,
                    },
                    Transform::looking_at(Vec3::new(2.0, 3.0, 3.0), Vec3::ZERO),
                )
                .with_children(vec![Object::light(
                    Light::Directional {
                        color: Rgb::new(1.0, 1.0, 1.0),
                        intensity: 1.0,
                    },
                    Transform::IDENTITY,
                )]),
                Object::light(
                    Light::Environment {
                        color: Rgb::new(0.1, 0.1, 0.7),
                        intensity: 0.01,
                    },
                    Transform::IDENTITY,
                ),
                Object::primitive(
                    Primitive {
                        geometry: Geometry::Cube { half_edge: 0.5 },
                        material: old_wood,
                    },
                    Transform::IDENTITY,
                )
                .with_children(vec![Object::light(
                    Light::Point {
                        color: Rgb::WHITE,
                        intensity: 64.0,
                    },
                    Transform {
                        translation: Vec3::new(-2.0, 2.0, -3.0),
                        ..Transform::IDENTITY
                    },
                )]),
            ],
        };

        let params = Parameters::with_resolution(960, 720);

        (scene, params)
    };

    // common::write_png(
    //     &format!("./examples/renders/usability.png"),
    //     &result.color,
    //     Rgb::to_srgb,
    // )
    // .unwrap();

    let mut window = Window::new(
        "usability",
        params.output.width as usize,
        params.output.height as usize,
        WindowOptions::default(),
    )
    .unwrap();

    window.set_target_fps(30);

    let result = Rasterizer.render(&scene, &params);

    let pixels: Vec<_> = result
        .color
        .pixels()
        .iter()
        .map(|c| {
            let [r, g, b] = c.to_srgb();
            u32::from_be_bytes([0, r, g, b])
        })
        .collect();

    println!("primitive_tests: {}", result.rasterization.primitive_tests);

    while window.is_open() {
        window
            .update_with_buffer(
                &pixels,
                params.output.width as usize,
                params.output.height as usize,
            )
            .unwrap();
    }
}

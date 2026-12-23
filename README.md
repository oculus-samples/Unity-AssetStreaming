# AssetStreaming

AssetStreaming is a Unity project that demonstrates efficient asset streaming techniques for open-world games. It handles world loading without loading everything into memory at once.

This codebase serves as a reference and template for implementing asset streaming in your projects. You can test it on the [Meta Store - AssetStreaming](https://www.meta.com/en-gb/experiences/oculus-asset-streaming-for-unity/7325963400811201/).

## Project Description

This project showcases advanced asset streaming techniques, including world loading optimization and memory management. It efficiently loads assets without overwhelming system resources.

Built with the [Unity engine](https://unity.com/) and Unity's Addressables system, the project demonstrates practical asset streaming for open-world environments. It uses the Universal Render Pipeline (URP) in Forward mode with Render Graph. On Quest, the default quality tier uses 4× MSAA with HDR disabled.

## How to Run the Project in Unity

1. Use *Unity 6000.3.13f1* or newer.
2. Load the [Assets/AssetStreaming/Scenes/Startup](Assets/AssetStreaming/Scenes/Startup.unity) scene.
3. Select Android in **File > Build Profiles**.
4. Open **Window > Asset Management > Addressables > Groups** and select **Build > Clean Build > All** if the render pipeline, shaders, or streamed materials changed.
5. Use **AssetStreaming > Build Addressables and Apk**, or build Addressables with **Default Build Script** and then build the APK from **File > Build Profiles**.

Use **AssetStreaming > Build Apk only** only when the current catalog and bundles already match the project and platform. Do not mix Built-in Render Pipeline bundles with a URP player.

## Controls

| Input | Action |
| --- | --- |
| Y (left controller) | Open or close the debug menu |
| B (right controller) or Menu (left controller) | Switch locomotion type: Teleport → Walk → Free |
| A (right controller), Teleport mode | Hold to aim, release to teleport |
| A (right controller), pointing at the debug menu | Click |
| Left thumbstick | Move (Walk and Free modes), snap turn 45° (Teleport mode) |
| Right thumbstick | Snap turn 45° |

The debug menu lets you switch the locomotion type, toggle the LOD debug view (colors objects by LOD level), toggle the benchmark (walks a fixed path), force a LOD level, and freeze LOD levels.

## Dependencies

This project uses the following plugins and software:

- [Unity](https://unity.com/download) 6000.3.13f1 or newer.
- Unity Addressables 2.9.1.
- Universal Render Pipeline 17.3.0.
- [Meta XR SDK](https://assetstore.unity.com/packages/sdk/meta-xr-sdk-9022845):
   - Meta XR Core SDK 210.0.0
   - Meta XR Platform SDK 210.0.0
- [Meta XR Simulator](https://developers.meta.com/horizon/documentation/unity/xrsim-getting-started/) (optional, for testing without a headset). It is now a standalone application, so no Unity package is required.
- [Mesh Baker](https://assetstore.unity.com/packages/tools/modeling/mesh-baker-5017) (recommended for LOD generation; not included due to licensing).

Alternative LOD solutions:
- Custom mesh optimization tools.
- Simplygon (commercial license required).

## Getting the Code

Ensure you have Git LFS installed by running:

```sh
git lfs install
```

Then, clone this repository using the "Code" button above or this command:

```sh
git clone https://github.com/oculus-samples/Unity-AssetStreaming.git
```

## Documentation

More information is available in the project documentation:

- [Guide to Asset Streaming in Open World Games](https://developers.meta.com/horizon/blog/now-available-guide-to-asset-streaming-in-open-world-games-/).
- [Asset Streaming Documentation](https://developers.meta.com/horizon/documentation/unity/po-assetstreaming/).
- [Conversion to Addressables](./ConversionToAddressables.md).

## License

The majority of AssetStreaming is licensed under the [MIT LICENSE](./LICENSE). See each Meta XR SDK package's `LICENSE.md` for the [Oculus SDK License Agreement](https://developers.meta.com/horizon/licenses/oculussdk/). The files listed below have their own license notices:

- [Oculus Sample Framework](./Assets/OculusSamples/SampleFramework/license.txt).

- [TextMeshPro](./Assets/TextMesh Pro) - [Unity Companion License](https://unity.com/legal/licenses/unity-companion-license).
- [Demo Assets](./Assets/DemoAssets/) - [Meta Platforms Technologies Examples License](./Assets/DemoAssets/LICENSE.txt).

## Contribution

See the [CONTRIBUTING](./CONTRIBUTING.md) file for information on how to contribute.

## Changelog

See the [CHANGELOG](./CHANGELOG.md) file for information on changes made to this project.

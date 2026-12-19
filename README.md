<p align="center">
  <img src=".github/media/icon.png" width="128" alt="Ilex app icon: a white holly leaf with three red berries on green">
</p>

# Ilex

Ilex is an iPhone app for recording insect damage on American holly (*Ilex opaca*) in the field. You photograph a tree's leaves on a printed card; the app cuts out each leaf, measures its area, and walks you through labelling the damage. Everything exports as CSV files and images that read straight into R.

**[User guide](https://dyerlab.github.io/Ilex/)** · **[Printable leaf card (PDF)](https://dyerlab.github.io/Ilex/media/holly-card.pdf)**

<p align="center">
  <img src="docs/media/06-leaf-scoring.png" width="240" alt="Labelling a leaf with two mines and chewing damage">
  <img src="docs/media/02-trees-tab.png" width="240" alt="Herbivory summary across all trees, broken down by sex">
  <img src="docs/media/08-map.png" width="240" alt="Map of sampled trees, marked by sex">
</p>

## What it does

- **Trees:** records sex, trunk diameter, notes, a photo, and a position averaged from repeated GPS readings.
- **Leaves:** finds the card's corner markers, straightens the photo, then cuts out and measures every leaf.
- **Damage labels:** intact leaf mines, opened mines and chewing, scored leaf by leaf for up to four branches (N, E, S, W) per tree.
- **Summaries:** herbivory by branch, tree and sex, and against the land cover around each tree (NLCD 2021).
- **Export and import:** a zip of CSVs and images, with permanent IDs so exports from several phones can be combined.

Sampling works offline. Data stays on the phone until you export it, with one exception: the land-cover lookup sends tree positions to a USGS service. You can turn it off in Settings.

## Sampling a tree

1. Print the [leaf card](https://dyerlab.github.io/Ilex/media/holly-card.pdf) on US letter at 100%, with no "fit to page". Leaf areas are measured from the marker spacing.
2. In the **Map** tab, tap **+** and stand at the trunk while the position is averaged.
3. Choose a branch, lay its leaves flat on the card without touching, and photograph it from directly above.
4. Tap **Label Leaves** and score each one.
5. Export from **Settings › Export Trees**.

The guide covers [sampling](https://dyerlab.github.io/Ilex/sampling.html), [exploring the data](https://dyerlab.github.io/Ilex/exploring.html), and [exporting](https://dyerlab.github.io/Ilex/exporting.html), including every CSV column and R code for combining exports.

## Building

You need Xcode 27 with the iOS 27.2 SDK, and an iPhone or simulator running iOS 27.2 or later.

```sh
git clone https://github.com/dyerlab/Ilex.git
cd Ilex
open Ilex.xcodeproj
```

Xcode fetches the one package dependency, [DyerlabFoundation](https://github.com/dyerlab/DyerlabFoundation), which draws the charts. To run on your own phone, choose your team under **Signing & Capabilities**.

Run the tests with **Product › Test**, or from the command line:

```sh
xcodebuild test -project Ilex.xcodeproj -scheme Ilex \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
```

## Code layout

| Path | Contents |
|---|---|
| `Ilex/Model` | SwiftData models (trees, branches, leaves, labels) and export records |
| `Ilex/Types` | Card imaging, land cover, export and import, protocols, schema versions |
| `Ilex/Views` | SwiftUI screens |
| `Ilex/Intents` | Siri and Shortcuts actions |
| `Ilex/Resources/Protocols` | Sampling protocols (JSON) |
| `IlexTests` | Unit tests |
| `docs` | User guide, published to GitHub Pages on each push to `main` that changes it |

The species, branches, damage labels and card geometry are defined in a **sampling protocol**, a versioned JSON file. Each tree records the protocol version it was sampled under, so older data keeps its meaning when the labels change.

## License

Copyright © 2021–2026 Administravia LLC. All rights reserved.

Ilex is developed by the [Dyer Lab](https://github.com/dyerlab).

# Photos used to test the 3D pet

Used only by tests and by the tool that checks likeness. They are not in the app bundle.

| File | Source | Author | Licence |
|---|---|---|---|
| `labrador-black.jpg` | [File:Black dog.jpg](https://commons.wikimedia.org/wiki/File:Black_dog.jpg) | Michelle Buntin | Public domain |
| `labrador-yellow.jpg` | [File:Endal Dickin.jpg](https://commons.wikimedia.org/wiki/File:Endal_Dickin.jpg) | Allenandendal at English Wikipedia | Public domain |
| `persian-orange.jpg` | [File:Orieal Persian.JPG](https://commons.wikimedia.org/wiki/File:Orieal_Persian.JPG) |  | Public domain |
| `persian-black.jpg` | [File:Champion Johnnie Fawe II.JPG](https://commons.wikimedia.org/wiki/File:Champion_Johnnie_Fawe_II.JPG) | D. B. Champion | Public domain |

`analysis/` holds what Apple Vision reported for these photos and for the sample pets in the asset catalogue, recorded on a Mac with `petstudio analyse`. The iOS Simulator cannot run the Vision requests, so tests and simulator runs read these files instead.

# Breed model

This document describes the on-device breed classifier and the breed catalogue that ship in `Miago/Resources/`: where the data came from, how the model was trained, what was measured, the confidence thresholds proposed for the app and the limits of the whole approach. Every figure below comes from a run made on 27 December 2026 with the scripts in `Tools/BreedModel/`; the last section says which file each table was rendered from.

## What ships

| File | Contents |
| --- | --- |
| `Miago/Resources/BreedClassifier.mlmodel` | One model for cats and dogs, 69 classes (20 cat, 49 dog), 860,275 bytes (about 840 KB). Input is a 360 × 360 image; outputs are the label and a probability per class. Version 1.0.0. |
| `Miago/Resources/BreedClassifierInfo.json` | Model version and date, the input crop rule, the class labels in model order with their breed ids, the proposed thresholds and the measurements behind them. |
| `Miago/Resources/Breeds.json` | Breed catalogue for the manual picker: 321 dog and 79 cat entries from Wikidata, each with `id`, `species`, `nameEn` and `nameZhHans`; 142 dog entries also have `medianLifespanYears`. |
| `Miago/Resources/BreedClassifier-LICENSE.md` | Licence (CC BY-SA 4.0) and attribution for the model. |
| `Tools/BreedModel/ATTRIBUTION.csv` | One row for each Wikimedia Commons photograph used: 8,031 rows (6,155 training, 722 validation, 712 test and 442 held-out mixed-breed photographs that were used for evaluation only). |

The model is one combined cat and dog classifier. The app is expected to find the animal and its species with Vision first, so the classifier's output is always read within one species (see "Reading the output").

## Sources and licences

| Source | What was used | Licence |
| --- | --- | --- |
| [Oxford-IIIT Pet Dataset](https://www.robots.ox.ac.uk/~vgg/data/pets/) (Parkhi, Vedaldi, Zisserman and Jawahar, 2012) | 7,390 photographs of 12 cat and 25 dog breeds | CC BY-SA 4.0, as stated on the dataset page |
| [Wikimedia Commons](https://commons.wikimedia.org/) | Photographs from breed categories, chosen by each file's own licence | Public domain, CC0, CC BY or CC BY-SA only; per-file details in `ATTRIBUTION.csv` |
| [Wikidata](https://www.wikidata.org/) | Breed names and ids for `Breeds.json` | CC0 |
| McMillan et al. 2024, [Longevity of companion dog breeds: those at risk from early death](https://doi.org/10.1038/s41598-023-50458-w), Scientific Reports 14:531 | Median lifespan per dog breed, from Supplementary Table 3 | CC BY 4.0 |

No other image source was used: no Stanford Dogs, ImageNet-derived or Tsinghua Dogs images, no web scraping and no Kaggle sets.

Commons files were accepted only when the licence code in the file's own metadata was public domain, CC0, `cc-by-*` or `cc-by-sa-*`. Files under non-commercial, no-derivatives, GFDL-only, Free Art or "attribution only" licences were skipped, and so were files under CC BY-SA 1.0, which cannot be relicensed under a later version. Of the 8,031 Commons photographs used, 4,828 are CC BY-SA (2.0 to 4.0), 1,940 are CC BY (1.0 to 4.0), 708 are Public domain, 555 are CC0. 2 photographs under CC BY-SA 1.0 passed detection and were then left out. 100 rows have an empty author because the file page states none in its machine-readable metadata; the file page link is the attribution for those.

The model is released under CC BY-SA 4.0. `BreedClassifier-LICENSE.md` explains the reasoning and says plainly that it is a working reading, not legal advice.

## How the dataset was built

1. **Download.** Oxford-IIIT Pet came from the two archives linked on its page. Commons was read through the MediaWiki API (`generator=categorymembers` with `prop=imageinfo`, `iiprop=url|extmetadata|mime|size` and `iiurlwidth=640`), walking each breed's category and its subcategories breadth-first. Subcategories about art, history, hybrids, mixes, skeletons, stamps, statues and similar were skipped by name, as were named subcategories that hold a different breed. `classes.json` lists the categories, depth and exclusions for every class.
2. **Thumbnails, not originals.** Wikimedia now serves thumbnails only at fixed widths, so a request for 640 px returns the next standard size, 960 px. Files narrower than 960 px were fetched as 500 px thumbnails. Files no wider than 500 px were skipped for most classes; in the later pass that added Commons photographs to the Oxford breeds, files 331 to 500 px wide were fetched as 330 px thumbnails. Files with a short side under 300 px were always skipped. Downloads ran four at a time with a pause after each and a wait after every HTTP 429.
3. **Detection filter.** Every image went through Vision animal detection (`RecognizeAnimalsRequest`, revision 2). An image was kept only when Vision found exactly one animal and labelled it with the species the class expects.
4. **Crop.** The kept animal was cropped to a square as described under "Input crop" below.
5. **Near-duplicates.** Each crop got a 64-bit difference hash. A crop within a Hamming distance of 4 of an earlier crop was removed; when the two belonged to different breeds both were removed.
6. **Caps and floors.** At most 300 images were used per class, chosen at random. A class with fewer than 80 usable images was dropped.
7. **Split.** 80% training, 10% validation, 10% test, per class, with a fixed seed. Commons photographs with the same author and the same file-name stem (the name with digits and punctuation removed) always go to the same split, so a series of shots of one animal cannot be in both training and test. The test split was never used for training, early stopping, model choice or threshold choice.

### Input crop

The app must apply the same steps at inference.

- Apply the photo's EXIF orientation. All coordinates below are pixels in the upright image, origin at the top left.
- The training tool decoded images at no more than 1,600 pixels on the long side before detection. The app should do the same.
- Run `RecognizeAnimalsRequest(.revision2)`. Revision 2 exists on iOS 26 and iOS 27; revision 3 exists only from iOS 27 and was not used. Continue only when there is exactly one observation and its highest-confidence label is the cat or dog label.
- Convert the bounding box to image pixels (`toImageCoordinates(size, origin: .upperLeft)`).
- Margin fraction: **0.10** of the longer box side on every side.
- Shape: **square**. `side = floor(min(max(boxWidth, boxHeight) × 1.2, min(imageWidth, imageHeight)))`.
- Position: centred on the box centre, then clamped. `left = min(max(round(boxMidX − side / 2), 0), imageWidth − side)`, and the same for `top`. Rounding is to nearest, halves away from zero.
- Clamp behaviour: the square is shifted to stay inside the image and is never larger than the image's shorter side. Nothing is padded. When the animal is longer than the image's shorter side, the ends of the animal are cut off.
- A crop smaller than **100 pixels** a side is rejected as too small.
- Scale the square to the model's 360 × 360 input. Because the crop is square, Vision's crop-and-scale options all give the same result; evaluation used `scaleToFill`.

Training crops were all scaled to 360 × 360 pixels and stored as JPEG, quality 0.9. The reference implementation is `CropGeometry.squareCrop` in `Tools/BreedModel/Sources/ImageSupport.swift`.

## Classes

The brief listed 37 Oxford-IIIT Pet breeds plus 39 breeds and classes to add from Commons, 76 candidates in all. **69 classes are in the model: 20 cat and 49 dog.** That is above the 40 to 60 the owner expected; nothing was cut to reach that range, because every remaining class met the 80-image floor.

7,390 Oxford-IIIT Pet images and 12,034 Commons thumbnails were downloaded. After the detection filter, de-duplication (214 near-duplicates removed) and the 300-image cap, 13,899 images were used: 11,086 for training, 1,412 for validation and 1,401 for test.

Commons harvesting was stopped early on the lead's instruction because Wikimedia's rate limits made it slow. Two things follow from that. First, a second pass that would have fetched narrower files as 330 px thumbnails for the thin classes was written but did not run for them. Second, Commons photographs were being added to the Oxford breeds as well, to make those classes less dependent on one source; that reached 23 of the 37 Oxford breeds. The other 14 are trained on Oxford-IIIT Pet images alone (Japanese Chin, Keeshond, Leonberger, Miniature Pinscher, Newfoundland, Pomeranian, Pug, Saint Bernard, Samoyed, Scottish Terrier, Shiba Inu, Soft-coated Wheaten Terrier, Staffordshire Bull Terrier, Yorkshire Terrier).

**Images per class**

| Class | Species | Oxford images | Commons images | Passed detection | Near-duplicates removed | Used | Train | Validation | Test |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Abyssinian | cat | 200 | 140 | 285 | 9 | 276 | 220 | 28 | 28 |
| Bengal | cat | 200 | 140 | 290 | 3 | 287 | 229 | 29 | 29 |
| Birman | cat | 200 | 140 | 259 | 7 | 252 | 201 | 26 | 25 |
| Bombay | cat | 200 | 34 | 210 | 28 | 182 | 145 | 19 | 18 |
| British Shorthair | cat | 200 | 140 | 283 | 9 | 274 | 218 | 28 | 28 |
| Egyptian Mau | cat | 200 | 52 | 227 | 11 | 216 | 172 | 22 | 22 |
| Maine Coon | cat | 200 | 140 | 256 | 0 | 256 | 204 | 26 | 26 |
| Persian | cat | 200 | 140 | 233 | 2 | 231 | 185 | 23 | 23 |
| Ragdoll | cat | 200 | 140 | 276 | 4 | 272 | 217 | 28 | 27 |
| Russian Blue | cat | 200 | 138 | 287 | 2 | 285 | 227 | 29 | 29 |
| Siamese | cat | 200 | 127 | 259 | 2 | 257 | 205 | 26 | 26 |
| Sphynx | cat | 200 | 140 | 100 | 0 | 100 | 80 | 10 | 10 |
| American Bulldog | dog | 200 | 71 | 240 | 0 | 240 | 192 | 24 | 24 |
| American Pit Bull Terrier | dog | 200 | 112 | 280 | 0 | 280 | 224 | 28 | 28 |
| Basset Hound | dog | 200 | 105 | 259 | 1 | 258 | 206 | 26 | 26 |
| Beagle | dog | 200 | 103 | 261 | 0 | 261 | 209 | 26 | 26 |
| Boxer | dog | 200 | 140 | 284 | 2 | 282 | 225 | 29 | 28 |
| Chihuahua | dog | 200 | 140 | 291 | 2 | 289 | 231 | 29 | 29 |
| English Cocker Spaniel | dog | 200 | 92 | 263 | 9 | 254 | 202 | 26 | 26 |
| English Setter | dog | 200 | 68 | 242 | 1 | 241 | 193 | 24 | 24 |
| German Shorthaired Pointer | dog | 200 | 78 | 242 | 5 | 237 | 189 | 24 | 24 |
| Great Pyrenees | dog | 200 | 62 | 232 | 4 | 228 | 182 | 23 | 23 |
| Havanese | dog | 200 | 74 | 217 | 0 | 217 | 173 | 22 | 22 |
| Japanese Chin | dog | 200 | 3 | 160 | 7 | 153 | 121 | 16 | 16 |
| Keeshond | dog | 200 | 0 | 150 | 6 | 144 | 114 | 15 | 15 |
| Leonberger | dog | 200 | 0 | 183 | 2 | 181 | 145 | 18 | 18 |
| Miniature Pinscher | dog | 200 | 0 | 183 | 1 | 182 | 145 | 19 | 18 |
| Newfoundland | dog | 200 | 0 | 176 | 6 | 170 | 136 | 17 | 17 |
| Pomeranian | dog | 200 | 0 | 156 | 0 | 156 | 124 | 16 | 16 |
| Pug | dog | 200 | 0 | 194 | 0 | 194 | 154 | 20 | 20 |
| Saint Bernard | dog | 200 | 0 | 194 | 0 | 194 | 154 | 20 | 20 |
| Samoyed | dog | 200 | 0 | 177 | 1 | 176 | 140 | 18 | 18 |
| Scottish Terrier | dog | 199 | 0 | 159 | 1 | 158 | 126 | 16 | 16 |
| Shiba Inu | dog | 200 | 0 | 179 | 0 | 179 | 143 | 18 | 18 |
| Staffordshire Bull Terrier | dog | 191 | 0 | 180 | 1 | 179 | 143 | 18 | 18 |
| Soft-coated Wheaten Terrier | dog | 200 | 0 | 182 | 1 | 181 | 145 | 18 | 18 |
| Yorkshire Terrier | dog | 200 | 0 | 153 | 1 | 152 | 121 | 16 | 15 |
| Labrador Retriever | dog | 0 | 450 | 339 | 4 | 300 | 240 | 30 | 30 |
| Golden Retriever | dog | 0 | 450 | 350 | 3 | 300 | 240 | 30 | 30 |
| German Shepherd | dog | 0 | 450 | 364 | 5 | 300 | 240 | 30 | 30 |
| Poodle | dog | 0 | 360 | 201 | 2 | 199 | 159 | 20 | 20 |
| French Bulldog | dog | 0 | 225 | 172 | 0 | 172 | 137 | 18 | 17 |
| Pembroke Welsh Corgi | dog | 0 | 109 | 91 | 1 | 90 | 72 | 9 | 9 |
| Siberian Husky | dog | 0 | 360 | 252 | 2 | 250 | 200 | 25 | 25 |
| Border Collie | dog | 0 | 360 | 262 | 3 | 259 | 207 | 26 | 26 |
| Dachshund | dog | 0 | 360 | 275 | 1 | 274 | 218 | 28 | 28 |
| Shih Tzu | dog | 0 | 205 | 154 | 2 | 152 | 121 | 16 | 15 |
| Bichon Frise | dog | 0 | 120 | 94 | 0 | 94 | 74 | 10 | 10 |
| Alaskan Malamute | dog | 0 | 114 | 86 | 1 | 85 | 67 | 9 | 9 |
| Maltese | dog | 0 | 138 | 89 | 0 | 89 | 71 | 9 | 9 |
| Miniature Schnauzer | dog | 0 | 189 | 144 | 1 | 143 | 113 | 15 | 15 |
| Rottweiler | dog | 0 | 213 | 150 | 2 | 148 | 118 | 15 | 15 |
| Dobermann | dog | 0 | 151 | 109 | 2 | 107 | 85 | 11 | 11 |
| Bulldog | dog | 0 | 301 | 221 | 3 | 218 | 174 | 22 | 22 |
| Cavalier King Charles Spaniel | dog | 0 | 198 | 150 | 2 | 148 | 118 | 15 | 15 |
| Australian Shepherd | dog | 0 | 217 | 170 | 2 | 168 | 134 | 17 | 17 |
| Akita | dog | 0 | 194 | 150 | 1 | 149 | 119 | 15 | 15 |
| Chow Chow | dog | 0 | 141 | 102 | 0 | 102 | 81 | 11 | 10 |
| Great Dane | dog | 0 | 292 | 192 | 1 | 191 | 153 | 19 | 19 |
| Bernese Mountain Dog | dog | 0 | 193 | 162 | 3 | 159 | 127 | 16 | 16 |
| Jack Russell Terrier | dog | 0 | 360 | 256 | 2 | 254 | 202 | 26 | 26 |
| Scottish Fold | cat | 0 | 304 | 228 | 8 | 220 | 176 | 22 | 22 |
| Norwegian Forest Cat | cat | 0 | 360 | 266 | 6 | 259 | 207 | 26 | 26 |
| Siberian | cat | 0 | 197 | 148 | 5 | 143 | 113 | 15 | 15 |
| Devon Rex | cat | 0 | 148 | 82 | 1 | 81 | 65 | 8 | 8 |
| Burmese | cat | 0 | 196 | 155 | 2 | 152 | 121 | 16 | 15 |
| Oriental Shorthair | cat | 0 | 360 | 229 | 2 | 227 | 181 | 23 | 23 |
| Turkish Angora | cat | 0 | 143 | 96 | 4 | 92 | 73 | 10 | 9 |
| Domestic Cat | cat | 0 | 700 | 469 | 12 | 300 | 240 | 30 | 30 |
| **Total** |  | 7390 | 11077 | 14410 |  | 13899 | 11086 | 1412 | 1401 |

**Dropped classes**

| Class | Species | Commons images | Passed detection | After de-duplication | Reason |
| --- | --- | --- | --- | --- | --- |
| Pekingese | dog | 127 | 73 | 73 | only 73 usable images, minimum is 80 |
| Shar Pei | dog | 87 | 66 | 66 | only 66 usable images, minimum is 80 |
| Chinese Rural Dog | dog | 30 | 21 | 21 | only 21 usable images, minimum is 80 |
| American Shorthair | cat | 40 | 31 | 30 | only 30 usable images, minimum is 80 |
| Exotic Shorthair | cat | 78 | 62 | 61 | only 61 usable images, minimum is 80 |
| Dragon Li | cat | 0 | 0 | 0 | only 0 usable images, minimum is 80 |
| Munchkin | cat | 37 | 29 | 28 | only 28 usable images, minimum is 80 |

Pekingese and Shar Pei missed the floor by a few images and are the first to bring back with more data. Commons has no usable category for Dragon Li (the category exists but is empty) and only two small categories for Chinese rural dogs ("Chinese TianYuan Dog" and "Tong gau"). All seven dropped breeds still have entries in `Breeds.json`, so owners can pick them by hand.

**Detection filter outcomes, all downloaded images**

| Outcome | Images | Share |
| --- | --- | --- |
| kept | 15134 | 77.9% |
| noAnimal | 3164 | 16.3% |
| multipleAnimals | 973 | 5.0% |
| wrongSpecies | 113 | 0.6% |
| tooSmall | 40 | 0.2% |

Images without exactly one detected animal of the expected species were not used. The same rule in the app turns such photos into "Not enough to go on". The share differs a lot by class: the per-class table shows, for example, how few Sphynx and Poodle photographs passed.

**Held-out sets**

| Set | Commons images | Passed detection | Used |
| --- | --- | --- | --- |
| Mixed-breed dog | 558 | 442 | 442 |

## Training

The classifier is a Create ML `MLImageClassifier`: transfer learning on the Vision scenePrint feature extractor, which is part of the operating system, with a small classifier head trained on top. Training used the training split only; the validation split was passed to Create ML for early stopping and was used to choose between candidates.

Six candidates were trained on the same split and compared on the validation split with species-gated probabilities (see the next section). Log loss is the mean negative log probability given to the true breed; lower is better and it rewards honest probabilities.

| Candidate | Images | Top-1 | Top-3 | Cats top-1 | Dogs top-1 | Log loss | Model size |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **Combined, scenePrint 2, MLP head (256)** | 1,412 | **75.4%** | **92.4%** | 68.5% | 78.5% | **0.810** | 860,275 bytes |
| Combined, scenePrint 2, logistic regression | 1,412 | 73.5% | 91.2% | 66.2% | 76.9% | 1.068 | 420,358 bytes |
| Combined, scenePrint 1, logistic regression | 1,412 | 68.7% | 88.3% | 47.1% | 78.6% | 1.045 | 1,116,814 bytes |
| Combined, scenePrint 1, MLP head (256) | 1,412 | 70.0% | 89.9% | 52.3% | 78.1% | 1.025 | 2,171,003 bytes |
| Dogs only, scenePrint 2, MLP head (256) | 968 | 78.3% | 93.9% | n/a | 78.3% | 0.718 | 839,464 bytes |
| Cats only, scenePrint 2, MLP head (256) | 444 | 68.2% | 89.9% | 68.2% | n/a | 0.993 | 809,132 bytes |

**Shipped: the combined scenePrint revision 2 model with the 256-unit MLP head**, trained for at most 25 iterations with no augmentation. Revision 2 beat revision 1 with either head, mainly on cats. The MLP head beat logistic regression on accuracy and clearly on log loss, which matters here because the app words its confidence from the probabilities. The two species-specific models were no better than the combined model read within one species (dogs 78.3% against 78.5%, cats 68.2% against 68.5%), so one model ships.

Augmentation and iteration count were tried earlier on a 41-class subset (37 Oxford breeds and four Commons breeds, 745 validation images, logistic head): no augmentation 87.9% top-1, horizontal flip 88.2%, flip and crop 87.3%; 10 iterations 86.3%, 15 iterations 89.3%, 25 and 50 iterations 87.9% (training stops by itself before 25). With 745 validation images the standard error of these figures is about 1.2 points, so the augmentation settings cannot be told apart and none is used.

One practical note: on this Mac, the plain `MLImageClassifier(trainingData:parameters:)` initialiser failed with the Vision error "Failed to create CVPixelBufferPool" once the training and validation sets together passed roughly 8,000 to 10,000 images. Training through a Create ML training session (`MLImageClassifier.train` with a session directory) worked for the full dataset, so `TrainBreedModel` uses that. If a run stops early, running the same command again resumes from the session.

## Reading the output

The app first gets the species from Vision. The classifier's probabilities are then **gated by species**: keep only the classes of the detected species and divide by their sum. Every accuracy figure and every threshold in this document uses these gated probabilities. Without gating the validation top-1 of the shipped model was 74.4% (Create ML's own figure); with gating it is 75.4%.

## Accuracy on the test split

**Test accuracy**

| Subset | Images | Top-1 | Top-3 |
| --- | --- | --- | --- |
| All | 1401 | 77.3% | 93.7% |
| Cats | 439 | 74.5% | 92.5% |
| Dogs | 962 | 78.6% | 94.2% |
| Source: oxford | 689 | 85.5% | 96.7% |
| Source: commons | 712 | 69.4% | 90.7% |

The model does much better on Oxford-IIIT Pet photographs (85.5% top-1) than on Commons photographs (69.4%). The two groups are not the same breeds, so this is partly a difference between breeds, but Commons photographs are also more varied and their labels less careful. Phone photos are probably closer to the Commons figure. Most classes have 15 to 30 test images, so the per-class figures below are rough.

**Test accuracy per class**

| Class | Test images | Top-1 | Top-3 |
| --- | --- | --- | --- |
| Abyssinian | 28 | 89.3% | 92.9% |
| Akita | 15 | 53.3% | 73.3% |
| Alaskan Malamute | 9 | 22.2% | 100.0% |
| American Bulldog | 24 | 66.7% | 91.7% |
| American Pit Bull Terrier | 28 | 67.9% | 92.9% |
| Australian Shepherd | 17 | 76.5% | 100.0% |
| Basset Hound | 26 | 73.1% | 88.5% |
| Beagle | 26 | 84.6% | 100.0% |
| Bengal | 29 | 89.7% | 93.1% |
| Bernese Mountain Dog | 16 | 93.8% | 100.0% |
| Bichon Frise | 10 | 60.0% | 90.0% |
| Birman | 25 | 64.0% | 96.0% |
| Bombay | 18 | 100.0% | 100.0% |
| Border Collie | 26 | 65.4% | 88.5% |
| Boxer | 28 | 85.7% | 92.9% |
| British Shorthair | 28 | 75.0% | 96.4% |
| Bulldog | 22 | 77.3% | 100.0% |
| Burmese | 15 | 40.0% | 73.3% |
| Cavalier King Charles Spaniel | 15 | 86.7% | 93.3% |
| Chihuahua | 29 | 86.2% | 96.5% |
| Chow Chow | 10 | 70.0% | 100.0% |
| Dachshund | 28 | 67.9% | 92.9% |
| Devon Rex | 8 | 100.0% | 100.0% |
| Dobermann | 11 | 63.6% | 81.8% |
| Domestic Cat | 30 | 66.7% | 96.7% |
| Egyptian Mau | 22 | 63.6% | 90.9% |
| English Cocker Spaniel | 26 | 69.2% | 88.5% |
| English Setter | 24 | 87.5% | 100.0% |
| French Bulldog | 17 | 82.3% | 94.1% |
| German Shepherd | 30 | 76.7% | 93.3% |
| German Shorthaired Pointer | 24 | 95.8% | 95.8% |
| Golden Retriever | 30 | 76.7% | 93.3% |
| Great Dane | 19 | 63.2% | 79.0% |
| Great Pyrenees | 23 | 82.6% | 100.0% |
| Havanese | 22 | 63.6% | 95.5% |
| Jack Russell Terrier | 26 | 65.4% | 88.5% |
| Japanese Chin | 16 | 75.0% | 100.0% |
| Keeshond | 15 | 100.0% | 100.0% |
| Labrador Retriever | 30 | 76.7% | 93.3% |
| Leonberger | 18 | 100.0% | 100.0% |
| Maine Coon | 26 | 76.9% | 84.6% |
| Maltese | 9 | 77.8% | 77.8% |
| Miniature Pinscher | 18 | 88.9% | 94.4% |
| Miniature Schnauzer | 15 | 66.7% | 93.3% |
| Newfoundland | 17 | 94.1% | 100.0% |
| Norwegian Forest Cat | 26 | 61.5% | 88.5% |
| Oriental Shorthair | 23 | 82.6% | 100.0% |
| Pembroke Welsh Corgi | 9 | 77.8% | 100.0% |
| Persian | 23 | 78.3% | 87.0% |
| Pomeranian | 16 | 93.8% | 93.8% |
| Poodle | 20 | 80.0% | 90.0% |
| Pug | 20 | 100.0% | 100.0% |
| Ragdoll | 27 | 70.4% | 100.0% |
| Rottweiler | 15 | 80.0% | 93.3% |
| Russian Blue | 29 | 96.5% | 100.0% |
| Saint Bernard | 20 | 85.0% | 90.0% |
| Samoyed | 18 | 100.0% | 100.0% |
| Scottish Fold | 22 | 77.3% | 95.5% |
| Scottish Terrier | 16 | 87.5% | 93.8% |
| Shiba Inu | 18 | 88.9% | 94.4% |
| Shih Tzu | 15 | 46.7% | 93.3% |
| Siamese | 26 | 73.1% | 92.3% |
| Siberian | 15 | 26.7% | 73.3% |
| Siberian Husky | 25 | 92.0% | 100.0% |
| Soft-coated Wheaten Terrier | 18 | 88.9% | 100.0% |
| Sphynx | 10 | 90.0% | 100.0% |
| Staffordshire Bull Terrier | 18 | 55.6% | 94.4% |
| Turkish Angora | 9 | 44.4% | 66.7% |
| Yorkshire Terrier | 15 | 100.0% | 100.0% |

**Most confused pairs**

| Breed A | Breed B | Errors | A called B | B called A | Test images of A and B |
| --- | --- | --- | --- | --- | --- |
| Birman | Ragdoll | 12 | 6 | 6 | 52 |
| Alaskan Malamute | Siberian Husky | 9 | 7 | 2 | 34 |
| Havanese | Shih Tzu | 9 | 3 | 6 | 37 |
| Maine Coon | Norwegian Forest Cat | 8 | 4 | 4 | 52 |
| Australian Shepherd | Border Collie | 7 | 2 | 5 | 43 |
| Basset Hound | Beagle | 6 | 3 | 3 | 52 |
| English Cocker Spaniel | English Setter | 6 | 4 | 2 | 50 |
| Golden Retriever | Great Pyrenees | 6 | 4 | 2 | 53 |
| Norwegian Forest Cat | Siberian | 6 | 1 | 5 | 41 |
| American Bulldog | Staffordshire Bull Terrier | 5 | 2 | 3 | 42 |
| American Pit Bull Terrier | Staffordshire Bull Terrier | 5 | 1 | 4 | 46 |
| Bengal | Egyptian Mau | 5 | 2 | 3 | 51 |
| British Shorthair | Scottish Fold | 5 | 4 | 1 | 50 |
| Domestic Cat | Norwegian Forest Cat | 5 | 2 | 3 | 56 |
| American Bulldog | American Pit Bull Terrier | 4 | 1 | 3 | 52 |
| Domestic Cat | Scottish Fold | 4 | 2 | 2 | 52 |
| Havanese | Maltese | 4 | 2 | 2 | 31 |
| Oriental Shorthair | Siamese | 4 | 0 | 4 | 49 |
| American Bulldog | Boxer | 3 | 1 | 2 | 52 |
| American Pit Bull Terrier | Great Dane | 3 | 2 | 1 | 47 |

## Calibration and proposed thresholds

**Calibration on the test split**

| Top-1 probability | Images | Share of images | Top-1 correct |
| --- | --- | --- | --- |
| 0.00–0.20 | 1 | 0.1% | 0.0% |
| 0.20–0.30 | 16 | 1.1% | 31.2% |
| 0.30–0.40 | 84 | 6.0% | 32.1% |
| 0.40–0.50 | 113 | 8.1% | 42.5% |
| 0.50–0.60 | 129 | 9.2% | 51.9% |
| 0.60–0.70 | 135 | 9.6% | 70.4% |
| 0.70–0.80 | 147 | 10.5% | 70.8% |
| 0.80–0.90 | 182 | 13.0% | 89.6% |
| 0.90–0.95 | 155 | 11.1% | 92.9% |
| 0.95–1.00 | 439 | 31.3% | 98.0% |

**Precision above a top-1 probability threshold**

| Threshold | Validation coverage | Validation precision | Test coverage | Test precision | Test images |
| --- | --- | --- | --- | --- | --- |
| 0.30 | 98.1% | 76.5% | 98.8% | 77.9% | 1384 |
| 0.35 | 96.3% | 77.3% | 96.0% | 79.6% | 1345 |
| 0.40 | 93.8% | 78.8% | 92.8% | 80.8% | 1300 |
| 0.45 | 90.1% | 80.3% | 88.9% | 82.3% | 1246 |
| 0.50 | 85.5% | 81.8% | 84.7% | 84.5% | 1187 |
| 0.55 | 79.3% | 84.4% | 80.0% | 86.7% | 1121 |
| 0.60 | 75.5% | 86.3% | 75.5% | 88.5% | 1058 |
| 0.65 | 71.0% | 88.3% | 70.1% | 89.9% | 982 |
| 0.70 | 66.0% | 90.9% | 65.9% | 91.1% | 923 |
| 0.75 | 61.5% | 92.1% | 60.5% | 92.9% | 847 |
| 0.80 | 57.0% | 93.3% | 55.4% | 95.0% | 776 |
| 0.85 | 51.1% | 94.6% | 50.5% | 95.6% | 707 |
| 0.90 | 43.3% | 95.9% | 42.4% | 96.6% | 594 |
| 0.95 | 31.7% | 98.2% | 31.3% | 98.0% | 439 |

**Precision above a threshold, by image source (test split)**

| Threshold | Oxford coverage | Oxford precision | Commons coverage | Commons precision |
| --- | --- | --- | --- | --- |
| 0.30 | 99.3% | 86.0% | 98.3% | 70.0% |
| 0.35 | 98.1% | 86.7% | 94.0% | 72.5% |
| 0.40 | 96.1% | 87.6% | 89.6% | 73.8% |
| 0.45 | 93.5% | 88.7% | 84.5% | 75.4% |
| 0.50 | 91.0% | 90.1% | 78.6% | 78.2% |
| 0.55 | 87.5% | 91.4% | 72.8% | 81.3% |
| 0.60 | 84.5% | 92.1% | 66.8% | 84.0% |
| 0.65 | 79.4% | 93.8% | 61.1% | 85.1% |
| 0.70 | 75.9% | 94.5% | 56.2% | 86.8% |
| 0.75 | 70.1% | 95.9% | 51.1% | 89.0% |
| 0.80 | 65.6% | 96.2% | 45.5% | 93.2% |
| 0.85 | 61.1% | 96.9% | 40.2% | 93.7% |
| 0.90 | 54.0% | 97.9% | 31.2% | 94.6% |
| 0.95 | 42.2% | 99.0% | 20.8% | 96.0% |

**How often a second or third candidate is the true breed**

| Candidate probability | Test candidates | Test: is the true breed | Validation candidates | Validation: is the true breed |
| --- | --- | --- | --- | --- |
| 0.00–0.02 | 1082 | 0.7% | 1108 | 0.9% |
| 0.02–0.05 | 405 | 2.5% | 435 | 3.9% |
| 0.05–0.10 | 438 | 5.9% | 393 | 6.6% |
| 0.10–0.15 | 244 | 11.9% | 266 | 13.9% |
| 0.15–0.20 | 211 | 15.2% | 211 | 20.8% |
| 0.20–0.30 | 263 | 24.3% | 252 | 20.6% |
| 0.30–0.50 | 159 | 37.7% | 159 | 34.0% |
| 0.50–1.00 | 0 | n/a | 0 | n/a |

### Proposed thresholds

All thresholds apply to species-gated probabilities. They were picked from the validation columns and then read off the test columns.

| Threshold | Value | App behaviour |
| --- | --- | --- |
| `strong` | 0.8 | Top-1 probability at or above this: "Strong match". |
| `possible` | 0.15 | A listed breed at or above this (and below `strong`): "Possible". |
| `listFloor` | 0.05 | A listed breed from this up to `possible`: "Unlikely". Below this it is not listed. |
| `mixedBelow` | 0.5 | Top-1 probability below this: "Probably a mixed breed" (no single breed stands out). |

- **Strong match at 0.8.** On the test split, 776 of 1,401 photos (55.4%) reach it and the top breed is right for 95.0% of them (validation: 93.3% on 57.0%). It is the lowest threshold on the 0.05 grid at which precision is at least 90% on validation, on test and on the Commons half of the test split alone (93.2%; Oxford half 96.2%). At 0.75 the whole test split still shows 92.9%, but the Commons half falls to 89.0%. The calibration table shows why not to go lower: photos with a top probability between 0.7 and 0.8 are right only about 71% of the time.
- **Possible at 0.15, list floor at 0.05.** A second or third candidate with probability 0.15 to 0.2 is the true breed 15.2% of the time, 0.2 to 0.3 24.3%, and 0.3 to 0.5 37.7%: worth calling "Possible". From 0.05 to 0.15 it is right about 6% to 12% of the time: "Unlikely" is fair. Below 0.05 it is right less than 3% of the time and should not be shown. Show at most three breeds.
- **A top breed below `strong`** is labelled by the same rule, so it reads "Possible". In that band (0.5 to 0.8) the top breed was right for 64.7% of test photos and the true breed was among the top three for 90.5%.
- **Probably a mixed breed below 0.5.** Below 0.5 the top breed was right for only 80 of 214 test photos (37.4%), so naming one breed would be wrong more often than right even for animals of a known breed. 39.1% of the held-out mixed-breed dogs fall below 0.5, against 13.4% of test dogs and 19.4% of test cats of known breeds. The app can still list the candidates under this outcome; the true breed was in the top three for 81.2% of the known-breed test photos that landed here. For a cat the honest wording is that no pedigree breed stands out.
- **Not enough to go on** is for photos that fail before or around the classifier: no animal, more than one animal, a crop that is too small, or a failed photo check (see "Unclear photos"). The info file's schema has no separate probability cut for this. If one is wanted, a top-1 probability below 0.3 is very flat: it happened for 1.2% of test photos and 7.2% of mixed-breed dogs, and the top breed was right for 29.4% of those test photos. It is recorded as `measured.extraSuggestions.flatBelow`.

The next table applies `strong`, `mixedBelow` and the optional 0.3 cut to each set. "Possible" here means a top probability from 0.5 up to 0.8.

**Outcomes with the proposed thresholds**

| Set | Outcome | Images | Share | Top-1 correct | True breed in top 3 |
| --- | --- | --- | --- | --- | --- |
| Test, all | Strong match | 776 | 55.4% | 95.0% | 99.1% |
| Test, all | Possible | 411 | 29.3% | 64.7% | 90.5% |
| Test, all | No single breed stands out | 197 | 14.1% | 38.1% | 81.2% |
| Test, all | Very flat probabilities | 17 | 1.2% | 29.4% | 64.7% |
| Test, cats | Strong match | 211 | 48.1% | 94.8% | 98.6% |
| Test, cats | Possible | 143 | 32.6% | 68.5% | 91.6% |
| Test, cats | No single breed stands out | 75 | 17.1% | 36.0% | 80.0% |
| Test, cats | Very flat probabilities | 10 | 2.3% | 20.0% | 70.0% |
| Test, dogs | Strong match | 565 | 58.7% | 95.0% | 99.3% |
| Test, dogs | Possible | 268 | 27.9% | 62.7% | 89.9% |
| Test, dogs | No single breed stands out | 122 | 12.7% | 39.3% | 82.0% |
| Test, dogs | Very flat probabilities | 7 | 0.7% | 42.9% | 57.1% |
| Validation, all | Strong match | 805 | 57.0% | 93.3% | 97.9% |
| Validation, all | Possible | 402 | 28.5% | 58.7% | 90.5% |
| Validation, all | No single breed stands out | 178 | 12.6% | 40.5% | 77.0% |
| Validation, all | Very flat probabilities | 27 | 1.9% | 18.5% | 55.6% |
| Held-out mixed-breed dogs | Strong match | 106 | 24.0% | n/a | n/a |
| Held-out mixed-breed dogs | Possible | 163 | 36.9% | n/a | n/a |
| Held-out mixed-breed dogs | No single breed stands out | 141 | 31.9% | n/a | n/a |
| Held-out mixed-breed dogs | Very flat probabilities | 32 | 7.2% | n/a | n/a |

## Mixed-breed dogs

The held-out set has 442 photographs from Commons mixed-breed and mongrel categories ("Mixed-breed dogs", "Mixed-breed puppies", "Askal" and two of its subcategories, "Vira-lata caramelo", "Potcake dog"). None was used for training, validation or choosing thresholds. The model has no mixed-breed class, so the question is how confident it is when no answer is right.

**Top-1 probability: held-out mixed-breed dogs against test dogs**

| Top-1 probability | Mixed-breed dogs | Test dogs of known breeds |
| --- | --- | --- |
| 0.00–0.20 | 0.4% | 0.0% |
| 0.20–0.30 | 6.8% | 0.7% |
| 0.30–0.40 | 14.0% | 5.4% |
| 0.40–0.50 | 17.9% | 7.3% |
| 0.50–0.60 | 14.2% | 9.6% |
| 0.60–0.70 | 11.1% | 8.7% |
| 0.70–0.80 | 11.5% | 9.6% |
| 0.80–0.90 | 9.5% | 12.9% |
| 0.90–0.95 | 5.7% | 11.3% |
| 0.95–1.00 | 8.8% | 34.5% |

| Statistic | Mixed-breed dogs | Test dogs of known breeds |
| --- | --- | --- |
| Images | 442 | 962 |
| Mean | 0.60 | 0.79 |
| Percentile 1 | 0.22 | 0.31 |
| Percentile 2 | 0.23 | 0.33 |
| Percentile 5 | 0.28 | 0.39 |
| Percentile 10 | 0.34 | 0.45 |
| Percentile 25 | 0.42 | 0.62 |
| Percentile 50 | 0.57 | 0.88 |
| Percentile 75 | 0.79 | 0.98 |
| Percentile 90 | 0.93 | 0.99 |
| Share at or above 0.3 | 92.8% | 99.3% |
| Share at or above 0.35 | 86.0% | 97.0% |
| Share at or above 0.4 | 78.7% | 93.9% |
| Share at or above 0.45 | 68.5% | 89.9% |
| Share at or above 0.5 | 60.9% | 86.6% |
| Share at or above 0.55 | 52.3% | 81.8% |
| Share at or above 0.6 | 46.6% | 77.0% |
| Share at or above 0.65 | 40.9% | 72.0% |
| Share at or above 0.7 | 35.5% | 68.3% |
| Share at or above 0.75 | 29.9% | 63.4% |
| Share at or above 0.8 | 24.0% | 58.7% |
| Share at or above 0.85 | 19.7% | 53.8% |
| Share at or above 0.9 | 14.5% | 45.8% |
| Share at or above 0.95 | 8.8% | 34.5% |

**How well top-1 probability separates the two groups**

| Measure | Chance that a random test dog of a known breed scores higher than a random mixed-breed dog |
| --- | --- |
| Top-1 probability | 73.7% |
| Top-1 minus top-2 probability | 71.5% |

**Breeds most often suggested for mixed-breed dogs**

| Suggested breed | Images |
| --- | --- |
| Jack Russell Terrier | 59 |
| Labrador Retriever | 48 |
| German Shepherd | 43 |
| Siberian Husky | 34 |
| Dachshund | 30 |
| American Pit Bull Terrier | 28 |
| Australian Shepherd | 22 |
| Shiba Inu | 18 |
| Golden Retriever | 18 |
| Chihuahua | 16 |

The model is less sure about mixed-breed dogs, but not reliably so. With the proposed thresholds, 24.0% of the mixed-breed dogs would still be shown a "Strong match" for some breed, 36.9% would get "Possible" breeds, and 39.1% would get "Probably a mixed breed" or flatter. A randomly chosen test dog of a known breed has a higher top probability than a randomly chosen mixed-breed dog 73.7% of the time (50% would mean no separation at all). So the probability carries some signal about mixed ancestry and cannot detect it. A strong match on a mixed-breed dog is not always an error in the everyday sense, since the dog may really look like that breed, but the app must not present it as ancestry. This is the main reason the wording should stay "looks most like" even for a strong match, and why the owner's own answer should always win.

## Unclear photos

Three measures were computed for every crop, each on the square crop drawn at 256 × 256 into an 8-bit grey bitmap:

- **Animal box area fraction**: area of the Vision box (before the margin) divided by the image area.
- **Mean luminance**: mean grey level divided by 255.
- **Sharpness**: variance of the 4-neighbour Laplacian (up + down + left + right − 4 × centre) over the interior pixels, in grey levels squared.

The first tables show how these measures are spread over the dataset. Then the whole test split was run again after darkening (every colour channel multiplied by the amount shown, in linear light) and after Gaussian blurring (sigma in pixels of the 360-pixel crop).

**Photo measures across the images used**

| Measure | Images | P1 | P2 | P5 | P10 | P25 | P50 | P75 | P90 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Animal box area fraction | 13899 | 0.027 | 0.040 | 0.073 | 0.118 | 0.215 | 0.356 | 0.528 | 0.677 |
| Mean luminance of the crop | 13899 | 0.197 | 0.232 | 0.280 | 0.322 | 0.388 | 0.457 | 0.523 | 0.590 |
| Sharpness of the crop | 13899 | 44 | 61 | 105 | 161 | 304 | 574 | 1052 | 1834 |

**Darkest classes by crop luminance**

| Class | 5th percentile | Median |
| --- | --- | --- |
| Bombay | 0.20 | 0.35 |
| Great Dane | 0.22 | 0.45 |
| Newfoundland | 0.22 | 0.39 |
| Norwegian Forest Cat | 0.22 | 0.44 |
| Scottish Terrier | 0.22 | 0.41 |
| Oriental Shorthair | 0.23 | 0.44 |
| Egyptian Mau | 0.23 | 0.43 |
| Dachshund | 0.24 | 0.44 |

**Test split after darkening or blurring**

| Change | Amount | Median top-1 probability | Median crop luminance | Median sharpness | Top-1 | Top-3 | Share with top-1 probability at or above 0.8 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| none |  | 0.86 |  |  | 77.3% | 93.7% | 55.4% |
| blurred | 1.00 | 0.76 | 0.459 | 86 | 61.6% | 84.6% | 46.1% |
| blurred | 2.00 | 0.60 | 0.462 | 16 | 41.5% | 68.7% | 28.1% |
| blurred | 3.00 | 0.55 | 0.464 | 6 | 36.0% | 63.0% | 19.7% |
| blurred | 4.00 | 0.49 | 0.466 | 4 | 32.4% | 57.2% | 14.8% |
| blurred | 6.00 | 0.38 | 0.470 | 3 | 23.6% | 44.4% | 6.5% |
| blurred | 8.00 | 0.29 | 0.473 | 2 | 14.2% | 32.4% | 1.8% |
| blurred | 12.00 | 0.21 | 0.479 | 2 | 7.6% | 18.1% | 0.1% |
| darkened | 0.05 | 0.66 | 0.094 | 43 | 59.0% | 82.5% | 34.9% |
| darkened | 0.10 | 0.73 | 0.141 | 82 | 67.0% | 88.1% | 41.6% |
| darkened | 0.15 | 0.76 | 0.177 | 115 | 70.2% | 89.6% | 45.9% |
| darkened | 0.25 | 0.80 | 0.231 | 177 | 73.4% | 91.1% | 50.4% |
| darkened | 0.40 | 0.82 | 0.293 | 261 | 76.2% | 93.1% | 52.0% |
| darkened | 0.60 | 0.85 | 0.357 | 366 | 77.5% | 93.4% | 53.8% |

**Test accuracy by animal box area fraction**

| From | To | Images | Top-1 | Top-3 | Median top-1 probability |
| --- | --- | --- | --- | --- | --- |
| 0.00 | 0.05 | 47 | 70.2% | 100.0% | 0.79 |
| 0.05 | 0.10 | 66 | 81.8% | 90.9% | 0.83 |
| 0.10 | 0.20 | 207 | 80.7% | 94.2% | 0.90 |
| 0.20 | 0.40 | 444 | 78.6% | 93.5% | 0.88 |
| 0.40 | 0.60 | 377 | 76.9% | 93.9% | 0.81 |
| 0.60 | 1.00 | 259 | 73.0% | 92.7% | 0.80 |

**Test accuracy by number of frame edges the animal box touches**

| From | To | Images | Top-1 | Top-3 | Median top-1 probability |
| --- | --- | --- | --- | --- | --- |
| 0 | 1 | 941 | 78.8% | 94.3% | 0.86 |
| 1 | 2 | 258 | 72.5% | 91.1% | 0.84 |
| 2 | 3 | 174 | 77.0% | 94.8% | 0.81 |
| 3 | 4 | 26 | 73.1% | 92.3% | 0.70 |
| 4 | 5 | 2 | 50.0% | 50.0% | 0.66 |

**Test accuracy by sharpness, five equal groups**

| From | To | Images | Top-1 | Top-3 | Median top-1 probability |
| --- | --- | --- | --- | --- | --- |
| 13 | 241 | 280 | 75.4% | 91.4% | 0.83 |
| 241 | 433 | 280 | 79.6% | 93.9% | 0.87 |
| 433 | 698 | 280 | 77.9% | 95.0% | 0.85 |
| 698 | 1152 | 280 | 76.4% | 93.9% | 0.86 |
| 1152 | 8186 | 281 | 77.2% | 94.0% | 0.82 |

**Test accuracy by crop luminance, five equal groups**

| From | To | Images | Top-1 | Top-3 | Median top-1 probability |
| --- | --- | --- | --- | --- | --- |
| 0.05 | 0.37 | 280 | 76.8% | 92.9% | 0.83 |
| 0.37 | 0.43 | 280 | 78.9% | 95.4% | 0.87 |
| 0.43 | 0.48 | 280 | 77.1% | 95.0% | 0.86 |
| 0.48 | 0.54 | 280 | 78.9% | 93.6% | 0.87 |
| 0.54 | 0.87 | 281 | 74.7% | 91.5% | 0.83 |

### Proposed checks

| Check | Threshold | Hint | Basis |
| --- | --- | --- | --- |
| No animal, or more than one | exactly one Vision observation | Not enough to go on; ask for one animal, fully in view | Same rule as the training filter. |
| Animal too small | box area fraction below **0.03**, or crop under 100 pixels a side | Move closer | About 1% of the images used are below 0.03 (1st percentile 0.027), so the model has seen almost nothing smaller. Test photos with a fraction under 0.05 had 70.2% top-1 on 47 images, against 77.3% overall: a weak signal on a small sample. |
| Too dark | crop mean luminance below **0.12** | Find more light | Darkening to a median luminance of 0.141 cut top-1 from 77.3% to 67.0%; at 0.094 it was 59.0%. Only 1% of the images used are below 0.197, and the darkest class (Bombay, a black cat) has a 5th percentile of 0.20, so black animals in ordinary light do not trip the check. |
| Blurred | crop sharpness below **40** | Hold steady | The 1st percentile of the images used is 44, so about 1% of ordinary photos would be flagged. A blur of sigma 2 brings the median sharpness to 16 and top-1 to 41.5%. |

Things the measurements do not support:

- **Mild blur is not caught.** A blur of sigma 1 already cuts top-1 to 61.6%, but its median sharpness (86) is inside the normal range of sharp photos, where low values come from smooth coats and plain backgrounds. Among unaltered test photos the least sharp fifth had 75.4% top-1 against 76.4% to 79.6% for the other fifths. The sharpness check only catches clear blur.
- **Small boxes and dark photos lose accuracy gradually.** There is no cliff in the tables, so the thresholds sit at the edge of what the training data contains.
- **"Show the whole body" has no measured trigger.** Test accuracy did not fall consistently when the animal box touched one, two or three edges of the frame (see the table above; the three-edge group has 26 images). The suggestion is to use that hint for photos where Vision finds no animal, and not to add an edge rule.
- The darkening and blurring were done by software on good photos. Real dim photos also have noise and motion blur.

## Breed catalogue

`Breeds.json` was built from Wikidata on 2026-12-27 by `build_breed_catalogue.py`.

- **Selection.** Every item that is an instance of dog breed (Q39367) or cat breed (Q43577), or of a subclass of either: 1,304 items. An item is kept when it has an English label and a Chinese label, taken from `zh-hans`, else `zh-cn`, else `zh`.
- **Result.** 321 dog and 79 cat entries. The dog count is a little above the 150 to 300 expected.
- **Simplified Chinese.** Many `zh` labels, and some `zh-hans` ones, are written in Traditional characters. Every chosen label was passed through the system's Traditional-to-Simplified transform (ICU `Hant-Hans`, in `SimplifyChinese.swift`). This changes characters only, not wording.
- **Cleaning.** Dropped: items with no English label or no Chinese label; breeds in English Wikipedia's "Extinct dog breeds" and "Extinct cat breeds" categories or described as extinct or mythical; items typed as a dog type instead of a breed; items with fewer than five sitelinks; and a short hand-written list in `catalogue_rules.json` (dingo and New Guinea singing dog, the basset and collie groups, pariah dog and African village dog, the Welsh Corgi umbrella item, Bone-mouth, miniature dachshund, Tong gau and Medelyan). Two more were dropped because their Chinese label duplicated a better-known breed's: Tervuren (same label as Belgian Shepherd) and Sapsali (same label as Pekingese). King Charles Spaniel uses its `zh-cn` label because its first label equals the Cavalier's. The full list with reasons is in `.data/wikidata/report.json`.
- **Classifier classes.** All 69 model classes map to an entry, and so do the seven dropped classes. Three needed special handling:
  - **Leonberger (Q38487)** has no Chinese label of any kind on Wikidata. Its name, 莱昂贝格犬, was written by hand from the usual Chinese name of the town of Leonberg. It is the only name in the file that does not come from Wikidata and it has not been checked against a kennel-club list.
  - **Pomeranian (Q39579)** and **Tugou, the Chinese rural dog (Q10872404)** are not typed as dog breeds on Wikidata and were added by id.
  - **No synthetic ids were needed.** The non-pedigree "Domestic Cat" class maps to Wikidata's *moggy* (Q126478118, 杂种猫) and mixed-breed dogs to *mongrel* (Q38945, 混种狗). Wikidata's *domestic short-haired cat* (Q12648) and *domestic long-haired cat* (Q42549) are also in the catalogue as ordinary entries. The app may want friendlier display names for these.
- **Name quality.** The Chinese names are whatever Wikidata holds. Several are Taiwanese, Hong Kong or dated terms where a mainland owner would expect another, for example 贵妇犬 for Poodle, 狮子狗 for Pekingese, 米格鲁猎兔犬 for Beagle and 曼切堪猫 for Munchkin, and some labels use the rare character 㹴 for "terrier". One or two are plainly wrong on Wikidata (Belgian Shepherd carries the Tervuren's name). A review of at least the 69 classifier breeds by a native speaker is recommended; fixes belong on Wikidata or in an override list.
- **Lifespan.** `medianLifespanYears` comes from Supplementary Table 3 of McMillan et al. 2024, downloaded from the publisher's supplement host (`static-content.springer.com`). The table gives the Kaplan-Meier median survival for 155 breeds from UK records; 153 were matched to Wikidata items by name (Collie, Foxhound were left unmatched because the names are ambiguous) and 142 of those are in the catalogue. The paper's crossbreed median is 12.0 years; it is not attached to any entry. The licence statement (CC BY 4.0) was read in the article's full text at Europe PMC (PMC10834484). The article page on nature.com answered HTTP 503 to every request, so the licence was not read on that page itself.
- **Size class is not included.** The paper's per-breed body-size classes are in its Supplementary Table 5, and the publisher's host answered HTTP 503 for that file on every attempt, as did the Europe PMC supplement bundle. The values were not taken from anywhere else.

## Limits

- **A photo cannot settle a breed, least of all for a mixed-breed animal.** People who work with dogs do badly at this too. In Voith et al. 2013, more than 900 people in dog-related professions watched video clips of 20 dogs of unknown parentage; for 14 of the 20 dogs, fewer than half of them named a breed that DNA analysis found ([abstract](http://article.sapub.org/10.5923.j.sociology.20130302.02.html)). In Gunter et al. 2018, DNA testing of 919 shelter dogs found that 4.9% were purebred; staff at one of the two shelters matched at least one breed in a dog's genetic heritage for 67.7% of the dogs tested, and agreement fell to 10.4% when they were asked for more than one breed ([PLOS ONE 13(8): e0202633](https://journals.plos.org/plosone/article?id=10.1371/journal.pone.0202633)). The model learned from photographs labelled by the people who uploaded them, so it can be no better than that kind of labelling. The app should keep saying "looks most like", keep the suggestion editable and never use a photo-suggested breed alone for health thresholds.
- **The model always answers with one of its classes.** A breed it was not trained on comes out as the nearest-looking breed it knows, sometimes with a high probability. The held-out mixed-breed measurement above shows how often that happens for dogs outside the classes.
- **The labels are not verified.** Oxford-IIIT Pet labels come from the dataset authors; Commons labels are the categories that uploaders and editors chose. Nobody checked pedigrees. Some photographs in a breed category will show crosses or look-alikes.
- **The test split comes from the same sources as the training data.** It measures how well the model does on more Oxford-IIIT Pet and Commons photographs. Phone photos taken indoors, at odd angles or of puppies and kittens may do worse. Commons photographs lean towards adult, well-groomed, well-lit animals, many of them at shows.
- **Per-class figures rest on small samples.** Most classes have 15 to 30 test images, so one image moves a class's accuracy by three to seven percentage points. Read the per-class table as a rough ranking, not as precise rates.
- **The mixed-breed set is small and loosely defined.** It holds photographs from Commons mixed-breed and mongrel categories, most of them from a few countries. A dog in those categories may still look almost exactly like one breed.
- **Detection comes first and it misses animals.** Vision found exactly one animal of the right species in only part of the downloaded photographs (see the detection table). Hairless cats, heavily groomed dogs and animals shown very small or partly hidden were missed more often. In the app these photos end as "Not enough to go on", whatever the classifier could have done.
- **Darkening and blurring were simulated.** The unclear-photo figures come from test crops that were darkened or blurred by software. Real low-light photos also carry noise and motion blur, which were not measured.
- **Cats outside the listed pedigree breeds.** Most pet cats are not pedigree cats. The "Domestic Cat" class stands for them, but a non-pedigree cat that resembles a breed will often be given that breed.
- **Chinese names are Wikidata labels.** They were converted to Simplified characters by script, not reviewed by a native speaker, and several are regional or dated terms.

## Where each figure comes from

All paths are under `Tools/BreedModel/`. Files in `.data/` are not in the repository; the README explains how to regenerate them.

| Figures | Rendered from | Produced by |
| --- | --- | --- |
| Images per class, dropped classes, detection outcomes, held-out sets | `.data/split/summary.json` | `CropAnimals`, `prepare_splits.py` |
| Candidate models | `.data/models/final/*.validation.jsonl`, `*.training.json` | `TrainBreedModel`, `EvaluateBreedModel`, `compare_models.py` |
| Accuracy, confusion, calibration, thresholds, candidates, mixed-breed, photo measures, outcomes | `.data/eval/metrics.json`, rendered to `.data/eval/tables.md` | `run_evaluation.sh`, `analyze_predictions.py`, `render_report.py` |
| Model size, input size, class order | `.data/eval/model.json` | `DescribeBreedModel` |
| Catalogue counts and name notes | `.data/wikidata/report.json` | `build_breed_catalogue.py` |
| Lifespan values | `.data/mcmillan/lifespans.json` | `build_lifespans.py` |
| End-to-end check | console output of `run_check.sh` | `CheckBreedModel` |

The tables in this document were pasted from `tables.md` without editing. The evaluation ran the shipped model file through Vision's `CoreMLRequest`, the same route the app will use.

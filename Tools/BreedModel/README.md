# Breed model tools

Scripts that build the image dataset, train the on-device breed classifier and produce the breed catalogue that ship in `Miago/Resources/`. Results, licences and limits are written up in [`docs/breed-model.md`](../../docs/breed-model.md).

Everything downloaded or generated goes into `Tools/BreedModel/.data/`, which is git-ignored. Nothing in `.data/` is ever executed.

## Requirements

- macOS on Apple Silicon with Xcode (Swift, Vision, Core ML and Create ML). The shipped model was built with macOS 27.3, Xcode 27.3 and Swift 6.4.
- Python 3 standard library only. Run it with `-I` so that it never imports code from the data folders.
- Network access to `robots.ox.ac.uk`, `commons.wikimedia.org`, `thumb.wikimedia.org`, `wikidata.org`, `en.wikipedia.org` and `static-content.springer.com`. Every request uses the User-Agent `pet-breed-dataset-builder/1.0`. No account or key is needed.

## Files

| File | Purpose |
| --- | --- |
| `classes.json` | Every candidate class: id, species, Wikidata id, Oxford-IIIT Pet name and Commons categories, plus harvest limits and category exclusions. |
| `catalogue_rules.json` | Rules for the breed catalogue: exclusions, the one manual Chinese name, lifespan name aliases. |
| `thresholds.json` | The proposed confidence thresholds and unclear-photo checks. Written by hand after reading the measurements. |
| `download_oxford_pet.py` | Downloads and unpacks Oxford-IIIT Pet. |
| `harvest_commons.py` | Walks the Commons categories, keeps files with an allowed licence and downloads standard-size thumbnails with their metadata. |
| `Sources/CropAnimals.swift` | Runs Vision animal detection, keeps images with exactly one animal of the expected species and writes the square crop. |
| `prepare_splits.py` | Removes near-duplicates, caps and drops classes, makes the train, validation and test split and writes `ATTRIBUTION.csv`. |
| `Sources/TrainBreedModel.swift` | Trains a Create ML image classifier on the split. |
| `Sources/EvaluateBreedModel.swift` | Runs a model over a split through Vision and writes every probability. Can darken or blur the images first. |
| `compare_models.py` | Prints validation accuracy and log loss for several prediction files, for choosing between candidate models. |
| `analyze_predictions.py` | Turns the predictions into accuracy, confusion, calibration and outcome tables. |
| `render_report.py` | Renders the measured tables as Markdown for `docs/breed-model.md`. |
| `build_breed_catalogue.py`, `build_lifespans.py`, `Sources/SimplifyChinese.swift` | Build `Breeds.json` from Wikidata and the lifespan table. |
| `build_classifier_info.py` | Writes `BreedClassifierInfo.json`. |
| `Sources/CheckBreedModel.swift`, `select_check_images.py`, `run_check.sh` | Load the shipped model and run the app's detection, crop and classification steps on original test photos. |
| `Sources/DescribeBreedModel.swift` | Prints a model's class order, input size, metadata and file size as JSON. |
| `Sources/ImageSupport.swift`, `Sources/SplitSupport.swift` | Shared code: the crop geometry, the photo measures and split loading. |
| `run_evaluation.sh`, `build_tools.sh` | Run the evaluation set and build the Swift tools. |
| `ATTRIBUTION.csv` | One row per Wikimedia Commons image used. |

## Rebuild step by step

Run everything from `Tools/BreedModel`.

1. Build the Swift tools into `.data/bin`.

   ```sh
   sh build_tools.sh
   ```

2. Download Oxford-IIIT Pet (about 800 MB).

   ```sh
   python3 -I download_oxford_pet.py --data .data
   ```

3. Harvest Wikimedia Commons. This takes a few hours because it is deliberately slow: four downloads at a time, a pause after each request and a wait whenever the server answers HTTP 429. It can be stopped and restarted; finished classes are skipped.

   ```sh
   python3 -I harvest_commons.py --config classes.json --data .data
   ```

4. Detect and crop. Each class is processed once; pass `--force` to redo all of them.

   ```sh
   .data/bin/CropAnimals classes.json .data
   ```

5. Remove near-duplicates, split and write the attribution file.

   ```sh
   python3 -I prepare_splits.py --config classes.json --data .data --attribution ATTRIBUTION.csv
   ```

6. Train. The arguments are the class config, the split, the crop folder, the species subset (`all`, `cat` or `dog`), the scenePrint revision, the augmentation list (`none` or a comma-separated list of `flip`, `crop`, `rotation`, `exposure`, `blur`, `noise`), the iteration limit, the version string and the output path.

   ```sh
   mkdir -p .data/models
   .data/bin/TrainBreedModel classes.json .data/split/split.json .data/crops all 2 none 25 1.0.0 .data/models/BreedClassifier.mlmodel mlp:256
   ```

   The last argument is the classifier head: `logistic` (the default) or `mlp:` followed by hidden layer sizes. Training runs inside a Create ML session stored next to the output file. If the run stops with "training stopped before finishing", run the same command again and it resumes; the session folder is deleted once the model is written. Delete a leftover `.session` folder by hand before training on changed data.

   To compare candidates, train each one to its own file, run `EvaluateBreedModel` on the validation split for each, and pass the prediction files to `compare_models.py`:

   ```sh
   .data/bin/EvaluateBreedModel .data/models/candidate.mlmodel .data/split/split.json .data/crops validation .data/models/candidate.validation.jsonl
   python3 -I compare_models.py --classes classes.json .data/models/*.validation.jsonl
   ```

7. Evaluate on the validation split, the test split and the held-out mixed-breed dogs, then on darkened and blurred copies of the test split.

   ```sh
   sh run_evaluation.sh .data/models/BreedClassifier.mlmodel .data/eval
   ```

8. Analyse, then render the tables.

   ```sh
   python3 -I analyze_predictions.py --classes classes.json --validation .data/eval/validation.jsonl --test .data/eval/test.jsonl --mixed .data/eval/mixed.jsonl --quality .data/split/quality.json --degraded .data/eval/degraded --thresholds thresholds.json --output .data/eval/metrics.json
   python3 -I render_report.py --classes classes.json --summary .data/split/summary.json --metrics .data/eval/metrics.json --output .data/eval/tables.md
   ```

   If the measurements moved, revise `thresholds.json` and the text of `docs/breed-model.md`, then run this step again.

9. Build the breed catalogue. The Wikidata answers are cached in `.data/wikidata/cache.json`; delete that file to fetch them again.

   ```sh
   mkdir -p .data/wikidata .data/mcmillan
   curl -sS -L -A 'pet-breed-dataset-builder/1.0' -o .data/mcmillan/table_s3.docx 'https://static-content.springer.com/esm/art%3A10.1038%2Fs41598-023-50458-w/MediaObjects/41598_2023_50458_MOESM8_ESM.docx'
   python3 -I build_breed_catalogue.py --classes classes.json --rules catalogue_rules.json --simplify-tool .data/bin/SimplifyChinese --cache .data/wikidata/cache.json --output .data/wikidata/Breeds.draft.json --report .data/wikidata/report.json
   python3 -I build_lifespans.py --table .data/mcmillan/table_s3.docx --cache .data/wikidata/cache.json --rules catalogue_rules.json --output .data/mcmillan/lifespans.json
   python3 -I build_breed_catalogue.py --classes classes.json --rules catalogue_rules.json --simplify-tool .data/bin/SimplifyChinese --cache .data/wikidata/cache.json --lifespans .data/mcmillan/lifespans.json --output ../../Miago/Resources/Breeds.json --report .data/wikidata/report.json
   ```

10. Copy the model into the app resources and write its info file.

    ```sh
    cp .data/models/BreedClassifier.mlmodel ../../Miago/Resources/BreedClassifier.mlmodel
    .data/bin/DescribeBreedModel ../../Miago/Resources/BreedClassifier.mlmodel > .data/eval/model.json
    python3 -I build_classifier_info.py --classes classes.json --model .data/eval/model.json --metrics .data/eval/metrics.json --thresholds thresholds.json --breeds ../../Miago/Resources/Breeds.json --summary .data/split/summary.json --output ../../Miago/Resources/BreedClassifierInfo.json
    ```

11. Check the shipped model on original, uncropped test photos. The script prints which photos it picked and the result for each.

    ```sh
    sh run_check.sh
    ```

## Notes

- The shipped model was built from a harvest that was stopped early, so a full harvest today collects more images than it used: more Commons photographs for 13 of the Oxford breeds and, through the 330 px fallback, some narrower files for the thin classes. Expect a somewhat different class list and different numbers.
- The split is deterministic for a given set of crops (fixed seed in `prepare_splits.py`). Commons changes over time, so a fresh harvest gives a different dataset and slightly different numbers.
- Commons photos that share an author and a file-name stem are kept in the same split, so a photo series of one animal cannot sit in both training and test.
- `Package.swift` is not used; the tools are single files compiled with `swiftc` by `build_tools.sh`.

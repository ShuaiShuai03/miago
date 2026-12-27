set -eu
here="$(cd "$(dirname "$0")" && pwd)"
resources="$here/../../Miago/Resources"
python3 -I "$here/select_check_images.py" --config "$here/classes.json" --data "$here/.data" --count 10 > "$here/.data/check_images.txt"
tr '\n' '\0' < "$here/.data/check_images.txt" | xargs -0 "$here/.data/bin/CheckBreedModel" "$resources/BreedClassifier.mlmodel" "$resources/BreedClassifierInfo.json"

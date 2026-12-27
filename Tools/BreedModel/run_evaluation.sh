set -eu
here="$(cd "$(dirname "$0")" && pwd)"
model="$1"
output="$2"
evaluate="$here/.data/bin/EvaluateBreedModel"
split="$here/.data/split/split.json"
crops="$here/.data/crops"
mkdir -p "$output/degraded"
"$evaluate" "$model" "$split" "$crops" validation "$output/validation.jsonl"
"$evaluate" "$model" "$split" "$crops" test "$output/test.jsonl"
"$evaluate" "$model" "$split" "$crops" heldOut:mixed-breed-dog "$output/mixed.jsonl"
for brightness in 0.6 0.4 0.25 0.15 0.1 0.05; do
  "$evaluate" "$model" "$split" "$crops" test "$output/degraded/brightness-$brightness.jsonl" "$brightness" 0
done
for blur in 1 2 3 4 6 8 12; do
  "$evaluate" "$model" "$split" "$crops" test "$output/degraded/blur-$blur.jsonl" 1 "$blur"
done

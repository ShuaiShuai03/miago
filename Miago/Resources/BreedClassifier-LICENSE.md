# Breed classifier licence and attribution

`BreedClassifier.mlmodel` and `BreedClassifierInfo.json` are released under the [Creative Commons Attribution-ShareAlike 4.0 International licence](https://creativecommons.org/licenses/by-sa/4.0/) (CC BY-SA 4.0).

You may copy, share and adapt the model, including commercially, as long as you give credit as set out below, link to the licence, say if you changed anything, and release any adapted model under the same licence.

## Attribution

The model was trained on photographs from two sources.

1. **The Oxford-IIIT Pet Dataset** by Omkar M. Parkhi, Andrea Vedaldi, Andrew Zisserman and C. V. Jawahar ("Cats and Dogs", IEEE Conference on Computer Vision and Pattern Recognition, 2012), <https://www.robots.ox.ac.uk/~vgg/data/pets/>, licensed under CC BY-SA 4.0.
2. **Wikimedia Commons contributors.** Every Commons photograph used is listed with its title, author as stated on its file page, licence and link in [`Tools/BreedModel/ATTRIBUTION.csv`](../../Tools/BreedModel/ATTRIBUTION.csv). Those files are in the public domain or under CC0, CC BY (versions 1.0 to 4.0) or CC BY-SA (versions 2.0 to 4.0) licences, including national versions. Files under any other licence were not used. The list also marks the held-out photographs that were used only to evaluate the model.

Changes made: each photograph was cropped to the single animal that Apple's Vision framework detected in it, scaled down, and used to train the weights of a classifier. The photographs themselves are not in the model file and are not shipped with the app.

The model file holds only the classifier that sits on top of Apple's Vision image feature extractor. The feature extractor is part of the operating system and is not covered by this licence.

## Suggested credit line

> Breed suggestions use a model trained on the Oxford-IIIT Pet Dataset (Parkhi, Vedaldi, Zisserman and Jawahar, 2012) and on photographs by Wikimedia Commons contributors. The model is licensed under CC BY-SA 4.0.

## Not legal advice

This is a working reading of the licences, not legal advice. It treats the trained model as an adaptation of the training photographs. On that reading the share-alike terms of the Oxford-IIIT Pet Dataset and of the CC BY-SA photographs apply to the model, which is why it is released under CC BY-SA 4.0; CC BY-SA 2.0, 2.5 and 3.0 allow adaptations to be released under a later version of the same licence. Photographs under CC BY-SA 1.0, which has no such clause, were left out. Whether a trained model is an adaptation of its training images at all is not settled law, and this note does not examine how the licence bears on the rest of the app. Ask a lawyer before relying on it.

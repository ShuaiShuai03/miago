# 04 — Veterinary and breed reference data: sources, values and licensing

Research date: 2026-12-26. Every value below was read on the linked page during this research unless it is marked otherwise. "Reading:" marks an interpretation of licence terms; it is not legal advice. "Inference:" marks a conclusion that no source states directly. "Not found" means the value or term was not read on a primary page during this research.

## Summary and recommendation

**Almost none of the veterinary reference material can be bundled, but almost all of it can be used.** The guidelines the app needs (WSAVA, AAHA, AAFP/ISFM, FEDIAF, ESCCAP, CAPC, TroCCAP, MSD Veterinary Manual) are free to read and all rights reserved. Their formulas, age boundaries, intervals and normal ranges are facts that can be implemented and cited; their charts, tables, wording, questionnaires and illustrations cannot be copied without permission. The first release should therefore carry original wording and original illustrations, show the source and a link beside every result, and bundle only the few sources that are openly licensed.

What to build the first release on:

- **Bundle (open licences):** Wikidata for breed identity (CC0); Salt et al. 2017 and 2022 for puppy and kitten growth centiles (CC BY); McMillan 2024 and Teng 2022 for breed lifespan (CC BY 4.0); Science for Animal Welfare (formerly UFAW) breed-predisposition pages (CC BY-SA 4.0, in a separate share-alike file); Chinese statute and city regulation text.
- **Implement as cited facts:** 9-point body condition scoring and percent overweight (AAHA 2021, FEDIAF 2025); RER = 70 × kg^0.75 with AAHA life-stage factors; the 10% treat limit (AAHA, WSAVA); life stages (AAHA 2019, AAHA/AAFP 2021); vaccination (WSAVA 2024 as the default, local law first for rabies); deworming (ESCCAP 2025, CAPC, TroCCAP); vital signs (MSD tables; sleeping respiratory rate under 30); dental and litter guidance (WSAVA 2026, AAFP/ISFM 2014).
- **Link out only:** every validated pain, cognition and quality-of-life instrument except the Canine Brief Pain Inventory, which may be reproduced unchanged, in English, free of charge.

Breed identification: use Apple Vision on-device to confirm cat or dog and crop the animal, then a cloud multimodal model through our own backend for up to three "looks most like" candidates with an explicit mixed-breed outcome; a domestic provider is needed for mainland China. No public breed image dataset is clean enough to train a shipped classifier. Published studies show that even dog professionals cannot identify the breeds in mixed-breed dogs by sight, so the result must never be presented as fact or used alone to set health thresholds.

The main licensing traps:

- **WSAVA body condition charts need an approved request**, must be used whole and unmodified, and cannot be translated without approval.
- **FEDIAF forbids commercial use** of its guidelines without written permission; AAHA, ESCCAP, CAPC and the MSD manual forbid reproduction.
- **Breed registries (AKC, Royal Kennel Club, CFA, GCCF) forbid reproduction and scraping**, and the Kaggle "AKC" datasets are scraped copies. TheDogAPI and TheCatAPI now forbid redistribution and AI training.
- **Pain and quality-of-life tools are licensed instruments.** LOAD may not be published at all; the Glasgow scales need a commercial licence; the Feline Grimace Scale is all rights reserved.
- **"Open access" is not always commercial-friendly:** the cat life tables (Teng 2024) and the ACVIM MMVD consensus are CC BY-NC.
- **Stanford Dogs, Tsinghua Dogs and Apple's MobileCLIP are research-only**, whatever licence tag a derived Hugging Face model carries.

The most important gaps: no Chinese veterinary body's core-vaccine guideline was found; cat breed standards contain no weight ranges; the cat polydipsia threshold rests on weak sources; the AVMA emergency list could not be read at source; and no accuracy figure exists for any model on mixed-breed animals. Section 14 lists everything not found.

How this was produced: primary documents and terms pages were read with web search and page-extraction tools on 2026-12-26. Some publisher sites blocked automated reading (Wiley, SAGE, nature.com, AVMA, image-net.org); where a value came from a search excerpt, a mirror or a secondary copy, the entry says so. Values marked that way should be re-read at source before they are coded.

## 1. Body condition and weight

### 1.1 WSAVA Global Nutrition Toolkit (BCS, MCS, calorie sheets, treat guides)

- **Publisher:** World Small Animal Veterinary Association (WSAVA), Global Nutrition Committee.
- **Index page:** https://wsava.org/global-guidelines/global-nutrition-guidelines/
- **Terms (index page):** "We welcome the reproduction of WSAVA educational resources… please remember that they are our copyright and we ask that you follow our SOP and that you fill in the request form."
- **SOP:** https://wsava.org/wp-content/uploads/2024/05/SOP-for-use-of-the-WSAVA-GNC-Toolkits-and-Guidelines-v4.pdf
  - Requests are approved if tools "are used in their entirety and without changes. No additional logos or translations are allowed without prior approval."
  - "The WSAVA GNC Logo must be kept on all document(s)."
  - "All requests to go the WSAVA GNC Chair(s) for approval or if a 'for-profit' organization, to include the WSAVA Exec Board."
  - Required credit: "Global Nutrition Committee Toolkit provided courtesy of the World Small Animal Veterinary Association".
  - The SOP names separate copyright holders for the BCS charts, MCS charts and BCS video. The dog MCS chart reads "© Copyright Tufts University, 2013. Used with permission".
- **Reading:** needs permission. Charts, illustrations and descriptor wording cannot be bundled or put in a public repository without an approved request, and then only whole and unmodified (so no Chinese translation without separate approval). Safe now: cite and link, and write our own descriptors.
- **Cite:** WSAVA Global Nutrition Committee. Body Condition Score (Dog), 2013; Body Condition Score (Cat), updated 13 Aug 2020.

Recorded values:

- **Dog BCS chart (©2013)**, https://wsava.org/wp-content/uploads/2020/01/Body-Condition-Score-Dog.pdf
  - Bands: "UNDER IDEAL" (1–3), "IDEAL" (4–5), "OVER IDEAL" (6–9).
  - Score 5: "Ribs palpable without excess fat covering. Waist observed behind ribs when viewed from above. Abdomen tucked up when viewed from side."
  - Score 7: "Ribs palpable with difficulty; heavy fat cover. Noticeable fat deposits over lumbar area and base of tail. Waist absent or barely visible. Abdominal tuck may be present."
  - The chart cites Laflamme DP, Canine Pract 1997;22:10-15.
- **Cat BCS chart (2020)**, https://wsava.org/wp-content/uploads/2020/08/Body-Condition-Score-cat-updated-August-2020.pdf
  - Score 5: "Well-proportioned. Ribs felt with slight fat covering. Waist seen behind ribs, but not pronounced."
  - Footnote: "A body condition score of 6/9 may be acceptable in some cats, especially older cats."
  - Cites Laflamme DP, Feline Pract 1997;25:13-18.
- **MCS (dog)**, https://wsava.org/wp-content/uploads/2020/01/Muscle-Condition-Score-Chart-for-Dogs.pdf
  - Four grades: normal, mild loss, moderate loss, severe loss.
  - Assessed "by visualization and palpation of the spine, scapulae, skull, and wings of the ilia".
  - The cat MCS PDF could not be opened.
- **WSAVA Nutritional Assessment Guidelines (JSAP 2011)**, https://wsava.org/wp-content/uploads/2020/01/WSAVA-Nutrition-Assessment-Guidelines-2011-JSAP.pdf
  - "The goal for most pets is a BCS of 4 to 5 of 9."
  - "Disease risk associations with higher BCS in adult animals appear to increase above 6 of 9."
  - Table 1 risk factors include "Snacks, treats, table food > 10% of total calories" and "Body condition score (9 point scale): Any score less than 4 or greater than 5".
- **Calorie sheet, dogs (updated July 2020)**, https://wsava.org/wp-content/uploads/2020/07/Calorie-Needs-for-Healthy-Adult-Dogs-updated-July-2020.pdf
  - "Reference calculations used: 2006 NRC Daily Maintenance Energy Requirement for Dogs. Active Adult: 130 kcal x BWkg0.75 Inactive Adult: 95 kcal x BWkg0.75" (exponents are superscripts in the PDF: BW in kg to the power 0.75).
  - Example rows: 5 kg 280-351; 10 kg 470-590; 20 kg 790-993; 30 kg 1080-1346; 40 kg 1340-1670 kcal/day.
  - "© World Small Animal Veterinary Association (WSAVA) 2013-2020. All rights reserved."
- **Calorie sheet, cats (updated July 2020)**, https://wsava.org/wp-content/uploads/2020/07/Calorie-Needs-for-Healthy-Adult-Cats-updated-July-2020.pdf
  - "Lean Adult: 100 kcal x BWkg0.67 Obese-prone Adult: 130 kcal x BWkg0.4" (powers 0.67 and 0.4).
  - Example rows: 3.0 kg 200-210; 4.0 kg 225-250; 5.0 kg 250-290; 6.0 kg 265-330 kcal/day.
  - Read from a search-engine excerpt of the PDF; the PDF itself was not opened separately. Verify before use.

### 1.2 Laflamme 9-point BCS and percent overweight per point

- **Original papers:** Laflamme DP, Canine Pract 1997;22:10-15 (dogs) and Feline Pract 1997;25:13-18 (cats). Not available online; not read. Citations taken from the WSAVA charts.
- **AAHA 2021, Screening Evaluation / Table 2**, https://www.aaha.org/resources/2021-aaha-nutrition-and-weight-management-guidelines/screening-evaluation
  - Printed PDF p.155: "Every incremental increase in BCS is equivalent to a 5% increase in BF% while each BCS ≥5/9 is equivalent to being 10% overweight". The web page prints ">5/9".
  - Table 2 footnote: "Current BW × (100 – % BF) ÷ 0.8. Lean mass is 80% of ideal weight, assuming 20% BF."
  - AAHA does not split Table 2 by species.

  | BCS /9 | 5-point | % body fat | % overweight |
  |---|---|---|---|
  | 4 | 2.5 | 15–19 | Ideal |
  | 5 | 3 | 20–24 | — |
  | 6 | 3.5 | 25–29 | 10% |
  | 7 | 4 | 30–34 | 20% |
  | 8 | 4.5 | 35–39 | 30% |
  | 9 | 5 | 40–45+ | 40% |
  | >9 | >5 | — | >40% |

- **Purina Institute (undated)**, https://www.purinainstitute.com/centresquare/nutritional-and-clinical-assessment-tools/the-purina-body-condition-system
  - "Each Body Condition Score unit above 5 is associated with a 10 to 15% increase in body weight."
  - Ideal: "Cats = 5; Dogs = 4 to 5".
  - Purina Institute terms: Not found.
- **FEDIAF 2025, Annex 7.1, pp.45–47** (differs from AAHA; both recorded):

  | BCS /9 | Dog body fat | Dog % BW vs BCS 5 | Cat body fat | Cat % BW vs BCS 5 |
  |---|---|---|---|---|
  | 4 | 10–20% | −10–15% | 15–25% | −10–15% |
  | 5 | 15–25% | 0% | 20–30% | 0% |
  | 6 | 20–30% | +10–15% | 25–35% | +10–15% |
  | 7 | 25–35% | +20–30% | 30–40% | +20–30% |
  | 8 | 30–40% | +30–45% | 35–45% | +30–40% |
  | 9 | >40% | >45% | >45% | >40% |

  - FEDIAF p.43: for neutered inactive cats "a BCS of 4/9 may be optimal"; for dogs "The ideal BCS should therefore be between 4/9 and 5/9."
- **Reading:** the numeric relationships are facts and can be coded with citations. Inference: the FEDIAF and AAHA descriptor wording and the Purina and WSAVA drawings are protected expression, so the app should carry original descriptors and original illustrations.

### 1.3 AAHA Nutrition and Weight Management Guidelines (2021) and Weight Management Guidelines (2014)

- **Publisher:** American Animal Hospital Association. J Am Anim Hosp Assoc 2021;57:153–174, DOI 10.5326/JAAHA-MS-7232.
- **URLs:**
  - Landing: https://www.aaha.org/resources/2021-aaha-nutrition-and-weight-management-guidelines/
  - PDF: https://www.aaha.org/wp-content/uploads/globalassets/02-guidelines/2021-nutrition-and-weight-management/resourcepdfs/2021-aaha-nutrition-and-weight-management-guidelines.pdf
  - Box 1: https://www.aaha.org/wp-content/uploads/globalassets/02-guidelines/2021-nutrition-and-weight-management/resourcepdfs/nutritiongl_box1.pdf
- **Newer edition:** none seen in the AAHA resource list as of 2026-12.
- **Terms:**
  - PDF p.153 footer: "© 2022 by American Animal Hospital Association".
  - https://www.aaha.org/resources/what-are-aaha-guidelines : "All AAHA Guidelines are AAHA copyrighted and are the sole opinion of AAHA and its respective Guidelines' taskforces."
  - Terms of Use (https://aaha.org/about-aaha/terms-of-use/) grant no reuse licence. They cover trademarks and a disclaimer: "The information provided on AAHA's website is not a replacement for appropriate medical, financial, legal, or other advice."
  - The BCS/MCS handout reads "©AAHA. Images ©Lauren D. Sawchyn… and AAHA/Sadie Lewandowski".
- **Reading:** cite-only for text, tables as laid out, and images. Formulas and factor values can be implemented with citation. Reproducing a table or figure needs AAHA permission.
- **Cite:** Cline MG, Burns KM, Coe JB, et al. 2021 AAHA Nutrition and Weight Management Guidelines for Dogs and Cats. JAAHA 2021;57:153–174.

Recorded values (Box 1, "Energy Requirement Calculations"):

- "RER = BWkg0.75 × 70" (BW in kg to the power 0.75); "MER = RER × life stage factor".
- Worked example: 10 lb neutered dog, RER = 4.5^0.75 × 70 = 216 kcal/day; MER = 216 × 1.4 = 302 kcal/day.

| Factor | Cat | Dog |
|---|---|---|
| Neutered adults | 1.2–1.4 | 1.4–1.6 |
| Intact adult | 1.4–1.6 | 1.6–1.8 |
| Inactive/obese prone | 1.0 | 1.0–1.2 |
| Weight loss | 0.8 | 1.0 |
| Gestation | 1.6–2.0 | 3.0 (for last 21 days) |
| Lactation | 2.0–6.0 | 3.0 to ≥6.0 |
| Growth | 2.5 | <4 mo: 3.0; ≥4 mo: 2.0 |
| Work | — | Light 1.6–2.0; Moderate 2.0–5.0; Heavy 5.0–11.0 |

- Box 1 note: "Sedentary and/or indoor pets may require less caloric intake than indicated above."
- Weight loss (p.161): base calculations "on ideal weight"; "mean caloric intake for weight loss over a 12 wk period is 63 ± 10.2 kcal/kg0.75 in dogs and 52 ± 4.9 kcal/kg0.711 in cats".
- Extended-assessment trigger (p.157): BCS <4/9 or >5/9, any muscle loss, unexplained weight change.

AAHA 2014 Weight Management Guidelines, https://www.aaha.org/link/a849eef45ffd480bbafaf43a8766cace.aspx (read as ranked excerpts, not the whole PDF):

- "RER in kcal/day = 70 × [ideal BW (kg)]^0.75" and "RER in kcal/day = 30 × [ideal BW (kg)] + 70".
- The second equation "is used for patients weighing 2–25 kg".
- "feeding 80% of ideal-weight RER is effective and well tolerated".
- "Each BCS ≥ 5 (on a 9 point scale)… is equivalent to being 10% overweight"; example: a 45 kg Labrador at BCS 8/9 is 30% overweight, ideal about 32 kg.
- Weekly weight-loss rate targets: Not found (not in the excerpts returned).

### 1.4 FEDIAF Nutritional Guidelines

- **Publisher:** FEDIAF (European Pet Food Industry Federation).
- **Latest edition:** September 2025, 98 pp, https://europeanpetfood.org/wp-content/uploads/2025/09/FEDIAF-Nutritional-Guidelines_2025-ONLINE.pdf. It supersedes the July 2024 edition.
- **Terms** (https://www.fediaf.org/self-regulation/nutritional-guidelines): "this publication and their parts are protected by copyright. They may be duplicated for use in companies, by authorities or for private use. Any commercial use is prohibited and may only be allowed on a written application and after a written permission may have been granted by FEDIAF."
- **Reading:** do not bundle or redistribute the document or its tables without written permission. Citing and linking is fine. Inference: individual equations and values are facts and can be implemented with citation, but a commercial app copying whole tables is squarely within "commercial use".
- **Cite:** FEDIAF. Nutritional Guidelines for Complete and Complementary Pet Food for Cats and Dogs. September 2025.

Recorded values:

- **Table VII-6 (p.54), dog MER by age**, kcal ME/kg BW^0.75:
  - 1–2 y: 130 (125–140)
  - 3–7 y: 110 (95–130)
  - >7 y: 95 (80–120)
- **Table VII-7 (p.55), dog energy by activity**, kcal ME/kg BW^0.75:
  - Low activity (<1 h/day): 95
  - Moderate (1–3 h/day), low impact: 110
  - Moderate (1–3 h/day), high impact: 125
  - High (3–6 h/day): 150–175
  - Obese prone adults: ≤90
  - Great Danes: 200 (200–250)
  - Newfoundlands: 105 (80–132)
- **Table VII-8 (p.56), puppies:**
  - Newborn: 25 kcal × (g BW/100).
  - 8 weeks to 1 year: "[254.1 – 135.0 × (actual kg BW/expected mature kg BW)] × actual kg BW0.75" kcal.
  - Growth curves are given as "% of expected mature BW = a·Ln(age in weeks) − b" for mature-weight bands ≤7, >7–15, >15–27.5, >27.5–47.5 and >47.5 kg. Coefficients per band: Not found (the PDF text layer did not allow reliable matching).
- **Tables VII-9 and VII-10 (p.57), cats:**
  - Neutered and/or indoor: 52–75 kcal/kg BW^0.67 (35–45 kcal/kg for a 4 kg cat).
  - Active: 100 kcal/kg BW^0.67 (60–65 kcal/kg).
  - Kittens: up to 4 months 2.0–2.5 × MER; 4 to 9 months 1.75–2.0; 9 to 12 months 1.5.
- **Other statements:**
  - p.55: "puppies should never be fed ad libitum."
  - p.54: tables "should only be used as starting points".
  - p.32: treats "may be given in quantities that impact total energy intake". FEDIAF gives no percentage cap.

### 1.5 NRC 2006, Nutrient Requirements of Dogs and Cats

- **Publisher:** National Research Council / National Academies Press, DOI 10.17226/10668, https://nap.nationalacademies.org/catalog/10668/
- **Terms** (https://www.nationalacademies.org/request-rights-and-permissions): "All NAP books (electronic and printed versions) on this website are copyrighted by the National Academy of Sciences with all rights reserved. You may not distribute, post, or copy our work without written permission". Reuse is licensed through Copyright Clearance Center.
- **Reading:** cite-only. Do not copy tables. The equations themselves are used by WSAVA and FEDIAF with attribution.
- **Cite:** National Research Council. 2006. Nutrient Requirements of Dogs and Cats. Washington, DC: The National Academies Press.
- **Values:** the book chapters were not read. The NRC equations in 1.1 and 1.4 are as quoted by WSAVA and FEDIAF.
- **Owner pamphlet "Your Dog's Nutritional Needs"** ("Copyright 2006 by the National Academy of Sciences. All rights reserved."), https://nap.nationalacademies.org/resource/10668/dog_nutrition_final_fix.pdf, p.4, kcal/day at 10/30/50/70/90 lb:
  - Inactive dogs: 296 / 674 / 989 / 1,272 / 1,540
  - Adult active dogs: 404 / 922 / 1,353 / 1,740 / 2,100
  - Young adult active dogs: 436 / 993 / 1,451 / 1,876 / 2,264
  - Older active dogs: 327 / 745 / 1,093 / 1,407 / 1,700
  - "older dogs need 20% fewer total calories than do middle-aged adult dogs."
- **Cat pamphlet**, https://nap.nationalacademies.org/resource/10668/cat_nutrition_final.pdf, kcal/day at 5/10/15/20 lb:
  - Lean domestic cat: 170 / 280 / 360 / 440
  - Overweight domestic cats: 180 / 240 / 280 / 310
  - Kittens after weaning (5 lb): 200

### 1.6 RER/MER formulas: other publishers

- **Pet Nutrition Alliance**, "Calculating Calories Based on Pet Needs", https://petnutritionalliance.org/wp-content/uploads/2023/03/MER.RER_.PNA_.pdf (file dated 2023)
  - "RER (kcal/day) = 70 * (BWkg)0.75" (power 0.75).
  - "individual animals can vary by as much as 50% from the predicted values."
  - Table 1 (canine / feline): weight loss/obese 1.0 / 0.8–1.0; overweight-prone/inactive 1.2–1.4 / 1.0; neutered adult 1.6 / 1.2; intact adult 1.8 / 1.4; growth 2–3 / 2–3 × RER.
  - Site terms: Not found. Treat as all rights reserved; cite-only.
- **MSD/Merck Veterinary Manual**, https://www.msdvetmanual.com/multimedia/table/daily-maintenance-energy-requirements-for-dogs-and-cats (undated)
  - Dogs: intact 1.8, neutered 1.6, obesity prone 1.4; puppies <4 mo 3, >4 mo 2.
  - Cats: intact 1.4, neutered 1.2, obesity prone 1; kittens 2.5 × RER.
  - Merck text (search excerpt only): linear formula "RER = 30 × [body weight in kg] + 70" is "restricted to use in animals that weigh > 2 kg and < 45 kg", and an animal "may require as much as 30% more or less".
  - Terms: see section 6.
- **Ohio State University Veterinary Medical Center**, https://vet.osu.edu/vmc/companion/our-services/nutrition-support-service/basic-calorie-calculator ("© 2026 The Ohio State University")
  - RER = 70 × (kg)^3/4; a 10 kg dog ≈ 400 Calories/day.
  - "Individual pet needs can vary by as much as 50% from calculated values".
  - Its factor table is an image: Not found.
- **Discrepancies to surface in the app:**
  - Neutered dog: 1.4–1.6 (AAHA) vs 1.6 (PNA, MSD).
  - Obesity-prone dog: 1.0–1.2 (AAHA) vs 1.2–1.4 (PNA) vs 1.4 (MSD).
  - Cat weight loss: 0.8 (AAHA) vs 0.8–1.0 (PNA).
  - Linear RER validity: 2–25 kg (AAHA 2014) vs 2–45 kg (Merck).
  - Individual variation: 50% (PNA, OSU) vs 30% (Merck).
  - NRC and FEDIAF use direct MER equations (cats on BW^0.67), not RER × factor.

### 1.7 Treat allowance (the 10% rule)

- **WSAVA 2011 guidelines, Table 1:** risk factor "Snacks, treats, table food > 10% of total calories" (URL in 1.1).
- **AAHA 2021:**
  - p.159: complete and balanced food should be "≥90% of total intake whereas treats and other food items make up ≤10%".
  - p.161: "maintain all additional item intake to ≤10% total daily caloric intake to avoid disrupting nutrient balance of the primary diet".
  - p.157: "Noncomplete or unbalanced food calories at >10% of a patient's daily caloric intake dilute essential nutrients and provide excess calories."
- **WSAVA "Feeding treats to your dog/cat" (file dated Nov 2025):**
  - Dog: https://wsava.org/wp-content/uploads/2025/11/WSAVA_GuidetoTreats_Dogs_251107.pdf
  - Cat: https://wsava.org/wp-content/uploads/2025/11/WSAVA_GuidetoTreats_Cats_251107.pdf
  - "Treats should always make up less than 10% of a dog's daily calorie intake" and "no more than 10%". Both phrasings appear.
  - Treats "include snacks, chews, supplements, and foods used to administer medication."
  - Cat treat kcal/day by weight: 2.5 kg 18; 3 kg 20; 3.5 kg 21; 4 kg 22; 4.5 kg 24; 5 kg 25; 5.5 kg 26; 6 kg 26; 7 kg 28.
  - Dog treat table: Not found (the PDF text layer is corrupted; check visually).
- **APOP planner** (search excerpt): "treats should not exceed 10% of daily caloric intake."
- **Original evidence source for the 10% figure:** Not found. Inference: it is an expert-consensus convention; cite AAHA 2021 and WSAVA.

### 1.8 Waltham puppy growth charts and kitten growth standards

- **Publisher:** Waltham Petcare Science Institute (Mars).
- **Puppy charts**, https://waltham.com/resources/puppy-growth-charts
  - Track "from 12 weeks to adulthood", "expected adult weight of up to 83kg", pure and mixed breeds.
  - Based on "50,000 healthy young dogs" from Banfield.
  - Separate neutered charts were "not needed".
  - Weigh "every two to four weeks until they are six months old", then "every one to three months".
  - Contact a vet if the curve "crosses two or more centile lines".
  - A search excerpt of the same page describes 14 charts across seven size groups.
- **Kitten charts**, https://www.waltham.com/resources/kitten-growth-charts
  - Built from intact domestic shorthair kittens.
  - "suitable for all cat breeds and cross breeds that have an adult weight between 2-7kg".
  - "only validated… from 8 weeks old".
- **Terms** (https://www.mars.com/legal): "you may download, print and/or copy Mars Content solely for your own personal use." Without written authorization you may not "Incorporate any Mars Content into any other work… or use Mars Content in any public or commercial manner".
- **Reading:** avoid bundling Waltham chart images, tool output or the name as branding. Link only.
- **Open alternative, dogs:** Salt C, Morris PJ, German AJ, et al. (2017) Growth standard charts for monitoring bodyweight in dogs of different sizes. PLoS ONE 12(9): e0182064, https://journals.plos.org/plosone/article?id=10.1371/journal.pone.0182064
  - Licence: "open access article distributed under the terms of the Creative Commons Attribution License".
  - Dataset: https://datacat.liverpool.ac.uk/377/ , "License: Creative Commons: Attribution 4.0", 146 MB.
  - Charts cover "12 weeks to 2 years", "Five bodyweight categories… up to 40kg".
- **Open alternative, cats:** Salt C, German AJ, Henzel KS, Butterwick RF (2022) PLoS ONE 17(11): e0277531, https://doi.org/10.1371/journal.pone.0277531
  - Licence: CC BY.
  - Centiles: 0.4, 2, 9, 25, 50, 75, 91, 98, 99.6%.
  - Dataset: https://datacat.liverpool.ac.uk/1456 , "Creative Commons: Attribution 3.0" (search excerpt).
- **Reading:** safe to bundle centiles derived from the CC BY papers and data, with attribution, in an app and a public repository. Inference: curves for the larger size groups (above 40 kg) are in Waltham's charts but not in the 2017 open paper.
- **Other kitten growth standards:** Not found.
- **Centile values:** not extracted (figures and data files).

### 1.9 APOP breed weight ranges

- **Publisher:** Association for Pet Obesity Prevention, https://www.petobesityprevention.org/ideal-weight-range-dog-cat ("Last checked December 19, 2026").
- **Provenance:** "Dog figures come from American Kennel Club breed pages and breed standards. The Cane Corso figures come from the FCI. Cat figures come from the cat registry linked beside each breed."
- **Caveat on the page:** "A breed range cannot tell you whether one pet is at a healthy weight."
- **Values read:**
  - Labrador Retriever: overall 55–80 lb (24.9–36.3 kg); female 55–70 lb; male 65–80 lb.
  - Golden Retriever: 55–75 lb (24.9–34.0 kg); female 55–65; male 65–75.
  - Great Dane: 110–175 lb (49.9–79.4 kg).
  - French Bulldog: under 28 lb (12.7 kg).
  - Chihuahua: up to 6 lb (2.7 kg).
  - Cat rows: Not found (not read).
- **Terms:** no licence found for this page. APOP's separate 2026 Communication Guidelines are CC BY-ND 4.0, which does not cover this table.
- **Reading:** cite-only. It is a secondary compilation; take weights from the registries (section 2) and use BCS, not breed range, to assess a pet.
- **APOP ideal-weight estimator** (search excerpt): IBW = current weight ÷ [1 + 0.10 × (BCS − 5)], citing AAHA 2021 and "German et al. 2009: median 10%, range 5–15%".

## 2. Breed standards and breed data

### 2.1 Kennel club and cat registry standards

**AKC (American Kennel Club, US)**

- Contents: official breed standards as PDFs (`https://images.akc.org/pdf/breeds/standards/<Breed>.pdf`) and a staff "Breed Weight Chart" (https://www.akc.org/expert-advice/nutrition/breed-weight-chart/, updated Dec 22, 2026).
- Terms: https://www.akc.org/terms-of-use/ ("Last Modified: January 13, 2025").
  - "You are only permitted to access and view the AKC Content for personal, non-commercial purposes"
  - "may not build a business or other enterprise utilizing any of the AKC Content"
  - "to extract any data from this website for commercial purposes ("screen scraping") is strictly prohibited."
  - "AKC does not permit reproduction of AKC Material for online use by others" (section 13). Offline reproduction needs prior written authorisation via master@akc.org.
- Reading: cite and link only. Do not bundle standard text, the weight chart as a table, or scraped data. Individual facts (a height range) restated in our own words with a citation are lower risk, but a systematic extraction of the AKC table is what the terms prohibit. Avoid AKC-scraped datasets.
- Cite: American Kennel Club, "Official Standard of the [Breed]", approval date, URL.

**The Royal Kennel Club (UK; formerly The Kennel Club)**

- thekennelclub.org.uk now 301-redirects to royalkennelclub.com. Standards are HTML pages, most "Last updated 1 April 2025".
- Terms: https://www.royalkennelclub.com/breed-standards/ and https://www.royalkennelclub.com/shop/publications/breed-standards ; site terms https://www.royalkennelclub.com/policies/terms-and-conditions (quoted in section 8.3).
  - "The breed standards are owned by the Royal Kennel Club"
  - "Copyright © The Royal Kennel Club Limited 2026." "The unauthorised reproduction of text and images is strictly prohibited."
  - "The right of reproduction of these standard descriptions is restricted and application for permission to reproduce the standards in any form must be made to the Librarian of the Royal Kennel Club, Clarges Street, London W1J 8AB" (reassembled from fragments the fetch tool quoted).
- Each standard also says: "the size as described does not imply that a dog will match the measurements given (height or weight)."
- Reading: cite only; reproducing text needs permission.

**FCI (Fédération Cynologique Internationale)**

- Contents: standards as PDFs at `https://www.fci.be/Nomenclature/Standards/<no>g<group>-en.pdf`.
- Licence: Not found. The legal notice (https://www.fci.be/en/Legal-notice-97.html) lists only editor and host details, with no copyright or reuse clause.
- Reading: no licence means all rights reserved by default. Cite and link; ask FCI before reproducing text or illustrations.
- Cite: "FCI-St. N° 122 / 30.09.2022", URL.

**CKU (China Kennel Union)**

- FCI lists "CHINA ( Full member ) China Kennel Union", Beijing (https://fci.be/members/members.aspx?iso=CN).
- cku.org.cn has a menu item "FCI犬种标准"; the standards pages themselves could not be opened.
- A secondary source (NetEase repost) says the Chinese standards are translated from the FCI English versions: "该标准中文版翻译自FCI国际纯种犬标准英文版,已发布于CKU官网-犬种百科". This is unverified on the CKU site.
- Footer: "Copyright 2008-2015 cku.org.cn, All rights Reserved". No terms page found.
- Reading: cite only. Use FCI numbers for China-facing size data and translate them ourselves.

**TICA (The International Cat Association)**

- Breed pages at `https://tica.org/breed/<breed>/` give owner-facing weights. Official standard PDFs were not read.
- Footer: "Copyright © 2026 TICA – The International Cat Association". No terms page found (tica.org/terms-of-use is a 404).
- Reading: cite only.

**CFA (Cat Fanciers' Association)**

- Standards are PDFs, for example https://cfa.org/wp-content/uploads/2024/03/maine-coon-standard.pdf ("Maine Coon Cat Show Standard (revised 2025)", "©2026 The Cat Fanciers' Association, Inc.®").
- Terms (https://cfa.org/terms-of-use/): "No material may be reproduced in any manner of form whatsoever without written permission from the CFA."
- Reading: cite only.

**FIFe (Fédération Internationale Féline)**

- Standards are PDFs at `https://fifeweb.org/dnld/std/<EMS>.pdf`. Each page is marked "© FIFe". The Maine Coon file is already the edition dated 01.01.2027.
- No explicit licence found.
- Reading: cite only.

**GCCF (Governing Council of the Cat Fancy, UK)**

- Breed pages plus Standard of Points PDFs.
- Terms (https://www.gccfcats.org/terms-conditions/): "The Site is for your personal use." "You may not modify, copy, distribute, transmit, display, revise, perform, reproduce, publish, license…" "unless expressly authorised by us."
- Reading: cite only.

**Key point for the app:** cat standards contain no numeric weights. The CFA Maine Coon standard says only "Size medium to large. Females generally are smaller than males"; FIFe says only "Size: Large". Cat weight figures exist only on registries' marketing pages, so they are not a defensible reference range.

### 2.2 Recorded values (exactly as published)

Dogs

| Breed | AKC standard | Royal Kennel Club | FCI |
|---|---|---|---|
| Labrador Retriever | Height "for a dog is 22½ to 24½ inches; for a bitch is 21½ to 23½ inches"; "dogs 65 to 80 pounds; bitches 55 to 70 pounds" | "Ideal height at withers: dogs: 56-57 cms (22-22½ ins); bitches: 55-56 cms (21½-22 ins)". No weight. Updated 1 Apr 2025 | St. 122 / 30.09.2022: "Males: 56 – 57 cm. Females: 54 – 56 cm." No weight |
| Golden Retriever | "Males 23 to 24 inches … females 21½ to 22½ inches"; "Weight for dogs 65 to 75 pounds; bitches 55 to 65 pounds" | "dogs: 56-61 cms (22-24 ins); bitches: 51-56 cms (20-22 ins)". No weight | Not found (not read) |
| French Bulldog | "Weight not to exceed 28 pounds; over 28 pounds is a disqualification" | "Ideal weight: dogs: 12.5 kgs (28 lbs); bitches: 11 kgs (24 lbs)". Updated 1 Aug 2025 | St. 101: "Males: 27–35 cm. Females: 24–32 cm"; "Weight: Males: 9–14 kg. Females: 8–13 kg" |
| Poodle | Standard "over 15 inches"; Miniature "15 inches or under … minimum height in excess of 10 inches"; Toy "10 inches or under". No weight in the standard | "Poodles (Standard): over 38 cms (15 ins)". Miniature and Toy pages: Not found (not read) | St. 172 / 05.04.2024: Standard "Over 45 cm up to 60 cm with a tolerance of +2 cm"; Medium "Over 35 cm up to 45 cm"; Miniature "Over 28 cm up to 35 cm"; Toy "Over 24 cm (with a tolerance of -1cm) up to 28 cm" |
| Shiba Inu | "Males 14½ to 16½ inches … Females 13½ to 15½ inches"; "approximately 23 pounds for males, 17 pounds for females" | "dogs 39.5 cms (15½ ins); bitches 36.5 cms (14½ ins) with allowance of 2 cms (¾ in) either way" | St. 257 / 09.02.2017: "Males 39.5 cm. Females 36.5 cm. There is a tolerance of 1,5 cm" |
| Welsh Corgi (Pembroke) | Height "10 to 12 inches"; "not exceeding 30 pounds for dogs and 28 pounds for bitches"; preferred "approximately 27 pounds, with bitches approximately 25 pounds" | "approximately 25-30 cms (10-12 ins)"; "dogs: 10-12 kgs (22-26 lbs); bitches: 9-11 kgs (20-24 lbs)" | Not found (not read) |

- The registries differ: Poodle size classes (AKC has three, FCI four with different cut-offs), Labrador height, French Bulldog weight. All are recorded; region should select which registry is shown.
- AKC weight chart (staff article, not the standard): Poodle "4-6 pounds (toy)", "10-15 pounds (miniature)", "60-70 pounds (male standard)", "40-50 pounds (female standard)"; German Shepherd Dog "65-90" / "50-70 pounds"; Chihuahua "not exceeding 6 pounds".

Cats (breed-profile pages, not standards)

- Maine Coon: TICA "male cats, at maturity, can average 13-18 lbs… female cats average 9-13 lbs". CFA "not unusual for a mature male's weight to reach or exceed 20 pounds". GCCF "males can weigh up to 18-20 pounds".
- Ragdoll: TICA "Fully developed males weigh from 15-20 pounds with the proportionately smaller females weigh from 10-15 pounds". GCCF "males often tip the scales at upwards of 6kg… females weighing between 4kg and 6kg", and elsewhere on the same page "Neutered male… between 12 and 20 pounds, with females around 8 – 15 pounds" (internally inconsistent).
- British Shorthair: GCCF "Males weighing in at 9 to 17 lbs (4.1 to 7.7 kg) and females 7 to 12 lbs (3.2 to 5.4 kg)". TICA "8-11 pounds" and "10-16 pounds", plus "ranging from 9 to 18 pounds". Inference: the first is female, the second male; the labels were lost in extraction.
- Siamese: TICA "approximately 5-8 pounds" and "approximately 8-12 pounds" (same caveat). CFA and GCCF: Not found.

### 2.3 Open datasets and APIs

**TheDogAPI / TheCatAPI (That API Company)**

- Two documents conflict in tone:
  - Terms (https://www.thedogapi.com/terms, effective 2023-07-01): "We welcome all developers to use our API and for use in their apps, platforms and services free of charge"; monetised apps must disclose use of the API.
  - Data Licensing Conditions (https://thedogapi.com/data-licensing-conditions and https://thecatapi.com/data-licensing-conditions, "Effective date: 2026-09-20"):
    - "non-exclusive, non-transferable, revocable license"
    - access "exists only for as long as you hold an active, paid subscription or a current written agreement"
    - "You may not resell, redistribute, sublicense, or publish the Licensed Data, in whole or in part"
    - "You must not use the Licensed Data to train, fine-tune, distil, or otherwise improve any AI System"
    - on termination, "permanently and irreversibly delete all copies"
    - "Clinical Data is not part of a standard breed data license."
- Provenance: "the product of our own work in creating, researching, photographing, labelling, and compiling". No external source is named.
- Reading: cannot be bundled or put in a public repository. Live API calls only, under a paid plan. Avoid as a reference-data source.

**Wikidata**

- https://www.wikidata.org/wiki/Wikidata:Licensing : "All structured data (i.e. the main, Property, Lexeme, and EntitySchema namespaces) is released into the public domain" under CC0.
- Reading: safe to bundle and publish. Good for breed names, multilingual labels (including Chinese), FCI numbers and origin. Coverage of weight and height is sparse and unsourced, so it is not a health reference.

**Wikipedia**

- https://en.wikipedia.org/wiki/Wikipedia:Reusing_Wikipedia_content : text "can be used under the terms of the Creative Commons Attribution Share-Alike license (CC BY-SA)"; adaptations "you must license them under the Creative Commons Attribution-Share-Alike License 4.0 or later"; each image "has its own licensing statement which must be verified."
- Reading: can be bundled with attribution, but share-alike attaches to adapted text. Keep it as a separately licensed data file, not mixed into app-authored content. Check images one by one.

**Kaggle and GitHub breed-attribute datasets**

- `mexwell/dog-breeds-dataset` (mirror of GitHub `tmfilho/akcdata`): "extracted from the American Kennel Club website. All rights to the information contained here belong to them." The Kaggle licence is "Other (specified in description)"; the GitHub repository is MIT, which covers the scraper, not AKC's content.
- `sujaykapadnis/dog-breeds`: "The data comes from the American Kennel Club".
- `thedevastator/canine-intelligence-and-size`: file "AKC Breed Info.csv".
- `warcoder/cat-breeds-details`: labelled "CC0: Public Domain", 62 breeds, provenance not stated.
- `ma7555/cat-breeds-dataset` (images): "made available by: PetFinder API"; "These breeds have been selected by advertisers and not by professionals".
- `waqi786/cats-dataset`: "completely synthetic".
- Reading: avoid all of them. An uploader's licence tag cannot grant rights over AKC or Petfinder content, and the AKC terms prohibit this extraction.

### 2.4 Breed health predisposition sources

**OFA (Orthopedic Foundation for Animals)**

- Contents: disease statistics by breed (https://ofa.org/diseases/disease-statistics/) and CHIC breed-specific test lists (https://ofa.org/chic-programs/browse-by-breed/).
- Footer (https://ofa.org/about/): "All information displayed on the OFA website, including search results from the OFA database, is copyrighted property of the OFA. Any type of public reproduction is strictly prohibited without the express permission of the OFA."
- Reading: cite and link only; permission needed to reproduce.

**UFAW "Genetic Welfare Problems of Companion Animals"**

- UFAW is now Science for Animal Welfare: "Science for Animal Welfare is the new name for UFAW" (https://scienceforanimalwelfare.org/).
- Contents: breed-by-breed inherited conditions for dogs, cats, rabbits, horses, guinea pigs, birds and fish (https://www.ufaw.org.uk/dogs/dogs).
- Terms (https://scienceforanimalwelfare.org/terms-and-conditions/, "last updated: May 2026"): "All content published on this website is licensed under CC-BY-SA 4.0 … distribute, remix, adapt, and build upon the material in any medium or format, even for commercial purposes. If others remix, adapt, or build upon the material, they must license the modified material under identical terms." Content is owned by the organisation "(unless otherwise stated)".
- Caveats: "This resource is being updated as and when time and funds allow"; "Non-inclusion of a breed or condition … does not necessarily mean that the condition is not a problem".
- Reading: the only predisposition source found that can be bundled and published, with attribution and share-alike. Confirm with the organisation that the terms cover the legacy ufaw.org.uk pages. Many entries are old.

**VetCompass / Royal Veterinary College**

- Licence varies per paper; check each one (Teng 2022 is CC BY 4.0, Teng 2024 is CC BY-NC 4.0).
- Open-access data page (https://www.rvc.ac.uk/vetcompass/papers-and-data/open-access-data): data are provided "Purely for validation and learning exercise purposes" and "With no ethical permissions for use in further formal research".
- Reading: bundle findings only from CC BY papers, with citation. Do not bundle the RVC datasets. Infographic licence: Not found.

**Dog Aging Project**

- https://dogagingproject.org/open_data_access : data are released "for use in scientific research, curricular, and other nonprofit uses". For-profit users intending commercial use: "Do not proceed with this application"; a separate negotiation applies (ancillarystudies@dogagingproject.org). Access needs a signed Data Use Agreement, whose text was not read.
- Reading: not usable in a commercial app without a negotiated agreement. Cite the project's published papers instead.

**Gough, Thomas & O'Neill, "Breed Predispositions to Disease in Dogs and Cats", 3rd ed.**

- Wiley Blackwell, 2018, ISBN 978-1-119-22554-6. Catalogue records give © 2018 John Wiley & Sons Ltd; the front matter was not read.
- Reading: all rights reserved. Cite only, or seek a Wiley licence. Do not transcribe its breed lists.

### 2.5 Breed lifespan studies

**McMillan et al. 2024** — Sci Rep 14:531, doi 10.1038/s41598-023-50458-w (the nature.com slug reads s41598-024-50458-w). Full text read via Europe PMC, PMC10834484.

- Licence: "licensed under a Creative Commons Attribution 4.0 International License".
- Raw data: "not publicly available due to restrictions stipulated within data sharing agreements". Per-breed estimates for 155 breeds are in Supplementary Table 3, which was not read.
- A correction (doi 10.1038/s41598-024-59331-w) fixed the Figure 3 legend only.
- Values (median survival, years):
  - All dogs 12.5 (n = 584,734; 284,734 deceased); purebred 12.7; crossbred 12.0; female 12.7; male 12.4.
  - Labrador Retriever 13.1; Border Collie 13.1; French Bulldog 9.8; Bulldog 9.8; Pug 11.6; Shiba Inu 14.6; Miniature Dachshund 14.0; Mastiff 9.0.
  - Longest: Lancashire Heeler 15.4. Shortest: Caucasian Shepherd Dog 5.4.
  - Mesocephalic purebreds 12.8, versus 11.2 for brachycephalic (from a search summary, not checked in the text).

**Teng et al. 2022** — Sci Rep 12:6415, doi 10.1038/s41598-022-10341-6, PMC9050668.

- Licence: CC BY 4.0. Data are on the RVC repository (https://rvc-repository.worktribe.com/output/1558210); life tables and R code are at https://github.com/kendyteng/cohort_lifetable (MIT).
- Values (life expectancy at age 0, years; 30,563 deaths, 2016–2020), from Table 3:
  - All dogs 11.23 (95% CI 11.19–11.27); female 11.41; male 11.07.
  - Jack Russell Terrier 12.72; Yorkshire Terrier 12.54; Border Collie 12.10; Springer Spaniel 11.92; Crossbred 11.82; Labrador Retriever 11.77.
  - Staffordshire Bull Terrier 11.33; Cocker Spaniel 11.31; Shih-tzu 11.05; Cavalier King Charles Spaniel 10.45; German Shepherd Dog 10.16; Boxer 10.04.
  - Beagle 9.85; Husky 9.53; Chihuahua 7.91; English Bulldog 7.39; French Bulldog 4.53 (4.14–5.01).

**Teng et al. 2024 (cats)** — J Feline Med Surg 26(5):1098612X241234556, doi 10.1177/1098612X241234556, PMC11156239.

- Licence: "Creative Commons Attribution-NonCommercial 4.0 License" — CC BY-NC, not CC BY.
- Values (life expectancy at age 0, years; 7,936 deaths, 2019), from Table 6:
  - All cats 11.74 (11.61–11.87); female 12.51; male 11.18.
  - Burmese 14.42; Birman 14.39; Crossbred 11.89; Siamese 11.69; Persian 10.93; Ragdoll 10.31.
  - Norwegian Forest Cat 9.95; Maine Coon 9.71; Russian 9.65; British 9.58; Bengal 8.51; Sphynx 6.68.
- Reading: in a commercial app, cite and link, stating the numbers as facts in our own words. Do not reproduce its tables or figures.

**Using the two dog studies together:** they use different metrics (Kaplan–Meier median versus life expectancy at age 0) and disagree sharply (French Bulldog 9.8 versus 4.53; Labrador 13.1 versus 11.77). Inference: Teng's figures for breeds whose numbers grew quickly are pulled down by young populations. Show the metric and source with every number.

## 3. Life stages

### 3.1 AAHA Canine Life Stage Guidelines (2019)

- **Publisher / contents:** American Animal Hospital Association; JAAHA 2019;55:267–290 (Creevy et al.). Defines five stages and per-stage preventive-care checklists.
- **Primary URLs:** definitions page https://www.aaha.org/resources/life-stage-canine-2019/canine-life-stage-definitions ; full PDF https://www.aaha.org/wp-content/uploads/globalassets/02-guidelines/canine-life-stage-2019/2019-aaha-canine-life-stage-guidelines-final.pdf
- **Recorded values (Table 1, "Proposed Canine Life Stage Definitions", verbatim):**
  - Puppy: "From birth to cessation of rapid growth (~6–9 months, varying with breed and size)"
  - Young adult: "From cessation of rapid growth to completion of physical and social maturation, which occurs in most dogs by 3 to 4 years of age"
  - Mature adult: "From completion of physical and social maturation until the last 25% of estimated lifespan (breed and size dependent)"
  - Senior: "From the last 25% of estimated lifespan through end-of-life."
  - End-of-life: "The terminal stage (depends on the specific pathologies)"
- **No fixed ages for mature/senior:** "estimates of inclusive ages are not uniform and therefore are not proposed for the life stages of mature adults and seniors."
- **Trap:** the AAHA landing page (aaha.org/resources/life-stage-canine-2019) shows "Mature Adult (7-10 years)" and "Senior (10+ years)". This contradicts Table 1 and the JAAHA paper; use Table 1.
- **Inference:** the senior boundary must be computed as 0.75 × a breed/size lifespan estimate, so the app needs a separately licensed lifespan source (see section 2, lifespan studies).
- **Licence/terms:**
  - PDF footer: "© 2019 by American Animal Hospital Association".
  - https://www.aaha.org/resources/what-are-aaha-guidelines : "All AAHA Guidelines are AAHA copyrighted and are the sole opinion of AAHA and its respective Guidelines' taskforces."
  - AAHA Terms of Use (https://aaha.org/about-aaha/terms-of-use) grant no reuse licence. They say the information "is not a replacement for appropriate medical, financial, legal, or other advice."
  - AAHA's Trends magazine masthead (Dec 2024 issue, https://www.aaha.org/wp-content/uploads/2024/12/Trends_Dec24.pdf) gives the permissions route: "For all other uses, including all uses by commercial entities, please send your request to permissions@aaha.org."
- **Reading:** cite and link only. Do not bundle AAHA tables, wording, checklists or infographics, or put them in a public repository, without written permission. The age boundaries can be restated in our own words with a citation.
- **Cite:** Creevy KE, et al. 2019 AAHA Canine Life Stage Guidelines. J Am Anim Hosp Assoc 2019;55(6):267–290.
- **Newer edition:** none found as of 2026-12.

### 3.2 AAHA/AAFP Feline Life Stage Guidelines (2021)

- **Publisher / contents:** AAHA and the American Association of Feline Practitioners; co-published in JAAHA and JFMS (2021).
- **Primary URLs:** summary page https://www.aaha.org/resources/2021-aaha-aafp-feline-life-stage-guidelines/summary-7 ; Table 1 PDF https://www.aaha.org/wp-content/uploads/globalassets/02-guidelines/feline-life-stage-2021/finaltables/felinelifestage_table1.pdf
- **Recorded values (verbatim, summary page):** "kitten (birth up to 1 year), young adult (1–6 years), mature adult (7–10 years), and senior (greater than 10 years). End of life and its precursor events are a fifth life stage that is not age specific".
- **Inference:** the published bands leave the year between 6 and 7 unstated. A sensible implementation is <1, 1 to <7, 7–10, >10, flagged as our interpretation.
- **Caveat** (AAHA Trends executive summary, 2021, https://www.aaha.org/trends-magazine/publications/2021-aahaaafp-feline-life-stage-guidelines): "Age groupings are not absolutes."
- **Licence:** AAHA copyright as in 3.1. JFMS/SAGE licence for this article: Not found.
- **Reading:** cite only; restate the bands in our own words.
- **Cite:** Quimby J, et al. 2021 AAHA/AAFP Feline Life Stage Guidelines. J Feline Med Surg 2021;23(3):211–233. First author, volume and pages were not read during this research; verify before use.

### 3.3 AAHA Senior Care Guidelines for Dogs and Cats (2023)

- **Primary URL:** PDF, JAAHA 59:1 Jan/Feb 2023, https://www.aaha.org/wp-content/uploads/globalassets/02-guidelines/2023-aaha-senior-care-guidelines-for-dogs-and-cats/resources/2023-aaha-senior-care-guidelines-for-dogs-and-cats.pdf
- **Recorded values ("Defining the Senior Patient", verbatim):**
  - "Because of the variability in aging based on species and breed, there is no specific age for senior status."
  - Dogs: "the last 25% of estimated lifespan through end of life."
  - Cats: the 2021 AAHA/AAFP guidelines and the 2021 AAFP Feline Senior Care Guidelines "define senior as cats greater than 10 yr of age."
- It adds no new age boundaries.
- **Licence / reading:** AAHA copyright; cite only.

### 3.4 ISFM / International Cat Care

- **Publisher / contents:** International Cat Care (UK charity; ISFM is its veterinary division). Six stages with human-age equivalents.
- **Primary URL:** https://icatcare.org/articles/how-to-tell-your-cats-age-in-human-years (first published 19 Jun 2024, updated 28 Nov 2025).
- **Recorded values (verbatim headings):**
  - Kitten: 0–6 months
  - Junior: 7 months–2 years
  - Adult: 3–6 years
  - Mature: 7–10 years
  - Senior: 11–14 years
  - Super Senior: 15 years+
- **Human-age rule (verbatim):** "the first two years of a cat's life equate to 24 human years and every year thereafter is equivalent to 4 human years."
- **Terms** (https://icatcare.org/terms-and-conditions):
  - "You may download, display or print information from this site … solely for non-commercial personal use."
  - "You may not, however, distribute, modify, transmit, reuse, repost, or use the content of the site" for public or commercial purposes without written permission.
- **Reading:** cite and link only; do not bundle the table or handout. The age bands can be restated with attribution.
- **Two authorities differ:** AAHA/AAFP uses four age stages (kitten to 1 year, senior >10). International Cat Care uses six (kitten to 6 months, senior 11–14, super senior 15+). Both are recorded; the app should state which scheme it uses.

## 4. Vaccination

### 4.1 WSAVA 2024 Guidelines for the Vaccination of Dogs and Cats

- **Publisher / contents:** WSAVA Vaccination Guidelines Group (Squires, Crawford, Marcondes, Whitley). J Small Anim Pract 2024;65(5):277–316, doi:10.1111/jsap.13718, online 3 Apr 2024. This is the current edition; earlier ones were 2007, 2010 and 2016.
- **Primary URLs:**
  - Full PDF: https://wsava.org/wp-content/uploads/2024/04/WSAVA-Vaccination-guidelines-2024.pdf
  - Pet dog table (2025): https://wsava.org/wp-content/uploads/2025/06/Dogs-Vaccination-Table.pdf
  - Pet cat table (2025): https://wsava.org/wp-content/uploads/2025/06/Cats-Vaccination-Table.pdf
  - Official Chinese translation: https://wsava.org/wp-content/uploads/2024/05/Chinese-Ver-2024-Vaccination-Guideline-for-Dogs-Cats.pdf
  - WSAVA vaccination guidelines page (also mentions regional guidelines for Asia and Latin America): https://wsava.org/global-guidelines/vaccination-guidelines/
- **Licence:** it is not Creative Commons.
  - Crossref (https://api.crossref.org/works/10.1111/jsap.13718) lists only the Wiley terms licence (`onlinelibrary.wiley.com/termsAndConditions#vor`).
  - Copyright line after the 23 Aug 2024 correction: "© 2024 The Authors. Journal of Small Animal Practice © 2024 British Small Animal Veterinary Association" (read on a mirrored copy of the published PDF).
  - Page footer: "See the Terms and Conditions on Wiley Online Library for rules of use; OA articles are governed by the applicable Creative Commons License".
  - WSAVA's nutrition page says of its resources: "they are our copyright and we ask that you follow our SOP and that you fill in the request form." Inference: the same permission route applies to the vaccination tables.
- **Reading:** free to read, all rights reserved. Cite and link; do not bundle the PDF, tables or translation, or commit them to a public repository, without WSAVA/Wiley permission. Restating the schedule in our own words with a citation is the safe route.
- **Cite:** Squires RA, Crawford C, Marcondes M, Whitley N. 2024 guidelines for the vaccination of dogs and cats. J Small Anim Pract 2024;65(5):277–316.

Recorded values (Executive Summary, verbatim):

- Dog core: "canine distemper virus (CDV), canine adenovirus type 1 (CAV) and canine parvovirus type 2 (CPV)".
- Cat core: "feline parvovirus (FPV), feline calicivirus (FCV) and feline herpesvirus-1 (FHV)".
- Rabies: "In areas of the world where rabies is endemic, vaccination against rabies virus should be considered essential for both dogs and cats". The same sentence designates rabies as core there even without a legal requirement; that clause was read in the official Chinese translation and in paraphrase, not in English.
- Leptospirosis: where endemic, with known serogroups and suitable vaccines, "these vaccines should be considered core in those places."
- FeLV: core where endemic for cats under 1 year and adults with outdoor access or living with such cats (read in the official Chinese translation and in the pet cat table).
- Series: "multiple core vaccine doses to puppies and kittens, every 2 to 4 weeks, with the final dose being delivered at 16 weeks of age or older."
- Single-dose case: "vaccination should be with the core vaccines at 16+ weeks of age."
- Early booster: "Revaccination at or after 26 weeks of age (rather than waiting until 12 to 16 months of age) is advised".
- Serology supported "from 20 weeks of age onwards".
- Shelters: "every 2 to 3 weeks starting at 4 weeks of age and continuing until 5 months of age."
- Text, canine section: "initial vaccination of puppies against CDV, CAV and CPV at 6 to 8 weeks of age, then every 2 to 4 weeks until 16 weeks of age or older … Vaccinating more frequently than every 2 weeks is not advised."

Pet dog table (verbatim cells):

| Vaccine | Puppies ≤16 weeks | Dogs >16 weeks | Revaccination |
|---|---|---|---|
| CPV-2 + CDV + CAV-2 (core) | "Start no earlier than 6 weeks of age. Revaccinate every 3–4 weeks until 16 weeks of age." High risk: continue to 20 weeks, every 2–3 weeks | "Two doses 2–4 weeks apart are recommended by some manufacturers. However, a single dose of MLV or recombinant vaccine will likely protect most dogs." | "Consider revaccinating at about 6 months of age … Thereafter, revaccinate at 3 years of age and thereafter no more frequently than every 3 years." |
| Rabies, inactivated ("Core wherever the disease is endemic or wherever local laws or regulations require") | "Follow any local laws or regulations as a priority … In some countries, the first dose is generally not given before 12 weeks of age." | Follow local law and product leaflet | "Revaccination at 1 year of age (or in some countries 1 year after the primary vaccination) is required. Canine rabies vaccines with either a 1- or 3-year DOI are available." |
| Leptospira (core where endemic) | "Initial dose is usually from 8 weeks of age … A second dose is given 2–4 weeks later." | "Two doses 2–4 weeks apart." | "Annually." |

- Non-core for dogs: parainfluenza, Bordetella bronchiseptica, Borrelia, canine influenza ("Licensed only in USA"), leishmaniosis, canine herpesvirus-1 (pregnant bitches).
- Not recommended for dogs: canine enteric coronavirus, Giardia, Microsporum canis.
- **Internal difference to record:** the text says start at 6–8 weeks and repeat every 2–4 weeks; the table says no earlier than 6 weeks and every 3–4 weeks. Likewise "at or after 26 weeks" versus "about 6 months".

Pet cat table (verbatim cells):

| Vaccine | Kittens ≤16 weeks | Cats >16 weeks | Revaccination |
|---|---|---|---|
| FPV + FHV + FCV, MLV (core) | "Start no earlier than 6 weeks of age and revaccinate every 3–4 weeks until 16 weeks of age." High risk: to 20 weeks, every 2–3 weeks | "Two doses 2–4 weeks apart are generally recommended although a single dose can be expected to protect many cats." | "Consider revaccinating at about 6 months of age … Thereafter, revaccinate 'low risk' cats at 3 years of age and then no more frequently than every 3 years." |
| Rabies ("Core in areas where the disease is endemic") | "Follow local regulations as a priority. If there are no regulations, follow the product leaflet." | Same | Per local regulations or licensed duration of immunity |
| FeLV | "Start as early as 8 weeks of age. A second dose to be administered 3–4 weeks later." | "Two doses, 3–4 weeks apart." | "Revaccinate 1 year following the last dose of the initial series. Thereafter, annually" for high risk; every 2 or 3 years per leaflet for low risk |

- Higher-risk cats: "revaccination no more frequently than every 3 years for FPV and annually for FHV and FCV is recommended" (FAQ text).
- Non-core for cats: FIV, Chlamydia felis, Bordetella bronchiseptica.
- Not recommended for cats: FIP, Giardia, Microsporum canis.

### 4.2 AAHA Canine Vaccination Guidelines (2022, updated 2024)

- **Primary URLs:** guideline hub https://www.aaha.org/resources/2022-aaha-canine-vaccination-guidelines ("Guidelines updated in 2024"); Table 2 page https://www.aaha.org/resources/2022-aaha-canine-vaccination-guidelines/recommendations-for-core-and-noncore-canine-vaccines ; JAAHA 2022 PDF https://www.aaha.org/wp-content/uploads/globalassets/02-guidelines/2022-aaha-canine-vaccination-guidelines/resources/2022-aaha-canine-vaccinations-guidelines.pdf
- **Update flag:** "These guidelines were updated in 2024 to include leptospirosis as a recommended core vaccine for all dogs." The 2022 JAAHA paper and the older Table 2 PDF still list Leptospira as noncore. No newer full edition was found.
- **Core (current web Table 2):** Distemper, Adenovirus, Parvovirus, +/- Parainfluenza; Leptospira (killed, 4-serovar); Rabies.
- **Recorded values (verbatim):**
  - DAP±Pi, ≤16 weeks: "At least 3 doses of a combination vaccine between 6 and 16 weeks, 2-4 weeks apart."
  - DAP±Pi, >16 weeks: "2 doses of a combination vaccine, 2-4 weeks apart."
  - DAP±Pi revaccination (2022 Table 2 PDF): "A single dose of a combination vaccine within 1 year following the last dose in the initial vaccination series. Administer subsequent boosters at intervals of 3 years."
  - Leptospira: "Two doses, 2-4 weeks apart, starting at 12 weeks of age."; older dogs "Two doses, 2-4 weeks apart, regardless of dog's age."; then "A single dose within 1 year … Administer subsequent boosters annually."
  - Rabies: "As required by law."
- **Noncore:** Borrelia burgdorferi, Bordetella bronchiseptica (± parainfluenza), canine influenza H3N8/H3N2, Crotalus atrox toxoid.
- **Differences from WSAVA:** AAHA makes leptospirosis core for all dogs, WSAVA only where endemic. AAHA starts leptospirosis at 12 weeks, WSAVA "usually from 8 weeks". AAHA boosts within 1 year of the series, WSAVA at about 6 months.
- **Licence / reading:** AAHA copyright; cite only.
- **Cite:** Ellis J, et al. 2022 AAHA Canine Vaccination Guidelines (updated 2024). J Am Anim Hosp Assoc 2022;58(5):213–230. Author, volume and pages were not read during this research; verify before use.

### 4.3 AAHA/AAFP Feline Vaccination Guidelines (2020)

- **Publisher / contents:** Stone AES, et al. J Feline Med Surg 2020;22(9):813–830 (doi:10.1177/1098612X20941784) and JAAHA 2020;56(4):249–265.
- **Primary URLs:** core vaccines page https://www.aaha.org/aaha-guidelines/2020-aahaaafp-feline-vaccination-guidelines/core-vaccines-for-pet-cats (published Aug 13, 2020); SAGE full text https://journals.sagepub.com/doi/full/10.1177/1098612X20941784
- **Core (verbatim):** "The Task Force recommends vaccines for FHV-1, FCV, FPV, rabies, and FeLV (cats younger than 1 year old) as core vaccines for pet and shelter cats."
- **Non-core:** "FeLV (for cats older than 1 year), Chlamydia felis, and Bordetella bronchiseptica vaccines."
- **Recorded values (verbatim):**
  - FPV+FHV-1+FCV, <16 weeks: "No earlier than 6 weeks of age and then q 3–4 weeks until 16–20 weeks of age".
  - FPV+FHV-1+FCV, >16 weeks: "One or two doses of a combination vaccine" (live); "Two doses q 3–4 weeks apart" (inactivated).
  - Revaccination: "Consider at 6 months of age rather than 1 year of age …" then "Revaccinate q 3 years thereafter". Intranasal: "Revaccinate annually".
  - FeLV: "Two doses 3–4 weeks apart beginning as early as 8 weeks of age"; "Revaccinate 12 months after the last dose in the series", then annually at high risk or "Every 2–3 years, where product licensure allows" at lower risk.
  - Rabies: "Follow vaccine label instructions and local laws."; "the Task Force recommends a 3-year vaccination interval using a 3-year labeled vaccine" where the law permits.
- **Licence:** Crossref (https://api.crossref.org/works/10.1177/1098612X20941784) lists only a SAGE text-and-data-mining licence, so no Creative Commons licence. RCVS Knowledge lists it as "Free access". AAHA copyright applies to the AAHA web version.
- **Reading:** cite only. The SAGE permissions page was not opened.
- **Newer edition:** none found.

### 4.4 ABCD (European Advisory Board on Cat Diseases)

- **Primary URLs:** Vaccine recommendations tool, June 2025, https://www.abcdcatsvets.org/wp-content/uploads/2025/07/Vaccine-recommendations_2025_EN.pdf ; Vaccination and antibody testing guideline https://www.abcdcatsvets.org/guideline-for-vaccination-and-antibody-testing
- **Recorded values:**
  - Core for all cats: FPV, FCV, FHV.
  - Non-core: FeLV, C. felis, B. bronchiseptica.
  - Rabies: "Can be essential, depending on local prevalence, legal requirements".
  - Standard kitten protocol: 8–9 weeks, 12 weeks, 16 weeks, then 10–16 months.
  - Shelter kittens: 6, 9, 12, 16 weeks; in outbreaks "start at 4 weeks of age and vaccinate every 2 weeks."
  - Adult low risk: FPV, FCV and FHV "boost every 3 years".
  - Adult high risk: FPV every 3 years, FCV/FHV "boost annually".
  - FeLV: "up to 3 years old: boost regularly according to the vaccine data sheet"; "3 years and older: boost every 3 years".
  - Lapsed or unknown adults: FCV/FHV repeated "2-4 weeks later", then one year later; FPV "only one vaccination is required in adult cats".
- **Differences from WSAVA and AAHA/AAFP:** ABCD starts at 8–9 weeks, not 6. It puts the post-kitten booster at 10–16 months, not about 6 months.
- **Terms:** tool footer "©ABCD (www.abcdcatsvets.org) June 2025"; site footer "2025 ABCD Europe | all rights reserved ©" (disclaimer page https://www.abcdcatsvets.org/disclaimer/). No reuse licence found.
- **Reading:** cite and link only. Guideline articles published in the journal Viruses are probably CC BY, but that was not verified.

### 4.5 Mainland China

National law: 《中华人民共和国动物防疫法》 (revised 2021-01-22, in force 2021-05-01)

- Official text: 农业农村部法规司, https://fgs.moa.gov.cn/flfg/202104/t20210425_6366545.htm
- 第三十条第一款: "单位和个人饲养犬只，应当按照规定定期免疫接种狂犬病疫苗，凭动物诊疗机构出具的免疫证明向所在地养犬登记机关申请登记。"
- 第三十条末款: "饲养犬只防疫管理的具体办法，由省、自治区、直辖市制定。"
- 第九十二条: "责令限期改正，可以处一千元以下罚款；逾期不改正的，处一千元以上五千元以下罚款" for "（三）对饲养的犬只未按照规定定期进行狂犬病免疫接种的".
- Rabies is a 二类疫病 (第四条).
- The law mandates rabies vaccination for dogs only. Cats appear only in the stray-control clause.
- Laws and regulations are outside copyright under 《著作权法》第五条（一） (quoted in the "Recommended reference set" section), so article text can be bundled with the official URL. Reading, not legal advice.

Other national documents

- 《狂犬病防治技术规范》 (农业部; read on the Guangxi agriculture department site, posted 2007-08-14, http://nynct.gxzf.gov.cn/djs/zcfg/t5373200.shtml) 5.1.1: "对所有犬实行强制性免疫。对幼犬按照疫苗使用说明书要求及时进行初免，以后所有的犬每年用弱毒疫苗加强免疫一次。采用其他疫苗免疫的，按疫苗说明书进行。" Whether this has been superseded: Not found.
- 《全国畜间人兽共患病防治规划（2022—2030年）》 (read in the FAOLEX copy, https://faolex.fao.org/docs/pdf/chn244981.pdf; the dog-density wording may be the 2025 or the 2030 target). The Shenzhen interpretation document below gives the 2025 target as "注册犬免疫密度达到 90%以上".
- 《国家动物疫病强制免疫指导意见（2026—2030年）》 (农业农村部, 2026-02-10): rabies is not among the disease headings in the part read. Art. 30 of the law is therefore the legal basis.
- GB/T 43825—2024 《犬狂犬病疫苗接种技术规范》: existence confirmed through the CVMA draft that cites it. The standard's own text was not read. Schedule values: Not found.

City rules

| City | Instrument | Requirement (verbatim) | Source |
|---|---|---|---|
| Beijing (new) | 《北京市养犬管理条例》, passed 2026-11-27, in force 2027-04-01; repeals the 2003 《北京市养犬管理规定》 | 第十三条: "养犬人自犬只出生满三个月或者取得未免疫犬只之日起十五日内，应当携犬到依法公布的狂犬病免疫接种点…接种狂犬病疫苗，领取犬只免疫证明。" 第十六条: "每满一年应当年检一次". Microchip required after vaccination (第十四条). | 北京市人大常委会, https://www.bjrd.gov.cn/rdzl/dfxfgk/dfxfg/202612/t20261201_4961548.html |
| Beijing (current until 2027-03-31) | 2003 规定 | "养犬登记证每年年检一次" with a 动物健康免疫证. Enforcement guidance: "首次免疫后，每年按期进行加强免疫" for dogs 三月龄以上. | Unofficial mirror of the 2003 text; 北京市农业综合执法总队 2024, http://agri.china.com.cn/2024-05/15/content_42790232.htm |
| Shanghai | 《上海市养犬管理条例》 (2011) | 第十条: "犬只出生满三个月的，养犬人应当…接受狂犬病免疫接种，植入电子标识。" 第十一条: "饲养犬龄满三个月的犬只，养犬人应当办理养犬登记。" 第四十一条: fine up to 一千元. | 上海市公安局, https://gaj.sh.gov.cn/shga/wzXxfbGj/detail?pa=eabcee2b5dd4411bf89cd8d0bb43e938 |
| Shenzhen | 《深圳市养犬管理条例》 (2019 text); 《深圳市养犬管理规定》 (2020) | 第十八条: "实行狂犬病免费强制免疫制度。养犬人应当按照有关规定，将其饲养的犬只送动物防疫机构注射狂犬病疫苗，取得犬只免疫证明。" 第三十六条: 五百元罚款. 规定第四条: register dogs "犬龄满三个月". | 深圳市城管局, https://cgj.sz.gov.cn/zwgk/zcfg/cszmgl/content/post_2076722.html |

- Shenzhen also has a local standard 《犬猫狂犬病免疫技术规范》 that extends rabies guidance to cats (interpretation document https://amr.sz.gov.cn/attachment/1/1515/1515293/11833293.pdf). Its number and schedule: Not found.
- **Inference for the app:** the default China rabies rule is first dose at 3 months or older, then annually, overridden by city rule and product label. WSAVA says to follow local law first. City rules change (Beijing's new regulation starts 2027-04-01), so the rule table needs a review date per city.

Chinese veterinary bodies

- 中国兽医协会 (CVMA): published T/CVMA 390-2026 《犬只狂犬病免疫接种点建设与管理规范》 (announcement 2026-05-25, https://www.cvma.org.cn/6848/202605/73662.html). The consultation draft (https://www.ttbz.org.cn/upload/file/20251226/6390235633372136276348626.pdf) says "首次接受狂犬病疫苗接种的犬只应为3 月龄以上健康犬" and "妊娠期犬只暂缓接种，待分娩2 周以后再补免". The final text was not read.
- CVMA core/non-core vaccination guideline for dogs and cats: Not found.
- 中国畜牧兽医学会小动物医学分会 vaccination guideline or consensus: Not found.
- **Inference:** Chinese practice appears to rely on the WSAVA guideline, which has an official Chinese translation on wsava.org (translated by 爱猫医生, supported by 默沙东动物保健), plus product labels.

Vaccines in common use (trade and general press only, not a regulator list)

- Cats: Zoetis 妙三多, an inactivated FPV/FCV/FHV vaccine, was the only approved cat trivalent from 2011 until 2023. Domestic inactivated trivalents then cleared 农业农村部 emergency evaluation from Aug 2023 (for example 瑞普 "瑞喵舒"); a later trade article reports 8 domestic products on the market (北京日报 2023-09-22, https://xinwen.bjd.com.cn/content/s650cd352e4b0d5eec4f6eba5.html ; 证券时报, https://www.stcn.com/article/detail/1090186.html).
- Dogs: imported brands (硕腾, 梅里亚/勃林格殷格翰, 英特威, 维克, 海博莱) were reported to hold "近九成" of the pet vaccine market; a domestic 犬五联 has existed since 2000 (trade article, low authority, https://zhuanlan.zhihu.com/p/652900974).
- A Beijing district agriculture notice describes local practice: multivalent vaccine (四联/六联/八联) from 45–60 days old, three doses 3 weeks apart; rabies at 3 months or older; yearly boosters (北京市农业农村局, https://nyncj.beijing.gov.cn/nyj/snxx/gqxx/744104560/index.html).
- **Inference:** annual boosters and China's inactivated cat trivalents differ from WSAVA's "no more frequently than every 3 years", which applies to modified-live core vaccines. The app should show both and defer to the vet and the product label.
- Whether FeLV or leptospira vaccines are registered in China, and an official registered-product list: Not found.

## 5. Parasite control

### 5.1 ESCCAP (European Scientific Counsel Companion Animal Parasites)

- **GL1 Worm Control in Dogs and Cats**, 7th edition, June 2025, ISBN 978-1-913757-67-0: https://www.esccap.org/uploads/docs/ag51r456_0778_ESCCAP_GL1__English_2026_v23.pdf (landing page https://www.esccap.org/guidelines/gl1). It supersedes the 2017–2021 editions and is the current edition as of 2026-12-26.
- **Fact sheets, 2025 (v8):** dogs https://www.esccap.org/uploads/docs/k37pvjys_0778_ESCCAP_GL1__Worm_Management_Scheme_Fact_Sheet__Dogs_v8.pdf ; cats https://www.esccap.org/uploads/docs/8ra0787s_0778_ESCCAP_GL1__Worm_Management_Scheme_Fact_Sheet__Cats_v8.pdf
- **GL3 Control of Ectoparasites**, 7th edition, January 2022, ISBN 978-1-913757-15-1: https://www.esccap.org/uploads/docs/cgqtqpf1_0720_ESCCAP_GL3__English_v19_1p.pdf
- **GL5 Control of Vector-Borne Diseases:** listed as 3rd edition, March 2019 in an ESCCAP document snippet. Not opened; check for a newer edition.
- **Terms (GL1 2025, p.2):** "© ESCCAP 2006–2025 All rights reserved. This publication is made available subject to the condition that any redistribution or reproduction of part or all of the contents in any form or by any means, electronic, mechanical, photocopying, recording or otherwise is with the prior written permission of ESCCAP." Also: "This publication may only be distributed in the covers in which it is first published unless with the prior written permission of ESCCAP." The same wording was read in the GL3 2015 edition; the GL3 2022 copyright page was not separately read.
- **Reading:** cite and link only. Do not bundle the PDFs, flowcharts or text in the app or repository without written permission. Inference: the intervals themselves are facts and can be restated in our own words with a citation.
- **Cite:** ESCCAP. Worm Control in Dogs and Cats. Guideline 01, 7th ed., June 2025. www.esccap.org.

Recorded values (GL1 2025 text and v8 fact sheets):

- **Puppies:** "Puppies should be treated with appropriate anthelmintics from 14 days old. The treatment should then be repeated fortnightly until two weeks after weaning and, depending on infection risks, monthly treatments carried out up to six months of age."
- **Kittens:** "fortnightly treatment can begin at three weeks of age and be repeated fortnightly until two weeks after weaning. If there is an ongoing increased risk of infection (e.g. free roam), monthly treatments should be carried out up to 6 months of age."
  - Discrepancy inside ESCCAP: the cats v8 fact sheet says "every 2 weeks until weaning". Both recorded.
- **Adult dogs:**
  - Risk Group A (lives indoors): "Treat 1–2 times a year against intestinal nematodes or carry out faecal examination and treat according to findings".
  - Risk Group B (regular outdoor access): "Treat 4 times a year against intestinal nematodes".
  - Risk Group C: "Treat 4–12 times a year against intestinal nematodes and lungworms" and "Treat 4–12 times a year against tapeworms".
  - Risk Group D: "Treat 4–12 times a year against intestinal nematodes and lungworms" and "Treat 12 times a year against tapeworms".
  - The exact branching criteria separating C from D: Not found. They involve slug/snail/grass eating and hunting/raw meat, but the flowchart is an image; verify visually.
- **Adult cats:**
  - Risk Group A ("lives exclusively indoors or only has access to a fenced-in patio or garden"): 1–2 times a year against intestinal nematodes.
  - Risk Group B (free to roam): "Treat 4–12 times a year against intestinal nematodes" and "Treat 4–12 times a year against tapeworms".
- **Unknown risk:** "the dog should be dewormed or faeces examined at least 4 times a year… Studies have shown that 1–3 annual dewormings do not provide sufficient protection." The cat sheet adds: "Deworming every 3 months does not necessarily prevent patent infections."
- **Monthly treatment** "is recommended in risk scenarios, for example when the pet shares a house with small children and has frequent risk of infection".
- **Raw-fed dogs:** "should be treated for tapeworms every 4 weeks" (fact sheet). In *Echinococcus granulosus* areas with offal access: "at least every six weeks" (GL1).
- **Heartworm, endemic areas:** macrocyclic lactones "at monthly intervals (or according to the corresponding package insert) during the mosquito season and for a 30-day period after the end of the mosquito season".
- **Fleas (GL3 2022):** "flea infestation can occur throughout the year, thus year-round flea control might be necessary."
- **Ticks (GL3 2022, §2.5):** "Tick prophylaxis should cover the entire period during which ticks are active." For regular risk: constant protection "at least during the 'tick season'". For ongoing reinfestation risk: "throughout the year". Specific intervals are "according to product label recommendations".

### 5.2 CAPC (Companion Animal Parasite Council, US)

- General Guidelines, "Last updated · April 2025": https://capcvet.org/guidelines/general-guidelines
- Heartworm, "Last updated · January 2026": https://capcvet.org/guidelines/heartworm
- Fleas (one species section shows "Last updated · September 2017"): https://capcvet.org/guidelines/fleas
- Ticks (date not captured): https://capcvet.org/guidelines/ticks
- **Terms** (https://capcvet.org/terms-of-use, II.1.B): "You may not modify, copy, reproduce, republish, upload, post, transmit or distribute in any way any material… from the Website. You may use the Website for your personal, non-commercial use only". Clause G bars "commercial or other unauthorized use… except as permitted by the US Copyright Law". © 2026 CAPC, all rights reserved.
- **Reading:** cite and link only; no bundling of text or prevalence maps; written permission needed otherwise.
- **Cite:** Companion Animal Parasite Council. General Guidelines for Dogs and Cats. Updated April 2025. capcvet.org.

Recorded values:

- "Administer year-round broad-spectrum parasite control with efficacy against heartworm, intestinal parasites, fleas, and ticks."
- "Administer anthelmintic treatment to puppies and kittens starting at 2 weeks of age and repeating every 2 weeks until regular broad-spectrum parasite control begins."
- If year-round control cannot be maintained: "starting at 2 weeks of age, repeating every 2 weeks until 2 months of age, monthly until 6 months of age, and quarterly thereafter"; "Treat all adult pets four times a year with a broad-spectrum anthelmintic".
- Faecal examinations: "at least four times during the first year of life… For healthy adult animals… at least two times per year".
- Preventive physical examinations: "at least every 6 to 12 months". "Conduct annual heartworm testing in dogs".
- Heartworm: "All dogs, regardless of their lifestyle, should be on year-round heartworm prevention"; the same sentence for cats. Starting age on the CAPC page: Not found.
- Fleas and ticks: "All dogs [cats] should be treated year-round and throughout their life with flea control products"; "CAPC supports year-round use of tick-control products on pets."

CAPC and ESCCAP differ: CAPC starts kittens at 2 weeks, ESCCAP at 3 weeks. CAPC wants year-round monthly broad-spectrum control for all pets; ESCCAP is risk-based (1–2 to 12 times a year). On heartworm, CAPC and AHS say year-round; ESCCAP says mosquito season plus 30 days.

### 5.3 TroCCAP (Tropical Council for Companion Animal Parasites; relevant to South and Southeast Asia and southern China)

- Canine endoparasites, 2nd edition, March 2019: https://www.troccap.com/2017press/wp-content/uploads/2019/05/TroCCAP_Canine_Endo_Guidelines_English_Ver2.pdf
- Feline endoparasites, 2nd edition, March 2019: https://www.troccap.com/2017press/wp-content/uploads/2019/06/TroCCAP_Feline_Endo_Guidelines_English_Ver2.pdf
- Official Simplified Chinese translations: https://www.troccap.com/2017press/wp-content/uploads/2019/09/TroCCAP_Canine_Endo_Guidelines_Chinese.pdf (the feline translation sits in the same folder as TroCCAP_Feline_-Endo_Guidelines_Chinese.pdf).
- Web version: https://www.troccap.com/canine-guidelines/general-considerations-canine
- Newer edition: Not found; the web pages carry the same text.
- **Terms (PDF front matter):** "First published by TroCCAP © 2017 all rights reserved. This publication is made available subject to the condition that any redistribution or reproduction of part or all of the content in any form or by any means… is with the prior written permission of TroCCAP."
- **Reading:** cite and link only; permission needed to bundle, including the Chinese translation.
- **Cite:** TroCCAP. Guidelines for the diagnosis, treatment and control of canine [feline] endoparasites in the tropics. 2nd ed., March 2019.

Recorded values:

- **Dogs:** "Puppies should be dewormed fortnightly until 8 weeks of age… and then monthly thereafter. Adults dogs should be dewormed monthly." Roundworm section: treat "at 2 weeks of age… and then every 2 weeks until 8 weeks of age." Faecal testing: "at least once every 3 months".
- **Dog heartworm:** "Chemoprophylaxis with a macrocyclic lactone should commence as early as possible (6-8 weeks of age)… Dogs should be tested for heartworm on an annual basis".
- **Cats:** "kittens need to be treated for ascarids at 3 weeks of age and fortnightly thereafter until 10 weeks of age"; where outdoors and contaminated, "starting at 2 weeks of age and then every 2 weeks until they are at least 10 weeks old". The body text says "Thereafter, all cats should be treated monthly"; the general bullet says "Cats should be dewormed regularly (cats living in catteries, free roaming, outdoor cats… should be dewormed monthly)". Testing: "two times a year". "Monthly heartworm prophylaxis is recommended in areas where canine infection is endemic."
- TroCCAP ectoparasite guidance: Not found (not searched in depth).

### 5.4 American Heartworm Society (AHS)

- Canine Guidelines, "Revised 2024": https://www.heartwormsociety.org/images/AHS_Canine_Guidelinesweb22NOV2024.pdf
- Summary: https://www.heartwormsociety.org/images/pdf/Canine-Guidelines-Summary.pdf
- Terms: "© 2024 American Heartworm Society"; explicit reuse terms Not found. Reading: cite and link only.
- Values:
  - "Puppies must be started on prevention consisting of a ML as early as possible, no later than 8 weeks of age."
  - "annual screening for all dogs over 7 months of age with both an antigen and a microfilaria test".
  - Summary: "AHS recommends year-round administration of chemoprophylactic drugs"; options "administered monthly either orally or topically, or parenterally at 6-month intervals".
- AHS feline guidelines: not read.

## 6. Vital signs and warning signs

### 6.1 Normal ranges

MSD/Merck Veterinary Manual reference tables (Merck & Co.; adapted from Dukes' Physiology of Domestic Animals, 12th ed., 2004; copyright 2026):

| Measure | Dog | Cat | Table URL |
|---|---|---|---|
| Rectal temperature | 37.5–39.2 °C (99.5–102.5 °F) | 38.1–39.2 °C (100.5–102.5 °F) | https://www.msdvetmanual.com/multimedia/table/normal-rectal-temperature-ranges |
| Resting heart rate | 70–120 bpm | 120–140 bpm | https://www.msdvetmanual.com/multimedia/table/resting-heart-rates |
| Resting respiratory rate | 18–34 breaths/min | 16–40 breaths/min | https://www.msdvetmanual.com/multimedia/table/resting-respiratory-rates |
| Urine volume | 20–100 mL/kg/day | 10–20 mL/kg/day | https://www.msdvetmanual.com/multimedia/table/urine-volume-and-specific-gravity |

MSD gives no breakdown by dog size or age.

Other sources read:

- **AAHA** "Recognizing Respiratory Distress in Pets" (handout, 2024): "A normal temperature for dogs is 101.0 to 102.5° Fahrenheit or 38.3 to 39.2° Celsius"; "The normal number of breaths at rest is 15-30 per minute. Anything continuously over 40-60 breaths per minute is concerning"; "A panting cat is struggling to breathe and should be considered a medical emergency." https://www.aaha.org/wp-content/uploads/2024/05/Respiratory-distress-in-pets.pdf
- **Cornell Feline Health Center**, "Pets Get Heart Disease Too" (year not captured): "The normal resting respiratory rate for cats is between 15 and 30 breaths per minute" (same sentence for dogs); "Respiratory rates above 35 breaths per minute in either species should prompt consultation with a veterinarian." https://www.vet.cornell.edu/departments-centers-and-institutes/cornell-feline-health-center/health-information/cat-health-news/pets-get-heart-disease-too
- **Cardiac Education Group** owner handout (© 2015): "all dogs and cats, with or without heart disease, have a breathing rate of between 15-30 breaths every minute"; "Resting/sleeping breathing rates that are consistently greater than approximately 30 per minute are considered to be increased and abnormal." Method: count for 30 seconds and multiply by 2; cats must not be purring. https://cardiaceducationgroup.org/wp-content/uploads/2015/09/CEG_resp-rate_handout_FINAL-1.pdf
- **ACVIM feline cardiomyopathy consensus** (Luis Fuentes et al., J Vet Intern Med 2020;34:1062): "It is recommended that owners monitor the cat's resting or sleeping respiratory rate with the goal of maintaining the respiratory rate <30 breaths/min (LOE medium)." https://onlinelibrary.wiley.com/doi/10.1111/jvim.15745
- **ACVIM MMVD consensus** (Keene et al., J Vet Intern Med 2019;33:1127): "identification of increases in resting respiratory rate above normal baseline has the best predictive value for impending clinical decompensation". A numeric 30/min threshold in the passages read: Not found. Licence: "open access article under the terms of the Creative Commons Attribution-NonCommercial License" (CC BY-NC, so text and figures are not reusable commercially without permission). https://onlinelibrary.wiley.com/doi/10.1111/jvim.15488
- **Rishniw et al.**, Res Vet Sci 2012;93:965–969 (abstract): "apparently healthy adult dogs generally have SRRmean <30 breaths/min and rarely exceed this rate at any time"; no dog had a mean above 23. https://www.sciencedirect.com/science/article/abs/pii/S0034528811005030
- **Cats:** Ljungvall et al. 2014 was not read directly. Porciello et al. 2016 summarises it as "most healthy cats and cats with subclinical heart disease have average SRR <30 breaths/min and rarely exceed 40". https://www.sciencedirect.com/science/article/pii/S109002331500341X

Differences to keep visible in the app:

- MSD awake resting respiratory rate (dog 18–34, cat 16–40) versus home resting/sleeping 15–30 (Cornell, CEG, AAHA).
- Alert threshold: >30 consistently (CEG, ACVIM cats) versus >35 (Cornell) versus >40–60 continuous (AAHA).
- Dog temperature lower bound: 37.5 °C (MSD) versus 38.3 °C (AAHA).
- Inference: use the sleeping rate (under 30, consistent, counted repeatedly) for the owner-facing check, citing CEG and ACVIM, and show MSD as the awake reference.

### 6.2 Water intake and polydipsia

- **MSD/Merck Veterinary Manual:** numeric polydipsia threshold on the pages read: Not found.
- **Today's Veterinary Practice**, "A Stepwise Diagnostic Approach to Polyuria and Polydipsia" (year not captured): "Polydipsia and polyuria are defined as water intake that exceeds 100 mL/kg per day and urine output that exceeds 50 mL/kg per day, respectively." No separate cat figure. https://todaysveterinarypractice.com/internal-medicine/companion-animal-polyuria-and-polydipsia
- **WSAVA 2015 Congress proceedings** (via VIN, search snippet): "Water consumption exceeding 100 ml/kg or urine production exceeding 50 ml/kg body weight per day is considered abnormal… established in laboratory-reared dogs… to be used only as guidelines." https://www.vin.com/apputil/content/defaultadv1.aspx?pId=14365&meta=vin&id=7259430
- **dvm360**, "The ins and outs of polyuria and polydipsia" (author and year not captured): "Normal water consumption usually will not exceed approximately 90 ml/kg/day in dogs, or 45 ml/kg/day in cats. Water consumption of greater than 90 ml/kg/day by dogs or 45 ml/kg/day by cats is evidence of polydipsia." Maintenance water: dogs 140 × (kg)^0.75, cats 80 × (kg)^0.75. https://www.dvm360.com/view/ins-and-outs-polyuria-and-polydipsia
- **Zoetis PU/PD brochure 2026** (search snippet only): ">100 ml/kg per day in dogs; >50 ml/kg per day in cats".
- **Two values recorded:** dogs >100 or >90 mL/kg/day; cats >50 or >45 mL/kg/day. The cat figures rest on trade-press and manufacturer sources; a textbook primary was not read.

### 6.3 Red-flag signs (urgent veterinary visit)

- **Male cat straining to urinate:**
  - Cornell Feline Health Center, FLUTD: "Urethral obstruction is a true medical emergency… The time from complete urinary obstruction until death may be less than twenty-four to forty-eight hours"; "Male and neutered male cats are at greater risk". https://www.vet.cornell.edu/departments-centers-and-institutes/cornell-feline-health-center/health-information/feline-health-topics/feline-lower-urinary-tract-disease
  - International Cat Care: "if your cat is trying and failing to pass urine, or only passing very small amounts of urine, this is an emergency". https://icatcare.org/articles/feline-lower-urinary-tract-disease
- **Bloat/GDV:**
  - Merck Veterinary Manual: "nonproductive retching, hypersalivation, and restlessness. Acute or progressive abdominal distention"; "acute, life-threatening… Immediate medical and surgical intervention is required." https://www.merckvetmanual.com/digestive-system/surgical-problems-of-the-gastrointestinal-tract-in-small-animals/gastric-dilation-and-volvulus-in-small-animals
  - Cornell Riney Canine Health Center lists non-productive retching, drooling, panting, bloated and painful abdomen, restlessness, pale gums, collapse. https://www.vet.cornell.edu/departments-centers-and-institutes/riney-canine-health-center/canine-health-topics/gastric-dilatation-volvulus-gdv-or-bloat
- **Breathing:** AAHA: "Consider sustained breathing trouble in pets an emergency." International Cat Care: "collapse or laboured, open-mouth breathing require immediate veterinary attention" (https://icatcare.org/articles/physical-health). CEG: a raised resting rate plus other signs "may represent an emergency".
- **Seizures** (AVMA first-aid page, search snippet): go immediately for "Two or more seizures in a 24-hour period", "A seizure that lasts longer than 5 minutes", or "Seizure activity that doesn't stop".
- **Lilies and cats:** International Cat Care: "all species of Lilium (true lily) and Hemerocallis (day lily), are poisonous to cats… This is an emergency". https://icatcare.org/articles/lily-poisoning-in-cats
- **AAHA senior pet handout (2023):** seek immediate care "For dogs: retching but not throwing up anything, swelling in abdomen; For cats: not eating for more than 24 hours". https://www.aaha.org/wp-content/uploads/globalassets/02-guidelines/2023-aaha-senior-care-guidelines-for-dogs-and-cats/resources/aaha-senior-care-guidelines-your-senior-pet.pdf
- **AVMA "13 animal emergencies…":** the primary page could not be opened (https://www.avma.org/resources-tools/pet-owners/emergency-care lists it; the site blocked every fetch). Secondary pages quoting AVMA list the following. Treat this list as unverified until read on avma.org.
  - severe bleeding, or bleeding that does not stop within 5 minutes
  - choking, difficulty breathing, or nonstop coughing and gagging
  - bleeding from nose, mouth or rectum, coughing up blood, or blood in urine
  - inability to urinate or pass stool, or pain doing so
  - eye injuries
  - known or suspected poisoning
  - seizures or staggering
  - fractures, severe lameness, or inability to move a leg
  - obvious pain or extreme anxiety
  - heat stress or heatstroke
  - severe vomiting or diarrhoea (more than two episodes in 24 hours)
  - refusal to drink for 24 hours or more
  - unconsciousness

### 6.4 Toxic foods and plants, and terms of use

ASPCA Animal Poison Control

- Food list: https://www.aspca.org/pet-care/animal-poison-control/people-foods-avoid-feeding-your-pets
- Plant database, filterable by toxic to dogs or cats: https://www.aspca.org/pet-care/animal-poison-control/toxic-and-non-toxic-plants
- Food headings read: alcohol and yeast dough; chocolate, coffee and caffeine; avocado ("primarily a problem for birds, rabbits, donkeys, horses and ruminants"); citrus; grapes and raisins; onion, garlic and chives ("cats are more susceptible"); milk and dairy; macadamia nuts, other nuts, coconut; raw or undercooked meat, eggs and bones; xylitol; salt.
- Terms (https://www.aspca.org/about-us/copyright-and-reprint-policy): "You may not copy, reproduce, transmit, display, perform, distribute, alter, or otherwise use in whole or in part any of this Website's content including… data… for any other purpose without the permission of the ASPCA". Reprints are "on a case-by-case basis". Legal page: https://aspca.org/about-us/legal-information
- Reading: do not bundle or scrape the plant database or food text. Cite and link, or request reprint permission. Inference: build our own short list from several sources, in our own words.

Pet Poison Helpline (division of SafetyCall International)

- Poison list: https://www.petpoisonhelpline.com/poisons/
- Top 10: chocolate; grapes and raisins; garlic and onions; bromethalin; xylitol; ibuprofen; vitamin D3; marijuana; anticoagulant rodenticides; acetaminophen. https://www.petpoisonhelpline.com/pet-owners/basics/top-10-pet-poisons/
- Terms of use page: Not found (/terms-of-use/ returns 404). The footer reads "©2026 Pet Poison Helpline®" and pages carry "The content of this page is not veterinary advice."
- Reading: all rights reserved by default; cite and link only.

MSD/Merck Veterinary Manual

- Pet-owner "Food Hazards" (full review October 2020, last updated May 2026) covers avocado, bread dough, chocolate, macadamia nuts, raisins and grapes, xylitol. https://www.msdvetmanual.com/en/special-pet-topics/poisoning/food-hazards
- Professional pages give doses, for example macadamia signs "at 2.4 g/kg" and xylitol liver injury after "> 500 mg/kg".
- Terms (FAQ, https://www.merckvetmanual.com/resourcespages/faqs): "You may share content or post links to content in The Vet Manual. You should assume that everything you see or read on this website is copyrighted and you may not distribute, modify, transmit, reuse, repost, or use the content of the site for public or commercial purposes… without written permission."
- Permission requests: https://merckvetmanual.com/content/permissions. The MSD terms page defers to country sites: https://www.msdvetmanual.com/content/termsofuse
- Reading: cite and link only; do not copy tables. Inference: individual ranges are facts and the manual attributes them to Dukes' Physiology, so cite both.
- Cite: MSD Veterinary Manual, "Resting Heart Rates" (table), Merck & Co., accessed 2026-12.

Cornell, AAHA, International Cat Care, CEG, Today's Veterinary Practice

- Cornell terms page: Not found (footer "Cornell University ©2026"). The others carry ordinary copyright notices; no open licence was seen.
- Reading: cite and link only.

Nothing in sections 5–6 is openly licensed for bundling.

## 7. Pain, senior and end-of-life tools

In brief: only the Canine Brief Pain Inventory has published terms that allow free reproduction, and only verbatim, in English, and not sold. Every other instrument is "all rights reserved", permission-based or explicitly non-commercial. Reading: the safe first-release pattern is to cite and link the named instruments, and write original owner-observation checklists that route to a vet.

### 7.1 Feline Grimace Scale (FGS)

- **Publisher:** Steagall Laboratory, Université de Montréal. Official site https://www.felinegrimacescale.com ; official app "Feline Grimace Scale" (App Store id1596750830, "© 2021 Université de Montréal").
- **Contents:** acute-pain facial scale with five action units (ears, eyes, muzzle, whiskers, head), each scored 0 to 2, total 0 to 10.
- **Terms (FAQ footer, https://www.felinegrimacescale.com/faq, 2025):** "Feline Grimace Scale © Université de Montréal 2025 / © 2019 UNIVERSITE DE MONTREAL, ALL RIGHTS RESERVED."
- Third-party copies carry "Reproduced with permission from the Steagall Laboratory at the Université de Montréal" (Boehringer/Metacam PDF, 2023, https://metacam.co.uk/sites/default/files/2024-02/METACAM_Feline_Grimace_Scale.pdf). LOINC panel 106804-8 says "Used with permission" (https://loinc.org/106804-8/panel).
- The FAQ also says: "Some companies are advertising the use of the Feline Grimace Scale© for automated assessment of cats' emotions… Our laboratory does not have any relationship with these companies. We are currently working on an AI-powered FGS©".
- **Reading:** written permission needed to reproduce the images, wording or name in an app. Do not bundle or put in a public repository. Cite and deep-link to the official app or site. An AI feature that claims to score the FGS from a photo is exactly what the laboratory disclaims.
- **Recorded values:**
  - Scoring 0 = absent, 1 = "moderate appearance… or uncertainty", 2 = "obvious appearance" (permissioned Metacam reproduction).
  - Threshold: "rescue analgesia (scores ≥ 4/10)" (app Terms and Conditions at https://www.felinegrimacescale.com/phone-app, search excerpt; the page returned 404 on direct fetch).
  - FAQ: "If your scores are consistently equal or higher than 4… please contact your veterinarian."
  - Original paper abstract: "cut-off score was determined (total pain score > 0.39 out of 1.0)" (Evangelista et al., Sci Rep 9, 19128, 2019, https://www.nature.com/articles/s41598-019-55693-8, search excerpt).
  - FAQ limits: acute pain only ("should not be used for evaluation of chronic pain such as osteoarthritis"); do not score while sleeping, grooming, eating or playing; if the score is 3/10 but pain is suspected, "Reassess the cat in 15-20 minutes".
- **Cite:** Evangelista MC et al. Sci Rep 2019;9:19128; "Feline Grimace Scale © Université de Montréal".
- **Not found:** the article's own licence statement (nature.com returned 503), and any public licence or permission-request terms page.

### 7.2 Glasgow Composite Measure Pain Scale (CMPS-SF dogs; CMPS-Feline)

- **Publisher:** University of Glasgow, licensed to NewMetrica Ltd. Primary copy read: https://wsava.org/wp-content/uploads/2020/01/Canine-CMPS-SF.pdf (form © 2008).
- **Terms (on the form):** "© University of Glasgow 2008. Licensed to NewMetrica Ltd. Permission granted to reproduce for personal and educational use only. To request any other permissions please contact jacky.reid@newmetrica.com."
- Cover note: "Clinical trials and any other commercial use is subject to a separate licence".
- The form points to a Licence Agreement at http://www.newmetrica.com/cmps/noncommercial. That URL and newmetrica.com/acute-pain-measurement were unreachable (expired certificate / 404), so the licence text is Not found.
- **Reading:** a NewMetrica licence is needed for any app use. Do not bundle or put in a repository. Cite only. It is also a clinician-administered tool (lead walk, wound palpation), so a poor fit for owners.
- **Recorded values (CMPS-SF guidance page):** "30 descriptor options within 6 behavioural categories"; "maximum score for the 6 categories is 24, or 20 if mobility is impossible to assess"; "recommended analgesic intervention level is 6/24 or 5/20".
- **CMPS-Feline:** "recommended intervention level of 5 and above (out of a total possible score of 20)" (Reid et al., Vet Rec 2017, doi:10.1136/vr.104208, author version https://eprints.gla.ac.uk/134522/1/134522.pdf, search excerpt). Seven categories (Reid, Scott, Nolan, In Practice 2017, search excerpt). Licence text for the feline form: Not found. Inference: same NewMetrica regime.
- **Cite:** Reid J et al. Animal Welfare 2007;16(S):97-104 as commonly cited (not read); Reid J et al. Vet Rec 2017.

### 7.3 Colorado State University acute pain scales

- **Publisher:** CSU Veterinary Teaching Hospital. Primary: https://vetmedbiosci.colostate.edu/vth/wp-content/uploads/sites/7/2020/12/canine-pain-scale.pdf
- **Terms:** the only notice is "© 2006/PW Hellyer, SR Uhrig, NG Robinson". No licence is stated. A BSAVA book reproduces it "with permission from Peter Hellyer"; Boehringer's copy also carries the © line.
- **Reading:** permission needed, especially for the drawings and descriptor wording. Cite only.
- **Recorded values (canine PDF):** scores 0 to 4 plus an un-scored row for a sleeping animal ("Rescore when awake"). Three columns: Psychological & Behavioral, Response to Palpation, Body Tension. Body-tension labels read Minimal / Mild / Mild to Moderate / Moderate / Moderate to Severe, with "Reassess analgesic plan" on the upper three rows.
- **Not found:** feline PDF not opened; validation status not checked.

### 7.4 Helsinki Chronic Pain Index (HCPI)

- **Publisher:** A. Hielm-Björkman, University of Helsinki (DogRisk group). Validation paper: Hielm-Björkman AK, Rita H, Tulamo R-M, Am J Vet Res 2009;70:727-734 (AVMA).
- **Group page** (https://www.helsinki.fi/en/researchgroups/dogrisk-health-via-nutrition-epidemiology-and-disease-detection-dogs/about-the-group): "It consists of 11 questions that the owner answers"; "An easy-to-use form of the HCPI can be found in the app". The app links did not come through in the extract.
- **Terms:** no licence page found. A 2024 Italian validation paper calls it "a freely available owner-completed questionnaire" (Animals 2024;14:83, https://www.mdpi.com/2076-2615/14/1/83).
- **Reading:** "freely available" is not a licence. Ask the author for written permission before embedding the items; cite only until then.
- **Recorded values (Animals 2024, describing the original):** 11 questions on a 5-point descriptive scale; "answers are then tied to a value (0 to 4) and summed to give a total index, ranging from 0 to 44".
- **Not found:** cut-off score; official English item wording.

### 7.5 Canine Brief Pain Inventory (CBPI)

- **Publisher:** Dorothy Cimino Brown, via PennVet PennCHART. User guide (2017): https://www.vet.upenn.edu/wp-content/uploads/2025/04/canine-bpi-users-guide-2017-07.pdf. Portal: https://www.vet.upenn.edu/ryan-hospital/clinical-trials/pennchart
- **Terms (user guide, "Copyright and Terms of Use"):** "you are free to use it, in full and reproduce it without charge, providing that the following conditions are met":
  1. acknowledge by citing the reference;
  2. "the format, wording and order of the questions and responses cannot be changed";
  3. translation "only with the written consent of the copyright holder and must be appropriately validated";
  4. make others aware of the conditions;
  5. "The Canine BPI should not be sold in any form." © 2017 Dorothy Cimino Brown.
- **Reading:** the most permissive tool here. The English form can be implemented verbatim, with citation and the conditions shown.
  - A Chinese version needs written consent (a published validated translation may exist; not checked).
  - Do not put it behind a paywall or paid tier.
  - A public repository copy is plausible if the conditions travel with it, but the terms are not an open-source licence, so keep it out of code licensed for free modification, or ask.
- **Recorded values (user guide):**
  - Four severity items (worst, least, average, now), 0 = no pain to 10 = extreme pain; severity score = mean of the four.
  - Six interference items (general activity, enjoyment of life, rising to standing, walking, running, climbing), 0 = no interference to 10 = completely interferes; score = mean, usable "if… four of six" are completed.
  - One quality-of-life item (Poor to Excellent), not scored.
  - Individual treatment success: "reduction ≥ 2 in pain interference score and ≥ 1 in pain severity score".
- **Cite:** Brown DC et al. Am J Vet Res 2007;68:631-637; Brown DC et al. JAVMA 2008;233:1278-83.

### 7.6 LOAD (Liverpool Osteoarthritis in Dogs)

- **Publisher:** University of Liverpool, exclusive distribution by Elanco. Terms page read in full: https://my.elanco.com/en_gb/product-support/pet/the-liverpool-osteoarthritis-in-dogs-load-questionnaire-access
- **Terms:**
  - Download "intended only for animal healthcare professionals".
  - Licence "in connection with animal care or animal health education or research only by AHPs and for non-commercial purposes".
  - 4.1: "users… must not publish or make available the LOAD Questionnaires document or its constituent questions in any form, including… websites".
  - 5.3: no alteration.
  - Client portals must be "access protected/not open access".
- **Reading:** avoid. A consumer app or public repository is expressly outside the licence. Mention by name and link only.
- **Recorded values:** 13-item instrument, item scores summed (Elanco US instructions PDF, search excerpt). Severity bands: Not found.

### 7.7 Feline Musculoskeletal Pain Index (FMPI) and CSOM

- **Publisher:** NC State CVM, Translational Research in Pain. https://cvm.ncsu.edu/fmpi and https://cvm.ncsu.edu/translational-research-in-pain/clinical-metrology-instruments
- **Terms:** "This questionnaire is copyrighted to the Translational Research in Pain, North Carolina State University, College of Veterinary Medicine. You are free to use it following permission, provided you answer a few questions."
- **Reading:** permission needed (request form). Do not bundle or put in a repository without it. Non-English versions go through the lab.
- **Recorded values:** the original FMPI has 17 items (WSAVA chronic-pain sheet https://wsava.org/wp-content/uploads/2020/01/Chronic-Pain_Cats.pdf, search excerpt); the short form has 9 items (NCSU page https://cvm.ncsu.edu/cprec/pain-assessment-tools, search excerpt). Scoring bands: Not found.
- **CSOM (Client Specific Outcome Measures):** the NCSU page describes owner-chosen activities, "currently recommended scale from 5=impossible to 1=no problem", total "across the 3 activities", tracked as change from baseline. Forms are on request.
  - Inference: tracking owner-chosen activities over time is a method, not protected wording, and suits an app if implemented with original text and a citation (Lascelles et al.).

### 7.8 Canine cognitive dysfunction scales

- **CCDR:** Salvin HE, McGreevy PD, Sachdev PS, Valenzuela MJ. Vet J 2011;188:331-336, doi:10.1016/j.tvjl.2010.05.014 (Elsevier). 13 behavioural items (abstract, https://www.wellbeingintlstudiesrepository.org/neurol/2).
  - Threshold: "Scores of 50 or higher were considered to be CCD" (https://pmc.ncbi.nlm.nih.gov/articles/PMC4937160, search excerpt). The Lap of Love reproduction prints "0-39 = Normal 40-49 = At risk 50+ = CCD".
  - Licence: Not found. Inference: journal copyright, so permission is needed to reproduce the items.
- **CADES:** Madari A et al. Appl Anim Behav Sci 2015;171:138-145 (Elsevier). 17 items in four domains (spatial orientation, social interaction, sleep-wake cycles, house soiling), total 0 to 95.
  - Stages: normal 0-7, mild 8-23, moderate 24-44, severe 45-95 (https://pmc.ncbi.nlm.nih.gov/articles/PMC11149356 for structure; a 2025 Appl Anim Behav Sci paper and the Hill's "Canine Cognitive Assessment Tool", https://www.hillsvet.com/content/dam/cp-sites-aem/hills/hills-vet/en_us/pdf/cogntive-assessment-tool-editable-version.pdf, for bands; search excerpts).
  - Licence: Not found. Inference: permission needed.
- **DISHAA:** Purina Institute, created by Dr Gary Landsberg. https://www.purinainstitute.com/sites/default/files/2024-02/DISHAA-Assessment-Tool.pdf (form code VET0938A-0517).
  - Six categories: Disorientation, social Interactions, Sleep/wake cycles, Housesoiling/learning/memory, Activity, Anxiety.
  - "Score as 0=none, 1=mild, 2=moderate, 3=severe"; signs "that have arisen or progressed since 8 years of age".
  - "A score of 4-15 is consistent with mild, 16-33 is moderate, and >33 is severe CDS."
  - The form lists 18 signs (counted during this research; Inference: maximum 54).
  - The PDF has no reuse licence, only "Purina trademarks are owned by Société des Produits Nestlé S.A." Purina Institute site terms: Not found. Reading: permission needed; cite and link.

### 7.9 Quality-of-life tools

- **Villalobos HHHHHMM:** A. Villalobos; scale format from *Canine and Feline Geriatric Oncology* (Blackwell/Wiley, 2007); original concept in Veterinary Practice News, 09/2004.
  - Copy read: https://www.animalhealthfoundation.org/downloads/Quality%20of%20Life%20Scale.pdf, which states "provided with permission from Dr. Villalobos & Wiley-Blackwell". Clinician's Brief copy: "Adapted… with permission."
  - Reading: permission from the author and Wiley is needed for the wording. Cite only.
  - Values: seven criteria (Hurt, Hunger, Hydration, Hygiene, Happiness, Mobility, More good days than bad), each 0-10 with 10 ideal; "A total over 35 points represents acceptable life quality to continue with pet hospice (Pawspice)."
  - The author's own site was not opened.
- **Lap of Love:** https://www.lapoflove.com/how-will-i-know-it-is-time/Lap-of-Love-Quality-of-Life-Scale.pdf (2024-11).
  - Terms on every sheet: "Content may not be reproduced without written consent from Lap of Love Veterinary Hospice."
  - Reading: avoid without consent; link only.
  - Values: items scored 0-2. Pet scale: "0-8: Quality of life is most likely adequate"; "9–16: Quality of life is questionable and medical intervention is suggested"; "17-32: Quality of life is a definite concern". Family-concerns scale: 0-4, 5-9, 10-16.
- **Ohio State "How Do I Know When it's Time?" / "How Will I Know?":** OSU Veterinary Medical Center, Honoring the Bond. Current booklet (rev. Mar 2024): https://vmc.vet.osu.edu/sites/default/files/documents/how-will-i-know_rev_mar2024ms_0.pdf. Survey form seen only via third-party copies (for example https://www.lsu.edu/vetmed/veterinary_hospital/quality_of_life_assessment.pdf).
  - Structure: about 25 "My pet…" statements, each rated 1 (Strongly Agree/All the Time) to 5 (Strongly Disagree/Never), plus two overall items.
  - Total-score cut-off: Not found (none seen).
  - Licence: Not found. LSU reuses it with "Credit for this form goes to The Ohio State University Veterinary Medical Center." Reading: ask OSU; cite and link.

## 8. Care frequency guidance

### 8.1 Dental

- **WSAVA Global Dental Guidelines.** A 2026 edition exists (Niemiec et al., J Small Anim Pract 2026, https://onlinelibrary.wiley.com/doi/10.1111/jsap.70057). It supersedes the first edition, which WSAVA dates to 2019 (https://wsava.org/updates/advancing-dental-care-worldwide-our-updated-global-dental-guidelines-are-here).
  - 2026 text: "once a day is ideal, as this level of care is required to stay ahead of plaque formation. For patients with established periodontal disease, daily brushing is required to maintain oral health, and twice daily may be recommended".
  - 2026 key point: "Daily homecare is recommended since plaque accumulates in 24 hours after cleaning."
  - First edition (https://wsava.org/wp-content/uploads/2020/01/Dental-Guidleines-for-endorsement_0.pdf): "every other day brushing was not found to be effective at gingivitis control… Three days a week is considered the minimum frequency for patients in good oral health… Brushing once a week is not considered sufficient".
  - The three-days sentence was not seen in the 2026 excerpts read, so whether it was kept is Not found.
  - Licence: the Wiley licence line was Not found; wsava.org/terms-conditions returned 404. Reading: cite and link; restate facts in our own words.
- **AAHA 2019 Dental Care Guidelines** (JAAHA 2019; https://www.aaha.org/public_documents/guidelines/aaha_dental_guidelines.pdf ; section https://www.aaha.org/resources/2019-aaha-dental-care-guidelines-for-dogs-and-cats/preventing-periodontal-disease).
  - "A true dental prophylaxis… is recommended by 1 yr of age for cats and small- to medium-breed dogs, and by 2 yr of age for larger-breed dogs."
  - "A 6 mo awake oral health exam is appropriate."
  - Owner page (https://www.aaha.org/resources/your-pets-dental-care/): "Most pets need a professional dental cleaning every 1-2 years"; "Brushing your pet's teeth daily is the best way to help reduce plaque accumulation."
  - The 2013 edition (https://www.aaha.org/PublicDocuments/Dental_Guidelines.pdf) said the gold standard is brushing "either once or twice daily".
  - Terms: AAHA copyright as in section 3.1. Reading: cite only.
- **AVDC** (owner site https://afd.avdc.org ; FAQ https://afd.avdc.org/faqs-about-pet-dental-cleanings): "Daily brushing remains the gold standard"; "Dogs and cats should have a veterinary dental cleaning annually starting at age two, or sooner". Terms: Not found.
- **VOHC:** accepted-product tables for dogs and cats are PDFs on vohc.org, revised often (versions dated February and March 2026 seen, for example https://vohc.org/wp-content/uploads/2026/03/VOHCAcceptedProductsTable_Cats-3-26-26.pdf). Site terms: Not found. Reading: do not bundle the list (it goes stale and contains brand names; "VOHC®" is a registered mark). Link to vohc.org and say "look for the VOHC seal".
- **Conflict recorded:** AAHA says a cleaning by 1 year (cats, small and medium dogs) or 2 years (large dogs), then at an individual interval. AVDC says annually from age two. AAHA's owner page says every 1-2 years.

### 8.2 Grooming, bathing, nails

- **PDSA** (https://www.pdsa.org.uk/pet-help-and-advice/looking-after-your-pet/all-pets/grooming-pets ; cat health page; dental disease in dogs page).
  - Long-haired dogs "will need brushing daily"; some breeds need coats trimmed or stripped "around 4-6 times a year".
  - Long-haired cats daily; "Brush a short-haired cat twice a week" (the grooming page says "a few times a week").
  - Teeth "Ideally… brushing daily"; "regular daily brushing or at least three times a week".
  - Dogs "can generally wear their nails down naturally… some may need them clipped regularly". Healthy young cats "shouldn't need their nails clipping"; senior cats' paws "checked weekly".
  - Terms (https://www.pdsa.org.uk/terms-conditions/pdsa-terms-conditions): "you may only do so for your own personal use and provided that you fully acknowledge that PDSA is the source… Commercial use is not permitted unless you have gained written authorisation from PDSA." Reading: cite and link only.
- **ASPCA** (https://www.aspca.org/news/home-pet-grooming-top-tips-and-recommendations ; flyer https://www.aspca.org/sites/default/files/upload/images/pet_grooming_tips_flyer.pdf).
  - "bathing your dog at least once every three months"; flyer: "Bathe most dogs about once every three months. Bathing too often can cause skin irritation"; "Cats usually do not need bathing".
  - "Long-haired cats and dogs should be brushed daily"; smooth short coats "brush once a week".
  - Dog nails trimmed "when they just about touch the ground"; "A nail-trimming every ten days to two weeks is recommended for cats".
  - Terms (https://www.aspca.org/about-us/legal-information): "You must not copy, download, reproduce, republish… for any purpose without the ASPCA's express written permission". Reading: cite only.
- **AKC** (https://www.akc.org/expert-advice/vets-corner/trimming-dogs-nails): "Most dogs need nail trims every three to four weeks, but frequency depends on activity level and how quickly the nails grow."
  - Terms (https://www.akc.org/terms-of-use/): view "for personal, non-commercial purposes"; no reproduction; no "data mining, robots, spiders". Reading: cite only; do not scrape breed pages.
- **Conflict recorded:** cat nails every 10-14 days (ASPCA) against "shouldn't need clipping" for healthy young cats (PDSA).
- **Not found:** RSPCA, AVMA and AAHA grooming frequencies (not opened); AKC bathing interval.

### 8.3 Exercise

- **PDSA** (https://www.pdsa.org.uk/pet-help-and-advice/looking-after-your-pet/puppies-dogs/how-much-exercise-does-your-dog-need): "Some breeds need a minimum of one to two hours of exercise per day, but others, such as working breeds need significantly more"; "Most dogs need at least 1-2 walks per day".
  - Breed pages give "Minimum exercise (per day)": Yorkshire Terrier 30 minutes; Parson Russell Terrier 1 hour; English Springer Spaniel 2 hours.
  - Age-specific figures: Not found.
- **The Royal Kennel Club** (the UK Kennel Club's site now brands itself this way; https://thekennelclub.org.uk/search/breeds-a-to-z). Breed pages use banded fields: Exercise (for example "Up to 1 hour per day", "More than 2 hours per day") and Grooming ("Once a week", "More than once a week", "Every day"); the full band list was not captured.
  - Examples read: Afghan Hound, more than 2 hours, groom every day; Beagle, up to 1 hour, once a week; Border Terrier, up to 1 hour, more than once a week; Australian Cattle Dog, more than 2 hours, once a week.
  - Terms (https://www.royalkennelclub.com/policies/terms-and-conditions): "You must not use any part of the materials on this site for commercial purposes without obtaining a licence"; no storing "via screen-scraping or otherwise" without written permission.
  - Reading: do not bundle or scrape; cite and link, or seek a licence.
- **AKC exercise by group or age:** Not found.

### 8.4 Litter boxes

- **AAFP/ISFM house-soiling guidelines** (Carney et al., J Feline Med Surg 2014;16:579-598, doi:10.1177/1098612X14539092, "© ISFM and AAFP 2014"; landing page https://catvets.com/resource/aafp-isfm-house-soiling-guidelines). PubMed notes the text was amended in 2018 (https://pubmed.ncbi.nlm.nih.gov/29734854). Text read via a hosted copy of the JFMS PDF (felinevetfriends.nl); SAGE and PMC blocked direct reads.
  - "Households with a single cat should have two litter boxes in two separate locations. In multi-cat households, the historical rule of thumb is to have at least one more litter box than the total number of cats, although this is not an absolute requirement."
  - "At least one litter box should be placed at each level of a multi-level home."
  - Size (amended wording): "a rectangular litter box that is 1.5 times the length of the cat from nose to base of tail; in one study, adult cats preferred a box that was 34 × 15 inches (86 × 39 cm) over a smaller one."
  - Litter "to a depth of at least 1.25 inches (3 cm)".
  - "Remove waste a minimum of once a day and add litter as needed. Wash the litter box every 1–4 weeks. Some behaviorists feel that weekly washing and replacing the litter is optimal."
- **AAFP/ISFM Feline Environmental Needs Guidelines** (Ellis et al., JFMS 2013, article starts p. 219, doi:10.1177/1098612X13477537, "© ISFM and AAFP 2013"; https://catvets.com/wp-content/uploads/2024/01/EnvironmentalNeedsGLS.pdf).
  - Five pillars. Pillar 2: "A cat should have a choice for each resource; for example, a minimum of two resting areas, two feeding areas and two toileting areas." This was reassembled from a garbled PDF extraction, so verify against the PDF.
  - Play-session frequency: Not found.
- **International Cat Care** (https://icatcare.org/articles/choosing-a-litter-tray-for-your-cat): "one litter tray per cat, plus at least one extra"; "scooped out at least twice a day and completely cleaned out and washed… every 2-4 weeks if you are using clumping litter, and weekly if you are using non-clumping litter." Terms: as in section 3.4.
- **Conflict recorded:** scooping at least once daily (AAFP/ISFM) against at least twice daily (International Cat Care).
- **Licence:** an AAFP release says guidelines "are free to access and download from guidelines.jfms.com". That is free to read, not a reuse licence; no Creative Commons licence was seen. Reading: cite and link; restate the numbers in our own words.

## 9. Breed identification technology

### 9.1 What Apple's frameworks offer (checked against developer.apple.com on 2026-12-26)

- **Vision, animal detection.** `VNRecognizeAnimalsRequest` ("A request that recognizes animals in an image", iOS 13.0+) and its Swift successor `RecognizeAnimalsRequest` (iOS 18.0+). The `RecognizeAnimalsRequest.Animal` enumeration has exactly two cases: `case cat` ("An animal identifier for cats.") and `case dog` ("An animal identifier for dogs."). It detects and locates cats and dogs; it does not name breeds.
  - https://developer.apple.com/documentation/vision/vnrecognizeanimalsrequest
  - https://developer.apple.com/documentation/vision/recognizeanimalsrequest
  - https://developer.apple.com/documentation/vision/recognizeanimalsrequest/animal
- **Vision, general image classification.** `ClassifyImageRequest` (iOS 18.0+; "A request to classify an image") returns `ClassificationObservation` values from a fixed label set exposed through `supportedIdentifiers`. Whether that label set contains any breed names: Not found (the documentation does not list the labels; it needs a device run that prints `supportedIdentifiers`). https://developer.apple.com/documentation/vision/classifyimagerequest
- **Visual Look Up (VisionKit).** `ImageAnalysisInteraction.InteractionTypes.visualLookUp` (iOS 17.0+) is "An option that presents a button for more information on any subjects the framework recognizes in the image." The documentation says: "if the image contains a dog, the modal sheet describes the dog's breed and provides a relevant web URL where people can read more about the breed." Supported subjects include "Animals, such as cats, dogs, birds, reptiles, and insects". https://developer.apple.com/documentation/visionkit/imageanalysisinteraction/interactiontypes/visuallookup
  - No public API returns the breed text. `ImageAnalysisInteraction.Subject` exposes only `image` ("An image of the subjects with the background removed"), `bounds` and hashing. https://developer.apple.com/documentation/visionkit/imageanalysisinteraction/subject
  - An Apple Developer Forums thread ("How to Retrieve VisualLookUp Results (e.g., Object Name) in VisionKit?", https://developer.apple.com/forums/thread/770524) is reported in a search excerpt as answered with "there is no API to access this information, please file an enhancement request using Feedback Assistant". The thread itself returned HTTP 429 and was not opened.
  - Reading: an app can show Apple's Visual Look Up button on a photo and let the owner read the system's breed sheet, but it cannot read the result into its own data model. Accuracy figures for Visual Look Up: Not found.
- **Foundation Models framework, multimodal prompting (new in the iOS 27 cycle).** Apple's article "Analyzing images with multimodal prompting" says "The Foundation Models framework supports using text and images in your prompts" and lists "Performing image classification tasks based on the subject matter in an image" as a use. Images are passed as `Attachment` values; a `@Generable` enumeration constrains the answer to predefined labels; "Perform image analysis with the on-device model first. If you determine that more reasoning or context is necessary for the task, initialize `LanguageModelSession` using `PrivateCloudComputeLanguageModel`." https://developer.apple.com/documentation/foundationmodels/analyzing-images-with-multimodal-prompting
  - The article page carries no availability metadata. A search result for Apple's WWDC26 iOS guide (https://developer.apple.com/wwdc26/guides/ios/) attributes image input to iOS 27; that guide was not opened.
  - Breed-level accuracy of the on-device model: Not found. Device eligibility and availability of Apple Intelligence features in mainland China: Not found.
- **Create ML and Core ML.** Create ML trains an image classifier from labelled folders and saves "a Core ML model file". "Use at least 10 images per category"; "it's best to use images that are at least 299 x 299 pixels"; the "Image Feature Print V2" feature extractor "is compatible with macOS 14 or later and iOS 17 or later". https://developer.apple.com/documentation/createml/creating-an-image-classifier-model
  - Reading: the tooling is free to use for a shipped app; the legal question is entirely about the training images.

### 9.2 Datasets and their licences

| Dataset | Contents (as read) | Licence or terms (verbatim) | Reading |
|---|---|---|---|
| Stanford Dogs, http://vision.stanford.edu/aditya86/ImageNetDogs/main.html | "Number of categories: 120", "Number of images: 20,580"; "images of 120 breeds of dogs from around the world"; built from ImageNet | No licence statement on the page. ImageNet terms of access, clause 1: "Researcher shall use the Database only for non-commercial research and educational purposes." (read in mirrored copies of the terms, https://huggingface.co/datasets/timm/imagenet-1k-wds and https://scidm.nchc.org.tw/dataset/imagenet-ilsvrc2012; image-net.org itself did not load) | Avoid for training anything that ships. Inference: internal benchmarking by a commercial product team is also outside "non-commercial research" on a plain reading. |
| Oxford-IIIT Pet, https://www.robots.ox.ac.uk/~vgg/data/pets/ | "a 37 category pet dataset with roughly 200 images for each class" (cat and dog breeds) | "available to download for commercial/research purposes under a Creative Commons Attribution-ShareAlike 4.0 International License. The copyright remains with the original owners of the images." | Best-licensed public benchmark. Usable for evaluation. For training, two open questions: the photographs' own copyright stays with their owners, and whether ShareAlike reaches a trained model is unsettled (Inference). Do not commit the images to the repository. |
| Tsinghua Dogs, https://cg.cs.tsinghua.edu.cn/ThuDogs/ | 130 breeds, 70,428 images; each breed has at least 200 images, maximum 7,449 | No licence statement seen when the page was fetched. A search excerpt of the same page says the dataset is available "for academic purposes". The Springer paper page (doi:10.1007/s41095-020-0184-6) returned HTTP 503. | Avoid for a shipped model. |
| Kaggle "Cat Breeds Dataset" (ma7555), https://www.kaggle.com/datasets/ma7555/cat-breeds-dataset | "an unbalanced dataset of images representing 67 different cat breeds"; made from "PetFinder API"; "These breeds have been selected by advertisers and not by professionals, there is a probability of error in some of them." (search-engine extract of the page; about 127k files) | Kaggle licence field: "Database: Open Database, Contents: Database Contents" | Avoid for training. The photographs come from adoption listings, so the uploader's licence cannot cover them (Inference); Petfinder API terms: Not found. Labels are unverified. |
| Kaggle "Cat Breeds Images Dataset" (atharvataras, 2026), https://www.kaggle.com/datasets/atharvataras/cat-breeds-images-dataset | 20 breeds, about 190–380 images each | "This dataset is licensed under CC BY 4.0." | Provenance of the photographs: Not found. Do not rely on the tag alone. |
| Kaggle "Cat Breeds" (soufianeelhaddad), https://www.kaggle.com/datasets/soufianeelhaddad/cat-breeds | Images "sourced from Google Images" | Licence field "MIT" | Example of the general Kaggle problem: a permissive tag on images the uploader does not own. Avoid. |
| iNaturalist, https://help.inaturalist.org/en/support/solutions/articles/151000175695 | Species-level observations | "all observation data, images, and sounds posted to iNaturalist have a default license of CC BY-NC" | Not useful for breeds (Inference: domestic dog and cat are single taxa, with no breed labels) and mostly non-commercial. |
| Open Images V7, https://storage.googleapis.com/openimages/web/factsfigures_v7.html | General object dataset | "The annotations are licensed by Google LLC under CC BY 4.0 license." "The images are listed as having a CC BY 2.0 license." "we make no representations or warranties regarding the license status of each image" and "you should verify the license for each image yourself." | Breed-level label coverage: Not found. Useful for cat/dog detection, not for breed training. |

Breed attribute datasets on Kaggle (weights, traits) are covered in section 2.

### 9.3 Pretrained classifiers on Hugging Face

| Model | Licence tag | Training data and base | Reported accuracy (model card) |
|---|---|---|---|
| wesleyacheng/dog-breeds-multiclass-image-classification-with-vit, https://huggingface.co/wesleyacheng/dog-breeds-multiclass-image-classification-with-vit | "license: mit" | google/vit-base-patch16-224-in21k (ImageNet-21k) fine-tuned on Stanford Dogs, 120 breeds | 84.0% top-1, 97.1% top-3, 98.7% top-5, 83.0% macro F1 |
| amaye15/ViT-Standford-Dogs, https://huggingface.co/amaye15/ViT-Standford-Dogs | "license: mit" | Not stated on the card (name suggests Stanford Dogs) | None reported |
| skyau/dog-breed-classifier-vit, https://huggingface.co/skyau/dog-breed-classifier-vit | Not found (no model card) | A community discussion says vit-base-patch16-224-in21k and Stanford Dogs (search excerpt) | "Top-1 accuracy 93.2%, Top-5 accuracy 99.6%" in a discussion comment, not a model card; unverified |
| tedbelford/vit-base-oxford-iiit-pets, https://huggingface.co/tedbelford/vit-base-oxford-iiit-pets | "license: apache-2.0" | google/vit-base-patch16-224 fine-tuned on pcuenq/oxford-pets (37 cat and dog breeds) | "Accuracy: 0.9350" on its evaluation split |
| google/siglip2-base-patch16-224 (zero-shot), https://huggingface.co/google/siglip2-base-patch16-224 | "license: apache-2.0" | "pre-trained on the WebLI dataset" | Breed accuracy: Not found |
| openai/CLIP (zero-shot), https://github.com/openai/CLIP/blob/main/model-card.md | Repository licence not shown on the page read | "400 million (image, text) pairs collected from the internet" (https://arxiv.org/abs/2103.00020) | A search excerpt of the paper reports zero-shot 93.5 on Oxford-IIIT Pets (per-class accuracy); not read in the PDF. Model card: "CLIP currently struggles with respect to certain tasks such as fine grained classification". Model card: "Any deployed use case of the model - whether commercial or not - is currently out of scope." |
| apple/MobileCLIP2-S0, https://huggingface.co/apple/MobileCLIP2-S0 | "license: apple-amlr" | — | 71.5% ImageNet-1k zero-shot top-1. Licence: "exclusively for Research Purposes", where "Research Purposes" "does not include any commercial exploitation, product development or use in any commercial product or service." |

Reading of the model licences:

- A permissive tag on a community model does not settle the question. The Stanford Dogs models were trained on ImageNet-derived images whose terms are "non-commercial research and educational purposes", and an uploader cannot grant more than they hold (Inference). Treat Stanford Dogs and Tsinghua Dogs fine-tunes as research references, not shippable components.
- All reported accuracies are on purebred, single-subject benchmark photos (120 or 37 classes). None measures mixed-breed dogs, non-pedigree cats or phone photos. They are an upper bound, not an expectation (Inference).
- Apple's MobileCLIP weights are research-only: avoid. SigLIP 2 (Apache-2.0) is the cleanest openly licensed backbone seen for zero-shot or as a feature extractor; its breed accuracy would have to be measured.

### 9.4 Published evidence: visual breed identification of mixed-breed dogs is unreliable

- **Voith, Ingram, Mitsouras & Irizarry (2009)**, J Appl Anim Welf Sci 12(3):253–262, doi:10.1080/10888700902956151. 20 dogs of unknown parentage; adoption-agency labels compared with DNA. Abstract as summarised from the Europe PMC record: DNA confirmed an agency's named breed as a predominant ancestral breed in 25% (4 of 16) of dogs, and for 87.5% of the dogs the agency had linked to specific breeds, DNA did not detect all of those breeds. (The Europe PMC record was read through a summarising tool; verify the wording at the DOI.)
- **Voith et al. (2013)**, American Journal of Sociological Research 3(2):17–29, http://article.sapub.org/10.5923.j.sociology.20130302.02.html. Verbatim from the abstract: "Over 900 participants who engaged in dog related professions and activities viewed one-minute, color video-clips of 20 dogs of unknown parentage and were asked to identify the dogs' predominant breeds. For 14 of the dogs, fewer than 50% of the respondents visually identified breeds of dogs that matched DNA identification." "Krippendorf's alpha … yielding alpha=0.23. For only 7 of the 20 dogs was there agreement among more than 50% of the respondents regarding the most predominant breed of a mixed breed and in 3 of these cases the most commonly agreed upon visual identification was not identified by DNA analysis."
- **Olson et al. (2015)**, "Inconsistent identification of pit bull-type dogs by shelter staff", Vet J 206(2):197–202, doi:10.1016/j.tvjl.2015.07.019. 16 shelter staff at four shelters assessed 120 dogs. Verbatim conclusion: "Lack of consistency among shelter staff indicated that visual identification of pit bull-type dogs was unreliable." A search excerpt of the abstract gives DNA-identified pit bull-type dogs as 25 (21%) against 62 (52%) labelled by staff. A University of Florida summary (https://sheltermedicine.vetmed.ufl.edu/2016/02/16/shelters-and-veterinarians-not-reliable-at-identifying-pit-bulls/, search excerpt) gives per-assessor sensitivity of 33 to 75 percent and false-positive labelling of 0 to 48 percent.
- **Gunter, Barber & Wynne (2018)**, "A canine identity crisis: Genetic breed heritage testing of shelter dogs", PLOS ONE 13(8):e0202633, https://journals.plos.org/plosone/article?id=10.1371/journal.pone.0202633 (CC BY: "open access article distributed under the terms of the Creative Commons Attribution License"). Verbatim: "DNA analysis was performed and results returned for a total of 919 dogs"; "genetic analyses identified 125 distinct breeds with 91 breeds present at both shelters"; "4.9% of the dogs identified as purebreds"; "most dogs were comprised on average, of three breeds"; "staff at SDHS was able to successfully match at least one breed in the genetic heritage of 67.7% of dogs tested"; "their agreement fell to 10.4% when asked to identify more than one breed".
- **What this means for the product (Inference):** people who work with dogs professionally cannot name the breeds in a mixed-breed dog from appearance, and they disagree with each other. An image model is trained on labels of exactly this kind (and on purebred photos), so it cannot be expected to do better on mixes. Published accuracy for image models on DNA-verified mixed-breed dogs: Not found. The app should present photo results as "looks most like", always offer "mixed breed or unknown", and name a DNA test as the only reliable way to establish ancestry.

### 9.5 Cloud multimodal models

Prices and terms as read on 2026-12-26. Per-image figures are calculations from the published formulas, for a photo downscaled to about 1000 × 1000 px and a short structured answer of about 200 output tokens; they are estimates, not quotes.

| Provider | Image token rule (verbatim) | Prices read (per million tokens) | Calculated cost per image | Data handling (verbatim) | Mainland China |
|---|---|---|---|---|---|
| Anthropic Claude API, https://platform.claude.com/docs/en/build-with-claude/vision and https://platform.claude.com/docs/en/about-claude/pricing | "An image, therefore, costs ⌈width / 28⌉ × ⌈height / 28⌉ visual tokens." 1000x1000 px = 1,296 tokens. "Claude Opus 5.6 (high-resolution tier) costs $4 USD per million input tokens, so the same images [1,000 at 1000x1000 px] cost about $5.18 USD." | Claude Haiku 5.5: $0.10 in / $0.50 out. Claude Sonnet 5.6: $2 / $10. Claude Opus 5.6: $4 / $20. Batch API: 50 percent discount. | Haiku 5.5 about $0.0002; Sonnet 5.6 about $0.005; Opus 5.6 about $0.009 | "Retained data is never used for model training without your express permission." "Conversation content (your prompts and Claude's outputs) is not retained by default. The exception is Covered Models, which require 30-day retention" (https://platform.claude.com/docs/en/manage-claude/api-and-data-retention) | Not in the supported-regions list (neither China nor Hong Kong appears; Taiwan does): https://platform.claude.com/docs/en/api/supported-regions |
| OpenAI API, https://developers.openai.com/api/docs/guides/images-vision and https://developers.openai.com/api/docs/pricing | "patch_count = ceil(width/32)×ceil(height/32)"; "Multiply the patch count by the model's multiplier and round up to get the billable image input tokens." | gpt-6-luna: $0.10 in / $0.50 out. gpt-5.6-luna: $0.20 / $1.20. gpt-6.3-astra (flagship): $8.00 / $40.00. | About 1,024 patches × the model's multiplier; with the small models, well under $0.001. Multiplier for gpt-6-luna: Not found. | "As of March 1, 2023, data sent to the OpenAI API is not used to train or improve OpenAI models." "abuse monitoring logs are generated for all API feature usage and retained for up to 30 days." (https://developers.openai.com/api/docs/guides/your-data) | Not in the supported countries list as read (https://developers.openai.com/api/docs/supported-countries) |
| Google Gemini API, https://aistudio.google.com/docs/image-understanding and https://aistudio.google.com/docs/pricing | "258 tokens if both dimensions <= 384 pixels." "Larger images are tiled into 768x768 pixel tiles, each costing 258 tokens." | Gemini 2.5 Flash-Lite: $0.10 in / $0.40 out. Gemini 3.5 Flash-Lite: $0.30 / $2.50. Gemini 3.8 Flash: "$0.75 through December 31, 2026." / "$1.50 starting January 1, 2027." in; "$3.75 through December 31, 2026." / "$7.50 starting January 1, 2027." out. | About 4 tiles (about 1,032 tokens): roughly $0.0002 to $0.002 depending on model | "Used to improve our products": free tier "Yes"; paid tier "No" | Not in the available-regions list (neither mainland China nor Hong Kong): https://aistudio.google.com/docs/available-regions |
| Alibaba Cloud Model Studio (百炼) Qwen-VL, https://help.aliyun.com/zh/model-studio/model-pricing | Image-to-token rule: Not found | qwen3-vl-plus, 华北2（北京）, per 百万Token: 输入 "1元", 输出 "10元" for requests of "0<Token≤32K" | Not calculated (token rule not found); order of magnitude ¥0.001–0.005 if an image is 1,000–2,000 tokens (Inference) | Data-use terms: Not found | Operates in mainland China |
| Volcengine Doubao vision models, https://docs.volcengine.com/docs/82379/1544106 | Not found | Current prices: Not found (page content did not load) | Not found | Not found | Operates in mainland China |

Points that follow from the table:

- Cost is not the constraint: at the cheapest tiers one identification costs a small fraction of a US cent. Accuracy on breeds for any of these models: Not found (no published breed benchmark was read). It must be measured on our own labelled set before any confidence wording is chosen.
- The three US providers do not list mainland China as a supported region, so a single cloud provider cannot serve both markets. A mainland build needs a domestic provider or an on-device path.
- **Mainland China regulation.** 《生成式人工智能服务管理暂行办法》 (施行 2023-08-15), 第二条: "利用生成式人工智能技术向中华人民共和国境内公众提供生成文本、图片、音频、视频等内容的服务（以下称生成式人工智能服务），适用本办法。" 第十七条: "提供具有舆论属性或者社会动员能力的生成式人工智能服务的，应当按照国家有关规定开展安全评估，并按照《互联网信息服务算法推荐管理规定》履行算法备案和变更、注销备案手续。" https://www.cac.gov.cn/2023-07/13/c_1690898327029107.htm . Reading: an app that returns model-generated text to the public in mainland China is within Article 2; whether a pet-care assistant has "舆论属性或者社会动员能力" and needs its own filing, or can rely on a filed upstream model, is a legal question for local counsel. Not legal advice.
- **Open-source repository.** A public repository cannot hold provider API keys, and a key embedded in the app binary can be extracted. Calls should go through the project's own backend (Inference).
- **Photos are personal data in practice** (homes, people, location metadata). Strip EXIF, crop to the animal using the on-device detector before upload, and say in the privacy text which provider receives the crop (Inference).

### 9.6 Which options are safe to ship

- **Safe (commercial and open source):** Apple Vision cat/dog detection; Visual Look Up as system UI; Foundation Models multimodal prompting on supported devices; Create ML / Core ML with images the project has the rights to; an Apache-2.0 backbone such as SigLIP 2; a paid-tier cloud model called through our backend under the provider's commercial terms (a domestic provider for mainland China).
- **Usable for evaluation only, with the conditions noted:** Oxford-IIIT Pet (CC BY-SA 4.0; images remain their owners' copyright).
- **Not safe to ship:** models trained on Stanford Dogs or other ImageNet-derived data, or on Tsinghua Dogs; Apple MobileCLIP weights (research-only licence); OpenAI CLIP weights for a deployed feature (the model card puts deployed use out of scope); Kaggle or scraped image sets whose photographs the uploader does not own (Petfinder listings, Google Images).

## 10. Licensing table

Format: source — licence or terms as read — verdict. Verdicts are readings, not legal advice. "Cite only" means: implement the underlying facts in original wording with a citation and link, and do not copy text, tables, charts or illustrations.

Can bundle and publish in a public repository (open licence)

- Wikidata — CC0 — can bundle.
- Salt et al. 2017 dog growth standards and Liverpool dataset — CC BY (paper), CC BY 4.0 (data) — can bundle with attribution.
- Salt et al. 2022 kitten growth standards — CC BY (paper), CC BY 3.0 (data, per search excerpt) — can bundle with attribution; confirm the data licence on the dataset page.
- McMillan et al. 2024 (dog lifespan) — CC BY 4.0 — can bundle with attribution.
- Teng et al. 2022 (dog life tables) and `kendyteng/cohort_lifetable` — CC BY 4.0, MIT — can bundle with attribution.
- Gunter et al. 2018 (PLOS ONE) — CC BY — can bundle with attribution.
- Chinese laws and local regulations (动物防疫法, city dog regulations) — outside copyright under 著作权法第五条（一） — can bundle with the official URL.
- SigLIP 2 model weights — Apache-2.0 — can bundle.

Can bundle under conditions

- Science for Animal Welfare (UFAW) genetic welfare pages — CC BY-SA 4.0 — can bundle in a separately licensed data file with attribution and share-alike; confirm coverage of the legacy ufaw.org.uk pages.
- Wikipedia text — CC BY-SA 4.0 — same handling; images must be checked one by one.
- Canine Brief Pain Inventory — free reproduction "in full", unchanged, cited, "should not be sold in any form", translation by written consent — can bundle the English form unchanged in a free feature; no Chinese version without consent.
- Oxford-IIIT Pet dataset — CC BY-SA 4.0, image copyright with original owners — evaluation only; do not redistribute.

Cite only

- AAHA guidelines (Nutrition 2021, Weight 2014, Canine Life Stage 2019, Feline Life Stage 2021, Senior Care 2023, Canine Vaccination 2022/2024, Feline Vaccination 2020, Dental 2019) — "All AAHA Guidelines are AAHA copyrighted" — cite only; permission via permissions@aaha.org for any table or figure.
- WSAVA Vaccination Guidelines 2024, WSAVA Dental Guidelines 2026 (JSAP/Wiley) — all rights reserved, not Creative Commons — cite only.
- FEDIAF Nutritional Guidelines 2025 — "Any commercial use is prohibited" without written permission — cite only.
- NRC 2006 (National Academies Press) — all rights reserved — cite only.
- Pet Nutrition Alliance, Ohio State calculator, Purina Institute, APOP — no licence found — cite only.
- MSD/Merck Veterinary Manual — "you may not distribute, modify, transmit, reuse, repost, or use the content of the site for public or commercial purposes… without written permission"; links allowed — cite only.
- AAFP/ISFM guidelines (JFMS/SAGE) — free to read, no Creative Commons licence seen — cite only.
- ABCD — "all rights reserved" — cite only.
- International Cat Care — "solely for non-commercial personal use" — cite only.
- ESCCAP, TroCCAP — all rights reserved, written permission for any reproduction — cite only.
- CAPC — "personal, non-commercial use only" — cite only.
- American Heartworm Society, Cornell, Cardiac Education Group, AVDC, Pet Poison Helpline — copyright notice only — cite only.
- ASPCA (toxic food and plant lists, grooming) — no copying of content "including… data" without permission — cite only; do not scrape the plant database.
- ACVIM MMVD consensus 2019 — CC BY-NC — cite only in a commercial app.
- Teng et al. 2024 (cat life tables) — CC BY-NC 4.0 — cite only in a commercial app.
- AKC, Royal Kennel Club, FCI, CKU, TICA, CFA, FIFe, GCCF breed standards and breed pages — copyright, several with explicit no-reproduction and no-scraping terms — cite only; enter individual facts by hand with a per-breed citation, never by scraping.
- OFA — "Any type of public reproduction is strictly prohibited without the express permission of the OFA" — cite only.
- PDSA — "Commercial use is not permitted unless you have gained written authorisation" — cite only.
- Gough, Thomas & O'Neill (Wiley) — all rights reserved — cite only.
- GB/T 43825—2024 and T/CVMA 390-2026 — standards publications — cite only.

Needs permission or a licence before any reproduction

- WSAVA Global Nutrition Toolkit (BCS and MCS charts, calorie and treat sheets) — WSAVA request form and SOP; whole and unmodified with logo; for-profit requests go to the Executive Board; translation needs approval.
- Feline Grimace Scale — "ALL RIGHTS RESERVED"; reproductions elsewhere are "with permission".
- Glasgow CMPS-SF and CMPS-Feline — "personal and educational use only"; commercial use under a NewMetrica licence.
- Colorado State pain scales — copyright notice; reproduced elsewhere "with permission".
- Feline Musculoskeletal Pain Index — "free to use it following permission".
- Helsinki Chronic Pain Index, CCDR, CADES, DISHAA, Villalobos HHHHHMM, Ohio State quality-of-life tool — copyright, no open licence found.
- TheDogAPI / TheCatAPI data — paid subscription; no redistribution; no AI training.
- Dog Aging Project data — nonprofit use only; commercial use by separate negotiation.

Avoid

- LOAD questionnaire — professionals only, non-commercial, questions may not be published.
- Lap of Love quality-of-life scale — "may not be reproduced without written consent".
- Waltham/Mars growth chart images and tools — personal use only; no incorporation into another work.
- VOHC accepted-products list as bundled data — link instead.
- AKC-scraped and Petfinder-derived Kaggle/GitHub datasets — the uploader's licence tag cannot cover the content.
- RVC VetCompass open-access datasets as app data — "Purely for validation and learning exercise purposes".
- Stanford Dogs, Tsinghua Dogs and models trained on them; Apple MobileCLIP weights; OpenAI CLIP for a deployed feature.

## 11. Recommended reference set for a first release

### 11.1 The principle this rests on (general principle, not legal advice)

- **United States.** US Copyright Office, Circular 33, "Works Not Protected by Copyright" (https://www.copyright.gov/circs/circ33.pdf): copyright law "expressly excludes copyright protection for 'any idea, procedure, process, system, method of operation, concept, principle, or discovery, regardless of the form in which it is described, explained, illustrated, or embodied.'" and "copyright protection will extend only to the original expression in that work and not to the underlying idea, methods, or systems described or explained." The circular's example: the copyright in a book "prevents others from copying or distributing the text and illustrations describing the author's system as expressed in the book, but it does not give the author the right to prevent others from employing the system".
- **Mainland China.** 《中华人民共和国著作权法》第五条 (https://www.gov.cn/guoqing/2021-10/29/content_5647633.htm): "本法不适用于：（一）法律、法规，国家机关的决议、决定、命令和其他具有立法、行政、司法性质的文件，及其官方正式译文；（二）单纯事实消息；（三）历法、通用数表、通用表格和公式。" 第十五条 protects compilations whose selection or arrangement is original: "汇编若干作品、作品的片段或者不构成作品的数据或者其他材料，对其内容的选择或者编排体现独创性的作品，为汇编作品".
- **European Union.** Directive 96/9/EC, Article 7(1) (consolidated text, https://eur-lex.europa.eu/legal-content/EN/TXT/HTML?uri=CELEX%3A01996L0009-20190606, read as a search extract): Member States provide "a right for the maker of a database which shows that there has been qualitatively and/or quantitatively a substantial investment in either the obtaining, verification or presentation of the contents to prevent extraction and/or re-utilization of the whole or of a substantial part".
- **What follows (Inference).** A formula (RER = 70 × kg^0.75), an age boundary, an interval or a normal range can be implemented and cited. A chart, a table as laid out, descriptor wording, a questionnaire's items and an illustration are expression and need a licence. Copying a whole table or a whole database can still infringe (compilation copyright, EU database right) even when each cell is a fact. Website terms of use are contracts and can forbid scraping regardless of copyright. So: take single facts by hand from the primary document, write original wording, draw original illustrations, cite the source next to every result, and never bulk-extract.

### 11.2 Bundle in the app and the public repository

- Breed identity table (names, synonyms, Chinese labels, FCI numbers): Wikidata (CC0).
- Puppy and kitten growth centiles: Salt et al. 2017 and 2022 (CC BY), computed from the Liverpool datasets.
- Lifespan by breed, used to compute the AAHA "last 25% of estimated lifespan" senior boundary: McMillan et al. 2024 and Teng et al. 2022 (CC BY 4.0), each shown with its metric.
- Mainland China rabies rule: 动物防疫法第三十条 and the city regulations in section 4.5, quoted with official URLs and a review date per city.
- Breed predisposition notes: Science for Animal Welfare (CC BY-SA 4.0) in a separate share-alike data file, after confirming scope.
- Evidence text for breed-identification honesty: Gunter et al. 2018 (CC BY).

### 11.3 Implement as cited facts, in original wording, with a link to the source

- Body condition: the 9-point scale concept with our own descriptors and drawings; ideal 4–5/9; percent overweight per point from AAHA 2021 (10% per point above 5) with FEDIAF 2025 (10–15%) shown as the alternative.
- Energy: RER = 70 × kg^0.75 and life-stage factors from AAHA 2021 Box 1; the NRC-based WSAVA equations as a cross-check; show the stated individual variation (30% to 50%).
- Treats: no more than 10% of daily calories (AAHA 2021; WSAVA 2011 and 2025).
- Life stages: AAHA 2019 Table 1 (dogs), AAHA/AAFP 2021 (cats), with International Cat Care's six stages as the alternative.
- Vaccination: WSAVA 2024 as the global default; AAHA 2022/2024 and AAHA/AAFP 2020 for North America; ABCD 2025 for European cats; local law first for rabies.
- Parasites: ESCCAP GL1 2025 risk groups (Europe), CAPC 2025 (North America), TroCCAP 2019 (tropics and southern China); always "according to product label".
- Vital signs: MSD Veterinary Manual tables for awake ranges; sleeping respiratory rate under 30 breaths/min (Cardiac Education Group; ACVIM 2020 for cats).
- Water intake: more than 100 mL/kg/day in dogs as the prompt to see a vet; the cat figure (45–50 mL/kg/day) carries a weak-source flag.
- Red flags: our own list, each item cited to Cornell, International Cat Care, Merck or AAHA; the AVMA list only after it is read at source.
- Toxins: our own short list citing ASPCA, Pet Poison Helpline and MSD, with links to their full lists.
- Dental, grooming, litter: WSAVA 2026 and AAHA 2019 (daily brushing), ASPCA/PDSA/AKC (grooming and nails, with the conflicts shown), AAFP/ISFM 2014 (litter boxes).
- Breed size: a small hand-entered set per breed from FCI, AKC and Royal Kennel Club standards, each value cited; no breed weight ranges for cats (the standards give none). Assess weight with BCS and trend, not with breed range.

### 11.4 Link out only in the first release

- Feline Grimace Scale (official site and app), Glasgow scales, Colorado State scales, LOAD, FMPI, HHHHHMM, Lap of Love, DISHAA, CCDR, CADES, Ohio State tool.
- WSAVA BCS/MCS charts and calorie sheets; Waltham growth charts; VOHC accepted products.
- For pain, cognition and quality of life, ship original owner-observation checklists that track change over time and route to a vet, and name the validated instruments as things a vet may use.

### 11.5 Permissions worth requesting early

- WSAVA Global Nutrition Committee (BCS and MCS charts, including a Chinese version).
- Université de Montréal (Feline Grimace Scale).
- AAHA (permissions@aaha.org) for any table.
- ESCCAP and TroCCAP (flowcharts; TroCCAP's Chinese translation).
- NC State (FMPI) and the HCPI author.
- Dorothy Cimino Brown for a Chinese Canine BPI.

## 12. Recorded values: quick reference

Each row points to the section that holds the verbatim value, the page reference and the URL.

| Topic | Value as published | Source (section) |
|---|---|---|
| Ideal BCS | "The goal for most pets is a BCS of 4 to 5 of 9." | WSAVA 2011 (1.1) |
| Percent overweight per BCS point | 10% per point above 5 (6 = 10%, 7 = 20%, 8 = 30%, 9 = 40%) | AAHA 2021 Table 2 (1.2) |
| Same, alternative | +10–15% at 6, +20–30% at 7, +30–45% (dogs) or +30–40% (cats) at 8 | FEDIAF 2025 Annex 7.1 (1.2) |
| Ideal weight estimate | "Current BW × (100 – % BF) ÷ 0.8" | AAHA 2021 (1.2) |
| RER | "RER = BWkg0.75 × 70" | AAHA 2021 Box 1 (1.3) |
| Linear RER | "30 × [ideal BW (kg)] + 70", for "2–25 kg" (AAHA 2014) or ">2 kg and <45 kg" (Merck) | (1.3, 1.6) |
| MER factors | Neutered adult dog 1.4–1.6, cat 1.2–1.4; intact dog 1.6–1.8, cat 1.4–1.6; weight loss dog 1.0, cat 0.8; growth dog <4 mo 3.0, ≥4 mo 2.0, cat 2.5 | AAHA 2021 Box 1 (1.3) |
| MER, NRC form | Dogs 130 (active) or 95 (inactive) kcal × kg^0.75; cats 100 × kg^0.67 (lean) or 130 × kg^0.4 (obese-prone) | WSAVA calorie sheets 2020 (1.1) |
| Treats | "≤10% total daily caloric intake" | AAHA 2021 (1.7) |
| Dog life stages | Puppy to about 6–9 months; young adult to 3–4 years; mature until the last 25% of estimated lifespan; senior thereafter | AAHA 2019 Table 1 (3.1) |
| Cat life stages | Kitten to 1 year; young adult 1–6; mature adult 7–10; senior over 10 | AAHA/AAFP 2021 (3.2) |
| Cat life stages, alternative | 0–6 months; 7 months–2 years; 3–6; 7–10; 11–14; 15+ | International Cat Care (3.4) |
| Dog core vaccines | CDV, CAV, CPV; rabies where endemic or required; leptospirosis where endemic | WSAVA 2024 (4.1) |
| Dog core vaccines, US | Adds leptospirosis as core for all dogs (2024 update) | AAHA (4.2) |
| Cat core vaccines | FPV, FCV, FHV; rabies where endemic; FeLV for cats under 1 year (AAHA/AAFP; WSAVA where endemic) | (4.1, 4.3) |
| Puppy and kitten series | Not before 6 weeks; every 3–4 weeks (text: 2–4) until 16 weeks or older; consider revaccination at about 6 months (26 weeks); then no more often than every 3 years | WSAVA 2024 (4.1) |
| Kitten series, Europe | 8–9, 12 and 16 weeks, then 10–16 months | ABCD 2025 (4.4) |
| China rabies law | "单位和个人饲养犬只，应当按照规定定期免疫接种狂犬病疫苗" | 动物防疫法第三十条 (4.5) |
| China city rule | First rabies dose once the dog is 满三个月; annual check | Beijing, Shanghai, Shenzhen regulations (4.5) |
| Puppy deworming | From 14 days, fortnightly until two weeks after weaning, then monthly to six months | ESCCAP GL1 2025 (5.1) |
| Kitten deworming | From three weeks (ESCCAP) or two weeks (CAPC), fortnightly | (5.1, 5.2) |
| Adult deworming, Europe | Risk-based: 1–2, 4, or 4–12 times a year | ESCCAP (5.1) |
| Adult deworming, US | Year-round broad-spectrum control; otherwise four times a year | CAPC 2025 (5.2) |
| Adult deworming, tropics | Monthly | TroCCAP 2019 (5.3) |
| Heartworm | Year-round (CAPC, AHS); mosquito season plus 30 days (ESCCAP); start by 8 weeks (AHS) or 6–8 weeks (TroCCAP) | (5.1–5.4) |
| Temperature | Dog 37.5–39.2 °C; cat 38.1–39.2 °C | MSD (6.1) |
| Resting heart rate | Dog 70–120 bpm; cat 120–140 bpm | MSD (6.1) |
| Resting respiratory rate | Dog 18–34; cat 16–40 breaths/min | MSD (6.1) |
| Sleeping respiratory rate | Normal 15–30; consistently above about 30 is abnormal | Cardiac Education Group 2015; ACVIM 2020 (6.1) |
| Polydipsia | Dogs >100 mL/kg/day (alternative >90); cats >50 or >45 mL/kg/day (weak sources) | (6.2) |
| Urethral obstruction | "The time from complete urinary obstruction until death may be less than twenty-four to forty-eight hours" | Cornell (6.3) |
| Tooth brushing | "once a day is ideal" | WSAVA Dental 2026 (8.1) |
| Litter boxes | Two boxes for one cat; one more box than cats; scoop at least daily; box 1.5 × cat length | AAFP/ISFM 2014 (8.4) |
| Dog lifespan | Median 12.5 years, all dogs (McMillan 2024); life expectancy at birth 11.23 years (Teng 2022) | (2.5) |
| Cat lifespan | Life expectancy at birth 11.74 years | Teng 2024 (2.5) |
| Example breed sizes | Labrador Retriever, Golden Retriever, French Bulldog, Poodle, Shiba Inu, Pembroke Welsh Corgi | AKC, Royal Kennel Club, FCI (2.2) |

## 13. Breed identification: options and recommendation

Options, in order of increasing cost and capability:

1. **On-device species gate** — `RecognizeAnimalsRequest`. Cat or dog, bounding box. Free, private, no licence question. No breeds.
2. **System Visual Look Up** — show Apple's own breed sheet on the photo. No licence question; the app cannot read the answer.
3. **On-device language model with image input** — Foundation Models multimodal prompting with a `@Generable` breed enumeration. Private and free per call; limited to devices and regions with Apple Intelligence; accuracy unmeasured.
4. **Own Core ML classifier** — Create ML or a fine-tuned Apache-2.0 backbone. Works offline and in every region. Needs a training set with clear image rights, which no public breed dataset provides.
5. **Cloud multimodal model** — best expected coverage of rare breeds and the easiest way to get reasons and uncertainty in words; under a cent per image; needs a backend, consent, and a different provider in mainland China.

Recommendation (Inference, to be validated by measurement):

- **First release:** option 1 as a gate and cropper on every photo, then option 5 through our own backend, with a structured response: up to three candidate breeds, a confidence band in words, the visible features that support each, and an explicit "mixed breed or cannot tell" outcome. Use a paid-tier provider whose terms exclude training on API data, and a domestic filed provider for the mainland China build. Where option 3 is available, evaluate it as the private default and fall back to the cloud only with consent.
- **Honesty rules:** say "looks most like", never "is"; show alternatives; default to "mixed breed" when the top candidates are close or the animal is not a typical example; treat non-pedigree cats as "domestic shorthair/longhair" unless the owner says otherwise; cite Voith 2013 and Gunter 2018 in the explanation; say that a DNA test is the reliable route; let the owner override the result at any time.
- **Never drive health thresholds from a photo-derived breed alone.** Use measured weight, body condition and age; use breed only when the owner has confirmed it.
- **Before launch:** build a private evaluation set (owner-confirmed pedigree animals and DNA-tested mixes, with consent), and benchmark candidate models on it and on Oxford-IIIT Pet. Choose the confidence wording from measured calibration.
- **Later:** option 4 trained on consented user photos and individually cleared CC0/CC BY images, for offline use and for mainland China.
- **Do not ship:** anything trained on Stanford Dogs, ImageNet-derived breed data or Tsinghua Dogs; MobileCLIP; Petfinder- or search-engine-scraped image sets.

## 14. Things not found or not verified

Nutrition and weight

- Laflamme 1997 original papers; German et al. 2009; NRC 2006 chapter text.
- An original evidence source for the 10% treat rule.
- FEDIAF puppy growth-curve coefficients by weight band; WSAVA dog treat-calorie table; WSAVA cat MCS chart; Ohio State factor table; AAHA 2014 weekly weight-loss rate.
- WSAVA cat calorie sheet values were read from a search excerpt only.
- Any kitten growth standard other than the Waltham/Salt 2022 work; growth centile values themselves.
- Terms of use for Pet Nutrition Alliance, APOP's weight page and Purina Institute.

Breeds

- FCI copyright or reuse terms; CKU standards pages and terms; TICA terms and standard PDFs; GCCF Standard of Points text.
- FCI Golden Retriever and Pembroke standards; Royal Kennel Club Miniature and Toy Poodle pages; Siamese weights from CFA and GCCF.
- McMillan 2024 Supplementary Table 3 (per-breed medians for breeds not listed above).
- OFA per-breed statistics; Dog Aging Project Data Use Agreement text; Wiley book front matter; TheDogAPI pricing.

Life stages and vaccination

- Full citation details for the 2021 feline life stage and 2022 canine vaccination papers; SAGE licence wording for the AAFP co-publications.
- The English wording of the WSAVA FeLV core sentence; WSAVA page and table numbers (Wiley full text returned 403); WSAVA Asia regional guidelines.
- A lifespan table from AAHA for the "last 25%" rule.
- GB/T 43825—2024 text; final T/CVMA 390-2026 text; the Shenzhen cat and dog rabies standard's number and schedule; an official copy of Beijing's 2003 规定.
- Any core/non-core vaccination guideline from 中国兽医协会 or 中国畜牧兽医学会小动物医学分会.
- An official list of pet vaccines registered in China, including whether FeLV or leptospirosis vaccines are registered.

Parasites, vital signs, toxins

- The AVMA emergency list at source; ESCCAP GL5; the ESCCAP dog risk group C versus D criteria; CAPC heartworm starting age; TroCCAP ectoparasite guidance; AHS feline guidelines.
- A numeric polydipsia threshold in the MSD manual; a textbook source for the cat threshold.
- Vital-sign ranges by dog size, and for puppies and kittens.
- Reuse terms for Pet Poison Helpline, Cornell and AHS.

Pain, senior, care

- NewMetrica licence text; FGS permission terms and the FGS paper's licence; HCPI cut-off; LOAD and FMPI score bands; an Ohio State total cut-off.
- Licence terms for CCDR, CADES, DISHAA and the Ohio State tool.
- Whether the "three days a week minimum" brushing sentence survives in the WSAVA 2026 dental guidelines.
- Exercise needs by age; AKC exercise by group; RSPCA and AVMA grooming frequencies; a professional grooming interval from a veterinary body.

Breed identification

- Whether Apple's `ClassifyImageRequest` label set contains breeds.
- Accuracy of Visual Look Up, of the Foundation Models on-device model, and of any cloud multimodal model on breeds; any published image-model accuracy on DNA-verified mixed-breed dogs.
- Availability of Apple Intelligence features in mainland China; the iOS version that introduces image input (stated as iOS 27 in a search result, not on the article page).
- The Apple Developer Forums thread on Visual Look Up results (HTTP 429).
- ImageNet terms on image-net.org itself (read in mirrors); the Tsinghua Dogs paper page (HTTP 503); Petfinder API terms; Open Images breed label coverage.
- OpenAI image multiplier for the cheapest model; Qwen-VL image token rule and data-use terms; current Doubao vision prices.

## 15. Source list

All accessed 2026-12-26. URLs that appear inline in a section are authoritative for that section; this list gathers the primary documents and terms pages.

Body condition and weight

- WSAVA nutrition toolkit index: https://wsava.org/global-guidelines/global-nutrition-guidelines/
- WSAVA SOP: https://wsava.org/wp-content/uploads/2024/05/SOP-for-use-of-the-WSAVA-GNC-Toolkits-and-Guidelines-v4.pdf
- WSAVA BCS dog: https://wsava.org/wp-content/uploads/2020/01/Body-Condition-Score-Dog.pdf
- WSAVA BCS cat: https://wsava.org/wp-content/uploads/2020/08/Body-Condition-Score-cat-updated-August-2020.pdf
- WSAVA MCS dog: https://wsava.org/wp-content/uploads/2020/01/Muscle-Condition-Score-Chart-for-Dogs.pdf
- WSAVA Nutritional Assessment Guidelines 2011: https://wsava.org/wp-content/uploads/2020/01/WSAVA-Nutrition-Assessment-Guidelines-2011-JSAP.pdf
- WSAVA calorie sheets: https://wsava.org/wp-content/uploads/2020/07/Calorie-Needs-for-Healthy-Adult-Dogs-updated-July-2020.pdf ; https://wsava.org/wp-content/uploads/2020/07/Calorie-Needs-for-Healthy-Adult-Cats-updated-July-2020.pdf
- WSAVA treat guides 2025: https://wsava.org/wp-content/uploads/2025/11/WSAVA_GuidetoTreats_Dogs_251107.pdf ; https://wsava.org/wp-content/uploads/2025/11/WSAVA_GuidetoTreats_Cats_251107.pdf
- AAHA 2021 nutrition guidelines: https://www.aaha.org/resources/2021-aaha-nutrition-and-weight-management-guidelines/ ; PDF and Box 1 URLs in section 1.3
- AAHA 2014 weight management guidelines: https://www.aaha.org/link/a849eef45ffd480bbafaf43a8766cace.aspx
- AAHA terms and guideline copyright: https://aaha.org/about-aaha/terms-of-use/ ; https://www.aaha.org/resources/what-are-aaha-guidelines
- FEDIAF 2025: https://europeanpetfood.org/wp-content/uploads/2025/09/FEDIAF-Nutritional-Guidelines_2025-ONLINE.pdf ; terms https://www.fediaf.org/self-regulation/nutritional-guidelines
- NRC 2006: https://nap.nationalacademies.org/catalog/10668/ ; pamphlets https://nap.nationalacademies.org/resource/10668/dog_nutrition_final_fix.pdf and https://nap.nationalacademies.org/resource/10668/cat_nutrition_final.pdf ; permissions https://www.nationalacademies.org/request-rights-and-permissions
- Pet Nutrition Alliance: https://petnutritionalliance.org/wp-content/uploads/2023/03/MER.RER_.PNA_.pdf
- MSD energy table: https://www.msdvetmanual.com/multimedia/table/daily-maintenance-energy-requirements-for-dogs-and-cats
- Ohio State calculator: https://vet.osu.edu/vmc/companion/our-services/nutrition-support-service/basic-calorie-calculator
- Purina body condition system: https://www.purinainstitute.com/centresquare/nutritional-and-clinical-assessment-tools/the-purina-body-condition-system
- Waltham charts: https://waltham.com/resources/puppy-growth-charts ; https://www.waltham.com/resources/kitten-growth-charts ; Mars terms https://www.mars.com/legal
- Salt et al. 2017: https://journals.plos.org/plosone/article?id=10.1371/journal.pone.0182064 ; data https://datacat.liverpool.ac.uk/377/
- Salt et al. 2022: https://doi.org/10.1371/journal.pone.0277531 ; data https://datacat.liverpool.ac.uk/1456
- APOP: https://www.petobesityprevention.org/ideal-weight-range-dog-cat

Breed standards and breed data

- AKC: https://www.akc.org/terms-of-use/ ; https://images.akc.org/pdf/breeds/standards/LabradorRetriever.pdf (also GoldenRetriever, FrenchBulldog, Poodle, ShibaInu, PembrokeWelshCorgi) ; https://www.akc.org/expert-advice/nutrition/breed-weight-chart/
- Royal Kennel Club: https://www.royalkennelclub.com/breed-standards/ ; https://www.royalkennelclub.com/shop/publications/breed-standards ; https://www.royalkennelclub.com/policies/terms-and-conditions
- FCI: https://www.fci.be/Nomenclature/Standards/122g08-en.pdf ; 101g09-en.pdf ; 172g09-en.pdf ; 257g05-en.pdf ; https://www.fci.be/en/Legal-notice-97.html ; https://fci.be/members/members.aspx?iso=CN
- CKU: https://www.cku.org.cn/ ; https://www.cku.org.cn/news/view/284.html
- TICA: https://tica.org/breed/maine-coon/ (also /ragdoll/, /british-shorthair/, /siamese/)
- CFA: https://cfa.org/terms-of-use/ ; https://cfa.org/breed/maine-coon-cat/ ; https://cfa.org/wp-content/uploads/2024/03/maine-coon-standard.pdf
- FIFe: https://fifeweb.org/dnld/std/MCO.pdf
- GCCF: https://www.gccfcats.org/terms-conditions/ and breed pages under https://www.gccfcats.org/getting-a-cat/choosing/cat-breeds/
- TheDogAPI / TheCatAPI: https://www.thedogapi.com/terms ; https://thecatapi.com/terms ; https://thedogapi.com/data-licensing-conditions ; https://thecatapi.com/data-licensing-conditions
- Wikidata: https://www.wikidata.org/wiki/Wikidata:Licensing
- Wikipedia: https://en.wikipedia.org/wiki/Wikipedia:Reusing_Wikipedia_content
- Kaggle and GitHub: https://www.kaggle.com/datasets/mexwell/dog-breeds-dataset ; /sujaykapadnis/dog-breeds ; /thedevastator/canine-intelligence-and-size ; /warcoder/cat-breeds-details ; /ma7555/cat-breeds-dataset ; /waqi786/cats-dataset ; https://github.com/tmfilho/akcdata ; https://github.com/kendyteng/cohort_lifetable
- OFA: https://ofa.org/about/ ; https://ofa.org/diseases/disease-statistics/ ; https://ofa.org/chic-programs/browse-by-breed/
- Science for Animal Welfare (UFAW): https://scienceforanimalwelfare.org/terms-and-conditions/ ; https://scienceforanimalwelfare.org/understand-animal-welfare/genetic-welfare/ ; https://www.ufaw.org.uk/dogs/dogs
- RVC VetCompass: https://www.rvc.ac.uk/vetcompass/papers-and-data/open-access-data
- Dog Aging Project: https://dogagingproject.org/open_data_access
- McMillan 2024: https://www.nature.com/articles/s41598-024-50458-w (read via Europe PMC, PMC10834484)
- Teng 2022: https://www.nature.com/articles/s41598-022-10341-6 (read via Europe PMC, PMC9050668)
- Teng 2024: https://journals.sagepub.com/doi/10.1177/1098612X241234556 (read via Europe PMC, PMC11156239)
- Gough, Thomas & O'Neill: https://wiley-vch.de/en/areas-interest/medicine-health-care/breed-predispositions-to-disease-in-dogs-and-cats-978-1-119-22554-6

Life stages and vaccination

- AAHA canine life stage 2019: https://www.aaha.org/resources/life-stage-canine-2019/canine-life-stage-definitions ; PDF URL in section 3.1
- AAHA/AAFP feline life stage 2021: https://www.aaha.org/resources/2021-aaha-aafp-feline-life-stage-guidelines/summary-7 ; Table 1 URL in section 3.2
- AAHA senior care 2023: PDF URL in section 3.3
- AAHA permissions route: https://www.aaha.org/wp-content/uploads/2024/12/Trends_Dec24.pdf
- International Cat Care: https://icatcare.org/articles/how-to-tell-your-cats-age-in-human-years ; https://icatcare.org/terms-and-conditions
- WSAVA vaccination 2024: https://wsava.org/wp-content/uploads/2024/04/WSAVA-Vaccination-guidelines-2024.pdf ; tables https://wsava.org/wp-content/uploads/2025/06/Dogs-Vaccination-Table.pdf and https://wsava.org/wp-content/uploads/2025/06/Cats-Vaccination-Table.pdf ; Chinese translation https://wsava.org/wp-content/uploads/2024/05/Chinese-Ver-2024-Vaccination-Guideline-for-Dogs-Cats.pdf ; https://wsava.org/global-guidelines/vaccination-guidelines/ ; https://onlinelibrary.wiley.com/doi/abs/10.1111/jsap.13718 ; https://api.crossref.org/works/10.1111/jsap.13718
- AAHA canine vaccination: https://www.aaha.org/resources/2022-aaha-canine-vaccination-guidelines ; https://www.aaha.org/resources/2022-aaha-canine-vaccination-guidelines/recommendations-for-core-and-noncore-canine-vaccines ; https://www.aaha.org/wp-content/uploads/globalassets/02-guidelines/2022-aaha-canine-vaccination-guidelines/resources/2022-aaha-core-and-noncore-vaccines-for-dogs.pdf ; https://www.aaha.org/newstat/publications/leptospirosis-vaccination-recommended-to-be-core-for-most-dogs
- AAHA/AAFP feline vaccination 2020: https://www.aaha.org/aaha-guidelines/2020-aahaaafp-feline-vaccination-guidelines/core-vaccines-for-pet-cats ; https://journals.sagepub.com/doi/full/10.1177/1098612X20941784 ; https://api.crossref.org/works/10.1177/1098612X20941784
- ABCD: https://www.abcdcatsvets.org/wp-content/uploads/2025/07/Vaccine-recommendations_2025_EN.pdf ; https://www.abcdcatsvets.org/guideline-for-vaccination-and-antibody-testing ; https://www.abcdcatsvets.org/disclaimer/
- China, national: https://fgs.moa.gov.cn/flfg/202104/t20210425_6366545.htm ; http://nynct.gxzf.gov.cn/djs/zcfg/t5373200.shtml ; https://faolex.fao.org/docs/pdf/chn244981.pdf ; https://faolex.fao.org/docs/pdf/chn244980.pdf
- China, cities: https://www.bjrd.gov.cn/rdzl/dfxfgk/dfxfg/202612/t20261201_4961548.html ; https://www.beijing.gov.cn/zhengce/zcjd/202612/t20261223_5011939.html ; http://agri.china.com.cn/2024-05/15/content_42790232.htm ; https://nyncj.beijing.gov.cn/nyj/snxx/gqxx/744104560/index.html ; https://gaj.sh.gov.cn/shga/wzXxfbGj/detail?pa=eabcee2b5dd4411bf89cd8d0bb43e938 ; https://cgj.sz.gov.cn/zwgk/zcfg/cszmgl/content/post_2076722.html ; https://www.sz.gov.cn/zfgb/2019/gb1129/content/post_6593345.html ; https://amr.sz.gov.cn/attachment/1/1515/1515293/11833293.pdf
- China, veterinary bodies and market: https://www.cvma.org.cn/6848/202605/73662.html ; https://www.ttbz.org.cn/upload/file/20251226/6390235633372136276348626.pdf ; https://xinwen.bjd.com.cn/content/s650cd352e4b0d5eec4f6eba5.html ; https://www.stcn.com/article/detail/1090186.html ; https://zhuanlan.zhihu.com/p/652900974

Parasites, vital signs, toxins

- ESCCAP: GL1, fact sheet and GL3 URLs in section 5.1 ; https://www.esccap.org/guidelines/gl1 ; https://www.esccap.org/guidelines/gl3
- CAPC: https://capcvet.org/guidelines/general-guidelines ; https://capcvet.org/guidelines/heartworm ; https://capcvet.org/guidelines/fleas ; https://capcvet.org/guidelines/ticks ; https://capcvet.org/terms-of-use
- TroCCAP: PDF URLs in section 5.3 ; https://www.troccap.com/canine-guidelines/general-considerations-canine ; https://www.troccap.com/feline-guidelines/general-considerations-feline
- AHS: https://www.heartwormsociety.org/images/AHS_Canine_Guidelinesweb22NOV2024.pdf ; https://www.heartwormsociety.org/images/pdf/Canine-Guidelines-Summary.pdf
- MSD/Merck tables and terms: URLs in sections 6.1 and 6.4 ; https://www.merckvetmanual.com/resourcespages/faqs ; https://www.msdvetmanual.com/content/termsofuse
- AAHA handouts: https://www.aaha.org/wp-content/uploads/2024/05/Respiratory-distress-in-pets.pdf ; senior pet handout URL in section 6.3
- Cornell: heart disease, FLUTD and GDV pages (URLs in sections 6.1 and 6.3)
- Cardiac Education Group: https://cardiaceducationgroup.org/wp-content/uploads/2015/09/CEG_resp-rate_handout_FINAL-1.pdf
- ACVIM consensus statements: https://onlinelibrary.wiley.com/doi/10.1111/jvim.15745 ; https://onlinelibrary.wiley.com/doi/10.1111/jvim.15488
- Sleeping respiratory rate studies: https://www.sciencedirect.com/science/article/abs/pii/S0034528811005030 ; https://www.sciencedirect.com/science/article/pii/S109002331500341X
- Polydipsia: https://todaysveterinarypractice.com/internal-medicine/companion-animal-polyuria-and-polydipsia ; https://www.dvm360.com/view/ins-and-outs-polyuria-and-polydipsia ; https://www.vin.com/apputil/content/defaultadv1.aspx?pId=14365&meta=vin&id=7259430
- International Cat Care: https://icatcare.org/articles/feline-lower-urinary-tract-disease ; https://icatcare.org/articles/urethral-obstruction-in-cats ; https://icatcare.org/articles/lily-poisoning-in-cats ; https://icatcare.org/articles/physical-health
- AVMA (not opened): https://www.avma.org/resources-tools/pet-owners/emergency-care
- ASPCA: https://www.aspca.org/pet-care/animal-poison-control/people-foods-avoid-feeding-your-pets ; https://www.aspca.org/pet-care/animal-poison-control/toxic-and-non-toxic-plants ; https://www.aspca.org/about-us/copyright-and-reprint-policy ; https://www.aspca.org/about-us/legal-information
- Pet Poison Helpline: https://www.petpoisonhelpline.com/poisons/ ; https://www.petpoisonhelpline.com/pet-owners/basics/top-10-pet-poisons/

Pain, senior, end of life, care frequency

- Feline Grimace Scale: https://www.felinegrimacescale.com ; https://www.felinegrimacescale.com/faq ; https://www.nature.com/articles/s41598-019-55693-8
- Glasgow CMPS-SF: https://wsava.org/wp-content/uploads/2020/01/Canine-CMPS-SF.pdf ; https://eprints.gla.ac.uk/134522/1/134522.pdf
- Colorado State: https://vetmedbiosci.colostate.edu/vth/wp-content/uploads/sites/7/2020/12/canine-pain-scale.pdf
- HCPI: University of Helsinki DogRisk page (URL in section 7.4) ; https://www.mdpi.com/2076-2615/14/1/83
- Canine BPI: https://www.vet.upenn.edu/wp-content/uploads/2025/04/canine-bpi-users-guide-2017-07.pdf ; https://www.vet.upenn.edu/ryan-hospital/clinical-trials/pennchart
- LOAD: https://my.elanco.com/en_gb/product-support/pet/the-liverpool-osteoarthritis-in-dogs-load-questionnaire-access
- FMPI and CSOM: https://cvm.ncsu.edu/fmpi ; https://cvm.ncsu.edu/translational-research-in-pain/clinical-metrology-instruments
- Cognitive scales: https://www.wellbeingintlstudiesrepository.org/neurol/2 ; https://pmc.ncbi.nlm.nih.gov/articles/PMC4937160 ; https://pmc.ncbi.nlm.nih.gov/articles/PMC11149356 ; https://www.purinainstitute.com/sites/default/files/2024-02/DISHAA-Assessment-Tool.pdf
- Quality of life: https://www.animalhealthfoundation.org/downloads/Quality%20of%20Life%20Scale.pdf ; https://www.lapoflove.com/how-will-i-know-it-is-time/Lap-of-Love-Quality-of-Life-Scale.pdf ; https://vmc.vet.osu.edu/sites/default/files/documents/how-will-i-know_rev_mar2024ms_0.pdf
- Dental: https://onlinelibrary.wiley.com/doi/10.1111/jsap.70057 ; https://wsava.org/updates/advancing-dental-care-worldwide-our-updated-global-dental-guidelines-are-here ; https://wsava.org/wp-content/uploads/2020/01/Dental-Guidleines-for-endorsement_0.pdf ; https://www.aaha.org/public_documents/guidelines/aaha_dental_guidelines.pdf ; https://www.aaha.org/resources/your-pets-dental-care/ ; https://afd.avdc.org ; https://vohc.org
- Grooming and exercise: PDSA pages and terms (URLs in sections 8.2 and 8.3) ; ASPCA grooming pages (section 8.2) ; https://www.akc.org/expert-advice/vets-corner/trimming-dogs-nails ; https://thekennelclub.org.uk/search/breeds-a-to-z
- Litter boxes: https://catvets.com/resource/aafp-isfm-house-soiling-guidelines ; https://pubmed.ncbi.nlm.nih.gov/29734854 ; https://catvets.com/wp-content/uploads/2024/01/EnvironmentalNeedsGLS.pdf ; https://icatcare.org/articles/choosing-a-litter-tray-for-your-cat

Breed identification

- Apple: URLs in section 9.1 ; https://developer.apple.com/forums/thread/770524 (not opened) ; https://developer.apple.com/wwdc26/guides/ios/ (not opened)
- Datasets: URLs in section 9.2
- Models: URLs in section 9.3 ; MobileCLIP licence https://huggingface.co/apple/MobileCLIP2-S0/raw/main/LICENSE
- Visual identification studies: URLs and DOIs in section 9.4 ; Europe PMC records for PMID 26403955 and doi 10.1080/10888700902956151
- Cloud providers: URLs in section 9.5
- China generative AI measures: https://www.cac.gov.cn/2023-07/13/c_1690898327029107.htm

Copyright principle

- https://www.copyright.gov/circs/circ33.pdf
- https://www.gov.cn/guoqing/2021-10/29/content_5647633.htm
- https://eur-lex.europa.eu/legal-content/EN/TXT/HTML?uri=CELEX%3A01996L0009-20190606


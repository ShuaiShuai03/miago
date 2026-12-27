# 05 — Verified veterinary reference values

Verification date: 2026-12-27. Input: `docs/research-reference-data.md` (research pass of 2026-12-26). Nothing in the repository was changed.

## Result in brief

268 rows were checked: 220 VERIFIED, 26 CONFLICT, 21 UNVERIFIED, 1 SECONDARY.

| Section | VERIFIED | CONFLICT | UNVERIFIED | SECONDARY |
|---|---|---|---|---|
| 1 Energy (RER, MER) | 22 | 3 | 1 | 0 |
| 2 Treats | 8 | 1 | 1 | 0 |
| 3 Body condition score | 10 | 2 | 3 | 0 |
| 4 Life stages | 16 | 1 | 1 | 0 |
| 5 Vaccination | 40 | 6 | 1 | 0 |
| 6 Parasite control | 32 | 4 | 2 | 0 |
| 7 Vital signs | 16 | 3 | 1 | 0 |
| 8 Red flags | 19 | 2 | 1 | 0 |
| 9 Water intake | 7 | 2 | 3 | 0 |
| 10 Weight-loss rate | 8 | 0 | 0 | 0 |
| 11 Dental, litter, exams | 26 | 2 | 3 | 0 |
| 12 Open data | 16 | 0 | 4 | 1 |

Four findings change what should be coded: the WSAVA cat chart treats only BCS 5 as ideal; the published WSAVA dog treat table is wrong for 8–40 kg; the cat polydipsia threshold is disputed between 45, 50 and 100 mL/kg/day; and the open growth datasets hold raw weight records, not centile tables. The full list of differences from the earlier file is at the end.

## How to read this file

**Status values**

- **VERIFIED** — read in context in the guideline or publisher document itself during this pass.
- **SECONDARY** — confirmed only at a reputable secondary source, which is named.
- **CONFLICT** — sources disagree, or one source disagrees with itself. Both values are given. Each side of a conflict was itself read at source unless the row says otherwise.
- **UNVERIFIED** — could not be read at source in this pass. The row says what was tried.

**How documents were read**

- PDFs were downloaded from the publisher and their text layer searched; tables that exist only as images were opened and read visually (marked "visual").
- HTML pages were fetched directly. Where a site refused direct fetches, the page content was taken with a page-extraction tool that returns the page's own text (marked "extracted passages": the wording is the source's, but only the passages matching the query were returned, not the whole document).
- avma.org was read in the browser because it refuses automated fetches.
- Quotes are verbatim and under 25 words. In the AAHA journal PDFs the text layer prints "$" for "≥", "#" for "≤", "." for ">" and "," for "<"; the visual read confirmed the real symbols, and quotes below show the real symbols.

**Licence position (applies to every section unless a row says otherwise)**

All guideline sources below are all-rights-reserved (AAHA, WSAVA, AAFP/ISFM, ESCCAP, CAPC, TroCCAP, AHS, MSD/Merck, Cornell, AVMA, ASPCA, International Cat Care). The app may restate a formula, interval, threshold or range in its own words with a citation and link. It may not copy a table as laid out, a chart, a flowchart, descriptor wording or an illustration. Short quotes in this file are for internal verification only and should not be shipped as app copy. The only openly licensed material in scope is in section 12.

## Sources read (ID → URL)

| ID | Document | URL read |
|---|---|---|
| A21 | 2021 AAHA Nutrition and Weight Management Guidelines, JAAHA 2021;57:153–174 (PDF) | https://www.aaha.org/wp-content/uploads/globalassets/02-guidelines/2021-nutrition-and-weight-management/resourcepdfs/2021-aaha-nutrition-and-weight-management-guidelines.pdf |
| A21B | AAHA 2021 Box 1, "Energy Requirement Calculations" (PDF) | https://www.aaha.org/wp-content/uploads/globalassets/02-guidelines/2021-nutrition-and-weight-management/resourcepdfs/nutritiongl_box1.pdf |
| A21W | AAHA 2021 web page "Screening Evaluation" (extracted passages) | https://www.aaha.org/resources/2021-aaha-nutrition-and-weight-management-guidelines/screening-evaluation |
| A14 | 2014 AAHA Weight Management Guidelines, JAAHA 2014;50:1–11 (AAHA-hosted PDF; extracted passages) | https://www.aaha.org/link/a849eef45ffd480bbafaf43a8766cace.aspx |
| W11 | WSAVA Nutritional Assessment Guidelines, JSAP 2011 (PDF) | https://wsava.org/wp-content/uploads/2020/01/WSAVA-Nutrition-Assessment-Guidelines-2011-JSAP.pdf |
| WBD | WSAVA Body Condition Score chart, dog, ©2013 (PDF) | https://wsava.org/wp-content/uploads/2020/01/Body-Condition-Score-Dog.pdf |
| WBC | WSAVA Body Condition Score chart, cat, updated 13 Aug 2020 (PDF, visual) | https://wsava.org/wp-content/uploads/2020/08/Body-Condition-Score-cat-updated-August-2020.pdf |
| WCD | WSAVA calorie sheet, dogs, updated July 2020 (PDF) | https://wsava.org/wp-content/uploads/2020/07/Calorie-Needs-for-Healthy-Adult-Dogs-updated-July-2020.pdf |
| WCC | WSAVA calorie sheet, cats, updated July 2020 (PDF, visual) | https://wsava.org/wp-content/uploads/2020/07/Calorie-Needs-for-Healthy-Adult-Cats-updated-July-2020.pdf |
| WTD | WSAVA "Feeding treats to your dog" (PDF, file dated 2025-11-07; visual) | https://wsava.org/wp-content/uploads/2025/11/WSAVA_GuidetoTreats_Dogs_251107.pdf |
| WTC | WSAVA "Feeding treats to your cat" (PDF, file dated 2025-11-07) | https://wsava.org/wp-content/uploads/2025/11/WSAVA_GuidetoTreats_Cats_251107.pdf |
| MSDE | MSD Veterinary Manual table, daily maintenance energy requirements | https://www.msdvetmanual.com/multimedia/table/daily-maintenance-energy-requirements-for-dogs-and-cats |
| PNA | Pet Nutrition Alliance, "Calculating Calories Based on Pet Needs" (PDF) | https://petnutritionalliance.org/wp-content/uploads/2023/03/MER.RER_.PNA_.pdf |
| CL19 | 2019 AAHA Canine Life Stage Guidelines, JAAHA 2019;55(6):267–290 (PDF) | https://www.aaha.org/wp-content/uploads/globalassets/02-guidelines/canine-life-stage-2019/2019-aaha-canine-life-stage-guidelines-final.pdf |
| CL19W | AAHA canine life stage landing page (extracted passages) | https://www.aaha.org/resources/life-stage-canine-2019/ |
| FL21 | 2021 AAHA/AAFP Feline Life Stage Guidelines, JAAHA 2021;57(2):51–72 (PDF) | https://www.aaha.org/wp-content/uploads/globalassets/02-guidelines/feline-life-stage-2021/2021-aaha-aafp-feline-life-stage-guidelines.pdf |
| FL21T | AAHA/AAFP Feline Life Stage Table 1 (PDF) | https://www.aaha.org/wp-content/uploads/globalassets/02-guidelines/feline-life-stage-2021/finaltables/felinelifestage_table1.pdf |
| SC23 | 2023 AAHA Senior Care Guidelines for Dogs and Cats (PDF) | https://www.aaha.org/wp-content/uploads/globalassets/02-guidelines/2023-aaha-senior-care-guidelines-for-dogs-and-cats/resources/2023-aaha-senior-care-guidelines-for-dogs-and-cats.pdf |
| WV24 | WSAVA 2024 guidelines for the vaccination of dogs and cats, JSAP 2024;65(5):277–316 (WSAVA-hosted PDF) | https://wsava.org/wp-content/uploads/2024/04/WSAVA-Vaccination-guidelines-2024.pdf |
| WVD | WSAVA pet dog vaccination table, 2025 (PDF) | https://wsava.org/wp-content/uploads/2025/06/Dogs-Vaccination-Table.pdf |
| WVC | WSAVA pet cat vaccination table, 2025 (PDF) | https://wsava.org/wp-content/uploads/2025/06/Cats-Vaccination-Table.pdf |
| CV22 | 2022 AAHA Canine Vaccination Guidelines (PDF) | https://www.aaha.org/wp-content/uploads/globalassets/02-guidelines/2022-aaha-canine-vaccination-guidelines/resources/2022-aaha-canine-vaccinations-guidelines.pdf |
| CV22T | AAHA canine Table 2, original 2022 (PDF) | https://www.aaha.org/wp-content/uploads/globalassets/02-guidelines/2022-aaha-canine-vaccination-guidelines/resources/2022-aaha-core-and-noncore-vaccines-for-dogs.pdf |
| CV24T | AAHA canine Table 2, updated (PDF linked from the AAHA page) | https://24051120.fs1.hubspotusercontent-na1.net/hubfs/24051120/Guidelines%20PDFs/Canine%20Vaccination/CanineVaccineGL_OnlineTable2_updated.pdf |
| CV24W | AAHA web page "Recommendations for core and noncore canine vaccines" (extracted) | https://www.aaha.org/resources/2022-aaha-canine-vaccination-guidelines/recommendations-for-core-and-noncore-canine-vaccines |
| FV20 | 2020 AAHA/AAFP Feline Vaccination Guidelines (PDF; Table 2 read visually) | https://www.aaha.org/wp-content/uploads/globalassets/02-guidelines/feline-vaccination-guidlines/resource-center/2020-aahaa-afp-feline-vaccination-guidelines.pdf |
| E1 | ESCCAP Guideline 01, Worm Control in Dogs and Cats, 7th ed., June 2025 (PDF) | https://www.esccap.org/uploads/docs/ag51r456_0778_ESCCAP_GL1__English_2026_v23.pdf |
| E1D | ESCCAP worm management scheme fact sheet, dogs, v8 (PDF, visual) | https://www.esccap.org/uploads/docs/k37pvjys_0778_ESCCAP_GL1__Worm_Management_Scheme_Fact_Sheet__Dogs_v8.pdf |
| E1C | ESCCAP worm management scheme fact sheet, cats, v8 (PDF) | https://www.esccap.org/uploads/docs/8ra0787s_0778_ESCCAP_GL1__Worm_Management_Scheme_Fact_Sheet__Cats_v8.pdf |
| E3 | ESCCAP Guideline 03, Control of Ectoparasites, 7th ed., January 2022 (PDF) | https://www.esccap.org/uploads/docs/cgqtqpf1_0720_ESCCAP_GL3__English_v19_1p.pdf |
| CPG | CAPC General Guidelines, "Last updated · April 2025" | https://capcvet.org/guidelines/general-guidelines |
| CPH | CAPC Heartworm, "Last updated · January 2026" | https://capcvet.org/guidelines/heartworm |
| CPF | CAPC Fleas, "Last updated · September 2017" | https://capcvet.org/guidelines/fleas |
| CPT | CAPC Ticks (page shows "March 2023" and "August 2026") | https://capcvet.org/guidelines/ticks |
| TD | TroCCAP canine endoparasite guidelines, 2nd ed., March 2019 (PDF) | https://www.troccap.com/2017press/wp-content/uploads/2019/05/TroCCAP_Canine_Endo_Guidelines_English_Ver2.pdf |
| TC | TroCCAP feline endoparasite guidelines, 2nd ed., March 2019 (PDF) | https://www.troccap.com/2017press/wp-content/uploads/2019/06/TroCCAP_Feline_Endo_Guidelines_English_Ver2.pdf |
| AHS | American Heartworm Society Canine Guidelines, revised 2024 (PDF) | https://www.heartwormsociety.org/images/AHS_Canine_Guidelinesweb22NOV2024.pdf |
| MT | MSD Veterinary Manual table, normal rectal temperature ranges | https://www.msdvetmanual.com/multimedia/table/normal-rectal-temperature-ranges |
| MH | MSD Veterinary Manual table, resting heart rates | https://www.msdvetmanual.com/multimedia/table/resting-heart-rates |
| MR | MSD Veterinary Manual table, resting respiratory rates | https://www.msdvetmanual.com/multimedia/table/resting-respiratory-rates |
| MU | MSD Veterinary Manual table, urine volume and specific gravity | https://www.msdvetmanual.com/multimedia/table/urine-volume-and-specific-gravity |
| CEG | Cardiac Education Group owner handout, breathing rate (PDF) | https://cardiaceducationgroup.org/wp-content/uploads/2015/09/CEG_resp-rate_handout_FINAL-1.pdf |
| ARD | AAHA handout "Recognizing Respiratory Distress in Pets" (PDF) | https://www.aaha.org/wp-content/uploads/2024/05/Respiratory-distress-in-pets.pdf |
| CHD | Cornell Feline Health Center, "Pets Get Heart Disease Too" | https://www.vet.cornell.edu/departments-centers-and-institutes/cornell-feline-health-center/health-information/cat-health-news/pets-get-heart-disease-too |
| ACF | ACVIM consensus, feline cardiomyopathies, J Vet Intern Med 2020 (PMC full text) | https://pmc.ncbi.nlm.nih.gov/articles/PMC7255676/ |
| RIS | Rishniw et al., Res Vet Sci 2012;93(2):965–9 (PubMed abstract, PMID 22240295) | https://pubmed.ncbi.nlm.nih.gov/22240295/ |
| LJU | Ljungvall et al., J Feline Med Surg 2014;16(4):281–90 (PubMed abstract, PMID 24170428) | https://pubmed.ncbi.nlm.nih.gov/24170428/ |
| CFL | Cornell Feline Health Center, feline lower urinary tract disease | https://www.vet.cornell.edu/departments-centers-and-institutes/cornell-feline-health-center/health-information/feline-health-topics/feline-lower-urinary-tract-disease |
| ICF | International Cat Care, feline lower urinary tract disease (extracted) | https://icatcare.org/articles/feline-lower-urinary-tract-disease |
| MG | Merck Veterinary Manual, gastric dilation and volvulus in small animals | https://www.merckvetmanual.com/digestive-system/surgical-problems-of-the-gastrointestinal-tract-in-small-animals/gastric-dilation-and-volvulus-in-small-animals |
| CG | Cornell Riney Canine Health Center, GDV or bloat | https://www.vet.cornell.edu/departments-centers-and-institutes/riney-canine-health-center/canine-health-topics/gastric-dilatation-volvulus-gdv-or-bloat |
| AVF | AVMA, "First aid tips for pet owners" (read in the browser, collapsed sections included) | https://www.avma.org/resources-tools/pet-owners/emergencycare/first-aid-tips-pet-owners |
| ASP | ASPCA Poison Control | https://www.aspca.org/pet-care/animal-poison-control |
| ICL | International Cat Care, lily poisoning in cats | https://icatcare.org/articles/lily-poisoning-in-cats |
| SE24 | ACVIM consensus, status epilepticus and cluster seizures, J Vet Intern Med 2024, doi 10.1111/jvim.16928 (Europe PMC full text, PMC10800221) | https://www.ebi.ac.uk/europepmc/webservices/rest/PMC10800221/fullTextXML |
| CSZ | Cornell Riney Canine Health Center, managing seizures | https://www.vet.cornell.edu/departments-centers-and-institutes/riney-canine-health-center/canine-health-information/managing-seizures |
| ASH | AAHA senior pet owner handout, 2023 (PDF) | https://www.aaha.org/wp-content/uploads/globalassets/02-guidelines/2023-aaha-senior-care-guidelines-for-dogs-and-cats/resources/aaha-senior-care-guidelines-your-senior-pet.pdf |
| PD1 | WSAVA World Congress Proceedings 2015, D. Bruyette (VIN) | https://www.vin.com/apputil/content/defaultadv1.aspx?pId=14365&meta=vin&id=7259430 |
| PD2 | WSAVA World Congress Proceedings 2009, D. B. Church (VIN) | https://www.vin.com/apputil/content/defaultadv1.aspx?pid=11290&meta=generic&catid=33326&id=4252597 |
| PD3 | dvm360, C. A. Osborne, "The ins and outs of polyuria and polydipsia", 1 June 2003 | https://www.dvm360.com/view/ins-and-outs-polyuria-and-polydipsia |
| PD4 | Today's Veterinary Practice, stepwise approach to PU/PD (extracted passages) | https://todaysveterinarypractice.com/internal-medicine/companion-animal-polyuria-and-polydipsia |
| PD5 | Kim et al., "Primary polydipsia in a cat", JFMS Open Reports 2025;11(1) (PMC full text) | https://pmc.ncbi.nlm.nih.gov/articles/PMC11938496/ |
| WD1 | WSAVA Global Dental Guidelines, first edition (WSAVA-hosted PDF, 161 pp) | https://wsava.org/wp-content/uploads/2020/01/Dental-Guidleines-for-endorsement_0.pdf |
| WD26 | WSAVA Global Dental Guidelines, JSAP 2026;67(10):859–987 (Wiley page; extracted passages) | https://onlinelibrary.wiley.com/doi/10.1111/jsap.70057 |
| AD19 | 2019 AAHA Dental Care Guidelines for Dogs and Cats (PDF) | https://www.aaha.org/public_documents/guidelines/aaha_dental_guidelines.pdf |
| HS14 | AAFP/ISFM house-soiling guidelines, JFMS 2014;16:579–598 (PMC full text) | https://pmc.ncbi.nlm.nih.gov/articles/PMC11148882/ |
| EN13 | AAFP/ISFM Feline Environmental Needs Guidelines, JFMS 2013 (PDF) | https://catvets.com/wp-content/uploads/2024/01/EnvironmentalNeedsGLS.pdf |
| ICT | International Cat Care, choosing a litter tray | https://icatcare.org/articles/choosing-a-litter-tray-for-your-cat |
| S17 | Salt et al. 2017, PLoS ONE 12(9):e0182064 | https://journals.plos.org/plosone/article?id=10.1371/journal.pone.0182064 |
| S17D | Liverpool Data Catalogue record 377 (and its README) | https://datacat.liverpool.ac.uk/377/ |
| S22 | Salt et al. 2022, PLoS ONE 17(11):e0277531 | https://journals.plos.org/plosone/article?id=10.1371/journal.pone.0277531 |
| S22D | Liverpool Data Catalogue record 1456 (README and first rows of the CSV) | https://datacat.liverpool.ac.uk/1456/ |
| MC24 | McMillan et al. 2024, Sci Rep 14:531 (Europe PMC full text, PMC10834484) | https://www.ebi.ac.uk/europepmc/webservices/rest/PMC10834484/fullTextXML |
| T22 | Teng et al. 2022, Sci Rep 12:6415 (Europe PMC full text, PMC9050668) | https://www.ebi.ac.uk/europepmc/webservices/rest/PMC9050668/fullTextXML |
| T22G | GitHub repository kendyteng/cohort_lifetable (API listing and README) | https://github.com/kendyteng/cohort_lifetable |
| XR | Crossref records for DOIs 10.1038/s41598-023-50458-w, 10.1038/s41598-022-10341-6, 10.1111/jsap.70057 | https://api.crossref.org/works/10.1038/s41598-023-50458-w |

---

## 1. Resting energy requirement and maintenance factors

| # | Item | Exact value | Quote or location | Source | Status |
|---|---|---|---|---|---|
| 1.1 | RER formula | RER (kcal/day) = 70 × (body weight in kg)^0.75 | Box 1: "RER = BWkg0.75 × 70" (0.75 is a superscript) | A21B | VERIFIED |
| 1.2 | MER formula | MER = RER × life-stage factor | Box 1: "MER = RER × life stage factor" | A21B | VERIFIED |
| 1.3 | Worked example | 10 lb (4.5 kg) neutered dog: RER 216 kcal/day; MER 216 × 1.4 = 302 kcal/day | Box 1, "Example for a 10 lb neutered dog" | A21B | VERIFIED |
| 1.4 | Factor, neutered adult | Cat 1.2–1.4; dog 1.4–1.6 | Box 1 table, row "Neutered adults" | A21B | VERIFIED |
| 1.5 | Factor, intact adult | Cat 1.4–1.6; dog 1.6–1.8 | Box 1 table, row "Intact adult" | A21B | VERIFIED |
| 1.6 | Factor, inactive/obese prone | Cat 1.0; dog 1.0–1.2 | Box 1 table, row "Inactive/obese prone" | A21B | VERIFIED |
| 1.7 | Factor, weight loss | Cat 0.8; dog 1.0 | Box 1 table, row "Weight loss" | A21B | VERIFIED |
| 1.8 | Factor, gestation | Cat 1.6–2.0; dog 3.0 "(for last 21 days)" | Box 1 table, row "Gestation" | A21B | VERIFIED |
| 1.9 | Factor, lactation | Cat 2.0–6.0; dog 3.0 to ≥6.0 | Box 1 table, row "Lactation (based on number of offspring and weeks of lactation)" | A21B | VERIFIED |
| 1.10 | Factor, growth | Cat 2.5; dog <4 months 3.0, ≥4 months 2.0 | Box 1 table, row "Growth" | A21B | VERIFIED |
| 1.11 | Factor, work (dogs only) | Light 1.6–2.0; moderate 2.0–5.0; heavy 5.0–11.0 | Box 1 table, row "Work" | A21B | VERIFIED |
| 1.12 | Caveat on factors | Factors are estimates; adjust by body weight and BCS | "Sedentary and/or indoor pets may require less caloric intake than indicated above." | A21B | VERIFIED |
| 1.13 | Weight-loss calculations use ideal weight | Base MER for weight loss on ideal, not current, weight | p.161: "Base these calculations on ideal weight and adjust as needed for the individual patient" | A21 | VERIFIED |
| 1.14 | Mean intake during weight loss | Dogs 63 ± 10.2 kcal/kg^0.75; cats 52 ± 4.9 kcal/kg^0.711, over 12 weeks | p.161: "mean caloric intake for weight loss over a 12 wk period is 63 ± 10.2 kcal/kg0.75 in dogs" | A21 | VERIFIED |
| 1.15 | RER formula, AAHA 2014 | 70 × (ideal BW in kg)^0.75, usable at any weight | "the first equation can be used for patients of any weight" | A14 | VERIFIED |
| 1.16 | Linear RER, AAHA 2014 | 30 × (ideal BW in kg) + 70, only for 2–25 kg, and less accurate | "The second equation is used for patients weighing 2–25 kg" | A14 | VERIFIED |
| 1.17 | Linear RER validity, Merck text | ">2 kg and <45 kg" as recorded in the earlier file | Not re-read; the earlier file had it from a search excerpt and no page URL | — | UNVERIFIED |
| 1.18 | WSAVA dog MER equations (NRC 2006) | Active adult 130 × BWkg^0.75; inactive adult 95 × BWkg^0.75 | "Active Adult: 130 kcal x BWkg0.75 Inactive Adult: 95 kcal x BWkg0.75" | WCD | VERIFIED |
| 1.19 | WSAVA cat MER equations (NRC 2006) | Lean adult 100 × BWkg^0.67; obese-prone adult 130 × BWkg^0.4 | Sheet footer, exponents confirmed visually | WCC | VERIFIED |
| 1.20 | WSAVA cat calorie rows | 3.0 kg 200–210; 4.0 kg 225–250; 5.0 kg 250–290; 6.0 kg 265–330 kcal/day (full range 1.0 kg 100–130 to 7.0 kg 280–370) | Table "Kilocalories/day" | WCC | VERIFIED |
| 1.21 | WSAVA dog calorie rows | 5 kg 280–351; 10 kg 470–590; 20 kg 790–993; 30 kg 1080–1346; 40 kg 1340–1670 kcal/day | Table "Kilocalories/day" | WCD | VERIFIED |
| 1.22 | Neutered adult dog factor | AAHA 1.4–1.6; MSD 1.6; PNA 1.6 | A21B row "Neutered adults"; MSDE "Neutered 1.6 × RER"; PNA "Neutered adult 1.6 * RER" | A21B, MSDE, PNA | CONFLICT |
| 1.23 | Obesity-prone/inactive dog factor | AAHA 1.0–1.2; MSD 1.4; PNA 1.2–1.4 | A21B; MSDE "Obesity prone 1.4 × RER"; PNA "Overweight-prone/inactive 1.2-1.4 * RER" | A21B, MSDE, PNA | CONFLICT |
| 1.24 | Cat weight-loss factor | AAHA 0.8; PNA 0.8–1.0 | A21B; PNA "Weight loss/obese ... 0.8-1.0 * RER" (feline column) | A21B, PNA | CONFLICT |
| 1.25 | Individual variation | Up to 50% from predicted values | "individual animals can vary by as much as 50% from the predicted values" | PNA | VERIFIED |
| 1.26 | MSD factors (for reference) | Dogs: intact 1.8, neutered 1.6, obesity prone 1.4, puppies <4 mo 3, >4 mo 2. Cats: intact 1.4, neutered 1.2, obesity prone 1, kittens 2.5 (footnote: kittens can be fed free choice) | MSD table rows | MSDE | VERIFIED |

Notes for coding:

- Use A21B (AAHA) as the single factor table and show the range, not a point value. Where MSD or PNA differ (1.22–1.24), the AAHA range is the lower or wider one.
- The WSAVA sheets use direct NRC equations, not RER × factor, and the cat equation uses exponents 0.67 and 0.4. Do not mix the two systems in one calculation.

## 2. Treat allowance (10% of daily calories)

| # | Item | Exact value | Quote or location | Source | Status |
|---|---|---|---|---|---|
| 2.1 | AAHA split | Complete and balanced food ≥90% of intake; treats and other items ≤10% | p.159: "represents ≥90% of total intake whereas treats and other food items make up ≤10%" | A21 | VERIFIED |
| 2.2 | AAHA advice to owners | All additional items ≤10% of total daily calories | p.161: "maintain all additional item intake to ≤10% total daily caloric intake" | A21 | VERIFIED |
| 2.3 | AAHA risk statement | More than 10% from non-complete food dilutes nutrients | p.157: "food calories at >10% of a patient's daily caloric intake dilute essential nutrients" | A21 | VERIFIED |
| 2.4 | AAHA screening flowchart | ">10% treat allowance?" is a trigger for extended evaluation | Figure 2 (visual), box "Have you identified" | A21 | VERIFIED |
| 2.5 | WSAVA 2011 | Treats above 10% of calories listed as a nutritional risk factor | Table 1: "Snacks, treats, table food > 10% of total calories" | W11 | VERIFIED |
| 2.6 | WSAVA treat guide wording | The guide uses two phrasings: "less than 10%" (p.1) and "no more than 10%" (p.2) | "Treats should make up no more than 10% of a dog's daily calorie intake." | WTD, WTC | VERIFIED |
| 2.7 | What counts as a treat | Any food given in addition to the complete diet | "Treats include any food items that are given to your dog in addition to a complete and balanced diet." | WTD, WTC | VERIFIED |
| 2.8 | WSAVA cat treat table | 2.5 kg 18; 3 kg 20; 3.5 kg 21; 4 kg 22; 4.5 kg 24; 5 kg 25; 5.5 kg 26; 6 kg 26; 7 kg 28 kcal/day | Table "Daily calorie intake from treats" | WTC | VERIFIED |
| 2.9 | WSAVA dog treat table | Printed values: 2 kg 14; 4 kg 24; 6 kg 32; 8, 10, 15, 20, 25, 30, 35 and 40 kg all 32; 45 kg 146 kcal/day. Ten percent of the WSAVA calorie sheet's lower bound would be 47 at 10 kg and 79 at 20 kg | Table read visually; the repeated 32 is what the PDF prints | WTD vs WCD | CONFLICT |
| 2.10 | Original evidence for the 10% figure | Not located | No primary study was found; AAHA and WSAVA state it without a trial citation in the passages read | — | UNVERIFIED |

Notes for coding:

- Code the rule as "treats ≤10% of the daily calorie target" (AAHA wording, 2.2) and compute the allowance from the pet's own MER.
- Do not code the WSAVA dog treat table (2.9). The earlier file said the PDF text layer was corrupted. It is not: the published table itself repeats 32 kcal for every weight from 6 to 40 kg, which cannot be 10% of the calorie needs on WSAVA's own sheet. The 2, 4, 6 and 45 kg cells do equal 10% of the sheet's lower bound (my arithmetic on values read: 140, 240, 320 and 1460 kcal).

## 3. Body condition score (9-point scale)

| # | Item | Exact value | Quote or location | Source | Status |
|---|---|---|---|---|---|
| 3.1 | WSAVA dog chart bands | Under ideal 1–3; ideal 4–5; over ideal 6–9 | Chart headings "UNDER IDEAL", "IDEAL", "OVER IDEAL" with score numbers | WBD | VERIFIED |
| 3.2 | WSAVA cat chart bands | Under ideal 1–4; ideal 5 only; over ideal 6–9 | Chart read visually: four descriptors under "UNDER IDEAL", one (5) under "IDEAL" | WBC | VERIFIED |
| 3.3 | WSAVA cat chart footnote | 6/9 can be acceptable in some cats | "A body condition score of 6/9 may be acceptable in some cats, especially older cats." | WBC | VERIFIED |
| 3.4 | WSAVA 2011 goal | 4 to 5 of 9 for most pets | "The goal for most pets is a BCS of 4 to 5 of 9." | W11 | VERIFIED |
| 3.5 | WSAVA 2011 disease risk | Risk associations rise above 6 of 9 | "risk associations with higher BCS in adult animals appear to increase above 6 of 9" | W11 | VERIFIED |
| 3.6 | AAHA trigger for extended assessment | BCS <4/9 or >5/9 | p.157: "A BCS <4/9 or >5/9, MCS with any degree of loss, and unexplained weight change" | A21 | VERIFIED |
| 3.7 | Ideal score for cats | WSAVA cat chart: 5 only (4 is "under ideal"). WSAVA 2011 text and AAHA 2021: 4–5 for both species (AAHA Table 2 prints "Ideal" on the BCS 4 row and a dash on the BCS 5 row) | See 3.2, 3.4, 3.6, 3.9 | WBC vs W11, A21 | CONFLICT |
| 3.8 | Body fat per BCS point | Each point = 5% more body fat | p.155: "Every incremental increase in BCS is equivalent to a 5% increase in BF%" | A21 | VERIFIED |
| 3.9 | AAHA Table 2 | BCS 4: 15–19% BF, "Ideal". BCS 5: 20–24%, dash. BCS 6: 25–29%, 10% overweight. BCS 7: 30–34%, 20%. BCS 8: 35–39%, 30%. BCS 9: 40–45+%, 40%. >9: >40% | Table 2, "Summary of BCS Scales and Their Relationship with BF and BW" (visual, p.157) | A21 | VERIFIED |
| 3.10 | Percent overweight per point | 10% of body weight per point above 5. The journal PDF prints "each BCS ≥5/9"; the AAHA web page prints "each BCS >5/9". Table 2 agrees with ">5": 5 is not overweight | PDF p.155: "each BCS ≥5/9 is equivalent to being 10% overweight"; web: "each BCS >5/9" | A21 vs A21W | CONFLICT |
| 3.11 | Ideal weight estimate | Ideal weight = current BW × (100 − % body fat) ÷ 0.8 | Table 2 footnote: "Current BW × (100 – % BF) ÷ 0.8. Lean mass is 80% of ideal weight, assuming 20% BF." | A21 | VERIFIED |
| 3.12 | Species split | AAHA Table 2 is not split by species | Table 2 has no dog/cat columns | A21 | VERIFIED |
| 3.13 | BCS 10% rule, AAHA 2014 | Same rule stated in 2014 | Not returned in the passages extracted in this pass; earlier file has it from ranked excerpts | A14 | UNVERIFIED |
| 3.14 | 10–15% per point (Purina Institute; FEDIAF 2025 Annex 7.1) | As recorded in the earlier file | Not re-read in this pass (outside the listed sources) | — | UNVERIFIED |
| 3.15 | Laflamme 1997 original papers | Not available online | Citations appear on the WSAVA charts only | WBD, WBC | UNVERIFIED |

Notes for coding:

- Dogs: ideal 4–5. Cats: the app must pick a rule and say which. The cautious reading is "5 is ideal; 4 is lean and acceptable to AAHA but 'under ideal' on the WSAVA cat chart; 6 may be acceptable in some older cats". Do not show a cat at 4/9 as a problem without that context, and do not show it as "ideal" citing the WSAVA chart.
- Percent overweight: use (BCS − 5) × 10% for BCS 6–9, citing AAHA 2021 Table 2. The "≥5" in the PDF sentence is a wording slip that the table and the web page resolve.
- The WSAVA charts need an approved request before any reproduction and must be used whole and unmodified (SOP quoted in the earlier file; not re-read). Write original descriptors.

## 4. Life-stage definitions

| # | Item | Exact value | Quote or location | Source | Status |
|---|---|---|---|---|---|
| 4.1 | Dog: puppy | Birth to end of rapid growth, about 6–9 months, varying with breed and size | Table 1: "Birth to cessation of rapid growth (~6–9 mo, varying with breed and size)" | CL19 | VERIFIED |
| 4.2 | Dog: young adult | End of rapid growth to physical and social maturity, by 3–4 years in most dogs | Table 1: "maturation, which occurs in most dogs by 3 to 4 yr of age" | CL19 | VERIFIED |
| 4.3 | Dog: mature adult | From maturity until the last 25% of estimated lifespan | Table 1: "until the last 25% of estimated lifespan (breed and size dependent)" | CL19 | VERIFIED |
| 4.4 | Dog: senior | The last 25% of estimated lifespan | Table 1: "The last 25% of estimated lifespan through end of life" | CL19 | VERIFIED |
| 4.5 | Dog: end of life | Terminal stage, not age-defined | Table 1: "Terminal stage (depends on the specific pathologies)" | CL19 | VERIFIED |
| 4.6 | No fixed ages for mature and senior dogs | The guideline deliberately gives none | p.269: "estimates of inclusive ages are not uniform and therefore are not proposed" | CL19 | VERIFIED |
| 4.7 | How size and breed move the senior threshold | Only through estimated lifespan: "generally predicted by breed lifespan". The guideline gives no size-band ages; its Table 3 lists outside lifespan resources | p.269: "an individual dog's lifespan, generally predicted by breed lifespan" | CL19 | VERIFIED |
| 4.8 | AAHA landing page ages | The AAHA landing page labels "Mature Adult (7-10 years)" and "Senior (10+ years)", which Table 1 and the paper do not support | Headings on the landing page | CL19W vs CL19 | CONFLICT |
| 4.9 | AAHA Senior Care 2023, dogs and cats | No single senior age; dogs use the last-25% rule; cats over 10 years | p.2: "there is no specific age for senior status" | SC23 | VERIFIED |
| 4.10 | Cat: kitten | Birth up to 1 year | Table 1: "Kitten / Birth up to 1 year" | FL21T, FL21 | VERIFIED |
| 4.11 | Cat: young adult | 1–6 years; the text says "from 1 year through 6 years" | p.53: "young adult, from 1 year through 6 years" | FL21 | VERIFIED |
| 4.12 | Cat: mature adult | 7–10 years | p.53: "mature adult, from 7 to 10 years" | FL21 | VERIFIED |
| 4.13 | Cat: senior | Over 10 years | p.53: "and senior, aged over 10 years"; Table 1: "Senior >10 years" | FL21, FL21T | VERIFIED |
| 4.14 | Cat: end of life | Not age-specific | p.53: "The fifth, end-of-life stage can occur at any age." | FL21 | VERIFIED |
| 4.15 | Cat bands are not absolutes | Individual variation acknowledged | p.53: "inevitably arbitrary demarcations along a spectrum and not absolutes" | FL21 | VERIFIED |
| 4.16 | Feline guideline citation | Quimby J, Gowland S, Carney HC, DePorter T, Plummer P, Westropp J. JFMS 2021;23(3):211–233; JAAHA 2021;57(2):51–72 | PDF title block and abstract | FL21 | VERIFIED |
| 4.17 | Canine guideline citation | Creevy KE et al. JAAHA 2019;55(6):267–290 | PubMed record | https://pubmed.ncbi.nlm.nih.gov/?term=2019+AAHA+Canine+Life+Stage+Guidelines | VERIFIED |
| 4.18 | International Cat Care six-stage scheme | As recorded in the earlier file | Not re-read in this pass (not in the listed scope) | — | UNVERIFIED |

Notes for coding:

- Dogs: compute the senior boundary as 0.75 × an estimated lifespan and label it an estimate. AAHA supplies no lifespan table, so the lifespan input must come from section 12 and carries that source's metric.
- Do not use the "7–10 / 10+" ages from the AAHA landing page (4.8).
- Cats: "through 6 years" closes most of the gap the earlier file flagged between 6 and 7. Bands in code: <1, 1 to <7, 7 to 10, >10. This is still an interpretation of "through 6 years" and "aged over 10 years"; say so.

## 5. Vaccination

### 5a. Core and non-core designations

| # | Item | Exact value | Quote or location | Source | Status |
|---|---|---|---|---|---|
| 5.1 | WSAVA dog core, worldwide | CDV, CAV, CPV | PDF p.3: "canine distemper virus (CDV), canine adenovirus type 1 (CAV) and canine parvovirus type 2 (CPV)" | WV24 | VERIFIED |
| 5.2 | WSAVA cat core, worldwide | FPV, FCV, FHV | PDF p.3: "feline parvovirus (FPV), feline calicivirus (FCV) and feline herpesvirus-1 (FHV)" | WV24 | VERIFIED |
| 5.3 | WSAVA rabies | Core for dogs and cats where rabies is endemic, with or without a legal requirement | PDF p.3: "(i.e. rabies vaccines are core in those places), even if there is no legal requirement for this" | WV24 | VERIFIED |
| 5.4 | WSAVA leptospirosis | Core for dogs where endemic, serogroups known and suitable vaccines available | PDF p.3: "the vaccines should be considered core in those places" | WV24 | VERIFIED |
| 5.5 | WSAVA FeLV | Core where FeLV is endemic for cats under 1 year and adults with outdoor access or living with such cats | PDF p.3: "core for young cats (<1 year of age) and for adult cats with outdoor access" | WV24 | VERIFIED |
| 5.6 | WSAVA non-core, dogs | Parainfluenza, Bordetella bronchiseptica, Borrelia, canine influenza ("Licensed only in USA"), leishmaniosis, canine herpesvirus-1 (pregnant bitches) | Table heading "NON-CORE VACCINES FOR PET DOGS" | WVD | VERIFIED |
| 5.7 | WSAVA not recommended, dogs | Canine enteric coronavirus, Giardia, Microsporum canis | "are considered not recommended for pet dogs" | WVD | VERIFIED |
| 5.8 | WSAVA non-core, cats | FIV, Chlamydia felis, Bordetella bronchiseptica | Table heading "NON-CORE VACCINES FOR PET CATS" | WVC | VERIFIED |
| 5.9 | WSAVA not recommended, cats | Feline infectious peritonitis, Giardia, Microsporum canis | "are considered not recommended for pet cats" | WVC | VERIFIED |
| 5.10 | AAHA dog core (current) | Distemper, adenovirus, parvovirus (± parainfluenza), Leptospira (killed, 4-serovar), rabies | Web: "canine distemper virus, canine adenovirus type 2, canine parvovirus type 2, leptospirosis and rabies" | CV24W, CV24T | VERIFIED |
| 5.11 | AAHA dog non-core (current) | Borrelia burgdorferi, Bordetella (± parainfluenza), canine influenza H3N8/H3N2, Crotalus atrox toxoid | Table 2, "NONCORE VACCINES" | CV24T | VERIFIED |
| 5.12 | Leptospirosis status | AAHA (2024 update): core for all dogs. WSAVA 2024: core only where endemic. The original 2022 AAHA Table 2 PDF still lists Leptospira as non-core | CV22T lists it under "NONCORE"; CV24T under "CORE" | CV24T vs WV24 (and CV22T) | CONFLICT |
| 5.13 | AAHA/AAFP cat core | FHV-1, FCV, FPV, rabies, and FeLV for cats under 1 year | p.253: "vaccines for FHV-1, FCV, FPV, rabies, and FeLV (cats younger than 1 year old) as core vaccines" | FV20 | VERIFIED |
| 5.14 | AAHA/AAFP cat non-core | FeLV for cats over 1 year, Chlamydia felis, Bordetella bronchiseptica | p.253: "FeLV (for cats older than 1 year), Chlamydia felis, and Bordetella bronchiseptica vaccines" | FV20 | VERIFIED |
| 5.15 | Rabies and FeLV for cats | AAHA/AAFP: rabies and FeLV (<1 year) core for all pet cats. WSAVA: each core only where the disease is endemic | See 5.3, 5.5, 5.13 | FV20 vs WV24 | CONFLICT |

### 5b. Puppy and kitten series, boosters

| # | Item | Exact value | Quote or location | Source | Status |
|---|---|---|---|---|---|
| 5.16 | WSAVA series, executive summary | Multiple core doses every 2–4 weeks; final dose at 16 weeks or older | PDF p.3: "every 2 to 4 weeks, with the final dose being delivered at 16 weeks of age or older" | WV24 | VERIFIED |
| 5.17 | WSAVA single-dose case | If only one dose is possible, give core vaccines at 16+ weeks | PDF p.3: "vaccination should be with the core vaccines at 16+ weeks of age" | WV24 | VERIFIED |
| 5.18 | WSAVA early booster | Revaccinate at or after 26 weeks instead of waiting to 12–16 months | PDF p.3: "Revaccination at or after 26 weeks of age (rather than waiting until 12 to 16 months of age)" | WV24 | VERIFIED |
| 5.19 | WSAVA serology | Supported from 20 weeks onward | PDF p.3: "serological testing from 20 weeks of age onwards" | WV24 | VERIFIED |
| 5.20 | WSAVA dog text | Start 6–8 weeks, then every 2–4 weeks to 16 weeks or older | PDF p.11: "at 6 to 8 weeks of age, then every 2 to 4 weeks until 16 weeks of age or older" | WV24 | VERIFIED |
| 5.21 | WSAVA cat text | Start 6–8 weeks, every 2–4 weeks to 16 weeks or older, then a dose at 26 weeks or older | PDF p.16: "with a subsequent dose given at 26 weeks of age or older" | WV24 | VERIFIED |
| 5.22 | WSAVA dog table, core (CPV + CDV + CAV-2) | Start no earlier than 6 weeks; every 3–4 weeks until 16 weeks; high risk: to 20 weeks, every 2–3 weeks | "Start no earlier than 6 weeks of age. Revaccinate every 3–4 weeks until 16 weeks of age." | WVD, WV24 Table 1 | VERIFIED |
| 5.23 | WSAVA dog table, dogs >16 weeks | One MLV or recombinant dose likely protects most dogs; some labels say two doses 2–4 weeks apart | "a single dose of MLV or recombinant vaccine will likely protect most dogs" | WVD | VERIFIED |
| 5.24 | WSAVA dog core revaccination | Consider about 6 months; then at 3 years of age; then no more often than every 3 years | "revaccinate at 3 years of age and thereafter no more frequently than every 3 years" | WVD | VERIFIED |
| 5.25 | WSAVA text versus table | Text: start 6–8 weeks, every 2–4 weeks, booster at ≥26 weeks. Table: no earlier than 6 weeks, every 3–4 weeks, booster at about 6 months | See 5.20 and 5.22 | WV24 vs WVD | CONFLICT |
| 5.26 | WSAVA dog rabies | Local law first; in some countries not before 12 weeks; revaccinate at 1 year of age (or 1 year after the primary dose); 1- or 3-year products | "Revaccination at 1 year of age (or in some countries 1 year after the primary vaccination) is required." | WVD | VERIFIED |
| 5.27 | WSAVA dog leptospirosis | First dose usually from 8 weeks; second 2–4 weeks later; then annually | "Initial dose is usually from 8 weeks of age." Revaccination cell: "Annually." | WVD | VERIFIED |
| 5.28 | WSAVA cat table, core | Start no earlier than 6 weeks; every 3–4 weeks until 16 weeks; high risk to 20 weeks every 2–3 weeks | "Start no earlier than 6 weeks of age and revaccinate every 3–4 weeks until 16 weeks of age." | WVC | VERIFIED |
| 5.29 | WSAVA cat core revaccination | Consider about 6 months; low-risk cats at 3 years of age then no more often than every 3 years; higher-risk cats up to annually | "revaccinate \"low risk\" cats at 3 years of age and then no more frequently than every 3 years" | WVC | VERIFIED |
| 5.30 | WSAVA cat, inactivated core vaccine | Same series; low risk every 3 years, annual for higher risk | "Annual revaccination is advised for cats at higher risk." | WVC | VERIFIED |
| 5.31 | WSAVA cat rabies | Local regulations first, otherwise the product leaflet | "Follow local regulations as a priority. If there are no regulations, follow the product leaflet." | WVC | VERIFIED |
| 5.32 | WSAVA cat FeLV | From 8 weeks; second dose 3–4 weeks later; booster 1 year after the series; then annually at high risk, or every 2–3 years per leaflet at low risk | "Revaccinate 1 year following the last dose of the initial series." | WVC | VERIFIED |
| 5.33 | AAHA dog core series | At least 3 doses between 6 and 16 weeks, 2–4 weeks apart; over 16 weeks: 2 doses 2–4 weeks apart | "At least 3 doses of a combination vaccine between 6 and 16 weeks, 2-4 weeks apart." | CV24T | VERIFIED |
| 5.34 | AAHA dog core boosters | One dose within 1 year after the series, then every 3 years | "Administer subsequent boosters at intervals of 3 years." | CV24T | VERIFIED |
| 5.35 | AAHA dog leptospirosis | Two doses 2–4 weeks apart starting at 12 weeks; one dose within 1 year; then annually | "Two doses, 2-4 weeks apart, starting at 12 weeks of age." | CV24T | VERIFIED |
| 5.36 | AAHA dog rabies | As required by law | "As required by law." | CV24T | VERIFIED |
| 5.37 | First booster after the puppy series | WSAVA: consider about 6 months (≥26 weeks). AAHA: within 1 year after the last dose | See 5.24 and 5.34 | WVD vs CV24T | CONFLICT |
| 5.38 | Leptospirosis starting age | WSAVA: usually from 8 weeks. AAHA: starting at 12 weeks | See 5.27 and 5.35 | WVD vs CV24T | CONFLICT |
| 5.39 | AAHA/AAFP kitten series (parenteral) | No earlier than 6 weeks, then every 3–4 weeks until 16–20 weeks | Table 2 (visual): "No earlier than 6 weeks of age and then q 3–4 weeks until 16–20 weeks of age" | FV20 | VERIFIED |
| 5.40 | AAHA/AAFP cats over 16 weeks | Live vaccine: one or two doses. Inactivated: two doses 3–4 weeks apart | Table 2 (visual): "One or two doses of a combination vaccine"; "Two doses q 3–4 weeks apart" | FV20 | VERIFIED |
| 5.41 | AAHA/AAFP cat core revaccination | Consider at 6 months instead of 1 year; then every 3 years. Intranasal: annually | Table 2 (visual): "Revaccinate q 3 years thereafter"; "Revaccinate annually" | FV20 | VERIFIED |
| 5.42 | AAHA/AAFP FeLV | Two doses 3–4 weeks apart from 8 weeks; revaccinate 12 months after the series; then annually (high risk) or every 2–3 years where licensed (lower risk) | Table 2 (visual): "Every 2–3 years, where product licensure allows" | FV20 | VERIFIED |
| 5.43 | AAHA/AAFP cat rabies | Label and local law; 3-year interval with a 3-year product where law permits | Table 2 (visual): "recommends a 3-year vaccination interval using a 3-year labeled vaccine" | FV20 | VERIFIED |
| 5.44 | End of the kitten series | WSAVA table: until 16 weeks (20 weeks in high-risk situations). AAHA/AAFP: until 16–20 weeks | See 5.28 and 5.39 | WVC vs FV20 | CONFLICT |
| 5.45 | AAHA canine guideline citation | Ellis J et al. JAAHA 2022;58(5):213–230. A separate "2022 AAHA Canine Vaccination Guidelines (2024 Update)" is indexed as JAAHA 2024;60(6):1–19. The AAHA-hosted PDF prints "58:1–19" | PubMed records | https://pubmed.ncbi.nlm.nih.gov/?term=2022+AAHA+Canine+Vaccination+Guidelines | VERIFIED |
| 5.46 | AAHA/AAFP feline vaccination citation | Stone AES et al. JFMS 2020;22(9):813–830; JAAHA 2020;56(4):249–265 per the abstract (page footers print "56:5 Sep/Oct 2020") | PDF abstract and footers | FV20 | VERIFIED |
| 5.47 | ABCD (European cats) schedule | As recorded in the earlier file | Not re-read in this pass (not in the listed scope) | — | UNVERIFIED |

Notes for coding:

- Default global schedule (WSAVA tables): core series not before 6 weeks, every 3–4 weeks, last dose at 16 weeks or older; consider a dose at about 6 months; next at 3 years of age; then no more often than every 3 years for modified-live core vaccines. Rabies always follows local law, then the product leaflet.
- Each CONFLICT row is a real regional difference. Store the guideline name with each rule and let region select it; never merge them into one schedule.
- These intervals are for the vaccine types named. Inactivated cat core vaccines and local products may need annual boosters (5.30); the reminder text should defer to the vet and the product leaflet.

## 6. Parasite control

| # | Item | Exact value | Quote or location | Source | Status |
|---|---|---|---|---|---|
| 6.1 | ESCCAP puppies | First treatment at 14 days, every 2 weeks until 2 weeks after weaning; monthly to 6 months if risk continues | p.13: "from 14 days old. The treatment should then be repeated fortnightly until two weeks after weaning" | E1 | VERIFIED |
| 6.2 | ESCCAP kittens, guideline text | First treatment at 3 weeks, every 2 weeks until 2 weeks after weaning; monthly to 6 months if risk continues | p.13: "fortnightly treatment can begin at three weeks of age and be repeated fortnightly until two weeks after weaning" | E1 | VERIFIED |
| 6.3 | ESCCAP kittens, end of fortnightly dosing | Guideline text p.13: "until two weeks after weaning". Figure 2 (p.10) and the cat fact sheet: "every 2 weeks until weaning" | Fig. 2: "For the first time at 3 weeks of age, then every 2 weeks until weaning." | E1 text vs E1 Fig. 2, E1C | CONFLICT |
| 6.4 | ESCCAP dogs, risk group A (indoor, no raw meat, no prey, no slugs) | 1–2 times a year against intestinal nematodes, or faecal test and treat on findings | "Treat 1–2 times a year against intestinal nematodes" | E1 Fig. 1, E1D | VERIFIED |
| 6.5 | ESCCAP dogs, risk group B | 4 times a year against intestinal nematodes | "Treat 4 times a year against intestinal nematodes" | E1 Fig. 1, E1D | VERIFIED |
| 6.6 | ESCCAP dogs, risk group C | 4–12 times a year against intestinal nematodes and lungworms; 4–12 times a year against tapeworms | "Treat 4–12 times a year against tapeworms" | E1 Fig. 1, E1D | VERIFIED |
| 6.7 | ESCCAP dogs, risk group D | 4–12 times a year against intestinal nematodes and lungworms; 12 times a year against tapeworms | "Treat 12 times a year against tapeworms" | E1 Fig. 1, E1D | VERIFIED |
| 6.8 | ESCCAP dogs, how the flowchart branches | Indoor box leads to A. The outdoor-access box has two exits: YES leads to D; NO leads to the question about eating slugs, snails or grass, where NO gives B and YES gives C | Flowchart read visually; question box: "The dog has a tendency to eat slugs and snails or has contact with them and/or eats grass" | E1D | VERIFIED |
| 6.9 | ESCCAP cats, risk group A (indoor only) | 1–2 times a year against intestinal nematodes | "Treat 1–2 times a year against intestinal nematodes" | E1 Fig. 2, E1C | VERIFIED |
| 6.10 | ESCCAP cats, risk group B (free to roam) | 4–12 times a year against intestinal nematodes and 4–12 times a year against tapeworms | "Treat 4–12 times a year against tapeworms" | E1 Fig. 2, E1C | VERIFIED |
| 6.11 | ESCCAP unknown risk | Deworm or test at least 4 times a year; 1–3 a year is not enough | "Studies have shown that 1–3 annual dewormings do not provide sufficient protection." | E1, E1D | VERIFIED |
| 6.12 | ESCCAP monthly treatment | Recommended in risk scenarios such as small children in the home plus frequent infection risk | p.13: "monthly treatment will minimise the risk of patent infections and is recommended in risk scenarios" | E1 | VERIFIED |
| 6.13 | ESCCAP homes with small children | Monthly deworming or monthly faecal test, depending on risk; "small children" is defined as below 5–6 years | "Dogs sharing homes with small children (below 5–6 years)" | E1D, E1C | VERIFIED |
| 6.14 | ESCCAP raw-fed dogs | Tapeworm treatment every 4 weeks if raw meat is not adequately heated or frozen | "should be treated for tapeworms every 4 weeks" | E1D | VERIFIED |
| 6.15 | ESCCAP Echinococcus granulosus areas | Dogs with access to offal or carcasses: at least every 6 weeks | p.8: "treated with a product effective against this parasite at least every six weeks" | E1 | VERIFIED |
| 6.16 | ESCCAP heartworm, endemic areas | Monthly macrocyclic lactone (or per package insert) through mosquito season plus 30 days | "during the mosquito season and for a 30-day period after the end of the mosquito season" | E1D, E1C | VERIFIED |
| 6.17 | ESCCAP fleas | Year-round control may be needed | p.9: "flea infestation can occur throughout the year, thus year-round flea control might be necessary" | E3 | VERIFIED |
| 6.18 | ESCCAP ticks | Cover the whole period ticks are active; at least the tick season; year-round where reinfestation risk is ongoing; interval per product label | p.16: "Tick prophylaxis should cover the entire period during which ticks are active." | E3 | VERIFIED |
| 6.19 | CAPC year-round control | Year-round broad-spectrum control against heartworm, intestinal parasites, fleas and ticks | "Administer year-round broad-spectrum parasite control with efficacy against heartworm, intestinal parasites, fleas, and ticks." | CPG | VERIFIED |
| 6.20 | CAPC puppies and kittens | Start at 2 weeks, repeat every 2 weeks until regular broad-spectrum control begins | "starting at 2 weeks of age and repeating every 2 weeks until regular broad-spectrum parasite control begins" | CPG | VERIFIED |
| 6.21 | CAPC fallback schedule | From 2 weeks every 2 weeks to 2 months; monthly to 6 months; quarterly thereafter; adults 4 times a year | "repeating every 2 weeks until 2 months of age, monthly until 6 months of age, and quarterly thereafter" | CPG | VERIFIED |
| 6.22 | CAPC faecal tests | At least 4 in the first year; at least 2 a year for healthy adults | "fecal testing should be conducted at least two times per year" | CPG | VERIFIED |
| 6.23 | CAPC heartworm | Year-round for all dogs and all cats; annual testing of dogs | "All dogs, regardless of their lifestyle, should be on year-round heartworm prevention." (same sentence for cats) | CPH | VERIFIED |
| 6.24 | CAPC heartworm starting age | Not stated on the CAPC heartworm page | Page searched for a starting age; none present | CPH | UNVERIFIED |
| 6.25 | CAPC fleas | Year-round, lifelong, for all dogs and cats | "All dogs should be treated year-round and throughout their life with flea control products" | CPF | VERIFIED |
| 6.26 | CAPC ticks | Year-round tick control | "CAPC supports year-round use of tick-control products on pets." | CPT | VERIFIED |
| 6.27 | TroCCAP dogs | Puppies every 2 weeks from 2 weeks to 8 weeks of age, then monthly; adults monthly; faecal test at least every 3 months | p.6: "then monthly thereafter. Adults dogs should be dewormed monthly." | TD | VERIFIED |
| 6.28 | TroCCAP dog heartworm | Start macrocyclic lactone at 6–8 weeks; test annually | p.35: "should commence as early as possible (6-8 weeks of age), according to labelled recommendations" | TD | VERIFIED |
| 6.29 | TroCCAP kittens | Ascarids: at 3 weeks then every 2 weeks to 10 weeks. Outdoor/contaminated settings: from 2 weeks, every 2 weeks to at least 10 weeks | p.5: "treated for ascarids at 3 weeks of age and fortnightly thereafter until 10 weeks of age" | TC | VERIFIED |
| 6.30 | TroCCAP adult cats | General bullet: deworm "regularly", monthly for higher-risk cats. Hookworm section: all cats monthly. Faecal tests twice a year | p.12: "Thereafter, all cats should be treated monthly."; p.6: higher-risk cats "should be dewormed monthly" | TC | VERIFIED |
| 6.31 | TroCCAP cat heartworm | Monthly prophylaxis where canine infection is endemic | "Monthly heartworm prophylaxis is recommended in areas where canine infection is endemic." | TC | VERIFIED |
| 6.32 | AHS start of prevention | As early as possible, no later than 8 weeks of age | p.11: "as early as possible, no later than 8 weeks of age" | AHS | VERIFIED |
| 6.33 | AHS frequency | Year-round; monthly oral or topical, or injectable at 6- or 12-month intervals | p.11: "administered monthly either orally or topically, or parenterally at 6-month or 12-month intervals" | AHS | VERIFIED |
| 6.34 | AHS testing | Annual antigen and microfilaria test for dogs over 7 months | p.15: "annual screening for all dogs over 7 months of age with both an antigen and a microfilaria test" | AHS | VERIFIED |
| 6.35 | First deworming age, kittens | ESCCAP 3 weeks; CAPC 2 weeks; TroCCAP 3 weeks (2 weeks in contaminated outdoor settings) | See 6.2, 6.20, 6.29 | E1 vs CPG vs TC | CONFLICT |
| 6.36 | Adult deworming frequency | ESCCAP risk-based (1–2, 4, or 4–12 times a year); CAPC year-round monthly, or 4 times a year as fallback; TroCCAP monthly | See 6.4–6.10, 6.19, 6.21, 6.27 | E1 vs CPG vs TD | CONFLICT |
| 6.37 | Heartworm prevention season | CAPC and AHS: year-round. ESCCAP: mosquito season plus 30 days | See 6.16, 6.23, 6.33 | CPH, AHS vs E1D | CONFLICT |
| 6.38 | ESCCAP GL5 (vector-borne diseases) | Not opened | Outside this pass | — | UNVERIFIED |

Notes for coding:

- 6.8 resolves the "C versus D criteria" gap in the earlier file, with one caution: the flowchart does not label which sentence of the outdoor box the YES/NO answers. The reading that fits the treatment cells is that YES means the hunting, prey, offal or raw-meat behaviour (group D, monthly tapeworm treatment). Mark this as an interpretation and get it confirmed by a veterinary reviewer or ESCCAP before coding the branch.
- All three bodies defer to the product label for the actual dosing interval. The app should show a frequency band and its source, never a product dose.
- Region decides the rule set (Europe ESCCAP, North America CAPC/AHS, tropics TroCCAP).

## 7. Normal resting vital signs

| # | Item | Exact value | Quote or location | Source | Status |
|---|---|---|---|---|---|
| 7.1 | Rectal temperature, dog | 37.5–39.2 °C (99.5–102.5 °F) | MSD table row "Dog" | MT | VERIFIED |
| 7.2 | Rectal temperature, cat | 38.1–39.2 °C (100.5–102.5 °F) | MSD table row "Cat" | MT | VERIFIED |
| 7.3 | Resting heart rate, dog | 70–120 bpm | MSD table row "Dog" | MH | VERIFIED |
| 7.4 | Resting heart rate, cat | 120–140 bpm | MSD table row "Cat" | MH | VERIFIED |
| 7.5 | Resting respiratory rate, dog | 18–34 breaths/min | MSD table row "Dog" | MR | VERIFIED |
| 7.6 | Resting respiratory rate, cat | 16–40 breaths/min | MSD table row "Cat" | MR | VERIFIED |
| 7.7 | Origin of the MSD tables | Temperature, heart and respiratory tables: adapted from Dukes' Physiology of Domestic Animals, 12th ed., 2004. Urine table: 13th ed., 2015 | Table footers | MT, MH, MR, MU | VERIFIED |
| 7.8 | Urine volume | Dog 20–100 mL/kg/day; cat 10–20 mL/kg/day | MSD table rows | MU | VERIFIED |
| 7.9 | Ranges by dog size, or for puppies and kittens | Not given in the MSD tables | Tables have one row per species | MT, MH, MR | UNVERIFIED |
| 7.10 | Sleeping/resting rate at home, normal | 15–30 breaths/min for dogs and cats | "all dogs and cats, with or without heart disease, have a breathing rate of between 15-30 breaths every minute" | CEG | VERIFIED |
| 7.11 | Sleeping/resting rate, abnormal threshold | Consistently above about 30 breaths/min | "consistently greater than approximately 30 per minute are considered to be increased and abnormal" | CEG | VERIFIED |
| 7.12 | Counting method | Count for 30 seconds while asleep or resting quietly, multiply by 2; cats must not be purring | "It is important that cats not be purring when you count their breathing rate." | CEG | VERIFIED |
| 7.13 | Healthy dogs, sleeping rate | Mean 13 breaths/min; no dog had a mean above 23; rarely above 30 at any time | "apparently healthy adult dogs generally have SRR(mean) <30 breaths/min and rarely exceed this rate" | RIS | VERIFIED |
| 7.14 | Healthy cats, sleeping rate | Mean consistently below 30; median about 21 | "Cats with SRRmean >30 breaths/min ... likely warrant additional evaluation." | LJU | VERIFIED |
| 7.15 | ACVIM feline consensus | Goal of resting or sleeping rate <30 breaths/min. The sentence is about cats sent home after heart failure, not all cats | "with the goal of maintaining the respiratory rate <30 breaths/min (LOE medium)" | ACF | VERIFIED |
| 7.16 | Cornell | Normal resting 15–30 for cats and dogs; above 35 should prompt a vet consultation | "Respiratory rates above 35 breaths per minute in either species should prompt consultation with a veterinarian." | CHD | VERIFIED |
| 7.17 | AAHA handout | Normal at rest 15–30; continuously over 40–60 is concerning; a panting cat is an emergency | "Anything continuously over 40-60 breaths per minute is concerning." | ARD | VERIFIED |
| 7.18 | Normal resting respiratory range | MSD (awake, clinic reference): dog 18–34, cat 16–40. Home resting/sleeping: 15–30 (CEG, Cornell, AAHA) | See 7.5, 7.6, 7.10 | MR vs CEG, CHD, ARD | CONFLICT |
| 7.19 | Alert threshold for breathing rate | >30 consistently (CEG; Ljungvall for cats); >35 (Cornell); >40–60 continuously (AAHA) | See 7.11, 7.14, 7.16, 7.17 | CEG, LJU vs CHD vs ARD | CONFLICT |
| 7.20 | Dog normal temperature | MSD 37.5–39.2 °C; AAHA handout 38.3–39.2 °C (101.0–102.5 °F) | AAHA: "A normal temperature for dogs is 101.0 to 102.5° Fahrenheit or 38.3 to 39.2° Celsius." | MT vs ARD | CONFLICT |

Notes for coding:

- Owner-facing check: sleeping respiratory rate, counted repeatedly; "consistently above 30 breaths/min while asleep" as the prompt to contact a vet, citing CEG (dogs and cats), Rishniw 2012 (dogs) and Ljungvall 2014 (cats). The word "consistently" and repeated counts are part of the threshold.
- Show the MSD ranges only as awake reference ranges. Do not raise alerts from an awake respiratory or heart rate entered by an owner; no source read supports owner-measured awake thresholds.
- The ACVIM feline consensus is CC BY 4.0 on PMC (the earlier file did not record its licence). Rishniw 2012 is Elsevier copyright; Ljungvall 2014 is SAGE.

## 8. Red-flag signs ("see a vet now")

| # | Sign | What the source says | Quote | Source | Status |
|---|---|---|---|---|---|
| 8.1 | Cat straining to urinate, little or no urine | Urethral obstruction is an emergency needing immediate treatment | "Urethral obstruction is a true medical emergency, and any cat suspected of suffering from this condition must receive immediate veterinary attention." | CFL | VERIFIED |
| 8.2 | Same, time course | Death can follow within 24–48 hours of complete obstruction | "until death may be less than twenty-four to forty-eight hours, so immediate treatment is essential" | CFL | VERIFIED |
| 8.3 | Same, male cats | Male and neutered male cats are at greater risk | "Male and neutered male cats are at greater risk for obstruction than females" | CFL | VERIFIED |
| 8.4 | Same, second source | Trying and failing to pass urine, or passing only very small amounts, is an emergency | "this is an emergency, and your cat needs to be seen immediately" | ICF | VERIFIED |
| 8.5 | Bloat/GDV in dogs | Acute, life-threatening; immediate medical and surgical treatment | "Immediate medical and surgical intervention is required." | MG | VERIFIED |
| 8.6 | Bloat signs | Non-productive retching, hypersalivation, restlessness, abdominal distension | "nonproductive retching, hypersalivation, and restlessness. Acute or progressive abdominal distention may be noted" | MG | VERIFIED |
| 8.7 | Bloat signs, second source | Non-productive retching, drooling, panting, bloated and painful abdomen, restlessness, pale gums, weakness or collapse, "praying" position | "GDV requires immediate medical and surgical intervention." | CG | VERIFIED |
| 8.8 | Bloat, owner handout | Retching without vomiting and abdominal swelling: seek immediate care | "For dogs: retching but not throwing up anything, swelling in abdomen" | ASH | VERIFIED |
| 8.9 | Breathing difficulty | Sustained breathing trouble is an emergency; go straight to an emergency clinic | "Consider sustained breathing trouble in pets an emergency." | ARD | VERIFIED |
| 8.10 | Panting or open-mouth breathing in a cat | Emergency | "A panting cat is struggling to breathe and should be considered a medical emergency." | ARD | VERIFIED |
| 8.11 | Toxin ingestion or exposure | Call the vet, an emergency clinic or a poison hotline immediately; do not induce vomiting unless told to | "call your veterinarian, emergency veterinary clinic, the Animal Poison Control Center hotline (888-426-4435), or Pet Poison Helpline (855-764-7661) immediately" | AVF | VERIFIED |
| 8.12 | Toxin ingestion, second source | Call poison control if a pet may have ingested a poisonous substance | "If you think your pet may have ingested a potentially poisonous substance, call (888) 426-4435." | ASP | VERIFIED |
| 8.13 | US poison hotline number | The AVMA page prints two different numbers: "888-426-4235" in its introduction and "888-426-4435" in its poisoning section. ASPCA's own page gives (888) 426-4435 | See 8.11, 8.12; AVMA intro: "the national animal poison control hotline (888-426-4235)" | AVF vs ASP | CONFLICT |
| 8.14 | Lilies and cats | Any contact or ingestion is an emergency | "This is an emergency and requires urgent veterinary care." | ICL | VERIFIED |
| 8.15 | Seizures, AVMA | Go immediately for two or more seizures in 24 hours, a seizure over 5 minutes, or seizure activity that does not stop | "Two or more seizures in a 24-hour period"; "A seizure that lasts longer than 5 minutes" | AVF | VERIFIED |
| 8.16 | Seizures, ACVIM definition | Status epilepticus: a seizure lasting more than 5 minutes | "defines SE as any prolonged seizure lasting >5 minutes" | SE24 | VERIFIED |
| 8.17 | Seizures, Cornell | More than five minutes of seizing: go to the clinic immediately | "If your dog has been seizing for more than five minutes, go to the veterinary clinic immediately." | CSZ | VERIFIED |
| 8.18 | Cluster seizures, count | AVMA: two or more in 24 hours. ACVIM text: ">2 self-limiting seizures over a period of 24 hours". Cornell page: "one or more seizures in a 24-hour period" | See quotes in this cell | AVF vs SE24 vs CSZ | CONFLICT |
| 8.19 | Heatstroke | Take to the nearest veterinary hospital as soon as possible and start cooling | "Take your pet to the closest veterinary hospital as soon as possible, and begin cooling them right away." | AVF | VERIFIED |
| 8.20 | Signs of internal bleeding | Bleeding from nose, mouth or rectum; coughing blood; bloody urine; pale gums; collapse; weak rapid pulse: go immediately | "Immediately take your pet to the closest veterinary hospital." | AVF | VERIFIED |
| 8.21 | Cat not eating | Not eating for more than 24 hours: seek immediate care (senior-pet handout) | "For cats: not eating for more than 24 hours" | ASH | VERIFIED |
| 8.22 | AVMA "13 animal emergencies" list | The AVMA emergency-care index still links to it, but the link now redirects to the first-aid page. The 13-item list is no longer served | Tried: direct fetch (403), page extraction (navigation only), browser (redirect to AVF) | https://www.avma.org/resources-tools/pet-owners/emergency-care | UNVERIFIED |

Notes for coding:

- Do not ship the 13-item AVMA list from the earlier file: it came from secondary pages and its source page is gone. Every sign in rows 8.1–8.21 has its own primary source and can be used.
- Seizures: use "longer than 5 minutes" (three sources agree) and "two or more in 24 hours" (AVMA, the most cautious reading) and label the second as AVMA's wording.
- Poison hotlines are US numbers; they do not belong in a mainland China build. If shown, use ASPCA's own number (8.12), not the AVMA introduction.
- Hard-code "go now" for these signs regardless of any other score in the app.

## 9. Water intake and polydipsia

| # | Item | Exact value | Quote or location | Source | Status |
|---|---|---|---|---|---|
| 9.1 | Dogs, >100 mL/kg/day | Water intake over 100 mL/kg/day is considered abnormal; set in laboratory dogs and a guide only | "Water consumption exceeding 100 ml/kg or urine production exceeding 50 ml/kg body weight per day is considered abnormal" | PD1 | VERIFIED |
| 9.2 | Dogs and cats, generic >100 | Polydipsia defined as intake over 100 mL/kg/day, species not separated | "defined as water intake that exceeds 100 mL/kg per day and urine output that exceeds 50 mL/kg per day" | PD4 | VERIFIED |
| 9.3 | Caveat on the 100 figure | A pet can be polydipsic below the cut-off; intake varies with diet, activity and environment | "to be used only as guidelines" (PD1); "can be clinically polyuric or polydipsic without exceeding the limits" (PD4) | PD1, PD4 | VERIFIED |
| 9.4 | Dogs, alternative >90 | Normal intake usually not above about 90 mL/kg/day in dogs | "greater than 90 ml/kg/day by dogs or 45 ml/kg/day by cats is evidence of polydipsia" | PD3 | VERIFIED |
| 9.5 | Dog threshold | >100 mL/kg/day (WSAVA 2009 and 2015 proceedings, Today's Veterinary Practice) versus >90 mL/kg/day (Osborne, dvm360 2003) | See 9.1, 9.2, 9.4 | PD1, PD2, PD4 vs PD3 | CONFLICT |
| 9.6 | Cats, >50 | Over 50 mL/kg/day is "probably excessive" | "in cats, ingestion of greater than 50 mL / kg day is probably excessive and indicative of PU/PD" | PD2 | VERIFIED |
| 9.7 | Cats, >45 | Over 45 mL/kg/day is evidence of polydipsia | Same sentence as 9.4 | PD3 | VERIFIED |
| 9.8 | Cats, >100 | A peer-reviewed 2025 case report defines feline polydipsia as over 100 mL/kg/day, citing three references | "water consumption of >100 ml/kg/day, respectively" | PD5 | VERIFIED |
| 9.9 | Cat threshold | >45 (dvm360 2003) versus >50 (WSAVA 2009 proceedings) versus >100 mL/kg/day (JFMS Open Reports 2025) | See 9.6–9.8 | PD3 vs PD2 vs PD5 | CONFLICT |
| 9.10 | MSD Veterinary Manual numeric threshold | None found | Manual searched; diabetes insipidus and nutrition pages give no polydipsia cut-off | https://www.msdvetmanual.com/endocrine-system/the-pituitary-gland/diabetes-insipidus-in-animals | UNVERIFIED |
| 9.11 | Textbook source for the cat figure | Not read | References 1–3 of PD5 and the textbooks behind PD2 and PD3 were not opened | — | UNVERIFIED |
| 9.12 | Zoetis brochure figure (>50 cats) | As recorded in the earlier file | Seen again only as a search excerpt | — | UNVERIFIED |

Notes for coding:

- No guideline-level source was found for either species. The dog figure (100 mL/kg/day) rests on congress proceedings and a clinical review; the cat figure is genuinely disputed across a factor of two.
- Safer design than a hard threshold: track the pet's own baseline and flag a sustained rise, and use 100 mL/kg/day (dogs) and 50 mL/kg/day (cats, the more cautious of the published figures that is not from 2003 trade press) only as "talk to your vet" prompts, each labelled with its source and the caveat in 9.3. Wet food supplies water that a bowl measurement misses, which matters most for cats.
- A veterinary reviewer should sign off the cat number before release.

## 10. Safe weight-loss rate

| # | Item | Exact value | Quote or location | Source | Status |
|---|---|---|---|---|---|
| 10.1 | Dogs | 1–2% of body weight per week | "The desired rate of weight loss in dogs is 1–2%/wk, and in cats is 0.5–2%/wk." | A14 | VERIFIED |
| 10.2 | Cats | 0.5–2% of body weight per week | Same sentence | A14 | VERIFIED |
| 10.3 | Starting calories | 80% of RER at ideal weight is effective and well tolerated; no fixed standard | "feeding 80% of ideal-weight RER is effective and well tolerated" | A14 | VERIFIED |
| 10.4 | Referral floor | Pets needing under 60% of RER should be referred to a nutritionist | "pets requiring <60% RER to achieve weight loss" (the PDF text layer prints "," where the page shows "<") | A14 | VERIFIED |
| 10.5 | Monitoring | Every 2 weeks until weight is stable, then monthly | "Monitor q 2 wk until stable BW is achieved then monitor monthly" | A14 | VERIFIED |
| 10.6 | Too-fast loss | Falling muscle condition means check protein intake and slow the rate | "adjust intake to reduce the rate of weight loss" | A14 | VERIFIED |
| 10.7 | AAHA 2021 | Gives no weekly rate; it defers to the 2014 guideline | p.161: "consult the 2014 Weight Management Guidelines for more complete information" | A21 | VERIFIED |
| 10.8 | AAHA 2021 interval for nutrition check-in appointments | Four to 8 weeks apart is reasonable | PDF p.19: "Consider an appropriate interval for these visits. Four to 8 wk apart is reasonable." | A21 | VERIFIED |

Notes for coding:

- The earlier file listed the weekly rate as "Not found". It is in AAHA 2014: dogs 1–2%, cats 0.5–2% per week.
- A14 was read as extracted passages from the AAHA-hosted PDF, not as the whole PDF (the link refuses direct download). The sentences are the guideline's own. A human should open the PDF once and confirm 10.1, 10.2 and the "<60%" in 10.4 before the numbers are coded.
- Rapid weight loss in cats carries its own medical risk; the app should alert on loss faster than 2% per week in either species and on any unplanned loss, and should not set a calorie target below 10.3 without a vet.

## 11. Dental care, litter boxes, wellness-exam frequency

### 11a. Dental

| # | Item | Exact value | Quote or location | Source | Status |
|---|---|---|---|---|---|
| 11.1 | WSAVA 2026, brushing frequency | Once a day is ideal; with established periodontal disease, daily is required and twice daily may be recommended | "once a day is ideal, as this level of care is required to stay ahead of plaque formation" | WD26 | VERIFIED |
| 11.2 | WSAVA 2026, key point | Daily homecare | "Daily homecare is recommended since plaque accumulates in 24 hours after cleaning." | WD26 | VERIFIED |
| 11.3 | WSAVA 2026, method | Tooth brushing is the gold standard | "Tooth brushing is the gold standard and is most effective on rostral teeth." | WD26 | VERIFIED |
| 11.4 | WSAVA first edition, minimum frequency | Every-other-day brushing did not control gingivitis; three days a week is the minimum for a healthy mouth; once a week is insufficient | p.116: "Three days a week is considered the minimum frequency for patients in good oral health." | WD1 | VERIFIED |
| 11.5 | Minimum brushing frequency across editions | First edition: three days a week minimum. 2026 edition: the same paragraph goes from "once a day is ideal" directly to the periodontal-disease sentence; the three-days sentence is absent from the passage as extracted | See 11.1 and 11.4 | WD1 vs WD26 | CONFLICT |
| 11.6 | WSAVA 2026 citation and licence | Niemiec B et al. J Small Anim Pract 2026;67(10):859–987. Crossref lists only the Wiley terms-and-conditions licence, so it is not Creative Commons | Crossref record | XR | VERIFIED |
| 11.7 | WSAVA 2026, interval for professional cleaning | Not found in the passages read | Wiley refuses direct fetch (403); only extracted passages were available | WD26 | UNVERIFIED |
| 11.8 | AAHA 2019, first professional cleaning | By 1 year for cats and small to medium dogs; by 2 years for larger dogs | p.5: "recommended by 1 yr of age for cats and small- to medium-breed dogs, and by 2 yr of age for larger-breed dogs" | AD19 | VERIFIED |
| 11.9 | AAHA 2019, brushing | Daily | p.17: "Brushing needs to be done daily to be of benefit." | AD19 | VERIFIED |
| 11.10 | AAHA 2019, oral check | An awake oral exam every 6 months is appropriate | p.17: "A 6 mo awake oral health exam is appropriate." | AD19 | VERIFIED |
| 11.11 | AAHA owner page ("every 1-2 years") and AVDC ("annually starting at age two") | As recorded in the earlier file | Not re-read in this pass | — | UNVERIFIED |

### 11b. Litter boxes

| # | Item | Exact value | Quote or location | Source | Status |
|---|---|---|---|---|---|
| 11.12 | Number, single cat | Two boxes in two separate places | "Households with a single cat should have two litter boxes in two separate locations." | HS14 | VERIFIED |
| 11.13 | Number, several cats | Traditionally one more box than cats; not an absolute rule | "at least one more litter box than the total number of cats, although this is not an absolute requirement" | HS14 | VERIFIED |
| 11.14 | Multi-level homes | At least one box on each level | "At least one litter box should be placed at each level of a multilevel home." | HS14 | VERIFIED |
| 11.15 | Box size | 1.5 times the cat's length from nose to base of tail | "a rectangular litter box that is 1.5 times the length of the cat from nose to base of tail" | HS14 | VERIFIED |
| 11.16 | Box size, study figure | Adult cats preferred 34 × 15 inches (86 × 39 cm) over a smaller box in one study | "adult cats preferred a box that was 34 x 15 inches (86 x 39 cm) over a smaller one" | HS14 | VERIFIED |
| 11.17 | Litter depth | At least 1.25 inches (3 cm) of fine, unscented, clumping litter | "to a depth of at least 1.25 inches (3 cm)" | HS14 | VERIFIED |
| 11.18 | Scooping and washing | Remove waste at least once a day; wash the box every 1–4 weeks | "Remove waste a minimum of once a day and add litter as needed. Wash the litter box every 1–4 weeks." | HS14 | VERIFIED |
| 11.19 | Choice of resources | At least two resting, feeding and toileting areas | p.5: "a minimum of two resting areas, two feeding areas and two toileting areas" | EN13 | VERIFIED |
| 11.20 | International Cat Care | One tray per cat plus at least one extra; scoop at least twice a day; wash every 2–4 weeks (clumping) or weekly (non-clumping) | "scooped out at least twice a day" | ICT | VERIFIED |
| 11.21 | Scooping frequency | AAFP/ISFM: at least once a day. International Cat Care: at least twice a day | See 11.18 and 11.20 | HS14 vs ICT | CONFLICT |
| 11.22 | Licence of the house-soiling guideline | "© ISFM and AAFP 2014"; no Creative Commons licence on the PMC copy | PMC copyright line | HS14 | VERIFIED |

### 11c. Wellness-exam frequency by life stage

| # | Item | Exact value | Quote or location | Source | Status |
|---|---|---|---|---|---|
| 11.23 | Puppies | Visits every 3–4 weeks during the puppy series | Table 2, row "Frequency visit recommendations": "q 3–4 wk" | CL19 | VERIFIED |
| 11.24 | Young adult dogs | Every 6–12 months; working dogs every 6 months | p.269: "physical exam for young adults semiannually to annually and working dogs semiannually" | CL19 | VERIFIED |
| 11.25 | Mature adult dogs | Every 6–12 months, with an annual minimum laboratory database | p.269: "Mature adults should have semiannual-to-annual exams" | CL19 | VERIFIED |
| 11.26 | Senior dogs | At least every 6 months | p.269: "The senior dog should have at least semiannual exams" | CL19 | VERIFIED |
| 11.27 | Cats, all life stages | At least once a year | PDF p.6: "a minimum of annual examinations for all cats, with increasing frequency as appropriate" | FL21 | VERIFIED |
| 11.28 | Senior cats | At least every 6 months, more often with chronic disease | PDF p.6: "Senior cats should be seen at least every 6 months" | FL21 | VERIFIED |
| 11.29 | Senior pets, laboratory work | Medical workup once or twice a year; individual tests every 6–12 months | p.3: "recommended for senior pets once or twice a year" | SC23 | VERIFIED |
| 11.30 | CAPC | Preventive physical examination at least every 6 to 12 months | "Conduct preventive physical examinations at least every 6 to 12 months." | CPG | VERIFIED |
| 11.31 | Kittens, visit interval | Not stated as an interval in the passages read; kitten visits follow the vaccination series (section 5) | FL21 Table 2 is an image and was not read cell by cell | FL21 | UNVERIFIED |

Notes for coding:

- Brushing reminder: daily, citing WSAVA 2026. Do not present "three times a week" as a current WSAVA minimum; it is first-edition wording that the 2026 passage no longer carries (11.5). The 2026 full text should be read whole by someone with Wiley access to settle this.
- Litter: two boxes for one cat; cats + 1 as the rule of thumb for several cats; scoop at least daily.
- Exam reminders: dogs every 6–12 months and at least every 6 months once senior; cats at least yearly and at least every 6 months once over 10 years.

## 12. Open-licence growth and lifespan data

| # | Item | What was confirmed | Quote or location | Source | Status |
|---|---|---|---|---|---|
| 12.1 | Salt 2017, paper licence | Creative Commons Attribution (version not stated on the page) | "open access article distributed under the terms of the Creative Commons Attribution License" | S17 | VERIFIED |
| 12.2 | Salt 2017, scope | Centile curves for 12 weeks to 2 years; five bodyweight categories covering breeds up to 40 kg; centiles 0.4, 2, 9, 25, 50, 75, 91, 98, 99.6% | "Five bodyweight categories were created to cover breeds up to 40kg" | S17 | VERIFIED |
| 12.3 | Salt 2017, data licence | CC BY 4.0 on both files | "License: Creative Commons: Attribution 4.0" | S17D | VERIFIED |
| 12.4 | Salt 2017, what is downloadable | `Final_Data_PLOS.zip` (146 MB; the server reports 146,739,584 bytes) and a 9 kB README. The README describes one CSV, "Spreadsheet of all data supporting the associated publication": anonymised weight records from Banfield hospitals, 1994–2013. The zip was not downloaded or opened | README, "DATA & FILE OVERVIEW" | S17D | VERIFIED |
| 12.5 | Salt 2017, centile tables | The paper's only supporting file is a STROBE/RECORD checklist. No table of centile values or model coefficients is published with the paper | "S1 Table. Checklist for the STROBE and RECORD statements." | S17 | VERIFIED |
| 12.6 | Salt 2022, paper licence | Creative Commons Attribution (version not stated on the page) | "open access article distributed under the terms of the Creative Commons Attribution License" | S22 | VERIFIED |
| 12.7 | Salt 2022, scope | Domestic shorthair kittens; centile curves for 8 to 78 weeks; same nine centiles | "centile curves covering the age range 8 weeks to 78 weeks" | S22 | VERIFIED |
| 12.8 | Salt 2022, data licence | CC BY 3.0 on both files (not 4.0) | "License: Creative Commons: Attribution 3.0" | S22D | VERIFIED |
| 12.9 | Salt 2022, what is downloadable | `KGC1_dataset.csv` (4 MB) and an 8 kB README. Columns: DataSet, Cat_ID, Sex, Visit_Age_Yrs, Weight_kg. These are individual weight records of intact domestic shorthair cats aged about 5 weeks to 1 year 9 months, not centile values | CSV header row; README "File List" | S22D | VERIFIED |
| 12.10 | Salt 2022, centile tables | Supporting files are two figures (TIF). No centile table is published | "S1 Fig." and "S2 Fig." | S22 | VERIFIED |
| 12.11 | McMillan 2024, licence | CC BY 4.0 | "This article is licensed under a Creative Commons Attribution 4.0 International License" | MC24, XR | VERIFIED |
| 12.12 | McMillan 2024, data | Raw data are not public. Per-breed estimates for 155 breeds are in Supplementary Table 3, which is listed as a supplementary file | "not publicly available due to restrictions stipulated within data sharing agreements with project participants" | MC24 | VERIFIED |
| 12.13 | McMillan 2024, headline values | Median survival: all dogs 12.5 years (n = 584,734; 284,734 deaths); purebred 12.7. By size: small 12.7, medium 12.5, large 11.9 years | "median survival was estimated at 12.5 years (12.5–12.6, n = 584,734, events = 284,734)" | MC24 | VERIFIED |
| 12.14 | McMillan 2024, Supplementary Table 3 contents | Not opened | nature.com returned HTTP 503 to direct fetch and in the browser; Europe PMC full text lists the file but does not carry it | https://www.nature.com/articles/s41598-023-50458-w | UNVERIFIED |
| 12.15 | McMillan 2024, per-breed values in the earlier file (Labrador 13.1, French Bulldog 9.8 and others) | Not re-read | Not searched in this pass | — | UNVERIFIED |
| 12.16 | Teng 2022, licence | CC BY 4.0 | "This article is licensed under a Creative Commons Attribution 4.0 International License" | T22, XR | VERIFIED |
| 12.17 | Teng 2022, data statement | Datasets on the RVC Data Repository; R code and all life tables on GitHub | "R codes for cohort life table construction and all life tables generated by the current study can be found at" the GitHub repository | T22 | VERIFIED |
| 12.18 | Teng 2022, GitHub repository | MIT licence. Files: LICENSE, README.md, `lifetable_func_oa.R`, `lifetable_instruction.R`, `the_dataset.xlsx` (1.38 MB; not opened) | GitHub API listing; licence field "MIT License" | T22G | VERIFIED |
| 12.19 | Teng 2022, RVC repository page and its licence | Not readable | Direct fetch 403; the browser showed a bot-verification page, which was not bypassed | https://rvc-repository.worktribe.com/output/1558210 | UNVERIFIED |
| 12.20 | Teng 2022, per-breed life expectancy values in the earlier file | Not re-read | Table 3 values were not searched in this pass | — | UNVERIFIED |
| 12.21 | Paper pages on nature.com | Both returned HTTP 503. Licence statements were read in the Europe PMC full text of each paper and match the publisher's Crossref licence metadata | Crossref licence URL "https://creativecommons.org/licenses/by/4.0" for both DOIs | XR | SECONDARY |

Notes for use:

- The earlier file's plan to "bundle centiles" understates the work. Neither growth paper publishes centile values or model coefficients. What is downloadable is raw weight-by-age records. Shipping growth centiles means refitting the published models (the 2017 paper names the BCPE model family) on the open data, validating the result against the paper's figures, and attributing both the data and the method. That is a modelling task, not a data import.
- The 2017 data cover breeds up to 40 kg only; the 2022 data are domestic shorthair kittens only.
- Data licences differ: CC BY 4.0 (dogs) and CC BY 3.0 (kittens). Both allow commercial use with attribution; record the version in the attribution text.
- The MIT licence on the Teng repository covers the code. Whether it also covers `the_dataset.xlsx`, or the RVC repository's own terms do, could not be settled because the RVC page was unreadable. The earlier file quotes RVC's general open-data page as "Purely for validation and learning exercise purposes"; until 12.19 is read, take life-table numbers from the CC BY paper itself, not from the spreadsheet.
- Lifespan figures are facts in CC BY 4.0 papers and can be shipped with attribution, each with its metric (Kaplan–Meier median survival for McMillan; life expectancy at age 0 for Teng).

---

## Differences from the earlier research file

Corrections (the earlier file was wrong or incomplete):

1. **Cat ideal BCS.** The WSAVA cat chart marks 5 as the only "ideal" score and puts 4 under "under ideal". The earlier quick reference gives 4–5 for both species (rows 3.2, 3.7).
2. **WSAVA dog treat table.** Not a corrupted text layer. The published table prints 32 kcal for every weight from 6 to 40 kg, which contradicts WSAVA's own calorie sheet. Do not code it (row 2.9).
3. **Weekly weight-loss rate.** Listed as "Not found"; it is in AAHA 2014: dogs 1–2% per week, cats 0.5–2% per week (rows 10.1, 10.2).
4. **AAHA canine vaccination.** The earlier file says no newer full edition was found. PubMed indexes "2022 AAHA Canine Vaccination Guidelines (2024 Update)", JAAHA 2024;60(6):1–19 (row 5.45).
5. **Growth data.** The open datasets are raw weight records, not centiles; no centile tables are published (rows 12.4, 12.5, 12.9, 12.10). The kitten charts run from 8 to 78 weeks.
6. **AVMA emergency list.** The "13 animal emergencies" URL now redirects to the first-aid page; the list cannot be sourced to AVMA (row 8.22). The seizure criteria, previously excerpt-only, are verified on the first-aid page (row 8.15).
7. **ESCCAP kittens.** The "until weaning" versus "until two weeks after weaning" discrepancy is inside Guideline 01 itself (Figure 2 versus the text), not only between the guideline and the fact sheet (row 6.3).
8. **ESCCAP dog risk groups C and D.** Listed as not found; the flowchart was read (row 6.8).
9. **AHS injectable interval.** "6-month or 12-month intervals" in the full guideline; the earlier file has "6-month" only (row 6.33).
10. **MSD urine table.** Adapted from Dukes' 13th edition (2015), not the 12th (2004) as the earlier file says of all four tables (row 7.7).
11. **ACVIM feline <30 breaths/min.** It is a goal for cats sent home after heart failure, not a general normal limit. Ljungvall 2014, previously unread, supplies the healthy-cat figure (rows 7.14, 7.15).
12. **Cat polydipsia.** A third, peer-reviewed figure (>100 mL/kg/day) exists alongside 45 and 50 (rows 9.8, 9.9). The dvm360 article is Osborne, 1 June 2003; the WSAVA 2015 proceedings author is D. Bruyette.
13. **WSAVA brushing minimum.** The "three days a week" sentence is in the first edition and absent from the 2026 passage as extracted (row 11.5). 2026 citation: JSAP 2026;67(10):859–987.
14. **AAHA 10% per BCS point.** The earlier file notes the "≥5/9" versus ">5/9" difference; Table 2 settles it as points above 5 (row 3.10).

Confirmations of items the earlier file had flagged as excerpt-only or uncertain:

- WSAVA cat calorie sheet values and equations (rows 1.19, 1.20).
- WSAVA 2024 FeLV core sentence and the rabies "even if there is no legal requirement" clause, now read in English (rows 5.3, 5.5).
- Feline life stage citation (Quimby et al., JFMS 2021;23(3):211–233) and canine vaccination citation (Ellis et al., JAAHA 2022;58(5):213–230) (rows 4.16, 5.45).
- Salt 2022 dataset licence CC BY 3.0 (row 12.8).
- AAHA landing page ages "7-10" and "10+" do appear and do contradict Table 1 (row 4.8).
- Environmental Needs "minimum of two" sentence, which the earlier file had reassembled from a garbled extraction (row 11.19).
- Rishniw 2012 abstract (row 7.13).

## Still unverified

| Row | Item | Why |
|---|---|---|
| 1.17 | Merck linear RER validity range (2–45 kg) | Excerpt-only in the earlier file; no page to re-read |
| 2.10 | Evidence base for the 10% treat rule | No primary study located |
| 3.13 | AAHA 2014 statement of the 10% BCS rule | Not in the extracted passages |
| 3.14 | Purina and FEDIAF 10–15% per BCS point | Outside the listed sources; not re-read |
| 3.15 | Laflamme 1997 papers | Not online |
| 4.18 | International Cat Care six life stages | Outside the listed scope; not re-read |
| 5.47 | ABCD schedule | Outside the listed scope; not re-read |
| 6.24 | CAPC heartworm starting age | Not stated on the page |
| 6.38 | ESCCAP Guideline 05 | Not opened |
| 7.9 | Vital signs by dog size or for young animals | Not in the MSD tables |
| 8.22 | AVMA 13-emergencies list | Page redirects; list no longer served |
| 9.10–9.12 | MSD polydipsia threshold; textbook source for cats; Zoetis brochure | None found or not opened |
| 11.7 | WSAVA 2026 professional cleaning interval | Wiley full text blocked; not in extracted passages |
| 11.11 | AAHA owner dental page; AVDC | Not re-read |
| 11.31 | Kitten visit interval | Table is an image; not read |
| 12.14, 12.15, 12.20 | McMillan Supplementary Table 3; per-breed lifespan values from both papers | Not opened or not re-read |
| 12.19 | RVC repository page and dataset licence | Bot-verification page |

Also flagged for a human read before coding: the whole AAHA 2014 PDF (section 10) and the whole WSAVA 2026 dental guideline (section 11a), both of which were read only as extracted passages.

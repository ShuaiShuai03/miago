# Research synthesis: what owners struggle with, and what Miago does about it

Date: 2026-12-26. This file ranks the pain points found in the four research files and ties each one to a feature of the first release, or to the reason it is left out. It also records the app name and why it was chosen.

- [Mainland China owners](research-mainland-china.md)
- [Owners in other major markets](research-international.md)
- [Competing apps and their complaints](research-competing-apps.md)
- [Veterinary and breed reference data, with licensing](research-reference-data.md)

## How to read this

- Statements marked **Inference** are conclusions drawn here, not facts read in a source.
- Figures are quoted from the research files, which give the page each one was read on. The most important figures carry a direct link here as well.
- Limits of the research: Reddit, 小红书 and 知乎 could not be read directly, so owner voices come from news reports, app reviews and complaint boards. Several survey figures are from sponsored or self-selected samples and are flagged as such in the research files. Some chart values in the China white paper were mapped to labels by position.
- Reference values that the app will compute with must be re-read at the primary source before they are coded. The reference file marks which ones were read only as excerpts.

## The app name

**Miago** (喵狗, *miāo gǒu*).

- *Miao* is the cat's sound in Mandarin (喵) and *go* echoes 狗 (*gǒu*, dog), so the name says "cat and dog" in Mandarin. In English it reads like "mi amigo".
- Five letters, three open syllables, no sounds that are hard in either language.
- Checks run on 2026-12-26: Apple's App Store search API for the US and China storefronts returned one unrelated app with this name ("Miago: Family Dining", Food & Drink, US only) and no pet app. GitHub search returned only small unrelated repositories. This is a conflict check, not a trademark search.
- Candidates rejected for conflicts: Mofu ("MOFU Health: Dog & Cat Care" exists), Rua ("rua它" on the China store), Pei (小佩宠物 and a finance app called Pei), Zaizai (崽崽ZEPETO), Gomao (reads as "Go Mao" in English).

## Ranked pain points and what the first release does

Ranking weighs how many owners are affected, how strong the evidence is, how much harm follows, and whether an app can do anything about it.

### 1. Not knowing whether a symptom needs a vet, or how soon

- Evidence: 56% of caregivers in a mainland China and Hong Kong study disagreed that pain in dogs and cats is easy to recognise ([Frontiers in Veterinary Science, 2024](https://pmc.ncbi.nlm.nih.gov/articles/PMC10999914)). 43.0% of Chinese owners use search engines for disease information ([CCTV on the 2026 white paper](https://business.cctv.com/2026/01/05/ARTIdmv2AWmVeRVodaZYLOvQ260105.shtml)). In a sponsored US survey 80% researched symptoms online first and 25% later regretted delaying a visit ([CareCredit on the Lovet report, 2026](https://www.carecredit.com/well-u/pet-care/pet-health-paradox)).
- Feature: **Symptom check**. The owner ticks what they have noticed and gets one of three outcomes (see a vet now, see a vet soon, watch at home), with the sign that led to it and the source. Urgent signs can never be downgraded by other answers. The result includes a summary to read to the vet.
- Design rule from the research: the safety measure is the false-reassurance rate, so the "watch at home" outcome always lists what would change it, and schedules a check-in.

### 2. Slow problems that owners do not see: weight, pain, dental disease, ageing

- Evidence: US vets classed 59% of dogs and 61% of cats as overweight ([APOP, 2022](https://www.petobesityprevention.org/2022)) while 17% of dog owners and 28% of cat owners agreed ([APOP, 2023](https://www.petobesityprevention.org/articlesandnews/survey-reveals-pet-owners-dont-recognize-excess-weight-struggle-with-pet-weight-loss-and-give-lots-of-dog-treats)). In the UK 77% of owners think their pet is a healthy weight ([UK Pet Food, 2024](https://www.ukpetfood.org/resource/obesity-report-released-to-tackle-rising-pet-obesity.html)). Arthritis and cognitive decline are widely missed ([research-international.md, section 4.7](research-international.md)).
- Features: **Health tracking** (weight chart, a three-question body condition check, appetite, water, energy, senior check-ins) and **Health check** (the assessment), which compares the log with cited reference data and shows the data, the method and the reference for every finding.
- Left out: pain scoring from a photo and the validated pain, cognition and quality-of-life questionnaires. They are licensed instruments ([research-reference-data.md, section 7](research-reference-data.md)). The app uses its own observation checklists and links to the published tools.

### 3. Keeping up with medicines, vaccines and parasite control

- Evidence: about a third of US dogs received any heartworm preventive in 2023 ([AVMA News](https://www.avma.org/news/heartworm-incidence-climbs-despite-preventive-efforts)). 56 to 59% of owners gave the wrong number of daily doses in antimicrobial studies ([Clinician's Brief](https://www.cliniciansbrief.com/article/improving-owner-compliance-pet-medication-regimens)). Reminder apps are criticised for alerts that do not fire, duplicate, or cannot be marked done ([research-competing-apps.md, section 7, theme 2](research-competing-apps.md)).
- Feature: **Medical schedule**, kept visibly separate from snacks: its own colour, list, dose states (due, given, skipped, overdue) and time-sensitive notifications. A vaccine plan follows WSAVA 2024 and local rabies rules, and says that the vet's plan comes first. The app never suggests a medicine or a dose.

### 4. Treats that quietly add up

- Evidence: 82% of US dogs get treats at least daily ([APOP, 2023](https://www.petobesityprevention.org/articlesandnews/survey-reveals-pet-owners-dont-recognize-excess-weight-struggle-with-pet-weight-loss-and-give-lots-of-dog-treats)). No competing app has a snack plan distinct from meals and medicines ([research-competing-apps.md, section 9](research-competing-apps.md)).
- Feature: **Snack schedule** with a daily treat budget of 10% of estimated calories (AAHA 2021 and WSAVA), a quiet snack plan, and every snack logged against the budget.

### 5. Reminders that people ignore or distrust

- Evidence: reminder complaints are the second strongest theme in app reviews, and no app found explains why a reminder exists ([research-competing-apps.md, sections 7 and 9](research-competing-apps.md)). About half of Chinese smart-device users hold reservations because of false alarms and "fake smart" features ([新京报, 2026](https://m.bjnews.com.cn/detail/1770108778129814.html)).
- Feature: **Smart reminders** for grooming, walks, play, teeth, nails, litter and weigh-ins. Each one states why it appeared (profile, log, the owner's own setting, or a cited guideline) and can be edited, snoozed or turned off. Reminders work without notifications being allowed.

### 6. Breed identification that overclaims

- Evidence: scanner apps report results such as "99% Dalmatian" for a DNA-tested Great Dane ([research-competing-apps.md, section 4](research-competing-apps.md)). For 14 of 20 mixed-breed dogs, fewer than half of more than 900 people who work with dogs named a breed that DNA confirmed ([Voith et al., 2013](http://article.sapub.org/10.5923.j.sociology.20130302.02.html)), and only 4.9% of 919 shelter dogs were purebred ([Gunter et al., 2018](https://journals.plos.org/plosone/article?id=10.1371/journal.pone.0202633)).
- Feature: **Breed suggestion** that says "looks most like", shows up to three candidates with worded confidence, has explicit "probably a mixed breed" and "couldn't get a clear look" outcomes, and is always correctable. A photo-suggested breed is never used on its own for health thresholds.

### 7. The end of life, and grief nobody supports

- Evidence: 39.4% of bereaved UK owners struggled to know the right time and 56.7% could not find the support they needed ([RSPCA, 2026](https://www.rspca.org.uk/en/adviceandwelfare/pets/bereavement/survey)). In a Chinese youth survey 71.6% were unsure what to do when a pet gets old ([青年志, 2025](https://www.sohu.com/a/864509397_585752)). One clinic app erases the profile when a pet dies, and memorial apps charge weekly subscriptions ([research-competing-apps.md, section 6](research-competing-apps.md)).
- Features: **Senior guide and check-in**, **Comfort care** (a good-day and hard-day diary, comfort plan, questions for the vet), **Saying goodbye** (planning help) and **Remembrance** (the pet's story is kept, reminders stop, records can be exported). These screens use a gentler tone and never show urgency, streaks or upsells.

### 8. Arriving unprepared, and sick pets from sellers

- Evidence: 21% of UK owners did no research before getting a pet ([PDSA PAW 2026](https://www.pdsa.org.uk/what-we-do/pdsa-animal-wellbeing-report/paw-report-2026/getting-a-pet)). 31.1% of respondents in a Zhejiang consumer survey had bought a pet that fell ill or died within about a week ([中国消费者报, 2025](http://union.china.com.cn/jjmq/txt/2025-04/25/content_43094601.html)).
- Features: **Preparing for a pet** checklist (budget, rules, records to ask for, a vet check within 48 hours) and a **First 30 days** plan.

### 9. Records scattered across clinics, and apps that lock data in

- Evidence: reviews describe years of records lost after updates or lapsed payment, and records the owner cannot edit ([research-competing-apps.md, section 7, themes 3 and 10](research-competing-apps.md)). A survey that quantifies scattered records was not found.
- Features: **Records** for vaccines, treatments, visits and documents, a one-page **Summary for your vet**, free **export**, no account, storage on the device.

### 10. Cats get less care than dogs

- Evidence: 57.3% of US cat owners visited a vet in a year against 74.2% of dog owners ([AVMA, 2024](https://www.avma.org/news/pet-population-continues-increase-while-pet-spending-declines)). Cats are the larger and faster-growing group in urban China ([CCTV, 2026](https://business.cctv.com/2026/01/05/ARTIdmv2AWmVeRVodaZYLOvQ260105.shtml)).
- Feature: cat-specific content throughout: urinary blockage as an urgent sign, litter box and play reminders, indoor-cat defaults. Cats are a first-class case, not a dog app with a cat mode.

## Significant pain points the first release does not address

- **The cost of vet care and price opacity.** This is the top stated pain in both markets (58% in the 2024 survey wave, [行业报告智库, 2026](https://www.sohu.com/a/982792497_120855974), and 48.1% in the 2025 wave, [经济观察报, 2026](https://www.sohu.com/a/976429022_118622); 52% of US owners skipped or declined care, [PetSmart Charities-Gallup, 2025](https://petsmartcharities.org/our-stories/community-impact/52-of-u-s-pet-owners-have-skipped-or-declined-recommended-veterinary-care)). An app of this kind cannot lower a bill. **Inference:** earlier detection, fewer needless emergency visits and a prepared summary are the only levers it has. Price comparison, insurance and an expense log are left out of the first release.
- **Behaviour problems and training** (90% of UK dog owners in a year, [Dogs Trust, 2025](https://www.dogstrust.org.uk/about-us/research-expertise/national-dog-survey/results-2025)). Training is a product in its own right with established apps, and is outside the five capabilities.
- **Care during absence, boarding and travel.** Needs a marketplace and service partners.
- **Pet food trust and product choice.** Needs product testing and would pull the app towards commerce, which the research shows erodes trust.
- **Dog rules that differ by city in China.** The app reminds owners about rabies vaccination and lets them add a licence renewal reminder, but does not maintain a database of city rules.
- **Online vets, prescriptions and insurance.** Need licensed professionals and regulatory work.
- **Family sharing and caregiver coordination.** Evidence for the pain is anecdotal. It is a natural second release once sync is settled.
- **Other species.** Reference data and vet access for exotic pets are thin ([research-mainland-china.md, section 5](research-mainland-china.md)).
- **Wearables, feeders and cameras.** Hardware dependence is itself a top complaint.

## Product rules that follow from the research

1. Every health result shows its source and its limits. Vets remain the most trusted source in every survey read, so the app prepares owners for the vet and never competes with one.
2. Guidance, not diagnosis. No medicine or dose suggestions.
3. Medical and snack schedules never share a list, a colour or a notification level.
4. Every reminder says why it appears.
5. No account, no ads, no commerce, no subscription in the first release. Export is always free.
6. Processing stays on the device.
7. Illness and loss get a gentler tone, and a pet's record is kept, not erased, when it dies.

## Reference data for the health check

From [research-reference-data.md](research-reference-data.md), sections 11 and 12:

- Implemented as cited facts in original wording: nine-point body condition and percent overweight (AAHA 2021), resting energy requirement 70 × kg^0.75 with life-stage factors (AAHA 2021), the 10% treat limit (AAHA 2021, WSAVA), life stages (AAHA 2019 for dogs, AAHA/AAFP 2021 for cats), vaccination (WSAVA 2024, local law first for rabies), parasite control (ESCCAP 2025, CAPC 2025, TroCCAP 2019, always "according to the product label"), vital signs (MSD Veterinary Manual), tooth brushing (WSAVA 2026), litter boxes (AAFP/ISFM 2014).
- Bundled under open licences: Wikidata breed names (CC0), growth centiles from Salt et al. 2017 and 2022 (CC BY), lifespan from McMillan et al. 2024 and Teng et al. 2022 (CC BY).
- Linked only: every validated pain, cognition and quality-of-life instrument, and the WSAVA body condition charts.
- Charts, tables, wording and illustrations from the guidelines are not copied. This follows the general principle that facts and formulas are not protected by copyright while their expression is; it is not legal advice.

## Photo credits

The Figma prototype uses public-domain and CC0 photographs from Wikimedia Commons as stand-ins for owners' photos: "Tabby cat with blue eyes-3336579.jpg", "Tabby cat-3337027.jpg", "A curious kitten (Pixabay).jpg", "Fawn and white Welsh Corgi puppy standing on rear legs and sticking out the tongue.jpg" and "Corgi-Siberian Husky Profile.jpg" (all CC0), and "Lily the Golden Retriever in the grass.jpg" (public domain). Downsized copies of these six are bundled in the app's asset catalogue: the corgi is the welcome-screen image, and all six are used by the sample data that UI tests and the Simulator run load.

# MiagoKit

Pure Swift logic for Miago: no UI, no persistence, no network, Foundation only. Every engine is a pure function that takes `now` and a `Calendar`. Results are typed values (enums, numbers, dates, stable identifiers); the app turns them into localised text. The only strings are identifiers, reference titles, publishers and URLs.

```sh
cd Packages/MiagoKit && swift build && swift test
```

Health output is guidance, never a diagnosis. Nothing here suggests a medicine or a dose, and nothing advises doubling a missed dose (`FindingCaveat.neverDoubleADose` is there for the UI to say so).

## Mapping the app's models to engine inputs

| SwiftData model | Engine input |
|---|---|
| `Pet` | `PetProfile` (set `breedIsVerified` only for an owner-confirmed breed; pass `expectedLifespanYears` only then) and `PetStatus` |
| `WeightEntry` | `WeightSample` |
| `BodyConditionEntry` | `BodyConditionSample` |
| `Treatment` + `DoseLog` | `TreatmentCourse(schedule: TreatmentSchedule, logs: [DoseRecord])` |
| `Treatment` of kind `.vaccine` that was given | `VaccineRecord(type:date:)` |
| `SnackLog` | `SnackDayTotal(day:kcal:)` for the assessment (one per log is fine, they are summed per day), `SnackRecord` for reminders |
| `SnackPlanItem` | `SnackPlanEntry` |
| `RoutineReminder` | `RoutineSchedule` (`weekday` uses `Calendar` numbering, 1 = Sunday) |
| `ActivityLog` | `ActivityRecord` (pass `routineID` when known; custom routines match on `customTitle` otherwise) |
| `SymptomCheckRecord` | `SymptomCheckSample` for the assessment, `SymptomFollowUp` for reminders |
| `HealthEvent` of kind `.appetite` / `.water` | `IntakeSample` |
| `DayEntry` | `DayRatingSample`; its dates also go to `ReminderInput.dayDiaryDates` |
| `SeniorCheckIn` | `SeniorCheckInSample` |

`TreatmentSchedule.startDate` should be the first dose time or the start of the first day: occurrences earlier than `startDate` are not generated.

## Modules

### References (`References.swift`, `RuleCatalog.swift`)

- `ReferenceLibrary.all`, `.reference(_:)`, `.references(_:)`, `.references(for:)`, `.grouped` (`[ReferenceGroup]`, one per `ReferenceTopic`).
- `Reference { id: ReferenceID, title, publisher, year, url, topics }`.
- `RuleCatalog.all` lists each rule with its numbers, references and `VerificationStatus` (`verified`, `conflictResolved`, `needsConfirmation`, `notInVerifiedSet`, `productDefault`).

### Nutrition (`Nutrition.swift`)

- `Nutrition.restingEnergy(weightKg:)`.
- `Nutrition.energyEstimate(profile:weightKg:now:calendar:) -> EnergyEstimate?` with `restingKcal`, `factor: EnergyFactor { rule, low, high }`, `dailyKcalLow/High`, `isApproximate` (always true), `individualVariationPercent`, `ageWasKnown`.
- `Nutrition.treatAllowance(for:) -> TreatAllowance { kcal, upperKcal }`. `kcal` is 10% of the lower daily estimate and is the figure used everywhere else.
- `Nutrition.snackDay(usedKcal:allowanceKcal:day:) -> SnackDay { usedKcal, allowanceKcal, remainingKcal, overByKcal, isOver, fractionUsed }`.
- `Nutrition.snackWindow(entries:allowanceKcal:lastDays:now:calendar:) -> SnackWindowSummary`, `Nutrition.daysOverAllowance(...)`.

### Body condition (`BodyCondition.swift`)

- `BodyCondition.estimatedScore(ribs:waist:tummy:)`. The mapping is data: each answer scores 0, 1 or 2 and the total indexes `BodyCondition.ownerCheckScoreTable`. The three checks cannot show an under-ideal pet, so the lowest result is 5.
- `BodyCondition.assess(score:species:weightKg:isOwnerEstimate:)` and `assess(ribs:waist:tummy:species:weightKg:) -> BodyConditionAssessment` with `category` (`underIdeal`, `lean`, `ideal`, `overIdeal`), `isConcern`, `idealLow/High`, `acceptableLow/High`, `sourceReadings` (what each source calls this score), `percentOverIdeal`, `estimatedIdealWeightKg`, `caveats`.
- `BodyCondition.trend(weights:windowDays:now:calendar:) -> WeightTrend? { deltaKg, percentChange, days, percentPerWeek }`.
- `BodyCondition.lossRateCheck(trend:species:) -> WeightLossRateCheck`.

### Life stages and the journey (`LifeStages.swift`)

- `LifeStages.stage(for:at:calendar:) -> LifeStageResult?` (nil without a birth date) with `stage`, `subStage`, age fields, `isInTransitionWindow`, `seniorThresholdUnknown`, `seniorBasis`, `seniorStartDate`, `nextStage`, `nextStageDate`, `breedDataUsed`.
- `LifeStages.bands` (age bands as data), `LifeStages.wellnessExam(species:stage:)`.
- `LifeStages.journey(profile:status:homeDate:welcomeFinished:now:calendar:) -> Journey` with seven `JourneyStepStatus { step, state: done/now/upcoming, startDate }`, `current`, `needsBirthDate`, `welcomeDayNumber`. `JourneyStep` raw values match the app's `JourneyStepKind`.

### Vaccines and parasites (`Vaccines.swift`, `Parasites.swift`)

- `Vaccines.plan(profile:records:now:calendar:) -> VaccinePlan { steps, caveats, needsBirthDate, references }`.
- `VaccineStep { id, kind, vaccine, doseNumber, state, dueWindow, discussFrom, givenDate, basis, caveats, references }`. States: `done`, `dueNow`, `upcoming`, `overdue`, `askVet`. An `askVet` step has no due date on purpose; show it as a question for the vet.
- `ParasiteGuidance.guidance(for:now:calendar:) -> ParasiteGuidanceResult { regionalSource, regionalSourceIsApproximateFit, facts, otherSourceFacts, recommendation }`. Each `ParasiteFact` has a typed `schedule`, `condition`, start and end points, `needsReviewBeforeUse` and a reference. It is information to show beside "follow the product label and your vet", never a schedule.

### Treatment schedule (`TreatmentSchedule.swift`)

- `TreatmentScheduling.scheduledDates(for:in:calendar:)`.
- `TreatmentScheduling.occurrences(schedule:logs:in:now:calendar:) -> [DoseOccurrence]` with `state: DoseState` (`upcoming`, `due`, `given`, `givenLate(daysLate:)`, `skipped`, `missed`), `minutesLate`, `daysOverdue`, `isUnscheduled`.
- `nextDue(...)`, `lastOccurrences(schedule:logs:count:now:calendar:)` for the last-six strip, `adherence(...) -> AdherenceSummary`, `lastGivenDate(logs:)`, `daysSinceLastGiven(...)`.
- An unlogged dose is `due` from its time until the next scheduled dose (or the end of the course), then `missed`. A one-off stays `due`. Monthly schedules from the 29th to 31st clamp to the month's last day. Logs match by exact time first, then by calendar day.

### Symptom triage (`Symptoms.swift`)

- `SymptomCatalog.all`, `.grouped(for:)`, `.symptoms(for:)`, `.symptom(_:)`, `.symptom(rawID:)`, `.urgentSigns(for:)`. `SymptomID` raw values are the stable ids stored in `symptomIDs`.
- `Triage.evaluate(symptoms:duration:profile:now:calendar:)` and `evaluate(symptomIDs:...) -> TriageResult { urgency, drivers, symptoms, ignoredSymptomIDs, escalationSigns, escalationConditions, followUpAfterHours, followUpDate, references, seniorRulesApplied }`. Pass the calendar; the overloads without one use a fixed Gregorian GMT calendar to work out the life stage.
- A rule can be `seniorOnly`. `Symptom.isUrgentOnItsOwn(for:isSenior:)` and `SymptomCatalog.urgentSigns(for:isSenior:)` take it into account; "senior" is `LifeStages.stage(...).stage == .senior`, so a dog without an owner-confirmed lifespan is never treated as senior.
- The result is the highest urgency of any driver, so an urgent sign is never lowered by other answers.

### Health assessment (`AssessmentModels.swift`, `HealthAssessment.swift`)

- `HealthAssessment.run(input:options:now:calendar:) -> AssessmentReport { findings, counts, dataSources, lifeStage, breedDataUsed, breedDataIgnoredAsUnverified }`; `report.encoded()` and `AssessmentReport.decoded(from:)` for `AssessmentRecord.payload`.
- `Finding { id, topic, status, evidence: [DataPoint], method: [MethodStep], references, actions: [SuggestedAction], alternativeRanges, caveats }`.
- Findings are ordered urgent, watch, on track, not enough data, then by `FindingID` order. `symptoms` appears only when a check exists in the window.
- `medicines` is built from the owner-entered medicine and parasite-treatment courses over `AssessmentOptions.medicineWindowDays` (30): `watch` when a dose was missed, skipped without vet advice, or is overdue; `onTrack` when every dose was given; `notEnoughData` when there is no course or no dose has come due. It is the one finding with `references: []`, because it compares the owner's own schedule with the dose log. It always carries `basedOnOwnerEnteredSchedule` and `neverDoubleADose`; its actions are `logDueDose` and `askVetBeforeChangingDoses`.

### Reminders (`Reminders.swift`, `ReminderEngine.swift`)

- `ReminderEngine.suggestedRoutines(profile:status:now:calendar:) -> [RoutineSuggestion]`.
- `ReminderEngine.today(input:now:calendar:) -> TodayPlan { needsAttention, todaysCare, completed }` of `ReminderItem { id, category, kind, sourceID, dueDate, isDone, isOverdue, doseState, timesDone, timesPlanned, isTimeSensitive, reason, origin }`.
- `ReminderEngine.routineDue(routine:activities:weights:now:calendar:) -> RoutineDue?` with `dueDate` (never before today), `originalDueDate`, `nextAlertDate` (always after `now`).
- `ReminderEngine.notifications(input:settings:now:calendar:horizonDays:limit:) -> [PlannedNotification]`. Follow-ups share their dose's identifier plus `.followUp`, so logging a dose can cancel both.
- `ReminderEngine.allowedCategories(for:)`: active pets get all four categories, comfort-care pets medical and check-in only, preparing and remembered pets none.
- Vaccine reminders have no stored item; turn them off or snooze them with `ReminderInput.vaccineRemindersEnabled` and `vaccineRemindersSnoozedUntil`. They appear only for a vaccine type that has at least one logged dose.

### Comfort care (`ComfortCare.swift`)

- `ComfortCare.diarySummary(entries:windowDays:now:calendar:) -> DayDiarySummary` (plain counts; `isClinicalScore` is always false). `hardDaysClusterInLastSeven` is true when the last seven days hold more than their proportional share of the window's hard days.
- `ComfortCare.seniorCheckInItems`, `.seniorCheckInGroups(for:)`, `.compare(current:previous:calendar:)`, `.compareLatest(checkIns:calendar:)`.
- `ComfortCare.goodDayTags`, `.hardDayTags`.

### Language model layer (`ModelProvider.swift`, `ModelChat.swift`, `ModelTasks.swift`)

Pure helpers for the app's AI model features. Nothing here calls a network or a model.

- `ModelProvider` (name, address, model, `readsPhotos`), `.issues`, `.endpoint() -> ModelEndpoint`. The address must be `https://`; a trailing `/chat/completions` is removed and an empty path becomes `/v1`.
- `ModelChatRequest(model:messages:stream:).body()` encodes an OpenAI chat completions request; a photo is sent as a base64 data address. `ModelChatReply.text(from:)`, `.failure(status:body:)` and `ModelStream.event(fromLine:)` read replies, HTTP errors and streamed lines into text or a `ModelFailure`. `ModelText.withoutReasoning` hides `<think>` blocks.
- `ModelPromptBuilder.prompt(for: ModelTask, language:)` builds the prompt for the five tasks (explain an assessment, answer a question, breed second opinion, draft a caption, draft a vet note). Every prompt carries the same ground rules: no diagnosis, no medicine or dose, only the facts given. Owner text is fenced in labelled blocks and cannot close them.
- `ModelAnswer.parse(_:recordCount:references:)` separates an answer from the record lines and references the model says it used, and keeps only labels that were offered.
- `ModelOutputScreen.screen(_:allowedNames:)` removes sentences that name a medicine or give a dose and reports that something was left out. The pet's own logged treatment names may be passed as `allowedNames`.
- `QuestionScreen.warningSigns(in:species:isSenior:)` finds warning signs in a question (English and Simplified Chinese phrases) that the triage rules treat as same-day or emergency for that species, so the app can answer with `Triage.evaluate` instead of the model.

## Rules, values, references and verification

"Row" is the row number in `docs/research-verified-values.md`.

| Rule | Value | Reference | Status |
|---|---|---|---|
| Resting energy | 70 × kg^0.75 | AAHA 2021 Box 1 | VERIFIED (1.1) |
| Daily energy factors | Neutered adult dog 1.4–1.6, cat 1.2–1.4; intact adult dog 1.6–1.8, cat 1.4–1.6; growth dog under 4 months 3.0, from 4 months 2.0, cat 2.5 | AAHA 2021 Box 1 | VERIFIED (1.4, 1.5, 1.10); see conflict 1 |
| Individual variation | Up to 50% | Pet Nutrition Alliance | VERIFIED (1.25) |
| Treat allowance | 10% of daily energy | AAHA 2021, WSAVA 2011 | VERIFIED (2.1, 2.2, 2.5) |
| Ideal body condition, dogs | 4–5 of 9; over ideal from 6 | WSAVA dog chart, AAHA 2021 | VERIFIED (3.1, 3.4, 3.6) |
| Ideal body condition, cats | 5; 4 is `lean` and not a concern; over ideal from 6 | WSAVA cat chart, AAHA 2021 | See conflict 2 |
| Percent over ideal | 10% per point above 5 | AAHA 2021 Table 2 | See conflict 3 |
| Ideal weight estimate | current ÷ (1 + percent over ÷ 100) | Derived from the row above | Arithmetic on a verified value |
| Owner-check score table | Totals 0–6 map to 5, 5, 6, 6, 7, 8, 9 | Own mapping | Product default, owner estimate |
| Weekly weight loss | Dogs 1–2%, cats 0.5–2%; needs at least 14 days between weights | AAHA 2014 | Needs confirmation (10.1, 10.2, 10.5) |
| Cat life stages | Kitten under 1 year; young adult to under 7; mature 7 to 10; senior after the 10th birthday | AAHA/AAFP 2021 | VERIFIED (4.10–4.13); the 6-to-7 and "over 10" edges are interpreted |
| Dog life stages | Puppy to 9 months (band 6–9); young adult to 4 years (band 3–4); senior from 75% of expected lifespan | AAHA 2019 Table 1 | VERIFIED (4.1–4.4, 4.6, 4.7); see conflict 4 |
| Wellness exams | Dogs every 6–12 months, seniors at least every 6; cats at least yearly, seniors at least every 6 months | AAHA 2019, AAHA/AAFP 2021 | VERIFIED (11.24–11.28) |
| Core vaccine series | Not before 6 weeks, first by 8 weeks, every 3–4 weeks, last dose at 16 weeks or later | WSAVA 2024 | See conflicts 5 and 8 |
| First booster | Ask-vet step from 26 weeks | WSAVA 2024 | See conflict 6 |
| Adult core booster | At 3 years of age when the last dose was at 16 months or younger, otherwise not sooner than 3 years after the last dose | WSAVA 2024 | VERIFIED (5.18, 5.24, 5.29) |
| Rabies, mainland China dogs | First dose from 3 months, then yearly | 动物防疫法 art. 30 and the city rules in the research file | Not in the verified file |
| Rabies elsewhere, and all cats | Ask-vet step | WSAVA 2024 | See conflict 7 |
| Leptospirosis, feline leukaemia | Ask-vet steps | WSAVA 2024 | See conflict 7 |
| Parasite intervals | Per-source facts in `ParasiteGuidance.allFacts` | ESCCAP GL1 and GL3, CAPC, TroCCAP | See conflict 9 |
| Urgent signs | Cat straining or passing little urine; dog unproductive retching or swollen belly; breathing difficulty; cat open-mouth breathing; toxin or lily exposure; heatstroke; bleeding, blood in urine or stool, pale gums, collapse | Cornell, International Cat Care, MSD, AAHA, AVMA, ASPCA | VERIFIED (8.1–8.14, 8.19, 8.20) |
| Cat not eating | More than 24 hours is urgent | AAHA senior pet handout | VERIFIED (8.21); applied to cats of any age |
| Seizures | Longer than 5 minutes, or 2 or more in 24 hours | AVMA, ACVIM 2024, Cornell | See conflict 10 |
| Seizure in a senior pet | Any seizure is urgent; other pets get same-day for a single brief one, with the prolonged and repeated signs listed first as escalation signs | AAHA senior pet handout | Read in the handout; not a row in the verified file |
| Same-day floors | Dog straining to urinate, cat swollen belly, signs of pain, a brief seizure in a pet that is not senior | AAHA senior pet handout | Read in the handout; not rows in the verified file |
| Other triage steps | Any sign lasting beyond today, or 2 or more signs together, is same-day; a single mild sign today is monitored with a check after 24 hours | None | Product safety default |
| Water intake | No numeric threshold; owner-reported change only | AAHA senior pet handout | See conflict 11 |
| Tooth brushing | Daily | WSAVA 2026, AAHA 2019 | See conflict 12 |
| Litter box | Scoop at least daily | AAFP/ISFM 2014 | See conflict 13 |
| Other routine defaults | Play and walks twice daily, coat weekly (daily for long coats), nails every 3 weeks, weigh-in every 2 weeks, senior check-in and health check monthly, default times | None | Product default (`frequencyIsGuidelineBacked == false`) |
| Windows and timings | Assessment windows 90, 7, 180, 7, 7, 7 days and 30 days for medicines; welcome period 30 days; dose follow-up 30 minutes; vaccine notice 09:00; day diary 20:00 | None | Product default |

### Conflicts and how each was resolved

1. **Energy factors (1.22–1.24).** AAHA 2021 is the single factor table. The range is returned with the rule that chose it, and the estimate is marked approximate. The Pet Nutrition Alliance figure for neutered dogs (1.22) is offered as an alternative range in the treats finding. Factors for obesity-prone pets and for weight loss (1.23, 1.24) are not used.
2. **Cat ideal score (3.7).** `idealLow/High` is 5–5 and `acceptableLow` is 4. A cat at 4 gets category `lean`, `isConcern == false`, an on-track finding and the caveat `fourIsUnderIdealOnWsavaCatChart`. `sourceReadings` gives both readings. A cat at 6 is over ideal with the caveat `sixMayBeAcceptableInSomeCats`.
3. **"≥5" versus ">5" (3.10).** Points above 5 are used, as Table 2 shows.
4. **AAHA landing-page ages for dogs (4.8).** Not used. Without a lifespan from an owner-confirmed breed the stage stays `matureAdult` and `seniorThresholdUnknown` is true.
5. **WSAVA text versus table (5.25).** Table values are used for the interval (3–4 weeks); the text supplies the latest start (8 weeks). A dose is overdue only after 4 weeks, which both agree on.
6. **First booster, WSAVA versus AAHA (5.37).** `coreFirstBooster` is `upcoming` before 26 weeks and `askVet` after, with `discussFrom` and no due window.
7. **Leptospirosis, cat rabies and FeLV (5.12, 5.15, 5.38).** Shown as `askVet` steps. Rabies is dated only for dogs in mainland China.
8. **End of the kitten series (5.44).** The last dose is dated at 16 weeks or later and carries `seriesMayContinueLongerAtHigherRisk`.
9. **Deworming and heartworm (6.3, 6.35–6.37).** Facts are kept per source. Europe shows ESCCAP, the United States CAPC, mainland China TroCCAP (`regionalSourceIsApproximateFit` is true), and other regions return `askVet` with every source listed. ESCCAP's kitten rule follows the guideline text ("two weeks after weaning"). ESCCAP dog groups C and D are marked `needsReviewBeforeUse`.
10. **Cluster seizures (8.18).** AVMA's "two or more in 24 hours" is used.
11. **Polydipsia (9.5, 9.9, 9.10).** No volume threshold exists in the package. Logged `more` or `less` gives a watch finding with `noThresholdApplied(.sourcesDisagreeOnWaterIntake)`.
12. **Brushing minimum (11.5).** Daily only; "three days a week" is not used.
13. **Scooping (11.21).** AAFP/ISFM's once a day is used.

Not used at all: the WSAVA dog treat table (2.9), vital-sign ranges and thresholds (7.18–7.20), the withdrawn AVMA 13-item list (8.22), per-breed lifespans (12.14, 12.15), and any emergency telephone number (8.13).

## Left out for lack of a verified source

- An "obese" category: no verified score split. Use `percentOverIdeal`.
- A size-based senior age for dogs, and any size or weight banding.
- Thresholds for weight gain or slow weight change.
- Extra urgency for puppies, kittens or seniors, apart from the cat not-eating rule and the senior seizure rule.
- Vital-sign and water-volume rules.
- Grooming, nail and exercise frequencies as guideline facts (they exist only as product defaults).

### AI operation (`AgentCatalog.swift`, `AgentPlan.swift`, `AgentPrompts.swift`, `AgentGuards.swift`)

- `AgentActionKind` is the catalogue of app actions, grouped by `AgentCategory`, each with typed `parameters`.
- `AgentParser.plan(from:)` and `categories(from:)` read a model's JSON reply.
- `AgentPromptBuilder.routing` and `planning` build the two requests; `contextSize` trims the record lines for the on-device model.
- Guards: `DoseGuard` (a medicine amount, frequency or time must be in the owner's own words), `DoseLogGuard` (only a due dose, never twice), `UrgentProtection` and `AdviceScreen` (urgent warnings stay).

The app performs actions in `Miago/Services/Agent`: `AgentExecutor` applies one action, `AgentUndo` records what it changed by comparing backup records before and after, and `AgentSession` holds the conversation.

# 03 — Competing pet apps: mainland China and other major markets

Research date: 2026-12-26. All ratings, rating counts, prices, version dates and languages below were seen in 2026-12 and will drift.

## How to read this document

- **App Store figures** come from the public product page of each app (`apps.apple.com/<storefront>/app/id<ID>`), which I fetched and parsed directly. Where a figure is marked **†** it came only from Apple's public iTunes Search API (`https://itunes.apple.com/search?term=…&country=us|cn&entity=software`), not from the product page.
- **App Store reviews**: each product page embeds only about 10 "most helpful" reviews per storefront (the `?see-all=reviews` view embeds another overlapping 10). I read those, for the `us`, `gb` and `cn` storefronts. I did **not** read the full review corpus. Apple's public review RSS feed returned zero entries for every app tried on 2026-12-26.
- **Google Play figures and reviews** come from the public listing pages (`play.google.com/store/apps/details?id=…&hl=en_US&gl=US`), which show a handful of reviews.
- **Quotes are verbatim** and only from text I actually read. Reviewer display names are as shown on the store.
- "**Inference:**" marks my reasoning. "**(search extract)**" means I read a passage of the page returned by a search tool but did not open the full page. "**(search summary only)**" means I saw only a search engine's summary of the page; treat as unverified.
- Star averages are a weak signal. Several apps with 4.5–4.9 averages have embedded review sets dominated by 1-star text reviews (examples in the complaint section). **Inference:** in-app rating prompts inflate the averages; text reviews and second stores (Google Play, Trustpilot) are more informative.

---

## 1. Summary

1. **Nobody covers the whole brief.** No app I found combines photo breed identification, longitudinal health tracking, reference-cited health assessment, separate snack and medical schedules, and explained reminders. The market is split into silos: commerce (波奇, E宠, Chewy, Petco), hardware companions (小佩 PETKIT, 霍曼, CATLINK, Tractive, Fi, Whisker), clinic portals (PetDesk, Banfield, myVCA), indie record-keepers (11pets, DogLog, DogCat, 好好养宠物, 宠日常, 肥崽), single-purpose breed scanners (Dog Scanner, Cat Scanner), telehealth (Pawp, Dutch, Vetster, Joii, 京东健康宠物医院), and a 2025–2026 wave of small "AI vet" apps (Voyage, VetGPT, 宠智灵, 爱宠医生, 小闻养宠助手, 宠伴记, 它的一生).
2. **The loudest complaints are about money and trust, not missing features**: subscription traps and paywalls that appear after onboarding; reminders that do not fire, fire wrongly or cannot be marked done; updates that lock people out of years of records; breed scanners that give different answers for the same animal with spurious percentages; and hardware apps whose login or cloud failure stops a pet being fed.
3. **Lifecycle coverage is thin at both ends.** Pre-adoption is served only by adoption/sales marketplaces and puppy-training apps. Senior care is a handful of indie apps with 0–2 ratings. End-of-life is served by separate memorial apps, the largest of which sells AI-generated "messages from heaven" on weekly subscriptions and draws "emotionally manipulative" reviews. No app I found carries a pet's record through to remembrance; one clinic app is criticised for erasing a pet's profile at death.
4. **China specifics**: the big-rated apps are hardware or commerce; record-keeping is fragmented among small developers, several abandoned; SMS-verification login failure is a recurring 1-star reason; "pet translator" apps with weekly auto-renewals are a large, low-trust category; and Apple now requires an AI-generated-content declaration and a Security Assessment declaration (plus the ICP filing number) for every app on the China mainland storefront, with existing apps due by 2027-01-31 (section 10; a compliance vendor dates the change to November 2026).

---

## 2. Mainland China apps

All data: `cn` storefront, 2026-12. "Languages" is the App Store metadata field; several Chinese-only apps list "英语" there, which is a metadata quirk, not evidence of English localisation (**Inference**).

### 2.1 Hardware companions (highest rating counts in the category)

| App | What it does | Business model | Rating (count) | Last update | Languages | Source |
|---|---|---|---|---|---|---|
| 小佩宠物 (PETKIT) | Controls feeders, fountains, litter boxes; builds a "宠物档案" from device data (eating, sleep, toilet); community | Free app, hardware tie-in | 4.8 (84,496) | 2026-12-25 | 简体中文, 英语 | [App Store](https://apps.apple.com/cn/app/id850263595) |
| 霍曼宠物 (Homerun) | Feeder / litter-box control, abnormal-toilet alerts, family sharing | Free app, hardware tie-in | 1.5 (187) | 2026-12-09 | 简体中文 +14 | [App Store](https://apps.apple.com/cn/app/id1587112465) |
| CATLINK | Litter box / feeder control, "宠物健康数据监测" | Free app, hardware tie-in | 2.2 (188) | 2026-12-14 | 简体中文, 英语 | [App Store](https://apps.apple.com/cn/app/id1407845134) |
| 滴宠生活 (上海鸟语花香) | Device control; pet profile; vaccine and deworming management with periodic reminders | Hardware + cloud-video IAP ¥4–¥480 | 2.2 (307) | 2026-11-06 | 简体中文 +7 | [App Store](https://apps.apple.com/cn/app/id1572382771) |
| DOGNESS (多尼斯) | Feeder / camera / tracker control, diary | Hardware tie-in | 2.9 (155) | 2026-12-17 | 简体中文 +8 | [App Store](https://apps.apple.com/cn/app/id1423516347) |
| 有哈 (UAH) | Device companion | Hardware tie-in | 2.47 (15)† | 2026-12-16† | Not checked | [App Store](https://apps.apple.com/cn/app/id1642006819) |

Notes:
- PETKIT's international app is separate: 4.6 (23,364) on the US App Store ([link](https://apps.apple.com/us/app/id994053492)) but 3.6 (5.99K reviews, 500K+ downloads) on Google Play ([link](https://play.google.com/store/apps/details?id=com.petkit.oversea&hl=en_US&gl=US)).
- 小佩's privacy label on the cn store says "未收集数据" (developer-declared) ([App Store](https://apps.apple.com/cn/app/id850263595)). **Inference:** implausible for a cloud-connected device app with accounts; privacy labels are self-reported.
- Lifecycle: none of these addresses pre-adoption, senior care or end of life in their listings.

### 2.2 Commerce and service platforms

| App | What it does | Business model | Rating (count) | Last update | Source |
|---|---|---|---|---|---|
| 波奇宠物 | Pet supplies mall + community (expert Q&A, product trials) | Commerce, paid membership | 4.4 (1,767) | 2026-03-04 | [App Store](https://apps.apple.com/cn/app/id1398653068) |
| E宠 | Supplies mall incl. prescription products; tools: 在线问诊, 驱虫选药, 疾病自查, 用药自查, 能不能吃 | Commerce | 4.3 (3,719) | 2025-08-05 | [App Store](https://apps.apple.com/cn/app/id743561019) |
| 宠物家 | Grooming / boarding stores (北京, 深圳, 上海), retail, pet drugs | O2O services, prepaid membership | 3.5 (292) | 2026-04-16 | [App Store](https://apps.apple.com/cn/app/id1448654604) |
| 撸宠 | Membership commerce; listing also mentions lost-pet QR card, 在线问诊, 驱虫/疫苗提醒, adoption | Membership commerce | 4.8 (19,926) | 2024-01-18 | [App Store](https://apps.apple.com/cn/app/id1537551402) |
| 宠胖胖 | "一站式" platform: content, mall, nearby stores | Commerce / O2O | 4.0 (480) | 2026-12-24 | [App Store](https://apps.apple.com/cn/app/id1501134228) |
| 京东健康 (general health app; hosts 京东健康宠物医院) | Human + pet health; "AI小康智能健康管家" | Commerce, consult fees | 3.3 (15,721) | 2026-12-18 | [App Store](https://apps.apple.com/cn/app/id1498018017) |

Context from other pages:
- 波奇 disclosed 23 million registered users and 3.5 million monthly actives in its 2020 US listing prospectus, as reported by [Investing.com / IPO早知道](https://cn.investing.com/analysis/article-200456876) (search extract). Its App Store rating count today (1,767) is small. **Inference:** usage has moved to mini-programs and general e-commerce.
- 京东健康宠物医院: a May 2026 press article states 6,000+ licensed vets, 7×24 service and average 8-second pick-up, and a partnership with 新瑞鹏 (1,000+ hospitals) covering appointments, home testing, insurance direct-pay and a jointly trained pet-health AI model ([投资界](https://news.pedaily.cn/20260529/130926.shtml), search extract; this is a corporate release).
- 支付宝: 新瑞鹏 says it joined the Alipay AI open platform test (launched 2026-07-07) so users can ask the "阿宝" assistant to book pet services ([新瑞鹏 news](http://ruipengpet.com/news/detail/262), search extract); 蚂蚁保 added a "真选医院" hospital filter built on 5 million+ pet-insurance cases ([荣格工业资源网](https://www.industrysourcing.cn/article/478476), search extract).
- A product-management essay argues that China has no pet "super-app" because purchases sit with general e-commerce, content with short-video platforms, and medical trust offline, and that AI should triage ("继续观察、咨询真人兽医、立即线下就医") rather than diagnose ([人人都是产品经理](https://www.woshipm.com/ai/6444156.html), search extract).
- 美团: I found no report of a Meituan pet-specific AI consultation feature (search summary only). **Not verified.**

### 2.3 Record-keeping and reminder apps (the closest functional overlap)

| App | What it does | Pricing (IAP list) | Rating (count) | Last update | Source |
|---|---|---|---|---|---|
| 好好养宠物 | Reminders (feeding, vaccine, deworming, birthday), album, stock tracking, weight, recipes, medical record, community | Freemium: ¥15–18/月, ¥48–78/年, ¥198 永久 | 4.9 (3,011) | 2026-09-23 | [App Store](https://apps.apple.com/cn/app/id1627407246) |
| 宠日常 | Daily behaviour log (eat, drink, deworm, vaccine, weight), single/repeat/cycle reminders, bills, "交流器" | ¥15/月, ¥58/年, ¥88 永久 | 4.5 (3,588) | 2024-08-07 | [App Store](https://apps.apple.com/cn/app/id1569949561) |
| 肥崽 | "宠物档案+倒数提醒+图文记录+体重记录+记账"; listing says "未收集数据" | ¥12/月, ¥98/年 | 4.8 (608) | 2026-12-15 | [App Store](https://apps.apple.com/cn/app/id6456483691) |
| 宠物王国 | Profiles, pregnancy diary, weight, grooming, vaccine, deworming, community, adoption, points mall | Free (no IAP listed) | 4.8 (4,087) | 2026-04-26 | [App Store](https://apps.apple.com/cn/app/id1487995925) |
| 铲屎官的日常 | Reminders, bills, community, mall | ¥18/月, ¥68/年 | 4.7 (2,442) | **2020-10-20** | [App Store](https://apps.apple.com/cn/app/id1478066726) |
| 有宠 | "免费、无广告" timeline records + cloud album, multi-pet | Free | 2.5 (11) | **2023-12-08** | [App Store](https://apps.apple.com/cn/app/id6462866433) |
| 阿沃Avopet | Family-shared feeding/water/weight/toilet/expense records, photo timeline | No IAP listed | 4.9 (56) | 2026-12-24 | [App Store](https://apps.apple.com/cn/app/id6761039436) |
| 爪搭搭 | Records, reminders, health files, photos, expenses, family care; "未收集数据" | No IAP listed | 4.8 (32) | 2026-12-22 | [App Store](https://apps.apple.com/cn/app/id6753718891) |
| 木一凹 | Diet/behaviour/medical records, weekly and monthly reports, AI assistant "猫博士" | VIP ¥19.8/月, ¥168/年; coin packs up to ¥648 | 4.9 (23) | 2026-12-21 | [App Store](https://apps.apple.com/cn/app/id6740554558) |

Observations:
- These are small. The largest (宠日常) has 3,588 ratings and has not been updated since August 2024; 铲屎官的日常 has not been updated since 2020; 有宠 since 2023 and its recent reviews say login is impossible.
- 肥崽's listing is the only one in this group whose stated purpose is explicitly whole-life: "陪伴宠物一生时光" ([App Store](https://apps.apple.com/cn/app/id6456483691)).
- 铃铛宠物 (狗民网): no result in a cn App Store search on 2026-12-26. A third-party directory still lists it at version 6.0.2 ([appstor.io](https://app-892006136.appstor.io/zh), search extract). **Not verified** whether it is still downloadable.
- 阿闻宠物 (新瑞鹏): the search returned no app of that name; it returned two apps from 深圳市好兽医阿闻互联网宠物医院有限公司 (see 2.4). **Not verified** whether a main "阿闻宠物" consumer app is still listed.

### 2.4 AI pet-health and online-vet apps

| App | What it does (per listing) | Pricing | Rating (count) | Last update | Source |
|---|---|---|---|---|---|
| 宠智灵 | "24小时AI宠物健康管家" on self-developed "宠生万象4.0" model: AI问诊, health-assessment reports, pet records, photo identification of dogs/cats/birds/fish, sound and emotion reading; invite-a-friend "粮票" rewards | No IAP listed | 4.7 (256) | 2026-10-10 | [App Store](https://apps.apple.com/cn/app/id6736894659) |
| 小闻养宠助手 (新瑞鹏/阿闻) | AI咨询; AI问诊 by multi-turn dialogue giving "初步诊断" and advice to observe, buy medicine or go to hospital; photo 品种识别 | Free | 5.0 (2) | 2026-07-20 | [App Store](https://apps.apple.com/cn/app/id6755515090) |
| 好兽医AI助手 (VetMind) | For vets: diagnostic dialogue, voice-to-SOAP records, imaging | Free | 5.0 (6) | 2026-09-11 | [App Store](https://apps.apple.com/cn/app/id6755174242) |
| 爱宠医生 | AI问诊, photo recognition for skin/wounds, lab-report reading, AI encyclopedia; listing carries a disclaimer that AI output "不能替代专业医疗建议、诊断或治疗" | No IAP listed | 4.9 (133) | 2025-11-14 | [App Store](https://apps.apple.com/cn/app/id1021849951) |
| 人人宠 | Free 1-to-1 vet Q&A, disease encyclopedia by body system, lost-pet board | Free | 5.0 (10) | 2026-11-24 | [App Store](https://apps.apple.com/cn/app/id1079377993) |
| 它来啦 | Paid/"free" vet Q&A marketplace, hospital lookup, mall | Per-consult fees | 3.0 (52) | 2025-01-07 | [App Store](https://apps.apple.com/cn/app/id1593830107) |
| 宠伴记 | Feeding/weight/stool/vaccine/medical records; AI answers by reading the pet's own records; food-label recognition; "趣味翻译"; Apple Watch; iCloud sync | ¥38/月, ¥78/季, ¥158/年 | 5.0 (4) | 2026-09-19 | [App Store](https://apps.apple.com/cn/app/id6799696225) |
| 它的一生 | "一起管理猫狗的一生": profile, health timeline, daily check-in questions, AI risk summary, food-safety lookup, vaccine/deworming reminders | ¥18/月, ¥38/季, ¥128/年 | no ratings | 2026-05-20 | [App Store](https://apps.apple.com/cn/app/id6761587580) |
| 猫知岁 | Long-term care for cats, especially chronic kidney disease: food database showing ingredient/nutrient values **with data source** (label claim vs manufacturer vs batch test), drug/supplement reference with source, dosing log, care reminders | No IAP listed | 4.7 (3) | 2026-10-26 | [App Store](https://apps.apple.com/cn/app/id6794638807) |
| 宠物健康大师 | Photo AI for skin, teeth, eyes, ears ("临床级视觉 AI") | 周会员 ¥48, 月 ¥29.9, 年 ¥129–189 | 4.8 (34) | 2026-08-23 | [App Store](https://apps.apple.com/cn/app/id6764005929) |

Notes:
- 新瑞鹏 announced its vet-facing model "Vet1" on 2025-03-25, trained on "亿级真实病例", and said an owner-facing "小闻AI宠物医生" would follow ([新瑞鹏 news](https://www.ruipengpet.com/news/detail/235), search extract). The owner app has 2 ratings on the App Store, so traction is **not verified**.
- 宠智灵's "600万宠物家长" is its own store claim ([App Store](https://apps.apple.com/cn/app/id6736894659)). Accuracy figures circulating for it (for example an 89.7% "初步诊断方向匹配率") come from promotional articles; I found no independent test (search summary only). **Not verified.**
- Two Sina "实测" round-ups rank pet consultation services and give prices such as 瑞德医生 "39元起/次" and PetNexa "38元/月" ([sina 1](https://k.sina.com.cn/article_7879777028_1d5abdb0406803b5v2.html), [sina 2](https://www.sina.cn/news/article/comos_nkckasa6301171.html), search extracts). The first is labelled "本文由AI生成". Treat as low-confidence.
- Only 猫知岁 and 爱宠医生 show, in their listings, something close to our "cited reference, guidance not diagnosis" stance (source labelling in the former, an explicit disclaimer in the latter). 小闻养宠助手 by contrast advertises "初步诊断".

### 2.5 Training, "translator" and entertainment apps (large by rating count)

| App | What it does | Pricing | Rating (count) | Source |
|---|---|---|---|---|
| 逗宠 | Cat/dog "translator" (listing says "趣味翻译仅供娱乐"), pet profile, weight and daily reminders, 7-day recall training | ¥3/月 – ¥78/年, ¥120 一次性 | 4.5 (46,394) | [App Store](https://apps.apple.com/cn/app/id1637841124) |
| 安心养宠 (PetMira) | Translator, photo analysis, AI care encyclopedia, care log, AI photo albums | "轻享版" ¥48, "尊享版" ¥338, album ¥9.9 | 4.5 (1,033) | [App Store](https://apps.apple.com/cn/app/id6776477513) |
| 尾巴纪元 | Duolingo-style dog training and care courses | Coins ¥18–¥59.8, pass ¥29.8/月, ¥179/年 | 4.8 (1,157) | [App Store](https://apps.apple.com/cn/app/id6736853802) |
| 人猫交流器 | Translator | Not checked | 4.66 (64,518)† | [App Store](https://apps.apple.com/cn/app/id464511058) |

### 2.6 Breed identification and mini-programs in China

- In-app breed ID exists in 宠智灵 and 小闻养宠助手 (2.4). Stand-alone breed apps on the cn store are tiny and mostly foreign indie developers: 狗可梦 4.91 (34)†, 狗品种识别 - Dogo 5.0 (1)†, 猫品种标识符: 猫扫描仪 3.91 (47)† (iTunes Search API, cn, 2026-12-26).
- WeChat mini-programs: I could not open any mini-program or a current review of one. A 2017 ifanr review of a "宠物识别" mini-program tested only purebred dogs (search summary only: [ifanr](https://www.ifanr.com/minapp/911466)). **Not verified:** which breed-ID mini-programs are prominent today, their accuracy, or their mixed-breed handling.

---

## 3. International apps

All data: `us` storefront unless stated, 2026-12.

### 3.1 Health records and reminders

| App | What it does | Pricing | Rating (count) | Last update | Languages | Sources |
|---|---|---|---|---|---|---|
| 11pets: Pet Care | Records, weight, hygiene trackers, reminders, reports | IAP $1.99 and $17.99 listed; reviewers cite a ~$60 lifetime tier | iOS 3.3 (76); Play 2.2 (5.71K), 500K+ downloads | 2026-08-26 | English | [App Store](https://apps.apple.com/us/app/id1232470530), [Play](https://play.google.com/store/apps/details?id=com.m11pets.elevenpets&hl=en_US&gl=US) |
| PetDesk | Clinic-linked appointments, reminders, records | No IAP listed. **Inference:** paid by clinics | iOS 4.9 (520,221); Play 4.7 (32.1K) | 2026-12-21 | Not shown | [App Store](https://apps.apple.com/us/app/id631377773), [Play](https://play.google.com/store/apps/details?id=com.locai.petpartner&hl=en_US&gl=US) |
| GreatPetCare (seller: Pawprint Acquisition, LLC; reviews still call it "paw print") | Shared caretaker network, medical records, feeding instructions, custom medication reminders, vet-reviewed content, food recalls | No IAP listed; a reviewer reports a payment-plan pop-up | 4.5 (2,166) | 2026-12-14 | English | [App Store](https://apps.apple.com/us/app/id934948619) |
| DogLog | Shared family log of food, walks, health events | $3.99/mo, $39.99/yr | iOS 4.8 (1,404); Play 4.5 (1.28K) | 2026-10-28 | English | [App Store](https://apps.apple.com/us/app/id1229529595), [Play](https://play.google.com/store/apps/details?id=com.mobikode.dog&hl=en_US&gl=US) |
| Pet Care Tracker Log – DogCat | Weight graphs, vaccines, medication, flea/tick/heartworm doses, vet visits, heat cycles, one reminder calendar | $4.49/mo, $39.99/yr, plus AI avatar and video credit packs | iOS 4.8 (967); Play 4.3 (6.61K), ads | 2026-12-17 | English +36 | [App Store](https://apps.apple.com/us/app/id1551003273), [Play](https://play.google.com/store/apps/details?id=dogcat.app.android&hl=en_US&gl=US) |
| DogNote | Shared pet journal, walks, schedules | $4.99/mo, $17.99–44.99/yr | 4.7 (939) | 2026-11-14 | English +15 | [App Store](https://apps.apple.com/us/app/id1527756855) |
| Pup to Date | Puppy schedule and potty log, Apple Watch | $3.99/mo, $9.99–14.99/yr | 4.7 (893) | 2026-12-07 | English | [App Store](https://apps.apple.com/us/app/id1515338968) |
| PetNote Plus | Health tracking, photo diary, expenses, vet visit planning | $4.99/mo, $49.99/yr | iOS 4.6 (17); Play 4.5 (1.7K) | 2026-12-17 | English +10 | [App Store](https://apps.apple.com/us/app/id1553584485), [Play](https://play.google.com/store/apps/details?id=com.lancerdog.petnote_plus&hl=en_US&gl=US) |
| Digitail | Clinic-linked digital medical record | No IAP listed | 4.9 (4,389) | 2026-12-21 | English | [App Store](https://apps.apple.com/us/app/id1473042508) |
| Banfield Pet Hospital | Chain clinic portal | Wellness plans sold by clinic | 4.8 (126,614) | 2026-12-04 | English | [App Store](https://apps.apple.com/us/app/id799061555) |
| myVCA | Chain clinic portal, 24/7 chat, medication reminders | Free | 4.9 (43,303) | 2026-12-03 | English | [App Store](https://apps.apple.com/us/app/id1172429469) |

Not found in App Store search (us) on 2026-12-26: "MyPet Reminders", "Petriage", "Pawtrack"-style apps by those names. A Play search for "Petriage" returns PetPage by allyDVM ([Play](https://play.google.com/store/apps/details?id=com.allydvm.ast&hl=en_US&gl=US)); whether that is a successor is **not verified**.

### 3.2 Commerce and marketplaces

| App | What it does | Rating (count) | Source |
|---|---|---|---|
| Chewy | Shopping, pharmacy, "Connect with a Vet" | iOS 4.9 (1,342,212); Play 4.8 (712K) | [App Store](https://apps.apple.com/us/app/id1149449468), [Play](https://play.google.com/store/apps/details?id=com.chewy.android&hl=en_US&gl=US) |
| Petco | Shopping, pet profile, grooming/vet booking | 4.7 (428,146) | [App Store](https://apps.apple.com/us/app/id1368715736) |
| Rover | Sitters and walkers | 4.9 (533,520) | [App Store](https://apps.apple.com/us/app/id547320928) |

Chewy's Connect with a Vet: live chat with a vet technician is free with a Chewy account; technicians "can't provide prescriptions, diagnoses, or treatment plans"; video visits are "$49.99 per visit", dogs and cats only, in ten US states, and not for emergencies ([Chewy](https://www.chewy.com/pethealth/connect-with-a-vet/virtual-visit)).

### 3.3 Training apps (relevant for the puppy stage and as subscription-model warnings)

| App | Pricing (IAP list) | Rating (count) | Sources |
|---|---|---|---|
| Dogo | Subscriptions $3.99–$99.99 | iOS 4.8 (17,453); Play 4.6 (130K), ads | [App Store](https://apps.apple.com/us/app/id1153294767), [Play](https://play.google.com/store/apps/details?id=app.dogo.com.dogo_android&hl=en_US&gl=US) |
| Puppr | $9.99/mo – $99.99 | iOS 4.8 (27,296); Play 4.5 (4.97K) | [App Store](https://apps.apple.com/us/app/id1199338956), [Play](https://play.google.com/store/apps/details?id=com.chinandcheeks.dogtrainer&hl=en_US&gl=US) |
| Woofz | Weekly $7.99–11.99, quarterly $29.99, yearly $59.99 | iOS 4.6 (59,706); Play 4.0 (53.6K); Trustpilot woofz.com 4/5 with 21% 1-star; woofz.academy 2.3/5 | [App Store](https://apps.apple.com/us/app/id1532020050), [Play](https://play.google.com/store/apps/details?id=woofz.dog.training.app&hl=en_US&gl=US), [Trustpilot](https://www.trustpilot.com/review/woofz.com?stars=1) (search extract), [Trustpilot academy](https://www.trustpilot.com/review/woofz.academy) (search extract) |
| PawChamp | Weekly $6.99–9.99, yearly $54.99–79.99, add-ons to $49.99 | iOS 4.2 (16,090); Play 4.1 (6.25K) | [App Store](https://apps.apple.com/us/app/id6736829352), [Play](https://play.google.com/store/apps/details?id=com.pawchamp.app&hl=en_US&gl=US) |
| Traini: AI Dog Companion | Subscriptions $6.99–$69.99 plus credits | 4.0 (347) | [App Store](https://apps.apple.com/us/app/id1607696607) |

### 3.4 Wearables and smart hardware

| App | What it does | Pricing | Rating (count) | Sources |
|---|---|---|---|---|
| Tractive GPS | Location, virtual fences, activity, sleep, heart and respiratory rate | Plan required per tracker: from $5/mo (5-year prepay) to $12/mo; monthly billing only on some Basic plans in selected countries; family sharing and GPS export are Premium | iOS 4.7 (48,959); Play 4.7 (137K); Trustpilot 4.7 (62,962 reviews, 5% 1-star) | [App Store](https://apps.apple.com/us/app/id921588809), [plans](https://tractive.com/en-us/plans), [Play](https://play.google.com/store/apps/details?id=com.tractive.android.gps&hl=en_US&gl=US), [Trustpilot](https://www.trustpilot.com/review/tractive.com?stars=1) |
| Fi | GPS dog collar "now powered by AI", activity and health patterns | Membership required. Official current price **not verified** | iOS 4.7 (44,129); Play 4.3 (4.89K) | [App Store](https://apps.apple.com/us/app/id1438036784), [Play](https://play.google.com/store/apps/details?id=com.barkinglabs.fi&hl=en_US&gl=US) |
| Whistle | Discontinued. Several sites state Tractive acquired the brand from Mars Petcare in July 2025 and all devices and the app stopped working on 2025-08-31 | n/a | n/a | [pettrackerhub](https://pettrackerhub.com/whistle-to-tractive), [alldogtales](https://alldogtales.com/posts/whistle-health-gps-2026) (search extracts; no first-party page read) |
| PetPace Health | Health-monitoring collar | Device + subscription | 2.8 (19) | [App Store](https://apps.apple.com/us/app/id1639544096) |
| Maven | Sensor + 24/7 monitoring with alerts | Device + service | 4.8 (134) | [App Store](https://apps.apple.com/us/app/id1635378840) |
| Petivity (Purina) | Smart litter-box monitor and feeder insights for cats | Hardware | 4.6 (870) | [App Store](https://apps.apple.com/us/app/id1500596230) |
| Sure Petcare | Microchip feeders, doors | Hardware | 4.4 (473) | [App Store](https://apps.apple.com/us/app/id1036175339) |
| Whisker (Litter-Robot) | Litter box control and insights | Hardware; subscription for some features per a reviewer | iOS 4.8 (155,279); Play 4.7 (62.2K) | [App Store](https://apps.apple.com/us/app/id1475805212), [Play](https://play.google.com/store/apps/details?id=com.whisker.android&hl=en_US&gl=US) |
| Petlibro | Feeders and fountains | IAP $5.99–$16.99/mo incl. "AI Standard" and "AI Premium" tiers | iOS 4.4 (7,493); **Play 1.9 (3.37K)** | [App Store](https://apps.apple.com/us/app/id1586120661), [Play](https://play.google.com/store/apps/details?id=com.designlibro.petlibro&hl=en_US&gl=US) |
| Petcube | Cameras; listing now leads with "tailored AI health guidance", chats with licensed vets, pet journal | Hardware + subscription | iOS 3.6 (1,045); Play 3.2 (3.09K) | [App Store](https://apps.apple.com/us/app/id720151500), [Play](https://play.google.com/store/apps/details?id=com.petcube.android&hl=en_US&gl=US) |

### 3.5 Telehealth

| App | Model and price | Rating (count) | Sources |
|---|---|---|---|
| Pawp | Annual membership, 24/7 access to vet professionals; price not shown on home page (**not verified**) | iOS 4.9 (15,485); Play 4.7 (6.52K); Trustpilot 4.8 (1,846 reviews, 12% 1-star) | [App Store](https://apps.apple.com/us/app/id1594794194), [pawp.com](https://pawp.com/), [Play](https://play.google.com/store/apps/details?id=com.pawp.android&hl=en_US&gl=US), [Trustpilot](https://www.trustpilot.com/review/pawp.com?stars=1) |
| Airvet | Employer-sponsored 24/7 virtual vet | iOS 4.9 (11,746); Play 4.9 (1.22K) | [App Store](https://apps.apple.com/us/app/id1448478595), [Play](https://play.google.com/store/apps/details?id=com.myairvet.android.parent&hl=en_US&gl=US) |
| Vetster | Marketplace; listing says "ongoing care for $10/month or book a single appointment" | iOS 4.6 (3,067); Play 4.3 (993) | [App Store](https://apps.apple.com/us/app/id1551831515), [Play](https://play.google.com/store/apps/details?id=com.vetster&hl=en_US&gl=US) |
| Dutch | $12/mo billed $149/yr, unlimited calls and messaging, up to 5 pets, medication priced separately | iOS 4.7 (1,060); Trustpilot 4.7 (6,392 reviews, 6% 1-star) | [App Store](https://apps.apple.com/us/app/id6745529739), [pricing](https://www.dutch.com/pages/pricing), [Trustpilot](https://www.trustpilot.com/review/dutch.com?stars=1) |
| Joii Pet Care (UK) | £28 per online consult, free via partner insurers; free "Smart AI-powered triage" symptom checker said to "Identify over 160 common conditions" | gb store 4.9 (5,938) | [App Store GB](https://apps.apple.com/gb/app/id1436958921), [joiipetcare.com](https://www.joiipetcare.com/) |

### 3.6 Lifecycle coverage found internationally

- **Pre-adoption**: adoption search and breeder marketplaces only, for example WeRescue 4.76 (8,493)†, Good Dog 4.89 (35,991)† (iTunes Search API, us). I found no app that helps a household prepare for a pet or choose a suitable one. A "dog breed selector quiz" search returned a personality game, not a selector.
- **Puppy/kitten**: well served for dogs by training and potty-schedule apps (3.3, Pup to Date). Kitten-specific search returned games and translators only.
- **Senior**: GreyMuzzle Senior Dog Care 5.0 (2)†, DearPal – Senior Dog Care 5.0 (2)†, Senior Dog Care Tracker – Grey 5.0 (1)†. All launched or updated in 2026 with almost no ratings (iTunes Search API, us).
- **End of life**: see section 6.

---

## 4. Breed-identification apps specifically

| App | Claims | Pricing | Rating (count) | Last update | Sources |
|---|---|---|---|---|---|
| Dog Scanner (Siwalu) | "will identify your dog's breed reliably in just a few seconds"; "also recognizes mixed breeds"; social feed | IAP $1.49–$13.99; Play listing "Contains ads" | iOS 4.6 (36,827); Play 4.3 (62.3K), 5M+ downloads | 2026-07-28 | [App Store](https://apps.apple.com/us/app/id1447489158), [Play](https://play.google.com/store/apps/details?id=com.siwalusoftware.dogscanner&hl=en_US&gl=US) |
| Cat Scanner (Siwalu) | Same wording for cats | Same | iOS 4.6 (6,984); Play 4.1 (17.4K), 1M+ | 2026-07-28 | [App Store](https://apps.apple.com/us/app/id1447491786), [Play](https://play.google.com/store/apps/details?id=com.siwalusoftware.catscanner&hl=en_US&gl=US) |
| Dog ID – Dog Breed Identifier | "All types of dogs are supported - mutts and purebreds" | Free | 4.1 (6,482) | **2021-11-03** | [App Store](https://apps.apple.com/us/app/id1235741773) |
| Dog Scan – Breed Identifier | "Modern AI"; live camera scan | $2.99 premium | 4.5 (1,462), but 11 of the 13 embedded text reviews are 1–2 stars | 2026-10-12 | [App Store](https://apps.apple.com/us/app/id1552382561) |
| Dog Breed Identifier by Dogo | "accurate predictions based on 200 dog breed…" | Free | 4.6 (702) | 2026-12-16 | [App Store](https://apps.apple.com/us/app/id1477598875) |
| Apple Visual Look Up (built into Photos) | "identify plants, dog breeds, and more from images"; iOS 15 or later; region-limited; the support page makes no accuracy statement | Free with iOS | n/a | Support page dated 2025-09-15 | [Apple Support](https://support.apple.com/en-us/104962) |
| Google Lens | Launch-era coverage says it shows a list of suggestions when unsure and is weak on mixed breeds | Free | n/a | n/a | Search summary only ([Engadget 2018](https://www.engadget.com/2018/04/11/google-lens-identify-dog-and-cat-breeds/)). **Not verified.** |

Not found: "Picture Pet" (us search returned an unrelated social game, PicPet).

What the reviews say (all read on the linked pages):
- **Same animal, different answers.** "Scanned the same cat twice, from a very similar position and distance, in a very similar pose, and got wildly different results." (iAmGoatBoy, 2★, 2020-10-27, [Cat Scanner GB](https://apps.apple.com/gb/app/id1447491786?see-all=reviews)). "Each scan added a different breed in the mix each time" (Tashtoot, 1★, 2025-02-20, [Dog Scan](https://apps.apple.com/us/app/id1552382561?see-all=reviews)). "every photo has different returns on AI interpretation" (HIGH HAWK, 1★, 2026-07-23, [Dog Scanner on Play](https://play.google.com/store/apps/details?id=com.siwalusoftware.dogscanner&hl=en_US&gl=US)).
- **False precision.** "Every time I scan my harlequin (black and white spotted) Great Dane it comes up as 99% Dalmatian. He is DNA-tested 100% Great Dane." (ygdfyhgygvj, 2★, 2023-07-20, [Dogo breed identifier](https://apps.apple.com/us/app/id1477598875?see-all=reviews)). "One of them said 69.6 hound and 55.6 Dalmatian." (dobrelife19, 2★, 2021-11-12) and "It told me the he was 97% ‘white dog’." (my user name spot219, 2★, 2022-07-12), both [Dog ID](https://apps.apple.com/us/app/id1235741773?see-all=reviews).
- **Colour treated as breed, non-pets accepted.** "it identified my cat by her coloring as if it were a breed" (guybrarian027, 1★, 2026-05-17, [Cat Scanner](https://apps.apple.com/us/app/id1447491786?see-all=reviews)). A Play reviewer reports that the app classified their spouse as a domestic shorthair ([Cat Scanner on Play](https://play.google.com/store/apps/details?id=com.siwalusoftware.catscanner&hl=en_US&gl=US)).
- **No way to correct.** "You all need to allow clients to correct these issues on your app to Make it better." (Mikiemonday8, 1★, 2024-12-24, [Dog Scan](https://apps.apple.com/us/app/id1552382561?see-all=reviews)).
- **Ads and paywalls around a novelty.** "Has ads that completely highjack your screen." (Alex G, 1★, 2026-11-08, [Dog Scanner on Play](https://play.google.com/store/apps/details?id=com.siwalusoftware.dogscanner&hl=en_US&gl=US)).
- **Breed stereotypes in the content.** One reviewer objects to how the app's breed text describes pit bulls as aggressive (cheyandmike, 1★, 2023-01-17, [Dog Scanner](https://apps.apple.com/us/app/id1447489158?see-all=reviews)).
- **The built-in alternative is noticed.** A 3★ review is titled "Helpful but not necessary if you have an iPhone" (Nji6, 2025-06-11, [Dog Scanner](https://apps.apple.com/us/app/id1447489158?see-all=reviews)).

Why honest uncertainty is warranted: in a peer-reviewed study of 919 shelter dogs at two US shelters, DNA testing identified only 4.9% as purebred; shelter staff "was able to successfully match at least one breed in the genetic heritage of 67.7% of dogs tested", but agreement "fell to 10.4% when asked to identify more than one breed" (Gunter, Barber & Wynne 2018, [PLOS ONE](https://journals.plos.org/plosone/article?id=10.1371/journal.pone.0202633)). **Inference:** photo classifiers trained on human-applied labels inherit this ceiling, and a mixed-breed percentage breakdown from a photo cannot be validated.

---

## 5. AI health assistants specifically

| App | What it does (per listing) | Pricing | Rating (count) | Last update | Source |
|---|---|---|---|---|---|
| Voyage: AI Vet for Dogs & Cats | Describe a symptom, show it on camera ("Live Check") or upload a record; uses saved health history; positions itself as "not a general chatbot with a pet costume on" | Solo $6.99/mo, $49.99/yr, $99.99 lifetime; Family $14.99/mo, $89.99/yr, $179.99 lifetime | 4.9 (27) | 2026-11-02 | [App Store](https://apps.apple.com/us/app/id6748588390) |
| VetGPT AI Pet Health Assistant | AI health chat for "64+ species" | IAP "VetGPT Premium" $2.99–$39.99 (annual $19.99 listed) | 4.8 (30) | 2026-11-16 | [App Store](https://apps.apple.com/us/app/id6757766151) |
| Dr.Tail: 24/7 AI Vet Care | "AI-powered insights, 24/7 support, and personalized plans" | No IAP listed | 4.8 (683) | 2026-06-23 | [App Store](https://apps.apple.com/us/app/id1591575192) |
| Sylvester: Cat Comfort Check (Sylvester.ai) | One photo of a cat's face gives a "comfort insight"; "Built on validated pain scales"; tracking over time; share with vet | "Purr" $7.99–9.99, "Roar" $47.99–59.99 | 4.1 (9) | 2026-12-03 | [App Store](https://apps.apple.com/us/app/id6753011324) |
| CatsMe (Carelogy) | Cat facial-expression AI from one photo | $2.99–$59.99 | 3.8 (8) | 2026-12-08 | [App Store](https://apps.apple.com/us/app/id6478842291) |
| Feline Grimace Scale | Free clinician-built tool for acute pain scoring in cats, "underwent rigorous scientific validation"; "Data Not Collected" | Free | 4.9 (17) | 2026-11-05 | [App Store](https://apps.apple.com/us/app/id1596750830) |
| Joii symptom checker | Free AI triage inside a vet-consult app | Free | (see 3.5) | | [joiipetcare.com](https://www.joiipetcare.com/) |
| Petcube, Petlibro, Fi, Tractive | AI features bolted onto hardware apps (AI health guidance, AI subscription tiers, AI activity detection, an AI support bot) | Bundled or paid tiers | (see 3.4) | | (see 3.4) |
| TTcare (AIFORPET) | Photo-based eye/skin checks. The owner-app page `id1614192528` returned no data from the US storefront on 2026-12-26; "TTcare Vet" shows 3.0 (2)†. Developer-reported accuracy of ">90%" / "95%" appears only in promotional pages (search summary only) | Subscription (search summary only) | **Not verified** | | [App Store link tried](https://apps.apple.com/us/app/id1614192528) |
| Tably (Sylvester.ai) | **Not found** in us App Store search; appears superseded by "Sylvester: Cat Comfort Check" (**Inference**) | | | | |

China-side AI assistants are in section 2.4.

Observations:
- Every stand-alone "AI vet" app found has under 700 App Store ratings, most under 50, and the ten embedded reviews are uniformly 5-star for the newest ones. **Inference:** the category is new and unproven; there is not yet a body of user complaints specific to it, so the complaints below are drawn from adjacent experiences (telehealth chat, hardware "AI" alerts, general chatbots).
- None of the listings read states which veterinary references an answer is based on, or shows per-answer citations. The nearest are Sylvester and Feline Grimace Scale (a named, validated pain scale) and 猫知岁 (data-source labels). **Inference:** cited references are an open differentiator.
- A vet working for a telehealth company tested ChatGPT on pet questions and reported that "ChatGPT hallucinated the cat was a Bengal and introduced false information about the breed being food-motivated", that "answers often appeared confident and complete, even though it was missing important information", and that one answer "moved too quickly into giving specific at-home instructions" ([Vetster, 2026-06-18](https://vetster.com/en/wellness/can-chat-gpt-be-trusted-for-pet-health)). Vetster sells vet visits, so it has a commercial interest in this conclusion.
- A 2024 review in *Veterinary Medicine and Science* and a 2023 opinion article in *Frontiers in Veterinary Science* flag misdiagnosis, inappropriate treatment and delayed professional care as chatbot risks (search summary only: [PubMed 38678576](https://pubmed.ncbi.nlm.nih.gov/38678576/), [Frontiers](https://www.frontiersin.org/articles/10.3389/fvets.2023.1245168/pdf)). **Not verified** beyond the summary.

---

## 6. End-of-life and memorial apps

| App | What it does | Pricing | Rating (count) | Last update | Source |
|---|---|---|---|---|---|
| Furever – Pet in Heaven | AI-generated daily photos, videos and "loving messages from your pet" set "beyond the rainbow bridge" | Weekly $4.99; monthly $9.99–29.99; yearly $69.99; "Party Pack", "Snack Pack" | 4.7 (2,927) | 2026-11-05 | [App Store](https://apps.apple.com/us/app/id6749529425) |
| Light a Paw: Pet Memorial | Free 3D memorial hall, candle lighting; claims 130,000 pets remembered | Gifts $1.99–2.99, candles/"Today's Light" $2.99–14.99, yearly $9.99, lifetime $39.99 | 4.9 (53) | 2026-12-25 | [App Store](https://apps.apple.com/us/app/id6832076794) |
| Pet Loss Journey | Grief journal and community | Weekly $2.99–4.99, monthly $7.99–9.99, yearly $19.99–29.99 | 4.5 (33) | 2025-11-06 | [App Store](https://apps.apple.com/us/app/id6744796493) |
| Rainbow AI: Pet Loss Reunion | AI images of the pet from uploaded photos | "Reunion Ticket" $5.99–16.99, "Memory Pass (Daily)" $14.99 | 4.0 (4) | 2026-08-18 | [App Store](https://apps.apple.com/us/app/id6756962352) |
| SoulBridge; Rainbow Bridge – Pet Heaven | Memorials | Not checked | 4.9 (52)†; 4.67 (9)† | 2026 | iTunes Search API (us) |
| 毛孩星球 (cn) | Online memorial garden, "灵魂小伙伴", flowers and candles | Coins ¥8–¥328 | no ratings | 2026-11-15 | [App Store](https://apps.apple.com/cn/app/id6833977996) |
| 哈基米纪念日 (cn) | Anniversary/countdown tool with pet avatar, not a memorial | Free | 4.8 (348) | 2026-11-20 | [App Store](https://apps.apple.com/cn/app/id6794186287) |
| 爪印花园, 安爪, 另颗星, 宠摆渡, 宠物殡葬, 宠物火化 (cn) | Memorial or funeral-booking apps | Not checked | 0–6 ratings each† | 2024–2026 | iTunes Search API (cn) |

What users say:
- "Seeing messages like "She's ready to see you" was incredibly emotional for me, and I found myself tearing up with hope." The review is titled "Emotionally Manipulative Marketing" and describes hitting a paywall at that moment (CoAussieMom, 1★, 2026-07-10, [Furever](https://apps.apple.com/us/app/id6749529425?see-all=reviews)).
- "it’s very upsetting that they can’t get it right" about the AI rendering the wrong-looking dog (Hunting deals, 3★, 2026-05-11, [Furever GB](https://apps.apple.com/gb/app/id6749529425?see-all=reviews)).
- "Everything is behind a paywall starting at $3/week." (AMR616, 2★, 2026-10-12, [Pet Loss Journey](https://apps.apple.com/us/app/id6744796493?see-all=reviews)).
- A clinic app is criticised for a "deceased pet’s profile being erased immediately after their passing, completely disrespectful" (CabotGal, 1★, 2026-09-18, [myVCA](https://apps.apple.com/us/app/id1172429469?see-all=reviews)).
- By contrast a long-term user values a tracker because "have all of my animals information in this app even for those who have passed away" (Post1421, 3★, 2021-10-02, [GreatPetCare](https://apps.apple.com/us/app/id934948619?see-all=reviews)).

Context:
- Decision-support for euthanasia timing exists as PDFs and web forms (Lap of Love quality-of-life scale, Pet Hospice Journal), not as a mainstream app; App Store searches for "pet quality of life scale", "pet hospice journal" and "euthanasia pet decision" returned no dedicated app (iTunes Search API, us, 2026-12-26; web existence per search summary only: [Lap of Love PDF](https://www.lapoflove.com/how-will-i-know-it-is-time/Lap-of-Love-Quality-of-Life-Scale-2024.pdf), [pethospicejournal.com](https://pethospicejournal.com/About)).
- China: 新华社 reported on 2025-06-12 that "每年有数百万只宠物死亡" and that the pet funeral industry "存在无证经营、虚假宣传、收费混乱等情况" ([新华网](https://www.news.cn/politics/20250612/9c509c65a8424e318ba83af4c05074a9/c.html)). A cn search for "宠物 生命质量 评估" and "宠物 临终 告别" returned nothing.

---

## 7. Complaint themes, ranked

Ranking is by how many distinct apps and stores showed the complaint in what I read, and how severe the consequence was. It is a qualitative ranking from a sample of roughly 80 product pages, not a count over all reviews.

### 1. Subscription traps, paywalls after onboarding, price creep (most frequent, most angry)

Seen in: Woofz, PawChamp, Dogo, Puppr, Traini, 安心养宠, 尾巴纪元, 逗宠, Furever, Pet Loss Journey, 11pets, 宠日常, 好好养宠物, Sylvester, PetPace, Tractive, Dutch, Pawp.

- "Buyer beware - you will be auto-enrolled into a $40 per month subscription service without notice." (the_sean_curran, 1★, 2025-07-03, [Woofz](https://apps.apple.com/us/app/id1532020050?see-all=reviews)). Twelve of the 20 reviews embedded across the us and gb pages were 1–2 stars on 2026-12-26, against a 4.6 average.
- "click "Turn off auto renewal", it will give you the option to stay for 75% off!" (Chris, 3★, 2026-12-17, [Woofz on Play](https://play.google.com/store/apps/details?id=woofz.dog.training.app&hl=en_US&gl=US)).
- "Lures you in with a 19.99 fee. Then a month later the fees change to 49.99 a month." (Chelle Williams, 1★, 2026-12-09, [PawChamp on Play](https://play.google.com/store/apps/details?id=com.pawchamp.app&hl=en_US&gl=US)).
- "I strongly dislike how much they push the subscription to the point where some may not realize it's optional." (Alexandria Campbell, 3★, 2026-12-15, [Dogo on Play](https://play.google.com/store/apps/details?id=app.dogo.com.dogo_android&hl=en_US&gl=US)).
- "家长发现一周扣款48" (取名字头大头大很头大, 1★, 2026-08-01, [安心养宠](https://apps.apple.com/cn/app/id6776477513?see-all=reviews)); nine of the ten embedded reviews were 1-star, and the four I read in full were all about unexpected charges.
- "不充值就没法体验" (海盗神风3, 2★, 2026-06-19) and "里面一节课 或者一个动作约等于10元" (Xp不会劈叉, 1★, 2026-06-28), both [尾巴纪元](https://apps.apple.com/cn/app/id6736853802?see-all=reviews).
- "只能添加一只宠物的资料，只多加一只的话需要充会员" (Dielakat, 1★, 2023-10-15, [宠日常](https://apps.apple.com/cn/app/id1569949561?see-all=reviews)). "开始收费了 之前最爱的软件 现在添加多个宠物还得收费" (zzzzy6699, 1★, 2024-06-13, [好好养宠物](https://apps.apple.com/cn/app/id1627407246?see-all=reviews)).
- "locking me out of literally years worth of info isn't cool" (Tory Travis, 1★, 2026-01-06, [11pets on Play](https://play.google.com/store/apps/details?id=com.m11pets.elevenpets&hl=en_US&gl=US)).
- "You have to pay two years subscription in advance! Wasn't made clear until collar was bought." (Stephanie Martin, 2026-12-24, [Tractive on Trustpilot](https://www.trustpilot.com/review/tractive.com?stars=1)).
- "I bought the 1 year subscription but couldn’t login after creating my account." (Ladida5, 1★, 2025-12-22, [Sylvester](https://apps.apple.com/us/app/id6753011324?see-all=reviews)).
- China legal backdrop: a 黑猫投诉 explainer says the 《消费者权益保护法实施条例》 and 《网络交易监督管理办法》 require auto-renewal to be shown with "显著提示", and lists the four common complaint patterns: default-ticked renewal, low first-period price, no reminder before charging, and hard-to-find cancellation ([黑猫投诉](https://tousu.sina.com.cn/articles/view/406828), search extract).

### 2. Reminders that are unreliable, noisy, wrong, or cannot be completed

Seen in: GreatPetCare, myVCA, PetDesk, 11pets, DogNote, Digitail, Petlibro, Whisker, 好好养宠物, 宠日常, Pawp.

- "Reminders haven't worked for the last few months. When they do work, there's no option to "mark as done", it just assumes you did the task and changes to the next occurrence." (ImperialIris, 3★, 2019-12-19, [GreatPetCare](https://apps.apple.com/us/app/id934948619?see-all=reviews)).
- "Eight notifications to administer my dogs heartworm preventative in under 5 seconds." (NikkieLynn, 1★, 2020-10-06, [myVCA](https://apps.apple.com/us/app/id1172429469?see-all=reviews)).
- "It’s telling me my dog should have had certain immunizations on dates that were before he was even born" (Barbmac528, 1★, 2026-07-22, [PetDesk](https://apps.apple.com/us/app/id631377773?see-all=reviews)).
- "reminders that didn't clear after the appointments for them, and they kept reminding me over and over again" (Shannan Muire, 4★, 2025-03-19, [PetDesk on Play](https://play.google.com/store/apps/details?id=com.locai.petpartner&hl=en_US&gl=US)).
- "我设置两周提醒一次，结果前天才喂了今天看又只剩四天了" (忧郁的蛋炒饭123, 1★, 2023-08-01, [好好养宠物](https://apps.apple.com/cn/app/id1627407246?see-all=reviews)).
- "直接买了88终身会员，但是我最需要的提醒事项一直不提醒" (七个wendy, 1★, 2024-03-19, [宠日常](https://apps.apple.com/cn/app/id1569949561?see-all=reviews)).
- "I haven't received a single notification since!" (Shannon Little, 1★, 2026-02-13, [Petlibro on Play](https://play.google.com/store/apps/details?id=com.designlibro.petlibro&hl=en_US&gl=US)).
- Over-nagging without reasons: "Like I’m not here for a life coach informing how to be a pet owner." (Nobody1464, 3★, 2024-09-30, [Pawp](https://apps.apple.com/us/app/id1594794194?see-all=reviews)).
- Under-nagging where it matters: "I don’t understand why “turn on repeat full-drawer notifications “ isn’t a feature." (Alita42, 3★, 2024-03-19, [Whisker](https://apps.apple.com/us/app/id1475805212?see-all=reviews)).

### 3. Data loss, lock-in, no export, and updates that break what worked

Seen in: 11pets, DogLog, Fi, PetNote Plus, 好好养宠物, 宠日常, Petivity, PetPace, Sure Petcare.

- "Sadly I’ll likely still lose years worth of history." (Sarah ROSENCRANS, 1★, 2023-10-26) and "I was essentially locked out of adding my data as well as retrieving my data" (SilvaBlue98, 1★, 2023-10-10), both [11pets](https://apps.apple.com/us/app/id1232470530?see-all=reviews). The same reviewer mourns the loss of one-off reports for a sitter or vet in place of open-ended "invite" sharing.
- "One simple thing you cannot do with the free version is download the data." The reviewer adds that the app does not store data locally (MrPastryCA, 3★, 2022-03-14, [DogLog](https://apps.apple.com/us/app/id1229529595?see-all=reviews)).
- "if you pause the membership, they don't let us access the past data of our pet" (Prateek Tayal, 1★, 2026-12-16, [Fi on Play](https://play.google.com/store/apps/details?id=com.barkinglabs.fi&hl=en_US&gl=US)).
- "花了一下午整理了两年多的收支，第二天一看都没了" (输入啥昵称好呀呀, 2★, 2026-08-03, [好好养宠物](https://apps.apple.com/cn/app/id1627407246?see-all=reviews)).
- "Why would the app allow me to upload documents connected to a visit but then not allow me to view them." (Charlie Ziese, 1★, 2025-02-15, [PetnotePlus on Play](https://play.google.com/store/apps/details?id=com.lancerdog.petnote_plus&hl=en_US&gl=US)).
- Whole-platform loss: Whistle devices and app reportedly stopped working on 2025-08-31 (section 3.4).

### 4. Breed identification that is inconsistent and falsely precise

Quotes and sources are in section 4. This is the dominant complaint for every breed app read, and it appears even where the star average is 4.5 or higher.

### 5. Hardware and cloud dependence: when the app fails, the animal is affected

Seen in: 小佩 PETKIT, 霍曼, 滴宠生活, CATLINK, DOGNESS, Sure Petcare, Petcube, Whisker, PetPace, Maven, Tractive, Whistle.

- "家里没人在家 你要猫猫自己放粮吃吗" (咘咘真可爱, 1★, 2023-09-01, [霍曼宠物](https://apps.apple.com/cn/app/id1587112465?see-all=reviews)).
- "如果我只能手动出粮的话，为什么不用个破碗手动喂呢！" (我服6, 1★, 2024-01-16, [滴宠生活](https://apps.apple.com/cn/app/id1572382771?see-all=reviews)).
- "升级期间既没法更改出粮计划，也不在规定时间出粮" (邋布邋多, 1★, 2019-04-06, [小佩宠物](https://apps.apple.com/cn/app/id850263595?see-all=reviews)).
- "你们在产品设计初始有没有考虑过断网或者设备故障的应急方案？" (complaint 17371353193, 2024-02-03, [黑猫投诉](https://tousu.sina.com.cn/complaint/view/17371353193), search extract). Several 黑猫 complaints from 2024–2025 describe PETKIT feeders showing "系统故障" in the app shortly after warranty while manual dispensing still works ([17374274671](https://tousu.sina.com.cn/complaint/view/17374274671), [17379908621](https://tousu.sina.com.cn/complaint/view/17379908621), search extracts). These are complainants' allegations; the company's replies are hidden on the page.
- "建议别买小佩了，甚至建议都别买国内这种需要连他们服务器才能用 App 的。" (elfive, 2024-12-25, [V2EX](https://v2ex.com/t/1099975)), in a thread about a region lock on a litter box.
- "They require an ongoing subscription for certain features, but don’t tell you all those features are broken anyway." (Matsie, 3★, 2026-08-20, [Whisker](https://apps.apple.com/us/app/id1475805212?see-all=reviews)).
- "after about a year, it just stopped working" (Anyversionofme, 1★, 2026-12-13, [PetPace Health](https://apps.apple.com/us/app/id1639544096?see-all=reviews)).

### 6. Forced accounts and login failures

Seen in: 霍曼, 有宠, 它来啦, 滴宠生活, DogCat, Petivity, Petlibro, Traini, Banfield, PetDesk, GreatPetCare.

- "用不了，接收不到验证码" (宋小冷, 1★, 2025-05-21, [有宠](https://apps.apple.com/cn/app/id6462866433?see-all=reviews)). Five of the eight embedded reviews are about verification codes or login failing.
- "等半天试几次完全收不到验证码 还必须注册 什么毛病" (wjskagsianzgwuzn, 1★, 2023-01-19, [霍曼宠物](https://apps.apple.com/cn/app/id1587112465?see-all=reviews)).
- "居然不能注销也不能换手机号真的离谱" (。兔兔呜呜呜呜, 1★, 2023-03-27, [它来啦](https://apps.apple.com/cn/app/id1593830107?see-all=reviews)).
- "Because the app only allows Apple or Google SSO (no standard email/password option), family members are forced to share their core Google or Apple credentials just to view the data." (CscottNick, 3★, 2026-06-27, [Petivity](https://apps.apple.com/us/app/id1500596230?see-all=reviews)).
- "I used private relay to not send my private email address to them when I signed in, but then they want me to verify my email address." (iPhone Chief, 1★, 2026-06-01, [Petlibro](https://apps.apple.com/us/app/id1586120661?see-all=reviews)).
- Registration blocked by an email code that never arrives, with features "locked until the user is registered" (Steven Paterson, 1★, 2026-12-06, [DogCat on Play](https://play.google.com/store/apps/details?id=dogcat.app.android&hl=en_US&gl=US)).

### 7. Health advice that is generic, over-cautious, over-confident or AI-padded

Seen in: Pawp, 它来啦, PawChamp, 安心养宠, Tractive, Furever; plus the Vetster test in section 5.

- "the advise was straight off google" (myphonrifonesux, 1★, 2023-06-27, [Pawp](https://apps.apple.com/us/app/id1594794194?see-all=reviews)).
- "just to be met with an automatic "your pet needs to be seen by an in-person vet."" (Crystal, 1★, 2026-11-20) and "suggesting something simple like giving him rice(which is what I did) vs saying he needed an emergency vet is pretty ridiculous" (Samantha Mccullen, 2★, 2026-11-14), both [Pawp on Play](https://play.google.com/store/apps/details?id=com.pawp.android&hl=en_US&gl=US).
- "钱交了，问问题一个小时一回，回了两三句就不理人了" (空圣人, 1★, 2023-11-08, [它来啦](https://apps.apple.com/cn/app/id1593830107?see-all=reviews)).
- "clearly just a collection of AI-generated “lessons” and a deceptive subscription" (ejonrc, 1★, 2025-09-14, [PawChamp](https://apps.apple.com/us/app/id6736829352?see-all=reviews)).
- "还没有豆包懂得多" (😀个v个, 1★, 2026-08-19, [安心养宠](https://apps.apple.com/cn/app/id6776477513?see-all=reviews)): users benchmark paid pet AI against free general chatbots.
- "The AI bot gave me a last location accurate to 4m. This 100% was not true." (Catherine McCabe-Raitt, 2026-12-15, [Tractive on Trustpilot](https://www.trustpilot.com/review/tractive.com?stars=1)).
- **Inference:** owners punish both failure modes: advice that always escalates to "see a vet" feels worthless, and advice that sounds confident but is wrong destroys trust. Triage with stated reasons and stated limits is the gap.

### 8. Privacy over-reach

- "The app won’t even open unless you allow personal location sharing at all times." (Livinglikeaswan, 1★, 2026-08-16, [Fi GB](https://apps.apple.com/gb/app/id1438036784?see-all=reviews)).
- "要允许访问所有照片才能上传原图？" (游戏避雷专家, 1★, 2022-02-26, [宠物王国](https://apps.apple.com/cn/app/id1487995925?see-all=reviews)).
- "you're forced to cough up details on your pets that have NOTHING to do with the features" (Shannon Little, 1★, 2026-02-13, [Petlibro on Play](https://play.google.com/store/apps/details?id=com.designlibro.petlibro&hl=en_US&gl=US)).
- Privacy labels: "Data Used to Track You" is declared by 11pets, GreatPetCare, DogCat, Dogo, Woofz, Dog Scanner, Cat Scanner, Chewy, Petco, Rover, Pawp, Airvet, Vetster, Sylvester and Furever (each app's App Store page linked above). Apps declaring "Data Not Collected" / "未收集数据" include Feline Grimace Scale, 肥崽 and 爪搭搭.

### 9. Multi-pet and family sharing missing or paywalled

- Multi-pet behind membership: 宠日常 and 好好养宠物 (theme 1 quotes).
- "Good hardware, but needs Multi-User/Family Sharing ASAP" (review title, CscottNick, 3★, 2026-06-27, [Petivity](https://apps.apple.com/us/app/id1500596230?see-all=reviews)).
- Multi-cat attribution errors: "I have three cats. I need to track their usage but I cannot." (Nicole Robinson, 1★, 2025-06-13, [Whisker on Play](https://play.google.com/store/apps/details?id=com.whisker.android&hl=en_US&gl=US)).
- Tractive lists family sharing as a Premium-plan feature ([plans](https://tractive.com/en-us/plans)).

### 10. Records controlled by the clinic, not the owner

- "Too much of the app is in the vet’s control." The reviewer cannot rename the pet, add outside prescriptions or dismiss "out of date" items (SabineH43275829271629426528, 2★, 2020-10-07, [Banfield](https://apps.apple.com/us/app/id799061555?see-all=reviews)).
- "There’s no way for me to update his weight." (Barbmac528, 1★, 2026-07-22, [PetDesk](https://apps.apple.com/us/app/id631377773?see-all=reviews)).
- "I can not add what vaccines my dog/cat got. I have to request the records from the vet." and generic drug names such as gabapentin cannot be entered (Nytetears, 3★, 2019-04-10, [GreatPetCare](https://apps.apple.com/us/app/id934948619?see-all=reviews)).

### 11. Ads, commerce pressure and gamified upsell

- Full-screen ads in breed scanners (section 4). "A delay after the 5 seconds reveals a pop-up ad! I’m paying a lot for this service" (TCtronic, 3★, 2026-01-02, [PetPace Health](https://apps.apple.com/us/app/id1639544096?see-all=reviews)).
- 京东健康's embedded reviews are dominated by complaints about a weight-loss reward campaign with escalating daily tasks ([App Store](https://apps.apple.com/cn/app/id1498018017?see-all=reviews)). **Inference:** a warning about attaching health features to growth campaigns.
- Record apps bundling malls and communities: 铲屎官的日常, 宠物王国, 撸宠 (section 2).

### 12. Abandonment and poor localisation

- Not updated for over a year: Dog ID (2021-11), 铲屎官的日常 (2020-10), 有宠 (2023-12), 撸宠 (2024-01), 宠日常 (2024-08), 它来啦 (2025-01), E宠 (2025-08), Pet Loss Journey (2025-11) (App Store pages linked above).
- "UI is broken, no fix in 7 months" (review title, NightingaleFlorence, 1★, 2026-04-29, [DogLog](https://apps.apple.com/us/app/id1229529595?see-all=reviews)).
- "The English isn’t localized so it’s hard to understand." (Jiruko17, 2★, 2022-01-23, [PETKIT](https://apps.apple.com/us/app/id994053492?see-all=reviews)).
- Most Western trackers are English-only (11pets, GreatPetCare, DogLog, Pup to Date); DogCat is the exception with English +36 (section 3.1).

### 13. Insensitive handling of death and grief

Quotes in section 6: profile erased at death (myVCA); grief monetised by weekly subscriptions and paywalls at the emotional peak (Furever, Pet Loss Journey).

---

## 8. Capability-by-app matrix

Columns map to the five planned capabilities. Cells reflect what the store listing or reviews I read show: **●** present, **◐** partial or adjacent, **○** not seen, **?** not verified. "Explained reminders" means reminders that state why they appear. This table is my reading of listings, so every cell is in effect an **Inference** from the linked product pages in sections 2–6.

| App | 1 Breed ID from photo | 2 Health tracking over time | 3 Assessment vs cited references | 4a Snack/feeding schedule | 4b Medical schedule (meds, vaccines, deworming) | 5 Explained care reminders | Lifecycle beyond adult |
|---|---|---|---|---|---|---|---|
| 小佩宠物 PETKIT | ○ | ● device data only | ○ | ● feeder schedule (hardware) | ○ | ○ | ○ |
| 霍曼 / CATLINK / 滴宠生活 | ○ | ◐ device data | ◐ abnormal-toilet alerts | ● feeder (hardware) | ◐ (滴宠: vaccine/deworming reminders) | ○ | ○ |
| 波奇宠物 / E宠 | ○ | ○ | ◐ E宠 疾病自查, vet Q&A | ○ | ○ | ○ | ○ |
| 好好养宠物 | ○ | ● weight, medical record | ○ | ◐ feeding reminders | ● | ○ | ○ |
| 宠日常 | ○ | ● | ○ | ◐ feeding log/reminders | ● | ○ | ○ |
| 肥崽 | ○ | ● weight, notes | ○ | ○ | ◐ countdowns | ○ | ◐ "一生" framing only |
| 宠智灵 | ● | ● health file | ◐ AI问诊, sources not shown | ○ | ? | ○ | ○ |
| 小闻养宠助手 | ● | ○ | ◐ AI "初步诊断" | ○ | ○ | ○ | ○ |
| 爱宠医生 | ○ | ◐ | ◐ AI with disclaimer | ○ | ○ | ○ | ○ |
| 宠伴记 / 它的一生 | ○ | ● | ◐ AI over own records | ◐ feeding log | ● | ○ | ◐ whole-life framing |
| 猫知岁 | ○ | ● | ◐ reference data with source labels (food, drugs) | ◐ diet log | ● dosing log + reminders | ○ | ● chronic/senior cats |
| 京东健康宠物医院 | ○ | ◐ | ◐ human vets + AI pre-triage | ○ | ○ | ○ | ○ |
| 11pets | ○ | ● | ○ | ? | ● | ○ | ○ |
| PetDesk / Banfield / myVCA | ○ | ◐ clinic record | ○ | ○ | ● clinic-driven | ○ | ○ (myVCA removes deceased pets) |
| GreatPetCare | ○ | ● | ◐ vet-reviewed articles | ◐ feeding instructions | ● | ○ | ◐ keeps deceased pets' records |
| DogLog / DogNote / Pup to Date | ○ | ● logs | ○ | ◐ food log | ◐ | ○ | ◐ puppy |
| DogCat | ○ | ● | ○ | ? | ● | ○ | ○ |
| Dogo / Woofz / Puppr / PawChamp | ◐ Dogo separate app | ◐ potty/food log (Dogo) | ○ | ○ | ○ | ○ | ● puppy |
| Tractive / Fi / PetPace / Maven | ○ | ● sensor | ◐ sensor alerts | ○ | ○ | ○ | ○ |
| Pawp / Dutch / Vetster / Airvet / Joii | ○ | ◐ | ◐ human vets; Joii AI triage | ○ | ○ | ◐ Pawp check-ins, unexplained | ○ |
| Chewy / Petco | ○ | ◐ pet profile | ◐ vet chat | ○ | ◐ pharmacy refills | ○ | ○ |
| Dog Scanner / Cat Scanner / Dog ID / Dog Scan | ● with percentages | ○ | ○ | ○ | ○ | ○ | ○ |
| Apple Visual Look Up | ◐ dogs named; no confidence shown | ○ | ○ | ○ | ○ | ○ | ○ |
| Sylvester / CatsMe / Feline Grimace Scale | ○ | ◐ pain score history | ◐ validated pain scale, cats only | ○ | ○ | ○ | ◐ useful in senior/illness |
| Voyage / VetGPT / Dr.Tail | ○ | ◐ saved history | ◐ AI guidance, sources not shown | ○ | ? | ○ | ○ |
| Furever / Light a Paw / 毛孩星球 | ○ | ○ | ○ | ○ | ○ | ○ | ● memorial only |

No row has ● in more than three of the first six columns, and no row has ● under "explained reminders".

---

## 9. Gap analysis

### Unmet needs (all are inferences from the evidence above)

1. **One continuous record from before arrival to after death.** Lifecycle ends are served by unrelated apps, and nobody links the life record to remembrance. myVCA's erased profiles and the GreatPetCare user who treasures records of pets "who have passed away" show both the failure and the demand.
2. **Honest breed identification.** Show ranked candidates with calibrated confidence, say "mixed or uncertain" plainly, never show percentages that imply genetic ancestry, stay consistent across photos of the same pet, separate coat colour/pattern from breed, accept user correction, and point to DNA testing when the answer matters. Every stand-alone scanner fails at least two of these in the reviews read.
3. **Health guidance with visible sources and visible limits.** No listing shows per-answer citations. Users reject both "always see a vet" and confident-but-wrong answers. A triage answer that states the reference, the reasoning, what would change the advice, and when to stop reading and go to a clinic is not on offer.
4. **Reminders that explain themselves and can be acted on.** No app found explains why a reminder exists. The complaints are concrete: no "mark as done", no history, wrong interval arithmetic, duplicates, reminders before the pet was born or before a start date, nagging without reason, and no escalation for the few alerts that matter.
5. **Snacks as their own schedule.** Feeding logs and feeder schedules exist; a snack plan distinct from meals and from medication was not seen in any listing.
6. **Owner-controlled data.** Local-first storage or reliable sync, free export, one-off report generation for a vet or sitter, access to history regardless of subscription status, and survival of redesigns. 11pets, DogLog and Fi show what happens otherwise.
7. **Works without an account, and never depends on SMS codes.** The cn store shows SMS-code failure as a top reason for 1-star reviews; Apple guideline 5.1.1(v) points the same way.
8. **Senior and chronic-care support.** Only 猫知岁 and a few zero-rating indie apps address it. Quality-of-life scoring lives in PDFs.
9. **A serious Chinese-language record app.** The cn category is small, partly abandoned and paywalls multi-pet; the large players are selling hardware or goods.

### Complaints a new app could credibly solve

- Subscription distrust: a usable free tier including multi-pet; price shown before onboarding questions; no weekly plans; cancellation and data access independent of payment.
- Reminder reliability: local notifications that do not depend on being logged in, with done/skip/snooze, history, and a stated reason on each.
- Data safety: export and iCloud-based backup from day one.
- Breed honesty and AI honesty: as in items 2 and 3 above.
- Respectful end-of-life handling: archive rather than delete, with no upsell at that moment.

### Complaints it cannot credibly solve alone

- Hardware reliability and connectivity (needs devices).
- Telehealth capacity, prescribing and licensing limits (needs vets and state/country rules; see Chewy's state list).
- Clinic record access (needs integrations such as PetDesk or Digitail have with practices).

### Table stakes (features users already assume)

Multiple pets; shared household access; weight chart; vaccine, deworming and medication records with repeat reminders; photo timeline; document or lab-report attachment that can be viewed in-app; expense log (common in cn apps); widgets or Watch quick-log (Pup to Date, 宠伴记); dark mode; in-app account deletion; a visible "not a substitute for a veterinarian" statement; fast, stable launch. For China: full Simplified Chinese, lunar-calendar-aware dates are offered by some (哈基米纪念日), and Sign in with Apple or no login at all in place of SMS codes.

---

## 10. App Store policy notes

### Apple App Review Guidelines (text read at [developer.apple.com/app-store/review/guidelines](https://developer.apple.com/app-store/review/guidelines/), 2026-12-26)

- **1.4.1 Medical apps**: "Medical apps that could provide inaccurate data or information, or that could be used for diagnosing or treating patients may be reviewed with greater scrutiny." "Apps must clearly disclose data and methodology to support accuracy claims relating to health measurements, and if the level of accuracy or methodology cannot be validated, we will reject your app." "Apps should remind users to check with a doctor in addition to using the app and before making medical decisions." **Inference:** the wording is about human patients, but a pet-health app that makes accuracy claims (breed confidence, pain detection, symptom triage) should expect the same scrutiny, should disclose methodology and sources, and should carry a "check with your veterinarian" reminder. Note that DogCat is listed in the Medical category.
- **5.1.2(i) Data use and sharing, including third-party AI**: "You must clearly disclose where personal data will be shared with third parties, including with third-party AI, and obtain explicit permission before doing so." The same paragraph says an app "may not require users to enable system functionalities (such as push notifications, location services, tracking) in order to access functionality". **Inference:** sending photos, pet records or chat text to a hosted model needs an explicit, specific consent step; and reminders must not be a precondition for using the app. Fi's forced always-on location is the kind of behaviour reviewers complain about.
- **5.1.1 Data collection and storage**: (i) privacy policy link in metadata and in-app, naming third parties and retention/deletion; (ii) consent and an easy way to withdraw it; (iii) "use the out-of-process picker or a share sheet rather than requesting full access to protected resources like Photos"; (v) "If your app doesn't include significant account-based features, let people use it without a login. If your app supports account creation, you must also offer account deletion within the app."; (ix) apps in "highly regulated fields (such as … healthcare …)" "should be submitted by a legal entity that provides the services, and not by an individual developer". **Inference:** whether veterinary guidance counts as "healthcare" under (ix) is not stated; submitting as a company avoids the question.
- **5.1.3 Health and Health Research**: restricts use of health data for advertising and forbids storing "personal health information in iCloud". **Inference:** the section is written for human health data (HealthKit, clinical records); pet records are not obviously covered, but owner-identifying data stored alongside them is personal data under 5.1.1/5.1.2.
- **3.1.2 Subscriptions**: "Before asking a customer to subscribe, you should clearly describe what the user will get for the price."
- **4.8 Login Services**: offering a third-party login (for example WeChat Login) requires also offering a privacy-preserving equivalent, unless the app uses only its own account system.
- **1.2 User-generated content** names "AI content creation apps" among those needing moderation, reporting and blocking tools; relevant if the app has a community or generates memorial images.
- **5.6 Developer Code of Conduct**: apps must not "trick them into making unwanted purchases, force them to share unnecessary data, raise prices in a tricky manner"; **5.6.3** forbids manipulating reviews.
- I found no stand-alone guideline section on generative AI; the only AI-specific wording in the portion of the page read is in 5.1.2(i), 1.2 and 4.7 ("chatbots" as non-binary software).

### China mainland storefront

- **ICP filing number**: "China's Ministry of Industry and Information Technology (MIIT) requires that some apps possess a valid Internet Content Provider (ICP) Filing Number"; once verified it is shown on the product page ([App Store Connect Help: App information](https://developer.apple.com/help/app-store-connect/reference/app-information/)). The underlying rule is MIIT notice 工信部信管〔2023〕105号 (issued 2023-07-21): "未履行备案手续的，不得从事APP互联网信息服务", and distribution platforms "不得为未履行备案手续的APP提供网络接入、分发、预置等服务" ([MIIT](https://www.miit.gov.cn/zwgk/zcwj/wjfb/tz/art/2023/art_920db564162e4312916a01bed6540ad8.html)). Third-party guides say the filing in practice needs a mainland entity and mainland hosting ([PTKD](https://ptkd.com/journal/app-store-connect-icp-filing-china), search extract); **not verified** against a primary source.
- **AI-generated content declaration and Security Assessment (new in App Store Connect)**: "All apps available on the App Store in China mainland must complete these compliance declarations" and "By January 31, 2027, all existing apps in China mainland must have completed and verified compliance declarations to remain available on the App Store." If an app offers "AI chatbots, image or video generation, or voice and face alteration", the developer must "provide approved Large Language Model (LLM) or algorithm(Algo) filing information"; if the AI is "powered by someone else's technology", an authorization or usage agreement naming the filed model, the provider and the authorizing entity as listed in the CAC registry is required. Features such as "distributing AI-generated or Synthetic content" require proof of a completed Security Assessment. If declarations fail verification the app "will remain unavailable on the App Store in China mainland" while releasing elsewhere ([View China mainland compliance information](https://developer.apple.com/help/app-store-connect/manage-compliance-information/view-china-mainland-compliance-information)). A compliance vendor dates the App Compliance page to November 2026 ([21YunBox](https://www.21cloudbox.com/security-assessment-for-app-publishers.html), search extract). **Inference:** an AI pet assistant on the cn storefront must run on a model with a CAC filing (its own or a licensed domestic one) and document that; a foreign-hosted model without a filing would block cn availability.
- **生成式人工智能服务管理暂行办法** (effective 2023-08-15): applies to generative AI services offered to the public in China; providers must take measures to "提高生成内容的准确性和可靠性" (第四条), bear "网络信息内容生产者责任" (第九条), and where the service has "舆论属性或者社会动员能力" carry out security assessment and algorithm filing (第十七条) ([CAC](https://www.cac.gov.cn/2023-07/13/c_1690898327029107.htm)).
- **人工智能生成合成内容标识办法** (effective 2025-09-01): explicit labels on generated text, audio, images and video (第四条), implicit labels in file metadata (第五条), and app distribution platforms "应当要求互联网应用程序服务提供者说明是否提供人工智能生成合成服务" and verify labelling materials (第七条) ([CAC](http://www.cac.gov.cn/2025-03/14/c_1743654684782215.htm)). **Inference:** AI-written health guidance and any AI-generated memorial imagery shown to cn users need visible "AI生成" labels.
- **Auto-renewal**: Chinese consumer rules require conspicuous notice of auto-renewal and advance notice before charging (section 7, theme 1 source).
- **Online veterinary advice**: I searched for a rule on internet-based animal diagnosis or remote prescribing by 执业兽医 and found none specific to it; results covered prescription format and practising-scope rules only (search summary only). **Not verified.** **Inference:** keep the product on the "guidance, not diagnosis, no prescribing" side.

---

## 11. Things not found or not verified

| Item | Status | What I tried |
|---|---|---|
| Reddit threads | **Not read.** | Search with `reddit.com` as an allowed domain was refused ("not accessible to our user agent"); a second search tool returned no Reddit results. No workaround attempted. |
| 小红书 posts | **Not read.** | Chinese-language searches returned only App Store pages. |
| 知乎 threads on record apps | **Not found.** | Search returned only App Store pages. |
| Full App Store review corpus | Only ~10–20 "most helpful" reviews per app per storefront were readable from the product pages; Apple's review RSS feed returned no entries. | Fetched `apps.apple.com/<cc>/app/id<ID>` and `?see-all=reviews`. |
| iOS download numbers | **Not found.** Apple does not publish them. Play download bands are quoted where read. | |
| Trustpilot for PawChamp | **Not found** (HTTP 404 at `trustpilot.com/review/pawchamp.com`). | |
| Picture Pet, Tably, Petriage, MyPet Reminders, Pawtrack, Pet Parents (as named in the brief) | **Not found** in us App Store search. "Pet Parents: Easy Pet Records" exists with 4.26 (19)†, last updated 2023-02-21†. | iTunes Search API. |
| TTcare owner app | Page returned no data from the us storefront; accuracy claims unverified. | Fetched `apps.apple.com/us/app/id1614192528`. |
| 铃铛宠物 current availability; main "阿闻宠物" app | **Not verified.** | cn search by name. |
| 美团 pet AI / pet consultation | **Not verified**; no report found. | One search. |
| WeChat / Alipay mini-program details (names, ratings, accuracy) | **Not verified**; mini-programs are not readable from the open web. | Searches. |
| Whistle shutdown | Consistent across five third-party sites; no first-party Tractive or Mars page read. | Search extracts. |
| Fi and Pawp current official prices | **Not verified.** | pawp.com home page shows no price; Fi figures seen only in a search summary. |
| Sylvester.ai / SRUC December 2026 validation study; TTcare 90–95% claims; 宠智灵 accuracy figures; AVMA and AAVSB AI positions; Lap of Love tools; Google Lens behaviour | Seen in search summaries only. | Pages not opened. |
| 36Kr article on AI litter boxes | **Not read** (anti-bot interstitial). | One fetch. |
| Whether any app explains why a reminder appears | Not seen in any listing or review read; absence in listings is not proof of absence in the product. | |
| Two Sina "实测" consultation round-ups | Read as extracts; one is labelled AI-generated. Prices and response times there are low-confidence. | |

Disagreements between sources worth noting:
- Store averages diverge sharply by platform: Petlibro iOS 4.4 vs Play 1.9; 11pets iOS 3.3 vs Play 2.2; Woofz iOS 4.6 vs Play 4.0; PETKIT iOS 4.6 vs Play 3.6 (links in sections 2–3).
- Woofz on Trustpilot: 4/5 under woofz.com but 2.3/5 under woofz.academy (section 3.3).
- Dog Scan: 4.5 average but 11 of 13 embedded text reviews at 1–2 stars (section 4).
- Shelter breed-label accuracy is quoted as 57% (primary breed, per NCRC summary of the San Diego data; search summary only) and 67.7% (at least one breed, PLOS ONE abstract, read); these are different metrics from the same study.

---

## 12. Source list

### Apple and regulators
- App Review Guidelines: https://developer.apple.com/app-store/review/guidelines/
- App Store Connect Help, App information (China mainland): https://developer.apple.com/help/app-store-connect/reference/app-information/
- App Store Connect Help, View China mainland compliance information: https://developer.apple.com/help/app-store-connect/manage-compliance-information/view-china-mainland-compliance-information
- Apple Support, Visual Look Up: https://support.apple.com/en-us/104962
- MIIT 工信部信管〔2023〕105号: https://www.miit.gov.cn/zwgk/zcwj/wjfb/tz/art/2023/art_920db564162e4312916a01bed6540ad8.html
- CAC 生成式人工智能服务管理暂行办法: https://www.cac.gov.cn/2023-07/13/c_1690898327029107.htm
- CAC 人工智能生成合成内容标识办法: http://www.cac.gov.cn/2025-03/14/c_1743654684782215.htm
- iTunes Search API (used for discovery and † figures): https://itunes.apple.com/search?term=pet&country=cn&entity=software

### App Store product pages read (cn)
- 小佩宠物 https://apps.apple.com/cn/app/id850263595
- 霍曼宠物 https://apps.apple.com/cn/app/id1587112465
- CATLINK https://apps.apple.com/cn/app/id1407845134
- 滴宠生活 https://apps.apple.com/cn/app/id1572382771
- DOGNESS https://apps.apple.com/cn/app/id1423516347
- 波奇宠物 https://apps.apple.com/cn/app/id1398653068
- E宠 https://apps.apple.com/cn/app/id743561019
- 宠物家 https://apps.apple.com/cn/app/id1448654604
- 撸宠 https://apps.apple.com/cn/app/id1537551402
- 宠胖胖 https://apps.apple.com/cn/app/id1501134228
- 京东健康 https://apps.apple.com/cn/app/id1498018017
- 好好养宠物 https://apps.apple.com/cn/app/id1627407246
- 宠日常 https://apps.apple.com/cn/app/id1569949561
- 肥崽 https://apps.apple.com/cn/app/id6456483691
- 宠物王国 https://apps.apple.com/cn/app/id1487995925
- 铲屎官的日常 https://apps.apple.com/cn/app/id1478066726
- 有宠 https://apps.apple.com/cn/app/id6462866433
- 阿沃Avopet https://apps.apple.com/cn/app/id6761039436
- 爪搭搭 https://apps.apple.com/cn/app/id6753718891
- 木一凹 https://apps.apple.com/cn/app/id6740554558
- 宠智灵 https://apps.apple.com/cn/app/id6736894659
- 小闻养宠助手 https://apps.apple.com/cn/app/id6755515090
- 好兽医AI助手 https://apps.apple.com/cn/app/id6755174242
- 爱宠医生 https://apps.apple.com/cn/app/id1021849951
- 人人宠 https://apps.apple.com/cn/app/id1079377993
- 它来啦 https://apps.apple.com/cn/app/id1593830107
- 宠医客 (vet education; read, not discussed) https://apps.apple.com/cn/app/id1042576674
- 宠伴记 https://apps.apple.com/cn/app/id6799696225
- 它的一生 https://apps.apple.com/cn/app/id6761587580
- 猫知岁 https://apps.apple.com/cn/app/id6794638807
- 宠物健康大师 https://apps.apple.com/cn/app/id6764005929
- 逗宠 https://apps.apple.com/cn/app/id1637841124
- 安心养宠 https://apps.apple.com/cn/app/id6776477513
- 尾巴纪元 https://apps.apple.com/cn/app/id6736853802
- 毛孩星球 https://apps.apple.com/cn/app/id6833977996
- 哈基米纪念日 https://apps.apple.com/cn/app/id6794186287

### App Store product pages read (us unless noted)
- 11pets https://apps.apple.com/us/app/id1232470530
- PetDesk https://apps.apple.com/us/app/id631377773
- GreatPetCare https://apps.apple.com/us/app/id934948619
- DogLog https://apps.apple.com/us/app/id1229529595
- DogCat https://apps.apple.com/us/app/id1551003273
- Pup to Date https://apps.apple.com/us/app/id1515338968
- DogNote https://apps.apple.com/us/app/id1527756855
- PetNote Plus https://apps.apple.com/us/app/id1553584485
- Digitail https://apps.apple.com/us/app/id1473042508
- Banfield https://apps.apple.com/us/app/id799061555
- myVCA https://apps.apple.com/us/app/id1172429469
- Chewy https://apps.apple.com/us/app/id1149449468
- Petco https://apps.apple.com/us/app/id1368715736
- Rover https://apps.apple.com/us/app/id547320928
- Dogo https://apps.apple.com/us/app/id1153294767 (also gb)
- Dog Breed Identifier by Dogo https://apps.apple.com/us/app/id1477598875
- Puppr https://apps.apple.com/us/app/id1199338956
- Woofz https://apps.apple.com/us/app/id1532020050
- PawChamp https://apps.apple.com/us/app/id6736829352
- Traini https://apps.apple.com/us/app/id1607696607
- Tractive https://apps.apple.com/us/app/id921588809 (also gb)
- Fi https://apps.apple.com/us/app/id1438036784 (also gb)
- PetPace Health https://apps.apple.com/us/app/id1639544096
- Sure Petcare https://apps.apple.com/us/app/id1036175339
- Maven https://apps.apple.com/us/app/id1635378840
- Petivity https://apps.apple.com/us/app/id1500596230
- Whisker https://apps.apple.com/us/app/id1475805212
- Petlibro https://apps.apple.com/us/app/id1586120661
- Petcube https://apps.apple.com/us/app/id720151500
- PETKIT https://apps.apple.com/us/app/id994053492
- Pawp https://apps.apple.com/us/app/id1594794194
- Airvet https://apps.apple.com/us/app/id1448478595
- Vetster https://apps.apple.com/us/app/id1551831515
- Dutch Vet https://apps.apple.com/us/app/id6745529739
- Joii Pet Care https://apps.apple.com/gb/app/id1436958921
- Dog Scanner https://apps.apple.com/us/app/id1447489158 (also gb)
- Cat Scanner https://apps.apple.com/us/app/id1447491786 (also gb)
- Dog ID https://apps.apple.com/us/app/id1235741773
- Dog Scan https://apps.apple.com/us/app/id1552382561
- Sylvester: Cat Comfort Check https://apps.apple.com/us/app/id6753011324
- CatsMe https://apps.apple.com/us/app/id6478842291
- Feline Grimace Scale https://apps.apple.com/us/app/id1596750830
- Dr.Tail https://apps.apple.com/us/app/id1591575192
- Voyage https://apps.apple.com/us/app/id6748588390
- VetGPT AI Pet Health Assistant https://apps.apple.com/us/app/id6757766151
- Furever https://apps.apple.com/us/app/id6749529425 (also gb)
- Light a Paw https://apps.apple.com/us/app/id6832076794
- Pet Loss Journey https://apps.apple.com/us/app/id6744796493
- Rainbow AI: Pet Loss Reunion https://apps.apple.com/us/app/id6756962352
- Pet First Aid (American Red Cross; read, not discussed) https://apps.apple.com/us/app/id780415389
- Pet Cloud (Figo; read, not discussed) https://apps.apple.com/us/app/id1278520013
- PetPill (read, not discussed) https://apps.apple.com/us/app/id6760020801

### Google Play listings read
- 11pets https://play.google.com/store/apps/details?id=com.m11pets.elevenpets&hl=en_US&gl=US
- PetDesk https://play.google.com/store/apps/details?id=com.locai.petpartner&hl=en_US&gl=US
- Dog Scanner https://play.google.com/store/apps/details?id=com.siwalusoftware.dogscanner&hl=en_US&gl=US
- Cat Scanner https://play.google.com/store/apps/details?id=com.siwalusoftware.catscanner&hl=en_US&gl=US
- Tractive https://play.google.com/store/apps/details?id=com.tractive.android.gps&hl=en_US&gl=US
- Dogo https://play.google.com/store/apps/details?id=app.dogo.com.dogo_android&hl=en_US&gl=US
- Woofz https://play.google.com/store/apps/details?id=woofz.dog.training.app&hl=en_US&gl=US
- PawChamp https://play.google.com/store/apps/details?id=com.pawchamp.app&hl=en_US&gl=US
- Puppr https://play.google.com/store/apps/details?id=com.chinandcheeks.dogtrainer&hl=en_US&gl=US
- PETKIT https://play.google.com/store/apps/details?id=com.petkit.oversea&hl=en_US&gl=US
- Fi https://play.google.com/store/apps/details?id=com.barkinglabs.fi&hl=en_US&gl=US
- Pawp https://play.google.com/store/apps/details?id=com.pawp.android&hl=en_US&gl=US
- Petcube https://play.google.com/store/apps/details?id=com.petcube.android&hl=en_US&gl=US
- DogLog https://play.google.com/store/apps/details?id=com.mobikode.dog&hl=en_US&gl=US
- Petlibro https://play.google.com/store/apps/details?id=com.designlibro.petlibro&hl=en_US&gl=US
- Whisker https://play.google.com/store/apps/details?id=com.whisker.android&hl=en_US&gl=US
- DogCat https://play.google.com/store/apps/details?id=dogcat.app.android&hl=en_US&gl=US
- Vetster https://play.google.com/store/apps/details?id=com.vetster&hl=en_US&gl=US
- Airvet https://play.google.com/store/apps/details?id=com.myairvet.android.parent&hl=en_US&gl=US
- PetPage https://play.google.com/store/apps/details?id=com.allydvm.ast&hl=en_US&gl=US
- PetnotePlus https://play.google.com/store/apps/details?id=com.lancerdog.petnote_plus&hl=en_US&gl=US
- Chewy https://play.google.com/store/apps/details?id=com.chewy.android&hl=en_US&gl=US

### Company, review-aggregator and forum pages read
- Chewy Connect with a Vet https://www.chewy.com/pethealth/connect-with-a-vet/virtual-visit
- Pawp https://pawp.com/
- Dutch pricing https://www.dutch.com/pages/pricing
- Joii https://www.joiipetcare.com/
- Tractive plans https://tractive.com/en-us/plans
- Trustpilot: Tractive https://www.trustpilot.com/review/tractive.com?stars=1 ; Dutch https://www.trustpilot.com/review/dutch.com?stars=1 ; Pawp https://www.trustpilot.com/review/pawp.com?stars=1
- Vetster, ChatGPT test https://vetster.com/en/wellness/can-chat-gpt-be-trusted-for-pet-health
- V2EX thread on PETKIT region lock https://v2ex.com/t/1099975
- Gunter, Barber & Wynne 2018, PLOS ONE https://journals.plos.org/plosone/article?id=10.1371/journal.pone.0202633
- 新华网, pet funeral report https://www.news.cn/politics/20250612/9c509c65a8424e318ba83af4c05074a9/c.html

### Pages read as search extracts only
- Trustpilot Woofz https://www.trustpilot.com/review/woofz.com?stars=1 and https://www.trustpilot.com/review/woofz.academy
- 黑猫投诉 PETKIT complaints https://tousu.sina.com.cn/complaint/view/17371353193 ; https://tousu.sina.com.cn/complaint/view/17374274671 ; https://tousu.sina.com.cn/complaint/view/17379908621 ; https://tousu.sina.com.cn/complaint/view/17373043437
- 黑猫投诉 auto-renewal explainer https://tousu.sina.com.cn/articles/view/406828
- 新瑞鹏 Vet1 https://www.ruipengpet.com/news/detail/235 ; Alipay AI test http://ruipengpet.com/news/detail/262
- 京东宠物 × 新瑞鹏 https://news.pedaily.cn/20260529/130926.shtml
- 支付宝宠物生态 https://www.industrysourcing.cn/article/478476
- 人人都是产品经理, AI问诊 essay https://www.woshipm.com/ai/6444156.html
- Sina consultation round-ups https://k.sina.com.cn/article_7879777028_1d5abdb0406803b5v2.html ; https://www.sina.cn/news/article/comos_nkckasa6301171.html
- 波奇 prospectus coverage https://cn.investing.com/analysis/article-200456876
- 铃铛宠物 directory listing https://app-892006136.appstor.io/zh
- Whistle shutdown https://pettrackerhub.com/whistle-to-tractive ; https://alldogtales.com/posts/whistle-health-gps-2026 ; https://hotairtag.com/whistle-gps-pet-trackers
- China compliance vendor notes https://www.21cloudbox.com/security-assessment-for-app-publishers.html ; https://ptkd.com/journal/app-store-connect-icp-filing-china

### Pages seen in search summaries only (unverified)
- ifanr mini-program review https://www.ifanr.com/minapp/911466
- Sylvester.ai / SRUC study coverage https://dvm360.com/view/researchers-test-new-facial-scoring-system-to-identify-discomfort-in-cats
- TTcare promotional pages https://startup.google.com/alumni/stories/ai-for-pet/
- Chatbot risk papers https://pubmed.ncbi.nlm.nih.gov/38678576/ ; https://www.frontiersin.org/articles/10.3389/fvets.2023.1245168/pdf
- AVMA technology policy https://www.avma.org/policies/use-technology-veterinary-medicine
- Lap of Love scale https://www.lapoflove.com/how-will-i-know-it-is-time/Lap-of-Love-Quality-of-Life-Scale-2024.pdf ; https://pethospicejournal.com/About
- NCRC visual breed identification https://nationalcanineresearchcouncil.com/visual-breed-identification/
- Google Lens launch coverage https://www.engadget.com/2018/04/11/google-lens-identify-dog-and-cat-breeds/

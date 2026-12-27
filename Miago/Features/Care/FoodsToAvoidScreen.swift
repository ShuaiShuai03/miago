import MiagoKit
import SwiftData
import SwiftUI

struct FoodToAvoid: Identifiable, Hashable {
    let id: String
    let name: String
    let detail: String
    let symbol: String
}

enum FoodsToAvoidCatalog {
    static let sourceTitle = "People Foods to Avoid Feeding Your Pets"
    static let sourcePublisher = "ASPCA Animal Poison Control"
    static let sourceURL = URL(string: "https://www.aspca.org/pet-care/animal-poison-control/people-foods-avoid-feeding-your-pets")

    static var toxic: [FoodToAvoid] {
        [
            FoodToAvoid(
                id: "chocolate",
                name: String(localized: "Chocolate, coffee and caffeine"),
                detail: String(localized: "Can cause vomiting, panting, an abnormal heart rhythm, tremors and seizures. Baking chocolate and cocoa powder carry the most risk, white chocolate the least."),
                symbol: "cup.and.saucer.fill"
            ),
            FoodToAvoid(
                id: "grapes",
                name: String(localized: "Grapes and raisins"),
                detail: String(localized: "Can damage the kidneys in dogs."),
                symbol: "circle.hexagongrid.fill"
            ),
            FoodToAvoid(
                id: "allium",
                name: String(localized: "Onions, garlic and chives"),
                detail: String(localized: "Can irritate the gut and damage red blood cells, which can lead to anaemia. Cats are more susceptible, and dogs are at risk too."),
                symbol: "leaf.fill"
            ),
            FoodToAvoid(
                id: "xylitol",
                name: String(localized: "Xylitol"),
                detail: String(localized: "A sweetener in gum, candy, baked goods and toothpaste. Can cause low blood sugar and liver damage."),
                symbol: "cube.fill"
            ),
            FoodToAvoid(
                id: "macadamia",
                name: String(localized: "Macadamia nuts"),
                detail: String(localized: "Can cause weakness, vomiting, tremors and overheating in dogs."),
                symbol: "oval.fill"
            ),
            FoodToAvoid(
                id: "alcohol",
                name: String(localized: "Alcohol"),
                detail: String(localized: "Drinks and foods containing alcohol can cause vomiting, poor coordination, trouble breathing and tremors."),
                symbol: "wineglass.fill"
            ),
            FoodToAvoid(
                id: "yeastDough",
                name: String(localized: "Yeast dough"),
                detail: String(localized: "Rises in the stomach and can cause painful bloating, and the yeast produces alcohol."),
                symbol: "birthday.cake.fill"
            ),
            FoodToAvoid(
                id: "salt",
                name: String(localized: "Salt and very salty foods"),
                detail: String(localized: "Too much can cause great thirst, vomiting, diarrhoea, tremors and seizures."),
                symbol: "drop.fill"
            ),
            FoodToAvoid(
                id: "raw",
                name: String(localized: "Raw or undercooked meat, eggs and bones"),
                detail: String(localized: "Raw meat and eggs can carry bacteria such as Salmonella and E. coli. Bones can injure or block the gut."),
                symbol: "fork.knife"
            )
        ]
    }

    static var upsetting: [FoodToAvoid] {
        [
            FoodToAvoid(
                id: "dairy",
                name: String(localized: "Milk and dairy"),
                detail: String(localized: "Pets have little of the enzyme that breaks down lactose, so dairy can cause diarrhoea or other digestive upset."),
                symbol: "mug.fill"
            ),
            FoodToAvoid(
                id: "nuts",
                name: String(localized: "Almonds, pecans, walnuts and other nuts"),
                detail: String(localized: "High in oils and fats, which can cause vomiting and diarrhoea."),
                symbol: "oval.portrait.fill"
            ),
            FoodToAvoid(
                id: "citrus",
                name: String(localized: "Citrus"),
                detail: String(localized: "Stems, leaves, peel and seeds can irritate. A little of the fruit usually causes no more than a minor stomach upset."),
                symbol: "sun.max.fill"
            ),
            FoodToAvoid(
                id: "coconut",
                name: String(localized: "Coconut and coconut oil"),
                detail: String(localized: "Small amounts are unlikely to cause serious harm, but the flesh and milk can cause a stomach upset or loose stools."),
                symbol: "circle.fill"
            )
        ]
    }
}

struct FoodsToAvoidScreen: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings

    var body: some View {
        let pet = CurrentPet.resolve(pets, settings: settings)
        ScreenPages(header: {
            Text("Common people foods that can harm cats and dogs. It isn’t a complete list, so when you’re unsure, ask your vet before sharing.")
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
                .padding(.horizontal, Space.s4)
            urgentBanner(pet)
        }, leading: {
            ScreenSection("Keep away") {
                foodList(FoodsToAvoidCatalog.toxic)
            }
        }, trailing: {
            ScreenSection("Can upset the stomach") {
                foodList(FoodsToAvoidCatalog.upsetting)
            }
            ScreenSection("Source") {
                VStack(alignment: .leading, spacing: Space.s8) {
                    CitationRow(title: FoodsToAvoidCatalog.sourceTitle, detail: FoodsToAvoidCatalog.sourcePublisher, url: FoodsToAvoidCatalog.sourceURL)
                    Text("Every food here is taken from this page. Miago adds nothing of its own, and this is guidance, not a diagnosis.")
                        .font(.mFootnote)
                        .foregroundStyle(.mTextSecondary)
                        .accessibilityIdentifier("foods.sourceNote")
                }
                .miagoCard(padding: Space.s12)
            }
        })
        .navigationTitle("Foods to avoid")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }

    @ViewBuilder
    private func urgentBanner(_ pet: Pet?) -> some View {
        if let pet, pet.status != .remembered {
            BannerView(
                "If you think \(pet.name) has eaten something toxic, call a vet now.",
                message: "Tell them what it was and how much, as far as you know.",
                tone: .urgent,
                icon: "phone.fill"
            )
            .accessibilityIdentifier("foods.urgent")
        } else {
            BannerView(
                "If you think a pet has eaten something toxic, call a vet now.",
                message: "Tell them what it was and how much, as far as you know.",
                tone: .urgent,
                icon: "phone.fill"
            )
            .accessibilityIdentifier("foods.urgent")
        }
    }

    private func foodList(_ foods: [FoodToAvoid]) -> some View {
        RowGroup {
            ForEach(foods) { food in
                HStack(alignment: .top, spacing: Space.s12) {
                    IconTile(systemName: food.symbol, tone: .caution, size: 34)
                    VStack(alignment: .leading, spacing: Space.s2) {
                        Text(verbatim: food.name)
                            .font(.mBody)
                            .foregroundStyle(.mTextPrimary)
                        Text(verbatim: food.detail)
                            .font(.mFootnote)
                            .foregroundStyle(.mTextSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.vertical, Space.s12)
                .padding(.horizontal, Space.s16)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("foods.item.\(food.id)")
            }
        }
    }
}

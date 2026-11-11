# Roblox Paid Random Items Policy: Compliance for a Tips-Bought Restocking Crate Shop

## Policy text: when odds must be disclosed, format, indirect purchase, luck multipliers

### Takeaway
Any random item bought directly or indirectly with Robux is covered, including items bought with in-game currency that can be purchased with Robux. All outcomes and numerical percentage odds summing to 100% must be shown before the player spends. Robux-bought luck boosts are explicitly covered: their effect must be stated numerically before purchase, and the displayed odds must update live while they are active.

### Cited Findings
- The policy covers "random items purchased directly or indirectly with Robux", including capsule items, enhancement items, combination items and probability-modifier items. — [Creator Docs: Paid random items](https://create.roblox.com/docs/production/monetization/paid-random-items)
- The docs say that under the Roblox Terms of Use and Community Standards, if you offer paid random items "that users can purchase with Robux or other in-game currency purchasable with Robux", you must indicate all possible outcomes and the actual numerical odds. — [Creator Docs](https://create.roblox.com/docs/production/monetization/paid-random-items)
- Format: "Odds must be displayed as a probability percentage", and the percentages of all final outcomes must sum to exactly 100%. Long decimals may be rounded if a disclaimer says the displayed totals may not add to 100%. — [Creator Docs](https://create.roblox.com/docs/production/monetization/paid-random-items)
- When many items share the same odds, a single line at the top of the list ("Odds for each item listed below: X%") is allowed. — [Creator Docs](https://create.roblox.com/docs/production/monetization/paid-random-items)
- Indirect purchases count. Odds for items obtained with Robux-bought keys, re-roll tokens or spin tickets must be disclosed before the player spends the in-game currency. — [Creator Docs](https://create.roblox.com/docs/production/monetization/paid-random-items)
- Timing: odds must be shown before purchase. The original guideline uses a fountain-coin example: odds must be disclosed before the user throws the virtual coin. — [DevForum: Guidelines around users paying for random virtual items](https://devforum.roblox.com/t/guidelines-around-users-paying-for-random-virtual-items/307189)
- Luck boosts: "Paid items that augment the odds of other random outcomes must also be explained before purchase", with their effects stated numerically. "The new odds of the enhanced random items must also be dynamically updated when these items are active to show the user's true odds." — [Creator Docs](https://create.roblox.com/docs/production/monetization/paid-random-items)
- Random rewards earned without spending Robux or Robux-purchasable currency do not require odds disclosure. — [Creator Docs (.md)](https://create.roblox.com/docs/production/monetization/paid-random-items.md)
- Roblox staff (FAQ in the UK update): currency that cannot be obtained with Robux is not "paid". — [DevForum: UK under-18 restriction update](https://devforum.roblox.com/t/update-on-paid-random-items-restriction-for-uk-users-under-18/3072183)
- Community view only (no staff reply): a free-only wheel where Premium improves the odds is probably not a paid random item, because Robux is not required to spin. — [DevForum: Premium increasing odds](https://devforum.roblox.com/t/loot-box-like-mechanic-and-roblox-premium-increasing-odds/2302031)

### Inferences
- If Tips can be bought with Robux in any form (a dev product that grants Tips), Tips are "in-game currency purchasable with Robux", and every crate bought with Tips is a paid random item. Full odds disclosure and PolicyService gating are then required.
- A 2x Tips gamepass sells more Tips for Robux, so it is plausibly an "indirect" Robux purchase of currency. No official text or staff answer addresses multiplier passes specifically. The safe reading is to treat Tips as paid currency if any Robux product raises Tips income.
- A Robux luck boost is a "probability modifier item" by name. That alone makes crates paid random items when the boost is active, and possibly for everyone, since the boost sits on top of the same generator. The boost's multiplier must be shown in numbers before purchase, and the crate's odds display must show boosted per-player odds while the boost is active.
- Treating crates as non-paid would need Tips to have no Robux path at all: no Tips products, no Tips multipliers and no paid luck. The Premium thread suggests free odds perks may be outside the policy, but that is community opinion only.

### Gaps
- No official ruling on whether a Robux currency multiplier (2x Tips) alone makes an earned currency "paid". The two DevForum threads that come close have community answers only ([Gacha gems thread](https://devforum.roblox.com/t/paid-random-item-policy-question/3107756), [auction thread](https://devforum.roblox.com/t/specific-question-regarding-arepaidrandomitemsrestricted-policy/2401915)).
- No official text on whether a free (non-Robux) luck source, such as a Premium perk, must be reflected in the displayed odds.
- I could not reproduce the policy page verbatim. The quotes above are fragments returned by the fetch tool.

## PolicyService: ArePaidRandomItemsRestricted, countries, treatment of restricted players

### Takeaway
Call `PolicyService:GetPolicyInfoForPlayerAsync(player)` inside `pcall`. When `ArePaidRandomItemsRestricted` is true, the player must not be able to use the generator with Robux or Robux-bought currency, and must be given one of the listed alternative treatments. Blocking the purchase is enough. Roblox publishes no country list: officially it is UK under-18s since 13 Aug 2024, and the community reports Belgium and the Netherlands.

### Cited Findings
- When `ArePaidRandomItemsRestricted` is true, "the user cannot interact with paid random item generators", either with Robux or with Robux-purchased currency. — [Creator Docs](https://create.roblox.com/docs/production/monetization/paid-random-items)
- Allowed alternative treatments: a free earnable path, a fixed-order (non-random) option, direct purchase of the specific outcome, removing the item, blocking with an error message, or moving the user out of that part of the experience. — [Creator Docs](https://create.roblox.com/docs/production/monetization/paid-random-items)
- Under `IsPaidItemTradingAllowed`, ineligible users must not be allowed to trade outcomes from paid random items. — [Creator Docs](https://create.roblox.com/docs/production/monetization/paid-random-items)
- The API reference samples wrap the call in `pcall`, run it from a LocalScript on `Players.LocalPlayer`, and mark the method as yielding. The reference page does not document the dictionary fields. — [PolicyService API reference](https://create.roblox.com/docs/reference/engine/classes/PolicyService)
- UK: from 13 Aug 2024 (announced 16 Jul 2024), the flag returns true for UK users under 18, based on the account birthday. Experiences declared as containing paid random items that do not use the API automatically become unavailable to those users. Staff: "Blocking the ability to purchase is sufficient to comply". The Questionnaire pages now list non-compliant regions. — [DevForum UK update](https://devforum.roblox.com/t/update-on-paid-random-items-restriction-for-uk-users-under-18/3072183)
- Belgium and the Netherlands: community posts say paid random items are blocked there. One developer reported their game was blocked in BE and NL after answering the questionnaire. Neither claim comes from official sources. — [DevForum auction thread](https://devforum.roblox.com/t/specific-question-regarding-arepaidrandomitemsrestricted-policy/2401915); [Gacha thread](https://devforum.roblox.com/t/paid-random-item-policy-question/3107756)
- For comparison only (not Roblox policy): Epic restricts paid random items in Australia, Belgium, Brazil, Qatar, Singapore and the Netherlands. — [Epic help](https://www.epicgames.com/help/en-US/fortnite-battle-royale-c-202300000001636/account-c-202300000001724/why-aren-t-paid-random-items-available-to-me-a202300000080299)

### Inferences
- Do not hard-code countries. Read the flag per player on the server, cache it per session, and apply the safe restricted path if the call fails.
- Good fits for a restocking crate shop: (a) show restricted players what a crate contains and let them buy a specific item directly at an expected-value price, or (b) disable the crate buy button with a clear message. Restricted players must not be able to trade crate outcomes.
- Another option is to keep Tips free and unboosted for restricted players, so crates bought with those Tips are not "paid" for them. That depends on separating Robux-sourced Tips per player, which the docs do not address. Treat it as risky.

### Gaps
- No official list of countries where the flag is true. Its server-side reliability is not documented on the API page.

## Rotating odds per restock and luck boosts

### Takeaway
The docs require odds to reflect each player's true current odds: boosted odds must update while a boost is active, and pools where an outcome can be won only once must recompute the remaining odds. A restock that changes the pool therefore has to change the displayed odds with it.

### Cited Findings
- When an outcome can be obtained only once, "the odds for the remaining obtainable outcomes must be updated" to reflect each user's current odds. — [Creator Docs](https://create.roblox.com/docs/production/monetization/paid-random-items)
- Odds must be dynamically updated while enhancement items are active. — [Creator Docs](https://create.roblox.com/docs/production/monetization/paid-random-items)
- A community question on the original thread asked whether odds must be updated per player and how moderators check code. It was not answered officially. — [DevForum guidelines thread](https://devforum.roblox.com/t/guidelines-around-users-paying-for-random-virtual-items/307189?page=2)

### Inferences
- Compute the displayed odds from the same server table the roll uses, per player, including active boosts and the current restock contents. Send them to the client on every restock and every boost start or end. Make the shown odds exactly the rolled odds, never approximations.
- A boost's numeric effect should be shown on the boost's purchase prompt, for example "+X% chance per rarity tier" with the resulting odds.

### Gaps
- No explicit official text on time-rotating shop stock. The rule above comes from the "true odds" and dynamic-update language.

## Enforcement examples and simulator-shop guidance (Grow a Garden, Pet Simulator)

### Takeaway
I found no official enforcement case or staff statement about Grow a Garden egg or seed shops or Pet Simulator. The confirmed enforcement mechanism is automatic regional unavailability, plus questionnaire moderation.

### Cited Findings
- Declared paid-random-item experiences that do not use the API become unavailable to UK under-18s. — [DevForum UK update](https://devforum.roblox.com/t/update-on-paid-random-items-restriction-for-uk-users-under-18/3072183)
- Moderators compare questionnaire answers against the experience. Inaccurate answers lead to label removal and unplayability until the questionnaire is retaken, and repeated inaccuracy may bring harsher action. — [DevForum: Unrated experiences update](https://devforum.roblox.com/t/important-updates-unrated-experiences-and-changes-to-experience-pages/3899317)

### Gaps
- No reliable source on how Grow a Garden or Pet Simulator implement odds or PolicyService, or on any action taken against them. Their shops should not be used as compliance precedent without direct verification.

## Age-related rules (under-13, unrated experiences, maturity questionnaire)

### Takeaway
The paid-random-items page has no age rule of its own. Age enters through the UK under-18 flag and the Maturity & Compliance questionnaire. The questionnaire asks about paid random items and paid item trading, and unrated experiences have been unplayable for the public since 30 Sep 2025.

### Cited Findings
- The paid random items policy page does not mention age restrictions. — [Creator Docs](https://create.roblox.com/docs/production/monetization/paid-random-items)
- The questionnaire covers paid random items and paid item trading as compliance topics. A question added on 11 Aug 2025 added a descriptor without changing existing labels. — [DevForum: Updates to Maturity & Compliance Questionnaire](https://devforum.roblox.com/t/updates-to-our-maturity-compliance-questionnaire/3860056); [Experience guidelines docs](https://create.roblox.com/docs/en-us/production/promotion/experience-guidelines)
- Since 30 Sep 2025, unrated experiences are not publicly playable. Experience pages show a default minimum age derived from questionnaire descriptors. — [DevForum: Unrated experiences update](https://devforum.roblox.com/t/important-updates-unrated-experiences-and-changes-to-experience-pages/3899317)
- Label tiers are Minimal, Mild, Moderate and Restricted. Minimal and Mild experiences are eligible for younger-age surfaces. — [Content maturity docs](https://create.roblox.com/docs/production/promotion/content-maturity)
- Community claim (unverified): answering "Yes" to paid random items leads to a follow-up question on whether the PolicyService API is used. — [DevForum: Unrated experiences thread](https://devforum.roblox.com/t/important-updates-unrated-experiences-and-changes-to-experience-pages/3899317)

### Inferences
- Answer the questionnaire "Yes" for paid random items if Tips have any Robux path, and confirm that PolicyService is used. Under-answering risks the experience being made unplayable.

### Gaps
- No official statement found on whether declaring paid random items raises the minimum age or blocks under-13 surfaces. There is no under-13-specific rule beyond the UK under-18 flag.

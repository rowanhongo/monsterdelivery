# Roblox Paid Random Items (Crates) Policy, as of late 2026

Source note: the main current source is the DevForum announcement "Clarifying Requirements for Paid Random Items" (posted by dinobotsnarl824, 26 May 2026, Updates > Announcements, tagged featured/monetization; closed by the system on 16 Oct 2026). The fetch tool could not see staff badges, so staff status is inferred: the account that posts in the Announcements category and whose FAQ is quoted as the rule is treated here as official. "Untethered (Juan)" had no visible staff label. Everyone else is community. The Creator Hub docs pages are official.

## 1. Definition. Does a currency that is both earned and bought make crates "paid" for everyone? Are earned-only tickets different?

### Takeaway
A crate is a Paid Random Item (PRI) if its random outcome can be bought with Robux **directly or indirectly**, and that includes spending an in-game currency that can be bought with Robux. If your one soft currency can be bought with Robux, crates bought with it are PRIs: you must show odds to everyone and gate them for restricted users, even if a given player earned every coin by playing. A ticket or currency that **can never be bought with Robux, directly or through any conversion chain**, puts the crate outside the policy.

### Cited Findings
- Requirements apply to "random items purchased directly or indirectly with Robux," including items bought with paid in-game currency. The docs' own example: "Paying Robux to buy gems or spin tickets that are spent at a prize wheel." — [Creator Hub: Paid random items](https://create.roblox.com/docs/production/monetization/paid-random-items); the example is quoted in [DevForum thread p.3, #51](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622?page=3)
- Four PRI types: capsule items (wheels, eggs, chests), enhancement items (chance-of-success upgrades), combination items (fusing for a chance at something better), and probability-modifier items (luck boosts, **pity systems**, rate-up scrolls). — [Creator Hub](https://create.roblox.com/docs/production/monetization/paid-random-items)
- The announcement defines PRIs as items bought with Robux directly or "indirectly via in-game currencies purchased with Robux." Putting a random item inside a paid bundle makes the whole bundle a PRI. — [DevForum announcement](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622)
- Official FAQ: "Does this apply if my randomized items are only earned, not paid?" Answer: "No. If players cannot purchase (directly or indirectly) the random outcome…", with the example of "a chest you earn through gameplay that can only be opened through gameplay or earned currency." That is not a PRI. — [DevForum announcement FAQ](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622)
- Older official FAQ (UK update, Roblox account, 16 Jul 2024): "If there is no way for a user to pay for the in-experience currency, then the random item is not a 'paid' random item." — [Update on PRI restriction for UK users under 18](https://devforum.roblox.com/t/update-on-paid-random-items-restriction-for-uk-users-under-18/3072183)
- Reply in the thread (Untethered, #13) to the question "What if the game has Token that can be purchased by Robux?": "Yes., that is also restricted as it's considered a paid random item since it's purchased indirectly via in-game currencies that can be purchased with Robux." — [DevForum announcement p.1](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622)
- Community, unanswered by staff: Rip_Piegg (#21) asked whether a crate bought with 100% earned currency is allowed, and whether earned and bought coins could be tagged separately. FrenchKeanu (p.4) asked for an official answer because free currency is often used for random items. Hallowate (13 Jun 2026) asked whether Robux-buyable currency counts as paid even when it can be earned. No staff reply to any of these appears on pages 2–4. — [p.2](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622?page=2), [p.4](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622?page=4)
- Community (Chark_Proto, not shown as staff): in restricted areas, "RNG elements must be completely free with zero options to buy them with robux". Chains such as "robux > coins > tickets > crates" and "robux > tickets > crates" are not allowed. — [Handling PRIs for users with policy restrictions](https://devforum.roblox.com/t/handling-paid-random-items-for-users-with-policy-restrictions/4807642)
- Official answer on what "random" means: the policy "applies when the system itself randomly determines what the players receive". Skill-based variance is not covered. — dinobotsnarl824 #30, [p.2](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622?page=2)
- Official answer that pre-revealed or rotating crate contents still count: "Yes, this still falls under the Paid Random Items policy … the only way to find out (or change) what comes next is to buy." A purely cosmetic random effect does not count. — dinobotsnarl824 #29/#54, [p.2](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622?page=2), [p.3](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622?page=3)
- Official: "Yes, luck gamepasses count as Paid Random Items." — dinobotsnarl824 #60, [p.3](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622?page=3)
- Randomized rewards for actions that involve no Robux or in-game-currency payment, such as a treasure chest found through gameplay, need no odds disclosure. — [Creator Hub](https://create.roblox.com/docs/production/monetization/paid-random-items)

### Inferences
- A single currency that is both earned and bought makes every crate priced in it a PRI. The test is whether the outcome *can* be bought indirectly, not whether this player bought it. Coins are fungible, and no staff answer endorses tagging earned versus bought coins. Treat crates priced in a mixed currency as PRIs for all users: disclose odds to everyone and gate them for restricted users.
- A separate crate ticket or key that is **only** earnable is outside the policy, as long as no Robux path leads to it. That rules out buying tickets with the mixed currency, buying them with a Robux dev product, buying them in a Robux bundle, buying a "2x tickets" gamepass, and buying cooldown skips that speed up ticket earning (that last one is unconfirmed, see Gaps).
- A paid "pity" counter or luck boost is itself a PRI (probability-modifier item). A free pity system on an earned-only crate is not addressed. By the earned-only FAQ logic it should be fine if nothing in it is buyable.

### Gaps
- No staff reply on pages 1–4 directly addresses tagging earned versus bought units of one currency, or a crate bought with earned currency when the same currency is Robux-buyable. The Rip_Piegg, FrenchKeanu and Hallowate questions went unanswered.
- Untethered's staff status could not be confirmed. Its answer agrees with the official FAQ and docs.
- Whether Robux boosts to the *earning rate* of an earned-only ticket (2x gamepass, VIP) make the crate "indirectly purchased" is unanswered. The related KoachyMan #27 got only a community answer (Iliuminatis #28) that a 2x currency pass is not itself a PRI. — [p.2](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622?page=2)
- A search snippet attributed this to a DevForum thread: "if the currency can be earned without purchasing, and then proceed to use that same currency that others can purchase for a paid random item, then you may be still technically violating Roblox terms." It was not found in the thread fetched ([ArePaidRandomItems Questions](https://devforum.roblox.com/t/arepaidrandomitems-questions/3555313)), so it is unverified and unattributed.

## 2. What must be done for users where ArePaidRandomItemsRestricted is true, and what staff prefer

### Takeaway
Restricted users "cannot interact with paid random item generators." You must give them one of six listed treatments. Roblox staff prefer **hiding the PRI or replacing it with a compliant alternative**. Blocking the purchase with an error is technically compliant but discouraged as confusing. Blocking game entry is allowed but more than required.

### Cited Findings
- When true, "the user cannot interact with paid random item generators", whether paying with Robux directly or with currency bought with Robux. — [Creator Hub: Paid random items](https://create.roblox.com/docs/production/monetization/paid-random-items); [Creator Hub: Virtual items](https://create.roblox.com/docs/production/monetization/virtual-items)
- The six treatments, of which you must apply one: (1) an unpaid, earnable way to get the random item (e.g. free eggs at gameplay milestones); (2) outcomes in a fixed, non-random order disclosed before purchase; (3) specific outcomes sold directly at expected-value price (a 10 Robux box with a 5% rare sword means the sword sells directly for 200 Robux); (4) remove or hide the PRI and offer direct purchases; (5) block the purchase with an error message (e.g. "Sorry, this item is unavailable for users in your region."); (6) remove the user from areas with PRIs. — [Creator Hub](https://create.roblox.com/docs/production/monetization/paid-random-items)
- Official FAQ: "Ideally, your Paid Random Item is hidden from view for ineligible users or replaced with a compliant alternative." Blocking the purchase flow "creates a confusing user experience, where ineligible users may think they still have access when they shouldn't." Blocking game entry is "acceptable from a compliance perspective, but goes beyond what is required." "For ineligible users, creators must provide a compliant alternative." — [DevForum announcement](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622)
- The 2024 official UK FAQ, by contrast: "Blocking the ability to purchase is sufficient to comply." — [UK under-18 update](https://devforum.roblox.com/t/update-on-paid-random-items-restriction-for-uk-users-under-18/3072183)
- API: `PolicyService:GetPolicyInfoForPlayerAsync(player)` returns a dictionary. The reference page's samples wrap it in `pcall` and check `result.ArePaidRandomItemsRestricted`. The reference page has no field table and no fail-closed guidance. — [PolicyService reference](https://create.roblox.com/docs/reference/engine/classes/PolicyService)
- Community: hiding UI is not security, because a client can call `MarketplaceService:PromptProductPurchase()`. Re-check eligibility on the server in `ProcessReceipt` and do not grant the item. No API exists to block a specific dev-product prompt per player. — VeltraxenStudios, [Handling PRIs thread](https://devforum.roblox.com/t/handling-paid-random-items-for-users-with-policy-restrictions/4807642)
- Unanswered community question: a luck or odds gamepass still shows on the game's store page for restricted players, and can it be hidden? — ZeroChilln and 4_ykk, [p.4](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622?page=4), [p.2](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622?page=2)

### Inferences
- Best-fit design for a cosmetic-crate game: restricted users see no paid crate UI. They get either (a) a direct-purchase shop of the same cosmetics at EV pricing, or (b) crates opened only with an earned-only ticket, or both. Server-side, gate every crate-open and crate-buy remote and every `ProcessReceipt` on the cached policy flag, and fail closed (treat as restricted) if the `pcall` fails. The fail-closed part is a sensible practice, not documented by Roblox.

### Gaps
- No official guidance on caching or refreshing the policy result, or on failure defaults.

## 3. Can restricted users open crates with free or earned-only tickets or currency? Staff answers on mixed currencies

### Takeaway
Yes, if the ticket or currency truly cannot be bought with Robux in any way. Treatment (1), "an unpaid, earnable way", is officially listed, and earned-only random items are not PRIs at all. No, if the currency is the mixed earned-and-bought one. The only staff-style answer (Untethered) and the docs both treat Robux-buyable currency as making the crate paid. No staff answer endorses letting restricted users spend only the earned portion of a mixed currency.

### Cited Findings
- Treatment 1 is an unpaid, earnable alternative path to the random item. — [Creator Hub](https://create.roblox.com/docs/production/monetization/paid-random-items)
- Earned-only chests "can only be opened through gameplay or earned currency" and are not PRIs. — [DevForum announcement FAQ](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622)
- Robux-buyable tokens: "that is also restricted". — Untethered, [p.1](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622)
- Community (Kitteh6660, #58) asked whether disabling Robux purchases of random items for restricted users while keeping gameplay drops is compliant. There was no reply. — [p.3](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622?page=3)
- Community (DerBossberg) asked about "Rainbow Chests" that can be bought or found in gameplay. There was no staff reply. — [p.4](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622?page=4)
- Community (2025): "you can allow players to buy in-game cash but you need to restrict the player from buying crates that contain random items". The asker questioned whether that blocks spending grinded currency, and it was not resolved. — Oplkel, not staff, [ArePaidRandomItems Questions](https://devforum.roblox.com/t/arepaidrandomitems-questions/3555313)
- Community (2024, TheNexusAvenger, not staff): currency that requires gameplay or logins is not paid. — [UK update thread](https://devforum.roblox.com/t/update-on-paid-random-items-restriction-for-uk-users-under-18/3072183)

### Inferences
- Compliant design for restricted players with one mixed currency: they cannot spend that currency on crates. Give them a separate earned-only crate ticket (a free crate path), plus direct purchase of cosmetics with the mixed currency at fixed prices. A fixed-price cosmetic is not random, so it is not a PRI.
- Simpler, uniform design: crates cost only an earned-only ticket for *everyone*, and the Robux-buyable currency buys only fixed cosmetics or direct items. Then the crates are not PRIs at all, and no gating or (strictly) odds disclosure is needed. Showing odds anyway is good practice.

### Gaps
- No official ruling on giving restricted users crates bought with mixed currency even when they have never bought currency.

## 4. Odds disclosure, pity/luck, trading, regions, testing

### Takeaway
Show every outcome with a numeric percentage summing to 100%, before currency is spent. Disclose luck and pity effects numerically and update the shown odds live. Gate trading of **all** paid items (not just crate outcomes) with `IsPaidItemTradingAllowed`. The regulated markets named are Australia, Belgium, the Netherlands, the UK and Brazil, configured centrally by Roblox. The 2026 announcement says to test them with Studio's Player Emulator.

### Cited Findings
**Odds**
- Show "all possible outcomes and the actual numerical odds". These "must be displayed as a probability percentage", and "the probability percentages of all final outcomes must sum to exactly 100%." Rounding is allowed with a disclaimer that shown odds may not total 100%. — [Creator Hub](https://create.roblox.com/docs/production/monetization/paid-random-items); [Virtual items](https://create.roblox.com/docs/production/monetization/virtual-items)
- Rounding rule: "For long decimals, round to four or more decimal places lower than the first non-zero digit". — announcement, quoted in [p.4](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622?page=4)
- A long list may sit behind a clickable pop-up, but "a standalone (i) icon is not sufficient, it needs an accompanying word like 'Info' or 'Details.'" Shared odds can be stated once ("Odds for each item listed below: X%"). — [announcement](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622), [Creator Hub](https://create.roblox.com/docs/production/monetization/paid-random-items)
- If an outcome can be won only once per user (no duplicates), the remaining odds must update for that user. — [Creator Hub](https://create.roblox.com/docs/production/monetization/paid-random-items)
- Indirect purchases (keys, re-roll tokens, spin tickets): odds must be disclosed "before they spend the in-game currency on the random outcome." — [Virtual items](https://create.roblox.com/docs/production/monetization/virtual-items)
- Nested boxes: "Yes. The odds of every final outcome must be disclosed before purchase." — announcement FAQ, quoted in [p.4](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622?page=4)
- Every outcome must give some benefit. — [announcement](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622)
- A community complaint: opening animations that show rare items far more often than the stated odds, and "???%" hidden odds. — [p.1](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622), [p.3 #62](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622?page=3)

**Pity and luck**
- Pity systems and luck boosts are probability-modifier items. Their effects must be numerically explained before purchase, and the enhanced odds must update dynamically while active. — [Creator Hub](https://create.roblox.com/docs/production/monetization/paid-random-items)
- "You'd need to disclose how the odds are modified prior to purchasing this item". — dinobotsnarl824 #60 on luck gamepasses, [p.3](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622?page=3)

**Trading**
- When `IsPaidItemTradingAllowed` is false, creators "must not allow them to access the ability to trade the resulting outcome" of a PRI or other paid items. — [Creator Hub](https://create.roblox.com/docs/production/monetization/paid-random-items)
- Official: "IsPaidItemTradingAllowed = false restricts trading of all paid items for ineligible users", including items bought with Robux or with paid currency. "Eligibility for acquiring a Paid Random Item and eligibility for trading it are separate checks". — dinobotsnarl824 #31, [p.2](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622?page=2); [announcement](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622)

**Regions**
- Regulated markets named in the announcement: "Australia, Belgium, Netherlands, United Kingdom, and Brazil". "Roblox configures ArePaidRandomItemsRestricted centrally as local laws require." The post says to test these with the Player Emulator. — [announcement](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622)
- UK: from 13 Aug 2024, an experience that declares PRIs in the Maturity Questionnaire but declares it does not use the PolicyService API "automatically becomes unavailable to UK users under the age of 18." Age is the self-entered account birthday, not the ID-verified age. Non-compliant regions show on the Questionnaire pages. — [UK under-18 update](https://devforum.roblox.com/t/update-on-paid-random-items-restriction-for-uk-users-under-18/3072183)
- Brazil (Digital ECA): under-18 users in Brazil cannot access paid random item mechanics. Games that declare PRIs without the PolicyService API are not playable for under-18s in Brazil. This comes from search-result text of the Roblox Help Center article, whose direct fetch returned 403. — [Roblox Help: Brazil Digital ECA Updates](https://en.help.roblox.com/hc/cs/articles/48706630819476-Brazil-Digital-ECA-Updates)
- Context: Brazil signed a ban on selling loot boxes to minors as part of a child-safety law. — [PC Gamer](https://www.pcgamer.com/gaming-industry/brazils-president-has-signed-a-ban-on-selling-loot-boxes-to-minors-as-part-of-a-larger-online-child-safety-law)

### Inferences
- With trading, gate every paid-origin item for non-trading-eligible users, not only crate drops. The simplest route is to tag each item's provenance (paid or earned) when it is granted.
- Since the flag is set per user by Roblox, code should never key off country. Always read the flag.

### Gaps
- Exact Player Emulator steps (the menu for setting region or policy) were not found in the docs fetched. Only the announcement's instruction to use it was found.
- The Brazil article text was not directly verifiable (403). The effective date was not confirmed.
- No official list of Australian age thresholds was found.

## 5. Enforcement and common mistakes

### Takeaway
Flagged games get a moderation message, can fix the issue and appeal, and repeat or serious violations can mean the game is removed and the account suspended. Games that declare PRIs without PolicyService are auto-blocked for under-18s in the UK and Brazil. The community reports enforcement has historically been light, and many developers are confused by mixed-currency and luck-pass edge cases.

### Cited Findings
- Flagged games are notified through the moderation message system and can fix and appeal (the appeal is judged on the live game). Violations can lead to removal and account suspension. — [announcement](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622)
- A community member was sceptical of the "request a review through our appeals system to reinstate your experience" path. — HealthyKarl #22, [p.2](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622?page=2)
- Community: Roblox never acted against similar games before. The 2019 policy required only that odds be disclosed, and games without shown odds were moderated before. — Iliuminatis #45, anon75603056 #46, [p.3](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622?page=3)
- Community claim (not verified): Roblox does not moderate games or accounts that bypass the client gate, and consequences fall on users who bypass it. — Chark_Proto, [Handling PRIs thread](https://devforum.roblox.com/t/handling-paid-random-items-for-users-with-policy-restrictions/4807642)
- Common mistakes raised in the threads:
  - Hiding odds as "???%".
  - Opening animations that over-show rare items.
  - Treating luck gamepasses as outside the policy (they are inside).
  - Assuming that Robux → coins → tickets → crate escapes the policy (it does not).
  - Gating only the client UI rather than validating in `ProcessReceipt`.
  - Assuming a "consent pop-up" satisfies the rules (replies were strongly negative).

  Sources: [p.1](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622), [p.3](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622?page=3), [Handling PRIs thread](https://devforum.roblox.com/t/handling-paid-random-items-for-users-with-policy-restrictions/4807642)

### Inferences
- The real risks are (a) losing under-18 audiences in the UK and Brazil if the Questionnaire declares PRIs without PolicyService use, and (b) moderation if odds are missing or wrong.

### Gaps
- No documented case found of a specific game removed under the 2026 clarification.
- The thread was closed on 16 Oct 2026 with late questions unanswered (Hallowate on mixed currency, Hexcede on rounding and luck disclosure).

# 📖 EbonSpecs

**Module of EbonAPI** (it has EbonAPI's version) · needs ProjectEbonhold · made for ProjectEbonhold 37

EbonSpecs adds the choices of other players to the talent window: the talent trees and the glyphs they use, the most used first. You can also bring in a tree from the talent calculator of the Ebonhold website, or send yours there.

## Getting started

1. Turn EbonSpecs on in the EbonAPI window, page **Modules**, then reload the interface.
2. Open your talents.
3. Click **Player trees** at the bottom of the window. On the glyph side, the same button reads **Player glyphs**.

Click the button again to go back to your own talents or glyphs.

The lists only hold your class. They start empty and fill up as you meet players who use EbonSpecs too.

## Player trees

The page shows the three most used trees for a role. The tabs at the top change role: **Tank**, **Healer** or **Damage**. Tick **Show all suggestions** to see the others, three at a time.

Trees that differ by five points or less count as one suggestion. The one you see is the most used of them.

Each tree shows how many players use it, and how many points it would add to yours or remove. Point at a talent to read it.

**Choose this tree** puts the tree in the talent window, without spending anything yet:

- a green glow marks the talents that gain points;
- a red glow marks the ones that lose points.

Click **Apply Changes** to keep it, or **Cancel** to go back to your tree.

The suggestion starts from the tree you have. The points you share with the chosen tree stay where they are, and only the ones it does not use are moved.

A tree with more points than you have is filled in one branch at a time: first the branch of the role, or the one with the most points when the role does not decide, then the next one. Inside a branch, the points go down as fast as possible, then fill in the rest.

Before you apply, you can still move the points yourself: **right-click** a talent to take a point back, **left-click** another one to spend it. Any point can be taken back. Talents that are no longer supported turn gray, and **Apply Changes** waits until none is left.

## The tree you follow

The tree you choose or import stays visible in your talents, one for each specialization, until you choose another one:

| In the talent window | Meaning |
| --- | --- |
| blue ring and a count such as **0/3** | a talent of your tree, with its rank and the rank to reach |
| icon in color | a point can go there right now |
| gray icon | not reachable yet, or no point to spend |
| green ring | a point can go there, but the talent is not in your tree |

A talent that reaches its rank takes back the colors of the server. The marks only guide you: you can spend your points anywhere.

On the page of player trees, the tree you follow comes first, as **Your choice**. **Stop following it** removes the marks and leaves your points alone.

### Automatic placement

The button with a bolt, at the bottom of the window, places your points for you in the order of your tree. It shows up once you follow a tree, and it is off until you click it. The bolt is green while it is on.

- Each point you gain is learned right away, even with the window closed. During a fight, it waits for the end.
- It only adds points. It never takes one back.
- It leaves the changes you have not applied yet alone, and starts again once you click **Apply Changes** or **Cancel**.

## Player glyphs

The page shows six suggestions at a time, each with its six glyphs placed as in the glyph window. Point at a glyph to read what it does and whether you have it.

| Glyph | Meaning |
| --- | --- |
| in color | already applied, or in your bags |
| gray | you don't have it |

Out of combat, left-click a glyph from your bags to apply it. It goes into an empty slot first, otherwise in place of a glyph that is not in the suggestion.

## Import and share

| Button | What it does |
| --- | --- |
| **Import**, on the page of player trees | opens a field where you paste a link of the [talent calculator](https://project-ebonhold.com/tools/talent-calculator). The tree must be one of your class |
| Arrow leaving a box | opens the displayed tree on the Ebonhold website |
| Two sheets | copies the link of the displayed tree |

The last two are at the bottom of the talent window and under each player tree.

## Specialization tabs

Your five specializations become icons on the left of the window. The icon is the one of the tree with the most points, or a question mark when the specialization is empty. A check marks the active one.

- **Left-click** a tab to preview the specialization. Activate it from the bottom bar, or click **Back**.
- **Right-click** a tab to change its name and its icon.

## What you share

With EbonSpecs on, a level 80 character shares, by itself:

- its talent tree, once all 115 points are spent;
- its six glyphs, once the six slots are filled.

The role comes from your echoes. A change is sent five minutes after the last one, so trying several trees only sends the final one. A choice nobody uses any more leaves the lists after 30 to 45 days.

With EbonSpecs off, nothing is sent and nothing is kept.

## Settings

EbonSpecs has no page of its own and no slash command. **Show all suggestions** is remembered for the whole account. The icons of the tabs, the trees you follow and the automatic placement are remembered for each character.

## See also

- [Modules for players](index.md) for turning modules on.
- [Sharing: keys without text](../guides/sharing.md#keys-without-text), for developers: how the trees and the glyphs travel between players.
